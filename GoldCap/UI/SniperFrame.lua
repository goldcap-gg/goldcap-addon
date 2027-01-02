local _, GC = ...

GC.Sniper = GC.Sniper or {}
GC.Sniper._liveTargets = {}
GC.Sniper._liveTracksScanDeals = false

-- Churn observations and the resulting target list live on GC.Sniper as table fields rather
-- than as module locals: this chunk is at Lua's 200-local ceiling, and a field costs nothing.
GC.Sniper._churn = {}
GC.Sniper._churnSeq = 0
-- itemID -> GetTime() of the last ring stampVerdict rang for it. Same "field, not a local"
-- reasoning as _churn above.
GC.Sniper._rangAt = {}
-- itemID -> the last live unit price any observation reported for it, so a pinned placeholder
-- (renderList) can show a real number instead of a dash. Same "field, not a local" reasoning
-- as _churn above.
GC.Sniper._lastPrice = {}
-- itemID -> how many units that observation saw at that price: the quantity a watched row's
-- PRICE and PROFIT are figured on, the same one the watch loop hands DealMath for a deal.
GC.Sniper._lastQty = {}

local Theme = GC.Theme

-- Window and row geometry, folded into one table for the same reason DG below
-- is: this chunk is at Lua's 200-local ceiling exactly.
local WIN = {}
WIN.ROW_HEIGHT = Theme.ROW_H
WIN.ROW_CAP = 100 -- hard cap on rendered/pooled deal rows, for both watchlist and full-scan modes
WIN.ROW_TEXT_PAD = 8 -- above and below a row's item cell once its words wrap (GC.Sniper._FitRowHeights)

-- Sniper v3: window chrome is Theme.Panel + Theme.TitleBar (see createFrame) instead of
-- BasicFrameTemplateWithInset, and BOTH width and height are now resizable (T5 -- previously
-- only height could change, which is why the old column grid derived every offset from a
-- single fixed WIN.FRAME_WIDTH). The column grid below is now driven by COLUMNS + anchorColumns:
-- every fixed-width cell anchors relative to its neighbor (right-to-left off the row/header
-- container's own RIGHT edge), and the `content`/`header` containers themselves track the
-- frame's live width via SetPoint, so a resize re-flows the grid with no recompute step
-- anywhere in this file -- the one thing that DOES need an explicit resync is the ScrollFrame's
-- scroll child (`content`), which Blizzard's scroll widget requires an explicit SetWidth for
-- (see createFrame's f:SetScript("OnSizeChanged", ...) -- observed off the window frame
-- itself, not the ScrollFrame, so it keeps firing even while the ScrollFrame is hidden behind
-- the Sell tab; M8).
-- 720, not 716: UI/Sell/Frame.lua's own COLUMNS grid derives its content width from this same
-- FRAME_WIDTH (minus the rail and the scrollbar gutter), and at 716 that content area comes
-- out to 596px -- short of the 600px shownColumns needs to keep the COST column past its
-- other fixed columns, so a fresh install silently opened with COST already dropped.
-- 720 gives 600px, which keeps it.
WIN.FRAME_WIDTH = 720
-- 600, was 520 (check panel v2 fix round 1: at 520 the drawer -- window height minus
-- CH.TITLEBAR(32) -- was 488, short of DG.FIXED_HEIGHT_OPEN(548), so a FRESH profile's
-- default-open evidence grid (Init.lua's dialogDetailsOpen = true) got refused by the F5 guard
-- before the player ever touched the toggle, seeding "Enlarge the window to see details" on a
-- window the player hadn't resized. 600 - CH.TITLEBAR(32) = 568 >= 548, matching the docked AH
-- drawer's own ~565px ceiling. Only fresh installs and RESET WINDOW see this default -- a
-- player's saved window size (persistWindowGeometry) is untouched.
WIN.FRAME_HEIGHT = 600
-- 640, was 560: the rail consumes RAIL_W of every width, so the old floor
-- left the item column ~90px after the responsive drops -- unreadable. 640
-- restores the same worst-case content width the 560 floor used to give.
WIN.RESIZE_MIN_WIDTH = 640
WIN.RESIZE_MAX_WIDTH = 1100
-- 470. DG.FIXED_HEIGHT_CLOSED alone is NOT the real closed-drawer floor:
-- resizeDialogDiagnostics's own non-debug branch (the one every real player sees) anchors
-- `status` BOTTOM-UP, independently of the top-down stack, and reserves the banner slot ABOVE
-- it -- so the true minimum has to fit BOTH stacks without them overlapping. Recomputed
-- straight off that function's own anchoring, each term named (check panel v3 blocks):
--   DG.HEADER_H(52) + DG.HERO_H(124) + DG.QTY_BLOCK_H(50) + DG.FACTS_H(84)
--     = 310  (top-down, through the four facts -- the tallest closed shape, a purchase)
--   + DG.TOGGLE_BLOCK_H(26)                                                 = 336  (the gap
--     after the facts plus the toggle itself)
--   + LIM.REQUOTE_BANNER_HEIGHT(46) + Theme.pad.xs(4)                       = 386  (the banner
--     slot createDialog reserves above the status line, plus the pad.xs gap under it)
--   + DG.STATUS_H(32)                                                       = 418  (status's
--     own reserved line height, anchored at DG.CONTROLS_H by resizeDialogDiagnostics)
--   + DG.CONTROLS_H(78)                                                     = 496  (bottom
--     margin + Cancel + gap + Buy + gap-to-status)
-- That is 496 against a drawer of (RESIZE_MIN_HEIGHT - CH.TITLEBAR(32)) = 438, so at the very
-- smallest window the banner slot and the top stack DO meet. Left at 470 deliberately: the
-- banner is the requote alarm, which only exists mid-purchase, and raising the floor to 540
-- would cost every player 70px of deals list to reserve a slot most sessions never draw. What
-- the v3 layout did buy is the Details toggle: it needs DG.FIXED_HEIGHT_OPEN(550) for a
-- purchase and 536 for a refusal (no quantity block), both now inside the docked AH drawer's
-- ~565 ceiling -- the old pair was 548/728 and could never open there at all.
-- The Settings drawer sets no floor here: its cards scroll (UI/SettingsFrame.lua), however tall
-- their columns grow.
WIN.RESIZE_MIN_HEIGHT = 470
WIN.RESIZE_MAX_HEIGHT = 900

-- Content-area margins. WIN.CONTENT_RIGHT_GUTTER (scrollbar gutter reserved by
-- UIPanelScrollFrameTemplate) has no Theme equivalent -- Theme doesn't know about Blizzard's
-- scrollbar width -- so it stays a plain named constant, same as before.
WIN.RAIL_W = Theme.RAIL_W                     -- left navigation rail (Theme.Rail)
WIN.CONTENT_LEFT = WIN.RAIL_W + Theme.pad.m   -- content starts right of the rail
WIN.CONTENT_RIGHT_GUTTER = 32
-- How far the list reaches past its rows on either side, for the edge drawn round the row under the
-- cursor (GC.Sniper._AroundRow): a scroll frame cuts off whatever stands outside it.
WIN.ROW_EDGE = 6
-- How much of a row the live check has refused shows until it leaves (GC.Sniper._Leaving).
WIN.LEAVING_ALPHA = 0.4
-- DEALS' toolbar wears the game's icons (owner, 2026-11-23, variant B), a kit glyph standing in
-- where the client lacks the file. `WIN.InlineIcon(btn, word)` is how a sentence names an icon-only
-- button: its icon in the line, or `word` where the client lacks the file.
WIN.ICON_AUTO = "Interface\\Icons\\INV_Misc_PocketWatch_01"
WIN.ICON_SCAN = "Interface\\Icons\\INV_Misc_Spyglass_02"
WIN.ICON_HIDDEN = "Interface\\Icons\\Ability_Stealth"
function WIN.InlineIcon(btn, word)
  local file = btn and btn.faceFile
  return file and ("|T%s:14:14:0:0:64:64:5:59:5:59|t"):format(file) or word
end
-- What DEALS' board tabs leave beside them for the gold line, at least.
WIN.BOARD_LINE_MIN = 160
-- What the status line keeps between AUTO and the visit's result (GC.Sniper._PlaceVisit).
WIN.STATUS_MIN = 190
-- The AUTO readout in the same row, under the toolbar's square buttons (GC.Sniper._PaintAutoReadout):
-- the widest it is given at font scale 1 (its longest English line, 46 characters of 10pt mono, and
-- a little over), and the height of its two lines at the largest font scale (1.3), which the row
-- holds: a tab (Theme.BOARD_TAB.H, 36) is taller, so the headings stay put.
WIN.READOUT_W = 230
WIN.READOUT_ROW_H = 2 * math.ceil(10 * 1.3 * 1.15) + 2

-- The check panel (DG.WIDTH, a 320px sheet -- see createDialog) always shifts the deals list
-- aside while it is open: it used to lie over the list on any window under 990px, the docked
-- auction house always, and covered the list's price column (owner, 2026-11-21). The list
-- narrows instead, and drops its least important columns to keep the item readable
-- (computeHidden's `open` drops, WIN.PANEL_ITEM_MIN). 88 keeps the unit price in the docked
-- auction house (792px: the item gets 92px with it, its name on two lines). The Buy column is never one of them: the
-- row's own left click acts through that button, and a hidden one would leave the rows of an
-- open panel unclickable.
WIN.PANEL_ITEM_MIN = 88

WIN.TIER_W = 80          -- the verdict column on retail
WIN.FOREVER_TIER_W = 112 -- and on WoW: Forever, whose verdicts are words (see createFrame)
WIN.ICON_SIZE = 20 -- row item icon size; no Theme equivalent (Theme has no icon factory)

-- E.2 sortable headers -- unchanged mapping (only "tier"/"pct"/"price"/"profit" were ever
-- sortable; the two columns COLUMNS adds for Sniper v3, unit/trend, stay inert like "buy").
-- Timeouts, ratios and caps. Same reason as WIN above.
local LIM = {}
LIM.REQUOTE_WARN_RATIO = 0.05
LIM.REQUOTE_LOUD_RATIO = 0.25
-- How long the loud prompt refuses the confirming click. Long enough that a second click
-- already on its way lands on a disabled button, short enough not to feel broken.
LIM.REQUOTE_ARM_SECONDS = 1.5
LIM.REQUOTE_BANNER_HEIGHT = 46
-- How many order-book entries the dialog will read. Purely a bound on work done against
-- already-fetched results; a purchase never spans anywhere near this many price levels.
LIM.MAX_BOOK_LEVELS = 100
-- How far above the live market an imported market value has to sit before the dialog stops
-- treating it as information and says so.
-- How long a confirmed quote stays clickable in the dialog. Generous on purpose: the player
-- is reading a grid of numbers, and an older quote is safe on both paths -- an item auction
-- is immutable (PlaceBid either buys at exactly the shown price or fails because the lot is
-- gone), and a commodity purchase always re-quotes server-side via StartCommoditiesPurchase
-- before the separate Confirm click (with the >5% requote re-prompt on top).
LIM.ARM_TIMEOUT_SECONDS = 30
LIM.BUY_TIMEOUT_SECONDS = 8
-- How long a server quote waits at Confirm before the purchase is handed back (review M1, fix
-- round 3): the BUY tab's CONFIRM_SECONDS, and like it well inside GC.PurchaseSlot.MAX_SECONDS --
-- the claim is re-stamped when the quote lands, and the stage has to be over before it goes stale.
LIM.CONFIRM_STALL_SECONDS = 20
-- How long a Start waits for the server's quote before the purchase is handed back (fix round 4,
-- n3): BUY's WATCHDOG_SECONDS. The old eight froze the window; handing back at eight cancelled a
-- quote a slow auction house was still going to deliver.
LIM.START_STALL_SECONDS = 10
-- The last seconds of a quote the buy window counts down on its status line (fix round 4, m2):
-- Blizzard's own buy dialog shows them from ten (REMAINING_QUOTE_DURATION_THRESHOLD).
LIM.CONFIRM_COUNTDOWN_SECONDS = 10
LIM.REQUERY_TIMEOUT_SECONDS = 8
-- How long the quiet zone (GC.Sniper.IsPurchaseQuiet) may veto every search sender before it
-- is released. The zone is what stops a scan page or a watch poll from replacing the client's
-- single commodity search buffer under an in-flight buy -- but a purchase the auction house
-- never answers produces no terminal event at all, and an unbounded veto is how the whole
-- board stopped. Longer than every purchase timeout above, so a real answer always lands
-- first, and only ever applied with no dialog on screen.
LIM.QUIET_ZONE_MAX_SECONDS = 30
-- How long the "waiting for previous commodity purchase to settle" tombstone may refuse the
-- next Buy. Commodity events carry no attempt identifier, so a cancelled or errored attempt
-- owns a tombstone until a terminal event consumes it -- and CancelCommoditiesPurchase fires
-- none of the three, an auction house error fires none of the three, so "until" can be never.
-- Longer than LIM.START_STALL_SECONDS so a real terminal event always lands first. Only ever
-- applied to an UNCONFIRMED attempt: no gold moved there, and the worst a misattributed late
-- event can then do is cancel a fresh attempt, which is the fail-safe direction.
LIM.DRAIN_TIMEOUT_SECONDS = 20
-- How long a SEARCH fence may refuse a fresh live check for the same item. Search results are
-- untagged, so a cancelled or timed-out query leaves a fence that only the late result can
-- lift -- and a query the auction house never answers at all leaves one nothing can. Past this
-- the reply is older than any real round trip and is presumed lost; the Sell tab's own
-- DRAIN_MAX_SECONDS is the same number for the same reason. Purely a search fence: no gold
-- depends on it, unlike LIM.DRAIN_TIMEOUT_SECONDS above.
LIM.DRAIN_FENCE_SECONDS = 15
-- How long a CONFIRMED commodity purchase the server never answered may hold its ownership --
-- and with it the quiet zone, which vetoes every search this addon makes. It used to be 60,
-- which is twice LIM.QUIET_ZONE_MAX_SECONDS: the zone's own release runs at 30s, finds a
-- confirmed attempt it must never touch, and restarts its clock, so the board and the Sell tab
-- stood still for a full minute. Still far longer than any real terminal event takes, and a
-- late one is still credited after the release (see takeStrandedConfirmed) -- so nothing about
-- the gold is decided any sooner, only the waiting.
LIM.STRANDED_RELEASE_SECONDS = 35
-- Task 8 hover pre-warm: how long a cached deal.prewarm result stays consumable by openDialog
-- before it's treated as expired (falls back to today's requery-then-arm flow instead).
LIM.PREWARM_TTL_SECONDS = 10
-- WoW: Forever: how long the lot the next press is for keeps every other search of ours waiting
-- (GC.Sniper._LotWanted). With the pointer on its BUY button, for as long as its answer stands
-- (LIM.PREWARM_TTL_SECONDS). With the pointer elsewhere on the rows, ROW_HOLD_SECONDS on end, on one deal or
-- on several: the time to read one and get to its button. Then AUTO has AUTO_TURN_SECONDS, unless the player
-- buys, which starts the rows' time anew (GC.Sniper._RowsMayHold). For the mouse wheel and the DEALS key, which
-- point at nothing, the time to see the deal and turn.
-- Ten seconds, begun again on every row, left AUTO no turn at all with the mouse moving down the list: not one
-- of five new deals came up in 45 s (owner, 2026-12-28, "it freezes"). In 0.69.0 it was one second from the
-- lot's answer, gone by the time of the press, and the lot was searched again at most of them, 0.5 to 1.5 s
-- ("only few deals in 5 minutes", a player, 2026-12-30). On a simulated auction house answering in 0.45 and
-- 1 s a player who buys each deal they read, for up to 3.5 s, bought a quarter less by that. Now they buy as
-- many as before 0.69.0, and about nine new deals in ten come up while the mouse goes down the list. A turn
-- much shorter is spent on a Check of an old deal where the answers are slow, and AUTO finds nothing new.
LIM.ROW_HOLD_SECONDS = 4.5
LIM.AUTO_TURN_SECONDS = 3
LIM.PRESS_HOLD_SECONDS = 3
-- An item's variant keys learnt from a browse by its name (GC.Sniper._SendNaming): how long they
-- stand for the searches that follow, and how long such a browse may go unanswered before an answer
-- is no longer taken for it.
LIM.NAMED_TTL_SECONDS = 60
LIM.NAMING_SECONDS = 10
-- If no browse event arrives within this long after a send (initial query or page
-- request), the paging chain is presumed stalled -- see armScanWatchdog.
LIM.SCAN_WATCHDOG_SECONDS = 15
-- Background verification (tickAutoVerify): how far down the visible list to check, how often
-- a row already carrying a verdict is checked again, and how long a SAFE verdict may go
-- unrefreshed before the row stops advertising it. The scan, the Sell tab's pricing walk and
-- this all share one throttled search slot, and the Sell tab is the one that starves first
-- when something greedy runs -- but with Commit 1's estProfit ranking, renderList()'s order is
-- now best-first, so covering more of it (24, not the old 8) is worth the wider net; the walk
-- itself is still one query per second regardless of how many rows this covers.
LIM.VERIFY_TOP_ROWS = 24
LIM.VERIFY_INTERVAL_SECONDS = 30
LIM.VERIFY_TRUST_SECONDS = 120
-- How long a row whose last stamped verdict was AVOID goes before the walk spends another
-- query re-confirming it. An AVOID that was true LIM.VERIFY_INTERVAL_SECONDS ago is almost
-- always still true -- the gates that produce it (demand/velocity/liquidity limits) do not
-- move on a 30-second clock -- so the walk's scarce one-query-per-tick budget belongs to rows
-- nothing has looked at yet, not to reconfirming a refusal that hasn't had time to change.
LIM.VERIFY_AVOID_INTERVAL_SECONDS = 120
-- How long a refusal is remembered at all. It used to be for the whole visit: a row refused at
-- one asking price stayed hidden until that price moved, however much the market under it did.
-- Half an hour on it is a question again -- the row comes back and the walk asks it anew -- and
-- the entry itself is let go (see verdictFor and stampVerdict).
LIM.REFUSAL_TTL_SECONDS = 30 * 60
-- The verify walk runs off the same 0.25s ticker as everything else, but the walk itself
-- sorts and filters the whole deals list -- once a second is far more often than a 30s
-- re-check cadence can consume, and four times a second is just wasted work.
LIM.VERIFY_WALK_SECONDS = 1
-- How many items the dormant poll loop watches at once. This, not the arbiter's split, is
-- what shrinks if the cycle proves too slow -- the split only decides who goes first among
-- however many targets there are.
LIM.WATCH_SET_SIZE = 10
-- Per-item floor between rings (stampVerdict): a churning watched item can transition into
-- buyable several times a minute, and every one of those is worth SHOWING, but not worth a
-- separate bell each time. See stampVerdict's own comment for why this is per item, not global.
LIM.RING_FLOOR_SECONDS = 30
-- How long the buy window's main button must have shown what it says before the DEALS key or the
-- mouse wheel may press it (GC.Sniper._PressPrimary). A mouse click is aimed at a button the player
-- is looking at; a key or a wheel is not. On WoW: Forever a wheel bound to the key sent a notch
-- every 15 to 40 ms, and one turn opened the top deal and bid on it 22 ms later (owner's in-game
-- round, 2026-11-28), before anyone could read the price. Half a second is enough to see the
-- window, and a deliberate press is slower than that anyway.
LIM.STEP_SETTLE_SECONDS = 0.5
-- WoW: Forever: the same for a mouse click on BUY in the list, on the row it has just bought from
-- (GC.Sniper._PlanRowBuy): the next lot comes up there under a pointer that has not moved, and the second
-- half of a double click must not buy it. Nobody answers a mark that fast, so a click that means the next
-- lot loses nothing.
LIM.NEXT_SETTLE_SECONDS = 0.2
-- Caps fixes 3e: how long a "your price" ring waits for its row to come on screen (the player
-- on another board or tab, the window closed) before it is dropped. A ring is news; ten minutes
-- on, the row -- still on the board if the cap still holds -- is what says it, and a later
-- sighting of a lot that was never announced queues a fresh ring anyway.
LIM.CAP_PING_WAIT_SECONDS = 600
-- Final review m8: after the player cancels a buy window on a YOUR PRICE item, stop-and-open does
-- not open that item again for this long (every open already waits LIM.RING_FLOOR_SECONDS). In an
-- undercut war under the player's price every repost is news, and each one reopened the window
-- they had just closed. The bell still rings; only the window waits.
LIM.CAP_REOPEN_AFTER_CANCEL_SECONDS = 120

-- Sniper fast loop, phase 1: the book-pass wide-pass cadence and the drill-down queue's
-- per-minute SendSearchQuery budget. See Core/BookPass.lua / Core/DrillQueue.lua.
LIM.WIDE_PASS_SECONDS = 300
LIM.DRILL_PER_MINUTE = 60
-- Whole-market coverage (2026-09-23). How soon the book pass may report again an unchanged floor
-- whose hit the drill queue let go of undrilled (Core/BookPass.lua's Lost), and how many arbiter
-- slots in a row drills may take while a book-pass page waits for one (the pass gets the next).
LIM.REHIT_SECONDS = 120
LIM.DRILL_SHARE = 2
-- How long an item's floor from this session's own browsing is worth telling in its tooltip
-- (GC.Sniper.LiveFloor -> UI/Tooltip.lua's "On the AH now" line).
LIM.LIVE_TOOLTIP_SECONDS = 900

-- Sniper phase 2: how long a sent keys batch may go unanswered before the arbiter stops
-- waiting for it. A batch answers in 200-400ms when it answers at all; this only exists so a
-- browse event that never arrives cannot stop the poll for the rest of the session.
-- A SearchForItemKeys of a hundred keys routinely answers after more than eight seconds. At
-- 8 the wait was written off early, a pass started, and the late answer -- gear rows -- was
-- read as that pass's first page: "full results" at once, zero commodities, pass after pass
-- (20 listings over 10 passes, measured in game), while the Items board kept only the
-- answers that happened to arrive fast.
LIM.KEYS_TIMEOUT_SECONDS = 30
-- The Sell tab's bulk fill is the one owner that stops wanting its answer sooner: its walk
-- stands still for eight seconds (GC.Sell.BulkOutstanding in Services/Sell/Quotes.lua -- keep
-- the two
-- equal) and then searches on, and a search sent over an unanswered keys call cancels its
-- answer. Held for the full thirty, a REFRESH on Sell followed by a switch to Deals kept the
-- board waiting half a minute for rows nobody was going to read.
-- Caps fixes 4a, round 1: the same allowance for ANY batch the tab on screen did not send, while
-- that tab is Sell or BUY -- the two that run searches of their own. A batch still out from the
-- board the player just left (a cap batch, the Items poll's, BUY's) is one the Sell walk now
-- stands still for, and one a BUY hover quote may take the answer of: waited out for thirty
-- seconds it held every keys consumer, and the walk, for half a minute. See _KeysOutstanding.
-- Caps fixes 5i: and the BUY tab's own refresh batch, wherever the player is. The player's hover
-- or click quote waits for it (UI/BuyFrame.lua's quote), so a lost answer held that quote for
-- thirty seconds with nothing on screen.
LIM.KEYS_SELL_TIMEOUT_SECONDS = 8
-- The Items board's own loop: once a poll cycle has visited every target, the next one starts
-- this many seconds later. The cycle used to restart only when a book pass began, and the
-- pass is paused for as long as the Items board is on screen -- so the board polled its set
-- exactly once after a switch and then stood still for the rest of the visit (seen in game
-- 2026-09-15: "sat on Commodities, switched to Items, nothing updated").
LIM.KEYS_CYCLE_BREATHER_SECONDS = 5
-- Caps fixes 4a: the cap poll (GC.Sniper._capPoll) runs on both Deals boards and the Sold tab, so
-- it shares the one keys interlock with everyone who uses it -- the Items board's poll, the BUY
-- refresh, the Sell tab's bulk fill, and Auto's pass, which may not start over an outstanding
-- batch. Each of those asks again at least every 1.25 seconds (the arbiter's own
-- answer-brings-the-next-turn, the auction-house ticker's once-a-second nudge, Auto's one-second
-- settle on a 0.25s tick), so after every cap answer the poll stands aside for longer than that and
-- whoever was kept waiting goes first. It also bounds the poll's share of the throttle to one
-- message per answer plus this.
LIM.CAPS_BATCH_GAP_SECONDS = 2
-- And between two full rounds over the caps it rests longer, as the Items board's own loop does.
LIM.CAPS_ROUND_BREATHER_SECONDS = 5
-- Rounds by speed (the caps' poll): a cap that sells fast (GC.DrillQueue.Fast), was found under
-- its price in the last CHEAP_CAP_SECONDS, or is hot (HOT_SECONDS after a live Check found a deal
-- on it) is asked about every round; the rest every CAP_SLOW_PERIOD-th. Measured in 0.33.0 a
-- round of 407 caps took about 40 s, so a fast cap waited that long to be read again.
LIM.CAP_SLOW_PERIOD = 3
LIM.CHEAP_CAP_SECONDS = 300
LIM.HOT_SECONDS = 600
-- Caps fixes 4a, round 2: the longest a player's Check waits for an unanswered keys batch before
-- it goes anyway (issueRequerySearch). Sent on top of one, it comes back empty -- "listing gone".
-- Final review S2: a batch of a hundred routinely answers after more than eight seconds (see
-- KEYS_TIMEOUT_SECONDS above), so a Check held this long still often goes over one. What stands
-- behind the hold instead: no cap batch starts while the buy window is up or the pointer is on a
-- row (_TrySendCapBatch), and an empty answer to a Check that went over a batch given up is asked
-- once more before it says "gone" (finishRequery). The Check's own timeout (REQUERY_TIMEOUT_SECONDS)
-- is four times this.
LIM.CHECK_HOLD_SECONDS = 2
-- Final review S2 (iii): how many caps one batch of the caps' poll asks about. Blizzard's own
-- ceiling (Core/KeyPoll.lua's MAX_BATCH) and no lower: nothing measured yet says a smaller batch
-- answers faster. `/gc board` logs each cap batch's answer time (GC.Sniper._NoteCapBatch) so this
-- can be tuned on evidence from the client.
LIM.CAPS_BATCH_SIZE = 100
-- How many rare finds (the region payload's U section) the Items board's realm poll asks about,
-- the site's best-ranked first (GC.Data.RareIds). Two batches of a hundred more per round over
-- the T targets, pins and watchlist: about 400 of those plus these.
LIM.RARE_POLL_CAP = 200

local frame           -- lazily created (see createFrame)
local content          -- scroll child frame; module-level so refreshRows() can grow the row pool into it
local rows = {}        -- pooled row widgets, grown lazily up to WIN.ROW_CAP
local dialog           -- the single reusable purchase-confirmation dialog; lazily created (see createDialog)
local deals = {}        -- itemID -> latest watchlist deal shown for it (watchlist mode)
local scanDeals = {}     -- array of deals from the last completed full scan (full-scan mode)
local mode = "watchlist" -- "watchlist" | "fullscan": which backing store sortedDeals() renders
local scanning = false

-- D: top-level Deals/Sell view switcher -- independent of `mode` above (which only picks the
-- watchlist-vs-full-scan backing store WITHIN the Deals view). Default is "deals"; only
-- setView (near createFrame) ever changes it.
local view = "deals"

-- The status line has two dozen writers and no arbiter -- last write wins, and during a scan
-- the per-page progress line lands several times a second. A one-shot answer to a player
-- action (right-click pin, most visibly) was therefore overwritten before it could be read,
-- which made the action itself look dead. setStatus is the arbiter: a write that passes
-- `holdSeconds` claims the line for that long, and held-out writes are DROPPED, not queued --
-- every suppressed writer here is periodic (next page, next poll, next tick re-writes it),
-- so the freshest one after the hold expires is strictly better than a replay of the backlog.
-- One-shot writers that must always land (purchase flow) keep calling SetText directly.
local statusHoldUntil = 0
local function setStatus(text, holdSeconds)
  if not frame then return end
  local now = GetTime()
  if holdSeconds then
    statusHoldUntil = now + holdSeconds
  elseif now < statusHoldUntil then
    return
  end
  frame.status:SetText(text)
end

-- E.2 sortable headers: a click-set override applied on TOP of sortedDeals()'s own order at
-- render time only -- never mutates `deals` or `scanDeals`, so switching modes, rescanning,
-- or a purchase resolving never inherits a stale sort or fights with Evaluate's own order.
-- nil = default (tier rank asc, then profit desc, exactly today's behavior).
local sortOverride = nil        -- { key = "tier"|"pct"|"price"|"profit", desc = true|false }
local sortHeaders = {}          -- sortKey -> { label = FontString, base = string }; filled once by addHeader calls

-- B: import staleness. Printed once per UI session (not per AH visit) the first time the
-- import is found stale on AH open -- reset only by /reload, deliberately not tied to a
-- fresh import landing mid-session (see GC.Sniper.OnAuctionHouseShow).
local staleWarnedThisSession = false
LIM.STALE_YELLOW_SECONDS = 6 * 3600
LIM.STALE_RED_SECONDS = 24 * 3600

-- Full-scan (Auctionator-style incremental browse) state. A full scan pages through
-- C_AuctionHouse's browse results with SendBrowseQuery + RequestMoreBrowseResults until
-- HasFullBrowseResults() reports true. Browse queries carry no server-side cooldown -- there
-- is no timestamp to track, and a scan is always safe to re-run immediately. fullScanToken is
-- bumped on every new scan and on abort so any C_Timer watchdog closures from a
-- superseded/aborted scan become no-ops instead of racing a newer scan's state.
local lastBrowseEventAt = 0        -- time() of the last browse-results event seen for the current scan; armScanWatchdog compares this against each send
local fullScanToken = 0

-- T6 streaming: deals now surface WHILE the scan pages instead of only once
-- HasFullBrowseResults() finally goes true. TWO counters, not one, because
-- GC.FullScan.RowsFromBrowse filters (a browse aggregate with no itemID/minPrice is
-- dropped), so "raw browse entries seen" and "rows produced from them" are different
-- lengths -- conflating them would either re-convert already-converted raw entries or skip
-- some on the next tail slice.
local streamRows = {}      -- rows (RowsFromBrowse's { itemID, count, buyoutStack } shape) accumulated across every page of the CURRENT scan pass
local streamRowsCount = 0  -- #streamRows already handed to EvaluateDelta -- its fromIndex on the next call
-- Each item's best row of the CURRENT pass (GC.FullScan.EvaluateDelta's `best`), which the pass's
-- end evaluates alone (applyFullScanResults), and the rows its pages screened, which the pass's end
-- makes the board's filtered count. Table fields: this file is at its 200-local ceiling.
GC.Sniper._passBest, GC.Sniper._passScreened = {}, 0

-- Purchase-flow bookkeeping. A row is "pinned" (activeItemID[itemID] = true) from the
-- first arming click until the purchase resolves, so refreshRows() never repurposes it
-- mid-flight. pendingAuction tracks in-flight item (non-commodity) buys by auctionID for
-- AUCTION_HOUSE_PURCHASE_COMPLETED lookup; commodityPurchase tracks the single in-flight
-- commodity buy (Blizzard only allows one commodity purchase flow at a time).
local pendingAuction = {}
local activeItemID = {}

-- T6: the pooled row widget currently under the mouse (nil when none). refreshRows() runs
-- far more often once streaming is wired in (every browse page, not just once at scan end),
-- so without this a fast click mid-hover could land after a merge reassigned that screen
-- slot to a different deal. Pinned the same way purchaseStage rows already are: excluded
-- from sortedDeals()'s output (so the frozen deal doesn't ALSO reappear in some other row)
-- and skipped by refreshRows()'s re-stamp loop (so its own content never changes underneath
-- the cursor). Cleared on OnLeave (with an immediate refreshRows() to catch up on whatever
-- it missed while frozen) and on resetAllPurchases() so an AH close can never leave a stale
-- pin across sessions.
local hoveredRow = nil
local commodityPurchase = nil
-- Commodity events do not include an attempt identifier. A cancelled purchase therefore owns a
-- tombstone until a terminal event consumes it (or the AH session resets): a late price update
-- is not terminal and must never make a later Start safe to attribute its terminal event to.
-- A confirmed attempt can use the same tombstone across an AH close, carrying its immutable
-- final quote so a late success can still be recorded exactly rather than guessed.
local commodityDraining = nil

local function drainCommodityPurchase(row)
  local pending = commodityPurchase
  if pending and pending.row == row then
    commodityPurchase = nil
    -- Final money review I1: a Start cancelled before the server answered it still has that
    -- answer coming, and it names no attempt. Released here, the slot let the BUY tab start in the
    -- gap, Core/Init.lua offered the late quote to BUY first, and BUY's CONFIRM lit at a total it
    -- never quoted. So the slot stays this window's -- claim re-stamped, well past the drain's
    -- bound -- until that drain is over (GC.Sniper._EndDrainHold): the late quote consumed here,
    -- a terminal event, a Check of our own that proves nothing more is coming
    -- (GC.Sniper._RetireFencedTombstone), or the timer below. A purchase whose quote had come --
    -- confirmed or not -- has nothing left in flight, and lets go at once as before.
    if pending.priceReceived or pending.confirmed or pending.wasConfirmed then
      if GC.PurchaseSlot then GC.PurchaseSlot.Release("sniper") end
    else
      pending.holdsSlot = true
      if GC.PurchaseSlot then GC.PurchaseSlot.Claim("sniper") end
    end
    commodityDraining = pending
    -- No event token can prove a terminal belongs to this attempt. Stay fail-closed until a
    -- terminal event arrives or the Auction House session resets, even after a price update.
    --
    -- Except that CancelCommoditiesPurchase produces none of the three terminal events, so an
    -- unconfirmed cancellation used to hold this tombstone until the player happened to close
    -- the Auction House -- and every commodity buy in between was refused with "waiting for
    -- previous commodity purchase to settle". Retire it on a timer instead. This is safe only
    -- because the attempt is unconfirmed: ConfirmCommoditiesPurchase was never called, so no
    -- gold moved and no late event can credit a purchase to a later row. The worst a
    -- misattributed late event can now do is cancel a fresh attempt, which is the fail-safe
    -- direction. A CONFIRMED tombstone is never retired here -- its late success must land.
    --
    -- The timer is not the only retirement: onDialogPrimaryClick reads `drainingAt` below and
    -- retires an expired tombstone at the click itself, because a timer that was never armed
    -- (or never ran) is exactly how a Buy stayed refused with the button enabled.
    pending.drainingAt = GetTime()
    if not pending.confirmed then
      C_Timer.After(LIM.DRAIN_TIMEOUT_SECONDS, function()
        if commodityDraining == pending and not pending.confirmed then
          commodityDraining = nil
        end
        GC.Sniper._EndDrainHold(pending) -- the drain's own bound (I1); a no-op once let go
      end)
    end
    return pending
  end
end

-- Retires an unconfirmed tombstone once `attempt` -- a Check whose answer has now landed -- is
-- proof it has nothing left to guard against: the search that answer replies to was sent after
-- the Cancel, so any late quote for the cancelled attempt was delivered ahead of it. Two kinds
-- of attempt are that proof. One OnCommodityPriceUpdated fenced the tombstone on (row + token:
-- the re-check it started, or the drain wait standing in for it). And any Check started while
-- the tombstone was already down (`attempt.afterTombstone`, stamped by startRequery), whatever
-- its token -- in game 2026-09-23 the fence was the only way out, every Check the player started
-- afterwards carried a new token, and the Buy those Checks re-armed was refused with "waiting
-- for previous commodity purchase to settle" and a lit button. Confirmed tombstones are never
-- touched -- their late success still has to land on the attempt that paid.
--
-- One helper for the three places a fenced requery can end: finishRequery (the ordinary case),
-- GC.Sniper._FinishDrainWait (the requery that had to wait for an older search to drain) and
-- the drop in GC.Sniper.OnCommoditySearchResults for a requery that stopped being current before
-- its result arrived -- a board repaint under the dialog does that. That third one used to skip
-- the retirement, and the Buy was refused with "waiting for previous commodity purchase to
-- settle" for the tombstone's whole 20 seconds over a purchase that was cancelled and cost
-- nothing (observed live 2026-09-15, `/gc sniper`: tombstone fenced on token 2, no requery
-- waiting). A field on GC.Sniper rather than a file local: this chunk sits near Lua's 200-local
-- ceiling (see the addon's engineering notes).
function GC.Sniper._RetireFencedTombstone(attempt)
  local tombstone = commodityDraining
  if not (tombstone and attempt) or tombstone.confirmed then return end
  if (tombstone.fenceRow == attempt.row and tombstone.fenceToken == attempt.token)
      or attempt.afterTombstone == tombstone then
    commodityDraining = nil
    GC.Sniper._EndDrainHold(tombstone)
  end
end

-- The end of a drain that held the shared slot (final money review I1, drainCommodityPurchase):
-- the slot goes back, unless a purchase of this window's own has claimed it since -- the claim is
-- that purchase's then, and not the drain's to give away.
function GC.Sniper._EndDrainHold(tombstone)
  if not (tombstone and tombstone.holdsSlot) then return end
  tombstone.holdsSlot = nil
  if GC.PurchaseSlot and not commodityPurchase then GC.PurchaseSlot.Release("sniper") end
end

-- The confirmed commodity purchase still owed its terminal event, or nil -- in flight
-- (commodityPurchase: the window that confirmed it may have been closed with Escape, which a
-- confirmed attempt survives) or carried across an auction house close as a tombstone
-- (commodityDraining). Either way it may already have taken gold, and nothing else may be bought
-- until it has answered (onDialogPrimaryClick). A field, not a local: this chunk sits near Lua's
-- 200-local ceiling.
function GC.Sniper._ConfirmedOwed()
  if commodityDraining and commodityDraining.confirmed then return commodityDraining end
  if commodityPurchase and commodityPurchase.confirmed then return commodityPurchase end
  return nil
end

-- Fix round 2: the rule this window starts by is the addon's, not its own --
-- GC.PurchaseSlot.ConfirmOwed: nothing starts while a purchase EITHER window confirmed (this one,
-- or the BUY tab) is still owed its answer. Returns which window this one waits for, or nil.
-- Without the shared slot loaded (a spec that leaves it out) only this window's own confirm is
-- asked.
--
-- Fix round 3 (review n2): and while the BUY tab holds the slot for a purchase it has started but
-- not confirmed. Its claim is live for exactly as long as that purchase is (BUY's armStall
-- re-stamps it and retires the stage inside the claim's life), and the Buy used to meet it lit and
-- refusing ("finish the pending buy first"); now it waits, dark, like any other purchase in flight,
-- and is handed Refresh when BUY lets go (GC.Sniper._TickOwedHold).
function GC.Sniper._PurchaseOwed()
  local slot = GC.PurchaseSlot
  if not (slot and slot.ConfirmOwed) then return GC.Sniper._ConfirmedOwed() and "sniper" or nil end
  local owed = slot.ConfirmOwed()
  if owed then return owed end
  if slot.Owner and slot.Owner() == "buy" and slot.IsBusy and slot.IsBusy() then return "buy" end
  return nil
end

-- Task-3 buy-after-scan requery. A full-scan deal's snapshot price/auction can be stale
-- (a browse result is a per-itemKey aggregate across every seller, not a resolved auction,
-- and it's a point-in-time snapshot besides), so the FIRST Buy click on one issues a fresh
-- SendSearchQuery instead of arming straight off scanDeals. These two tables are keyed by
-- itemID and live on the FRAME, deliberately separate from the watchlist scanner's own
-- single-slot `pending` state (Core/Scanner.lua), so a requery in flight can never collide
-- with -- or get misrouted into -- an unrelated watchlist scan cycle.
-- Every value below is the exact immutable attempt table
-- `{ row, itemID, token, deal, sent }`, never just a row. Search events are untagged, so a
-- sent attempt that is cancelled or times out moves to requeryDraining until one result event
-- consumes it; no authoritative same-item Check starts while that fence exists.
-- awaitingRequery: itemID -> attempt, from the moment the Check starts until its matching
-- search result arrives. awaitingKeyInfo: itemID -> attempt while item-key info is pending.
-- pendingRequerySend: itemID -> attempt while throttle readiness is pending.
local awaitingRequery = {}
local awaitingKeyInfo = {}
local pendingRequerySend = {}
local requeryDraining = {}
-- A row can be waiting only to consume an older untagged result (rather than waiting for a
-- query of its own). Keep that wait as an exact attempt too, so a retained Live pause has a
-- concrete lifecycle through the drain fence instead of being orphaned on the early return.
GC.Sniper._drainWaitRequery = {}

-- The drain fence for one item, or nil -- and the only way any of this file reads
-- requeryDraining, because the fence has to be able to expire. It is waiting for an untagged
-- search result that a cancelled/timed-out query may still produce; when the auction house
-- simply never answers, that result is never coming, and the fence used to stand for the whole
-- session: one unanswered search and that item could never be checked again, with the board
-- quietly skipping it and the Check button saying "waiting for previous search result to
-- settle" forever. Past LIM.DRAIN_FENCE_SECONDS the wait is older than any reply could be, so
-- it is lifted -- the same bound, for the same reason, as the Sell tab's own DRAIN_MAX_SECONDS.
-- Published as a field rather than a new top-level local: this file is at its 200-local ceiling.
function GC.Sniper._DrainFence(itemID)
  local attempt = requeryDraining[itemID]
  if not attempt then return nil end
  if attempt.drainAt and (GetTime() - attempt.drainAt) > LIM.DRAIN_FENCE_SECONDS then
    requeryDraining[itemID] = nil
    return nil
  end
  return attempt
end

-- Fences an item behind the sent-but-unanswered search `attempt`. Every caller went through
-- `requeryDraining[itemID] = attempt` by hand and none of them stamped a time, which is what
-- made the fence permanent.
function GC.Sniper._FenceDrain(itemID, attempt)
  attempt.drainAt = GetTime()
  requeryDraining[itemID] = attempt
end

-- Task 8 hover pre-warm. Its OWN pending slot, deliberately separate from awaitingRequery
-- above -- that table is row-keyed (a dialog is always open for whichever row it tracks) and
-- can hold many rows worth of state across a session; pre-warm never opens or touches a
-- dialog, and the spec caps it at ONE in flight globally, so a single scalar slot is enough
-- and (critically) keeps the two consumers unambiguous: OnItemSearchResults/
-- OnCommoditySearchResults key their dialog-arming branch off awaitingRequery[itemID] exactly
-- as before, and separately, independently, check prewarmAttempt.itemID == itemID for the pre-warm
-- branch -- a stale/duplicate event can resolve either, both, or neither without the two ever
-- fighting over which one gets to touch the row/dialog (pre-warm's resolver never does).
-- prewarmAttempt: the exact item/token/deal query currently being pre-warmed, or nil. Its deal
-- table receives deal.prewarm only if that exact request receives the result.
-- stamped onto THIS table when the result lands, never looked up fresh by itemID (a full-scan
-- rescan can splice a NEW deal table for the same itemID while a pre-warm is still in flight;
-- stamping the original table, not whatever `deals`/`scanDeals` currently maps the itemID to,
-- is what "leaving the row does not cancel" means in practice -- the result is only ever
-- useful to openDialog via THIS row's THIS deal, not some unrelated later snapshot).
-- Pre-warm has the same untagged-result problem. It has no row, but still uses the exact
-- attempt identity `{ itemID, token, deal, sent }`; retiring a sent warm uses the shared
-- same-item drain fence before a real Check can issue a new authoritative query.
local prewarmAttempt = nil
local prewarmToken = 0
-- fix round 1 M-3: true only while a real Auction House session is live (set/cleared at the
-- very top of OnAuctionHouseShow/OnAuctionHouseClosed below). The Sniper window itself can
-- stay open, or be reopened via /goldcap, with leftover deals from the last visit still
-- rendered/hoverable after AH close -- pre-warm must not fire against those (SendSearchQuery
-- and friends are meaningless, possibly erroring, with no AH session backing them).
local ahOpen = false

GC.Sniper.session = { buys = 0, spent = 0, estProfit = 0 }

-- Sniper v3 §3: Core/AutoScan.lua's pure state machine, wired to the real Full Scan
-- machinery below (actions = { startScan = startFullScan, abortScan = cancelFullScan }) once
-- those exist -- see the `autoScan = GC.AutoScan.New(...)` assignment further down. Forward-
-- declared here, same pattern as `resolvePurchase`/`createRow` above and below, so every
-- call site ABOVE that assignment (applyFullScanResults, armScanWatchdog) can still close
-- over the same module-local upvalue. autoScanTicker drives m:Tick(GetTime()) at ~4Hz while
-- the Auction House is open; nil the rest of the time (C_Timer.NewTicker on AH show,
-- :Cancel() on AH close -- see GC.Sniper.OnAuctionHouseShow/OnAuctionHouseClosed).
local autoScan
local autoScanTicker
-- Slot arbiter. The browse scan, the watch loop and the background verify walk are all
-- BACKGROUND consumers of one throttled search slot; the rotation below hands it round so
-- speeding up any one of them cannot silently stop the other two. Starts on the watch loop --
-- it is the latency-sensitive one, and the browse scan is a marathon either way. The order is
-- the rotation, so it is a table rather than three booleans: adding a fourth consumer must not
-- mean rewriting the arbiter's branching. "sell" is the Sell tab's pricing walk, a member only while
-- the tab is on screen, where the other two stand down (GC.Sniper.OnThrottleReady, step 5).
local SLOT_ORDER = { "watch", "verify", "sell" }
local slotTurn = 1
-- True only for the instant a grant is open. Core/Scanner.lua's advance() reads this through
-- driver.mayScan and will not send outside it, which is what stops it chaining result -> send
-- straight past the arbiter.
local watchGrant = false
-- feedAuto funnels EVERY AutoScan input through one place (instead of bare
-- `autoScan:Input(...)` calls scattered across the file) so the Auto button's label/pulse
-- (refreshAutoButton, assigned once the button itself is built in createFrame) can never
-- drift out of sync with a state transition. Also forward-declared for the same upvalue
-- reason as autoScan.
local feedAuto
-- Timeline entries for `/gc board` (Core/Util.lua's GC.Util.Trace); a no-op in specs that load
-- this file without Util.
local function trace(tag)
  if GC.Util and GC.Util.Trace then GC.Util.Trace(tag) end
end
local refreshAutoButton
-- Assigned below, once the button exists. Driven off the same 0.25s ticker as
-- refreshAutoButton rather than hooked into all six places scanRunning changes,
-- so a transition can never be added without the button following it.
local refreshScanButton
-- Assigned once the refused-rows toggle exists (createFrame). Forward-declared for the same
-- reason the two above are: refreshRows() re-stamps its count on every render, and that runs
-- long before the button is built.
local refreshVerifyButton
-- Assigned once f.sessionText exists (createFrame). Driven off the same 0.25s ticker as the
-- three refresh* functions above -- same "one place drives it" contract, see the ticker's own
-- comment. Deals-only: early-returns when the module-local `view` isn't "deals" so it can't
-- re-Show the text out from under setView's per-view chrome toggle (dealsChrome).
local refreshSessionText
-- Assigned below (it needs refreshRows and flashRow), forward-declared because
-- applyRequeryResult -- which sits above it -- must record what a real Check just found, or a
-- row could sit there advertising a background verdict the player has since disproved.
local stampVerdict
-- Forward-declared for the same reason as stampVerdict above: driver.onObservation is built
-- far above this function's real definition, so the closure needs the local to already exist
-- at closure-creation time or it would silently bind the global of this name (nil) instead.
local evaluateLiveCommodityDeal
-- Forward-declared for the same reason again: applySortOverride (below) now reads the live
-- verdict through GC.BoardRows.Compare, and it is defined above verdictFor's own body.
local verdictFor
-- Live price caps, addon task 6: forward-declared for the same reason as stampVerdict above --
-- refreshRows() (below) drains pendingCapPings through this at the end of every render, but its
-- real body (built on flashRow) is defined far below refreshRows.
local pingNewHotDeals
-- Forward-declared for the same reason again: refreshRows() drains pendingCapPings through this
-- too, and its real body reuses onBuyClick -- the row's own click path -- which is defined far
-- below refreshRows.
local drainCapPings

-- Background verification. itemID -> { unitPrice, at, buyable, status, reason }: what a live
-- Check said about this item the last time one was run for it in the background.
--
-- Keyed by itemID and held HERE rather than stamped on the deal table, because a scan pass
-- replaces every deal table wholesale (FullScan.MergeDeals: the incoming row wins
-- unconditionally), which would throw away a verdict that is still perfectly true. `unitPrice`
-- is what keeps carrying it forward honest: the same item at a different asking price was
-- never verified, so verdictFor refuses to match it.
--
-- This is a rendering hint and nothing more. It never arms, approves or shortcuts a purchase
-- -- clicking a row still runs the same live Check it always did (openDialog -> startRequery),
-- and the purchase calls themselves are protected and reachable only from a hardware click.
local verdicts = {}
-- Live price caps, addon task 6: cap rows waiting to ring, queued by evaluateLiveCommodityDeal/
-- evaluateLiveItemDeal (wherever buildCapDeal puts one on the board) through
-- GC.Sniper._QueueCapPing, and drained by refreshRows() at the end of its own render -- by then
-- the row painting loop has stamped `row.deal` for this pass, so the drain can find the row the
-- deal landed on by table identity -- and by the Auction House ticker.
--
-- Caps fixes 3e: an entry is { deal, at, rung, opened }, at most one per item, and it WAITS:
-- until its row is on screen (the player may be on the other board, another tab, or have the
-- window closed), for no longer than LIM.CAP_PING_WAIT_SECONDS, and only while the row is still
-- on the board. It used to be drained -- announced, floored, rung at nothing -- in the very
-- render that found it.
local pendingCapPings = {}
-- How many of the rows the current render WOULD have shown carry a refusal. Recomputed by
-- renderList on every render and displayed by the toolbar toggle, so a shorter list always
-- comes with the number that explains it.
local refusedCount = 0
-- GetTime() before which tickAutoVerify does not walk the list again -- see LIM.VERIFY_WALK_SECONDS.
local verifyWalkAt = 0

-- New-HOT-deal ping (spec §3): keyed itemID.."@"..unitPrice so a genuinely NEW listing at a
-- NEW price re-pings even for an item that already had an older HOT listing earlier in the
-- same AH session, while a recurring listing at the SAME price across rescans never re-pings.
-- Module-level (not per-scan) and reset only on ahClosed -- see GC.Sniper.OnAuctionHouseClosed
-- -- so consecutive Full Scans/Auto passes within one AH visit don't spam the same deals.
local seenHotDeals = {}

-- Which of the two boards the Deals view is showing: "commodities" (the browse scan's own
-- finds -- region-priced, live-verifiable, the only rows that can ever become BUY) or "items"
-- (the key poll's gear, pets and recipes -- realm-priced, unverified, WATCH-only).
--
-- They were one list until 0.9.2, and one list could not serve both: a realm lead is worth
-- five figures where a reagent flip is worth three, so the shared profit sort put realm rows
-- on top and the shared hundred-row cap then evicted the commodities underneath them --
-- "fewer commodities than before 0.9.0", measured on the owner's own board. Two boards, two
-- caps, two promises.
--
-- Read through here rather than off the setting directly so a save carrying anything else
-- (an older build, a hand-edited SavedVariables) lands on Commodities rather than on a board
-- that does not exist. A function on GC.Sniper, not a new top-level local: this file is at
-- its 200-local ceiling (see the addon's engineering notes).
function GC.Sniper._Board()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return (cfg and cfg.board == "items") and "items" or "commodities"
end

-- Which tab the rail is on ("deals" | "sell" | "sold" | "buy"). The other UI files own their
-- own tab and have no business reading this file's `view` upvalue -- but a tab that competes
-- for the one throttled search slot has to know whether the player is looking at it, and
-- UI/BuyFrame.lua's floor refresh is exactly that. A function on GC.Sniper for the same
-- reason _Board() above is one: this file is at its 200-local ceiling.
function GC.Sniper.CurrentView() return view end

-- How many realm rows the Items board is holding right now -- the number its own chip carries.
function GC.Sniper._RealmCount()
  local count = 0
  for _ in pairs(GC.Sniper._realmDeals or {}) do count = count + 1 end
  return count
end

-- A row's own name: its item, or on WoW: Forever the item and the version the row is priced for
-- (`slot`, GC.ForeverDeals.KeyOf), of which an item may have several on the board. Everything kept
-- per row -- its verdict, its NEW mark, its bell, which row is held under the cursor or the buy
-- window -- is kept by this name; what is one per item stays by the item: the search on its way, a
-- purchase, a pin, a hidden item. A field, not a local: this chunk sits at its 200-local ceiling.
function GC.Sniper._RowKey(deal)
  return deal.slot or deal.itemID
end

local function sortedDeals()
  -- T6: the hovered row's own deal (if any) is excluded here too, same as an
  -- activeItemID-pinned one -- refreshRows() below never re-stamps that row, so if its deal
  -- stayed in `list` it would render TWICE: frozen in its own row and fresh wherever the
  -- rest of the list now ranks it.
  local rowKey = GC.Sniper._RowKey
  local hoveredKey = hoveredRow and hoveredRow.deal and rowKey(hoveredRow.deal)
  -- Same reasoning, second case: refreshRows() also skips any row carrying a purchaseStage, so
  -- an open Check/Buy freezes that row on its deal. activeItemID is NOT a substitute here --
  -- armCheck deliberately releases the pin (so a second Check can be started) while leaving
  -- purchaseStage set, and that is exactly the window in which the item rendered twice.
  -- Built inline rather than as a file-level helper: this chunk is at Lua's 200-local ceiling.
  local frozen = nil
  for i = 1, #rows do
    local frozenDeal = rows[i].purchaseStage and (rows[i].purchaseDeal or rows[i].deal) or nil
    if frozenDeal and frozenDeal.itemID then
      frozen = frozen or {}
      frozen[rowKey(frozenDeal)] = true
    end
  end
  local list = {}
  -- The one membership rule, shared by all three stores below: a deal is on the board unless
  -- its row is frozen under the cursor, under an open Check/Buy, or under a display pin.
  -- A closure inside this function, not a file-level helper: locals declared inside a function
  -- cost nothing against Lua's 200-local chunk ceiling, and this file sits at it.
  -- A purchase under way is of one version: the item's other rows stay on the board (the row it is
  -- of is the frozen one).
  local function renders(deal)
    local key = rowKey(deal)
    return (deal.slot ~= nil or not activeItemID[deal.itemID]) and key ~= hoveredKey
      and not (frozen and frozen[key])
      and not (dialog and dialog.row and dialog.deal and rowKey(dialog.deal) == key)
  end
  -- The NEW marks and "newest first" (Core/BoardNew.lua) are told every row the board's store
  -- holds, the ones held on screen and the refused ones too: left out here, a row under the cursor
  -- would leave the board and come back new. `held` collects them; `done` tells the module and
  -- hands the list back. The time each row is on screen is GC.Sniper._TickNew's.
  local board, held = GC.Sniper._Board(), {}
  local function done()
    if GC.BoardNew then GC.BoardNew.Note(board, held, type(GetTime) == "function" and GetTime() or 0) end
    return list
  end
  -- WoW: Forever: the board is the player's own scan's leads (Core/ForeverDeals.lua), split by
  -- board the same way. The stores below hold nothing there -- GC.DealMath.Measure refuses a
  -- scan value -- so this is not a second source beside them but the only one.
  if GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled() and GC.ForeverDeals then
    for _, deal in ipairs(GC.ForeverDeals.Rows()) do
      if deal.board == board then
        held[#held + 1] = rowKey(deal)
        if renders(deal) then list[#list + 1] = deal end
      end
    end
    return done()
  end
  -- The Items board is the key poll's own store, in BOTH modes. The poll answers about realm
  -- items whether or not a full scan has ever run, so gating this board on `mode` would leave
  -- the player looking at an empty board with rows in hand.
  if board == "items" then
    for itemID, deal in pairs(GC.Sniper._realmDeals or {}) do
      held[#held + 1] = itemID
      if renders(deal) then list[#list + 1] = deal end
    end
    return done()
  end
  if mode == "fullscan" then
    -- Order is not decided here and is not preserved from here: applySortOverride re-sorts
    -- this list off the live verdict (GC.BoardRows.Compare) on every render, so all this loop
    -- owes the caller is membership -- every scanned deal except the ones frozen under the
    -- cursor or a purchase.
    for _, deal in ipairs(scanDeals) do
      held[#held + 1] = deal.itemID
      if renders(deal) then
        list[#list + 1] = deal
      end
    end
    return done()
  end
  for itemID, deal in pairs(deals) do
    held[#held + 1] = itemID
    if renders(deal) then
      list[#list + 1] = deal
    end
  end
  -- Unsorted on purpose: applySortOverride (below) is the one place the board's real order
  -- gets decided now, default view included -- it runs GC.BoardRows.Compare over this list
  -- either way, so sorting it here first would only be thrown away.
  return done()
end

-- Raw comparison value per sortable header (E.2). "Item" has no entry -- it's not sortable,
-- see the addHeader calls. I6: "unit" (per-unit price) is its OWN sort key, independent of
-- "price" (total = unit*qty) -- total's own column (COLUMNS "total") is one of the two
-- responsively-dropped columns (see computeHidden), so without a separate always-visible
-- sort key, sorting the list by price would become unreachable via the header at any window
-- width <=724px. "unit" lives on the never-dropped COLUMNS "unit" column instead.
local SORT_VALUE = {
  -- The column is the VERDICT column now, so clicking its header sorts by what the live check
  -- said -- GC.BoardRows' own bucket order, the same one the default view uses -- and not by
  -- the discovery-time tier, which the row has not shown since the verdict replaced it. The
  -- second argument (whether a live look is already queued for this row) is sampled once per
  -- render by the caller, and so are the row's answer and the one before it (GC.Sniper._OrderBy).
  tier = function(_, pending, verdict, last)
    return GC.BoardRows.Rank(verdict or GC.BoardRows.LastBuy(last), pending)
  end,
  pct = function(deal) return deal.discount end,
  unit = function(deal) return deal.unitPrice end,
  -- What the total and profit cells show (GC.BoardRows.Figures): a checked row's plan, else the
  -- discovery estimate. A cap row's total is what its decision's units cost (buildCapDeal's
  -- capTotal).
  price = function(deal, _, verdict) local _, total = GC.BoardRows.Figures(deal, verdict); return total end,
  profit = function(deal, _, verdict) local _, _, profit = GC.BoardRows.Figures(deal, verdict); return profit end,
  -- ITEM's header: newest first, by when the row came onto the board (Core/BoardNew.lua). Rows
  -- that came together keep the usual order (the comparator's tiebreak).
  new = function(deal) return GC.BoardNew and GC.BoardNew.Since(GC.Sniper._Board(), GC.Sniper._RowKey(deal)) or 0 end,
}

-- Applies the header-click sort override (if any) on a COPY of `list` -- `list` here is
-- already sortedDeals()'s own freshly-built array (never the live `deals`/`scanDeals`
-- tables themselves), and this function copies it again before table.sort besides, so a
-- sort click can never be observed as having mutated either backing store. With no override
-- this is also where the board's DEFAULT order now comes from (Sniper fast loop, phase 1):
-- SAFE before WATCH before UNVERIFIED off the live verdict, GC.BoardRows.Compare -- the same
-- comparator backs the header-click tiebreak below, so ties under any override key never look
-- shuffled relative to the default view either.
local function applySortOverride(list)
  -- The unknown-key bailout returns `list` itself, so allocating the copy above it was work
  -- thrown away on every render that hit it.
  local valueOf = sortOverride and SORT_VALUE[sortOverride.key]
  if sortOverride and not valueOf then return list end -- defensive: onHeaderSortClick never sets an unknown key
  -- Whether a live look is already queued for each row, sampled ONCE per render rather than
  -- inside the comparator, which table.sort calls O(n log n) times over up to a hundred rows.
  -- The verify walk's own window is deliberately NOT folded in: that window is defined BY the
  -- result of this sort, so feeding it back in as an input would rank whoever is already in
  -- the top rows above every unverified row below them -- and so keep them there, permanently,
  -- however much better the row underneath got.
  -- So are each row's answers.
  local copy, pending, stood, last = {}, {}, {}, {}
  for i, deal in ipairs(list) do
    copy[i] = deal
    pending[deal.itemID] = GC.Sniper._drillQueue:Has(deal.itemID)
    stood[deal], last[deal] = GC.Sniper._OrderBy(deal)
  end
  local function usual(a, b)
    return GC.BoardRows.Compare(a, stood[a], pending[a.itemID], b, stood[b], pending[b.itemID], last[a], last[b])
  end
  if not valueOf then
    table.sort(copy, usual)
    return copy
  end
  local desc = sortOverride.desc
  table.sort(copy, function(a, b)
    local va = valueOf(a, pending[a.itemID], stood[a], last[a])
    local vb = valueOf(b, pending[b.itemID], stood[b], last[b])
    if va == vb then return usual(a, b) end
    if desc then return va > vb end
    return va < vb
  end)
  return copy
end

-- Whether refused rows are currently shown. Default is hidden -- the whole point of verifying
-- in the background is that the list stops offering flips a Check has already ruled out.
local function showRefused()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return (cfg and cfg.showRefused) and true or false
end

-- What a click on the toolbar's refused-rows toggle does now, for its tooltip.
function GC.Sniper._RefusedHint()
  if showRefused() then
    return GC.L["The deals the check refused are on the list too, each with the reason. Click to hide them again."]
  end
  return GC.L["Click to see the deals the check refused, each with the reason."]
end

local function isPinned(itemID)
  for _, pin in ipairs(GC.Sniper._WatchPins()) do
    if pin == itemID then return true end
  end
  return false
end

-- Fix batch (stuck-hover freeze): shared by OnEnter/OnLeave's hover pin (createRow, below) and
-- the window's own OnHide -- releases the hover pin and hides the accent painted for it. OnLeave
-- is not reliably delivered when a frame hides under a stationary cursor (see the addon's engineering notes),
-- so OnHide calls this directly rather than counting on OnLeave firing first. Without it, hiding
-- the window (Escape, the title-bar X) while a row was hovered left `hoveredRow` pointing at a
-- pooled row forever: refreshRows() skips a row that still equals hoveredRow, and sortedDeals()
-- also excludes hoveredRow's own itemID from the list -- so that row could neither repaint nor
-- ever show anything else again.
-- A row lit as SELL lights the item in its bar, a gold edge over a faint gold ground (owner, 2026-12-28):
-- the one under the cursor, the keys' pick and the one the buy window is open on.
function GC.Sniper._PaintLight(row)
  local lit = row == hoveredRow or row == GC.Sniper._pickRow or row == GC.Sniper._openRow
  if lit then row.highlight:Show(); row.ring:Show() else row.highlight:Hide(); row.ring:Hide() end
end

local function clearHover()
  if not hoveredRow then return end
  local row = hoveredRow
  -- The row's OnEnter opened an item tooltip, and only its OnLeave ever closed it -- which is
  -- the one script that does not fire on these paths (the window hiding, the auction house
  -- closing). The tooltip was left floating over the screen with nothing under it, and stayed
  -- there until the cursor happened to cross something else that owns one.
  GameTooltip:Hide()
  GC.Sniper._EndInspect(row)
  hoveredRow = nil
  GC.Sniper._PaintLight(row)
end

-- The last unit price any observation reported for this item, so a pinned placeholder shows a
-- real number rather than a dash. Filled by driver.onObservation; nil until the loop has been
-- round the set once, which is why the placeholder must tolerate 0.
local function lastSeenPrice(itemID)
  return GC.Sniper._lastPrice[itemID]
end

-- The verdict that applies to `deal` RIGHT NOW, or nil if it has none.
--
-- Two ways a stored verdict stops applying. A price change voids it outright: what was checked
-- was this item at that asking price, and a fresher scan quoting a different one was never
-- verified. And a SAFE verdict that has gone LIM.VERIFY_TRUST_SECONDS without a refresh stops
-- being advertised -- the row falls back to plain "Check" rather than keep a gold Buy button up
-- on a claim nothing has re-tested. A REFUSAL does not expire that way: refusals come from
-- demand and velocity limits that do not move in two minutes, and expiring them would flicker
-- hidden rows back into the list every couple of minutes for no new information. It lapses on
-- its own, longer clock (LIM.REFUSAL_TTL_SECONDS), and is let go of when it does, so the walk --
-- which reads `verdicts` directly -- sees the same unasked question the board does.
verdictFor = function(deal)
  local v = deal and deal.itemID and verdicts[GC.Sniper._RowKey(deal)]
  if not v then return nil end
  if v.unitPrice ~= deal.unitPrice then return nil end
  if v.buyable and (GetTime() - v.at) > LIM.VERIFY_TRUST_SECONDS then return nil end
  if GC.Sniper._RefusalLapsed(v, GetTime()) then
    verdicts[GC.Sniper._RowKey(deal)] = nil
    return nil
  end
  return v
end

-- A refusal past LIM.REFUSAL_TTL_SECONDS: not buyable, not a realm lot the check found
-- (`unverified`), not the player's own price (`cap`). A deal only the wallet limit refused
-- (`needsGold`) is one too -- it stays on the board, but a "needs" figure half an hour old falls
-- back to an unchecked row rather than standing for the whole visit (review M-2). Not while the
-- player is still reading the Check (`manual`, until GC.Sniper._LeavePane): its verdict is not
-- forgotten under them (review M-1). A field, not a local: this chunk sits near its 200-local
-- ceiling.
-- The cheapest GC.DealCard.LADDER_ROWS levels of a book, copied: the verdict outlives the book.
function GC.Sniper._KeepLevels(levels)
  if type(levels) ~= "table" or #levels == 0 then return nil end
  local sorted = {}
  for i, level in ipairs(levels) do sorted[i] = level end
  table.sort(sorted, function(a, b) return (a.unitPrice or 0) < (b.unitPrice or 0) end)
  local kept = {}
  for i = 1, math.min(#sorted, GC.DealCard and GC.DealCard.LADDER_ROWS or 5) do
    kept[i] = { unitPrice = sorted[i].unitPrice, quantity = sorted[i].quantity }
  end
  return kept
end

-- The check panel's quantity stepper: one more or one less, committed the way a typed quantity is.
function GC.Sniper._StepQty(d, delta)
  local box = d and d.qtyBox
  local eb = box and box.editBox
  if not (eb and box.onCommit) then return end
  eb:SetText(tostring(math.max(1, (tonumber(eb:GetText()) or 1) + delta)))
  box.onCommit(eb)
end

-- What the board offers for `deal` while its live check is on its way, laid out by the panel as
-- the buy it expects (UI/SniperInspector.lua): the board's quantity, cost and profit. Only for a row
-- whose last check the board kept as a buy (`kept`, its gold BUY): the window opens in the layout of
-- the button the row showed, and a row it shows as Check opens as before. nil without a profit.
function GC.Sniper._BoardBuy(deal, kept)
  if type(deal) ~= "table" or not (kept and kept.buyable) then return nil end
  local qty, unit = tonumber(deal.qty), tonumber(deal.unitPrice)
  if not (qty and qty >= 1 and unit and unit > 0 and type(deal.estProfit) == "number" and deal.estProfit > 0) then
    return nil
  end
  return { quantity = qty, entryTotal = tonumber(deal.capTotal) or unit * qty, refUnit = deal.refUnit,
    stressProfit = deal.estProfit, ceiling = deal.ceiling }
end

-- A click on a CHEAPEST LISTINGS row (UI/SniperInspector.lua): the amount set to `units`, every unit
-- up to that row's price, committed as a typed number is, past the player's limits too.
function GC.Sniper._SetQty(d, units)
  local box = d and d.qtyBox
  local eb = box and box.editBox
  if not (eb and box.onCommit and type(units) == "number" and units >= 1) then return end
  eb:SetText(tostring(math.floor(units)))
  box.onCommit(eb)
end

function GC.Sniper._RefusalLapsed(v, now)
  return not v.buyable and not v.unverified and not v.cap and not v.manual
    and (now - v.at) > LIM.REFUSAL_TTL_SECONDS
end

-- The single entry point refreshRows() renders from: sortedDeals()'s own order, with the
-- header-click override (if any) layered on top, and rows a background Check has refused
-- filtered out (unless the toolbar toggle says otherwise).
--
-- The filter is what makes the verify walk work its way DOWN the list: a refused row leaves (it gives
-- its place in the walk up at once, and its place on the screen with the others: GC.Sniper._Leaving),
-- the row beneath it moves into the top LIM.VERIFY_TOP_ROWS, and gets checked in its turn. The
-- count it leaves behind in `refusedCount` is not optional -- a silently shorter list is its
-- own lie, so the toolbar carries the number and the switch to see them.
-- A row the live Check refused, which the board hides until HIDDEN shows it (renderList). A pin, a
-- cap, a Check the player is reading, a lot found under its region reference and a deal only the
-- wallet refused are never among them: see renderList for why each.
-- A gear flip waiting for the gear loop's next read of its class (`waiting`) is not refused either.
local function refusedByCheck(deal, verdict)
  return verdict ~= nil and not verdict.buyable and not verdict.manual and not verdict.unverified
    and not verdict.cap and not verdict.needsGold and not verdict.waiting and not isPinned(deal.itemID)
end
GC.Sniper._RefusedByCheck = function(deal) return refusedByCheck(deal, verdictFor(deal)) end

-- A row the live check has just refused, still in its place, pale (Core/BoardHold.lua): what it was
-- ordered by before, or nil. Not while HIDDEN shows the refused rows: none of them leaves then.
function GC.Sniper._Leaving(deal)
  local held = GC.BoardHold and GC.BoardHold.Of(GC.Sniper._RowKey(deal))
  if not held or showRefused() or not refusedByCheck(deal, verdictFor(deal)) then return nil end
  return held
end

-- What a row is ordered by: the answer it shows and the last one it had (GC.BoardRows.Compare). One on its
-- way out keeps the two it had, and with them its place.
function GC.Sniper._OrderBy(deal)
  local held = GC.Sniper._Leaving(deal)
  if held then return held.stood, held.last end
  return verdictFor(deal), verdicts[GC.Sniper._RowKey(deal)]
end

local function renderList()
  local list = applySortOverride(sortedDeals())
  local show = showRefused()
  local kept = {}
  refusedCount = 0
  local hiddenItems = 0
  -- The rows the player's own "Min discount %" and "Max gold per buy" keep off the board
  -- (GC.DealMath.FiltersAdmit), counted for the empty board's words (GC.Sniper._UpdateEmptyState).
  -- Off the board even under HIDDEN: lowering the setting is what brings them back.
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  GC.Sniper._filteredCount = 0
  for i = 1, #list do
    local deal = list[i]
    local verdict = verdictFor(deal)
    -- A pin that is currently a deal is exempt from the refused-rows filter outright -- no
    -- capacity condition attached. `_IsWatched` alone would be wrong here: it is only true for
    -- items that made the poll set's CAPACITY cut, and a pin squeezed out by capacity is still
    -- a pin.
    local pinned = isPinned(deal.itemID)
    -- `manual` rows are not pruned while the player is reading their Check -- see stampVerdict
    -- and GC.Sniper._LeavePane. And they are not counted either: this number exists to explain
    -- a list that got shorter, and they did not shorten it.
    -- `unverified` rows are not pruned and not counted either, for the same reason `manual`
    -- ones are not: a realm lot the check found under its region reference did not shorten
    -- this list, it is one of the things ON it (see stampVerdict).
    -- Final review: a CAP row is kept explicitly, not by luck. Today a cap verdict happens to
    -- carry `unverified` (a realm cap) or `buyable` (a commodity cap), so it survived the
    -- filter as a side effect of two unrelated flags -- and a cap decision that ever stops
    -- setting either would silently vanish from the board. A cap is the player's own standing
    -- instruction: whatever its status, it is never one of the rows the live check refused.
    -- A deal only the wallet limit refused is not one of them either, background or manual: it
    -- passed every other gate and needs gold, not hiding (owner report 2026-09-24 -- with no gold
    -- on the character, every row went to Hidden and the market read as empty).
    -- An item the player hid from its check panel (HIDE ITEM) leaves the board the same way, and
    -- the same toggle brings it back; it is counted on its own, never as one the check refused.
    if GC.Sniper._ItemHidden(deal.itemID) and not pinned then
      hiddenItems = hiddenItems + 1
      if show then kept[#kept + 1] = deal end
    elseif GC.DealMath and not GC.DealMath.FiltersAdmit(deal, cfg) then
      GC.Sniper._filteredCount = GC.Sniper._filteredCount + 1
    elseif refusedByCheck(deal, verdict) and not GC.Sniper._Leaving(deal) then
      refusedCount = refusedCount + 1
      if show then kept[#kept + 1] = deal end
    else
      kept[#kept + 1] = deal
    end
  end

  -- A pin whose item is no longer a deal still gets a row -- dimmed, below everything, with
  -- its live price and no profit. Without this a pin is a roach motel: ApplyLiveObservation
  -- drops an item that stops qualifying, and an invisible pin cannot be right-clicked off.
  -- It is also the thing worth watching: what the item you are watching costs right now.
  --
  -- On the board the pin's own item belongs to, and only there (0.9.2): a pinned piece of gear
  -- placed a dimmed twin on the Commodities board, which is exactly the mixing the two boards
  -- exist to end, and it is still right-clickable off wherever it does appear. An item nothing
  -- knows a realm reference for counts as a commodity here -- the same default the rest of the
  -- board reads it as.
  local itemsBoard = GC.Sniper._Board() == "items"
  for _, itemID in ipairs(GC.Sniper._WatchPins()) do
    local realmPin = (GC.Sniper._RealmValue and GC.Sniper._RealmValue(itemID)) ~= nil
    local present = realmPin ~= itemsBoard -- "already handled": it belongs to the other board
    for i = 1, #kept do
      if kept[i].itemID == itemID then present = true; break end
    end
    -- The hovered row counts as present. sortedDeals() excludes the item under the cursor
    -- (its row is frozen so the deal cannot change beneath a click), so a pinned item being
    -- hovered is missing from `kept` for that reason alone -- and appending a placeholder for
    -- it here rendered the SAME item twice: the frozen real row under the cursor plus a
    -- dimmed "Watching" twin below it, for as long as the mouse sat still.
    if not present and hoveredRow and hoveredRow.deal
        and hoveredRow.deal.itemID == itemID and hoveredRow:IsShown() then
      present = true
    end
    if not present then
      local lastPrice = lastSeenPrice(itemID)
      -- `_lastPrice` is wiped on every AH close (see OnAuctionHouseClosed), so a fresh session
      -- has no observation for a pin nothing has polled yet. `unitPrice = 0` stays the sentinel
      -- in the table -- `priceUnknown` is what setRowDeal checks before it will render that as
      -- a real number, so a session-old pin never shows a fabricated 0-copper price.
      --
      -- What the market says about it is figured the way every other row's is
      -- (GC.DealMath.Measure), off the price and quantity the watch loop last saw -- against the
      -- region reference on the Items board, the imported value on Commodities. `measured` nil
      -- (no market, or nothing seen) leaves the cells to say nothing, as before; `qtyKnown`
      -- likewise for the total. In game 2026-09-23 every pinned row showed its unit and dashes.
      local lastQty = lastPrice and GC.Sniper._lastQty[itemID] or nil
      local value = realmPin and GC.Sniper._RealmValue(itemID)
        or (GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(itemID))
      local measured = lastPrice and lastQty and GC.DealMath and GC.DealMath.Measure(lastPrice, lastQty, value) or nil
      kept[#kept + 1] = { itemID = itemID, pinPlaceholder = true, unitPrice = lastPrice or 0,
        qty = lastQty or 1, qtyKnown = lastQty ~= nil, mv = measured and value.mv or nil,
        profit = measured and measured.profit or 0, discount = measured and measured.discount or 0,
        marketKnown = measured ~= nil,
        tier = "WATCH", action = "Check", priceUnknown = lastPrice == nil }
    end
  end

  -- A pin is a standing instruction and outranks the automatic list -- exactly how
  -- WatchSet.Select already reserves pins ahead of the poll set's own capacity, pins first,
  -- then everything else. Two reasons this partition is unconditional, not only past the
  -- row cap. Past the cap it is survival: refreshRows only renders list[1..WIN.ROW_CAP], and
  -- a pin truncated away has no row and so can never be right-clicked off (see clearDeals).
  -- Below the cap it is feedback: the one thing a right-click visibly does RIGHT NOW is move
  -- the row to the top of the board -- the watched items live in one fixed place instead of
  -- wherever the profit sort happens to put them, and the pin action stops reading as dead.
  -- The partition is stable, so relative order within each half is untouched.
  local pinnedRows, otherRows = {}, {}
  for i = 1, #kept do
    local entry = kept[i]
    if isPinned(entry.itemID) then
      pinnedRows[#pinnedRows + 1] = entry
    else
      otherRows[#otherRows + 1] = entry
    end
  end
  for i = 1, #otherRows do pinnedRows[#pinnedRows + 1] = otherRows[i] end

  -- Which rows may say "…" (something is checking this). Exactly two things check a row: the
  -- drill queue, which holds a specific item at a specific floor, and the verify walk, which
  -- only ever reaches the top LIM.VERIFY_TOP_ROWS of THIS list (see stepVerifyWalk, which
  -- calls renderList and slices the same way). Every other row is simply not being looked at,
  -- and the board used to promise all of them a check that was never coming. A pin placeholder
  -- is excluded because the walk skips it outright -- there is no price on it to verify.
  -- Published as a table field rather than a new top-level local: this file is at its
  -- 200-local ceiling (see the addon's engineering notes).
  -- The walk's reach is GC.Sniper._VerifySlice (defined beside stepVerifyWalk, which slices
  -- the very same way): its top rows per kind, not the top rows of the list as a whole.
  local pendingRows = {}
  local inSlice = {}
  if GC.Sniper._VerifySlice then
    local slice = GC.Sniper._VerifySlice(pinnedRows)
    -- Published for stepVerifyWalk, which needs this exact list and used to build it again
    -- itself -- a whole filter, sort and partition of the board plus one item-key lookup per
    -- row, every time the throttle offered it a slot, for a list this render had just finished
    -- computing. Every change to the board goes through refreshRows, and refreshRows is what
    -- calls this, so the published slice is never older than the board it describes.
    GC.Sniper._verifySlice = slice
    for i = 1, #slice do inSlice[GC.Sniper._RowKey(slice[i])] = true end
  end
  for i = 1, #pinnedRows do
    local entry = pinnedRows[i]
    if not entry.pinPlaceholder
        and (inSlice[GC.Sniper._RowKey(entry)] or GC.Sniper._drillQueue:Has(entry.itemID)) then
      pendingRows[GC.Sniper._RowKey(entry)] = true
    end
  end
  GC.Sniper._pendingRows = pendingRows
  GC.Sniper._hiddenItemCount = hiddenItems

  return pinnedRows
end

-- Items the player hid from the board from their check panel (HIDE ITEM), saved with the
-- settings. The board's Hidden toggle shows them again, and the panel's button un-hides one.
function GC.Sniper._ItemHidden(itemID)
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return (itemID and cfg and cfg.hiddenItems and cfg.hiddenItems[itemID]) and true or false
end


-- Dim suffix appended after the (possibly quality-colored) item name; a separate color code
-- of its own so it never inherits the name's quality color.
--
-- Fix 1 (honest quantity display): `deal.qty` is a SUGGESTED flip size (FullScan.RowsFromBrowse
-- caps it well below what the market actually holds -- see that file's own comment), not the
-- lot size -- rendering it bare as "x200" reads as "that's all there is" when the board might
-- really carry 1646. Whenever `avail` (the real total) is known and bigger than qty, show
-- both so the number in the suffix stops implying a scarcity that isn't real. `qty` is the
-- quantity the row shows (GC.BoardRows.Figures): a checked row's planned buy, else deal.qty.
local function qtySuffix(deal, qty)
  -- WoW: Forever's ITEMS rows say how many are up in the line under the name (GC.Sniper._UpInNotes).
  if GC.Sniper._UpInNotes and GC.Sniper._UpInNotes(deal) then return "" end
  qty = qty or deal.qty
  if deal.avail and deal.avail > qty then
    return GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, (" x%d of %d"):format(qty, deal.avail))
  end
  if qty and qty > 1 then
    return GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, (" x%d"):format(qty))
  end
  return ""
end

-- ---------------------------------------------------------------------------
-- Sniper v3 column grid. One table drives BOTH the header row and every pooled deal row
-- (createHeaderRow/createRow below) -- widths/order can never drift out of alignment with
-- each other, and (new for T5) a window WIDTH resize re-flows every column automatically:
-- anchorColumns chains each fixed column's RIGHT edge to the previous one's LEFT edge (or the
-- container's own RIGHT edge for the first), right-to-left, off a `container` that itself
-- tracks the frame's live width -- so nothing here ever needs a recomputed pixel offset.
--
-- `optional = true` (total, trend) marks the two columns that responsively drop when the item
-- (flex) column's own implied width would otherwise fall below its min -- see computeHidden
-- below. Both stay reachable in the buy dialog's own price grid (unit/total/trend each have
-- their own grid row there) whenever they're hidden from the list, so no information is lost,
-- only a glance-at-the-list convenience.
-- ---------------------------------------------------------------------------
local COLUMNS = {
  { key = "item",   flex = true, min = 180 },
  -- 80, not the 48 it shipped with (and not the 72 it grew to first). 48 was sized for a
  -- four-letter tier pill (HOT/GOOD/WATCH/SUSPECT); the cell now carries the live verdict,
  -- and GC.BoardRows.Label floors SAFE's money to whole gold (never "61g35s" -- see
  -- Core/BoardRows.lua), so its longest realistic form is "SAFE +9999g" -- eleven characters,
  -- which at this project's measured ~6px per mono character (see spec/button_label_width_
  -- spec.lua for where that figure comes from) needs about 66px of text plus the 11px the
  -- TierMark's dot and its gap take: 77px, over the 72px this column shipped with. 80 leaves
  -- 2px of the usual clearance. The 32px comes out of the flexible item column, which has 180
  -- to give. Theme.TierMark bounds its own FontString to these edges besides, so a longer
  -- translation clips inside the cell instead of painting across the discount and price
  -- columns beside it -- which is exactly what the old "WATCH <whole sentence>" label did.
  { key = "tier",   w = 80 },
  { key = "disc",   w = 56,  num = true, size = 15, bold = true },
  { key = "unit",   w = 76,  num = true, size = 12 },
  { key = "total",  w = 84,  num = true, size = 12, optional = true, drop = 180 },
  { key = "profit", w = 84,  num = true, size = 13, bold = true },
  { key = "trend",  w = 44,  num = true, size = 11, optional = true, drop = 150 },
  -- WoW: Forever in TREND's place (UI/SniperFrame_Camelot.lua): units a day, and how many lots sell
  -- under it, dim; each line fits the column in every language (spec/forever_deals_sells_spec.lua).
  -- Retail never draws it (GC.Sniper._noColumns).
  -- It keeps the item 120px, not 150: the docked auction house (792px) has room for it then.
  { key = "sells",  w = 100, num = true, size = 9, optional = true, drop = 120, lines = 2 },
  -- 64, not the 52 it shipped with. 52 was sized for English -- "Check" is five characters --
  -- and every other language's word for it is eight or nine, so the label drew straight across
  -- the profit figure to its left in nine of the eleven locales. Theme.Button now clips a label
  -- to its own button rather than letting it paint outside, but clipping "Comprobar" to fit 52
  -- is not a fix either; 64 holds the longest of them with the translations shortened to match
  -- (spec/button_label_width_spec.lua carries the budget). The 12px comes out of the flexible
  -- item column, which has 180 to give.
  { key = "buy",    w = 64 },
}

-- Anchors every VISIBLE fixed COLUMNS entry's RIGHT edge right-to-left off `container`'s own
-- RIGHT edge; any entry present in `hidden` (a set of COLUMNS.key -> true) is Hidden and
-- skipped from the chain entirely -- the next visible column simply anchors past it, so
-- dropping/restoring a column never leaves a gap-shaped hole. `cellFor(col)` returns the
-- ALREADY-BUILT widget for `col` (built once, up front -- see buildRowCell/buildHeaderCell)
-- so re-running this on a resize only re-anchors/shows/hides, never re-creates widgets.
-- Returns the flex ("item") column's anchor pair -- {frame, point} -- for the caller to anchor
-- the item content's RIGHT edge to, since item has no single themed cell of its own
-- (createRow/createHeaderRow build icon+name directly).
local function anchorColumns(container, hidden, cellFor)
  local prev, prevPoint = container, "RIGHT"
  local flexAnchor
  for i = #COLUMNS, 1, -1 do
    local col = COLUMNS[i]
    if col.flex then
      flexAnchor = { frame = prev, point = prevPoint }
    else
      local cell = cellFor(col)
      if hidden[col.key] then
        cell:Hide()
      else
        cell:Show()
        cell:ClearAllPoints()
        cell:SetWidth(col.w)
        if prevPoint == "RIGHT" then
          cell:SetPoint("RIGHT", prev, "RIGHT")
        else
          cell:SetPoint("RIGHT", prev, "LEFT", -Theme.pad.s, 0)
        end
        prev, prevPoint = cell, "LEFT"
      end
    end
  end
  return flexAnchor
end

-- Column key -> row widget field name, for the plain numeric cells (tier/buy build their
-- own typed widgets directly in buildRowCell below).
local NUM_FIELD = { disc = "discountText", unit = "unitText", total = "priceText", profit = "profitText", trend = "trendText",
  sells = "sellsText" }

-- ---------------------------------------------------------------------------
-- Sniper v3 responsive column drop. OPTIONAL_KEYS lists the `optional` COLUMNS entries in
-- table order (total, then trend) -- that order IS the drop priority (data-driven off COLUMNS
-- itself, not a hard-coded `if col.key == "total"`), and DROP_THRESHOLDS[i] is the item-column
-- width below which OPTIONAL_KEYS[i] hides. computeHidden recomputes from scratch on every
-- width sample rather than tracking incremental state, so re-showing a column as the window
-- grows back is just the same rule read the other way (trend re-appears before total, simply
-- because it was the last one dropped and its own threshold is the first one no longer failed).
-- ---------------------------------------------------------------------------
local OPTIONAL_KEYS, DROP_THRESHOLDS = {}, {}
for _, col in ipairs(COLUMNS) do
  if col.optional then
    OPTIONAL_KEYS[#OPTIONAL_KEYS + 1] = col.key
    DROP_THRESHOLDS[#OPTIONAL_KEYS] = col.drop
  end
end
-- While the check panel is open, in this order, once the optional ones are gone: SELLS (the open
-- panel's SOLD THIS WEEK says it), the discount (the profit beside it says more), the verdict word
-- (the open panel says it in full), the unit price (the panel's ladder lists it). See
-- WIN.PANEL_ITEM_MIN.
local PANEL_DROP_KEYS = { "sells", "disc", "tier", "unit" }

-- Fixed pixel budget (every VISIBLE fixed column's width, plus one Theme.pad.s gap per visible
-- fixed column -- anchorColumns puts exactly one gap in front of each: the outer name-to-
-- first-column gap for the first one, an inter-column gap for every other one) for the columns
-- NOT in `hidden`. containerWidth minus this budget IS the item (flex) column's own implied
-- width: the icon and name both live inside that flex zone, so COLUMNS.item.min is measured
-- against the whole zone, not the name text alone.
local function fixedColumnBudget(hidden)
  local sum, visible = 0, 0
  for _, col in ipairs(COLUMNS) do
    if not col.flex and not hidden[col.key] then
      sum = sum + col.w
      visible = visible + 1
    end
  end
  return sum + visible * Theme.pad.s
end

-- The columns a game has nothing to fill: retail has no SELLS (WoW: Forever's sales tape), and
-- UI/SniperFrame_Camelot.lua swaps it for TREND there.
GC.Sniper._noColumns = { sells = true }

local function computeHidden(containerWidth, panelOpen)
  local hidden = {}
  -- A game with nothing to fill a column never draws it (GC.Sniper._noColumns, set by a TOC-selected
  -- file): WoW: Forever has no trend source, and TREND read "-" on every row (owner, 2026-12-01).
  for key in pairs(GC.Sniper._noColumns or {}) do hidden[key] = true end
  local dropAt = GC.Sniper._dropAt or {}
  for i, key in ipairs(OPTIONAL_KEYS) do
    if not hidden[key] and containerWidth - fixedColumnBudget(hidden) < (dropAt[key] or DROP_THRESHOLDS[i]) then
      hidden[key] = true
    end
  end
  if panelOpen then
    for _, key in ipairs(PANEL_DROP_KEYS) do
      if containerWidth - fixedColumnBudget(hidden) < WIN.PANEL_ITEM_MIN then hidden[key] = true end
    end
  end
  return hidden
end

-- For the specs: the columns a list `containerWidth` wide leaves out, the check panel open or not.
function GC.Sniper._HiddenColumns(containerWidth, panelOpen)
  return computeHidden(containerWidth, panelOpen)
end

local function sameHidden(a, b)
  for _, col in ipairs(COLUMNS) do
    if (not a[col.key]) ~= (not b[col.key]) then return false end
  end
  return true
end

-- Current drop state, shared by the header row and every pooled deal row -- recomputed by
-- applyColumnVisibility (below createRow) whenever the scroll/content width changes.
local hiddenColumns = {}

-- itemID -> { icon, named } once setRowDeal has resolved a name/icon through Item:ContinueOnItemLoad.
-- A quality-colored name and icon are properties of the ITEM, never of a particular deal on it,
-- so a tiered reagent's second sighting (a fresh price, a different row slot, a later render)
-- never needs its own Item object, its own closure, or its own Theme.QualityMarkup tooltip scan.
local nameIconCache = {}

local function setRowDeal(row, deal)
  -- (fix round 1, M3) A pooled row's ping flash must not migrate onto whatever deal gets
  -- reassigned into this same screen slot on the next refresh -- Stop() doesn't fire
  -- OnFinished (that only runs on natural completion), so the flash/alpha reset that
  -- normally happens there has to be done explicitly here too. Only stops on an itemID
  -- CHANGE -- the same item re-stamped with a fresher price (still mid-flash) keeps flashing.
  if row.flashAnim and row.deal and GC.Sniper._RowKey(row.deal) ~= GC.Sniper._RowKey(deal) then
    row.flashAnim:Stop()
    row.flash:Hide()
    row.flash:SetAlpha(1)
    -- A press that never saw its OnLeave (rows hidden programmatically) must not
    -- carry over to the item that takes this row next.
    row.leftPressed = nil
  end
  row.deal = deal
  -- The Items board's own entries -- a section header, an empty section's line, a Rare finds row
  -- (Core/ItemsBoard.lua) -- are not deals: nothing to check, buy or pin.
  if deal.kind then return GC.Sniper._PaintBoardEntry(row, deal) end
  -- What the background Check found, if anything. Gold "Buy" is reserved for a row a live
  -- Check has actually approved; an unverified row is a plain ghost "Check", exactly the
  -- two-click flow it always was. Neither label changes what the click DOES: openDialog still
  -- re-verifies live before anything can arm, so an aged hint can only cost a beat, never gold.
  local verdict = verdictFor(deal)
  local pinned = isPinned(deal.itemID)
  local value = GC.Data.GetItemValue(deal.itemID)
  local trend = value and value.trend
  local sells = GC.Sniper._SellsCell(deal)
  -- The Items board's lines under the name: the collection mark, how often a flip sells.
  local notes = GC.Sniper._RowNotes(deal)
  local newMark = GC.Sniper._NewMark(deal)
  -- What the quantity, total and profit cells say: a live Check's plan once there is one, else
  -- discovery's estimate (GC.BoardRows.Figures). A watched placeholder is not a deal, and its
  -- cells below keep their own rules.
  local qty, total, profit = deal.qty, nil, deal.profit
  local unit, measured = deal.unitPrice, nil
  if not deal.pinPlaceholder then qty, total, profit, measured = GC.BoardRows.Figures(deal, verdict) end
  -- WoW: Forever: one lot's unit price is its price. A Check that found a lot put up for less since the
  -- browse left the row saying two ("4s", "3s 95c"; the owner, 2026-12-17).
  if deal.forever and measured and qty == 1 then unit = total end
  -- A market row's cell shows the target, sold at the AH value; the stress exit it is admitted
  -- and sorted by is on its card and in its panel (Core/DealCard.lua Targets, 2026-11-21). One a Check
  -- refused shows the figure it was refused for: the target stood over the minimum it is said to be under.
  local DC = not deal.pinPlaceholder and GC.DealCard or nil
  local targets = DC and not (measured and DC.Refused(verdict)) and DC.Targets(deal, verdict) or nil
  if targets and targets.upside > 0 then profit = targets.upside end
  -- WoW: Forever: BUY in the list has bid on the row's lot, or waits for its answer.
  local busy = GC.Sniper._RowBusy(row, deal)
  local leaving = GC.Sniper._Leaving(deal) ~= nil

  -- refreshRows runs on every browse page while a full scan streams, on every watch-loop
  -- observation, on every verdict stamp, and off the 0.25s ticker -- with up to WIN.ROW_CAP
  -- rows that is a fresh Item object, a fresh ContinueOnItemLoad closure and a Theme.QualityMarkup
  -- tooltip scan per row, several times a second, even for a row whose content never moved.
  -- Skip the whole repaint once nothing the player can actually see has changed since this row
  -- slot was last stamped -- every field folded into `sig` drives a visible pixel below,
  -- including ones the verdict/pin/trend systems can change out from under an unchanged `deal`
  -- object, so this is a value comparison, never an identity (`deal1 == deal2`) one. A hidden
  -- row (pooled slot reused after sitting empty) always falls through and repaints regardless --
  -- otherwise a row that goes empty and comes back showing the exact same deal would stay
  -- invisible, `row:Show()` below being the one thing the skip must never skip.
  local sig = table.concat({
    GC.Sniper._RowKey(deal), deal.unitPrice, qty, tostring(deal.avail), tostring(total),
    (GC.Sniper._pendingRows or {})[GC.Sniper._RowKey(deal)] and 1 or 0, profit, tostring(deal.discount),
    (verdict and verdict.unverified) and 1 or 0, GC.BoardRows.Bucket(verdict),
    deal.pinPlaceholder and 1 or 0, deal.priceUnknown and 1 or 0, tostring(deal.action),
    pinned and 1 or 0, (verdict and verdict.status) or "", (verdict and verdict.buyable) and 1 or 0,
    (verdict and verdict.reason) or "", (verdict and verdict.stressProfit) or "",
    tostring(trend), tostring(sells),
    -- Live price caps, addon task 6: a cap-bucket transition or a changed group/price at the
    -- SAME unitPrice+profit (a re-Adopt from the site swapping which group owns this item)
    -- moves the CAP tier chip and the row subtitle -- neither is covered by anything above.
    (verdict and verdict.cap) and 1 or 0, tostring(deal.capGroup),
    -- A cap turning into a followed group's (or back) moves the chip between YOUR PRICE and GROUP.
    tostring(verdict and verdict.followed),
    -- A cap row's total can move while its cheapest level and quantity do not.
    tostring(deal.capTotal),
    -- What a buy only the wallet limit refused needs moves the verdict cell on its own.
    tostring(verdict and verdict.needsGold),
    -- WoW: Forever: the kind and ceiling drive the chip and the name suffix.
    tostring(deal.forever), tostring(deal.ceiling),
    -- The version a row is priced for names it (GC.Sniper._DealVersion): another version of the
    -- item at the same price, or its name arriving after the row was first drawn, renames the row.
    tostring((GC.Sniper._DealVersion(deal))),
    -- A collection change (GC.Collection.OnChange) moves the mark with nothing else moving.
    notes,
    -- NEW comes off a row whose deal did not move.
    newMark,
    -- A bid from the list, and a press waiting for the lot's answer, come and go the same way.
    tostring(busy), leaving and 1 or 0,
  }, "|")
  if row._dealSig == sig and row:IsShown() then
    return
  end
  row._dealSig = sig

  if deal.pinPlaceholder then
    -- Nothing to buy here -- this is a pin that has fallen out of the deals list, not a deal.
    -- The first in-game pass shipped this as a disabled ghost button labeled "Watching", and it
    -- read as a broken control -- a button that looks clickable but never responds. A watched
    -- item that is not currently a deal is information, not an action, so the row hides the
    -- button entirely instead of faking one that does nothing; the name gets a dim suffix
    -- (below) and OnEnter's tooltip spells it out. Hiding row.buy also does double duty: this
    -- row's own left-click handler (below) only fires when `row.buy:IsShown() and
    -- row.buy:IsEnabled()`, so a hidden button already makes the whole row un-clickable with no
    -- second guard needed.
    --
    -- Hide() alone is not enough: a column re-layout (applyColumnVisibility, triggered e.g. by
    -- the check panel opening/closing) re-runs anchorColumns over every pooled row, and
    -- anchorColumns unconditionally cell:Show()s every VISIBLE fixed column -- including this
    -- one, since "buy" is a fixed column, never one of the responsive optional ones a re-layout
    -- can drop. Disable() keeps the button inert even where layoutRow's own placeholder re-Hide
    -- (below) is bypassed or raced.
    row.buy:Hide()
    row.buy:Disable()
    row:SetAlpha(0.55)
  else
    row:SetAlpha(leaving and WIN.LEAVING_ALPHA or 1)
    row.buy:Show() -- undo the placeholder branch's Hide() for a pooled row reused after a placeholder
    row.buy:Enable()
    -- A lot the Check would buy (GC.BoardRows.Bucket's BUY) reads Buy too; the click opens the check
    -- panel with Buy armed, as for any other row.
    if verdict and (verdict.buyable or GC.BoardRows.Bucket(verdict) == "BUY") then
      row.buy:SetLabel(GC.L["Buy"])
      row.buy:SetVariant("primary")
    elseif verdict and verdict.needsGold then
      -- A deal the character cannot pay for yet: the cell says what it needs, and this opens
      -- the pane that says the rest. Not the engine's AVOID, which is the refusal it is not.
      row.buy:SetLabel(GC.L["Check"])
      row.buy:SetVariant("ghost")
    elseif verdict and not leaving and not verdict.waiting then
      -- Only reachable with the toolbar toggle showing refused rows; the status is the engine's
      -- own word for it, and the row tooltip (createRow's OnEnter) carries the reason. A row on its way
      -- out (GC.Sniper._Leaving) keeps its Check: the row goes pale, and nothing else on it moves. So does
      -- one that waits for the next read of its market (`waiting`): nothing has refused it.
      row.buy:SetLabel(verdict.status or GC.L["Avoid"])
      row.buy:SetVariant("ghost")
    else
      row.buy:SetLabel(deal.action or GC.L["Check"])
      row.buy:SetVariant("ghost")
    end
    if busy then
      row.buy:SetLabel("...")
      if busy == "bid" then row.buy:Disable() end
    end
  end
  -- The left rail is the row's state edge, and "the watch loop is polling this" is a state that
  -- has to be readable while you are looking somewhere else. Without it, right-clicking a row
  -- that is still a deal changed nothing visible at all -- the pin only became apparent later,
  -- when the item fell out of the list and reappeared as a "Watching" placeholder, which reads
  -- as the addon doing something on its own.
  --
  -- The rail is a watched row's alone: the cursor's has its gold edge (GC.Sniper._PaintLight).
  if pinned then
    row.rail:SetColorTexture(Theme.color.watch[1], Theme.color.watch[2], Theme.color.watch[3])
    row.rail:Show()
    row.pinBg:Show()
  else
    row.rail:Hide()
    row.pinBg:Hide()
  end
  local verdictColor
  if verdict and (verdict.buyable or GC.BoardRows.Bucket(verdict) == "BUY") then
    verdictColor = Theme.color.green
  elseif verdict and verdict.needsGold then
    verdictColor = Theme.color.gold
  elseif verdict then
    verdictColor = Theme.tier.WATCH
  else
    verdictColor = Theme.color.fgDim
  end
  -- WoW: Forever: the chip says which kind the row is -- green for a vendor deal, amber for a
  -- market one, the riskier of the two -- before a Check and after one that said SAFE. Only a
  -- refusal speaks instead. The background verify walk answers every row on the board within
  -- seconds, so "SAFE +31c" used to replace the kind on all of them, and a 2% "Below vendor" row
  -- read as a retail verdict (owner, beta 2026-09-27). The Buy button already says a row is
  -- buyable, and the PROFIT cell carries the figure.
  --
  -- An Items-board lot whose Check armed Buy (`unverified`: WATCH with a candidate) is not a
  -- refusal either: it read WATCH, and the player took the board's one row ready to buy for one
  -- still waiting on its Check (owner, 2026-11-23, "Deanship Claymore ... WATCH").
  local chip = GC.BoardRows.Label(verdict, (GC.Sniper._pendingRows or {})[GC.Sniper._RowKey(deal)])
  local underMarket = false
  if deal.forever and (not verdict or verdict.buyable or verdict.unverified) then
    -- A row of an item in a group the player follows says so (GC.Sniper._GroupNote has the rest);
    -- its kind is in the tooltip.
    chip = deal.capFollowed and GC.L["GROUP"] or GC.Sniper._ForeverLabel(deal.forever)
    underMarket = not deal.capFollowed and (deal.forever == "market" or deal.forever == "gearflip")
    verdictColor = (deal.forever == "market" or deal.forever == "gearflip") and Theme.color.gold or Theme.color.green
  end
  if busy == "bid" then chip, verdictColor, underMarket = GC.L["Buying"], Theme.color.gold, false end
  row.tierChip:SetLabel(chip, verdictColor)
  -- A game that draws no VERDICT column says the chip first in the line under the name instead, all
  -- but "Under market": DISC says how far under the market, in the same gold, and on the ITEMS board
  -- the words stood on every row (owner, 2026-12-28). "Below vendor", a refusal, Buying are said. A refusal
  -- by its reason: AVOID is on the button already, and five such rows read as a fault (a player, 29.12).
  local kind = (GC.Sniper._noColumns or {}).tier and chip ~= "" and not underMarket
    and GC.Util.Colored(verdictColor, busy ~= "bid" and GC.BoardRows.Short(verdict) or chip) or nil

  -- A pin placeholder is not a deal -- there is nothing to discount against, so this cell says
  -- nothing rather than the "0%" renderList's placeholder table (discount = 0, kept for callers
  -- that need a number) would otherwise print.
  -- A watched row's figures are estimates off the last price seen, never a verdict, so they
  -- keep the row's dim look (fgMuted); a dash is only for what is genuinely unknown.
  if (deal.pinPlaceholder and not deal.marketKnown) or (deal.cap and deal.mv == nil) then
    row.discountText:SetText("-")
    row.discountText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  elseif deal.pinPlaceholder then
    row.discountText:SetText(("%d%%"):format(math.floor(deal.discount * 100 + 0.5)))
    row.discountText:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3])
  else
    row.discountText:SetText(("%d%%"):format(math.floor(deal.discount * 100 + 0.5)))
    row.discountText:SetTextColor(verdictColor[1], verdictColor[2], verdictColor[3])
  end

  -- A placeholder pin with nothing observed yet has no price to show -- deal.unitPrice is only
  -- the sentinel 0 kept in the table for callers that need a number. Rendering it through
  -- GC.Util.FormatMoney would print a literal 0-copper price nothing polled, so it gets the same
  -- dimmed em-dash the trend column below already uses for its own unknown state.
  if deal.priceUnknown then
    row.unitText:SetText("-")
    row.unitText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
    row.priceText:SetText("-")
    row.priceText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  elseif deal.pinPlaceholder then
    -- A real price WAS observed for this pin (lastSeenPrice), but a placeholder's qty is
    -- always the sentinel 1 -- unitPrice*qty is never an actual total, just the same unit
    -- price rendered a second time ("20g/20g"). Show the one real number (what it costs per
    -- unit right now) and nothing where a total was never actually quoted.
    row.unitText:SetText(GC.Util.FormatMoney(deal.unitPrice))
    row.unitText:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3])
    if deal.qtyKnown then
      -- The quantity the watch loop saw at that price is known: the total is a real one.
      row.priceText:SetText(GC.Util.FormatMoney(deal.unitPrice * deal.qty))
      row.priceText:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3])
    else
      row.priceText:SetText("-")
      row.priceText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
    end
  else
    row.unitText:SetText(GC.Util.FormatMoney(unit))
    row.unitText:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3])
    -- Total cost, not per-unit -- and for a cap row or a checked one the real sum over the levels
    -- it buys, which the cheapest unit times the quantity is not.
    row.priceText:SetText(GC.Util.FormatMoney(total))
    row.priceText:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3])
  end

  -- A pin placeholder has no deal to have made a profit on -- this cell says nothing rather
  -- than a formatted 0-copper coin string (profit = 0, the same placeholder sentinel).
  --
  -- Live price caps, addon task 6: a cap deal with nothing to compare against (no market value
  -- at all for this item -- the cap needs none, Core/Caps.lua's own contract) has the same
  -- "nothing to show" problem. buildCapDeal's estProfit degrades to `-unit` in that case, which
  -- would read as a real loss instead of "we don't know" -- deal.profit already equals
  -- deal.estProfit for a cap deal (buildCapDeal sets both from the same number), so this is the
  -- one case that needs its own branch rather than a field swap.
  if (deal.pinPlaceholder and not deal.marketKnown) or (deal.cap and deal.mv == nil) then
    row.profitText:SetText("-")
    row.profitText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  elseif deal.pinPlaceholder then
    row.profitText:SetText((deal.profit > 0 and "+" or "") .. GC.Util.FormatMoney(deal.profit))
    row.profitText:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3])
  else
    -- Green or red only for a figure something live measured; discovery's estimate is muted and
    -- a refused row's figure dim (GC.BoardRows.ProfitTone). The row tooltip says which.
    row.profitText:SetText((profit > 0 and "+" or "") .. GC.Util.FormatMoney(profit))
    local tone = GC.BoardRows.ProfitTone(deal, verdict)
    local pc = tone == "estimate" and Theme.color.fgMuted or tone == "refused" and Theme.color.fgDim
      or profit >= 0 and Theme.color.green or Theme.color.red
    row.profitText:SetTextColor(pc[1], pc[2], pc[3])
  end

  -- Sniper v3 trend column: mirrors the dialog's own value.trend read (updateDialogAmounts)
  -- -- import-sourced values only, absent for bundled/no-import (dim dash then). Reads
  -- GC.Data.GetItemValue directly rather than through `driver` -- `driver` (below) isn't
  -- declared yet at this point in the file, and driver.getValue is that same function anyway.
  if trend then
    local glyph = trend < 0 and "▼" or "▲"
    row.trendText:SetText(("%s%d%%"):format(glyph, math.abs(trend)))
    local tc = trend < 0 and Theme.color.red or Theme.color.green
    row.trendText:SetTextColor(tc[1], tc[2], tc[3])
  else
    row.trendText:SetText("-")
    row.trendText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  end
  -- WoW: Forever's SELLS, where TREND is on retail (GC.Sniper._SellsCell): a dim "-" without figures.
  if row.sellsText then
    local fc = sells and Theme.color.fg or Theme.color.fgDim
    row.sellsText:SetText(sells or "-")
    row.sellsText:SetTextColor(fc[1], fc[2], fc[3])
  end

  -- A quality-colored name and icon are properties of the item, not of this particular deal on
  -- it -- once resolved for an itemID they never change, so a second sighting (a fresher price,
  -- a different pooled row slot, a later render) is served from cache instead of paying for
  -- another Item object, another closure and another QualityMarkup tooltip scan.
  --
  -- A placeholder pin is watched, not up for sale -- the dim "· watching" suffix goes AFTER the
  -- qty suffix (its own color code so it never inherits the quality-colored name), on every path
  -- that stamps nameText below, including the async ContinueOnItemLoad callback that can land
  -- well after this call returns.
  local watchSuffix = deal.pinPlaceholder
    and GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, GC.L[" · watching"]) or ""
  -- Live price caps, addon task 6: a cap row belongs to an alert group -- say so, in the same dim
  -- suffix pattern watchSuffix uses (own color code, so it never inherits the quality-colored
  -- name). Only the group: the VERDICT column already says YOUR PRICE, and "· your price 1g10s"
  -- beside it ran the cell out of room -- "x400 Test caps · yo..." (in game 2026-09-23). Only
  -- when the cell has room for it, too: a name the client had to cut drops the group, which the
  -- row's tooltip names either way (GC.Sniper._CapNote).
  -- A WoW: Forever row adds nothing here: its kind is on the chip, and the price to buy at and its
  -- reference are in the tooltip (GC.Sniper._ForeverNote). After the name they made every row four
  -- lines tall (owner, 2026-11-06).
  local capSuffix = deal.capGroup and GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, (" · %s"):format(deal.capGroup)) or ""
  -- The notes are asked again at every stamp: the one after the item loads is the first whose
  -- collection answer can be more than "unknown".
  -- NEW ends the name and is part of it: never the piece left out for room (GC.Sniper._PlaceNew).
  local function stampName(named)
    row._nameParts = { named .. qtySuffix(deal, qty), capSuffix, watchSuffix,
      GC.Sniper._KindInLine(kind, GC.Sniper._RowNotes(deal)), GC.Sniper._KindInLine(kind, GC.Sniper._RowNotes(deal, true)),
      GC.Sniper._KindInLine(kind, ""), new = newMark }
    GC.Sniper._FitRowName(row)
  end
  GC.Sniper._StampItem(row, deal, stampName)

  row:Show()
end

-- What BUY in the list is doing with `row` (WoW: Forever; always nil on retail): "bid" while its bid
-- is out (GC.Sniper._ShowRowBid), "wait" while a press waits for the lot's answer
-- (GC.Sniper._RowBuyWaits), else nil.
function GC.Sniper._RowBusy(row, deal)
  if GC.Sniper._ListBid(row) then return "bid" end
  local wait = GC.Sniper._rowWait
  return wait and wait.row == row and wait.key == GC.Sniper._RowKey(deal) and "wait" or nil
end

-- Draws one row again where it stands, the one under the cursor included, which refreshRows leaves.
function GC.Sniper._RepaintRow(row)
  if row.deal then setRowDeal(row, row.deal) end
end

-- Whether the row's button reads Buy: its last live Check found a buy (setRowDeal's own test).
function GC.Sniper._ReadsBuy(deal)
  local verdict = verdictFor(deal)
  return verdict ~= nil and (verdict.buyable or GC.BoardRows.Bucket(verdict) == "BUY") or false
end

-- The item cell's name and icon, for a board row: from the cache once the item has loaded, else a
-- placeholder now and the real ones when the client has the item. `stamp(named)` writes the name.
function GC.Sniper._StampItem(row, deal, stamp)
  -- A row priced for one version of the item is named for that version (GC.Sniper._DealVersion),
  -- and kept apart from the item's other versions. A version whose name the client has not given
  -- yet shows the item's own name, not kept: the row's signature draws it again once it has.
  local version = GC.Sniper._DealItemString(deal)
  local slot = version or deal.itemID
  local cached = nameIconCache[slot]
  if cached then
    row.icon:SetTexture(cached.icon)
    stamp(cached.named)
    return
  end
  stamp((GC.L["item %d"]):format(deal.itemID))
  row.icon:SetTexture(nil)

  local item = Item:CreateFromItemID(deal.itemID)
  item:ContinueOnItemLoad(function()
    if row.deal ~= deal then return end -- row was repurposed before the async load finished
    local icon = item:GetItemIcon()
    local quality = item:GetItemQuality()
    local qc = quality and (Theme.QualityColor(quality, true) or {}).color
    local versionName = version and GC.Sniper._DealVersion(deal)
    local label = versionName or item:GetItemName() or ("item " .. deal.itemID)
    -- Reagent quality beside the name. Two tiers of the same reagent are
    -- separate itemIDs and so already price separately -- this is identification,
    -- not arithmetic, but on a list of ores and herbs it is the difference
    -- between reading a row and guessing at it.
    local named = (qc and qc:WrapTextInColorCode(label) or label)
    if Theme.QualityMarkup then
      local pip = Theme.QualityMarkup(deal.itemID, 12)
      if pip ~= "" then named = named .. " " .. pip end -- after the name, as Theme.WithQuality
    end
    if versionName or not version then nameIconCache[slot] = { icon = icon, named = named } end
    row.icon:SetTexture(icon)
    stamp(named)
  end)
end

-- ---------------------------------------------------------------------------
-- The Items board's two sections (Core/ItemsBoard.lua): Flips, the realm rows as they always
-- were, and Rare finds, what the realm poll saw of the items the region payload names rare. Every
-- seam is a GC.Sniper field: this chunk sits near its 200-local ceiling.
-- ---------------------------------------------------------------------------

-- Whether the board on screen is the Items board of realm rows, which the sections are drawn on:
-- not the Commodities board, and not WoW: Forever's Items board, which is the player's own scan's.
function GC.Sniper._RealmBoard()
  if GC.Sniper._Board() ~= "items" then return false end
  return not (GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled())
end

-- A caged pet is item 82800 whatever species is inside, so its collection state is the species':
-- the one the realm poll saw cheapest (the book entry's variants go cheapest first).
function GC.Sniper._SpeciesFor(itemID)
  local function from(poll)
    local entry = poll and poll:Book()[itemID]
    local variant = entry and entry.variants and entry.variants[1]
    local species = variant and variant.battlePetSpeciesID
    return (species and species > 0) and species or nil
  end
  return from(GC.Sniper._keyPoll) or from(GC.Sniper._capPoll)
end

-- GC.Collection.State for a board row, plus the one thing the board owes it: an item the client
-- has not loaded answers "unknown" and draws no mark, so it is asked to load, once a session, and
-- the board renders again when it has. A row the filter hides has no row of its own to load it.
GC.Sniper._markLoads = {}
function GC.Sniper._MarkState(itemID)
  if not (GC.Collection and GC.Collection.State and itemID) then return nil end
  local state, kind = GC.Collection.State(itemID, GC.Sniper._SpeciesFor(itemID))
  if state == "unknown" and not GC.Sniper._markLoads[itemID] and Item and Item.CreateFromItemID then
    GC.Sniper._markLoads[itemID] = true
    Item:CreateFromItemID(itemID):ContinueOnItemLoad(function() GC.Sniper._QueueRowFit() end)
  end
  return state, kind
end

-- Once a second while the auction house is open (OnAuctionHouseShow's clock of its own): the time
-- the rows of the board the player is looking at are on screen (Core/BoardNew.lua's Look). True
-- when a row's NEW mark has just come off, and the board is drawn again: a quiet board, such as the
-- Items board between two key polls, can go a long while without a render.
function GC.Sniper._TickNew()
  if not GC.BoardNew then return false end
  local looking = frame ~= nil and frame:IsShown() and view == "deals"
  return GC.BoardNew.Look(GC.Sniper._Board(), type(GetTime) == "function" and GetTime() or 0, looking)
end

-- What ends the name of a row new to the player (Core/BoardNew.lua): NEW in gold. Green read as
-- part of the name of an uncommon item, whose name is green too (owner, 2026-12-01). "" for any
-- other row, and for a watched placeholder, which is no row of the board.
function GC.Sniper._NewMark(deal)
  if deal.pinPlaceholder or not GC.BoardNew or not GC.BoardNew.IsNew(GC.Sniper._Board(), GC.Sniper._RowKey(deal)) then
    return ""
  end
  return "  " .. GC.Util.Colored(GC.Kit.Tokens.color.goldText, GC.L["NEW"])
end

-- NEW's plaque on a board row: the word small and gold, in a gold ring, after the name
-- (GC.Sniper._PlaceNew).
function GC.Sniper._NewTag(row)
  local gold = GC.Kit.Tokens.color.goldText
  local tag = Theme.Card(row, { gold[1], gold[2], gold[3], 0.12 }, { gold[1], gold[2], gold[3], 0.7 }, true)
  tag.text = Theme.Num(tag, 8, true)
  tag.text:SetPoint("CENTER", tag, "CENTER", 0, 0)
  tag.text:SetWordWrap(false)
  tag.text:SetTextColor(gold[1], gold[2], gold[3])
  tag:Hide()
  return tag
end

-- NEW after a row's name, `name` the first line as GC.Sniper._FitRowName writes it and `mark`
-- GC.Sniper._NewMark's ("" for a row not new): the plaque at the end of the line when the name takes
-- one line with room left for it, else the word in gold at the end of the name, where it wraps with
-- it. Before the name, the plaque moved every new row's name over, and the names down the board no
-- longer started in one line (owner, 2026-12-28). Returns the first line to write.
function GC.Sniper._PlaceNew(row, name, mark)
  local tag, text = row.newTag, row.nameText
  if tag then tag:Hide() end
  if mark == nil or mark == "" then return name end
  if not (tag and text and text.GetStringWidth and text.GetNumLines and text.GetWidth) then return name .. mark end
  tag.text:SetText(GC.L["NEW"])
  local w = math.ceil(tag.text:GetStringWidth() or 0) + 2 * Theme.pad.xs
  text:SetText(name)
  local at = math.ceil(text:GetStringWidth() or 0) + Theme.pad.s
  if text:GetNumLines() ~= 1 or at + w > (text:GetWidth() or 0) then return name .. mark end
  tag:SetSize(w, 12)
  tag:ClearAllPoints()
  tag:SetPoint("TOPLEFT", text, "TOPLEFT", at, -1)
  tag:Show()
  return name
end

-- What a row's SELLS cell says (WoW: Forever, UI/SniperFrame_Camelot.lua): units a day, and under it,
-- dim, how many lots sell. nil without a figure, and always on retail, whose payload has no
-- ForeverSales.
function GC.Sniper._SellsCell(deal)
  local D, DW = GC.Data, GC.DealWeek
  if not (D and DW and D.ForeverSales and deal and type(deal.itemID) == "number") then return nil end
  local version = type(deal.version) == "string" and deal.version or nil
  local sales = DW.Sales(version, version and D.ForeverVersionSales and D.ForeverVersionSales(deal.itemID, version),
    D.ForeverSales(deal.itemID))
  local perDay, lots = DW.SellsCell(sales and sales.perDay, D.ForeverSellChance and D.ForeverSellChance(deal.itemID))
  if not (perDay or lots) then return nil end
  if not lots then return perDay end
  return (perDay or "-") .. "\n" .. GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, lots)
end

-- The mark after an item's name: gold for what the account lacks, dim for an appearance it has
-- through another item. "" for none.
function GC.Sniper._MarkSuffix(itemID)
  local state, kind = GC.Sniper._MarkState(itemID)
  local text = GC.ItemsBoard.MarkText(state, kind)
  if not text then return "" end
  return "  " .. GC.Util.Colored(
    state == "missing" and GC.Kit.Tokens.color.goldText or GC.Kit.Tokens.color.dealMuted, text)
end

-- The line under an Items board row's name: `text` dim, then the item's collection mark; "" with
-- neither. One line (owner, 2026-10-25: "more than two lines is not needed"), the name the other.
function GC.Sniper._UnderName(text, itemID)
  local mark = GC.Sniper._MarkSuffix(itemID)
  if text then return "\n" .. GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, text) .. mark end
  if mark == "" then return "" end
  return "\n" .. (mark:gsub("^ +", ""))
end

-- What a flip row says under its name on the Items board: how soon it sells on the realm to sell
-- it on (S, Core/SellRoute.lua's RowText), else how often it sold this week (F), and its mark. ""
-- anywhere else. What the line leaves out is the row's tooltip (GC.Sniper._RowDetails).
-- On every board the line also says how often one listing of the item sells (GC.Data.SellChance),
-- unless `bare`: the line without it, for GC.Sniper._FitRowName to fall back on.
function GC.Sniper._RowNotes(deal, bare)
  local chance = not bare and deal and deal.itemID and GC.Data and GC.Data.SellChance
    and GC.Util.SellChanceText(GC.Data.SellChance(deal.itemID), true) or nil
  if not (GC.ItemsBoard and deal and deal.itemID and GC.Sniper._RealmBoard()) then
    return chance and ("\n" .. GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, chance)) or ""
  end
  local line = GC.SellRoute and GC.SellRoute.RowText(GC.SellRoute.ForItem(deal.itemID, deal.unitPrice),
    GC.SellRoute.RealmName)
  if not line and GC.Data.FlipFacts then line = GC.ItemsBoard.SoldText(GC.Data.FlipFacts(deal.itemID)) end
  if chance then line = line and (line .. " · " .. chance) or chance end
  return GC.Sniper._UnderName(line, deal.itemID)
end

-- What a flip row's tooltip says under the item, each { text, color }: how often it sells and on
-- how many realms (F), that this realm's lot is among the five cheapest realms to buy it on (K),
-- in gold, and where to sell it (S, Core/SellRoute.lua's Lines). Empty anywhere else.
function GC.Sniper._RowDetails(deal)
  local out = {}
  if not (GC.ItemsBoard and deal and deal.itemID and GC.Sniper._RealmBoard()) then return out end
  local sells = GC.Data.FlipFacts and GC.ItemsBoard.FlipText(GC.Data.FlipFacts(deal.itemID))
  if sells then out[#out + 1] = { text = sells, color = GC.Kit.Tokens.blizzard.text3 } end
  if GC.SellRoute then
    local cheap = GC.Data.CheapRealms and GC.Data.CheapRealms(deal.itemID)
    if GC.SellRoute.IsCheap(deal.unitPrice, cheap) then
      out[#out + 1] = { text = GC.SellRoute.CheapText(cheap), color = GC.Kit.Tokens.blizzard.gold }
    end
    for _, line in ipairs(GC.SellRoute.Lines(GC.SellRoute.ForItem(deal.itemID, deal.unitPrice), GC.SellRoute.RealmName)) do
      out[#out + 1] = { text = line, color = GC.Kit.Tokens.blizzard.text2 }
    end
  end
  return out
end

-- Where the flip a Check is about sells, as GC.CheckVerdict.Build's context.route: the realm to sell
-- it on among the player's (`here` for this one), a realm with no character that pays notably more,
-- and how many realms list it when the lot the Check found here is among the five cheapest. nil
-- when goldcap.gg has no route for the item or this realm is not one the payload names.
function GC.Sniper._CheckRoute(itemID, decision)
  if not (GC.SellRoute and itemID) then return nil end
  local unit = type(decision) == "table" and decision.entryUnitDisplay or nil
  -- The lot the Check found here is the one being bought (GC.SellRoute.AtLot).
  local pick = GC.SellRoute.ForItem(itemID, unit)
  if not pick then return nil end
  local function spot(s)
    if not s then return nil end
    if s == pick.here then return { here = true, atLot = s.atLot, copper = s.list, days = s.days } end
    local name = GC.SellRoute.RealmName(s.realmId)
    return name and { realm = name, copper = s.list, days = s.days } or nil
  end
  local cheap = GC.Data.CheapRealms(itemID)
  return { target = spot(GC.SellRoute.Target(pick)), suggest = spot(pick.suggest),
    cheapRealms = GC.SellRoute.IsCheap(unit, cheap) and cheap.realms or nil }
end

-- The Rare finds rows this realm's answers make right now, in board order, the board's header sort
-- applied within them. `skip`: rows held on screen. Empty while the payload names no rare find.
function GC.Sniper._RareRows(skip)
  if not (GC.ItemsBoard and GC.Data and GC.Data.HasRareFinds and GC.Data.HasRareFinds()) then return {} end
  return GC.ItemsBoard.RareRows(GC.Sniper._rareSeen, GC.Data.RareFacts,
    { before = GC.Data.RareBefore, sort = sortOverride, skip = skip })
end

-- What refreshRows draws: `list` (renderList's deals) itself everywhere but the Items board of
-- realm rows, where it is the sections. A row held on screen -- under the cursor, or under an open
-- Check -- is left out of the lists (sortedDeals does the same for the deals) and counted in its
-- section. "Only what I lack" keeps the rows whose item the account has not collected.
function GC.Sniper._ItemsDisplay(list)
  if not (GC.ItemsBoard and GC.Sniper._RealmBoard()) then return list end
  local held, skip = { flips = 0, rares = 0 }, {}
  for i = 1, #rows do
    local row = rows[i]
    local deal = row.deal
    if deal and (row.purchaseStage or row == hoveredRow) and row:IsShown() then
      if deal.kind == "rare" then
        held.rares = held.rares + 1
        skip[deal.itemID] = true
      elseif not deal.kind then
        held.flips = held.flips + 1
      end
    end
  end
  local keep = GC.Sniper._OnlyLack() and function(entry)
    return entry.itemID ~= nil and (GC.Sniper._MarkState(entry.itemID)) == "missing"
  end or nil
  return GC.ItemsBoard.Sections(list, GC.Sniper._RareRows(skip), {
    rares = GC.Data.HasRareFinds and GC.Data.HasRareFinds() or false,
    keep = keep, cap = WIN.ROW_CAP, held = held })
end

function GC.Sniper._OnlyLack()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return (cfg and cfg.onlyLack) and true or false
end

-- A section header, an empty section's line or a Rare finds row on a pooled board row. None of
-- them is a deal: the action column stays empty (no Check, no Buy, so no click reaches the drill
-- queue or a purchase), the verdict chip says nothing, and a rare row shows its price per unit and
-- what was seen of it -- never a discount, a profit or a reference price.
function GC.Sniper._PaintBoardEntry(row, entry)
  local standing, sales, mark
  if entry.kind == "rare" then
    standing, sales = GC.ItemsBoard.RareLines(entry)
    mark = GC.Sniper._MarkSuffix(entry.itemID)
  end
  local sig = table.concat({ "entry", entry.kind, tostring(entry.section), tostring(entry.count),
    tostring(entry.text), tostring(entry.itemID), tostring(entry.unitPrice), tostring(standing),
    tostring(sales), tostring(mark) }, "|")
  if row._dealSig == sig and row:IsShown() then return end
  row._dealSig = sig
  -- Hidden and disabled both, as a pin placeholder's is: a column re-layout shows every fixed
  -- cell again (layoutRow hides it back), and the row's own click acts only through this button.
  row.buy:Hide()
  row.buy:Disable()
  row:SetAlpha(1)
  row.pinBg:Hide()
  if row.newTag then row.newTag:Hide() end
  row._nameParts = nil
  row.rail:Hide()
  row.tierChip:SetLabel("", { 0, 0, 0, 0 }) -- untinted
  for _, cell in ipairs({ row.discountText, row.unitText, row.priceText, row.profitText, row.trendText, row.sellsText }) do
    cell:SetText("")
  end
  if entry.kind == "rare" then
    local fg = Theme.color.fg
    row.unitText:SetText(GC.Util.FormatMoney(entry.unitPrice))
    row.unitText:SetTextColor(fg[1], fg[2], fg[3])
    -- Where this realm's listing stands, under the name: the sales seen are the tooltip's
    -- (GC.Sniper._RareTooltip), a row is two lines at most (GC.Sniper._UnderName).
    GC.Sniper._StampItem(row, entry, function(named)
      row._nameParts = { named, "", "", GC.Sniper._UnderName(standing, entry.itemID) }
      GC.Sniper._FitRowName(row)
    end)
  else
    row.icon:SetTexture(nil)
    local text
    if entry.kind == "header" then
      text = GC.Util.Colored(GC.Kit.Tokens.color.goldText, GC.ItemsBoard.SectionTitle(entry.section)) .. "  "
        .. GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, ("%d"):format(entry.count or 0))
    else
      text = GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, entry.text or "")
    end
    row._nameParts = { text, "", "" }
    GC.Sniper._FitRowName(row)
  end
  row:Show()
end

local function compareKeyHeld()
  return IsModifiedClick and IsModifiedClick("COMPAREITEMS") and true or false
end

-- Shift pressed or let go over a row already under the cursor. The game's tooltip asks its owner
-- to update every 0.2 s (GameTooltip_OnUpdate calls owner:UpdateTooltip), and a bag slot sets its
-- item again there, so the comparison check runs again inside Blizzard's own tooltip processing
-- (TooltipDataHandlerMixin:ProcessInfo, a securecallfunction). GoldCap cannot show the comparison
-- itself: C_TooltipComparison.CompareItem is a protected function. So the owner draws its tooltip
-- again, once per change of the key (owner, 2026-10-25: Shift only worked held before the hover).
-- And once when an item that was not loaded at the hover is in: the game's tooltip rebuilds itself
-- when the data arrives only for an owner WITHOUT UpdateTooltip (GameTooltip_OnUpdate, both games),
-- so a row's stayed headed by the red "Retrieving item information" (owner, WoW: Forever
-- 2026-11-07).
local function itemLoaded(itemID)
  local item = _G.C_Item
  if not (item and item.IsItemDataCachedByID) then return true end
  local ok, cached = pcall(item.IsItemDataCachedByID, itemID)
  return not ok or cached ~= false
end

local function redrawOnCompareKey(owner)
  local held = compareKeyHeld()
  local arrived = owner.goldcapItemLoading and itemLoaded(owner.goldcapItemLoading)
  if (held ~= owner.goldcapCompareHeld or arrived) and owner.goldcapDrawTooltip then owner.goldcapDrawTooltip(owner) end
end

-- The game's tooltip for an item the board points at, outside the window, without the tooltips
-- comparing it with what the character wears (owner, 2026-10-25: three windows at once over the
-- board). Shift still shows them, as anywhere in the game: Blizzard's own switch, which it sets
-- before its Set*Item call the same way (ItemUtil.DisplayEquipSlotTooltip) and clears with the
-- tooltip (GameTooltip_OnTooltipCleared). `draw(owner)` is what draws the whole tooltip, called
-- again when the compare key changes under the cursor, or the item loads (redrawOnCompareKey).
-- `link`: the one version of the item a row is priced for (GC.Sniper._DealVersion), whose stats
-- the tooltip shows; nil for a row of the whole item.
function GC.Sniper._ShowItemTooltip(owner, itemID, draw, link)
  Theme.ItemTooltipOutside(owner, frame)
  if GameTooltip_SuppressAutomaticCompareItem then GameTooltip_SuppressAutomaticCompareItem(GameTooltip) end
  -- Asked before SetItemByID: whether the item this draw shows was in when it was drawn.
  owner.goldcapItemLoading = not itemLoaded(itemID) and itemID or nil
  if link then GameTooltip:SetHyperlink(link) else GameTooltip:SetItemByID(itemID) end
  owner.goldcapCompareHeld = compareKeyHeld()
  owner.goldcapDrawTooltip = draw
  owner.UpdateTooltip = redrawOnCompareKey
end

-- A Rare finds row's tooltip: the item's own, then what was seen of it. GoldCap's price block
-- under the item stands aside for the row (`goldcapOwnLines`, set in OnEnter): a rare find has no
-- price, and that block would print the asks' median as one. `draw` redraws the row's tooltip
-- when the compare key changes (GC.Sniper._ShowItemTooltip); this one, without it.
function GC.Sniper._RareTooltip(row, draw)
  local entry = row.deal
  GC.Sniper._ShowItemTooltip(row, entry.itemID, draw or GC.Sniper._RareTooltip)
  GameTooltip:Show()
  if not (GC.DealCardUI and GC.DealCard) then return end
  local standing, sales = GC.ItemsBoard.RareLines(entry)
  local B = GC.Kit.Tokens.blizzard
  GC.DealCardUI.Show(row, { deal = entry, notes = {
    { text = GC.L["Rare find: seldom sold, so GoldCap puts no price on it"], color = B.gold },
    { text = standing, color = B.tipWhite },
    { text = sales, color = B.text3 },
  }, hints = GC.DealCard.Hints(entry, false, GC.Sniper._Dressable(entry.itemID)) }, frame)
end

-- ---------------------------------------------------------------------------
-- A row's item answers the client's own modified clicks, as the auction house's rows do: Ctrl
-- held over it shows the magnifier, a ctrl-click tries it on in the Dressing Room (a caged pet
-- shows its species, a mount its model), a shift-click links it in chat. The link is built the
-- way Blizzard's browse rows build theirs (Blizzard_AuctionHouseBrowseResultsFrame.lua).
-- ---------------------------------------------------------------------------

-- The one version of the item a row is priced for, as an item string, or nil for a row of the
-- whole item. Retail has none. WoW: Forever's UI/SniperFrame_Camelot.lua answers for a gear row
-- measured against its own version's sales.
function GC.Sniper._DealItemString() return nil end

-- That version's name and link, from the client: nil for a row with no version, and while the
-- client has not loaded the item.
function GC.Sniper._DealVersion(deal)
  local str = deal and GC.Sniper._DealItemString(deal)
  if not (str and C_Item and C_Item.GetItemInfo) then return nil end
  local ok, name, link = pcall(C_Item.GetItemInfo, str)
  if not (ok and type(name) == "string" and name ~= "") then return nil end
  return name, type(link) == "string" and link or nil
end

-- A caged pet's battle pet link, the version's link for a row priced for one (`deal`), else the
-- item's own; nil until the client has loaded the item.
function GC.Sniper._RowItemLink(itemID, deal)
  local _, versionLink = GC.Sniper._DealVersion(deal)
  if versionLink then return versionLink end
  local species = GC.Sniper._SpeciesFor(itemID)
  if species and C_AuctionHouse and C_AuctionHouse.MakeItemKey and C_AuctionHouse.GetItemKeyInfo then
    local info = C_AuctionHouse.GetItemKeyInfo(C_AuctionHouse.MakeItemKey(itemID, 0, 0, species))
    if info and info.battlePetLink then return info.battlePetLink end
  end
  if not (C_Item and C_Item.GetItemInfo) then return nil end
  local _, link = C_Item.GetItemInfo(itemID)
  return link
end

-- The item's name for a status line, or "item <id>" while the client has not loaded it. A bought
-- line used to read "bought 1 x item 192883" (in game 2026-10-17). A field, not a local: this
-- chunk sits near its 200-local ceiling.
function GC.Sniper._ItemLabel(itemID)
  return GC.Util.ItemName(itemID) or (GC.L["item %d"]):format(itemID)
end

-- A modified left click is the item's, never the row's Check or Buy: true when it was one.
function GC.Sniper._RowItemClick(row)
  if not (IsModifiedClick and (IsModifiedClick("DRESSUP") or IsModifiedClick("CHATLINK"))) then return false end
  local itemID = row.deal and row.deal.itemID
  local link = itemID and GC.Sniper._RowItemLink(itemID, row.deal)
  if link and type(HandleModifiedItemClick) == "function" then HandleModifiedItemClick(link) end
  return true
end

-- The magnifier while the try-on modifier is held over an item row (the row's OnUpdate).
function GC.Sniper._InspectCursor()
  if IsModifiedClick and IsModifiedClick("DRESSUP") then ShowInspectCursor() else ResetCursor() end
end

function GC.Sniper._BeginInspect(row)
  row.inspecting = true
  row:SetScript("OnUpdate", GC.Sniper._InspectCursor)
  GC.Sniper._InspectCursor()
end

-- Hands the cursor back once the row is no longer under it (OnLeave, or the window hiding).
function GC.Sniper._EndInspect(row)
  if not row.inspecting then return end
  row.inspecting = nil
  row:SetScript("OnUpdate", nil)
  ResetCursor()
end

-- Whether the Dressing Room can put the item on the character: the card's "try it on" key hint.
function GC.Sniper._Dressable(itemID)
  return (C_Item and C_Item.IsDressableItemByID and C_Item.IsDressableItemByID(itemID)) and true or false
end

-- Forward-declared: createRow's real definition lives further down (it needs the row
-- widget-construction helpers), but refreshRows() (below) must be able to grow the row
-- pool on demand. Lua resolves an unbound name at closure-creation time, not call time,
-- so without this forward declaration refreshRows would silently capture a global.
-- layoutRow is forward-declared alongside it for the same reason: applyColumnVisibility
-- (right below) re-layouts every pooled row on a column-drop change, but its own real
-- definition (like createRow's) needs the row widget fields built further down. layoutHeaderRow
-- is forward-declared the same way (M7): applyColumnVisibility calls THIS module-local
-- directly, never `frame.layoutHeaderRow` -- reading a field off the module-level `frame` var
-- would let a stray early resize event (frame not yet assigned, or the header not built yet)
-- silently update `hiddenColumns` ("mark state applied") with nothing around to actually lay
-- it out; gating on the local being non-nil instead means the state genuinely isn't touched
-- until there's a real layout function to apply it with.
local createRow, layoutRow, layoutHeaderRow

-- Re-applies the current responsive column drop to the header and every pooled row --
-- called from createFrame's f:SetScript("OnSizeChanged", ...) (M8) whenever the window's live
-- width changes. Recomputes `hiddenColumns` from scratch (see computeHidden) and only touches
-- widgets when the drop STATE actually changed, so a resize that doesn't cross a threshold
-- costs nothing beyond the cheap sameHidden comparison.
local function applyColumnVisibility(containerWidth, panelOpen)
  if not layoutHeaderRow then return end -- header not built yet (see M7 comment above)
  local newHidden = computeHidden(containerWidth, panelOpen)
  if sameHidden(newHidden, hiddenColumns) then return end
  hiddenColumns = newHidden
  layoutHeaderRow()
  for i = 1, #rows do layoutRow(rows[i]) end
end

-- Rows mid-purchase (row.purchaseStage set) are pinned in place: refreshRows() leaves
-- their content untouched instead of repurposing the widget to a different deal out from
-- under an in-flight click sequence. sortedDeals() already excludes their itemID so no
-- other row duplicates them. T6: the hovered row (see `hoveredRow` above) is pinned the
-- same way, for the same reason -- streaming now calls this on every browse page, and the
-- row under the cursor must not change identity between a click landing and the button
-- underneath it processing that click.
--
-- The row pool grows lazily up to `shown` (itself capped at WIN.ROW_CAP) instead of being
-- pre-built at a fixed size: full scans can return far more deals than the old
-- watchlist-only 20-row pool ever needed to hold. `shown` also bounds how many entries of
-- `list` get consumed even if `list` itself is longer (already true for full-scan mode,
-- since GC.FullScan.Evaluate caps to 100 -- this is just a second belt-and-suspenders cap
-- local to rendering). The scroll child's height is stamped every refresh so
-- GetVerticalScrollRange() has something to report once there are more rows than fit.
local function refreshRows()
  if not frame then return end
  local list = renderList()
  -- The row an open buy window belongs to is held too: openDialog's NotifyDialogOpened aborts a running
  -- browse pass, a WoW: Forever scan commits, the board rebuilds, and before the Check pinned the
  -- row it got a new deal table, so the Check's answer matched no attempt and the window sat on
  -- "checking..." until Cancel (review 2026-11-06).
  local function held(row)
    return row.purchaseStage ~= nil or row == hoveredRow or (dialog ~= nil and dialog.row == row)
  end
  -- WoW: Forever: the deal BUY in the list would buy keeps its answer, and its row under the pointer:
  -- that row, and the deal's place in the list.
  local keptRow, keptAt
  if GC.Sniper._KeepAim then keptRow, keptAt = GC.Sniper._KeepAim(list, held) end
  -- The Items board draws its sections over the deals (GC.Sniper._ItemsDisplay): headers, Rare
  -- finds rows, the collection filter. Each section holds its own cap, so the list is drawn whole.
  -- Everything else that reads the board -- the gold line, the verify walk -- keeps the deals.
  local display = GC.Sniper._ItemsDisplay(list)
  local shown = display ~= list and #display or math.min(#list, WIN.ROW_CAP)

  for i = #rows + 1, shown do
    rows[i] = createRow(content, i)
  end

  local li = 1
  for i = 1, #rows do
    local row = rows[i]
    if row == keptRow then
      setRowDeal(row, list[keptAt])
    elseif not held(row) then
      if li == keptAt then li = li + 1 end
      local deal = (li <= shown) and display[li] or nil
      if deal then
        setRowDeal(row, deal)
        li = li + 1
      else
        -- A row that empties mid-flash keeps the animation running behind the Hide(), and
        -- setRowDeal's own stop only fires for a slot that still remembers a deal -- which
        -- this one is about to forget. So the next deal to land here inherited a "new HOT
        -- deal" ping it never earned: a gold flash on an ordinary row.
        if row.flashAnim then
          row.flashAnim:Stop()
          row.flash:Hide()
          row.flash:SetAlpha(1)
        end
        row.deal = nil
        row.leftPressed = nil
        row:Hide()
      end
    end
  end

  -- Each row as tall as its item cell's words, and the list as tall as its rows. The row under the
  -- cursor and the rows above it keep their heights (OnLeave renders again, and fits them then);
  -- the rows below it fit, since they cannot move it. A purchase holds nothing: its clicks are in
  -- the buy window, and holding every row while the window stood open left the names the window's
  -- narrower item cell wraps drawn over the rows under them (owner, 2026-11-08).
  GC.Sniper._FitRowHeights(rows, content, GC.Sniper._RowUnderCursor(rows, hoveredRow))
  -- The empty-state panel describes THIS render, so it is driven from here.
  if GC.Sniper._UpdateEmptyState then GC.Sniper._UpdateEmptyState(shown) end
  GC.Sniper._PaintGoldLine(list)
  -- The toolbar's HIDDEN count and board chips are NOT painted here any more (WoW: Forever, 3c
  -- taint fix, round 1): a render runs inside the row click, the Check's answer and the board
  -- rebuild -- every execution a Buy click's state comes from -- and a paint reads the buttons
  -- it paints. The auction house ticker paints both, last in its tick, a quarter of a second on;
  -- renderList has already published refusedCount for it.

  -- Live price caps, addon task 6: the row-painting loop above has just stamped `row.deal` for
  -- this render, so a cap row queued earlier this call chain (GC.Sniper._QueueCapPing, from
  -- evaluateLiveCommodityDeal/evaluateLiveItemDeal) can now be matched to the row it landed on,
  -- the same way CollectNewHot's own HOT deals are. Rings only (caps fixes 3e): an open waits
  -- for the ticker, because a render runs inside a closing dialog's own OnHide too.
  if #pendingCapPings > 0 then drainCapPings(false) end
  -- The keys' pick, drawn again on the row now carrying its item or on the deal in its place.
  if GC.Sniper._pick then GC.Sniper._PaintPick(false) end
  GC.Sniper._PaintOpen()
end

-- WoW: Forever: a fold landed (Core/ForeverScan.lua), or the vendor prices a row was waiting on
-- have loaded (GC.ForeverDeals.Refresh, on the board clock in OnAuctionHouseShow, `fromClock`):
-- the board reads GC.ForeverDeals.Rows, so it repaints. The clock builds rows again as answers come
-- after a fold, just as the player starts acting on its rows, so it moves the readout's
-- figures only while the line still shows the readout: never over "checking live price...", a
-- quote or a buy's note (review 2026-11-06; the file's rule above refreshPassStatus).
function GC.Sniper.OnForeverFold(fromClock)
  if not frame then return end
  refreshRows()
  local readout = GC.Sniper._ForeverReadout()
  if readout then
    local showing = frame.status and frame.status.GetText and frame.status:GetText()
    local stillReadout = showing ~= nil and showing == GC.Sniper._readoutShown
    GC.Sniper._readout = readout
    if not fromClock or stillReadout then GC.Sniper._ShowReadout() end
  end
  GC.Sniper._NoteUnderMinimum(fromClock)
end

-- Writes the readout line (GC.Sniper._ReadoutLine, or `fallback` before the first pass) and
-- remembers it, so OnForeverFold's clock can tell the line still shows it.
function GC.Sniper._ShowReadout(fallback)
  local line = GC.Sniper._ReadoutLine() or fallback
  if line == nil then return end
  setStatus(line)
  GC.Sniper._readoutShown = line
end

-- The pass readout as the status line shows it. WoW: Forever: while a scan runs
-- (GC.ForeverScan.IsBusy) "scanning auction house..." goes in front of the last scan's figures,
-- which the board still shows; the scan on opening ran under them with nothing saying it was on
-- (owner, 2026-11-06). Retail's readout is shown as it is: its passes run back to back, and the line
-- would never say anything else (owner, 2026-10-09). nil before the first pass.
function GC.Sniper._ReadoutLine()
  local text = GC.Sniper._readout
  if GC.ForeverScan and GC.ForeverScan.IsBusy and GC.ForeverScan.IsBusy() then
    local onLine = GC.L["scanning auction house..."]
    return text and (onLine .. " · " .. text) or onLine
  end
  return text
end

-- WoW: Forever's pass readout: the board's own rows (Core/ForeverDeals.lua, both boards) and the
-- items the last scan saw. The retail one counts this browse pass's rows and what its screen
-- refused, and on Forever the screen refuses everything (GC.DealMath.Measure will not measure a
-- scan value): "deals 0 · items 615 · filtered 615" over a board full of rows (owner, 2026-11-06).
-- nil on retail.
function GC.Sniper._ForeverReadout()
  if not (GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled() and GC.ForeverDeals) then
    return nil
  end
  local fold = GC.ForeverScan.Fold and GC.ForeverScan.Fold() or nil
  -- The rows the live Check refused are not counted: they are hidden (HIDDEN), and "deals 3" over
  -- an empty board read as a board that lost its rows (owner, 2026-11-23). Nor are the rows the
  -- player's own filters keep off the board, for the same reason (GC.DealMath.FiltersAdmit).
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  local leads = 0
  for _, lead in ipairs(GC.ForeverDeals.Rows() or {}) do
    if not GC.Sniper._RefusedByCheck(lead) and not (GC.DealMath and not GC.DealMath.FiltersAdmit(lead, cfg)) then
      leads = leads + 1
    end
  end
  local items = fold and fold.itemCount
  if type(items) ~= "number" then
    items = 0
    for _ in pairs(fold and fold.items or {}) do items = items + 1 end
  end
  local found = leads > 0 and GC.Util.Colored(GC.Kit.Tokens.color.goldText, leads) or "0"
  local line = (GC.L["deals %s · items %s"]):format(found, tostring(items))
  -- The server cut the last full scan short (owner, 2026-11-06: every dump of the evening at 1023
  -- rows, the board at "deals 0" with nothing saying why): the rows come from lowest prices only.
  if GC.ForeverDeals.MostlyFloors and GC.ForeverDeals.MostlyFloors() then
    line = line .. " · " .. GC.L["the server cut the full scan short: deals from lowest prices only"]
  end
  -- How old the scan the rows come from is, in the item tooltip's own words. A full list can be
  -- asked for once in a quarter of an hour, and nothing on the board said whether the rows were a
  -- minute old or fourteen (owner, 2026-11-10: "I run it and cannot see where it is").
  if fold and type(fold.at) == "number" then
    local words = GC.Util.FormatElapsedWords(time() - fold.at) or GC.Util.FormatElapsedWords(0)
    if words then line = line .. " · " .. (GC.L["your scan, %s ago"]):format(words) end
  end
  return line
end

-- The readout's age moves with the clock, not with a fold: rebuilt every five seconds from the
-- board's ticker, and written only while the status line still shows the readout (the rule
-- OnForeverFold's clock follows) or the "N hidden" note, which is said once and then stood there
-- until the next fold: the owner's board read "1 hidden: the live check refused them" through a
-- whole scan, with the chat the only place that said one was running (2026-11-10). The note's
-- own hold (setStatus) still keeps it its four seconds. A field, not a local: this chunk sits
-- near its 200-local ceiling.
function GC.Sniper._AgeReadout()
  -- Retail has no such readout (_ForeverReadout is nil there) and leaves here every time.
  if not frame then return end
  local now = GetTime()
  if now - (GC.Sniper._readoutAgedAt or 0) < 5 then return end
  GC.Sniper._readoutAgedAt = now
  local readout = GC.Sniper._ForeverReadout()
  if not readout then return end
  local showing = frame.status and frame.status.GetText and frame.status:GetText()
  local hiddenNote = showing ~= nil and showing == GC.Sniper._hiddenShown
  if not hiddenNote and (readout == GC.Sniper._readout and showing == GC.Sniper._ReadoutLine()) then return end
  local stillReadout = showing ~= nil and showing == GC.Sniper._readoutShown
  GC.Sniper._readout = readout
  if stillReadout or hiddenNote then GC.Sniper._ShowReadout() end
end

-- WoW: Forever: the full scan on the status line, for as long as its machine runs
-- (GC.ForeverScan.Running): "Scanning the auction house… 7s" while the client is waited on and
-- while the scan browses, the seconds being the proof it is alive; the read in between writes its
-- own "reading the auction house: X of Y lots". From the board's ticker, so a writer that took the
-- line gives it back within a tick: with Auto on the scan on opening ran its fifteen seconds under
-- "AUTO · SCANNING", which the chip reads all day, and a line that said something else (owner,
-- 2026-11-11, on a second computer too). Unheld: a line the player's own action holds (a pin, a
-- purchase step in its window) is read first.
function GC.Sniper._ScanLine()
  if not frame then return end
  if dialog and dialog.IsShown and dialog:IsShown() then return end
  local text = GC.Sniper._ScanLineText()
  if text then setStatus(text) end
end

-- The words of that line, nil when the scan has none to say. While the scan's browse pass is armed
-- and the auction house shows a pane that holds it back (the player's own buy page, Sell, Auctions,
-- another addon's tab: UI/AuctionHouseTab.lua), the line says what the pass waits for, as retail's
-- SCAN does (onFullScanClick): a count of seconds there read as a scan at work for three minutes
-- with nothing sent (a player, 2026-11-17).
function GC.Sniper._ScanLineText()
  local running = GC.ForeverScan and GC.ForeverScan.Running
  if not running then return nil end
  local state, since = running()
  if state ~= "waiting" and state ~= "browsing" then return nil end
  if state == "browsing" and GC.Sniper._bookPass:PendingStart() then
    local tab = GC.AuctionHouseTab
    if tab and ((tab.PlayerIsBuying and tab.PlayerIsBuying()) or (tab.PlayerIsAside and tab.PlayerIsAside())) then
      return GC.L["Scan starts when you leave that tab: click Buy or GoldCap"]
    end
  end
  local text = GC.L["Scanning the auction house…"]
  local words = type(since) == "number" and GC.Util.FormatElapsedWords(math.max(0, time() - since))
  if words then text = text .. " " .. words end
  return GC.Sniper._ScanWords(text)
end

-- A line of the full scan as the status line shows it: with the one thing the player can get wrong
-- while it runs. Closing
-- the auction house drops the list the client is still handing over, and the game gives the next
-- one fifteen minutes later (owner, 2026-11-11).
function GC.Sniper._ScanWords(text)
  return text .. " · " .. GC.L["do not close the auction house"]
end

-- Every row as tall as its item cell needs (a name that wraps grows its row instead of ending in
-- "…", the way the Sell tab's cards do; one line keeps WIN.ROW_HEIGHT), and `child`, the scroll
-- child, as tall as the rows down to the last one shown. Rows hang one under another (createRow),
-- so a taller row moves the ones below it. `heldThrough`: the index of the row under the cursor,
-- which must not move out from under a click, nor change its own height (its button sits in its
-- middle); it and the rows above it stay as they stand until the next render, and the rows below
-- it fit. A row is measured again only when its words or the cell's width changed: the board
-- renders on every browse page.
function GC.Sniper._FitRowHeights(list, child, heldThrough)
  local y, bottom = 0, 0
  for i = 1, #list do
    local row = list[i]
    if row.SetHeight and row.IsShown then
      local text = row.nameText
      if not (heldThrough and i <= heldThrough) then
        local height = WIN.ROW_HEIGHT
        if row:IsShown() and text and text.GetStringHeight then
          local words, width = text:GetText() or "", text.GetWidth and text:GetWidth() or 0
          if row._fitWords ~= words or row._fitWidth ~= width then
            text:SetText(words) -- laid out at its width before it is measured
            row._fitWords, row._fitWidth = words, width
            row._fitHeight = math.max(WIN.ROW_HEIGHT,
              math.ceil((text:GetStringHeight() or 0) + 2 * WIN.ROW_TEXT_PAD))
          end
          height = row._fitHeight
        end
        if (row.GetHeight and row:GetHeight()) ~= height then row:SetHeight(height) end
      end
      y = y + (row.GetHeight and row:GetHeight() or WIN.ROW_HEIGHT)
      if row:IsShown() then bottom = y end
    end
  end
  if child and child.SetHeight then child:SetHeight(math.max(bottom, WIN.ROW_HEIGHT)) end
end

-- The index of the row the cursor is on, its CHECK/BUY button included, or nil. `hovered` alone
-- misses the button: the cursor moving onto it is the row's OnLeave (the button takes the mouse),
-- and clicking CHECK narrows the item cell (the buy window opens) right under the cursor
-- (review 2026-11-08). IsMouseOver asks where the cursor is, whoever holds the mouse.
function GC.Sniper._RowUnderCursor(list, hovered)
  local under = nil
  for i = 1, #list do
    local row = list[i]
    if row == hovered or (row.IsShown and row:IsShown() and row.IsMouseOver and row:IsMouseOver()) then
      under = i
    end
  end
  return under
end

-- A row's width changed (the window resized, a column dropped): its words may wrap differently,
-- so the board renders once more, on the next frame, however many rows changed at once.
function GC.Sniper._QueueRowFit()
  if GC.Sniper._rowFitQueued or not (C_Timer and C_Timer.After) then return end
  GC.Sniper._rowFitQueued = true
  C_Timer.After(0, function()
    GC.Sniper._rowFitQueued = nil
    if frame and frame:IsShown() then refreshRows() end
  end)
end

-- A collection changed (Core/Collection.lua): the Items board's marks and its "Only what I lack"
-- filter read it, so the board renders again. Through the next-frame render above, never one per
-- event: PET_JOURNAL_LIST_UPDATE and TRANSMOG_COLLECTION_UPDATED come in bursts of dozens, and
-- every row's signature carries its mark, so the one render repaints exactly the rows that moved.
if GC.Collection and GC.Collection.OnChange then
  GC.Collection.OnChange(function() GC.Sniper._QueueRowFit() end)
end

-- E.2: re-stamps every sortable header's label with a " ▼"/" ▲" suffix on whichever one is
-- active (▼ = descending, ▲ = ascending); every other header falls back to its plain base
-- text. sortHeaders is populated once by the addHeader calls. Literal UTF-8 glyphs
-- (not \xXX escapes -- WoW's client Lua is 5.1, which has no hex string escape) in a file
-- saved as UTF-8; Lua strings are just byte arrays so this needs no special handling.
--
-- It also re-stamps EVERY heading label, sortable or not, and every caller that re-shows the
-- row goes through here: a one-line (SetMaxLines(1)) FontString inside a frame that was
-- hidden and shown again -- the header row behind the Sell/Sold/BUY tabs, or the whole window
-- -- can come back with its text simply not drawn, tooltips still working over empty cells.
-- Setting the text it already holds is a no-op to the client and does not make it draw, so
-- each label is cleared, set, hidden and shown -- the cure UI/BuyFrame.lua's restampHeadings
-- measured in game, and UI/SoldFrame.lua's put() applies to every string it writes. A sortable heading is in header.cells
-- and sortHeaders both, so the text is settled first and every label is stamped once, arrow
-- included.
local function updateHeaderSortIndicators()
  local texts = {} -- label -> the text it draws
  local header = frame and frame.headerRow
  if header and header.cells then -- specs fake headerRow as a bare Show/Hide stub
    for _, cell in pairs(header.cells) do texts[cell.label] = cell.baseText end
    if header.itemCell then texts[header.itemCell.label] = GC.L["ITEM"] end
  end
  for key, h in pairs(sortHeaders) do
    local active = sortOverride and sortOverride.key == key
    texts[h.label] = active and (h.base .. (sortOverride.desc and " ▼" or " ▲")) or h.base
  end
  for label, text in pairs(texts) do
    label:SetText("")
    label:SetText(text)
    if label.Hide and label.Show then label:Hide(); label:Show() end
  end
end

-- Header OnMouseDown handler (E.2): first click on a column sorts by it descending (biggest
-- raw value first, see SORT_VALUE); a second click on the SAME column flips to ascending.
-- Clicking a different column always starts over at descending. Never touches sortedDeals()'s
-- own backing order -- only renderList()'s copy.
-- ITEM ("new") is a switch instead: newest first, then the usual order again (GC.BoardNew.ToggleSort).
-- It is the one sort the board keeps across sessions (settings.sniper.newestFirst, read where the
-- header is built): a player who watches the board for new deals wants it every time.
local function onHeaderSortClick(key)
  if key == "new" then
    sortOverride = GC.BoardNew.ToggleSort(sortOverride)
  elseif sortOverride and sortOverride.key == key then
    sortOverride.desc = not sortOverride.desc
  else
    sortOverride = { key = key, desc = true }
  end
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if cfg then cfg.newestFirst = GC.BoardNew.IsNewestFirst(sortOverride) or nil end
  updateHeaderSortIndicators()
  if GC.BoardHold then GC.BoardHold.Clear() end -- the list is drawn anew: nothing to keep still
  refreshRows()
end

-- The second board's tab: its name, the line under it and its tooltip. In retail it is FLIPS (owner,
-- 2026-12-05): gear, pets and recipes to buy under the region's price and sell again, here or on
-- another of the player's realms (GC.SellRoute), none of them sure enough of its sale speed for
-- SAFE. WoW: Forever keeps ITEMS (UI/SniperFrame_Camelot.lua).
function GC.Sniper._ItemsBoardWords()
  return GC.L["FLIPS"], GC.L["gear, pets, recipes"],
    GC.L["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."]
end

-- The button at the right end of the board tabs' row (`owner.lackToggle`): retail's "Only what I
-- lack", up on the Items board of realm rows alone. WoW: Forever puts its kinds menu in the slot
-- (UI/SniperFrame_Camelot.lua).
function GC.Sniper._PaintBoardToggle(owner)
  local lack = owner.lackToggle
  local shown = GC.Sniper._RealmBoard()
  if shown then lack:Show() else lack:Hide() end
  lack:SetVariant(GC.Sniper._OnlyLack() and "active" or "ghost")
end

-- Re-derives both board chips from the setting and from the Items store's own size. Same
-- contract as refreshAutoButton/refreshScanButton/refreshVerifyButton: driven off refreshRows
-- and the 0.25s ticker through it, rather than hooked into every place a realm row can land,
-- so a new path cannot silently leave a stale count on the toolbar. The count is what makes
-- the switch worth having while the player is on Commodities: it says how much is waiting on
-- the other board without moving them off this one.
function GC.Sniper._PaintBoardChips(target)
  local owner = target or frame
  local chips = owner and owner.boardChips
  if not chips then return end
  -- The Items board holds its Rare finds rows too. WoW: Forever's Items board is the player's own
  -- scan's non-commodity rows alone (sortedDeals), which this never counted: "ITEMS" with no
  -- number sat over 18 rows while the readout said "deals 33" (review 2026-11-06).
  local count = GC.Sniper._RealmCount() + #GC.Sniper._RareRows()
  if GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled() and GC.ForeverDeals then
    count = 0
    -- Not the rows the player's own filters keep off that board (GC.DealMath.FiltersAdmit).
    local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
    for _, deal in ipairs(GC.ForeverDeals.Built()) do
      if deal.board == "items" and not (GC.DealMath and not GC.DealMath.FiltersAdmit(deal, cfg)) then
        count = count + 1
      end
    end
  end
  -- The count on the ITEMS tab's icon, none at 0: "0" is a promise of a number that is not there.
  if chips.items and chips.items.SetCount then chips.items:SetCount(count) end
  local board = GC.Sniper._Board()
  -- Stamped every time, for the reason refreshAutoButton gives.
  for id, chip in pairs(chips) do
    chip:SetVariant(board == id and "active" or "ghost")
  end
  -- "Only what I lack" is the Items board's (of realm rows) alone. The gold line beside the chips
  -- ends where the toggle begins while it is up, and at the window's edge otherwise: anchored to
  -- the hidden toggle it would lose the room the line needs to be drawn at all.
  -- None yet on the frame's first paint, which comes before the toggle is made.
  if not owner.lackToggle then return end
  GC.Sniper._PaintBoardToggle(owner)
  GC.Sniper._LayoutBoardRow(owner)
end

-- The chips' row, right to left: the AUTO readout under the toolbar's square buttons (DEALS while
-- the auction house is open, GC.Sniper._PaintAutoReadout), "Only what I lack" (Items board), then the gold
-- line in whatever room is left beside the chips. Each ends where the next shown one begins: anchored to a hidden one it would lose the room
-- it needs to be drawn at all. Laid out again only when what is shown changed.
function GC.Sniper._LayoutBoardRow(target)
  local owner = target or frame
  local chips = owner and owner.boardChips
  if not (chips and owner.boardY and owner.boardRowH) then return end
  local lack, line = owner.lackToggle, owner.goldLine
  local lackShown = lack ~= nil and lack:IsShown() and true or false
  local lineShown = line ~= nil and line:IsShown() and true or false
  local readout = owner._readoutOn == true and owner.readoutTop ~= nil
  local inset = owner.panelInset or 0
  local width = math.floor(owner.GetWidth and owner:GetWidth() or 0)
  local least = lineShown and WIN.BOARD_LINE_MIN or 0
  local key = (lackShown and "l" or "-") .. (lineShown and "g" or "-") .. (readout and "r" or "-") .. width .. ":" .. inset .. ":" .. (Theme.Scale and Theme.Scale() or 1)
  if owner._boardRowLayout == key then return end
  owner._boardRowLayout = key
  local rowY = owner.boardY - owner.boardRowH / 2
  local right = -(WIN.CONTENT_RIGHT_GUTTER + inset) -- the square buttons' right edge
  -- The tabs' lines (what is on each board) go, all of them and whole, when the row is short of
  -- room: the gold line beside the tabs keeps WIN.BOARD_LINE_MIN, the readout WIN.READOUT_W. The readout then has what is left, up to WIN.READOUT_W, and its lines
  -- drop their least important parts to fit it (Core/AutoReadout.lua); it never reaches a tab.
  owner._readoutWidth = 0
  if width > 0 then
    local row = width - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER
      - (lackShown and (lack:GetWidth() or 0) + Theme.pad.m or 0)
    local function tabsWidth(withLines)
      local sum = 0
      for _, chip in pairs(chips) do
        if chip.ShowSub then
          chip:ShowSub(withLines)
          chip:Fit()
          sum = sum + (chip:GetWidth() or 0) + Theme.pad.xs
        end
      end
      return sum
    end
    -- The readout's full width at the font scale in force; the gold line's room only while it is up
    -- (without the readout the tabs keep it as before).
    local need = readout and math.ceil(WIN.READOUT_W * (Theme.Scale and Theme.Scale() or 1)) or 0
    local lines = least > 0 and least + Theme.pad.m or 0
    local tabs = tabsWidth(true)
    if tabs > row - math.max(WIN.BOARD_LINE_MIN, lines + (readout and need + Theme.pad.m or 0)) then tabs = tabsWidth(false) end
    if readout then
      owner._readoutWidth = math.max(0, math.floor(math.min(need, row - inset - tabs - Theme.pad.m - lines)))
    end
  end
  local readoutW = owner._readoutWidth
  if owner.readoutTop then
    owner.readoutTop:ClearAllPoints()
    owner.readoutTop:SetPoint("BOTTOMRIGHT", owner, "TOPRIGHT", right, rowY + 1)
    owner.readoutBottom:ClearAllPoints()
    owner.readoutBottom:SetPoint("TOPRIGHT", owner, "TOPRIGHT", right, rowY - 1)
    if owner.readoutHit then
      owner.readoutHit:ClearAllPoints()
      owner.readoutHit:SetPoint("RIGHT", owner, "TOPRIGHT", right, rowY)
      owner.readoutHit:SetSize(math.max(readoutW, 1), owner.boardRowH)
    end
    owner._readoutFit = nil -- a new width is a new fit
    -- Fitted again at once: the painter's next turn is up to a second away, and until it came the
    -- lines written for the whole row ran over the tabs the buy window had just moved them onto
    -- (owner's screenshot, 2026-12-01: "Gear loop: last round 102 s" across BLACKWATER).
    if owner._readoutLines then GC.Sniper._FitAutoReadout(owner) end
  end
  -- What ends where the readout begins: the toggle, or the texts while it is down.
  local edge = readoutW > 0 and right - readoutW - Theme.pad.m or -WIN.CONTENT_RIGHT_GUTTER
  if lack then
    lack:ClearAllPoints()
    lack:SetPoint("RIGHT", owner, "TOPRIGHT", edge, rowY)
  end
  -- The gold line takes the whole room between the ITEMS chip and the toggle (or the window's edge) and
  -- wraps in it, over two lines and no more: the column headers sit right under the row.
  if line then
    line:ClearAllPoints()
    line:SetPoint("LEFT", chips.items, "RIGHT", Theme.pad.m, 0)
    if lackShown then
      line:SetPoint("RIGHT", lack, "LEFT", -Theme.pad.m, 0)
    else
      line:SetPoint("RIGHT", owner, "TOPRIGHT", edge, rowY)
    end
  end
end

-- The visit's result (UI/SessionStats.lua), left of WHEEL (or of SCAN, where that is not up): the tabs' row
-- under it had too much in it already (owner, 2026-12-28). The status line keeps WIN.STATUS_MIN beside it:
-- short of that the plaque drops its word, then goes up to the window's title strip, which is free unless
-- the window is docked (the auction house's own title is there) or says how old its prices are, and where
-- that is not free either it is its coin alone, a square like SCAN.
function GC.Sniper._PlaceVisit(target)
  local owner = target or frame
  local box = owner and owner.sessionText
  if not (box and box.figureWidth and owner.toolbarDivider and owner.fullScanBtn) then return end
  local wheel = owner.wheelBtn
  local wheelShown = wheel ~= nil and wheel:IsShown() and true or false
  local beside = wheelShown and wheel or owner.fullScanBtn
  local shown = box:IsShown() and true or false
  local face, strip = "full", false
  if shown then
    local xs, s, m = Theme.pad.xs, Theme.pad.s, Theme.pad.m
    -- SCAN and the check button right of it are the same square.
    local right = owner.fullScanBtn:GetWidth() * 2 + xs + (wheelShown and wheel:GetWidth() + xs or 0)
    local room = (owner:GetWidth() or 0) - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER - (owner.panelInset or 0)
      - owner.autoBtn:GetWidth() - m - 7 - s - right - m - 2 * s
    local full, bare = GC.SessionStats.Widths(box)
    local stale = owner.staleText
    if room - full >= WIN.STATUS_MIN then
      face = "full"
    elseif room - bare >= WIN.STATUS_MIN then
      face = "bare"
    elseif not owner.goldcapDockHost and owner.closeBtn and not (stale and stale.IsShown and stale:IsShown()) then
      strip = true
    else
      face = "coin"
    end
  end
  local key = (shown and "v" or "-") .. (wheelShown and "w" or "-") .. face .. (strip and "s" or "t")
    .. box.figureWidth .. ":" .. box.wordWidth
  if owner._visitPlace == key then return end
  owner._visitPlace = key
  box:ClearAllPoints()
  if strip then
    -- On the title's line, a little under the close button's middle, off the window's top edge.
    box:SetPoint("RIGHT", owner.closeBtn, "LEFT", -Theme.pad.m, -2)
  else
    box:SetPoint("RIGHT", beside, "LEFT", -Theme.pad.m, 0)
  end
  GC.SessionStats.Fit(box, face, strip)
  -- The divider, and the status line that runs up to it, make room for what stands on its right. Beside the
  -- plaque, which has an edge of its own, it only holds the place.
  local among = shown and not strip
  owner.toolbarDivider:ClearAllPoints()
  owner.toolbarDivider:SetPoint("RIGHT", among and box or beside, "LEFT", -Theme.pad.s, 0)
  owner.toolbarDivider:SetAlpha(among and 0 or 1)
end

-- The "Only what I lack" toggle: the setting is a preference, kept like the board choice.
function GC.Sniper._ToggleOnlyLack()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if not cfg then return end
  cfg.onlyLack = not cfg.onlyLack
  trace("onlyLack: " .. tostring(cfg.onlyLack))
  if frame and frame.scroll then frame.scroll:SetVerticalScroll(0) end
  GC.Sniper._PaintBoardChips()
  refreshRows()
end

-- The board switch itself. Persists the choice (it is a preference, not a session state --
-- a player who works the Items board should not be handed Commodities again on every login),
-- then re-paints the chips, re-stamps the header sort indicator (the heading labels are
-- one-line FontStrings and the sort arrow belongs to whichever board is now up) and re-renders.
-- Scroll goes back to the top: a different board is a different list, and the old one's
-- scroll offset describes rows that are not there any more.
function GC.Sniper._SetBoard(id)
  local board = (id == "items") and "items" or "commodities"
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if cfg then cfg.board = board end
  trace("board: " .. board)
  if frame and frame.scroll then frame.scroll:SetVerticalScroll(0) end
  GC.Sniper._PaintBoardChips()
  updateHeaderSortIndicators()
  if GC.BoardHold then GC.BoardHold.Clear() end
  refreshRows()
  -- One browse buffer serves both the pass's pages and the poll's keys batches, and the two
  -- cannot share it: a pass paging under the poll answered the Items board late and the
  -- Commodities board with two-row pages (measured in game: 20 listings over 10 passes).
  -- So the board on screen owns the buffer. Items pauses Auto's pass the way the Sell tab
  -- does (its keys batches then chain freely, one answer starting the next); Commodities
  -- resumes it. A manual pass still in flight is aborted by the pause itself.
  if feedAuto then feedAuto(board == "items" and "pause:items" or "resume:items") end
  if board == "items" and GC.Sniper._TrySendKeysBatch then GC.Sniper._TrySendKeysBatch() end
  GC.Sniper._PaintBoardReadout()
  GC.Sniper._NoteUnderMinimum()
end

-- Read fresh, the same shape as every other GC.Game.IsForever gate in this addon (see
-- UI/ImportDialog.lua's own import guard): goldcap.gg has no WoW: Forever prices yet, so the
-- three places below that would otherwise point a player at /goldcap companion or /goldcap
-- import -- an import that can never succeed there -- say why instead.
local function isForever()
  return GC.Game and GC.Game.IsForever(GC.Game.Passport())
end

-- WoW: Forever (ClickUp 1an60e0029v): how many items the board on screen would show but for its
-- minimum profit, and that minimum, in `pattern`'s words ("%d found under your %s minimum
-- profit." makes "14 found under your 40s minimum profit."); nil when the minimum keeps nothing
-- off. Fields, not locals: this chunk sits at its 200-local ceiling.
function GC.Sniper._UnderMinimum(pattern)
  if not (isForever() and GC.ForeverDeals and GC.ForeverDeals.UnderMinimum) then return nil end
  local n, minimum = GC.ForeverDeals.UnderMinimum(GC.Sniper._Board())
  if n == 0 then return nil end
  return pattern:format(n, GC.Util.FormatMoney(minimum))
end

-- The minimum the empty board's button brings the board on screen down to, nil when there is none to
-- offer (GC.ForeverDeals.LowerMinimum).
function GC.Sniper._LowerMinimum()
  if not (isForever() and GC.ForeverDeals and GC.ForeverDeals.LowerMinimum) then return nil end
  return GC.ForeverDeals.LowerMinimum(GC.Sniper._Board())
end

-- The same on the status line, as "N hidden: the live check refused them", whose hold and hand-back
-- to the readout (GC.Sniper._AgeReadout) it shares. Said when there is news: another tab, another
-- minimum (SETTINGS), or a count that was 0. A count that only moves (vendor prices loading, a gear
-- round) stays quiet. Never on a render, never over a full scan, whose own words hold the line.
-- `fromClock` (the board clock, the gear loop): written only while the line still shows the
-- readout or the last such note, never over "checking live price...", a quote or a buy's note;
-- news it could not say is said at the next chance.
function GC.Sniper._NoteUnderMinimum(fromClock)
  if not (frame and view == "deals" and isForever() and GC.ForeverDeals and GC.ForeverDeals.UnderMinimum) then return end
  if GC.ForeverScan and GC.ForeverScan.Running and GC.ForeverScan.Running() then return end
  local board = GC.Sniper._Board()
  local n, minimum = GC.ForeverDeals.UnderMinimum(board)
  local last = GC.Sniper._underSaid
  local news = n > 0 and not (last and last.board == board and last.minimum == minimum and last.n > 0)
  if not news then
    GC.Sniper._underSaid = { board = board, minimum = minimum, n = n }
    return
  end
  if fromClock then
    local showing = frame.status and frame.status.GetText and frame.status:GetText()
    if showing == nil or (showing ~= GC.Sniper._readoutShown and showing ~= GC.Sniper._hiddenShown) then return end
  end
  GC.Sniper._underSaid = { board = board, minimum = minimum, n = n }
  local text = GC.Sniper._UnderMinimum(GC.L["%d hidden: under your %s minimum profit"])
  GC.Sniper._hiddenShown = text
  setStatus(text, 4)
end

-- The Items board's look at its whole set that the player is waiting on (owner, retail 2026-10-11:
-- twenty seconds of an empty board with nothing saying a check was running, SCAN reading idle and
-- the status line showing the Commodities pass's numbers). The close wipes the board's store, so
-- the first round of every visit to the auction house is one; so is a round the player asks for
-- with SCAN on this board. The rounds after it run quietly for as long as the board is open: were
-- they announced, SCAN would light every few seconds and say nothing. Retail only: on WoW: Forever
-- this board is the player's own scan's. Returns the size of the set and how much of it has
-- answered this round, or nil.
function GC.Sniper._ItemsChecking()
  if view ~= "deals" or not ahOpen or GC.Sniper._Board() ~= "items" or isForever() then return nil end
  local total = GC.Sniper._keyPoll:Count()
  if total == 0 or (GC.Sniper._itemsLooked and not GC.Sniper._itemsAsked) then return nil end
  return total, math.min(total, GC.Sniper._keysFoldedThisCycle or 0)
end

-- The status line on the Items board says this board's own numbers: how much of the set has
-- answered while a look runs, then its deals and the size of the set it keeps watching -- the same
-- two numbers in the same places until something changes. nil where the board has none.
function GC.Sniper._ItemsReadout()
  if GC.Sniper._Board() ~= "items" or isForever() then return nil end
  local total, answered = GC.Sniper._ItemsChecking()
  if total then return (GC.L["checking items %d of %d"]):format(answered, total) end
  local watching = GC.Sniper._keyPoll:Count()
  if watching == 0 then return nil end
  local count = GC.Sniper._RealmCount()
  local found = count > 0 and GC.Util.Colored(GC.Kit.Tokens.color.goldText, count) or "0" -- as the pass's readout
  return (GC.L["deals %s · watching %d items"]):format(found, watching)
end

-- Puts the board on screen's readout on the status line: the Items board's own, or the last
-- Commodities pass's. Written on the edges that change it (a board switch, an answer, a SCAN
-- press), never off the ticker, which would wipe every one-shot line within a quarter second.
-- WoW: Forever's line is its scan's, on both boards, and is left alone.
function GC.Sniper._PaintBoardReadout()
  if view ~= "deals" or isForever() then return end
  if GC.Sniper._Board() == "items" then
    setStatus(GC.Sniper._ItemsReadout() or "")
  else
    setStatus(GC.Sniper._readout or "")
  end
end

-- SCAN on the Items board: this board's whole set again, now. A round already out is joined --
-- SCAN lights for it and nothing more is sent; otherwise a fresh one starts at once, inside the
-- breather the board's own loop keeps between rounds (see _TrySendKeysBatch).
function GC.Sniper._LookAtItemsAgain()
  local poll = GC.Sniper._keyPoll
  if poll:Count() == 0 then return end
  GC.Sniper._itemsAsked = true
  local roundOut = poll:HasPending() or (GC.Sniper._keysAwaiting ~= nil and GC.Sniper._keysOwner == "sniper")
  if not roundOut then GC.Sniper._keysCycleDoneAt = nil end
  GC.Sniper._TrySendKeysBatch()
  GC.Sniper._PaintBoardReadout()
end

-- The close forgets the visit's look along with the store it filled (OnAuctionHouseClosed).
function GC.Sniper._ForgetItemsVisit()
  GC.Sniper._itemsLooked, GC.Sniper._itemsAsked = nil, nil
  GC.Sniper._keysFoldedThisCycle = 0
end

-- B: import staleness, in seconds since GC.db.imported.ts (nil = never imported this realm).
local function importAgeSeconds()
  local ts = GC.db and GC.db.imported and GC.db.imported.ts
  if not ts then return nil end
  local age = time() - ts
  return age < 0 and 0 or age -- a clock skew or bad ts must never show a negative age
end

-- Refreshes the staleness FontString from the CURRENT import age. Called on AH show and
-- after every full scan completes (deals are the moment the player is about to act on
-- prices, so that's when staleness should be freshest), not on a timer -- the age only
-- matters at those decision points.
--
-- Companion nudge: GC.Data.OriginState() ("none"|"manual"|"app") is the one source of truth
-- for where these prices came from (Core/Data.lua). "none" and "manual" both point the player
-- at the free Companion (/goldcap companion) rather than leading with the manual paste, and
-- the banner itself becomes a click target for the same dialog -- see the lazily-built
-- frame.staleHit region below. "app" data already comes from the Companion, so its wording
-- and lack of a click target are both unchanged.
local function refreshStaleText()
  if not frame or not frame.staleText then return end
  -- Lazily built once: an invisible hit-region tracking staleText's own bounds (FontString/
  -- Texture objects can't take mouse scripts themselves -- same pattern as createHeaderRow's
  -- header hit-frames and the purchase dialog's itemHit). EnableMouse is re-set on every
  -- refresh below rather than at construction, since it depends on the current origin.
  if not frame.staleHit then
    local hit = CreateFrame("Frame", nil, frame)
    hit:SetAllPoints(frame.staleText)
    hit:SetScript("OnMouseUp", function(_, button)
      if button == "LeftButton" then GC.CompanionUI.Show() end
    end)
    -- The banner sits inside the 32px title bar, right-justified against the close button, so
    -- an EnableMouse'd hit region here would otherwise swallow the title bar's own drag (see
    -- Theme.TitleBar's `bar`, a sibling frame at the same level) for its whole width. Forward
    -- drag exactly the way Theme.lua's TitleBar does, IsMovable guard included -- a docked
    -- window (GC.Sniper.SetDocked) flips SetMovable off, and StartMoving on an immovable frame
    -- is a Lua error, not a no-op.
    hit:RegisterForDrag("LeftButton")
    hit:SetScript("OnDragStart", function() if frame:IsMovable() then frame:StartMoving() end end)
    hit:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    frame.staleHit = hit
  end

  local age = importAgeSeconds()
  local origin = GC.Data.OriginState()
  -- Defensive: OriginState() and importAgeSeconds() both read GC.db.imported.ts today, so a
  -- non-"none" origin with no age should never happen -- but nothing enforces that invariant
  -- across the two functions, and "attempt to compare nil with number" below would be an ugly
  -- way to find out it broke. Treat the divergence as "none" rather than raising.
  if origin ~= "none" and not age then origin = "none" end
  -- WoW: Forever takes no import (Core/Data.lua refuses every retail string there): its prices are
  -- the player's own scan and the Companion's crowd payload, so this banner, which is about
  -- imports, has nothing to say there. It said "goldcap.gg prices for WoW: Forever are not out
  -- yet.", written before the crowd payload existed and wrong since; nobody saw it until
  -- 2026-10-09, when the window's glass stopped hiding this line, and it read as nonsense.
  local forever = isForever()
  frame.staleHit:EnableMouse(origin ~= "app" and not forever)

  -- Live price caps, addon task 6: text/color/shown are decided here and applied once at the
  -- end, rather than each branch calling SetText/SetTextColor/Show/Hide directly as before --
  -- the caps freshness note below needs to APPEND to (or stand in for) whatever this decided,
  -- including the "hide the banner entirely" case, without reading the widget back
  -- (frame.staleText is a bare fake in several specs, with no GetText/IsShown of its own).
  local text, color, shown

  if forever then
    shown = false
  elseif origin == "none" then
    -- Kept short deliberately: staleText is SetWordWrap(false) and right-justified against the
    -- title bar, so it overflows leftward rather than truncating -- the longer "install GoldCap
    -- Companion" phrasing risked overlapping the window title at RESIZE_MIN_WIDTH (640).
    text = GC.L["no prices yet: /goldcap companion or /goldcap import"]
    color, shown = Theme.color.red, true
  elseif origin == "app" then
    if age < LIM.STALE_YELLOW_SECONDS then
      shown = false
    elseif age < LIM.STALE_RED_SECONDS then
      text = (GC.L["auto-synced %dh ago"]):format(math.floor(age / 3600))
      color, shown = Theme.tier.SUSPECT, true
    else
      text = GC.L["auto-synced data stale: /goldcap import"]
      color, shown = Theme.color.red, true
    end
  else -- manual
    if age < LIM.STALE_YELLOW_SECONDS then
      -- Fresh manual data used to hide the banner entirely; it now stays up, dim, as the
      -- nudge toward the Companion -- the whole point is that "fresh" here still means
      -- "will go stale on its own", unlike auto-synced data.
      text = GC.L["manual import. Companion keeps this fresh: /goldcap companion"]
      color, shown = Theme.color.fgDim, true
    elseif age < LIM.STALE_RED_SECONDS then
      text = (GC.L["import %dh old"]):format(math.floor(age / 3600))
      color, shown = Theme.tier.SUSPECT, true
    else
      text = GC.L["import stale: /goldcap import or /goldcap companion"]
      color, shown = Theme.color.red, true
    end
  end

  -- Caps freshness is independent of the import-origin banner above: a companion-synced cap
  -- list is on its own clock, so a player running an all-caps alert group with fresh (or no)
  -- imports still needs to know how current the price ceilings they're being shown are.
  -- _G.date is a WoW-injected global, absent under busted (see UI/SoldFrame.lua's own guard
  -- for the same fact) -- this degrades to nothing where it isn't stubbed, rather than erroring.
  --
  -- Final review M4: date() was handed GeneratedAt() straight, and a caps file carrying no
  -- generatedAt (or a malformed one) answers nil -- date(fmt, nil) is date(fmt), i.e. NOW, so
  -- the banner would have claimed ceilings of unknown age were minted this minute. Say nothing
  -- rather than say that. M5: shortened, and shown only while the window has room for it --
  -- staleText does not wrap and is right-justified against the close button, so it overflows
  -- LEFTWARD into the window title, and appending to an already-long origin banner at
  -- RESIZE_MIN_WIDTH (640) is exactly where the two meet.
  local generatedAt = GC.Caps and GC.Caps.GeneratedAt() or nil
  local width = (frame.GetWidth and frame:GetWidth()) or 0
  if GC.Caps and GC.Caps.Count() > 0 and type(generatedAt) == "number" and _G.date
      and width > WIN.RESIZE_MIN_WIDTH then
    local capsNote = (GC.L["%d caps · %s"]):format(GC.Caps.Count(), _G.date("%H:%M", generatedAt))
    text = shown and (text .. "  " .. capsNote) or capsNote
    color = color or Theme.color.fgDim
    shown = true
  end

  if shown then
    frame.staleText:SetText(text)
    frame.staleText:SetTextColor(color[1], color[2], color[3])
    frame.staleText:Show()
  else
    frame.staleText:Hide()
  end
  -- The visit's result stands in the title strip only while nothing else does there.
  GC.Sniper._PlaceVisit()
  -- SELL's buttons have its place at the right end of the title strip (UI/Sell/Toolbar.lua).
  if GC.SellUI and GC.SellUI.Toolbar.PlaceStale then GC.SellUI.Toolbar.PlaceStale() end
end

-- Whether the loaded data can ever arm the sniper at all -- see Core/Trigger.lua's own comment.
-- Only fact-bearing items matter (GC.Trigger.For needs a stressUnit), and GC.Data.FactItemIds is
-- the one list of them, the region payload's and the import's together. _UpdateEmptyState is
-- driven by renderList()/refreshRows() and the 0.25s ticker, so a naive re-walk here would walk
-- thousands of items ~4x/second while a large import's board stays empty. Memoized instead, on the
-- list's own identity (FactItemIds hands back the same table while nothing changed) and the two
-- settings GC.Trigger.For reads. Cached on GC.Sniper._armedCache -- a table field, not a new
-- top-level local, so this costs no headroom (see the addon's engineering notes' local-ceiling note).
local function anyItemArmed()
  local ids = GC.Data.FactItemIds and GC.Data.FactItemIds()
  if not ids or #ids == 0 then return false end
  local sniperSettings = GC.db and GC.db.settings and GC.db.settings.sniper
  if not sniperSettings then return false end
  local minimumProfitCopper = sniperSettings.minimumProfitCopper
  local minimumRoi = sniperSettings.minimumRoi
  local cache = GC.Sniper._armedCache
  if cache and cache.ids == ids
      and cache.minimumProfitCopper == minimumProfitCopper and cache.minimumRoi == minimumRoi then
    return cache.result
  end
  local result = GC.Trigger.AnyArmed(ids, GC.Data.GetItemValue, sniperSettings)
  GC.Sniper._armedCache = { ids = ids, minimumProfitCopper = minimumProfitCopper,
    minimumRoi = minimumRoi, result = result }
  return result
end

-- One line at the top of the board while the character cannot pay for anything on it: no gold at
-- all, or no row on the board its gold can buy by the rule that board's buy is held to. Owner
-- report 2026-09-24: a character with no gold watched the board for an hour and concluded the
-- market had no deals. The rows say what each buy needs (GC.BoardRows' "needs"); this says why
-- none of them can go.
--
-- The rule is each board's own, not an approximation of it (review I-3). A commodity is held to
-- the per-buy share of the wallet (GC.SniperDecision.BuyLimits -- the capital gate a Check
-- applies to its smallest buy, one unit at the row's price). A realm lot on the Items board is
-- held to the wallet itself -- the realm arm's `total > GetMoney()` and PlaceBid, nothing else --
-- and a YOUR PRICE lot to the share as well, as the realm arm holds `capLot`. The lot's total is
-- the row's own Total column. A WoW: Forever row, on either board, is held to the Forever limits
-- (GC.ForeverDeals.BuyLimits), as its Check and the realm arm's `ceilingLot` are.
--
-- Painted from the render it describes (refreshRows) and again on PLAYER_MONEY
-- (GC.Sniper.OnPlayerMoney), since gold arriving changes it with nothing on the board moving.
-- Fields, not locals: this chunk sits near its 200-local ceiling.
-- The words of that line. On WoW: Forever, with something in the bags the auction house pays for,
-- it also says what that comes to and where to post it: a new character that cannot pay for any
-- find can still make gold from what it carries (owner, 2026-11-07: 9s14c, the board's finds out
-- of reach, "no benefit from the addon"). The bags are walked at most once in 10 s: the line is
-- painted on every render, and a render comes with every browse page.
function GC.Sniper._GoldLineText(now)
  local plain = GC.L["Not enough gold on this character to buy what GoldCap finds"]
  if not (isForever() and GC.ForeverValue and GC.ForeverValue.RealBagTotals) then return plain end
  local memo = GC.Sniper._bagLineMemo
  if memo and now - memo.at < 10 then return memo.text end
  local ok, totals = pcall(GC.ForeverValue.RealBagTotals)
  local text = plain
  if ok and type(totals) == "table" and type(totals.ah) == "number" and totals.ah > 0 then
    text = GC.L["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."]
      :format(GC.Util.FormatMoney(totals.ah))
  end
  GC.Sniper._bagLineMemo = { at = now, text = text }
  return text
end

function GC.Sniper._PaintGoldLine(list)
  local line = frame and frame.goldLine
  if not line then return end
  -- A client global, read defensively for the same reason every cross-module call in this file
  -- is guarded: the specs that build this window stub only what their own paths call.
  local wallet = type(GetMoney) == "function" and GetMoney() or nil
  if not wallet then line:Hide() GC.Sniper._LayoutBoardRow() return end
  -- An empty wallet goes through the same walk: nothing fits in it, so the line is up exactly
  -- when there is something on the board -- never over an empty one (review 2026-09-27).
  local limits = GC.SniperDecision.BuyLimits(GC.db.settings.sniper, wallet)
  local items = GC.Sniper._Board() == "items"
  local candidates, buyable = 0, false
  for i = 1, #list do
    local deal = list[i]
    if not deal.pinPlaceholder and (deal.unitPrice or 0) > 0 and not GC.Sniper._Leaving(deal) then
      candidates = candidates + 1
      -- A WoW: Forever row is held to the Forever limits its own buy keeps to
      -- (GC.ForeverDeals.BuyLimits: half the wallet for "Below vendor" at the default share).
      local rowLimits = limits
      if deal.forever and GC.ForeverDeals and GC.ForeverDeals.BuyLimits then
        rowLimits = GC.ForeverDeals.BuyLimits(GC.db.settings.sniper, wallet, deal.forever)
      end
      local fits
      if items then
        -- A WoW: Forever row's capTotal is every lot it found, but its buy is one lot, the
        -- cheapest: held to that, the line no longer said "not enough gold" over a lot the
        -- wallet could pay for (review 2026-11-06).
        local total = deal.forever and deal.unitPrice or deal.capTotal or deal.unitPrice * (deal.qty or 1)
        fits = total <= wallet and (not (deal.cap or deal.forever)
          or (rowLimits ~= nil and total <= rowLimits.budget))
      else
        fits = rowLimits ~= nil and deal.unitPrice <= rowLimits.budget
      end
      if fits then buyable = true; break end
    end
  end
  if candidates > 0 and not buyable then
    line:SetText(GC.Sniper._GoldLineText(time()))
    line:Show()
  else
    line:Hide()
  end
  -- While it is up the session total beside it steps aside (GC.Sniper._LayoutBoardRow).
  GC.Sniper._LayoutBoardRow()
end

-- The board's empty state. An empty list used to be exactly that -- rows silently absent,
-- with the only explanations living in a toolbar counter and a scan-completion status line
-- that the next write erased. That is the TSM failure mode this addon exists to avoid: the
-- filters work, and the player concludes the sniper is broken. When nothing renders, say WHY
-- nothing renders, in the space where the rows would be, picking the dominant cause: no realm
-- import (nothing can pass the safety pre-screen without one), everything filtered/refused
-- (with the counts and where to review them), or genuinely nothing scanned yet.
-- Exposed on GC.Sniper (not a local) so the spec suite can drive it directly.
--
-- Two boards, two empty states. Everything below the import branch is the COMMODITIES board's
-- story (the pre-screen, the refusals, "press Scan") and none of it is true of the Items
-- board, which no scan fills and no pre-screen empties -- it is the key poll's, and the only
-- two things that can leave it blank are having nothing to poll and nothing being cheap.
-- The empty board's line about the player's own filters (renderList's count): without it, a "Min
-- discount %" set high left an empty board with no word why. nil when they kept nothing off.
function GC.Sniper._FilteredLine()
  local n = GC.Sniper._filteredCount or 0
  if n <= 0 then return nil end
  return (GC.L["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."]):format(n)
end

-- WoW: Forever: the prices on this computer are another of the player's auction houses', so the
-- board has little to go by until this one's come, and how to get them; nil otherwise.
function GC.Sniper._ElsewhereLine()
  if not (GC.Data.ForeverPayloadElsewhere and GC.Data.ForeverPayloadElsewhere()) then return nil end
  return GC.L["The GoldCap Companion brought another auction house's prices."] .. "\n"
    .. GC.L["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."]
end

function GC.Sniper._UpdateEmptyState(shownCount)
  local label = frame and frame.emptyText
  if not label then return end
  -- Under the words while a WoW: Forever scan runs on an empty board (the branch that says so,
  -- below): the loading ring, so the player sees the scan working, not a stuck window (owner,
  -- 2026-12-06). Shown or hidden only when that changes: every tick of a scan asks again, and each
  -- Show would start the ring over.
  local ring = frame.emptySpinner
  if ring then
    local turning = shownCount <= 0 and view == "deals" and isForever() and GC.Sniper.ScanActive() and true or false
    if ring:IsShown() ~= turning then ring:SetShown(turning) end
  end
  local board = GC.Sniper._Board()
  -- The paging guard is the commodity scan's: it exists so a board that is mid-refill does not
  -- flash an explanation of its own emptiness. A pass says nothing about the Items board, so it
  -- must not silence it either.
  if shownCount > 0 or view ~= "deals" then
    label:Hide()
    return
  end
  -- A scan is running and the board is empty. WoW: Forever: say so, steadily -- the verdict on
  -- the last scan is not in until this one ends. It used to be gated on the browse pass paging
  -- alone, which is false while the dump is awaited and read and flips between pages, so "No
  -- deals in your last scan" blinked on and off all through one scan (owner, beta 2026-09-30).
  -- The rows themselves are not cleared by a scan there: the board reads the saved fold, which
  -- only changes when the scan commits. Retail keeps its own rule: a mid-refill commodity board
  -- says nothing.
  -- WoW: Forever: the rows the live Check refused (the cheap lots go in minutes, and a scan's deals
  -- are Checked one by one) are hidden, not gone, and that is why the board is empty: it comes
  -- first. Auto keeps the scan state on between full scans, and the board said only "Scanning the
  -- auction house…" under HIDDEN 2 and a readout still counting them (owner, 2026-11-23).
  local refusedLine = refusedCount > 0 and (GC.L["%d refused by live checks. Press %s above to review them"]):format(
    refusedCount, WIN.InlineIcon(frame.verifyBtn, GC.L["HIDDEN %d"]:format(refusedCount))) or nil
  if GC.Sniper.ScanActive() then
    if isForever() then
      -- Named a full scan, so a player waiting out a minute or two on an empty board knows what
      -- runs (owner, 2026-12-06).
      local text = GC.L["Full scan of the auction house…"] .. "\n"
        .. GC.L["Deals appear as soon as the scan finds them."]
      -- Auto keeps the scan state on between scans, so the player's own filters are said here too,
      -- and the board's minimum profit last, right over the button that brings it down: a player on
      -- 40s saw "Full scan…" over an empty ITEMS all day and took the addon for broken (2026-12-16).
      local filtered = GC.Sniper._FilteredLine()
      if filtered then text = text .. "\n" .. filtered end
      local elsewhere = GC.Sniper._ElsewhereLine()
      if elsewhere then text = text .. "\n\n" .. elsewhere end
      if GC.Sniper._LowerMinimum() then
        text = text .. "\n\n" .. GC.Sniper._UnderMinimum(GC.L["%d found under your %s minimum profit."])
      end
      label:SetText(refusedLine and (refusedLine .. "\n" .. text) or text)
      label:Show()
      return
    end
    if board == "commodities" then
      label:Hide()
      return
    end
  end
  local screened = GC.Sniper._screenedCount or 0
  local text
  if GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled() then
    -- WoW: Forever: the rows are the player's own scan's (Core/ForeverDeals.lua), on both boards.
    -- The items the board's minimum profit keeps off (ClickUp 1an60e0029v): 40s for gear left
    -- COMMODITIES empty with not a word why (2026-12-01).
    local under = GC.Sniper._UnderMinimum(GC.L["%d found under your %s minimum profit."])
    if GC.ForeverScan.Fold and GC.ForeverScan.Fold() and refusedLine then
      text = GC.L["No deals passed the safety checks right now."] .. "\n" .. refusedLine
      if under then text = text .. "\n" .. under end
    elseif GC.ForeverScan.Fold and GC.ForeverScan.Fold() and under then
      -- The button under the words does it, where there is one (UI/SniperFrame_Camelot.lua).
      text = GC.Sniper._LowerMinimum() and under or under .. "\n" .. GC.L["Lower it in Settings to see them."]
    elseif GC.ForeverScan.Fold and GC.ForeverScan.Fold() then
      text = GC.L["No deals in your last scan."] .. "\n"
        .. GC.L["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."]
    else
      text = GC.L["No scan of this auction house yet."] .. "\n"
        .. GC.L["GoldCap scans when you open the auction house; SCAN on this board scans again."]
    end
    local filtered, elsewhere = GC.Sniper._FilteredLine(), GC.Sniper._ElsewhereLine()
    if elsewhere then text = elsewhere .. "\n\n" .. text end
    label:SetText(filtered and (text .. "\n" .. filtered) or text)
    label:Show()
    return
  end
  -- Opened away from the auction house (the minimap menu, /goldcap): no scan runs and no key
  -- is polled until it opens, so "press Scan" or "keeps checking" would not be true here
  -- (owner 2026-10-29, Deals board from the minimap). Without prices the import story below
  -- still comes first: it holds wherever the window is.
  if not ahOpen and GC.Data.OriginState() ~= "none" then
    label:SetText(GC.L["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."])
    label:Show()
    return
  end
  if board == "items" and GC.Data.OriginState() ~= "none" then
    -- Count(), not the store: an empty poll set means the import carries no region reference
    -- for anything this board could watch, which is a different problem from a full poll set
    -- finding nothing cheap, and needs a different answer. The player's caps on realm items are
    -- watched for this board too, by their own poll (caps fixes 4a) -- a commodity cap is the
    -- other board's.
    local watching = GC.Sniper._keyPoll:Count() > 0
    if not watching and GC.Caps and GC.Caps.Count() > 0 then
      for _, itemID in ipairs(GC.Caps.Targets()) do
        if not GC.Sniper._IsCommodityId(itemID) then watching = true; break end
      end
    end
    if not watching then
      text = GC.L["Nothing to watch on this board yet."] .. "\n"
        .. GC.L["Gear, pets and recipes need an import that carries the region's prices for them. Paste a fresh string from goldcap.gg."]
    elseif GC.Sniper._ItemsChecking() then
      -- Not "nothing cheap" before a single answer has come back: that is a verdict on a look
      -- still running.
      text = (GC.L["Checking %d gear, pets and recipes…"]):format(GC.Sniper._keyPoll:Count()) .. "\n"
        .. GC.L["Deals appear here as the auction house answers."]
    else
      text = GC.L["No gear, pets or recipes under their region price right now."] .. "\n"
        .. GC.L["GoldCap keeps checking them while this board is open."]
    end
  elseif GC.Data.OriginState() == "none" then
    -- A companion that is syncing into an addon that cannot read what it writes looks
    -- exactly like a companion that is not running. Say which one it is -- but only here,
    -- where there are no prices at all: a player who already has a working import is
    -- better served by the filtered/refused counts below, and hears about the failed sync
    -- in chat and in /goldcap status.
    local appErr = GC.Data.AppDataError and GC.Data.AppDataError()
    if appErr then
      text = GC.L["The Companion is syncing, but this addon could not read what it wrote:"] .. "\n"
        .. GC.Data.DescribeImportError(appErr.reason) .. "."
    else
      text = GC.L["No deals to show, and no realm prices yet."] .. "\n"
        .. GC.L["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] .. "\n"
        .. GC.L["or paste a string from goldcap.gg with /goldcap import."]
    end
  elseif not anyItemArmed() then
    text = GC.L["Import from goldcap.gg to arm the sniper"]
  elseif refusedCount > 0 or screened > 0 then
    local parts = {}
    if screened > 0 then
      parts[#parts + 1] = GC.L["%d filtered out: hard to resell, or under your Min profit per buy"]:format(screened)
    end
    if refusedCount > 0 then
      -- The button is the rogue's icon now (createFrame): the sentence shows it.
      parts[#parts + 1] = (GC.L["%d refused by live checks. Press %s above to review them"]):format(
        refusedCount, WIN.InlineIcon(frame.verifyBtn, GC.L["HIDDEN %d"]:format(refusedCount)))
    end
    text = GC.L["No deals passed the safety checks right now."] .. "\n" .. table.concat(parts, "\n")
  else
    text = GC.L["No deals yet."] .. "\n"
      .. GC.L["Press Scan to search the whole auction house once, or Auto to keep scanning."]
  end
  local filtered = GC.Sniper._FilteredLine()
  label:SetText(filtered and (text .. "\n" .. filtered) or text)
  label:Show()
end


-- One chat print per UI session (not per AH visit -- staleWarnedThisSession only resets on
-- /reload) the first time the import is found stale on AH open.
local function maybeWarnStale()
  if staleWarnedThisSession then return end
  local age = importAgeSeconds()
  if age and age < LIM.STALE_RED_SECONDS then return end -- fresh or yellow: no warning yet
  staleWarnedThisSession = true
  if age then
    local msg = (GC.L["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."]):format(math.floor(age / 3600))
    -- Only for a manual paste: app-synced data is already the Companion's own output, so
    -- telling the player to go get the Companion would be nonsensical there.
    if GC.Data.OriginState() == "manual" then
      msg = msg .. GC.L[" Companion keeps this fresh: /goldcap companion."]
    end
    GC.Print(msg)
  elseif not isForever() then
    -- goldcap.gg has no Forever prices yet, so this line has nothing true to say there -- the
    -- header banner and the Deals empty state already say why, in Forever's own terms.
    GC.Print(GC.L["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."])
  end
end

-- The decision engine owns every purchase-safety judgement. Keep the raw Data shape at this
-- one boundary so a UI caller cannot accidentally make a tier/profit calculation authoritative.
local function marketForDecision(itemID)
  -- One mapping, in SniperDecision, shared with the scan's pre-screen: a second copy here
  -- would drift the first time a field is renamed on the import side.
  return GC.SniperDecision.MarketFromValue(GC.Data.GetItemValue(itemID))
end

-- The deposit the decision subtracts from the projected profit is the deposit the player will
-- actually pay, which depends on how long they list for: settings.sniper.postDuration (1 = 12h,
-- 2 = 24h, 3 = 48h), the very setting Services/Sell/Post.lua's own postDuration() posts at. This
-- was
-- hardcoded to 24h, so a player selling at 48h was quoted a cheaper deposit than the resale
-- costs. Same "anything that is not exactly one of the three falls back to 2" contract as the
-- Sell tab's reader -- a hand-edited value must never reach the API.
local function depositFor(itemID, quantity)
  local settings = GC.db and GC.db.settings and GC.db.settings.sniper
  -- A followed group's duration first (Core/GroupRules.lua): a field read on a plain table, no
  -- GoldCap function, since this runs inside the purchase click.
  local duration = GC.GroupRules and GC.GroupRules.durationByItem[itemID] or (settings and settings.postDuration)
  if duration ~= 1 and duration ~= 2 and duration ~= 3 then duration = 2 end
  return C_AuctionHouse.CalculateCommodityDeposit(itemID, duration, quantity)
end

-- WoW: Forever (Core/ForeverDeals.lua): a row from the player's own scan is judged against its
-- ceiling -- the most one unit may cost and still pay -- and never against a market the scan
-- does not have. Every live decision on such an item comes through here: the Check, the hover
-- pre-warm, the verify walk, a typed quantity and the server's quote before Confirm (all of them
-- reach evaluateLive). nil for any item without a Forever ceiling, which is every item on
-- retail. The per-buy limits are the Forever ones (GC.ForeverDeals.BuyLimits, plan 3c
-- Decision 5), for the kind the row was built as. Fields, not locals: this chunk sits near
-- Lua's 200-local ceiling. With `gold`, the same buy past the ceiling and the per-buy limits, out of
-- that much gold: the buy window's "Buy anyway" (GC.SniperDecision.EvaluateCeilingPast).
function GC.Sniper._DecideCeiling(itemID, levels, fixedQuantity, quotedTotal, gold)
  local ceiling = GC.ForeverDeals and GC.ForeverDeals.CeilingFor and GC.ForeverDeals.CeilingFor(itemID)
  if not ceiling then return nil end
  if type(levels) ~= "table" then
    return { status = "WATCH", buyable = false, reasons = { "live_verification_required" } }
  end
  -- What the account holds already fills the units its sales allow (GC.ForeverDeals.CeilingFor).
  if not gold and type(ceiling.maxUnits) == "number" and ceiling.maxUnits <= 0 then
    return { status = "AVOID", buyable = false, reasons = { "held_enough" } }
  end
  local settings = GC.db.settings.sniper
  -- A row measured against what sold takes no more units than its sales allow
  -- (GC.ForeverDeals.CeilingFor's maxUnits, ClickUp 869fpab6a): the per-buy limit's units, lowered.
  local function limitsAt(wallet)
    local limits = GC.ForeverDeals.BuyLimits(settings, wallet, ceiling.kind)
    if not (limits and type(ceiling.maxUnits) == "number" and ceiling.maxUnits < limits.maxQuantity) then
      return limits
    end
    local held = {}
    for k, v in pairs(limits) do held[k] = v end
    held.maxQuantity = ceiling.maxUnits
    return held
  end
  return (gold and GC.SniperDecision.EvaluateCeilingPast or GC.SniperDecision.EvaluateCeiling)({
    ceilingUnit = ceiling.ceilingUnit, kind = ceiling.kind, exitUnit = ceiling.exitUnit,
    levels = levels, limits = limitsAt(GetMoney()),
    limitsFor = limitsAt,
    fixedQuantity = fixedQuantity, quotedTotal = quotedTotal, gold = gold,
    depositForQuantity = function(quantity) return depositFor(itemID, quantity) end,
    minimumProfit = ceiling.minimumProfit,
  })
end

-- `ownLots`: the player's own lots of the same search (driver.ownItemLots), `otherKeyUnit`: the
-- cheapest lot of the item's other keys the gear loop read lately (GC.Sniper._GearOtherKeyFloor),
-- and `marketFresh`: whether it read the item's class whole lately (GC.Sniper._GearMarketFresh),
-- and `oneKey`: whether the search read every lot of the piece (SniperDecision._GearFlipLot), which
-- only a gear flip's Check reads. `key`: the name of the row the Check is of (GC.Sniper._RowKey),
-- whose own price and version it is held to; nil for the item's row.
function GC.Sniper._DecideCeilingLot(itemID, lots, ownLots, otherKeyUnit, marketFresh, oneKey, key)
  local ceiling = GC.ForeverDeals and GC.ForeverDeals.CeilingFor and GC.ForeverDeals.CeilingFor(key or itemID)
  if not ceiling then return nil end
  local input = { ceilingUnit = ceiling.ceilingUnit, kind = ceiling.kind,
    exitUnit = ceiling.exitUnit, lots = type(lots) == "table" and lots or {},
    minimumProfit = ceiling.minimumProfit }
  -- An item under what it sells for (ClickUp 1an60dzy9nt): its median, its version, and the room
  -- the player has left for it, read now, so a lot bought a moment ago counts.
  if ceiling.item then
    input.refUnit, input.depositUnit, input.version = ceiling.refUnit, ceiling.depositUnit, ceiling.version
    input.resaleUnit = ceiling.resaleUnit
    input.room, input.perDay = GC.ForeverDeals.Room(itemID, ceiling.perDay, ceiling.version), ceiling.perDay
  end
  -- A gear flip's window, post and whether a piece is held (Core/ForeverGearFlips.lua).
  input.flip = ceiling.flip
  if ceiling.flip then
    input.ownLots, input.otherKeyUnit = type(ownLots) == "table" and ownLots or {}, otherKeyUnit
    input.marketFresh, input.oneKey = marketFresh == true, oneKey == true
  end
  return GC.SniperDecision.EvaluateCeilingLot(input)
end

-- Units a day, as the check panel and the buy line print it: under one a day is "<1", never "0"
-- (three lots in a week is a sale every other day, not none).
function GC.Sniper._PerDayText(perDay)
  if type(perDay) ~= "number" or perDay ~= perDay or perDay <= 0 then return nil end
  if perDay < 1 then return "<1" end
  return GC.Util.FormatCount(perDay)
end

-- What the buy window says once a Forever row's Check armed Buy.
function GC.Sniper._ForeverArmText(decision, deal)
  -- A gear flip (Core/ForeverGearFlips.lua): SELL posts it at the strategy's price.
  if decision and decision.forever == "gearflip" then
    return (GC.L["under its usual price, SELL posts it at %s. Click Buy to purchase"]):format(
      GC.Util.FormatMoney(decision.exitUnit or 0))
  end
  if decision and decision.forever == "market" then
    -- A row measured against what the house sold knows how fast it goes (ClickUp 869fpab6a); the
    -- window's receipt says it (HOW IT SELLS), so this line only confirms the price (owner,
    -- 2026-12-01: the status said again what the block above it said).
    if deal and GC.Sniper._PerDayText(deal.soldPerDay) then return GC.L["price confirmed. Click Buy to purchase"] end
    return GC.L["far under the market, resale speed unknown. Click Buy to purchase"]
  end
  return GC.L["under the vendor price. Click Buy to purchase"]
end

-- How many units of one commodity price level belong to the player. A commodity result is a
-- whole price point aggregated across every seller, and the player's own stock sits inside it:
-- C_AuctionHouse.GetCommoditySearchResultInfo reports `numOwnerItems` (and `containsOwnerItem`)
-- beside the total for exactly this reason. A level with no count but the flag set cannot be
-- split, so the whole level counts as the player's own -- on the buy side that errs towards
-- seeing LESS stock than there is, which refuses a fill rather than planning one that cannot
-- happen.
local function ownedUnits(info)
  if type(info.numOwnerItems) == "number" then return info.numOwnerItems end
  if info.containsOwnerItem == true then return info.quantity or 0 end
  return 0
end

-- `budget`, only for the buy window's "Buy anyway" (GC.Sniper._DecideOver): what the buy may spend
-- in place of the wallet share.
local function evaluateLive(itemID, levels, fixedQuantity, quotedTotal, budget)
  local ceiling = GC.Sniper._DecideCeiling(itemID, levels, fixedQuantity, quotedTotal)
  if ceiling then return ceiling end
  return GC.SniperDecision.Evaluate({
    now = time(),
    market = marketForDecision(itemID),
    live = {
      itemID = itemID,
      levels = levels,
      fixedQuantity = fixedQuantity,
      quotedTotal = quotedTotal,
    },
    walletCopper = GetMoney(),
    budget = budget,
    depositForQuantity = function(quantity) return depositFor(itemID, quantity) end,
    config = GC.db.settings.sniper,
    -- What the account already holds comes off the units the buy may take (Core/Holdings.lua).
    held = GC.Holdings and GC.Holdings.Of(itemID) or nil,
  })
end

-- "Buy anyway" (Core/BuyOverLimit.lua): a buy of `quantity` units of `row`'s commodity past the
-- player's own limits, out of the gold the character holds -- past a YOUR PRICE cap or a WoW:
-- Forever ceiling and its per-buy limits, or, on any other row, past the wallet share alone. With
-- `quotedTotal`, judged again at the server's quote. Marked with what is past the limits, or nil:
-- under them, or refused for a reason none of the player's limits decides.
function GC.Sniper._DecideOver(row, deal, levels, quantity, quotedTotal)
  if not (GC.BuyOverLimit and deal and deal.isCommodity and type(levels) == "table") or type(quantity) ~= "number" then
    return nil
  end
  local gold, settings, BOL = GetMoney(), GC.db.settings.sniper, GC.BuyOverLimit
  local cap = GC.Sniper._RowCap(row, deal)
  local ceiling = not cap and GC.ForeverDeals and GC.ForeverDeals.CeilingFor and GC.ForeverDeals.CeilingFor(deal.itemID)
  local decision, most, limits, ahValue
  if cap then
    decision = BOL.CapPast(cap, levels, quantity, gold, quotedTotal)
    most = GC.Sniper._DecideCap(cap, levels)
    limits = GC.SniperDecision.BuyLimits(settings, gold)
    ahValue = marketForDecision(deal.itemID).marketValue
  elseif ceiling then
    decision = GC.Sniper._DecideCeiling(deal.itemID, levels, quantity, quotedTotal, gold)
    most = GC.Sniper._DecideCeiling(deal.itemID, levels)
    limits = GC.ForeverDeals.BuyLimits(settings, gold, ceiling.kind)
    ahValue = ceiling.kind == "market" and ceiling.exitUnit or nil
  else
    decision = BOL.PastWallet(evaluateLive(deal.itemID, levels, quantity, quotedTotal),
      evaluateLive(deal.itemID, levels, quantity, quotedTotal, gold))
    most = { buyable = true, quantity = quantity } -- a market row's limit here is the share alone
    limits = GC.SniperDecision.BuyLimits(settings, gold)
    ahValue = marketForDecision(deal.itemID).marketValue
  end
  if not (decision and decision.buyable and decision.status == "SAFE") then return nil end
  return BOL.Mark(decision, { quantity = quantity, under = most and most.buyable and most.quantity or 0,
    levels = levels, gold = gold, budget = limits and limits.budget, share = limits and limits.share,
    cap = limits and limits.cap, ahValue = ahValue })
end

-- Whether the buy window's pane for `row` is a commodity buy the Check refused for the wallet
-- share alone, which the character's gold pays for: its amount may then be raised past the share.
function GC.Sniper._MayRaise(row)
  local deal = row and row.deal
  if not (GC.BuyOverLimit and deal and deal.isCommodity and dialog and dialog.row == row) then return false end
  return row.purchaseStage == "check" and GC.BuyOverLimit.Raisable(row.decisionSnapshot, GetMoney())
end

-- Forward-declared: driver.onDeal (below) needs to call this for the "row vanished on
-- rescan" success fallback, but its real definition lives further down alongside the
-- rest of the purchase-flow helpers.
local resolvePurchase

function GC.Sniper._CurrentLiveDeal(itemID)
  if not GC.Sniper._liveTracksScanDeals then return deals[itemID] end
  for _, deal in ipairs(scanDeals) do
    if deal.itemID == itemID then return deal end
  end
  -- The Items board is a second store, not a second window on this one (0.9.2), so a realm
  -- item's current row lives only there. This answers "what does the board say about this item
  -- right now" for the purchase paths and the specs alike, and a realm lot is bought through
  -- the same flow a commodity is -- the answer must not depend on which chip is lit.
  return (GC.Sniper._realmDeals or {})[itemID]
end

-- Live driver bound to C_AuctionHouse; every WoW-API access below is wrapped in a
-- function so the table itself can be built at file-load with no side effects
-- (required for the headless busted load-order spec).
--
-- Forward-declared, then filled by a plain `driver = {...}` assignment below rather than
-- `local driver = {...}` in one step: onObservation (a field of this same literal) needs to
-- call driver.commodityResult, and a name first bound by the `local` statement that CONTAINS
-- the literal is not in scope until that statement finishes -- referenced from inside the
-- literal it would resolve to an unset global instead. Splitting the declaration from the
-- assignment (same idiom as resolvePurchase/stampVerdict/evaluateLiveCommodityDeal above) puts
-- `driver` in scope before the closures that capture it are even parsed.
local driver
driver = {
  isReady = function()
    -- GC.Util.ThrottleReady, not the raw flag: see its comment for the stuck-flag client.
    -- (The raw flag remains for specs that load this file without Core/Util.lua.)
    if GC.Util and GC.Util.ThrottleReady then return GC.Util.ThrottleReady() end
    return C_AuctionHouse.IsThrottledMessageSystemReady()
  end,

  -- The other half of that read, and the one with a cost: isReady answers whether a send is
  -- permitted, this takes the permit. Asked once, immediately before a query actually goes out,
  -- so that under a throttle flag which has stopped changing this addon paces itself at one
  -- send per window per consumer -- and the Sell tab's pricing walk, which claims under its own
  -- name, still gets windows of its own. An absent claimSend means "no pacing", the same
  -- contract an absent mayScan carries above.
  claimSend = function()
    if GC.Util and GC.Util.ClaimThrottleSend then return GC.Util.ClaimThrottleSend("sniper") end
    return true
  end,

  mayScan = function()
    -- Shared throttle budget: while the player is busy on Blizzard's own AH panes -- posting,
    -- buying a browse result, or reading their own search -- their click outranks every
    -- watch-loop poll.
    if GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy and GC.AuctionHouseTab.PlayerIsBusy() then
      return false
    end
    -- Same quiet-zone veto as GC.Sniper.OnThrottleReady. That arbiter already refuses
    -- to hand the watch loop a grant while a purchase is in flight, so this is normally
    -- redundant -- but advance() (Core/Scanner.lua) is the one choke point every send passes
    -- through, including the result-handler tail that fires straight from an event, off the
    -- arbiter's own call stack. Checked here too so the veto holds even if that tail ever runs
    -- with a stale watchGrant.
    if GC.Sniper.IsPurchaseQuiet() then return false end
    -- Caps fixes 4a, round 1: and never over an unanswered keys batch (see canDrillNow) -- this is
    -- the choke point the loop's result-tail sends pass through too.
    if GC.Sniper._KeysOutstanding() then return false end
    return watchGrant
  end,

  getKeyInfo = function(itemID)
    -- Nil-safe: renderList now asks this for every board row (see _VerifySlice), and the
    -- specs that render a board without the AH API stub nothing here. Unknown is nil, the
    -- same answer an uncached key gives in the client.
    if not C_AuctionHouse then return nil end
    local info = C_AuctionHouse.GetItemKeyInfo(C_AuctionHouse.MakeItemKey(itemID))
    -- Final review M6: an answer the client HAS given is remembered, so GC.Sniper._IsCommodityId
    -- can read the classification without ever asking for it -- GetItemKeyInfo on an uncached
    -- key is a server request, and the cap hits used to make one per cap on every pass. Only
    -- the paths that genuinely need the key info (a search, a pre-warm, the verify slice) pay
    -- for it; everybody else reads what they left behind.
    if info ~= nil then GC.Sniper._keyInfoCommodity[itemID] = info.isCommodity == true end
    return info
  end,

  -- The key the LAST search for this item went out with, so every read below asks the client
  -- about the same key the query was made with -- which is the only key it will answer for
  -- (API_C_AuctionHouse.SendSearchQuery). A table field, not a top-level local: this file sits
  -- at its 200-local ceiling (docs/addon/AGENTS.md, "Hard limits").
  lastSearchKey = {},

  -- Which item key a drill for this item should actually send. nil means "nothing is known
  -- about this item's variants" and the caller keeps the bare key.
  --
  -- A BARE key -- MakeItemKey(itemID), item level 0 -- resolves to ONE item-level variant
  -- server-side. Teebu's Scorching Straight Sword (159840) is listed as a (66) asking 211,111
  -- and a (19) asking 250,000; the drill sent the bare key, read the results back with it, and
  -- so priced the board row off whichever variant the server picked -- 250,000g for a sword the
  -- same browse was offering at 211,111. The key poll is the one place both variants are ever
  -- seen (Core/KeyPoll.lua's collapse keeps their rows on the book entry), so the drill aims at
  -- the cheapest one the decision it feeds can actually approve: the cap's own item-level floor
  -- (Core/Caps.lua's DecideRealm) when the player has a cap on this item, otherwise the realm
  -- reference's refIlvl, which is the same floor GC.SniperDecision.EvaluateRealm applies to the
  -- lots it is handed (0 -- any variant -- for a reference that carries no item level).
  --
  -- An item this poll has never folded keeps the bare key, deliberately: nothing here knows its
  -- variants, and one variant of an unknown item is still better than no drill at all. In
  -- practice that is a commodity -- the book pass's own items, which have no item-level variants
  -- for a key to name, so the bare key is the only key they have -- and a realm item Checked
  -- before its first poll batch has landed. The WIDE browse pass is not a third case: its hits
  -- run GC.SniperDecision.PreScreen first (the book pass's onHit below), and a realm item has
  -- none of the sell-through, velocity or liquidity facts that screen demands, so a pass hit
  -- never queues a drill for one. Both Items-board writers are this poll and this drill.
  variantKey = function(itemID)
    if not (GC.KeyPoll and GC.KeyPoll.VariantKeyFor and GC.Sniper._keyPoll) then return nil end
    -- What the polls saw, else what a browse by the item's name just said (GC.Sniper._SendNaming):
    -- on WoW: Forever an item with random suffixes is filed under one key per suffix, and its
    -- bare key answers no lots at all.
    local entry = GC.Sniper._PolledEntry(itemID) or GC.Sniper._NamedEntry(itemID)
    if not entry then return nil end
    -- A commodity has one key -- the bare one -- whatever its browse row carried: the caps' poll
    -- folds commodities too, and nothing here is gained by naming anything else.
    if GC.Sniper._IsCommodityId(itemID) then return nil end
    local cap = GC.Caps and GC.Caps.For(itemID)
    local floor = cap and cap.l
    if not floor then
      local value = GC.Sniper._RealmValue(itemID)
      floor = (value and value.refIlvl) or 0
    end
    local variant = GC.KeyPoll.VariantKeyFor(entry, floor)
    -- No variant reaches that floor. Both decisions already say so on their own -- DecideRealm
    -- finds no lot at cap.l, EvaluateRealm answers no_comparable_lot -- so this search cannot
    -- produce a deal. It still goes out, on the cheapest variant: a Check the player asked for
    -- is waiting on this very query, and an answer naming the lots that DO exist is the honest
    -- one. What it must NOT fall back to is the bare key, which is the bug this exists to fix.
    if not variant and floor > 0 then variant = GC.KeyPoll.VariantKeyFor(entry, 0) end
    if not variant then return nil end
    return C_AuctionHouse.MakeItemKey(variant.itemID, variant.itemLevel, variant.itemSuffix,
      variant.battlePetSpeciesID)
  end,

  -- `deal`: the row the search is for. A row priced for one version searches that version's own key,
  -- the one it was seen under, whatever else is up of the item.
  sendSearch = function(itemID, deal)
    trace("search: item " .. tostring(itemID))
    -- Every background search of ours waits for an unanswered keys batch (canDrillNow,
    -- maybeStartPrewarm, the verify walk, mayScan); the player's own Check does not -- it is the
    -- player. What it sends takes that batch's answer with it (GC.SellWalk.Advance),
    -- so the wait is written off now rather than holding every keys consumer, the pass and the
    -- background searches for the rest of its timeout. A late answer is still recognised for
    -- what it is (see _WriteOffKeys).
    if GC.Sniper._KeysOutstanding() then GC.Sniper._WriteOffKeys("search") end
    local key = GC.Sniper._VersionKeyed(deal)
      and C_AuctionHouse.MakeItemKey(itemID, deal.keyLevel or 0, deal.keySuffix, 0)
      or driver.variantKey(itemID) or C_AuctionHouse.MakeItemKey(itemID)
    driver.lastSearchKey[itemID] = key
    -- Classification is asked of the BARE key through driver.getKeyInfo on purpose: isCommodity
    -- is a fact about the ITEM, not about one of its item-level variants, and the bare key is
    -- the one the client has already cached for it (the pre-warm asks for exactly that, and
    -- getKeyInfo remembers the answer) -- asking about a variant key nothing has warmed is a
    -- fresh server round-trip for something already known.
    local info = driver.getKeyInfo(itemID)
    -- Blizzard's pane may open this item's buy page in answer; that page is ours, not a buy.
    if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteAddonSearch then GC.AuctionHouseTab.NoteAddonSearch() end
    if info and info.isCommodity then
      C_AuctionHouse.SendSearchQuery(key, {}, false)
    else
      C_AuctionHouse.SendSearchQuery(
        key, { { sortOrder = Enum.AuctionHouseSortOrder.Buyout, reverseSort = false } }, false)
    end
    -- Drills, pre-warms and the player's own Check alike (GC.Util.NoteSend).
    if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("search") end
    -- Out until its answer lands (GC.Sniper.RequestOut): a pre-warm, a Check re-query or a drill
    -- sent just before the switch to Sell can still draw an error the Sell tab would otherwise read
    -- as its post's own (review NM-F).
    GC.Sniper._NoteSearchSent(key)
  end,

  -- Whether an ITEM_SEARCH_RESULTS_UPDATED carrying `itemKey` answers the search sendSearch last
  -- sent for this item. The event names the key it answers, all four fields of it -- the key the
  -- query went out with, which is the only key the client then answers reads for -- and another
  -- key of the same item is somebody else's search: the Sell tab's bare key while a drill asked
  -- for the (66), or the other way round. Taken as ours, the reads below looked in our key's slot
  -- before its answer had landed, and a Check came back "gone" for a lot that was there (caps
  -- fixes 5b). An event with no key to compare, or an item nothing of ours has searched, is
  -- let through as before.
  answersSearch = function(itemID, itemKey)
    local sent = driver.lastSearchKey[itemID]
    if not (sent and type(itemKey) == "table") then return true end
    return (sent.itemLevel or 0) == (itemKey.itemLevel or 0)
      and (sent.itemSuffix or 0) == (itemKey.itemSuffix or 0)
      and (sent.battlePetSpeciesID or 0) == (itemKey.battlePetSpeciesID or 0)
  end,

  -- The probe evaluateLiveItemDeal gates on, so it reads with the key sendSearch actually sent
  -- for this item -- a read on any other key is the client's silence about a query nobody made,
  -- which this path would report as "no results" for an item that has plenty.
  itemResult = function(itemID)
    local key = driver.lastSearchKey[itemID] or C_AuctionHouse.MakeItemKey(itemID)
    local info = C_AuctionHouse.GetItemSearchResultInfo(key, 1)
    -- A lot the auction house refused as gone (GC.Sniper._LotDead, WoW: Forever) is read as not
    -- listed: an answer of nothing else is the listing gone.
    local i = 1
    while info and GC.Sniper._LotDead(info.auctionID) do
      i = i + 1
      info = C_AuctionHouse.GetItemSearchResultInfo(key, i)
    end
    if not info or not info.buyoutAmount or info.buyoutAmount == 0 then return nil end
    if not info.quantity or info.quantity <= 0 then return nil end
    -- An item search row groups identical auctions, and info.buyoutAmount is what ONE of them
    -- costs -- Blizzard's AuctionHouseItemSellFrame takes it as its per-unit price. It is not a
    -- stack total like a replicate row's buyoutStack (FullScan.Evaluate divides that one):
    -- divided by the row's quantity, 150 bags at 1,800g read as a 12g deal. And the row's
    -- quantity is how many such auctions there are, not what a purchase buys: PlaceBid takes one
    -- auctionID and pays its buyoutAmount for one item. As the deal's qty it made a pin's Total
    -- 150 x 1,800g.
    return {
      auctionID = info.auctionID,
      unitPrice = info.buyoutAmount,
      qty = 1,
    }
  end,

  commodityResult = function(itemID)
    -- Level 1 is read FIRST and for one reason only: it is the probe. A nil here means the
    -- client's single commodity buffer holds something else entirely, and several callers rely
    -- on exactly that to tell "this item's book" from "whatever the last search left behind".
    local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, 1)
    if not info then return nil end
    -- Fix 1: info.quantity above is only level 1's own stock (what a purchase quote is built
    -- from) -- `avail` is the market's real depth, summed across every fetched price level, so
    -- the row/dialog can show "x<qty> of <avail>" instead of implying the level-1 quantity is
    -- all there is. Same bounded LIM.MAX_BOOK_LEVELS idiom driver.commodityBook uses below, kept as
    -- its own small loop rather than calling commodityBook itself: this only needs a running
    -- total, not the per-level array GC.Book.Fill consumes.
    local n = C_AuctionHouse.GetNumCommoditySearchResults(itemID)
    local avail, unitPrice, qty
    if n and n > 0 then
      if n > LIM.MAX_BOOK_LEVELS then n = LIM.MAX_BOOK_LEVELS end
      avail = 0
      for i = 1, n do
        local levelInfo = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
        if levelInfo and levelInfo.quantity then
          -- Minus the player's own units: "how much is out there" means how much is out there
          -- to BUY, and nobody can buy their own auction. Same subtraction the sell side makes
          -- in GC.SellPositions.CheapestCompetingUnit, from the same two API fields.
          local competing = math.max(0, levelInfo.quantity - ownedUnits(levelInfo))
          avail = avail + competing
          -- And the price is the cheapest level with something left on it after that
          -- subtraction, not level 1 blind. Level 1 is the player's own auction the moment they
          -- are the cheapest seller -- so an item the player owned the whole book of kept
          -- turning up on the board as its own deal, undercutting itself, priced against
          -- nobody. Same rule, same reason, as the Sell tab's CheapestCompetingUnit and as
          -- driver.commodityBook right below.
          if competing > 0 and not unitPrice then
            unitPrice, qty = levelInfo.unitPrice, competing
          end
        end
      end
    end
    -- Nothing on offer but the player's own units: there is no price here to act on, and
    -- saying so is what keeps the board from advertising the player their own stock.
    if not unitPrice then return nil end
    return { unitPrice = unitPrice, qty = qty, avail = avail }
  end,
  -- The cheapest unit price the client's commodity buffer holds for this item, the player's own
  -- units included -- which commodityBook below leaves out. Only for telling "nothing at or under
  -- the cap" from "nothing the player may buy there" (final review m6); never a price to act on.
  commodityFloor = function(itemID)
    local read = C_AuctionHouse and C_AuctionHouse.GetCommoditySearchResultInfo
    local info = read and read(itemID, 1)
    return info and info.unitPrice or nil
  end,
  -- Reads ALREADY-FETCHED search results only -- never issues a query, so this cannot
  -- compete with a Full Scan or the Sell tab's quote walker on the throttled message
  -- system. Capped because a deep commodity book can run to thousands of levels and the
  -- dialog only ever needs enough to cover one purchase plus the next surviving ask.
  commodityBook = function(itemID)
    local n = C_AuctionHouse.GetNumCommoditySearchResults(itemID)
    if not n or n <= 0 then return nil end
    if n > LIM.MAX_BOOK_LEVELS then n = LIM.MAX_BOOK_LEVELS end
    local levels = {}
    for i = 1, n do
      local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
      if info and info.unitPrice then
        -- The player's own units are not part of this book. They cannot be bought, so a plan
        -- built on them fills from stock that will never be sold to the player; and the resale
        -- exit is anchored one copper under the cheapest ask left standing, which on a level of
        -- the player's own means undercutting their own auction. Levels that are entirely the
        -- player's own drop out.
        local quantity = (info.quantity or 0) - ownedUnits(info)
        if quantity > 0 then
          levels[#levels + 1] = { unitPrice = info.unitPrice, quantity = quantity }
        end
      end
    end
    if #levels == 0 then return nil end
    return levels
  end,

  -- Every lot currently listed for a realm item, from results the drill's own SendSearchQuery
  -- has already landed -- this never issues a query of its own, exactly like commodityBook.
  -- A lot is one purchase: PlaceBid on its auctionID pays buyoutAmount for one item. A search
  -- row groups identical auctions and its quantity counts them, so it is NOT the lot's size --
  -- read as one, GC.Caps.DecideRealm and GC.SniperDecision.EvaluateRealm divided the buyout by
  -- it, and a cap of 100g fired on 150 bags at 1,800g each (review, 2026-09-27).
  --
  -- The player's own listings are skipped. Buying one is impossible, and letting one become
  -- the "cheapest comparable lot" would have the addon offer the player their own auction. So is
  -- a lot the auction house refused as gone (GC.Sniper._LotDead, WoW: Forever): every decision on
  -- the item is made on what is left, as if it were not listed.
  itemLots = function(itemID)
    -- The key the drill SENT, never a freshly-made bare one (driver.lastSearchKey above): the
    -- client answers about the key a query was made with, so reading a different one is either
    -- another variant's lots or nothing at all. This is the read half of the same bug
    -- driver.variantKey fixes in the send half -- one without the other fixes nothing.
    local key = driver.lastSearchKey[itemID] or C_AuctionHouse.MakeItemKey(itemID)
    local n = C_AuctionHouse.GetNumItemSearchResults(key)
    if not n or n <= 0 then return {} end
    if n > LIM.MAX_BOOK_LEVELS then n = LIM.MAX_BOOK_LEVELS end
    local lots = {}
    for i = 1, n do
      local info = C_AuctionHouse.GetItemSearchResultInfo(key, i)
      if info and info.auctionID and info.buyoutAmount and info.buyoutAmount > 0
          and not info.containsOwnerItem and not GC.Sniper._LotDead(info.auctionID) then
        lots[#lots + 1] = {
          auctionID = info.auctionID,
          buyout = info.buyoutAmount,
          -- The variant's own item level, which is the whole reason a realm item needs its
          -- own decision path: two lots of "the same" item can be twenty levels apart.
          itemLevel = info.itemKey and info.itemKey.itemLevel or 0,
          -- And the rest of its ItemKey, which the purchase files the cost under: a random suffix
          -- ("of the Bear") and a caged pet's species are as much the item as its level.
          itemSuffix = info.itemKey and info.itemKey.itemSuffix or 0,
          battlePetSpeciesID = info.itemKey and info.itemKey.battlePetSpeciesID or 0,
          quantity = 1,
          -- A row stands for this many identical auctions (its own quantity), of which a buy takes
          -- one: the rest are other lots at the same price (GC.SniperDecision._GearFlipLot).
          listed = info.quantity,
          -- The lot's version (its link's bonus IDs, GC.ForeverGear.BonusKey), which a WoW: Forever
          -- "Under market" row of a piece of gear is priced for (ClickUp 1an60dzy9nt). nil while the
          -- link has not loaded.
          ver = GC.ForeverGear and GC.ForeverGear.BonusKey(info.itemLink) or nil,
        }
      end
    end
    return lots
  end,

  -- The player's own lots in the same answer (`containsOwnerItem`), which itemLots leaves out:
  -- { auctionID, buyout, quantity }. A gear flip's Check counts them (GC.SniperDecision._GearFlipLot).
  ownItemLots = function(itemID)
    local key = driver.lastSearchKey[itemID] or C_AuctionHouse.MakeItemKey(itemID)
    local n = C_AuctionHouse.GetNumItemSearchResults(key)
    if not n or n <= 0 then return {} end
    if n > LIM.MAX_BOOK_LEVELS then n = LIM.MAX_BOOK_LEVELS end
    local lots = {}
    for i = 1, n do
      local info = C_AuctionHouse.GetItemSearchResultInfo(key, i)
      if info and info.auctionID and info.buyoutAmount and info.buyoutAmount > 0 and info.containsOwnerItem then
        lots[#lots + 1] = { auctionID = info.auctionID, buyout = info.buyoutAmount, quantity = 1 }
      end
    end
    return lots
  end,

  getValue = GC.Data.GetItemValue,

  -- The watch loop's own progress ("scanning 3/7", "stopped", in English) is not written to the
  -- status line: it said something new every second beside AUTO, over the pass's readout (owner,
  -- 2026-10-09). The light beside AUTO says the addon is working; this file's own messages to
  -- the player go through setStatus.
  onStatus = function() end,

  onDeal = function(deal)
    -- Fallback success signal for item buys: AUCTION_HOUSE_PURCHASE_COMPLETED is
    -- UNVERIFIED to actually fire, so if a rescan reports a *different* top auction for
    -- an itemID we're mid-purchase on, the auction we bid on is gone from the book —
    -- treat that as a completed snipe.
    local prior = GC.Sniper._CurrentLiveDeal(deal.itemID)
    if prior and not deal.isCommodity and prior.auctionID and prior.auctionID ~= deal.auctionID then
      local staleRow = pendingAuction[prior.auctionID]
      if staleRow then
        resolvePurchase(staleRow, true, GC.L["sniped (listing changed on rescan)"])
      end
    end

    if not GC.Sniper._liveTracksScanDeals then deals[deal.itemID] = deal end
    refreshRows()
    -- No PlaySound here, deliberately. A DealMath tier is a lead, not a promise -- ringing is
    -- the verdict path's job: stampVerdict rings on the transition into buyable, once, floored
    -- 30 seconds per item. Doing it here as well would ring on every "HOT" poll result with
    -- neither the verdict gate nor that floor in the way.
  end,

  onObservation = function(itemID, deal)
    -- A realm item never joins the commodity board, whoever found it. The watch loop polls
    -- whatever the watch set holds -- pins included, and a pin may well be gear -- and its
    -- deal is measured against GC.Data.GetItemValue, this realm's own median, not the region
    -- reference the Items board prices realm rows by (GC.Sniper._RealmValue). Letting one
    -- through here would put a row on Commodities that the two-board split exists to keep off
    -- it, wearing a discount measured the way Core/DealMath.lua's own comment calls noise.
    -- The observation is not wasted: the verdict below still lands, and lastSeenPrice still
    -- records what the item costs right now, which is what a pin placeholder shows.
    local realmItem = GC.Sniper._RealmValue and GC.Sniper._RealmValue(itemID) ~= nil
    -- Built once and threaded through below (to evaluateLiveCommodityDeal and to the
    -- observation recorder) instead of letting each ask driver.commodityBook for its own copy
    -- of the same already-fetched poll.
    local book = driver.commodityBook(itemID)
    -- Live price caps, addon task 5 fix: the plain `deal` parameter is whatever the watch loop
    -- already measured against the MARKET (GC.DealMath.Evaluate) -- nil for exactly the item a
    -- cap exists to rescue, since GC.Caps.For needs no market reference to fire (Core/Caps.lua's
    -- own contract). Writing that nil straight into the board, unconditionally, deleted a
    -- capped commodity's row every single cycle it had no market-side deal of its own. Run the
    -- cap-aware evaluation FIRST when a cap exists, regardless of `deal` -- it already
    -- merges/refreshes the board deal itself when the cap decision is non-nil (see
    -- evaluateLiveCommodityDeal above) -- and only fall back to the plain write/removal below
    -- when this cycle's cap decision came back nil (no cap, the book emptied, or the floor
    -- climbed back above it), exactly as before.
    local capLive
    if not realmItem then
      local cap = GC.Caps and GC.Caps.For(itemID)
      if cap then
        capLive = evaluateLiveCommodityDeal(itemID, book)
      end
      if not (capLive and capLive.decision and capLive.decision.cap) then
        if GC.Sniper._liveTracksScanDeals then
          scanDeals = GC.FullScan.ApplyLiveObservation(scanDeals, itemID, deal, WIN.ROW_CAP)
        else
          deals[itemID] = deal
        end
      end
    end
    -- The poll has just pulled this item's live book, which is exactly what a verdict is
    -- computed from -- so compute it here, for nothing. A watched item therefore never costs
    -- tickAutoVerify a query, and the ring it may produce goes through the one shared
    -- transition path rather than a second notion of "buyable". Reuses `capLive` when the cap
    -- branch above already computed it, rather than asking the decision engine twice.
    -- Final review I1: not when the cap branch above already filed one. That stamp is against
    -- the deal the cap decision BUILT, at the price its row is asking; `deal` here is the plain
    -- market deal, and re-stamping with it would refile the same item under a different asking
    -- price -- which verdictFor reads as "no verdict for this row" (it matches item AND price).
    if deal and GC.Sniper._IsWatched(itemID)
        and not (capLive and capLive.decision and capLive.decision.cap) then
      stampVerdict(deal, capLive or evaluateLiveCommodityDeal(itemID, book), nil, true)
    end
    -- The live price this observation just fetched, independent of whether it qualified as a
    -- deal (DealMath.Evaluate above returns nil `deal` for a price that isn't cheap enough --
    -- which is exactly the state a pin sits in most of the time). See lastSeenPrice.
    -- commodityResult is nil for a non-commodity (item-class) itemID -- GetCommoditySearchResultInfo
    -- has nothing to say about it -- so fall back to itemResult, which is what this same poll
    -- actually queried for such an item (see driver.getKeyInfo/sendSearch above).
    local live = driver.commodityResult(itemID)
    local unitPrice = live and live.unitPrice
    local seenQty = live and live.qty
    if not unitPrice then
      local itemLive = driver.itemResult(itemID)
      unitPrice = itemLive and itemLive.unitPrice
      seenQty = itemLive and itemLive.qty
    end
    if unitPrice then
      GC.Sniper._lastPrice[itemID] = unitPrice
      GC.Sniper._lastQty[itemID] = seenQty
    end
    -- Live observation for the export pipeline. Commodities get the real
    -- book (driver.commodityBook reads already-fetched results, no query);
    -- item searches only ever read the top listing here, so the observation
    -- is the floor alone -- listings/totalQty stay honestly absent. Guarded
    -- like every other cross-module call in this file: specs load only the
    -- modules a given test needs, so GC.Book/GC.Data/GC.Ledger may be absent
    -- outside the client.
    if GC.Data and GC.Data.RecordLiveObservation then
      local region = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context().region
      local recordBook = live and live.avail and book or nil
      local summary = GC.Book and GC.Book.Summarize(recordBook)
      if summary then
        GC.Data.RecordLiveObservation(GC.db, { itemID = itemID,
          region = region, minUnit = summary.minUnit,
          listings = summary.listings, totalQty = summary.totalQty,
          levels = recordBook }, time())
      elseif unitPrice then
        GC.Data.RecordLiveObservation(GC.db, { itemID = itemID,
          region = region, minUnit = unitPrice }, time())
      end
    end
    refreshRows()
  end,

  now = time,
}

-- D: keeps the Sell rail button's count badge current. Called after a purchase (a new flip may
-- now exist), on every AH open (bag counts may have changed since a mailbox visit), and by
-- the Sell view (UI/Sell/) itself after Post/Remove/a bag-count refresh -- one shared place instead of
-- every call site re-deriving the badge. Safe to call before the frame/tab exist yet.
local function updateSellTabLabel()
  if not frame or not frame.sellTab then return end
  local n = GC.Sell.SellableCount and GC.Sell.SellableCount() or 0
  frame.sellTab:SetBadge(n > 0 and n or nil)
end
GC.Sniper.UpdateSellTabLabel = updateSellTabLabel

-- BUY 2.0: the BUY rail button's count of lines ready to buy at or under their cap
-- (GC.Buy.ReadyCount, recounted each time the tab draws). A field, not a local: this chunk is
-- 18 locals from Lua's ceiling.
function GC.Sniper.UpdateBuyTabLabel()
  if not frame or not frame.buyTab then return end
  local n = GC.Buy and GC.Buy.ReadyCount and GC.Buy.ReadyCount() or 0
  frame.buyTab:SetBadge(n > 0 and n or nil)
end

-- UI/SettingsFrame.lua's RESET WINDOW button needs the real built-in default to restore --
-- exposed here (a table field, not a new top-level local: this file sits at its 200-local
-- ceiling) rather than SettingsFrame.lua mirroring WIN.FRAME_WIDTH/HEIGHT in its own copy,
-- which is exactly how that file's old default silently went stale (640x520, while this
-- window's real default had already moved on -- WIN.FRAME_WIDTH/HEIGHT above are the current
-- numbers, so read those rather than trusting a second hardcoded pair here too).
function GC.Sniper.DefaultWindowSize() return WIN.FRAME_WIDTH, WIN.FRAME_HEIGHT end

local function clearDeals()
  for itemID in pairs(deals) do deals[itemID] = nil end
  refreshRows()
end

-- The Live scan loop no longer has a manual way to start -- its button is gone (see
-- createFrame), and nothing calls startScanning, so `scanning` itself is still permanently
-- false. But `_liveTargets` is no longer permanently empty: GC.Sniper._RefreshWatchSet
-- populates it from the watch set (churn + pins) and starts the scanner on it whenever
-- membership changes. Read every `if scanning` below with the manual path in mind: those
-- branches exist to yield the single throttled search slot to a Check, and there is still
-- nothing manual to yield it from -- the watch loop's own contention for that slot goes
-- through the arbiter (GC.Sniper._GrantWatchSlot), not through `scanning`.
--
-- What is deliberately NOT removed: GC.Sniper.scanner itself, which Core/Init.lua
-- still feeds events to, and the pause/resume pair, which the Check requery path
-- calls unconditionally. startRequery sends its own search and only pauses the
-- scanner as a courtesy, so with the manual loop stopped the whole Check flow is
-- unchanged apart from a contention it no longer has. Restoring Live means
-- restoring one function and one button, not untangling this.
function GC.Sniper._ResumeLiveScanner()
  if not GC.Sniper.scanner or #GC.Sniper._liveTargets == 0 then return end
  GC.Sniper.scanner:Resume()
  scanning = true
end

local function stopScanning()
  if GC.Sniper.scanner then GC.Sniper.scanner:Stop() end
  scanning = false
end

-- A dialog Check owns the throttled search slot over the optional watchlist loop. Its exact
-- attempt lives on GC.Sniper so this very large file stays below Lua's 200-local chunk limit;
-- a result, timeout, or Cancel may resume only the scan it paused, while a manually stopped
-- scanner stays stopped.
function GC.Sniper._ResumePausedLiveRequery(attempt)
  if GC.Sniper._pausedLiveRequery ~= attempt then return end
  GC.Sniper._pausedLiveRequery = nil
  -- An exact Check owner may retire its Live pause only when no browse/Auto mode has claimed
  -- traffic in the meantime. A manual Scan can begin while Check is open; resuming Scanner
  -- into that browse session would create competing throttled searches.
  if ahOpen and not scanning and not GC.Sniper._bookPass:IsPaging() and autoScan:State() == "OFF" then
    GC.Sniper._ResumeLiveScanner()
  end
end

function GC.Sniper._FinishDrainWait(itemID, draining)
  local wait = GC.Sniper._drainWaitRequery[itemID]
  if not wait or wait.draining ~= draining then return end
  GC.Sniper._drainWaitRequery[itemID] = nil
  -- The same retirement finishRequery performs for a requery that DID start: a cancelled,
  -- unconfirmed purchase left a tombstone fenced on this wait, and the wait is now over.
  GC.Sniper._RetireFencedTombstone(wait)
  GC.Sniper._ResumePausedLiveRequery(wait)
end

-- ---------------------------------------------------------------------------
-- Full Scan (Auctionator-style incremental browse). Primary control: pages through the
-- entire realm auction house via C_AuctionHouse.SendBrowseQuery (an empty search matches
-- everything) followed by repeated RequestMoreBrowseResults calls until
-- HasFullBrowseResults() reports true. GC.Sniper.OnBrowseResults/OnBrowseResultsAdded are the
-- AUCTION_HOUSE_BROWSE_RESULTS_UPDATED/ADDED handlers Core/Init.lua dispatches into; each one
-- advances the paging state machine by one step. Browse queries carry no server-side
-- cooldown, so a scan is always safe to re-run immediately -- there is no timestamp to gate
-- on. fullScanToken invalidates any in-flight watchdog closures from a scan that was
-- superseded (a new Full Scan click) or aborted (AH closed) so they become no-ops instead of
-- racing fresher state.
-- ---------------------------------------------------------------------------

-- New-HOT-deal ping (spec §3): 1.5s flash on the row's OWN dedicated texture (`row.flash`,
-- built alongside `row.highlight` in createRow). It used to reuse row.highlight itself,
-- which left the hover wash inheriting whatever alpha the fade animation had last written to
-- it. row.flashAnim (built once per pooled row in createRow) owns an Alpha animation fading
-- row.flash from full brightness to 0; its OnFinished (also wired in createRow) hides
-- row.flash and resets its alpha, entirely independent of hover state -- the highlight is
-- shown/hidden purely by OnEnter/OnLeave now.
local function flashRow(row)
  if not row.flashAnim then return end
  row.flash:SetAlpha(1)
  row.flash:Show()
  row.flashAnim:Stop()
  row.flashAnim:Play()
end

-- Flashes every surfaced deal's row, if it has one right now, and plays the ping sound ONCE
-- per merge (fix round 1, M4: only if at least one deal actually matched a visible row --
-- previously this played unconditionally off a non-empty `newHotDeals`, so a HOT deal that
-- MergeDeals' own cap truncated away, or that's currently pinned/hovered, still triggered a
-- sound with nothing on screen to look at). Row lookup is by TABLE IDENTITY against `deal` --
-- MergeDeals splices deal tables by reference (see FullScan.lua's MergeDeals), so the exact
-- same table handed to pingNewHotDeals is what refreshRows() (already called by the caller,
-- just before this) stamped onto whichever pooled row rendered it, if any.
pingNewHotDeals = function(newHotDeals)
  local matched = false
  for _, deal in ipairs(newHotDeals) do
    for i = 1, #rows do
      local row = rows[i]
      if row.deal == deal and row:IsShown() then
        flashRow(row)
        matched = true
        break
      end
    end
  end
  -- The deal sound the player picked (UI/DealSound.lua), when the switch is on.
  if matched and GC.DealSound then GC.DealSound.Ring(GC.db.settings.sniper) end
  -- A sniper is an alarm, not a dashboard (the pattern every dedicated sniping addon ships:
  -- PBS's Alert, AnS's flashWoWIcon): a HOT deal found while the player is alt-tabbed must
  -- reach them, and FlashClientIcon is the platform's one sanctioned way to flash the
  -- taskbar/dock icon. Guarded: absent in the headless test environment.
  if matched and FlashClientIcon then
    FlashClientIcon()
  end
end

-- Caps fixes 3a: which of the "your price" rows the commodity board held before this pass
-- (`previous`) the pass leaves standing. The reconcile below rebuilds the board from the pass's
-- own rows, and those only ever make market deals -- a capped commodity with no market deal of
-- its own was deleted at the end of every pass, and GC.Caps.BookHits' ratchet then never
-- re-drilled it while its floor stood still. A cap row stands while the pass says the cap
-- holds: the pass saw the item at or under the player's price, or the pass never looked for it
-- at all (a classes pass and an out-of-class item -- the same "not looked at is not gone" rule
-- the wide-pass extras below follow). A pass that looked and found the item above the cap, or
-- not at all, has disproved it. `seen` is the set of items the pass has a row for. A table
-- field, not a new top-level local: this file sits near its 200-local ceiling.
function GC.Sniper._CapRowsHeld(previous, seen, kind)
  local held = {}
  if not GC.Caps then return held end
  local book = GC.Sniper._bookPass:Book()
  for _, deal in ipairs(previous) do
    local cap = deal.cap and GC.Caps.For(deal.itemID)
    if cap then
      local holds
      if seen[deal.itemID] then
        local booked = book[deal.itemID]
        holds = booked ~= nil and booked.floor <= cap.c
      else
        holds = kind ~= "wide" and not GC.Sniper._bookPass:SeenByClasses(deal.itemID)
      end
      if holds then held[#held + 1] = deal end
    end
  end
  return held
end

-- `kind` is the book pass's own "wide" or "classes" (Core/BookPass.lua's onPassDone) -- the
-- difference matters twice below: what the status line may honestly claim to have looked at,
-- and whether a deal this pass did not report is a deal that is GONE or merely one this pass
-- could not see.
local function applyFullScanResults(rowsList, groupCount, kind)
  local previous = scanDeals
  local seen = {}
  for _, row in ipairs(rowsList) do seen[row.itemID] = true end
  -- The pass's deals from each item's best row alone (GC.FullScan.BestRows): the pages already
  -- evaluated every row, and counted what they screened (onRows). Every row again was the whole
  -- pass's work in one frame, 200-290 ms on a WoW: Forever house (owner's client, 2026-12-09).
  scanDeals = GC.FullScan.Evaluate(GC.FullScan.BestRows(GC.Sniper._passBest), GC.Data.GetItemValue,
    GC.db.settings.sniper, 100)
  GC.Sniper._screenedCount = GC.Sniper._passScreened
  -- A classes pass browses four item classes; the wide pass browses everything. Replacing the
  -- board wholesale from a classes pass therefore DELETED every out-of-class find the last
  -- wide pass made -- a BoE the sniper flagged vanished a few seconds later, with nothing
  -- having disproved it, and came back only on the next wide pass minutes away. So the wide
  -- pass's own deals are kept aside, and after a classes pass the ones that pass did not even
  -- LOOK at (no browse row for that item) are merged back in. Anything the classes pass did
  -- look at and no longer reports really is gone, and stays gone. A table field, not a new
  -- top-level local: this file is at its 200-local ceiling (see the addon's engineering notes).
  if kind == "wide" then
    -- Only the genuinely out-of-class finds are worth holding past this pass. An item a
    -- classes pass has ever folded (GC.Sniper._bookPass:SeenByClasses) is in-class by
    -- definition -- carrying it here would let it get resurrected from _wideExtras later even
    -- after it sells out, instead of a classes pass's silence about it being trusted as "gone".
    local extras = {}
    for _, deal in ipairs(scanDeals) do
      if not GC.Sniper._bookPass:SeenByClasses(deal.itemID) then extras[deal.itemID] = deal end
    end
    GC.Sniper._wideExtras = extras
  elseif GC.Sniper._wideExtras then
    local carried = {}
    for itemID, deal in pairs(GC.Sniper._wideExtras) do
      -- "This pass did not see it" is not enough to keep an extra alive: an item this pass
      -- did not report a row for but that IS in-class (SeenByClasses, from this or an earlier
      -- classes pass) has genuinely sold out, not merely gone unmentioned -- carrying it would
      -- resurrect it from the wide pass for up to widePassSeconds.
      if not seen[itemID] and not GC.Sniper._bookPass:SeenByClasses(itemID) then
        carried[#carried + 1] = deal
      end
    end
    if #carried > 0 then scanDeals = GC.FullScan.MergeDeals(scanDeals, carried, 100) end
  end
  -- No realm rows are folded in here, and that is the whole of the two-board split (0.9.2).
  -- They used to be: the key poll's store was merged over this list on every completed pass,
  -- which is how gear, pets and recipes came to share one hundred-row cap and one profit sort
  -- with the commodities -- and, being worth five figures apiece, to take the board. They live
  -- on GC.Sniper._realmDeals alone now, which is the Items board's own store; scanDeals is
  -- commodities only. (The pass never produces a realm row of its own: the wide pass's own row
  -- for one is screened out for having no sell-through, velocity or liquidity facts, and a
  -- classes pass never browses one at all.)
  GC.Sniper._churnSeq = GC.Sniper._churnSeq + 1
  GC.WatchSet.Observe(GC.Sniper._churn, scanDeals, GC.Sniper._churnSeq)
  GC.Sniper._RefreshWatchSet()
  -- Folded in after the churn count on purpose: that count is about the prices the market
  -- showed this pass, and a cap row's price is the drill's. The list it reads never held a cap
  -- row before, and keeping them past the pass must not start feeding it.
  local held = GC.Sniper._CapRowsHeld(previous, seen, kind)
  if #held > 0 then scanDeals = GC.FullScan.MergeDeals(scanDeals, held, 100) end
  -- A browse result is a per-itemKey aggregate across every seller of that item group, not a
  -- single resolved auction: isCommodity is unknown here and auctionID is always nil. Mark
  -- every deal `.stale` so onBuyClick knows to requery live before it will let one arm for
  -- purchase, instead of ever placing a bid/commodity purchase off the aggregate.
  for _, deal in ipairs(scanDeals) do
    deal.stale = true
  end
  -- The pass's readout: three numbers in the same places every time, so a pass that changes
  -- nothing changes nothing on screen, and the light beside AUTO says it is working. It used to
  -- be a sentence after each pass and a page count during it, which under Auto on a small auction
  -- house swapped every second and could not be read (owner, 2026-10-09). The filtered count stays
  -- in it: a player who cannot see it cannot tell a quiet market from a strict filter; the empty
  -- board says what it counts. Deals in gold once there are any. Kept for the next pass to show
  -- while it runs (sendBrowseQuery). setStatus, not SetText: a held announcement outranks it.
  if frame then
    local found = #scanDeals > 0 and GC.Util.Colored(GC.Kit.Tokens.color.goldText, #scanDeals) or "0"
    local readout = GC.Sniper._ForeverReadout() or (GC.L["deals %s · items %s · filtered %s"]):format(
      found, tostring(groupCount), tostring(GC.Sniper._screenedCount or 0))
    -- Sniper phase 2: what the realm-item poll asked about during the cycle that just ended.
    if (GC.Sniper._keysLastCycle or 0) > 0 then
      readout = readout .. (GC.L[" · %d keys"]):format(GC.Sniper._keysLastCycle)
    end
    GC.Sniper._readout = readout
    GC.Sniper._ShowReadout()
  end
  refreshRows()
  -- Sniper v3 §3 ping (fix round 1, I2): the completion reconcile needs its own ping pass
  -- too, not just the streaming per-page one below -- a tiny realm's very first browse event
  -- can already report HasFullBrowseResults()==true, so the streaming branch (advanceBrowseScan)
  -- never runs at all for that pass, and without this every HOT deal on such a realm would
  -- never ping. GC.FullScan.CollectNewHot shares the SAME seenHotDeals set the streaming
  -- branch uses, so anything already pinged this pass is correctly skipped here.
  local pingDeals = GC.FullScan.CollectNewHot(scanDeals, seenHotDeals)
  if #pingDeals > 0 then pingNewHotDeals(pingDeals) end
  refreshStaleText() -- B: refresh on every completed scan, not just AH open
  -- T6: the streaming counters only make sense within one scan pass -- the reconcile above
  -- just replaced scanDeals wholesale from the pass's best rows, so whatever EvaluateDelta had
  -- already walked is moot. Reset here (the scan's one completion point) rather than in
  -- every caller.
  streamRows, streamRowsCount = {}, 0
  GC.Sniper._passBest, GC.Sniper._passScreened = {}, 0
  -- Live price caps, addon task 4: a capped commodity whose floor THIS pass's own book shows
  -- at or under the player's cap goes straight to the drill queue, same priority = 1, cap =
  -- true the key poll's onHit already gives a capped realm item below -- the book pass is the
  -- only place a commodity floor is ever seen (commodities are excluded from the key poll's
  -- own target set, see _KeyTargetIds's isCommodity guard). Final review I3 + M6: the SAME
  -- classification the poll set uses, and it asks the client nothing -- this used to call
  -- GetItemKeyInfo once per cap per completed pass, which on an uncached key is a server
  -- request. An item nothing has classified yet is "not a commodity (yet)"; a later pass, once
  -- something has had to resolve the key anyway, picks it up. GC.Caps.BookHits ratchets on its
  -- own side too, so an unchanged floor is not reported again at all.
  if GC.Caps then
    local hits = GC.Caps.BookHits(GC.Sniper._bookPass:Book(), GC.Sniper._IsCommodityId)
    for _, hit in ipairs(hits) do
      if GC.Sniper._cheapCaps then GC.Sniper._cheapCaps:Mark(hit.itemID) end
      GC.Sniper._drillQueue:Push({ itemID = hit.itemID, floor = hit.floor,
        estProfit = hit.estProfit, priority = 1, cap = true })
    end
  end
  -- Sniper v3 §3: tells AutoScan the scan it started (if it was the one that started this
  -- one) is done, so it can start its breather countdown toward the next pass. A no-op
  -- whenever the machine's own state isn't SCANNING -- e.g. a manual "Scan" click while Auto
  -- is off/paused -- see AutoScan.lua's onScanFinished.
  feedAuto("scanFinished")
  -- The settled buffer the Items board's keys batch needs -- see _TrySendKeysBatch. The caps'
  -- batch needs the same, and this is the moment on a board where Auto pages back to back.
  if not GC.Sniper._TrySendKeysBatch() then GC.Sniper._TrySendCapBatch() end
end

function GC.Sniper._WatchPins()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return (cfg and cfg.watchPins) or {}
end

function GC.Sniper._IsWatched(itemID)
  for i = 1, #GC.Sniper._liveTargets do
    if GC.Sniper._liveTargets[i] == itemID then return true end
  end
  return false
end

-- Recomputes the target list and restarts the loop ONLY if membership actually changed.
-- Restarting is not free: Scanner:Start wipes alertedCommodity/alertedAuctions, so a needless
-- restart re-arms every alert and would ring for lots that have been sitting there all along.
function GC.Sniper._RefreshWatchSet()
  local targets = GC.WatchSet.Select(GC.Sniper._churn, GC.Sniper._WatchPins(), LIM.WATCH_SET_SIZE)
  local current = GC.Sniper._liveTargets
  -- Membership, not order. Select ranks by recency among other things, so a fresh observation
  -- on an ALREADY-watched item can re-rank it without changing who is watched -- and treating
  -- that as a change would restart the scanner, wiping alertedCommodity/alertedAuctions and
  -- re-arming an alert for every lot that has been sitting there untouched. Order genuinely
  -- does not matter: the poll is round-robin and visits every member either way. Returning
  -- without touching `current` is deliberate too -- the scanner is actively indexing into that
  -- exact table, so there is nothing to gain from reshuffling it underneath the index.
  local same = #targets == #current
  if same then
    local have = {}
    for i = 1, #current do have[current[i]] = true end
    for i = 1, #targets do
      if not have[targets[i]] then same = false; break end
    end
  end
  if same then return end

  for i = #current, 1, -1 do current[i] = nil end
  for i = 1, #targets do current[i] = targets[i] end

  -- A different set is a different measurement: the pass the loop was timing no longer visits
  -- the same members, so its partial count means nothing against the new one.
  GC.Sniper._passStartedAt = GetTime()
  GC.Sniper._grants = 0
  GC.Sniper._cycleSeconds = nil

  if not GC.Sniper.scanner then return end
  if #current == 0 then
    GC.Sniper.scanner:Stop()
    return
  end
  -- Observations rewrite the full-scan list in place (FullScan.ApplyLiveObservation) rather
  -- than the watchlist map -- the board the player is looking at is scanDeals.
  GC.Sniper._liveTracksScanDeals = true
  GC.Sniper.scanner:Start(current)
end

-- Adds or removes a pin, persists it, and refreshes both the watch set (so the loop starts
-- polling it -- or stops, if nothing else keeps it alive) and the rendered list (so a newly
-- pinned/unpinned row shows up or drops its placeholder immediately, not on the next tick).
-- Says out loud what just happened. A right-click that silently edits a saved list is
-- indistinguishable from a right-click that did nothing, and the only other evidence -- the row
-- turning into a "Watching" placeholder -- arrives minutes later, when the item happens to fall
-- out of the deals list. By then it reads as the addon acting on its own.
local function announcePin(itemID, watching)
  if not frame or not frame.status then return end
  local name
  if Item and Item.CreateFromItemID then
    local ok, item = pcall(Item.CreateFromItemID, Item, itemID)
    if ok and item and item.GetItemName then name = item:GetItemName() end
  end
  name = name or ("item " .. tostring(itemID))
  -- Held for a few seconds: without the hold, the next scan page / poll status overwrote this
  -- within a frame or two, and the right-click read as having done nothing at all.
  setStatus(watching
    and (GC.L["watching %s closely, re-checked every few seconds"]):format(name)
    or (GC.L["stopped watching %s"]):format(name), 4)
end

-- The row the pin was toggled on is, by definition, under the cursor -- and refreshRows()
-- deliberately skips the hovered row to keep its content stable across streaming renders.
-- That skip is right for streaming and exactly wrong here: it suppressed the rail/label
-- repaint on the ONE row the player is looking at, so the click showed no change where the
-- eyes were. Repaint that row explicitly (setRowDeal re-reads the pin state; its signature
-- includes the pinned bit, so this is never a wasted repaint) and flash it.
local function repaintToggledRow(itemID)
  local row = hoveredRow
  if not (row and row.deal and row.deal.itemID == itemID) then return end
  setRowDeal(row, row.deal)
  flashRow(row)
end

-- Hides `itemID` from the board, or shows it again; whether it is hidden now.
function GC.Sniper._ToggleHidden(itemID)
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if not (cfg and itemID) then return false end
  cfg.hiddenItems = cfg.hiddenItems or {}
  cfg.hiddenItems[itemID] = (not cfg.hiddenItems[itemID]) or nil
  refreshRows()
  return cfg.hiddenItems[itemID] == true
end

function GC.Sniper._TogglePin(itemID)
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if not cfg or not itemID then return end
  cfg.watchPins = cfg.watchPins or {}
  for i = 1, #cfg.watchPins do
    if cfg.watchPins[i] == itemID then
      table.remove(cfg.watchPins, i)
      GC.Sniper._RefreshWatchSet()
      GC.Sniper._RebuildKeyTargets()
      refreshRows()
      repaintToggledRow(itemID)
      announcePin(itemID, false)
      return
    end
  end
  cfg.watchPins[#cfg.watchPins + 1] = itemID
  GC.Sniper._RefreshWatchSet()
  -- A pinned realm item joins the key poll's set (and an unpinned one leaves it, above): a pin
  -- is a standing instruction to watch, and the poll is what watching a realm item means now.
  GC.Sniper._RebuildKeyTargets()
  refreshRows()
  repaintToggledRow(itemID)
  announcePin(itemID, true)
end

-- Right-click pin dispatch for deal rows; createRow wires BOTH mouse phases here. A desktop
-- mouse delivers down then up for one press; a macOS trackpad two-finger tap was observed to
-- deliver only one of the two (the original OnMouseUp-only handler never fired from a tap,
-- which is why the handler moved to OnMouseDown -- betting on the other single phase). The
-- latch makes one physical press toggle exactly once whichever subset arrives: a down always
-- toggles and arms the latch, an up toggles only when no down armed it (and disarms it either
-- way, so a down-then-up press over two different rows can never toggle the second row).
function GC.Sniper._RowPinEvent(row, phase, button)
  -- An Items board header, empty line or Rare finds row pins nothing: a rare find has no realm
  -- value, so its pin would land as a placeholder on the Commodities board.
  if button ~= "RightButton" or not row.deal or row.deal.kind then return end
  if phase == "down" then
    GC.Sniper._pinPressLatch = true
    GC.Sniper._TogglePin(row.deal.itemID)
  else
    if GC.Sniper._pinPressLatch then
      GC.Sniper._pinPressLatch = nil
      return
    end
    GC.Sniper._TogglePin(row.deal.itemID)
  end
end

-- Re-armed after every send (the initial SendBrowseQuery and each RequestMoreBrowseResults).
-- If no browse event has landed by the time this fires, the paging chain has genuinely
-- stalled -- clear scan state instead of leaving the status frozen forever. Browse queries
-- have no server cooldown, so retrying costs nothing; the status line says so.
local function armScanWatchdog(token)
  local sentAt = time()
  C_Timer.After(LIM.SCAN_WATCHDOG_SECONDS, function()
    if token ~= fullScanToken or not GC.Sniper._bookPass:IsPaging() then return end -- superseded, aborted, or already finished
    if lastBrowseEventAt < sentAt then
      GC.Sniper._bookPass:Abort()
      if frame then
        -- (fix round 1, M6) "press Full Scan to retry" is dead advice while Auto is armed --
        -- the feedAuto("scanFinished") below already queues its own breather-delayed retry,
        -- and the very next Tick/refreshAutoButton call would immediately overwrite a
        -- "press Full Scan" line with "AUTO · SCANNING" anyway. Pick the text off the
        -- machine's OWN state (read before feeding scanFinished moves it along).
        if autoScan and autoScan:State() ~= "OFF" then
          frame.status:SetText(GC.L["full scan stalled, retrying shortly"])
        else
          frame.status:SetText(GC.L["full scan stalled. Press Full Scan to retry"])
        end
      end
      -- Sniper v3 §3: without this, a stalled Auto-driven scan would leave the machine
      -- stuck in SCANNING forever (it only ever leaves that state on a scanFinished input) --
      -- feeding it here lets Auto's breather/settle timers retry on the next pass instead of
      -- silently hanging with the button stuck on "AUTO · SCANNING".
      feedAuto("scanFinished")
    end
  end)
end

-- A hit the drill queue let go of without drilling it (aged out -- ninety seconds on another tab,
-- or behind a few hundred others -- pushed out of a full queue, or refused by one). A cap's (caps
-- fixes 4b): both ratchets that report cap hits (the book pass's, the caps' own poll's -- the realm
-- poll no longer reports any) are re-armed, so the next look at the same floor reports it again:
-- they never repeat an unchanged floor, and without this the lot sat there at the player's price
-- for the rest of the visit, unlooked at. Only the ratchets -- the ring's memory stays, since
-- nothing has been announced. An ordinary hit's (whole-market coverage): the book (a commodity)
-- or the realm poll (a realm item) that reported it may report its unchanged floor again after
-- LIM.REHIT_SECONDS, where it used to stay silent until the floor happened to move -- each only
-- while it still shows the floor that was lost (BookPass's Lost checks its own; the realm poll's
-- is its `judged`, the floor its hits carry).
function GC.Sniper._OnDrillLost(hit)
  if hit.cap then
    if GC.Caps then GC.Caps.Rearm(hit.itemID) end
    if GC.Sniper._capPoll then GC.Sniper._capPoll:Rearm(hit.itemID) end
    return
  end
  if GC.Sniper._bookPass then GC.Sniper._bookPass:Lost(hit.itemID, hit.floor) end
  local polled = GC.Sniper._keyPoll and GC.Sniper._keyPoll:Book()[hit.itemID]
  if polled and polled.judged == hit.floor then
    GC.Sniper._keyPoll:Rearm(hit.itemID, LIM.REHIT_SECONDS)
  end
end

GC.Sniper._drillQueue = GC.DrillQueue.New({
  now = time,
  onLost = function(hit) GC.Sniper._OnDrillLost(hit) end,
  -- Every new find, for DEALS' AUTO readout (Core/AutoReadout.lua).
  onQueued = function()
    if GC.AutoReadout then GC.AutoReadout.Note("finds") end
    GC.Sniper._lapFinds = (GC.Sniper._lapFinds or 0) + 1
  end,
}, { perMinute = LIM.DRILL_PER_MINUTE })

-- The arbiter's fair share (GC.Sniper.OnThrottleReady): drills served in a row while a page
-- waited (`run`), and since /reload how the contended slots went (`drills`: a drill sent while a
-- page waited; `pages`: a page a sendable drill stood aside for), for /gc board.
-- `sinceBatch`: drills sent since the last keys batch, for the Items board's slot rule (step 1c);
-- 1 to start, so a round's first batch goes ahead of a queued drill.
GC.Sniper._drillShare = { run = 0, drills = 0, pages = 0, sinceBatch = 1 }

-- A book-pass page the arbiter just granted: the drills' run is over, and when a drill that could
-- have gone stood aside for it (`drillStoodAside`) it counts toward /gc board's drillShare.
function GC.Sniper._NotePassSlot(drillStoodAside)
  local share = GC.Sniper._drillShare
  share.run = 0
  if drillStoodAside then share.pages = share.pages + 1 end
end

-- Whether a book row can be told as its item's floor. Not a row of an item the browse list returned
-- as more than one variant (gear by item level, caged pets by species): it is one of them. Not a
-- leveled row of anything but a commodity either (final review I1): gear the auction house lists at
-- a single level is never marked, and its row is that level's floor -- 70,000g for the 623 on offer
-- said nothing about the 606 in the bags. Gear never gets the line, as the Sell tab never prices it
-- from a figure for other item levels.
function GC.Sniper._LiveRow(itemID, row)
  if type(row) ~= "table" or row.variants or type(row.floor) ~= "number"
      or type(row.seenAt) ~= "number" then
    return false
  end
  if (tonumber(row.itemLevel) or 0) > 0 and not GC.Sniper._IsCommodityId(itemID) then return false end
  return true
end

-- WoW: Forever: whether the auction house open is Blackwater, the neutral one (Core/ForeverScan.lua).
function GC.Sniper._AtBlackwater()
  local scan = GC.ForeverScan
  return scan ~= nil and scan.AtBlackwater ~= nil and scan.AtBlackwater() == true
end

-- What this session's own browsing last saw of an item, for its tooltip: the book pass's floor and
-- quantity and how many seconds ago, while that is within LIM.LIVE_TOOLTIP_SECONDS -- including the
-- minutes after the auction house closed (Core/BookPass.lua's Seen). nil otherwise, and nil for a
-- row that is not the item's floor (GC.Sniper._LiveRow). Nothing at Blackwater: the book there is
-- another house's (the close carries none of it over either).
function GC.Sniper.LiveFloor(itemID, now)
  if GC.Sniper._AtBlackwater() then return nil end
  local row = GC.Sniper._bookPass and GC.Sniper._bookPass:Seen(itemID)
  if not GC.Sniper._LiveRow(itemID, row) then return nil end
  local age = (now or time()) - row.seenAt
  if age < 0 or age > LIM.LIVE_TOOLTIP_SECONDS then return nil end
  return { floor = row.floor, qty = row.qty, age = age }
end

-- No isReady in this driver: the pass never decides for itself whether the throttled system
-- is ready, because it never sends on its own initiative. Both of its sends happen inside
-- GC.Sniper.OnThrottleReady, where readiness is the event's own premise.
GC.Sniper._bookPass = GC.BookPass.New({
  now = time,
  -- What the close carries over for the tooltip: only rows it could print (final review M1).
  keepSeen = function(itemID, row) return GC.Sniper._LiveRow(itemID, row) end,
  sendBrowseQuery = function(query)
    trace("pass: SendBrowseQuery")
    -- Ours, for the player's-search hook (UI/AuctionHouseTab.lua's installBrowseHook).
    local tab = GC.AuctionHouseTab
    if tab then tab.addonBrowse = true end
    C_AuctionHouse.SendBrowseQuery(query)
    if tab then tab.addonBrowse = false end
    if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("pass") end
    GC.Sniper._browseOutAt = time()
    -- The last pass's readout stays up while this one runs; only the very first pass has nothing
    -- to show yet. Written again rather than left: it replaces whatever one-shot came since.
    GC.Sniper._ShowReadout(GC.L["scanning auction house..."])
    armScanWatchdog(fullScanToken)
  end,
  requestMoreBrowseResults = function()
    trace("pass: RequestMoreBrowseResults")
    C_AuctionHouse.RequestMoreBrowseResults()
    if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("pass") end
    GC.Sniper._browseOutAt = time()
    armScanWatchdog(fullScanToken)
  end,
  hasFullBrowseResults = function() return C_AuctionHouse.HasFullBrowseResults() end,
  getBrowseResults = function() return C_AuctionHouse.GetBrowseResults() end,
  triggerFor = function(itemID, listedQty)
    return GC.Trigger.For(GC.Data.GetItemValue(itemID), GC.db.settings.sniper, listedQty)
  end,
  -- An item that just had a deal and that neither poll asks about is drilled again whenever its
  -- floor moves, at any price (GC.Sniper._hot). The polls read theirs every round.
  watchMoves = function(itemID)
    return GC.Sniper._In(GC.Sniper._hot, itemID) and not GC.Sniper._keyPoll:Polls(itemID)
      and not GC.Sniper._capPoll:Polls(itemID)
  end,
  -- Scores a hit the SAME way discovery already scores a browse row (Core/FullScan.lua's
  -- own RowsFromBrowse + DealMath.Evaluate pipeline), so the drill queue's priority mirrors
  -- what a live Check would approve, not just how far under mv the floor sits.
  onHit = function(hit)
    -- The same pre-screen Core/FullScan.lua applies before DealMath.Evaluate. Without it the
    -- queue spent its budget verifying rows discovery would never have put on the board:
    -- markets whose sell-through, velocity or liquidity already rule them out need no order
    -- book to refuse, and a live query cannot change any of those answers.
    local value = GC.Data.GetItemValue(hit.itemID)
    local blocked = GC.SniperDecision and GC.SniperDecision.PreScreen
      and GC.SniperDecision.PreScreen(GC.SniperDecision.MarketFromValue(value), GC.db.settings.sniper) or {}
    if #blocked > 0 then return end
    -- Nor an item under the player's lowest item quality (a pin excepted): its row would never board.
    if not GC.FullScan.QualityAdmits(hit.itemID, GC.db.settings.sniper) then return end
    local hitRows = GC.FullScan.RowsFromBrowse(
      { { itemKey = { itemID = hit.itemID }, minPrice = hit.floor, totalQuantity = hit.qty } },
      GC.Data.GetItemValue, GC.db.settings.sniper)
    local row, estProfit = hitRows[1], 0
    -- No row: what the account holds already fills its limit (GC.FullScan.RowsFromBrowse), so the
    -- board has no room for it and a drill would only be refused.
    if not row then return end
    local deal = GC.DealMath.Evaluate(
      { itemID = row.itemID, isCommodity = false,
        unitPrice = math.floor(row.buyoutStack / row.count), qty = row.count, avail = row.avail },
      GC.Data.GetItemValue(hit.itemID), GC.db.settings.sniper)
    if deal then estProfit = deal.estProfit end
    GC.Sniper._drillQueue:Push({ itemID = hit.itemID, floor = hit.floor, estProfit = estProfit,
      confidence = GC.DrillQueue.Confidence(value),
      speed = GC.DrillQueue.Speed(value and value.sold, GC.Sniper._In(GC.Sniper._hot, hit.itemID)) })
  end,
  -- Exactly today's streaming pipeline (evaluate the new tail, merge, refresh, ping), just
  -- triggered from BookPass's own tail instead of from a raw browse event handler. No page count
  -- on the status line: the pass's readout is written once it ends (applyFullScanResults).
  onRows = function(tail)
    local tailRows = GC.FullScan.RowsFromBrowse(tail, GC.Data.GetItemValue, GC.db.settings.sniper)
    for _, row in ipairs(tailRows) do streamRows[#streamRows + 1] = row end
    local deltaDeals, newRowsCount, deltaScreened = GC.FullScan.EvaluateDelta(
      streamRows, streamRowsCount, GC.Data.GetItemValue, GC.db.settings.sniper, GC.Sniper._passBest)
    streamRowsCount = newRowsCount
    GC.Sniper._screenedCount = (GC.Sniper._screenedCount or 0) + (deltaScreened or 0)
    GC.Sniper._passScreened = GC.Sniper._passScreened + (deltaScreened or 0)
    for _, deal in ipairs(deltaDeals) do deal.stale = true end
    local pingDeals = GC.FullScan.CollectNewHot(deltaDeals, seenHotDeals)
    GC.Sniper._churnSeq = GC.Sniper._churnSeq + 1
    GC.WatchSet.Observe(GC.Sniper._churn, deltaDeals, GC.Sniper._churnSeq)
    GC.Sniper._RefreshWatchSet()
    scanDeals = GC.FullScan.MergeDeals(scanDeals, deltaDeals, 100)
    refreshRows()
    if #pingDeals > 0 then pingNewHotDeals(pingDeals) end
  end,
  onPassDone = function(info)
    GC.Sniper._lastPass = info -- /gc board's lastPass
    -- When it ended, its finds and, by kind, how many pages it had (the "of N"): DEALS' AUTO readout.
    GC.Sniper._lastPassAt = time()
    GC.Sniper._lastPassFinds = GC.Sniper._lapFinds or 0
    GC.Sniper._lapPages = GC.Sniper._lapPages or {}
    GC.Sniper._lapPages[info.kind or "?"] = info.pages
    applyFullScanResults(streamRows, info.items, info.kind)
    -- WoW: Forever's scan folds what this pass saw into the player's own prices
    -- (Core/ForeverScan.lua); a no-op anywhere else.
    if GC.ForeverScan and GC.ForeverScan.OnBrowsePassDone then
      GC.ForeverScan.OnBrowsePassDone(GC.Sniper._bookPass:Book(), info)
    end
  end,
  -- Every Abort of a pass that was out (the stall watchdog, abortFullScan): the Forever scan saves
  -- what the pass saw now instead of waiting for an end that is not coming. A no-op anywhere else.
  onAbort = function(info)
    trace(("pass: given up (%s, %d pages)"):format(tostring(info.kind), info.pages or 0))
    if GC.ForeverScan and GC.ForeverScan.OnBrowsePassAbandoned then
      GC.ForeverScan.OnBrowsePassAbandoned(GC.Sniper._bookPass:Book())
    end
  end,
}, {
  widePassSeconds = LIM.WIDE_PASS_SECONDS,
  rehitSeconds = LIM.REHIT_SECONDS,
  seenSeconds = LIM.LIVE_TOOLTIP_SECONDS,
  -- The classes pass: trade goods, consumables, gems, enhancements -- and Miscellaneous
  -- (whole-market coverage: ~1,500 commodities a region, most of them reached before only by the
  -- five-minute wide pass). Every other class stays on the wide pass. Each class falls back to its
  -- own number where the client's Enum does not name it; an inline IIFE, not a named local --
  -- this file is at its local ceiling.
  itemClassFilters = (function()
    local E = (Enum and Enum.ItemClass) or {}
    local ids = { E.Tradegoods or 7, E.Consumable or 0, E.Gem or 3, E.ItemEnhancement or 8,
      E.Miscellaneous or 15 }
    local filters = {}
    for i = 1, #ids do filters[i] = { classID = ids[i] } end
    return filters
  end)(),
})

-- Sniper phase 2. The one rule for "what is a realm item worth here": the region reference
-- from the import's T section and this realm's own median from its I section, whichever is
-- lower (Core/Trigger.lua's RealmReference), presented as an ordinary value table so the
-- board's existing pipeline -- RowsFromBrowse, DealMath.Evaluate -- can score the row without
-- knowing anything new. nil for everything that is not a realm item with an IMPORTED
-- reference: a commodity (the book pass's job, and it has a V fact to be judged by), and
-- bundled sample data, which is not this realm's median and must not be treated as one.
function GC.Sniper._RealmValue(itemID)
  -- Guarded rather than assumed: this runs from the row tooltip and from the poll's own
  -- driver, both of which are reachable before (and, in the specs, without) the data and
  -- trigger modules being present. No data layer means no reference, which means no poll.
  if not (GC.Data and GC.Data.GetItemValue and GC.Trigger) then return nil end
  local value = GC.Data.GetItemValue(itemID)
  if not value or value.source ~= "import" or value.kind == "region_commodity" then return nil end
  local reference = GC.Trigger.RealmReference(value)
  if not reference then return nil end
  return { mv = reference, ts = value.ts, source = value.source, kind = "realm_item",
    trend = value.trend, ref = value.ref, refIlvl = value.refIlvl }
end

-- Whether a realm row or drill for `itemID` at `unit` against `reference` is gear the Items board
-- cannot price (GC.ItemsBoard.GearPastReach), by the client's own class for the item: an instant
-- read that never waits on the server. Retail's question: the poll that asks it runs on goldcap.gg's
-- imports, and WoW: Forever has none (UI/ImportDialog.lua).
function GC.Sniper._GearPastReach(itemID, unit, reference)
  if not (GC.ItemsBoard and C_Item and C_Item.GetItemInfoInstant) then return false end
  local ok, _, _, _, equipLoc, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, itemID)
  return ok and GC.ItemsBoard.GearPastReach(unit, reference, classID, subclassID, equipLoc) or false
end

-- Whether this item is a realm item the region has published no price for -- the state that
-- keeps it off the board entirely (Core/DealMath.lua) and that only a pin can put in front of
-- the player. Read by the row tooltip; the Check panel gets the same answer from
-- GC.SniperDecision.EvaluateRealm's own realm_no_reference verdict.
function GC.Sniper._RealmNeedsReference(itemID)
  if not (GC.Data and GC.Data.GetItemValue) then return false end
  local value = GC.Data.GetItemValue(itemID)
  return (value and value.kind == "realm_item" and not value.ref) and true or false
end

-- Final review I3 + M6: the ONE answer this file gives to "is this a commodity", shared by the
-- poll's target set below and by the book pass's cap hits (applyFullScanResults). There used to
-- be two. The poll asked GC.db.commodityByItem alone -- a cache the SELL tab fills, so an item
-- nobody has priced is simply absent from it, and a capped commodity therefore went into
-- SearchForItemKeys, which answers about item keys and never about a commodity book. The book
-- pass asked the client's GetItemKeyInfo instead, once per cap per completed pass, and on an
-- uncached key that call is a SERVER REQUEST -- a cap list of a few hundred was a request storm
-- every pass. Order is deliberate: the Sell tab's own observation, then the import's
-- classification (which knows the whole catalogue, priced or not), and the client's key info
-- only where it has ALREADY answered -- `_keyInfoCommodity` is a memo filled by driver.getKeyInfo
-- for whoever had to ask anyway, and nothing here ever asks on its own.
-- (Caps fixes 4a: the cap poll, GC.Sniper._capPoll, does put capped commodities into
-- SearchForItemKeys, on purpose. All it wants from the answer is the cheapest unit, which a
-- commodity's key answers with -- the Sell tab's bulk fill and the BUY refresh rely on the same --
-- and the book itself comes from the drill that follows a hit.)
GC.Sniper._keyInfoCommodity = {}
function GC.Sniper._IsCommodityId(itemID)
  local commodities = GC.db and GC.db.commodityByItem or {}
  if commodities[itemID] == true then return true end
  local value = GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(itemID) or nil
  if value and value.kind == "region_commodity" then return true end
  return GC.Sniper._keyInfoCommodity[itemID] == true
end

-- Pure: which realm item ids the key poll watches -- items this realm can price, each with a
-- realm reference. Final review M1: the ORDER here is not a priority. Core/KeyPoll.lua's
-- SetTargets sorts what it is handed. Exposed for the spec (spec/caps_targets_spec.lua).
--
-- Caps fixes 4a: the player's caps are not in it any more. They have a poll of their own
-- (GC.Sniper._capPoll below), which runs on both Deals boards and the Sold tab -- this one runs on
-- the Items board only, which is why half the caps slept at any moment. A capped item that is also
-- on one of these lists stays here for its realm reference, and is asked about by both.
--
-- `rares` (optional): the rare finds, in the site's rank order (GC.Data.RareIds). After the rest,
-- the first LIM.RARE_POLL_CAP of them that are not commodities, each admitted by being a rare find
-- rather than by a realm value -- a rare find has none, and the poll's trigger and hit stay
-- realm-value only, so asking about one never makes a hit or a drill: its answer is only what the
-- Rare finds section shows (GC.ItemsBoard.FoldSeen).
function GC.Sniper._KeyTargetIds(pins, watchlist, targets, isCommodity, hasRealmValue, rares)
  local ids, seen = {}, {}
  local function add(itemID)
    if type(itemID) ~= "number" or seen[itemID] then return end
    if isCommodity(itemID) then return end
    if not hasRealmValue(itemID) then return end
    seen[itemID] = true
    ids[#ids + 1] = itemID
  end
  for _, itemID in ipairs(pins) do add(itemID) end
  for _, itemID in ipairs(watchlist) do add(itemID) end
  for _, itemID in ipairs(targets) do add(itemID) end
  local taken = 0
  for _, itemID in ipairs(rares or {}) do
    if taken >= LIM.RARE_POLL_CAP then break end
    if type(itemID) == "number" and not isCommodity(itemID) then
      taken = taken + 1
      if not seen[itemID] then
        seen[itemID] = true
        ids[#ids + 1] = itemID
      end
    end
  end
  return ids
end

-- The poll sets. The realm poll's: the player's pins, the site watchlist the import carried (W
-- section) and the region's own list of realm items worth watching (T section), realm items with a
-- realm reference only. GetWatchlist(0) is deliberate -- with a zero fallback it answers with the
-- W section or nothing, never the top-N-by-value list it otherwise invents, which is not a
-- watchlist and has no business being polled. A commodity the Sell tab has already classified is
-- left out (the book pass sweeps those); an item nobody has classified is polled and answers for
-- itself. Then the rare finds the region payload names (U section), up to LIM.RARE_POLL_CAP, for
-- the board's Rare finds section. The cap poll's: every cap the player has, as GC.Caps.Targets()
-- hands them over -- realm or commodity, with or without any price of GoldCap's own (a cap IS the
-- player's price).
--
-- Called when the sets can actually have changed -- AH open, a pin toggle, a fresh import, a
-- caps adoption -- and never per page: SetTargets no-ops on an unchanged set, so a rebuild that
-- finds nothing new leaves a half-finished cycle exactly where it was.
function GC.Sniper._RebuildKeyTargets()
  local data = GC.Data or {}
  GC.Sniper._keyPoll:SetTargets(GC.Sniper._KeyTargetIds(
    GC.Sniper._WatchPins(),
    data.GetWatchlist and data.GetWatchlist(0) or {},
    data.TargetIds and data.TargetIds() or {},
    GC.Sniper._IsCommodityId,
    function(id) return GC.Sniper._RealmValue(id) ~= nil end,
    data.RareIds and data.RareIds() or {}))
  GC.Sniper._capPoll:SetTargets(GC.Caps and GC.Caps.Targets() or {})
end

-- Which items a keys answer speaks for: the same test Core/KeyPoll.lua's Fold writes a book entry
-- under, so an entry read for one of these is this answer's. An item a batch asked about by name
-- and is not in here has no listing left at all.
function GC.Sniper._KeysAnswered(results)
  local answered = {}
  for i = 1, #results do
    local result = results[i]
    local itemID = result.itemKey and result.itemKey.itemID
    if itemID and result.minPrice and result.minPrice > 0 then answered[itemID] = true end
  end
  return answered
end

-- The item level a cap is judged at: its own `l` for a realm item, none for a commodity. A
-- commodity has no item-level variants -- GC.Caps.DecideCommodity never reads `l`, and its browse
-- row states no level -- so held to one, a commodity cap carrying an `l` (a file from before the
-- site stopped sending one) could never fire and its row would never survive a poll.
function GC.Sniper._CapIlvl(itemID, cap)
  if not cap or GC.Sniper._IsCommodityId(itemID) then return 0 end
  return cap.l or 0
end

-- Whether the player's cap on `itemID` still holds by what `poll`'s latest answer says: the answer
-- spoke for the item (`answered`, above) and the poll's own book entry, read at the cap's own item
-- level (caps fixes 3d: GC.KeyPoll.FloorFor -- the entry's plain floor is the cheapest variant of
-- ANY level), is at or under the cap. Shared by both polls' folds: the realm poll's keeps a cap
-- row from being overwritten or dropped by its ordinary path (3c), the cap poll's takes a row down
-- once the cap no longer holds (4a).
function GC.Sniper._CapHoldsIn(poll, itemID, answered)
  local cap = GC.Caps and GC.Caps.For(itemID)
  if not (cap and answered[itemID]) then return false end
  local floor = GC.KeyPoll.FloorFor(poll:Book()[itemID], GC.Sniper._CapIlvl(itemID, cap))
  return floor ~= nil and floor <= cap.c
end

-- The realm-item poll (Core/KeyPoll.lua), built beside the book pass above and driven from the
-- same arbiter. A keys call REPLACES the browse buffer, so it only ever runs between passes --
-- see GC.Sniper.OnThrottleReady.
GC.Sniper._keyPoll = GC.KeyPoll.New({
  now = time,
  -- Every target is in every round; an item that just had a deal leads it.
  leads = function(itemID) return GC.Sniper._In(GC.Sniper._hot, itemID) end,
  -- The realm reference's own trigger, and nothing else: a cap is the cap poll's to judge
  -- (GC.Sniper._capPoll below), at the cap's own item level. Judged here as well, on this poll's
  -- aggregate floor, a cap woke to every price of a variant below its level (caps fixes 4c).
  -- A rare find has no price, so nothing it asks is ever a hit, even should a T reference for it
  -- linger in an import older than the payload that named it rare.
  triggerFor = function(itemID)
    if GC.Sniper._IsRareFind(itemID) then return nil end
    local value = GC.Sniper._RealmValue(itemID)
    return value and GC.Trigger.ForRealm(value.mv, GC.db.settings.sniper) or nil
  end,
  -- At the reference's own item level (ClickUp 869fjdhnk): a flip goldcap.gg priced at the level
  -- that sold most is judged, drilled and boarded (onRows below) by its cheapest lot at or above
  -- that level, the same floor GC.SniperDecision.EvaluateRealm applies when it is checked. A
  -- reference with no level (0) is judged on every variant, as before.
  minIlvlFor = function(itemID)
    local value = GC.Sniper._RealmValue(itemID)
    return value and value.refIlvl or nil
  end,
  -- Same queue, same currency as a book-pass hit: what the lot would clear after the auction
  -- house's 5% cut, measured against the reference (Core/DrillQueue.lua sorts by it).
  -- Gear the board leaves off (GC.Sniper._GearPastReach) is not worth a drill either.
  onHit = function(hit)
    local value = GC.Sniper._RealmValue(hit.itemID)
    if not value or GC.Sniper._GearPastReach(hit.itemID, hit.floor, value.mv)
        or not GC.FullScan.QualityAdmits(hit.itemID, GC.db.settings.sniper) then
      return
    end
    GC.Sniper._drillQueue:Push({ itemID = hit.itemID, floor = hit.floor,
      estProfit = math.floor(value.mv * 0.95) - hit.floor,
      speed = GC.DrillQueue.Speed(nil, GC.Sniper._In(GC.Sniper._hot, hit.itemID)) })
  end,
  -- Keys rows are browse rows: the same aggregate-per-itemKey shape a pass page produces, so
  -- they go through the same RowsFromBrowse -> DealMath path, with the realm reference
  -- standing in for the market value. NOT through FullScan.Evaluate, deliberately:
  -- its pre-screen refuses anything without sell-through, velocity and liquidity facts, and a
  -- realm item has none of the three by definition -- that screen is what a realm item is
  -- being rescued FROM here, and the row says "unverified" instead of pretending otherwise.
  onRows = function(results)
    -- The deal looks only at lots at or above the level its flip is priced at; what the batch
    -- answered (caps, FoldSeen below) stays the whole answer.
    local boardRows = GC.KeyPoll.AtLevel(results, GC.Sniper._keyPoll:Book(), function(itemID)
      local value = GC.Sniper._RealmValue(itemID)
      return value and value.refIlvl or nil
    end)
    local realmRows = GC.FullScan.RowsFromBrowse(boardRows, GC.Sniper._RealmValue, GC.db.settings.sniper)
    local fresh, qualified = {}, {}
    for i = 1, #realmRows do
      local row = realmRows[i]
      local unitPrice = math.floor(row.buyoutStack / row.count)
      -- A rare find is never a flip row (see triggerFor): its row is the Rare finds section's. Nor
      -- is gear too far under its reference to be the level the reference prices, nor an item under
      -- the player's lowest item quality (a pin excepted: GC.FullScan.QualityAdmits).
      local value = not GC.Sniper._IsRareFind(row.itemID) and GC.Sniper._RealmValue(row.itemID) or nil
      if value and (GC.Sniper._GearPastReach(row.itemID, unitPrice, value.mv)
          or not GC.FullScan.QualityAdmits(row.itemID, GC.db.settings.sniper)) then
        value = nil
      end
      local deal = value and GC.DealMath.Evaluate(
        { itemID = row.itemID, isCommodity = false,
          unitPrice = unitPrice, qty = row.count, avail = row.avail },
        value, GC.db.settings.sniper) or nil
      if deal then
        -- An aggregate across every seller, exactly like a browse row: no auctionID, no
        -- resolved lot, nothing to buy from. Stale until a live drill resolves it.
        deal.stale = true
        deal.status = "WATCH"
        deal.reason = "realm_item_unverified"
        deal.action = "Check"
        deal.buyable = false
        deal.held = row.held
        fresh[#fresh + 1] = deal
        qualified[row.itemID] = true
      end
    end
    -- A CAP row answers to the cap, not to the ordinary deal this batch may or may not have made
    -- for the item: it needs no realm value to exist (GC.Caps.For's own contract, Core/Caps.lua),
    -- so an ordinary deal's absence says nothing about it -- and, caps fixes 3c, neither does an
    -- ordinary deal's PRESENCE: for an item with a region reference the batch's aggregate floor
    -- qualifies off the same row, and writing that deal over the cap row threw away its label,
    -- its CAP bucket and the lot the drill resolved. So a cap row stands for as long as the cap
    -- holds, and the batch's ordinary deal only takes the item over once it does not.
    --
    -- Caps fixes 3d: "holds" is read off the poll's own book entry, which Fold has just written
    -- for every item this batch answered -- not off the rows the ordinary path above turned into
    -- deals -- and at the cap's own item level (GC.Sniper._CapHoldsIn). An item the batch did not
    -- answer for at all has sold out.
    local answered = GC.Sniper._KeysAnswered(results)
    local function capHolds(itemID)
      local existing = GC.Sniper._realmDeals[itemID]
      return (existing and existing.cap and GC.Sniper._CapHoldsIn(GC.Sniper._keyPoll, itemID, answered))
        and true or false
    end
    -- GC.Sniper._realmDeals IS the Items board (0.9.2) -- not a copy kept beside the
    -- commodity one to survive a pass, which is what it was while the two shared a list.
    -- Nothing here writes to scanDeals any more: a realm row belongs to the board built for
    -- it, and the commodity board's hundred rows are the commodity scan's again.
    local asked = GC.Sniper._keysBatch
    GC.Sniper._keysBatch = nil
    -- What this realm's cheapest listing of each rare find asks, for the Rare finds section; an
    -- asked one the answer is silent about has no listing left.
    if GC.ItemsBoard then
      GC.ItemsBoard.FoldSeen(GC.Sniper._rareSeen, results, asked, GC.Sniper._IsRareFind)
    end
    if asked then
      -- This batch asked about these items by name, so its silence about one is an answer:
      -- sold out, or repriced back above the trigger. Either way it leaves the board with the
      -- batch that found out, rather than sitting there until something else happens to
      -- disprove it.
      for i = 1, #asked do
        local itemID = asked[i]
        if not qualified[itemID] and not capHolds(itemID) then
          GC.Sniper._realmDeals[itemID] = nil
        end
      end
    end
    for i = 1, #fresh do
      local itemID = fresh[i].itemID
      if not capHolds(itemID) then GC.Sniper._realmDeals[itemID] = fresh[i] end
    end
    -- A map grows for as long as the poll keeps finding things; the board under it renders a
    -- hundred rows. Same cap, same order (Core/FullScan.lua's own comparator) the commodity
    -- side has always had -- see GC.FullScan.CapDeals.
    GC.FullScan.CapDeals(GC.Sniper._realmDeals, WIN.ROW_CAP)
    refreshRows() -- also re-derives the ITEMS chip's count, see GC.Sniper._PaintBoardChips
    -- One answer brings the next turn: with the pass paused for this board there is no other
    -- sender to bring a ready tick, so the poll is its own clock (see _SetBoard). Through the
    -- arbiter, deferred a frame, not a direct send -- a queued drill-down for a specific lot
    -- still goes ahead of the next batch, exactly as it does on a real ready tick.
    GC.Sniper._DeferTurn()
  end,
})

-- itemID -> the deal the key poll last built for it: the ITEMS board's whole store, and the
-- only account of a realm item there is (nothing else on the board's read path ever writes a
-- realm row -- see onRows above and applyFullScanResults). Capped at WIN.ROW_CAP by the same
-- comparator the commodity board uses, in onRows.
GC.Sniper._realmDeals = {}

-- itemID -> { unit, qty }: the cheapest listing on this realm of each rare find the realm poll
-- asked about, from its last answer (GC.ItemsBoard.FoldSeen in onRows above). Not rows: the Rare
-- finds section is built from it at every render (GC.Sniper._RareRows), against the facts the
-- payload holds then. Wiped with the Items store when the auction house closes.
GC.Sniper._rareSeen = {}

-- Whether the region payload names this item a rare find (Core/Data.lua's U section). Guarded:
-- the specs that build this window bring a data layer of their own.
function GC.Sniper._IsRareFind(itemID)
  return (GC.Data and GC.Data.IsRareFind and GC.Data.IsRareFind(itemID)) and true or false
end

-- Caps fixes 4a: the player's caps, polled on their own. Realm-item caps used to ride the realm
-- poll above, which runs on the Items board only, and commodity caps were seen only by Auto's book
-- pass, which stands paused on that board -- so at any moment half the caps were not watched, and
-- on the Sell, Sold and BUY tabs none were. This poll asks about every cap, realm and commodity
-- alike (a commodity's item key answers with its cheapest unit as well: the Sell tab's bulk fill
-- and the BUY refresh already rely on it), on both Deals boards and the Sold tab -- not on the Sell
-- or BUY tab, which run searches of their own (see _TrySendCapBatch) -- for as long as the
-- auction house is open, the window is up and the player is not using Blizzard's own panes --
-- through the same arbiter, the same one-batch interlock and the same throttle claim as every
-- other keys batch (GC.Sniper._TrySendCapBatch). A hit goes to the drill queue as the player's
-- own price, first in line; the drill that follows is the one that decides, exactly as before.
-- The caps just found under their price, and the items a live Check just found a buyable deal on
-- (Core/HotSet.lua; absent in specs that load this file without it).
GC.Sniper._cheapCaps = GC.HotSet and GC.HotSet.New(time, LIM.CHEAP_CAP_SECONDS)
GC.Sniper._hot = GC.HotSet and GC.HotSet.New(time, LIM.HOT_SECONDS)
function GC.Sniper._In(set, itemID) return set ~= nil and set:Has(itemID) end

GC.Sniper._capPoll = GC.KeyPoll.New({
  now = time,
  -- Rounds by speed (LIM.CAP_SLOW_PERIOD above).
  periodFor = function(itemID)
    local value = GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(itemID)
    local every = GC.DrillQueue.Fast(value and value.sold) or GC.Sniper._In(GC.Sniper._cheapCaps, itemID)
    return every and 1 or LIM.CAP_SLOW_PERIOD
  end,
  -- An item that just had a deal leads every round (and is in every one).
  leads = function(itemID) return GC.Sniper._In(GC.Sniper._hot, itemID) end,
  -- At or under the cap: Core/KeyPoll.lua fires on floor < trigger, and TriggerFor is cap + 1.
  triggerFor = function(itemID) return GC.Caps and GC.Caps.TriggerFor(itemID) or nil end,
  -- Caps fixes 4c: at the cap's own item level. The poll then judges -- and ratchets -- the
  -- cheapest variant at or above it, not the cheapest of any level, and a hit carries that
  -- variant's price: a junk variant under the cap no longer spends a priority drill the cap then
  -- refuses, and a drop on the variant the player asked for is news even while junk sits under it.
  minIlvlFor = function(itemID)
    return GC.Sniper._CapIlvl(itemID, GC.Caps and GC.Caps.For(itemID))
  end,
  onHit = function(hit)
    local cap = GC.Caps and GC.Caps.For(hit.itemID)
    if not (cap and hit.floor <= cap.c) then return end
    if GC.Sniper._cheapCaps then GC.Sniper._cheapCaps:Mark(hit.itemID) end
    -- The player's own price: verified first in line (Core/DrillQueue.lua's priority), the saving
    -- under the cap is the profit estimate that orders the caps among themselves.
    GC.Sniper._drillQueue:Push({ itemID = hit.itemID, floor = hit.floor,
      estProfit = cap.c - hit.floor, priority = 1, cap = true })
  end,
  -- The batch asked about these items by name, so what it says is the standing word on every
  -- "your price" row for them, wherever the row lives (the Items store for a realm lot, the
  -- commodity board _PutCapRow wrote to for a commodity): a floor above the cap -- at the cap's own
  -- item level -- or no answer at all takes the row down. Only a cap row: an ordinary realm row is
  -- the realm poll's to keep or drop. And the memory goes with it, the book pass's rule (caps fixes
  -- 3f): a price that climbed above the cap and comes back down is a new opportunity.
  onRows = function(results)
    local asked = GC.Sniper._keysBatch
    GC.Sniper._keysBatch = nil
    if asked and GC.Caps then
      local answered = GC.Sniper._KeysAnswered(results)
      for i = 1, #asked do
        local itemID = asked[i]
        if not GC.Sniper._CapHoldsIn(GC.Sniper._capPoll, itemID, answered) then
          local held = GC.Sniper._realmDeals[itemID]
          if held and held.cap then GC.Sniper._realmDeals[itemID] = nil end
          GC.Sniper._DropCapRow(itemID)
          -- Final review S1 (c): a price seen above the cap is forgotten -- its next dip is news.
          -- No row at all only lets the ratchets go: an answer that was not really this batch's
          -- says the same, and forgotten, a price the player had heard rang again.
          if answered[itemID] then GC.Caps.Forget(itemID) else GC.Caps.Rearm(itemID) end
        end
      end
    end
    refreshRows()
    -- The answer frees the interlock: the arbiter, deferred a frame, gives it to whoever was kept
    -- waiting (the cap poll itself stands aside for LIM.CAPS_BATCH_GAP_SECONDS -- see
    -- _TrySendCapBatch) and sends the drills this answer has just queued.
    GC.Sniper._DeferTurn()
  end,
}, { maxBatch = LIM.CAPS_BATCH_SIZE })

-- What the key polls last saw of `itemID`, variants included, or nil. Two polls see realm items
-- (caps fixes 4a): the realm poll, and the caps' own, which is the only one to see a capped item
-- nothing else lists. Whichever looked last knows best.
function GC.Sniper._PolledEntry(itemID)
  local entry = GC.Sniper._keyPoll and GC.Sniper._keyPoll:Book()[itemID]
  local capped = GC.Sniper._capPoll and GC.Sniper._capPoll:Book()[itemID]
  if capped and (not entry or (capped.seenAt or 0) >= (entry.seenAt or 0)) then entry = capped end
  return entry
end

-- Cancels any full scan in flight (waiting on the throttle system, or mid-paging). Called on
-- AUCTION_HOUSE_CLOSED per the verified API note that a scan should not keep running once
-- the player has left the Auction House -- browse results die with the AH session anyway.
--
-- Follow-up 2: a pass the player started with the Scan button (Auto off) that is given up here --
-- the Deals tab left, a search of the player's own, the auction house closed -- used to leave
-- the status line on "scanning auction house..." for good: nothing else writes it once the pass
-- stops paging. Everything that gives a pass up comes through here -- all but the stall
-- watchdog, which says so in its own words -- so this is where the line is put right. An Auto
-- pass is Auto's to describe (cancelFullScan, the Auto button) and resumes by itself, where
-- "press Full Scan" would be dead advice; callers that say something more exact (a buy window
-- opening) write it afterwards.
local function abortFullScan()
  if GC.Sniper._bookPass:IsPaging() then
    fullScanToken = fullScanToken + 1 -- invalidates any in-flight watchdog closures
    if not (autoScan and autoScan:State() ~= "OFF") then
      -- The Scan button shown as it looks: the spyglass, or its label in the player's language
      -- where the client lacks the icon (fix round 1, nit 2).
      setStatus(GC.L["full scan stopped. Press %s to run it again"]:format(
        WIN.InlineIcon(frame and frame.fullScanBtn, GC.L["SCAN"])))
    end
  end
  GC.Sniper._bookPass:Abort()
end

-- WoW: Forever: whether another of the window's tabs is up over a read of Blackwater
-- (Core/ForeverScan.lua). That pass is the visit's one list of the house: it goes on behind BUY, where
-- the player goes next and whose turns it leaves alone, and behind the tabs that search for nothing.
-- SELL prices the bags through the same search.
function GC.Sniper._ReadsBehindTab()
  return view ~= "deals" and view ~= "sell" and GC.ForeverScan ~= nil and GC.ForeverScan.ReadingBlackwater ~= nil
    and GC.ForeverScan.ReadingBlackwater()
end

-- AutoScan's `abortScan` action (Core/AutoScan.lua's actions.abortScan, called only while
-- the machine's own state is SCANNING). Reuses abortFullScan rather than a second parallel
-- cancel path -- whatever already streamed into scanDeals during the aborted pass is left
-- exactly as-is (MergeDeals already folded each page in as it arrived; there's nothing to
-- roll back), only the in-flight pagination itself (throttle-parked requests, the watchdog)
-- needs clearing. A resumed Auto pass always starts a FRESH scan via startFullScan anyway --
-- see AutoScan.lua's own comment on why the aborted pass's browse state must be assumed
-- clobbered.
--
-- Status text (fix round 1, M2): actions.abortScan() is called uniformly by AutoScan.lua
-- with no arguments from three different transitions (any addPause reason, or toggleOff), so
-- the "why" has to be read back off the machine instead of threaded through as a parameter.
-- addPause sets reasons[reason]=true BEFORE calling this, and toggleOff clears `reasons` to
-- {} only AFTER, so PauseReasons() here reliably distinguishes the two: non-empty -> a real
-- pause (dialog/search/mail -- or "ah"/"tab", which get their own silent case since the
-- window/AH is going away regardless and a status line nobody can see would be a lie of a
-- different kind); empty -> this was toggleOff.
local function cancelFullScan()
  if GC.Sniper._ReadsBehindTab() then return end
  abortFullScan()
  if not frame then return end
  local reasons = autoScan and autoScan:PauseReasons() or {}
  if reasons.ah or reasons.tab then
    -- silent: the AH is closing or the window just got hidden -- either way the status line
    -- is about to become moot, and overwriting it here would just flash text nobody reads.
    return
  end
  if next(reasons) == nil then
    setStatus(GC.L["auto off"])
  else
    setStatus(GC.Sniper._PausedStatusText(reasons))
  end
end

-- Starts the actual browse scan. Only ever reached once the throttle system is confirmed
-- ready (synchronously from onFullScanClick, or deferred via GC.Sniper.OnThrottleReady when
-- pendingFullScanStart was set) -- SendBrowseQuery silently no-ops while
-- C_AuctionHouse.IsThrottledMessageSystemReady() is false, which is routinely the case for a
-- beat right after opening the Auction House.
local function startFullScan(kindOverride)
  if scanning then stopScanning() end
  fullScanToken = fullScanToken + 1
  lastBrowseEventAt = 0
  streamRows, streamRowsCount = {}, 0
  -- Each item's best row of this pass (GC.FullScan.EvaluateDelta), which its end evaluates.
  GC.Sniper._passBest, GC.Sniper._passScreened = {}, 0
  GC.Sniper._screenedCount = 0
  mode = "fullscan"
  -- Caps fixes 3b, round 1: the Commodities board has just switched stores. A cap row put on
  -- the watchlist map while that map was the board on screen (GC.Sniper._PutCapRow) comes along
  -- -- left behind it would sit off screen until something re-decided the item. Ordinary
  -- watchlist rows keep their old behaviour.
  for itemID, deal in pairs(deals) do
    if deal.cap then
      deals[itemID] = nil
      GC.Sniper._PutCapRow(itemID, deal)
    end
  end
  refreshRows()
  -- Sniper phase 2: one loop cycle is one pass plus one visit to every key-poll target, so a
  -- fresh pass is what re-arms the poll. The count from the cycle that just ended is carried
  -- over for the pass readout (applyFullScanResults) -- the keys for THIS cycle have not run
  -- yet when that line is written.
  GC.Sniper._keysLastCycle = GC.Sniper._keysThisCycle or 0
  GC.Sniper._keysThisCycle = 0
  GC.Sniper._keysFoldedThisCycle = 0
  GC.Sniper._keyPoll:BeginCycle()
  local kind = kindOverride or (GC.Sniper._bookPass:IsWidePassDue() and "wide" or "classes")
  GC.Sniper._lapFinds = 0 -- the finds of this lap (the drill queue's onQueued)
  GC.Sniper._bookPass:Start(kind)
  trace("pass: armed (" .. kind .. "), apiReady=" .. tostring(driver.isReady()))
  -- Start only ARMS the pass now (Core/BookPass.lua): the arbiter is the single sender for
  -- the one throttled search slot. AUCTION_HOUSE_THROTTLED_SYSTEM_READY fires when the system
  -- BECOMES ready, so an idle client that is ready already may not produce one -- poke the
  -- arbiter here rather than wait for an event that may never come. It still arbitrates: a
  -- parked Check, the quiet zone or a queued drill-down can take this slot instead, and the
  -- pass's own start stays pending for the next one.
  if driver.isReady() then GC.Sniper.OnThrottleReady() end
end

-- Sniper v3 §3: assigns the forward-declared `autoScan` local now that both actions it needs
-- exist. Default timers (2s breather after a finished scan, 1s settle after every pause
-- reason clears) -- see Core/AutoScan.lua's own DEFAULT_BREATHER/DEFAULT_SETTLE.
--
-- startScan is wrapped (fix round 1, I1) rather than passed as bare `startFullScan`: the
-- machine's own Tick unconditionally sets its state to SCANNING right after calling this
-- action (see AutoScan.lua), regardless of what the action itself did -- so if a scan is
-- ALREADY running (a manual "Scan" click already in flight, or pendingFullScanStart still
-- waiting on the throttle) when Auto arms/resumes, calling startFullScan() again would
-- clobber that scan's own token/state out from under it. Guarding lets Auto instead silently
-- "adopt" the already-running scan: its eventual completion still feeds scanFinished (see
-- applyFullScanResults), which is all the machine needs to correctly continue from there.
autoScan = GC.AutoScan.New({}, {
  startScan = function()
    -- A scan is already running and Auto is adopting it: SCANNING is the truth.
    if GC.Sniper._bookPass:IsPaging() then GC.Sniper._autoHeld = nil return true end
    -- Shared throttle budget: while the player is busy on Blizzard's own AH panes -- posting,
    -- buying a browse result, or reading their own search -- their click outranks a fresh
    -- background scan. Returning false is what keeps the machine honest about it: it used to
    -- advance to SCANNING regardless of what this did, so withholding the send left the button
    -- reading "AUTO · SCANNING" with nothing in flight and no event that could ever move it on
    -- -- reported from the game as an Auto that said it was scanning and never scanned. The
    -- machine now stays in WAITING and tries again a moment later.
    --
    -- Withheld for the player is said on the button (GC.Sniper._autoHeld, autoButtonText): it
    -- used to read a bare "AUTO" through all of it, and Auto looked broken.
    GC.Sniper._autoHeld = nil
    if GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy and GC.AuctionHouseTab.PlayerIsBusy() then
      GC.Sniper._autoHeld = "busy"
      return false
    end
    -- ...or reading their own search on Blizzard's Buy pane, which a pass page replaces; or another
    -- addon's search is at work on the list, and a pass page would break it.
    if GC.Sniper._BrowseOwned and GC.Sniper._BrowseOwned() then
      GC.Sniper._autoHeld = GC.Sniper._BrowseHeldBy() == "other" and "other" or "browse"
      return false
    end
    -- A keys batch is out: its answer is the next browse event, and a page sent now would be
    -- read as that answer (see _FoldKeysBatch). Wait; _KeysOutstanding writes it off after
    -- LIM.KEYS_TIMEOUT_SECONDS at worst (the short allowance on the Sell and BUY tabs, where
    -- Auto does not run). A cap batch, the one keys batch that can be out on this board while
    -- Auto runs, stands aside after every answer for longer than this settle takes to retry.
    if GC.Sniper._KeysOutstanding and GC.Sniper._KeysOutstanding() then return false end
    startFullScan()
    return true
  end,
  abortScan = cancelFullScan,
})

-- WoW: Forever: while Auto is on, a full list is asked for as soon as the server's throttle allows
-- another (GC.ForeverScan.Due), on Auto's clock and whatever board is up. It used to be asked only
-- when the auction house opened and on SCAN, so with the auction house left open Auto browsed on
-- over a list as old as the opening (owner, 2026-11-23: "your scan, 13m ago" and climbing). Asked
-- at the start of Auto's pass instead, it never came on the Items board, where Auto's pass waits
-- (pause:items) and the gear loop stands aside for the scan (UI/SniperGearLoop_Camelot.lua's
-- G.MayRun). Not while Auto waits on the player (a buy window, the mailbox, another tab, their own
-- search), nor while an answer of theirs or a keys batch is out.
--
-- Blackwater's list is the visit's, not Auto's: begun as the auction house opens, Auto on or off, and
-- worth nothing cut short. One given up is asked for anew with Auto off too, on every tab but SELL
-- (_ReadsBehindTab), and on BUY once that tab waits for no answer of its own.
function GC.Sniper._AskFullListWhenDue()
  if not isForever() or not (GC.ForeverScan and GC.ForeverScan.Due and GC.ForeverScan.Due()) then return end
  local there = GC.ForeverScan.AtBlackwater ~= nil and GC.ForeverScan.AtBlackwater()
  if autoScan:State() == "OFF" and not (there and frame and frame:IsShown() and view ~= "sell"
      and not (dialog and dialog:IsShown())) then
    return
  end
  for reason in pairs(autoScan:PauseReasons()) do
    if reason ~= "items" and not (there and reason == "buy") then return end
  end
  if there and (GC.Sniper.IsPurchaseQuiet() or (GC.Buy and GC.Buy.QuotePending and GC.Buy.QuotePending())) then
    return
  end
  -- BUY's next look-up waits for its turn at the throttle: a read begun now would take that turn, and be
  -- given up for it. The mark outlives the tab.
  if there and view == "buy" and GC.Buy and GC.Buy._quoteOwed then return end
  local tab = GC.AuctionHouseTab
  if tab and tab.PlayerIsBusy and tab.PlayerIsBusy() then return end
  if GC.Sniper._BrowseOwned and GC.Sniper._BrowseOwned() then return end
  if GC.Sniper._KeysOutstanding and GC.Sniper._KeysOutstanding() then return end
  if GC.Sniper._NamingBusy() then return end   -- its answer would be taken for the read's first page, and lost
  GC.ForeverScan.Request("auto")
end

feedAuto = function(event)
  local before = autoScan:State()
  autoScan:Input(event, GetTime())
  local after = autoScan:State()
  if after ~= before or event == "toggleOn" or event == "toggleOff" then
    trace("auto: " .. event .. " -> " .. after)
  end
  if refreshAutoButton then refreshAutoButton() end
end

-- Auto stands down while another auction house tab is up (GC.AuctionHouseTab.PlayerIsAside), for
-- exactly as long as it is: asked on every tick of Auto's clock and on every tab change, never
-- fed once and left to an event to lift. The tab change used to pause Auto as "your search"
-- until the Buy tab or a fresh OnShow of this window lifted it, and neither comes when the
-- window floats beside the auction house: a player who posted through Auctionator's Selling tab
-- came back to Deals and found Auto and SCAN dead until /reload (reported 2026-10-17), and in
-- game the same day clicking GoldCap's own tab left it paused too. Asked against the machine's
-- own reasons, so a toggle that wiped them is set right on the next tick. A field, not a local:
-- this chunk sits near its 200-local ceiling.
function GC.Sniper._SyncAside()
  if autoScan:State() == "OFF" then return end
  local tab = GC.AuctionHouseTab
  local aside = (tab and tab.PlayerIsAside and tab.PlayerIsAside()) and true or false
  local paused = autoScan:PauseReasons().aside == true
  if aside and not paused then
    feedAuto("pause:aside")
  elseif paused and not aside then
    feedAuto("resume:aside")
  end
end

-- What holds Auto, in plain words: the button's label, then the tooltip's sentence saying what
-- the player can do about it. In game 2026-09-23 `/gc board` printed `reasons=[mail,buy]` while
-- the button said little more than "AUTO", and the owner could not tell why nothing ran. `busy`
-- and `browse` are not pause reasons but the start the machine asked for being withheld
-- (startScan below, GC.Sniper._autoHeld).
-- @localised-keys: literals in this table ARE GC.L keys, looked up where they are read (a file
-- scope GC.L lookup would resolve before the player's language is applied).
local AUTO_PAUSE_LABEL = {
  dialog = { "AUTO · PAUSED: BUY WINDOW",
    "Paused while a buy window is open. Buy or close it and Auto carries on." },
  search = { "AUTO · PAUSED: YOUR SEARCH",
    "Paused while you type in the auction house search box. It carries on a few seconds after you leave it." },
  mail = { "AUTO · PAUSED: MAILBOX OPEN",
    "Paused while the mailbox is open. Close it and Auto carries on." },
  sell = { "AUTO · PAUSED: SELL TAB",
    "Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on." },
  -- Not a pause the player sees: see itemsBoardHold below.
  items = { "AUTO · SCANNING",
    "On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again." },
  buy = { "AUTO · PAUSED: BUY TAB",
    "Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on." },
  aside = { "AUTO · PAUSED: OTHER TAB",
    "Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on." },
  busy = { "AUTO · WAITING FOR YOU",
    "Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop." },
  browse = { "AUTO · WAITING: YOUR AH SEARCH",
    "Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on." },
  other = { "AUTO · WAITING: ANOTHER ADDON",
    "Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends." },
}
-- Display priority when more than one pause reason is set at once (e.g. a buy dialog opened
-- while the player's own search was already live) -- "buying" wins because it's the most
-- decisive of the four: the player is one click from spending gold. `ah`/`tab` are
-- deliberately absent -- per spec they render as plain "AUTO", not a paused chip, since
-- neither reflects something the player is actively DOING right now. `items` is absent too:
-- itemsBoardHold says what it means.
local AUTO_PAUSE_ORDER = { "dialog", "search", "mail", "aside", "sell", "buy" }

-- On the Items board Auto's own pass stands aside (the "items" pause) and the board's poll does the
-- asking, round after round (GC.Sniper._TrySendKeysBatch). "AUTO · PAUSED: ITEMS BOARD" in amber
-- over a board that kept searching, and a Buy list beside it changing every few seconds, read as a
-- contradiction (owner, 2026-10-26). So the items pause alone reads as Auto at work, unless what
-- holds every keys batch (_TrySendKeysBatchFor) holds the poll: the player's own search on the Buy
-- list, or the player busy on the auction house's own panes. Returns the AUTO_PAUSE_LABEL key to
-- show, or nil when it is not the items pause alone.
local function itemsBoardHold(reasons)
  if not reasons.items or reasons.ah or reasons.tab then return nil end
  for _, reason in ipairs(AUTO_PAUSE_ORDER) do
    if reasons[reason] then return nil end
  end
  if GC.Sniper._BrowseOwned and GC.Sniper._BrowseOwned() then
    return GC.Sniper._BrowseHeldBy() == "other" and "other" or "browse"
  end
  local tab = GC.AuctionHouseTab
  if tab and tab.PlayerIsBusy and tab.PlayerIsBusy() then return "busy" end
  return "items"
end

-- The status line for a paused Auto. WoW: Forever's gear loop (UI/SniperGearLoop_Camelot.lua, the
-- one place GC.Sniper._gear is set) browses all gear in Auto's place on the Items board, and the
-- chip reads AUTO · SCANNING there: "paused" under it, while the loop sent its queries, said the
-- opposite. So the items pause alone, which the chip reads as Auto at work, says that loop runs.
-- Every other pause reads as it did.
function GC.Sniper._PausedStatusText(reasons)
  if GC.Sniper._gear and itemsBoardHold(reasons or {}) == "items" then return GC.L["auto: browsing gear"] end
  return GC.L["auto: paused"]
end

-- The mode, not each pass: Auto running reads "AUTO · SCANNING" between its passes too. On a small
-- auction house a pass comes and goes every second, and the chip blinked with it (owner, WoW:
-- Forever, 2026-10-09); the status line beside it says each pass. A pause or a hold still speaks:
-- those are the player's to act on. The second value is true when the label names one, the third
-- when a paused Auto is at work all the same (the Items board's poll).
local function autoButtonText(state, reasons)
  if state == "PAUSED" then
    local items = itemsBoardHold(reasons)
    if items == "items" then return GC.Sniper._AutoAtWork(), false, true end
    if items then return GC.L[AUTO_PAUSE_LABEL[items][1]], true, false end
    for _, reason in ipairs(AUTO_PAUSE_ORDER) do
      -- The buy window's pause is not named on the chip: the window says it, and the pause ends
      -- when it closes. "AUTO · PAUSED: BUY WINDOW" in gold over it was one more thing to read
      -- (owner, 2026-12-01). The tooltip still says why (GC.Sniper._AutoHelp).
      if reasons[reason] and reason ~= "dialog" then return GC.L[AUTO_PAUSE_LABEL[reason][1]], true end
    end
    return GC.L["AUTO"] -- only the ah/tab reasons, or the buy window
  end
  local held = (state == "WAITING" or state == "IDLE") and AUTO_PAUSE_LABEL[GC.Sniper._autoHeld or ""]
  if held then return GC.L[held[1]], true end
  if state == "OFF" then return GC.L["AUTO"] end
  return GC.Sniper._AutoAtWork()
end

GC.Sniper._AutoChipText = autoButtonText

-- Auto at work, in the chip's words. WoW: Forever: "AUTO · FULL SCAN" from the request for a full
-- list until the last of it is read (GC.ForeverScan.FullListOn), "AUTO · SCANNING" for the browsing
-- in between, while SCAN counts the minutes to the next one. Both read the same, and the full list,
-- the one that matters, could not be told from a browse (owner, 2026-11-23).
function GC.Sniper._AutoAtWork()
  if isForever() and GC.ForeverScan and GC.ForeverScan.FullListOn and GC.ForeverScan.FullListOn() then
    return GC.L["AUTO · FULL SCAN"]
  end
  return GC.L["AUTO · SCANNING"]
end

-- The tooltip's lines under the Auto button's own description: one sentence per thing holding
-- Auto right now, in the order the button names them, each saying what the player can do.
function GC.Sniper._AutoHelp()
  local lines = {}
  local state = autoScan:State()
  if state == "PAUSED" then
    local reasons = autoScan:PauseReasons()
    local items = itemsBoardHold(reasons)
    if items then return { GC.L[AUTO_PAUSE_LABEL[items][2]] } end
    for _, reason in ipairs(AUTO_PAUSE_ORDER) do
      if reasons[reason] then lines[#lines + 1] = GC.L[AUTO_PAUSE_LABEL[reason][2]] end
    end
  elseif state == "WAITING" or state == "IDLE" then
    local held = AUTO_PAUSE_LABEL[GC.Sniper._autoHeld or ""]
    if held then lines[1] = GC.L[held[2]] end
  end
  return lines
end

-- Whether DEALS' AUTO readout reads as paused, as the chip says it (autoButtonText): Auto off, a
-- hold the chip names, or a pause that is not the Items board's poll at work. The Items board
-- pauses Auto's pass ("items") while its own poll runs, and the chip reads AUTO · SCANNING there.
function GC.Sniper._AutoReadoutPaused(state, reasons)
  local _, holds, atWork = autoButtonText(state, reasons or {})
  return state == "OFF" or holds == true or (state == "PAUSED" and not atWork)
end

-- What AUTO is doing, as plain figures for Core/AutoReadout.lua: the readout under the toolbar's
-- square buttons and the AUTO tooltip's block. Reads, never writes. The board on screen decides
-- which loop is "now": the Items board's poll (or WoW: Forever's gear loop, where it is loaded),
-- else the commodity browse pass. Stamps from time() and GetTime() are turned into seconds here.
function GC.Sniper._AutoReadoutState()
  local state = autoScan:State()
  local t, now = time(), GetTime()
  -- WoW: Forever's gear loop reads on while the buy window is up (GC.Sniper._GearWindowPaging): its
  -- readout is at work then, not paused.
  local s = { off = state == "OFF", paused = GC.Sniper._AutoReadoutPaused(state, autoScan:PauseReasons())
    and not GC.Sniper._GearWindowPaging() }
  local function whole(v) return v and math.floor(v + 0.5) or nil end
  local items = GC.Sniper._Board() == "items"
  s.lot = whole(GC.Sniper._LotHeldFor())
  local pass, last = GC.Sniper._bookPass, GC.Sniper._lastPass
  local progress = pass.Progress and pass:Progress()
  if not items then
    local laps = GC.Sniper._lapPages or {}
    -- The last lap of this visit only (OnAuctionHouseClosed forgets when it ended).
    local ended = GC.Sniper._lastPassAt
    last = ended and last or nil
    -- Its finds: the drill queue's, or the new rows it put on WoW: Forever's DEALS, which has none.
    local passRows = GC.ForeverDeals and GC.ForeverDeals.LastPassFinds and GC.ForeverDeals.LastPassFinds()
    s.pass = { page = progress and math.max(progress.pages, 1) or nil,
      lapPages = progress and laps[progress.kind or "?"] or nil,
      items = last and last.items, seconds = whole(last and last.seconds),
      finds = last and (passRows or GC.Sniper._lastPassFinds), lastAgo = ended and (t - ended) or nil }
  end
  local gear = GC.Sniper._gear
  if items and gear and gear.rounds then
    local at = gear.rounds:StartedAt()
    local reading = gear.active and gear.active.Progress and gear.active:Progress()
    local part = GC.ForeverGearLoop.C.PARTS[gear.classAt or 1]
    s.gear = { armor = (gear.classAt or 1) > 1, pets = part.name == "pets", page = reading and reading.pages or 0,
      seconds = at and whole(now - at) or nil, last = whole(gear.lastRound) }
  elseif items then
    local poll = GC.Sniper._keyPoll
    local p = poll:Progress()
    local out = GC.Sniper._keysAwaiting and GC.Sniper._keysOwner == "sniper"
    local done = GC.Sniper._keysCycleDoneAt
    s.items = { targets = poll:Count(), round = p.cycle, batch = p.batch, batches = p.batches,
      nextIn = not (poll:HasPending() or out) and done
        and whole(math.max(0, LIM.KEYS_CYCLE_BREATHER_SECONDS - (t - done))) or nil }
  end
  local caps = GC.Sniper._capPoll
  if caps:Count() > 0 then
    local p, done = caps:Progress(), GC.Sniper._capsRoundDoneAt
    s.caps = { count = caps:Count(), batch = p.batch, batches = p.batches,
      nextIn = not caps:HasPending() and done and whole(math.max(0, LIM.CAPS_ROUND_BREATHER_SECONDS - (now - done))) or nil }
  end
  local fs = GC.ForeverScan
  if fs and fs.Enabled and fs.Enabled() and not GC.Sniper._AtBlackwater() then
    s.full = { running = fs.IsBusy() or (fs.FullListOn and fs.FullListOn()) or false, dueIn = whole(fs.DueIn and fs.DueIn()) }
  end
  local queue = GC.Sniper._drillQueue
  s.queue = { depth = queue:Depth(), oldest = whole(queue.OldestAge and queue:OldestAge()) }
  s.hot = GC.Sniper._hot and GC.Sniper._hot:Count() or nil
  s.counts = GC.AutoReadout.Counts()
  s.perMinute = GC.Util.SendsPerMinute and GC.Util.SendsPerMinute() or 0
  return s
end

-- The AUTO button's tooltip: its description, a sentence for whatever holds Auto now
-- (GC.Sniper._AutoHelp) and what it is doing, with its figures (GC.Sniper._AutoReadoutState). Built on
-- hover and again about once a second while it is up (GC.Sniper._TickAutoReadout).
-- Over the readout itself (`btn.readoutOnly`) only the block: what AUTO is, and that a click toggles it,
-- is the button's to say.
function GC.Sniper._AutoTooltip(btn)
  local tokens = GC.Kit.Tokens.blizzard
  local title, soft, body = tokens.tipTitle, tokens.tipSoft, tokens.tipBody
  local alone = btn.readoutOnly
  if not alone then
    GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
    -- One key for the whole sentence, never a line-break's worth of fragments concatenated: word
    -- order is not a constant across languages.
    GameTooltip:SetText(GC.Util.ClientText(GC.L["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."]),
      1, 1, 1, 1, true)
    for _, line in ipairs(GC.Sniper._AutoHelp()) do GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(line)), title[1], title[2], title[3], true) end
  else
    GameTooltip:SetOwner(btn, "ANCHOR_BOTTOMRIGHT")
  end
  if GC.AutoReadout then
    for _, entry in ipairs(GC.AutoReadout.Tooltip(GC.Sniper._AutoReadoutState())) do
      if type(entry) == "string" then
        GameTooltip:AddLine(GC.Util.ClientText(entry), soft[1], soft[2], soft[3], true)
      elseif entry.head and alone then
        GameTooltip:SetText(GC.Util.ClientText(entry.head), title[1], title[2], title[3])
      elseif entry.head then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(GC.Util.ClientText(entry.head), title[1], title[2], title[3])
      else
        GameTooltip:AddDoubleLine(GC.Util.ClientText(entry[1]), GC.Util.ClientText(entry[2]), soft[1], soft[2], soft[3],
          body[1], body[2], body[3])
      end
    end
  end
  GameTooltip:Show()
end

-- The readout under the toolbar's square buttons, in the board tabs' row (GC.Sniper._LayoutBoardRow
-- gives it its width): two lines at most, each the longest rung of Core/AutoReadout.lua's that fits
-- whole, none where none does. Paused, it keeps the last figures, dimmed. Shown on DEALS while
-- the auction house is open; painted once a second off the auction-house ticker, and only what
-- changed is written.
function GC.Sniper._PaintAutoReadout(target)
  local owner = target or frame
  local top, bottom = owner and owner.readoutTop, owner and owner.readoutBottom
  if not (top and bottom and GC.AutoReadout) then return end
  local on = view == "deals" and ahOpen and true or false
  if on ~= (owner._readoutOn or false) then
    owner._readoutOn = on
    GC.Sniper._LayoutBoardRow(owner)
  end
  local width = owner._readoutWidth or 0
  local hit = owner.readoutHit
  if not on or width <= 0 then
    top:Hide()
    bottom:Hide()
    if hit then hit:Hide() end
    return
  end
  top:Show()
  bottom:Show()
  if hit then hit:Show() end
  -- Nothing built when nothing changed: the same figures (whole seconds), width and font scale.
  local state = GC.Sniper._AutoReadoutState()
  local scale = Theme.Scale and Theme.Scale() or 1
  if owner._readoutFit == width .. ":" .. scale and GC.AutoReadout.Same(state, owner._readoutState) then return end
  owner._readoutState, owner._readoutFit = state, width .. ":" .. scale
  GC.Sniper._WriteAutoReadout(owner, GC.AutoReadout.Lines(state, function(text) return GC.Util.Colored(Theme.color.fg, text) end))
end

-- Writes the readout's two lines (Core/AutoReadout.lua's Lines) in the room the row gives it
-- (owner._readoutWidth): what AUTO does now in the text's colour (amber while it waits for the player's
-- BUY, muted while it is off or held), and under it the deals of the last five minutes, muted round their
-- bright figure.
function GC.Sniper._WriteAutoReadout(owner, out)
  local c = out.tone == "warn" and Theme.color.amber or out.tone == "dim" and Theme.color.fgMuted or Theme.color.fg
  owner.readoutTop:SetTextColor(c[1], c[2], c[3], c[4] or 1)
  owner._readoutLines = out
  GC.Sniper._FitAutoReadout(owner)
end

-- The last lines written (owner._readoutLines), each the longest rung that fits the readout's room.
function GC.Sniper._FitAutoReadout(owner)
  local top, bottom = owner.readoutTop, owner.readoutBottom
  local lines = owner._readoutLines or {}
  local width = owner._readoutWidth or 0
  -- Each line is as wide as its text (no width of its own, so the client never cuts it): what
  -- keeps it in its room is that only a rung no wider than the room is ever written.
  local function put(fs, rungs)
    local text = GC.AutoReadout.Fit(rungs, width, function(candidate)
      fs:SetText(candidate)
      return fs:GetUnboundedStringWidth() or 0
    end)
    fs:SetText(text or "")
  end
  put(top, lines.now)
  put(bottom, lines.recent)
end

-- Once a second off the auction-house ticker.
function GC.Sniper._TickAutoReadout()
  local now = GetTime()
  if now - (GC.Sniper._readoutAt or 0) < 1 then return end
  GC.Sniper._readoutAt = now
  GC.Sniper._PaintAutoReadout()
end

-- The AUTO tooltip while the pointer is on the button: built at once, then once a second on a
-- clock of its own, never the auction-house ticker's (that execution is the one WoW: Forever's
-- taint log caught, and the tooltip is the client's). It stops when the tooltip goes.
function GC.Sniper._AutoTipOn(btn)
  GC.Sniper._AutoTooltip(btn)
  GC.Sniper._AutoTipOff()
  GC.Sniper._autoTipTicker = C_Timer.NewTicker(1, function()
    if btn:IsVisible() and GameTooltip:IsOwned(btn) then GC.Sniper._AutoTooltip(btn) else GC.Sniper._AutoTipOff() end
  end)
end

function GC.Sniper._AutoTipOff()
  if GC.Sniper._autoTipTicker then GC.Sniper._autoTipTicker:Cancel() end
  GC.Sniper._autoTipTicker = nil
end

-- A click on AUTO while it reads AUTO · WAITING: YOUR AH SEARCH carries on instead of switching
-- Auto off: the Buy list goes back to GoldCap, as SCAN gives it back, and the search box keeps
-- what the player typed. Before, that click switched Auto off, a second one back on behind the
-- same search, and the owner found no way to start it again short of closing the auction house
-- (2026-10-26). Returns whether the click was that. So does a click while it reads AUTO · WAITING:
-- ANOTHER ADDON: the player would rather scan now than wait out that addon's search.
function GC.Sniper._CarryOnPastPlayerSearch()
  local state = autoScan:State()
  local held
  if state == "PAUSED" then
    held = itemsBoardHold(autoScan:PauseReasons())
  elseif state == "WAITING" or state == "IDLE" then
    held = GC.Sniper._autoHeld
  end
  local waits = held == "browse" or held == "other"
  if not waits then return false end
  local tab = GC.AuctionHouseTab
  if tab and tab.ReleaseBrowseList then tab.ReleaseBrowseList() end
  if refreshAutoButton then refreshAutoButton() end
  return true
end

-- Re-derives the Auto control's label and look from the machine's own State()/PauseReasons()
-- -- called after every feedAuto() input and once per Tick (see the autoScanTicker set up in
-- GC.Sniper.OnAuctionHouseShow), so the button can never show a state the machine itself has
-- already moved past.
--
-- ONE button with two variants, not two overlaid buttons swapped by Show/Hide. The swap was
-- there because Theme.Button used to capture its colors at construction, making a repaint
-- impossible; Theme.Button:SetVariant now exists, so the swap can go. It was the direct cause
-- of the control feeling broken: hiding a frame under a stationary cursor does not reliably
-- deliver OnLeave or OnEnter, so hovers were missed and the button that came back was painted
-- for a state it was no longer in. The scanning alpha pulse went with it -- on a near-black
-- panel it read as the button dimming to grey rather than as a heartbeat, which is exactly the
-- "it goes black" the owner reported. Scanning is said in words instead.
--
-- `targetFrame` (fix round 1, M1): createFrame calls this with its own local `f` right
-- before returning, since the module-level `frame` upvalue isn't assigned until AFTER
-- createFrame() returns (see GC.Sniper.Toggle()/OnAuctionHouseShow's `frame = frame or
-- createFrame()`) -- without this the very first Auto label paint would have to wait for a
-- later feedAuto/Tick instead of reflecting the freshly-built window immediately. Every other
-- caller (the ticker, feedAuto) omits it and falls back to the module-level `frame`.
refreshAutoButton = function(targetFrame)
  local f = targetFrame or frame
  if not f or not f.autoBtn then return end
  local state = autoScan:State()
  local on = state ~= "OFF"
  -- Stamped every time, never compared with what was stamped last (WoW: Forever, 3c beta): a
  -- remembered value is only ever rewritten by the execution that has just read it, so once some
  -- other execution left it tainted every paint picked the taint up again -- the ticker's did,
  -- four times a second, and carried it into the Buy click (see the ticker in
  -- GC.Sniper.OnAuctionHouseShow). Setting the look and text a button already has costs nothing.
  -- `active`, not `primary`: primary is dark text on a gold fill, so the label is only legible
  -- while that fill is painted, and the owner saw it reduced to near-black text on a dark
  -- button. `active` carries the on-state in gold text, which cannot become unreadable.
  f.autoBtn:SetVariant(on and "active" or "ghost")
  local text, held, working = GC.L["AUTO"], false, false
  if on then text, held, working = autoButtonText(state, autoScan:PauseReasons()) end
  f.autoBtn:SetLabel(text)
  -- "AUTO · PAUSED: MAILBOX OPEN" is wider than the button's own 132: it grows to its label
  -- rather than cutting it, and the status line anchored to its right edge moves with it.
  -- Unbounded: Theme.Button pins its label to the button's edges, one line, so GetStringWidth
  -- answers with the width the button has already cut it to (review I1).
  local label = f.autoBtn.text
  local width = label and (label.GetUnboundedStringWidth and label:GetUnboundedStringWidth()
    or label.GetStringWidth and label:GetStringWidth())
  if type(width) == "number" and f.autoBtn.SetWidth then
    f.autoBtn:SetWidth(math.max(132, math.ceil(width) + 2 * Theme.pad.m + (f.autoBtn.LeadWidth and f.autoBtn:LeadWidth() or 0)))
  end
  -- The light beside it: breathing green for as long as Auto runs -- the mode again, so it does
  -- not blink with each pass either -- amber while the label names a hold, and out while Auto is
  -- off, except for a scan the player started. Auto paused only for the auction house or its
  -- tab (a plain "AUTO" label) is not running and has nothing to say: out too. Deals only.
  if f.liveDot then
    local light
    if view ~= "deals" then
      light = nil
    elseif held then
      light = "held"
    elseif working then
      light = "live"
    elseif state == "OFF" or state == "PAUSED" then
      light = GC.Sniper.ScanActive() and "live" or nil
    else
      light = "live"
    end
    f.liveDot:SetState(light)
  end
end

-- Scan did its work in silence. The status line said "scanning auction
-- house..." but it sits at the far left of the toolbar, a window's width away
-- from the button that was just pressed, and the button itself did not move --
-- so the honest read of a press was "nothing happened". Same class of defect as
-- the Repost that refreshed a quote and returned without saying so.
--
-- The button now carries its own state, the way Auto already does.
-- The one answer to "is a scan running": the book pass paging (the browse scan, Auto's or SCAN's,
-- on both games) and, on WoW: Forever, the full-scan machine in Core/ForeverScan.lua (waiting for
-- the dump, reading it, browsing after it, and the short hold on a partial read's chat block), a
-- pass armed but not yet sent, and Auto's own SCANNING. The SCAN button, the AUTO chip and a
-- click on SCAN all read this and nothing else.
function GC.Sniper.ScanActive()
  if GC.Sniper._bookPass:IsPaging() then return true end
  if not isForever() then return false end
  if GC.ForeverScan and GC.ForeverScan.IsBusy and GC.ForeverScan.IsBusy() then return true end
  if GC.Sniper._bookPass:PendingStart() then return true end
  return autoScan ~= nil and autoScan:State() == "SCANNING"
end

-- SCAN's width: the longer of its two labels in this language, plus the button's own padding.
-- "СКАНИРУЮ…" did not fit the 64px the English "SCAN" did and was cut to "СКАНИРУ...". Measured
-- once per language and scale; the status line anchors to this button's left edge and follows.
local function sizeScanButton(btn)
  if btn.faceIcon then return end -- the spyglass alone (createFrame): square, whatever it says
  local fs = btn.text
  if not (fs and fs.GetUnboundedStringWidth and fs.SetText and btn.SetWidth) then return end
  local idle, busy = GC.L["SCAN"], GC.L["SCANNING…"]
  local key = idle .. "\0" .. busy .. "\0" .. tostring(Theme.Scale())
  if btn._sizedFor == key then return end
  fs:SetText(idle)
  local a = fs:GetUnboundedStringWidth()
  fs:SetText(busy)
  local b = fs:GetUnboundedStringWidth()
  if type(a) ~= "number" or type(b) ~= "number" then return end
  btn._sizedFor = key
  btn:SetWidth(math.max(64, math.ceil(math.max(a, b)) + 2 * Theme.pad.m))
end

refreshScanButton = function(targetFrame)
  local f = targetFrame or frame
  if not f or not f.fullScanBtn then return end
  local active = GC.Sniper.ScanActive()
  if not active then GC.Sniper._scanPressed = nil end
  -- Lit for a scan the player pressed, or any scan the AUTO chip does not already say -- not while
  -- it reads "AUTO · SCANNING", which made this blink every second with Auto's own passes (see
  -- autoButtonText). Auto paused or held reads otherwise, and a scan then is this button's to say
  -- (owner, WoW: Forever 11.10: the scan on opening ran with both controls reading idle).
  local state = autoScan and autoScan:State() or "OFF"
  local autoSays = state ~= "OFF" and autoButtonText(state, autoScan:PauseReasons()) == GC.L["AUTO · SCANNING"]
  local busy = active and (GC.Sniper._scanPressed or not autoSays)
  -- ...and for WoW: Forever's full scan whatever the chip reads: Auto's passes never make that
  -- machine busy, so this cannot blink with them, and under "AUTO · SCANNING" nothing else on the
  -- board told the scan on opening from an ordinary minute of Auto (owner, 2026-11-11).
  if not busy and isForever() and GC.ForeverScan and GC.ForeverScan.IsBusy and GC.ForeverScan.IsBusy() then
    busy = true
  end
  -- ...and for the Items board's look the player is waiting on (GC.Sniper._ItemsChecking).
  if not busy and GC.Sniper._ItemsChecking() then busy = true end
  -- WoW: Forever: the spyglass turns for the full list and for nothing else, from the request to
  -- its last stage read, the wait for that stage included (GC.ForeverScan.FullListOn): it stopped
  -- when the first 1024 rows were saved, and the rest of the list came in unseen (owner,
  -- 2026-11-23). A browse in the throttle's place has the minutes on the spyglass instead. At
  -- Blackwater there is no full list, and it turns for the read of that house.
  if isForever() and GC.ForeverScan and GC.ForeverScan.FullListOn then
    busy = GC.ForeverScan.FullListOn()
      or (GC.ForeverScan.ReadingBlackwater ~= nil and GC.ForeverScan.ReadingBlackwater())
  end
  sizeScanButton(f.fullScanBtn)
  -- Stamped every time, for the reason refreshAutoButton gives.
  f.fullScanBtn:SetLabel(busy and GC.L["SCANNING…"] or GC.L["SCAN"])
  -- The spyglass's ring turns while it scans: the word is no longer drawn (createFrame).
  if f.fullScanBtn.SetBusy then f.fullScanBtn:SetBusy(busy and true or false) end
  -- WoW: Forever: the minutes until the throttle allows the next full list, on the spyglass, the
  -- way HIDDEN carries its count (owner, 2026-11-23: "how long is left to wait, in the tooltip and
  -- by the icon"). Nothing while it scans, nor once the list may be asked for.
  if f.fullScanBtn.SetCount then
    local wait = not busy and isForever() and GC.ForeverScan and GC.ForeverScan.DueIn and GC.ForeverScan.DueIn() or 0
    f.fullScanBtn:SetCount(wait > 0 and math.ceil(wait / 60) or nil)
  end
  -- `active`, not `primary`, and not Disable(): a disabled button reads as
  -- broken, and the click while busy has something useful to say (see
  -- onFullScanClick). Same reasoning as the Auto button's on-state.
  f.fullScanBtn:SetVariant(busy and "active" or "ghost")
end

-- Repaints the two controls that show a scan, at once. The ticker does it four times a second, but
-- a tick that raises before its repaint lines leaves them stale for as long as it keeps raising;
-- the scanner calls this on its own edges (Core/ForeverScan.lua), so the state shows the moment it
-- changes.
function GC.Sniper.RepaintScanState()
  if refreshAutoButton then refreshAutoButton() end
  if refreshScanButton then refreshScanButton() end
  -- WoW: Forever: the status line says a scan is on from the edge it starts on to the edge it ends
  -- on (GC.Sniper._ReadoutLine). Written on those two edges only: the scan's own progress lines
  -- ("reading the auction house: ...") come in between and are not overwritten.
  local busy = GC.ForeverScan and GC.ForeverScan.IsBusy and GC.ForeverScan.IsBusy() and true or false
  if frame and busy ~= (GC.Sniper._scanBusyShown or false) then
    GC.Sniper._scanBusyShown = busy
    GC.Sniper._ShowReadout("")
  end
  GC.Sniper._ScanLine()
end

-- Re-derives the toolbar's session readout from GC.Sniper.session (buys/spent/estProfit).
-- Same "one place drives it" contract as refreshAutoButton/refreshScanButton/refreshVerifyButton
-- above -- driven off the same 0.25s ticker (see its own comment there) rather than hooked into
-- every path that can change s.buys/s.estProfit, so a new one can't leave a stale figure on
-- screen. Deals-only: f.sessionText is part of f.dealsChrome, which setView Hides on Sell/Sold
-- -- but this function re-Shows it whenever it runs (Show() at the bottom), so without this
-- early return the very next tick after switching away from Deals would undo that Hide.
refreshSessionText = function()
  if view ~= "deals" then return end
  local box = frame and frame.sessionText
  if not box then return end
  local s = GC.Sniper.session
  if not s or s.buys == 0 then
    box:Hide()
  else
    GC.SessionStats.Paint(box, s)
    box:Show()
  end
  GC.Sniper._PlaceVisit()
end

-- WoW: Forever's press of SCAN, less its words (onFullScanClick): true when a scan already runs
-- and the press starts none. The player asked for the list to be replaced, so their own search on
-- Blizzard's Buy pane stops holding the scan's browse pass, as on retail below, and first: a pass
-- already waiting behind that search goes out on the next tick. Without it the pass never started,
-- and SCAN stood on SCANNING until the auction house closed (a player, 2026-11-17).
function GC.Sniper._ForeverScanPress()
  local tab = GC.AuctionHouseTab
  if tab and tab.ReleaseBrowseList then tab.ReleaseBrowseList() end
  -- Only the market scan itself running is "already in progress". Auto's own browse pass runs back
  -- to back while Auto is on, and counting it (GC.Sniper.ScanActive) answered every press with
  -- "full scan already in progress" and asked for nothing (owner, 2026-11-23: 15 minutes of SCAN,
  -- no scan). A scan asked for over a pass takes that pass's end as its own.
  if GC.ForeverScan.IsBusy and GC.ForeverScan.IsBusy() then return true end
  return GC.ForeverScan.Request("button") == "busy"
end

local function onFullScanClick()
  if not frame then return end
  if not GC.Sniper.scanner then
    frame.status:SetText(GC.L["Open the Auction House first."])
    return
  end
  -- The button lights for the scan this press started or joined, until it ends (refreshScanButton).
  GC.Sniper._scanPressed = true

  -- WoW: Forever: SCAN is the market scan -- a full list when the server's throttle allows,
  -- browsing otherwise (Core/ForeverScan.lua starts the browse pass itself). A click while any
  -- scan runs -- the one on opening the auction house, Auto's pass -- starts nothing: the label
  -- already says "Scanning...", and a second scan on top printed a second summary block.
  if isForever() and GC.ForeverScan and GC.ForeverScan.Request then
    if GC.Sniper._ForeverScanPress() then
      frame.status:SetText(GC.L["full scan already in progress"])
    end
    refreshScanButton()
    return
  end

  -- The Items board: SCAN looks at this board's whole set again. It used to start a Commodities
  -- pass here, which filled the other board, held this one's checks back until it ended, and lit
  -- SCANNING over a board that did not move (owner, retail 2026-10-11).
  if GC.Sniper._Board() == "items" then
    -- It takes the Buy list back from the player's own search, as on Commodities below: that
    -- search held every batch of this board's until the auction house closed, so SCAN here, which
    -- the waiting label tells them to press, did nothing.
    local tab = GC.AuctionHouseTab
    if tab and tab.ReleaseBrowseList then tab.ReleaseBrowseList() end
    GC.Sniper._LookAtItemsAgain()
    refreshScanButton()
    return
  end

  if GC.Sniper._bookPass:IsPaging() then
    frame.status:SetText(GC.L["full scan already in progress"])
    return
  end

  -- Another auction house tab is up and holds every sender (PlayerIsBusy): the pass is armed and
  -- goes out the moment the player leaves it. "starting full scan..." under a tab that holds it
  -- read as a button that does nothing (reported 2026-10-17, Auctionator's Selling tab).
  local tab = GC.AuctionHouseTab
  if tab and tab.PlayerIsAside and tab.PlayerIsAside() and tab.PlayerIsBusy and tab.PlayerIsBusy() then
    frame.status:SetText(GC.L["Scan starts when you leave that tab: click Buy or GoldCap"])
  else
    frame.status:SetText(GC.L["starting full scan..."])
  end
  -- The player asked for the list to be replaced: their own search on Blizzard's Buy pane stops
  -- holding the pass and Auto (owner 2026-10-23: only closing the auction house let them go).
  if tab and tab.ReleaseBrowseList then tab.ReleaseBrowseList() end
  startFullScan()
  refreshScanButton()
end

-- The Forever scan's browse pass (Core/ForeverScan.lua): the ordinary SCAN pass, of the kind it
-- asks for. nil when the window has never been built; "running" when a pass is already paging,
-- whose end the scan then takes.
function GC.Sniper.StartBrowsePass(kind)
  if not frame or not GC.Sniper.scanner then return nil end
  if GC.Sniper._bookPass:IsPaging() then return "running" end
  startFullScan(kind)
  refreshScanButton()
  return "started"
end

-- The Forever scan no longer needs the pass it asked for (Core/ForeverScan.lua's endBrowse): a pass
-- still out is given up the way the player's own search gives one up (GC.Sniper._OnPlayerBrowse).
-- Its Abort tells the scan what it saw, and Auto hears its pass is over and starts a fresh one
-- once it may. Nothing out, nothing done.
function GC.Sniper.StopBrowsePass()
  if not GC.Sniper._bookPass:IsPaging() then return end
  abortFullScan()
  feedAuto("scanFinished")
end

-- Whether the player's own use of the auction house holds a browse pass back right now: what the
-- arbiter's passWants asks (GC.Sniper.OnThrottleReady). Fails open, as those detectors do.
function GC.Sniper.BrowseHeld()
  local tab = GC.AuctionHouseTab
  if tab and tab.PlayerIsBusy and tab.PlayerIsBusy() then return true end
  return GC.Sniper._BrowseOwned()
end

-- The Forever scan's progress on the toolbar's status line.
-- `holdSeconds`: the line is the scan's for that long (setStatus), so the next periodic writer does
-- not take it before it can be read.
function GC.Sniper.SetScanStatus(text, holdSeconds)
  if frame then setStatus(text, holdSeconds) end
end

-- ---------------------------------------------------------------------------
-- Purchase flow. Clicking a row's Check button never buys anything itself -- it opens the
-- single reusable confirmation dialog (createDialog/openDialog below), which shows the
-- immutable decision facts and takes every further click in the sequence on ITS OWN primary
-- button. Both full-scan aggregates and realm items stay Check-only in v1. A live commodity
-- decision must be SAFE before the dialog can start, then it waits for
--                COMMODITY_PRICE_UPDATED -> dialog Confirm (ConfirmCommoditiesPurchase).
-- Stage machine (row.purchaseStage): nil (idle) -> "requerying" (stale-deal live requote in
-- flight, no purchase call yet) -> "ready" (dialog open, primary enabled, still no purchase
-- call) -> "buying" (StartCommoditiesPurchase issued) ->
-- "confirm"/"requote" (quote landed, awaiting the explicit Confirm click) -> "confirming"
-- (ConfirmCommoditiesPurchase issued) -> nil once resolved.
-- Every protected C_AuctionHouse purchase call is reached ONLY from onDialogPrimaryClick, the dialog's own
-- primary button's OnClick closure — never from an event or a timer. Event handlers and
-- timeouts only ever update dialog text or enable/disable its buttons; only ONE commodity
-- purchase may be in flight at a time.
-- Fix 2: the dialog's Quantity box/quick-fill buttons (commodities only) re-evaluate the deal
-- for a player-chosen qty (applyChosenQty) ONLY while row.purchaseStage == "ready" -- every
-- other stage above has already committed to (or is walking back from) a specific qty via a
-- live purchase call, so the controls are disabled/greyed everywhere else (see refreshQtyRow,
-- called from every stage transition below).
-- ---------------------------------------------------------------------------

-- Every stage that touches the primary button goes through here, so its colour can never be
-- left red from a previous requote. Without a colour the label goes back to the button's own
-- (the skin's primary text, Classic's gold); a colour is only the red Confirm state.
--
-- Final fix wave (item 4): the color write is skipped while the button is DISABLED --
-- previously this ran unconditionally, so e.g. armLoudConfirm's Disable() immediately followed
-- by setPrimaryLabel(GC.L["Confirm"], 1, 0.35, 0.35) overwrote Theme.Button's own OnDisable dim
-- (fgDim text -- Theme.lua) with bright red text on a button the player can't yet click,
-- defeating the "this isn't clickable" signal. Text (the label itself) always updates
-- regardless -- only the color write is gated. Theme.Button's OnEnable (Theme.lua) already
-- reapplies the variant's own default text color on re-enable, so a call site that enables the
-- button and THEN calls setPrimaryLabel with a color override (e.g. armLoudConfirm's own timer
-- callback, or the requote Confirm branch) still lands the intended color -- IsEnabled()
-- is true by the time this runs, so the write goes through same as before.
local function setPrimaryLabel(text, r, g, b)
  dialog.primaryBtn:SetLabel(text)
  -- A new word on the button (Check, Buy, Confirm, Refresh...) is a new thing to press: the key and
  -- the wheel wait LIM.STEP_SETTLE_SECONDS from here. The requote's countdown, "Confirm (9)", is the
  -- same word, so its seconds do not restart the wait.
  local word = tostring(text):gsub(" %(%d+%)$", "")
  if word ~= dialog.primaryWord then
    dialog.primaryWord = word
    dialog.primarySince = GetTime()
  end
  GC.Sniper._PaintKeyHint()
  if not dialog.primaryBtn:IsEnabled() then return end
  if r then dialog.primaryBtn.text:SetTextColor(r, g, b) else dialog.primaryBtn:RepaintLabel() end
end

local function hideRequoteBanner()
  if not dialog then return end
  dialog.banner:Hide()
  dialog:SetHeight(dialog.baseHeight)
end

local function showRequoteBanner(head, detail)
  dialog.banner.head:SetText(head)
  dialog.banner.detail:SetText(detail)
  dialog:SetHeight(dialog.baseHeight + LIM.REQUOTE_BANNER_HEIGHT)
  dialog.banner:Show()
end

-- Forward declarations for the quantity controls. Their definitions are intentionally below
-- the purchase state machine, but every authoritative decision stamp must refresh them -- and
-- armLoudConfirm below releases a held Buy through updateBuyAffordance.
local refreshQtyRow
local updateBuyAffordance

-- Refuses the confirming click for LIM.REQUOTE_ARM_SECONDS so a click already on its way when the
-- alarm fired can't land on it. Red-and-disabled reads as deliberate on its own; there is no
-- countdown number in the label (a dropped earlier version ticked on a 0.5s interval over a
-- 1.5s window, which reads as three seconds -- "(3) -> (2) -> (1)" -- for a wait that isn't).
--
-- Invariant: a stale countdown must never repaint a button some other path has taken
-- ownership of. Two independent things hold that together: armLoudConfirm bumps the token
-- every time it arms a NEW countdown, which is what lets an older one notice a fresher one has
-- since taken over (needed because two consecutive loud requotes both leave row.purchaseStage
-- at "requote" -- the stage alone can't tell them apart); every OTHER path that moves the row
-- off "requote" entirely (armReady back to "ready", a resolved purchase, an abort) is instead
-- caught by the timer's own `row.purchaseStage ~= "requote"` check, no token bump required.
--
-- Final review M1/m3: the same hold for a Buy. The timer checks the stage the row was armed in
-- when this was called ("requote" for Confirm, "ready" for Buy). `label` defaults to "Confirm";
-- `calm` keeps the button's own colours -- a window stop-and-open opened is no alarm, it only must
-- not take a click meant for the board. dialog.armHold marks the hold, so updateBuyAffordance
-- does not enable the button inside it, and a held commodity Buy is released through
-- updateBuyAffordance, which asks whether the gold is still there.
local requoteArmToken = 0
local function armLoudConfirm(row, label, calm)
  requoteArmToken = requoteArmToken + 1
  local token, stage = requoteArmToken, row.purchaseStage
  label = label or GC.L["Confirm"]
  local r, g, b = 1, 0.35, 0.35
  if calm then r, g, b = nil, nil, nil end

  dialog.armHold = token
  dialog.primaryBtn:Disable()
  setPrimaryLabel(label, r, g, b)

  C_Timer.After(LIM.REQUOTE_ARM_SECONDS, function()
    if token ~= requoteArmToken then return end
    if not dialog or dialog.row ~= row or row.purchaseStage ~= stage then return end
    dialog.armHold = nil
    if stage == "ready" and row.deal and row.deal.isCommodity and updateBuyAffordance then
      updateBuyAffordance()
    elseif not (stage == "ready" and GC.Sniper._HoldWhileOwed(row)) then
      dialog.primaryBtn:Enable()
    end
    setPrimaryLabel(label, r, g, b)
  end)
end

-- Sets the dialog's status line text and color in one call; color defaults to Theme.color.fgDim
-- (Task 2 restyle, was plain white) so a caller that passes no r/g/b at all -- every "checking"
-- message -- reads as quiet/neutral instead of full-brightness, and callers only pass r/g/b for
-- an accent (green when armReady confirms Buy, red on refusal/expiry) message.
local function setDialogStatus(text, r, g, b)
  if not dialog then return end
  -- The panel's hero has said the reason already (UI/SniperInspector.lua); it is said once.
  if dialog.quietReasons and text and dialog.quietReasons[text] then text = "" end
  dialog.status:SetText(text or "")
  -- Theme.color.fgDim's own literal values (0.55, 0.54, 0.52 -- Theme.lua), not a live table
  -- read: several purchase-wiring specs build a bare-bones GC.Theme fixture with no `color`
  -- field at all (they only ever exercised the old hardcoded-white default), and this function
  -- runs on every one of their setDialogStatus("...") no-color call sites.
  dialog.status:SetTextColor(r or 0.55, g or 0.54, b or 0.52)
end

-- The theme's amber on the status line: a buy past the player's limits (Core/BuyOverLimit.lua).
function GC.Sniper._AmberStatus(text)
  local amber = Theme.color and Theme.color.amber
  if amber then setDialogStatus(text, amber[1], amber[2], amber[3]) else setDialogStatus(text, 1, 0.82, 0) end
end

-- Item icon + quality-colored name + qty suffix + tier chip, mirroring setRowDeal's async
-- load pattern but targeting the dialog's own widgets. dialog.deal (not row.deal) is the
-- identity guard here since the dialog can outlive the row being reassigned.
local function setDialogHeader(deal, decision)
  -- Check panel v3: the chip is drawn, but WHETHER it is on screen belongs to the verdict --
  -- it sits in the reconciliation block, which layoutBlocks only stacks when what the board
  -- said and what this check found disagree. What the chip SAYS is the board's own label for
  -- this row (GC.BoardRows), so the reconciliation sentence sits next to the exact words the
  -- player just clicked on -- it used to show the discovery tier, which no row has displayed
  -- since the verdict replaced it. Hidden outright when there is no verdict to disagree with.
  local rowVerdict = verdictFor(deal)
  if rowVerdict then
    dialog.tierChip:SetLabel(GC.BoardRows.Label(rowVerdict),
      (rowVerdict.buyable or GC.BoardRows.Bucket(rowVerdict) == "BUY") and Theme.color.green or Theme.tier.WATCH)
    dialog.tierChip:Show()
  else
    dialog.tierChip:Hide()
  end
  local quantity = decision and decision.quantity or nil
  local suffix = quantity and quantity > 0 and ("  x%d"):format(quantity) or ""
  dialog.nameText:SetText((GC.L["item %d"]):format(deal.itemID) .. suffix)
  if dialog.fitHeader then dialog.fitHeader() end
  dialog.icon:SetTexture(nil)

  local item = Item:CreateFromItemID(deal.itemID)
  item:ContinueOnItemLoad(function()
    if dialog.deal ~= deal then return end -- dialog moved on before the async load finished
    dialog.icon:SetTexture(item:GetItemIcon())
    local quality = item:GetItemQuality()
    local qc = quality and (Theme.QualityColor(quality, true) or {}).color
    -- The version the row is priced for, as the row names it (GC.Sniper._StampItem).
    local label = GC.Sniper._DealVersion(deal) or item:GetItemName() or ("item " .. deal.itemID)
    dialog.nameText:SetText((qc and qc:WrapTextInColorCode(label) or label) .. suffix)
    if dialog.fitHeader then dialog.fitHeader() end
  end)
end

local function displayDecisionAmount(value)
  return value and GC.Util.FormatMoney(value) or "-"
end

-- DG (dialog geometry): relocated here from down by createDialog (F4, whole-branch review) --
-- resizeDialogDiagnostics below needs DG.CONTROLS_H for its drawer-era status anchor, and a
-- local must be declared before the earliest function that closes over it (same chunk-order
-- requirement CH was moved for; see CH's own comment, and the "Sniper v3 dialog layout
-- constants" marker left in DG's old spot -- that exact text is a protected-spec section
-- boundary and could not move with the table). One table, not seventeen top-level locals: a
-- Lua chunk may hold 200 of those and this file sits at exactly 200 -- see the addon's engineering notes.
local DG = {}
DG.WIDTH = 320
DG.ICON = 32 -- Task 2 restyle (was 24): the header icon reads as the item itself now, not a bullet
-- Check panel v2 (was 20): shrunk one notch so the ten-row evidence grid reads denser without
-- growing DG.FIXED_HEIGHT_OPEN past the docked drawer's own ceiling. No longer a component of
-- DG.QTY_H (see that constant's own comment below) -- only the evidence grid itself now.
DG.GRID_ROW_H = 18
-- The label/value grid now holds only the ten immutable decision/evidence fields (Status
-- through Reason) -- Quantity and its quick-fill row moved out into their own always-visible
-- block (DG.QTY_H below), reachable whether Details is open or not.
DG.GRID_ROWS = 10
-- Fix 2 quick-fill row geometry: four small ghost buttons sharing the row right under
-- Quantity -- they don't fit alongside that row's own label + "of N" + edit box on one
-- 296px-wide line, so they get their own row instead of crowding it.
DG.QTY_QUICKFILL_H = 18 -- Task 2 restyle (was 16): kit-value 36x18 quick-fill badge
DG.QTY_QUICKFILL_W = 36 -- Task 2 restyle (was 34)
DG.QTY_QUICKFILL_PCTS = { 25, 50, 75, 100 }
-- I5: 36/32 (were 28/18) -- the requote path's status line can wrap to two full lines
-- ("<unit> -> <unit> per unit    total <total> -> <total>" at DG.WIDTH), and the
-- suspect/mv notes must never clip a second line either; both budgets sized for two lines
-- of Theme.Label(d, 11) at this width, not one.
DG.DIAGNOSTIC_MIN_H = 36
DG.STATUS_H = 32
DG.PRIMARY_H = 32 -- Task 2 restyle (was 26): kit-value GC.L["big buy"] plaque height
DG.CANCEL_H = 22 -- Task 2 restyle (was 20)
-- Header is just top margin + icon + gap: the item, and nothing that competes with it.
-- 12 + 32 + 8 = 52
DG.HEADER_H = Theme.pad.m + DG.ICON + Theme.pad.s
-- The X's own column (it was an "ESC" hint), and what is left for the item's name beside it. The
-- name gets ONE anchor and this width rather than a LEFT/RIGHT pair, so it wraps down rather
-- than running under the X.
DG.HEADER_ESC_W = 30
-- 320 - 12 - 32 - 8 - 30 - 8 - 12 = 218
DG.HEADER_NAME_W = DG.WIDTH - Theme.pad.m - DG.ICON - Theme.pad.s
  - DG.HEADER_ESC_W - Theme.pad.s - Theme.pad.m

-- Check panel v3 -- docs/design/2026-08-28-check-panel, the design the owner approved after
-- two in-game passes called this window cramped and hard to read. The panel stopped being one
-- fixed stack with holes punched in it: a REFUSAL and a PURCHASE are different shapes of
-- window, and every block below is present only when it has something to say. The old layout
-- reserved 94px for a profit figure a refusal never has, offered a quantity box on verdicts
-- where nothing could be bought, and printed the same sentence in three places.
--
-- Each block is a container frame built once by createDialog, with its children anchored
-- inside it at fixed offsets; layoutDialogBlocks stacks the ones that are shown and adds up
-- their heights. Nothing below is a *_TOP offset any more -- those could not survive blocks
-- that come and go.

-- THE ANSWER, edge to edge and tinted: the verdict word, then ONE figure that changes UNIT
-- rather than going blank (gold, days, units, or "can't price this" at the same weight), its
-- caption, and the sentence saying why. See Core/CheckVerdict.lua, which decides all of it.
-- 8 + 12 + 4 + 28 + 4 + 26 + 4 + 30 + 8 = 124
DG.HERO_KICKER_H = 12
DG.HERO_FIGURE_H = 28
DG.HERO_CAPTION_H = 26 -- two lines of Theme.Label(10) at this width
DG.HERO_SENTENCE_H = 30 -- two lines of Theme.Label(12)
DG.HERO_H = Theme.pad.s + DG.HERO_KICKER_H + Theme.pad.xs + DG.HERO_FIGURE_H + Theme.pad.xs
  + DG.HERO_CAPTION_H + Theme.pad.xs + DG.HERO_SENTENCE_H + Theme.pad.s

-- Shown only when the board's tier and this verdict actually disagree. A HOT chip 320 pixels
-- from "won't buy" is the window arguing with itself, and the tier came from the imported
-- snapshot while the verdict came from the live book -- so the chip lives HERE, beside the
-- sentence that reconciles the two, instead of in the header where it read as a peer of the
-- item's own name. 8 + 20 (chip) + 8 = 36, with room for a two-line note beside it.
DG.RECONCILE_H = 36

-- Quantity + its quick-fill chips, plus the gap under them. Present only when there IS
-- something to buy: on a refusal the box and its four chips are the bulk of what a player has
-- to read past to reach the reason.
-- 20 (label line) + 4 + 18 (chip row) = 42, + 8 gap = 50
DG.QTY_H = 20 + Theme.pad.xs + DG.QTY_QUICKFILL_H
DG.QTY_BLOCK_H = Theme.pad.s + DG.QTY_H
DG.QTY_BOX_H = 18

-- THE FACTS -- four, chosen to explain THIS verdict rather than to fill a fixed grid. Three
-- columns: the label, then a meter where a real scale exists (a percentage, a threshold the
-- engine itself applies, or a pair sharing one ceiling) or a quiet leader line where it does
-- not, then the value. A bar with no honest ceiling is a decoration competing with the figure
-- above it, which is why CheckVerdict hands out `meter` on some facts and not others.
-- 96 + 8 + 94 + 8 + 90 = 296 = the content width at DG.WIDTH.
DG.FACT_ROWS = 4
DG.FACT_ROW_H = 19
DG.FACT_LABEL_W = 96
DG.FACT_VALUE_W = 90
DG.FACT_METER_W = DG.WIDTH - 2 * Theme.pad.m - DG.FACT_LABEL_W - DG.FACT_VALUE_W - 2 * Theme.pad.s
DG.FACT_METER_H = 4
DG.FACTS_H = Theme.pad.s + DG.FACT_ROWS * DG.FACT_ROW_H -- 8 + 76 = 84

-- Task 2 restyle: no longer tied to DG.GRID_ROW_H (20) -- the kit gives the toggle its own
-- height (22), so it needs its own field now that the two numbers differ.
DG.TOGGLE_H = 22
DG.TOGGLE_BLOCK_H = Theme.pad.xs + DG.TOGGLE_H -- 26

-- The full transcript, behind the toggle. It REPLACES the four facts rather than stacking
-- under them: four of these ten rows ARE those facts, and reserving 84 + 188 at once is what
-- made the toggle refuse to open in the docked AH drawer (~565px, no resize handle) and print
-- "Enlarge the window" at a window that cannot be enlarged.
-- 8 + 10 * 18 = 188
DG.GRID_H = Theme.pad.s + DG.GRID_ROWS * DG.GRID_ROW_H

-- bottom margin + cancel + gap + primary + gap-to-status, measured up from the dialog's own
-- bottom edge. The panel UI/SniperInspector.lua lays out has a taller footer, the quantity
-- stepper over BUY: it sets d.footerH, which every anchor below prefers.
-- 12 + 32 + 4 + 22 + 8 = 78
DG.CONTROLS_H = Theme.pad.m + DG.PRIMARY_H + Theme.pad.xs + DG.CANCEL_H + Theme.pad.s
-- Construction-time defaults, before any verdict is known: the TALLEST shape, a purchase with
-- the quantity block in. layoutDialogBlocks writes d.fixedHeightClosed/d.fixedHeightOpen per
-- verdict from the blocks actually shown, and applyDetailsState prefers those when they exist
-- -- so the fit guard measures the window the player is looking at, not a worst case.
-- 52 + 124 + 50 + 84 + 26 + 32 + 78 = 446
DG.FIXED_HEIGHT_CLOSED = DG.HEADER_H + DG.HERO_H + DG.QTY_BLOCK_H + DG.FACTS_H
  + DG.TOGGLE_BLOCK_H + DG.STATUS_H + DG.CONTROLS_H
-- 446 - 84 + 188 = 550, and a refusal (no quantity block) is 500 -- both inside the docked
-- drawer's own ceiling, which the old 548-closed/728-open pair never was.
DG.FIXED_HEIGHT_OPEN = DG.FIXED_HEIGHT_CLOSED - DG.FACTS_H + DG.GRID_H

-- The diagnostic is evidence, not a purchase surface, and (fix round N) is now hidden unless
-- the player has turned on GC.db.settings.sniper.debug -- it is a bug-report transcript, not
-- something a player one click from spending gold needs to see by default. Its height still
-- follows the rendered text when it IS shown, so every ordered reason remains visible at the
-- player's current font scale; when it is not shown it contributes nothing, and `status`
-- anchors directly below wherever the (open or closed) evidence grid ends instead. The buttons
-- and requote banner stay bottom-anchored; changing baseHeight moves that whole block together.
--
-- F4 (whole-branch review): in the old centered modal, dialog:SetHeight below actually grew
-- the dialog to fit whatever status ended up flowing to, so a top-flowed status could never
-- collide with the bottom-anchored banner/buttons -- the dialog just got taller around it. In
-- the check drawer that SetHeight is an anchor-overridden no-op (createDialog's own drawer-
-- anchor comment): nothing grows anymore, so a status positioned by flowing down from the
-- (open or closed) evidence grid could run into the fixed bottom block instead. The DEFAULT
-- (debug off) branch below now anchors `status` bottom-up, pinned clear of the banner slot,
-- for exactly this reason. The debug-ON branch keeps flowing status directly under the
-- (dynamically measured) diagnostic text unchanged -- that exact anchor is pinned by
-- sniper_purchase_wiring_spec's "sizes, banners, and shrinks..." test (statusAnchors[1]), a
-- protected spec this task may not modify; debug is a developer-only view, already denser
-- than the default one (see the accepted evidence-rows-9-10-under-banner ruling), so the
-- default path every real player sees is the one this fix actually needs to cover.
local function resizeDialogDiagnostics()
  -- One number since check panel v3 (layoutBlocks writes it): the blocks above this point come
  -- and go with the verdict, so there is no longer a fixed open/closed pair to pick between.
  -- The pair is still read as a fallback for the hand-built fakeDialogs in the verdict specs,
  -- which never run layoutBlocks.
  local evidenceBottom = dialog.evidenceTop
    or (dialog.detailsOpen and dialog.evidenceTopOpen or dialog.evidenceTopClosed)
  dialog.mvNote:ClearAllPoints()
  dialog.mvNote:SetPoint("TOPLEFT", Theme.pad.m, evidenceBottom)
  dialog.mvNote:SetPoint("RIGHT", -Theme.pad.m, 0)

  local diagnostic = dialog.diagnosticText
  diagnostic:ClearAllPoints()
  diagnostic:SetPoint("TOPLEFT", Theme.pad.m, evidenceBottom)
  diagnostic:SetPoint("RIGHT", -Theme.pad.m, 0)

  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  local debugOn = (cfg and cfg.debug) and true or false
  local height, gap = 0, 0
  dialog.status:ClearAllPoints() -- idempotent: every call below re-sets both points fresh
  if debugOn then
    diagnostic:Show()
    local measured = type(diagnostic.GetStringHeight) == "function" and diagnostic:GetStringHeight() or nil
    if type(measured) ~= "number" or measured <= 0 then measured = dialog.diagnosticMinimumHeight end
    height = math.max(dialog.diagnosticMinimumHeight, math.ceil(measured))
    gap = dialog.diagnosticGaps
    diagnostic:SetHeight(height)
    dialog.status:SetPoint("TOPLEFT", diagnostic, "BOTTOMLEFT", 0, -Theme.pad.xs)
    dialog.status:SetPoint("RIGHT", -Theme.pad.m, 0)
  else
    diagnostic:Hide()
    -- Bottom-up, not top-flowed: the status line sits directly on the button block (DG.CONTROLS_H
    -- up from the drawer's bottom, its own top padding included), the way the mockup reads
    -- "price confirmed" right above BUY. The fixed banner slot (LIM.REQUOTE_BANNER_HEIGHT) is
    -- reserved ABOVE the status (see the banner's anchors in createDialog), so the two never
    -- overlap regardless of how much room the evidence grid above actually used.
    local footerH = dialog.footerH or DG.CONTROLS_H
    dialog.status:SetPoint("BOTTOMLEFT", Theme.pad.m, footerH)
    dialog.status:SetPoint("BOTTOMRIGHT", -Theme.pad.m, footerH)
  end
  dialog.diagnosticHeight = height

  dialog.baseHeight = dialog.fixedHeight + gap + height
  local bannerVisible = dialog.banner and dialog.banner:IsShown()
  dialog:SetHeight(dialog.baseHeight + (bannerVisible and LIM.REQUOTE_BANNER_HEIGHT or 0))
end

-- Draws what Core/CheckVerdict.lua decided (check panel v3). Named drawVerdict, not
-- stampVerdict: that name is already taken by the row-level recorder forward-declared far
-- above, and shadowing it left the recorder permanently nil. Nothing here decides anything:
-- the tone, the UNIT of the headline figure, which four facts back it, whether there is
-- anything left to act on and whether the board's tier needs reconciling are all settled
-- before this runs -- see that file's header for why the split exists at all.
--
-- Every write is guarded on the field existing: two protected specs stamp a hand-built
-- fakeDialog that carries only the handful of widgets they assert on, and a purchase must
-- never fail because a cosmetic slot is missing.
local function drawVerdict(deal, decision, market)
  local CV = GC.CheckVerdict
  -- `forever` routes a WoW: Forever row (Core/ForeverDeals.lua) to its own tone and caption;
  -- `route` is where the flip sells (GC.Sniper._CheckRoute) and `sold` how often it sold this
  -- week (the payload's F facts), which only a realm lot shows; `group` the alert group a cap
  -- came from, named when the player follows it.
  local realm = deal.isCommodity == false
  local verdict = CV.Build(decision, market, { tier = deal.tier, forever = deal.forever, refSource = deal.refSource,
    soldPerDay = deal.soldPerDay,
    route = GC.Sniper._CheckRoute(deal.itemID, decision), realm = realm,
    sold = realm and GC.Data.FlipFacts and GC.Data.FlipFacts(deal.itemID) or nil, group = deal.capGroup })
  local tone = verdict.tone
  local accent = Theme.color.green
  if tone == "refuse" then accent = Theme.color.red
  elseif tone == "adjust" or tone == "unverified" or tone == "cap" or tone == "gold"
      or tone == "market" or tone == "gearflip" then
    accent = Theme.color.gold
  end

  if dialog.setHeroTone then dialog.setHeroTone(accent) end
  if dialog.verdictLabel then
    dialog.verdictLabel:SetText(verdict.group or GC.L[CV.TONE_WORD[tone] or ""])
    dialog.verdictLabel:SetTextColor(accent[1], accent[2], accent[3])
  end

  -- THE FIGURE. It changes unit rather than going blank: a refusal about the VALUE has no
  -- honest number at all, and printing "-" in a 28px slot reads as a value that failed to
  -- load rather than as a refusal to invent one.
  -- Each branch formats its OWN caption rather than collecting args for a shared
  -- `caption:format(unpack(args))`: `unpack` is a global in the game's Lua 5.1 and gone in the
  -- 5.4+ that runs the specs, so that spelling passes here and errors on the buy path.
  local hero, quantity = verdict.hero, decision.quantity or 0
  local figure, figureColor, caption
  if hero.kind == "gold" then
    local up = hero.copper >= 0
    figure = (up and "+" or "") .. displayDecisionAmount(hero.copper)
    figureColor = up and Theme.color.green or Theme.color.red
    caption = (GC.L[CV.HERO_CAPTION[up and "gold_up" or "gold_down"]]):format(quantity)
  elseif hero.kind == "reference" then
    -- Sniper phase 2's own figure: what this lot would clear against the region reference,
    -- with a caption that takes no arguments -- there is no quantity to name, an item auction
    -- being one atomic lot.
    local up = hero.copper >= 0
    figure = (up and "+" or "") .. displayDecisionAmount(hero.copper)
    figureColor = up and Theme.color.green or Theme.color.red
    caption = GC.L[CV.HERO_CAPTION.reference]
  elseif hero.kind == "forever" then
    -- WoW: Forever: what the buy makes, captioned by what it is measured against -- the
    -- vendor's exact price, or the scan's AH value and an unknown resale speed.
    -- A refused one keeps its figure, dim and uncaptioned: the reason line says why. So does one
    -- the live book priced under the AH value (hero.liveExit, Core/CheckVerdict.lua).
    local up = hero.copper >= 0
    figure = (up and "+" or "") .. displayDecisionAmount(hero.copper)
    figureColor = hero.refused and Theme.color.fgDim or up and Theme.color.green or Theme.color.red
    local key = hero.forever == "gearflip" and "gearflip" or hero.forever ~= "market" and "vendor"
      or hero.refSource == "sold" and "market_sold" or hero.refSource == "crowd" and "market_crowd" or "market"
    -- A row measured against a followed group's usual price has no AH value to name either.
    caption = (hero.refused or hero.liveExit or hero.refSource == "group") and ""
      or (GC.L[CV.HERO_CAPTION[key]]):format(displayDecisionAmount(hero.ref),
        GC.Sniper._PerDayText(hero.soldPerDay) or "-")
  elseif hero.kind == "days" then
    figure = (GC.L["%d days"]):format(hero.days)
    figureColor = Theme.color.gold
    caption = (GC.L[CV.HERO_CAPTION.days]):format(quantity,
      GC.Util.FormatCount(GC.SniperDecision.CapPerDay(market)) or "-", displayDecisionAmount(decision.entryTotal))
  elseif hero.kind == "units" then
    figure = hero.quantity == 1 and GC.L["1 unit"] or (GC.L["%d units"]):format(hero.quantity)
    figureColor = Theme.color.gold
    caption = GC.L[CV.HERO_CAPTION.units]
  elseif hero.kind == "cap" then
    -- Live price caps: what one unit costs, unsigned -- a price, not a gain -- under the price
    -- the player set.
    figure = displayDecisionAmount(hero.copper)
    figureColor = Theme.color.gold
    caption = (GC.L[CV.HERO_CAPTION[hero.group and "cap_group" or "cap"]]):format(displayDecisionAmount(hero.cap))
  elseif hero.kind == "needs" then
    -- A buy only the wallet limit refused: the gold the character must hold for it, unsigned --
    -- a sum to have, not a gain -- rounded up (GC.Util.FormatGoldCeil), the same figure the
    -- board's cell prints. The caption says both that and what the buy costs.
    figure = GC.Util.FormatGoldCeil(hero.copper)
    figureColor = Theme.color.gold
    -- The cost is a price, formatted as the "You would pay" fact under it is; only the gold to
    -- hold rounds up.
    caption = (GC.L[CV.HERO_CAPTION.needs]):format(displayDecisionAmount(hero.cost),
      math.floor((hero.share or 0) * 100 + 0.5), GC.Util.FormatGoldCeil(hero.copper))
  else
    caption = GC.L[CV.HERO_CAPTION.unpriceable]
  end

  if dialog.verdictAmount then
    if figure then
      dialog.verdictAmount:SetText(figure)
      dialog.verdictAmount:SetTextColor(figureColor[1], figureColor[2], figureColor[3])
      dialog.verdictAmount:Show()
    else
      dialog.verdictAmount:Hide()
    end
  end
  -- The unpriceable case says so at the SAME weight the figures get, in words, because that is
  -- the answer -- not a missing one.
  if dialog.heroText then
    if figure then
      dialog.heroText:Hide()
    else
      dialog.heroText:SetText(GC.L["Can't price this"])
      dialog.heroText:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3])
      dialog.heroText:Show()
    end
  end
  if dialog.verdictAmountNote then
    dialog.verdictAmountNote:SetText(caption)
    dialog.verdictAmountNote:Show()
  end

  -- The sentence. On a refusal it is the reason the engine actually filed -- wrapped now, so
  -- it stops ending in the "…" the owner's screenshot caught.
  -- A realm lot goldcap.gg counted sales of says how often it sold (Core/ItemsBoard.lua's FlipText).
  local sentence = tone == "refuse" and GC.SniperDecision.ReasonText(verdict.reason)
    or verdict.sold and GC.ItemsBoard and GC.ItemsBoard.FlipText(verdict.sold)
    or GC.L[CV.TONE_SENTENCE[verdict.sentence or tone] or ""]
  dialog.verdictHead:SetText(sentence)
  if tone == "refuse" then
    dialog.verdictHead:SetTextColor(GC.Kit.Tokens.color.danger[1], GC.Kit.Tokens.color.danger[2], GC.Kit.Tokens.color.danger[3])
  else
    dialog.verdictHead:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3])
  end
  -- The old third copy of the same profit figure. Nothing shows it again.
  if dialog.verdictSub then dialog.verdictSub:Hide() end

  if dialog.reconcileText and verdict.reconcile then
    dialog.reconcileText:SetText(GC.L[CV.RECONCILE_TEXT.line])
  end

  -- THE FACTS. A meter only where CheckVerdict handed one out -- a bar drawn against a ceiling
  -- that does not exist is decoration competing with the figure above it.
  if dialog.factRows then
    for i = 1, #dialog.factRows do
      local slot, fact = dialog.factRows[i], verdict.facts[i]
      if not fact then
        slot.label:SetText("")
        slot.value:SetText("")
        slot.meter:Hide()
        slot.leader:Hide()
      else
        local color = Theme.color.fg
        if fact.tone == "bad" then color = Theme.color.red
        elseif fact.tone == "good" then color = Theme.color.green
        elseif fact.tone == "muted" then color = Theme.color.fgDim end

        -- Where a flip sells (Core/SellRoute.lua's FactText): words, not a figure.
        local worded = fact.id == "sellOn" or fact.id == "betterOn" or fact.id == "cheapRealms"
        local value
        if worded then
          value = GC.SellRoute.FactText(fact, 1)
        elseif fact.copper then
          -- A signed figure only where the sign is the point: "+184g" answers "and if it
          -- does clear?", while a signed "+622g" against what you PAY reads as a gain.
          local signed = fact.id == "ifItClears" or fact.id == "worstCaseBack"
          value = ((signed and fact.copper >= 0) and "+" or "") .. displayDecisionAmount(fact.copper)
        elseif fact.bps then
          value = ("%d%%"):format(math.floor(fact.bps / 100 + 0.5))
        elseif fact.id == "confidence" then
          value = GC.L[CV.CONFIDENCE_WORD[CV.ConfidenceBand(fact.count) or ""] or ""]
        else
          value = GC.Util.FormatCount(fact.count) or "-"
        end

        slot.label:SetText(GC.L[CV.FACT_LABEL[fact.id] or fact.id])
        -- A worded row takes the meter's room as well as the figure's column: a realm, a price and
        -- a pace do not fit 90px. Stepped down a form at a time until it fits, since a cut word is
        -- never drawn. The rows are reused, so every row sets its width.
        slot.value:SetWidth(worded and (DG.FACT_METER_W + Theme.pad.s + DG.FACT_VALUE_W) or DG.FACT_VALUE_W)
        slot.value:SetText(value)
        local form = 1
        while worded and slot.value.IsTruncated and slot.value:IsTruncated() do
          form = form + 1
          local shorter = GC.SellRoute.FactText(fact, form)
          if not shorter then break end
          slot.value:SetText(shorter)
        end
        slot.value:SetTextColor(color[1], color[2], color[3])

        if fact.meter then
          slot.leader:Hide()
          slot.fill:SetWidth(math.max(1, math.floor(DG.FACT_METER_W * fact.meter.at + 0.5)))
          slot.fill:SetColorTexture(color[1], color[2], color[3], 0.8)
          local tickX = math.floor(DG.FACT_METER_W * fact.meter.gate + 0.5)
          slot.tick:ClearAllPoints()
          slot.tick:SetPoint("TOP", slot.meter, "TOPLEFT", tickX, 0)
          slot.tick:SetPoint("BOTTOM", slot.meter, "BOTTOMLEFT", tickX, 0)
          slot.meter:Show()
        else
          slot.meter:Hide()
          -- A worded row runs where the leader line would.
          if worded then slot.leader:Hide() else slot.leader:Show() end
        end
      end
    end
  end

  if dialog.ladderBlock and GC.SniperInspector then
    local kept = verdictFor(deal)
    GC.SniperInspector.Paint(dialog, { cv = verdict, decision = decision, deal = deal, market = market,
      figure = figure, figureColor = figureColor, caption = caption, sentence = sentence,
      levels = dialog.bookLevels or (kept and kept.levels),
      checkedAt = function() local v = verdictFor(deal) return v and v.at end,
      isPinned = function() return isPinned(deal.itemID) end,
      isHidden = function() return GC.Sniper._ItemHidden(deal.itemID) end,
      maxQty = function() return deal.isCommodity and GC.Sniper._QtyMax and GC.Sniper._QtyMax(deal) or nil end,
      raise = function() return GC.Sniper._MayRaise(dialog.row) end, board = decision.board })
  end
  if dialog.layoutBlocks then
    -- A realm lot of one item has no quantity to choose: "1 (whole lot)" was a row saying so.
    local candidate = type(decision.candidate) == "table" and decision.candidate or nil
    local single = realm and ((candidate and candidate.quantity) or deal.qty or 1) <= 1
    dialog.layoutBlocks({ reconcile = verdict.reconcile, actionable = verdict.actionable,
      details = verdict.details, qty = not single })
  end
  return verdict
end

-- The dialog is a projection of the immutable decision snapshot, not another pricing model.
-- The only raw market number is explicitly labelled as a reference; every buy-facing number
-- comes from SniperDecision's live-book calculation.
local function stampDialogFromDecision(deal, decision)
  if not dialog then return end
  local market = marketForDecision(deal.itemID)
  local quantity = decision.quantity or 0
  local entryTotal = decision.entryTotal
  local average = entryTotal and quantity > 0 and math.floor(entryTotal / quantity) or nil
  -- A WoW: Forever row has no market source of its own: its prices are the scan's, so its age is
  -- the scan's. Sold/day and sell-through stay "-": nothing in Forever measures them yet.
  local sourceAt = market.sourceAt
  if not sourceAt and deal.forever and GC.ForeverScan and GC.ForeverScan.Fold then
    local fold = GC.ForeverScan.Fold()
    sourceAt = fold and fold.at or nil
  end
  local sourceAge = sourceAt and math.max(0, time() - sourceAt) or nil
  -- The headline names the first reason that actually REFUSED, skipping the informational ones
  -- SniperDecision marks. `demand_limit` is added as a note whenever the chosen quantity is
  -- below the player's maximum, which is ordinary, and it sorts ahead of the gate that really
  -- refused -- so reasons[1] showed "demand_limit" while stress_profit_below_buffer, the actual
  -- answer, sat further down the list. The full ordered list below is unchanged.
  local firstReason
  for _, reason in ipairs(decision.reasons or {}) do
    if not (decision.informational and decision.informational[reason]) then
      firstReason = reason
      break
    end
  end
  firstReason = firstReason or (decision.reasons and decision.reasons[1]) or "live_verification_required"
  -- Written before drawVerdict, whose layoutBlocks sizes the transcript off this row: it wraps
  -- (createDialog), and a sentence stamped after the layout was measured at the old one's size.
  -- A cap decision carries no reasons -- nothing refused it -- and the fallback token read "Needs
  -- a live price check" over a Buy the live check had just armed (in game 2026-09-23).
  --
  -- A Forever decision that passed (GC.Sniper._DecideCeiling/_DecideCeilingLot) carries its
  -- `ceiling` and no reasons either; the line says which kind of deal it is and what it makes.
  -- A Forever refusal carries its reason, and reads it like any other. The line names the AH
  -- value or vendor price (`refUnit`), not the resale the live book holds a market buy to.
  local foreverPass = decision.ceiling ~= nil and #(decision.reasons or {}) == 0
  -- A followed group's cap is that group's deal price, which the player never typed: its own
  -- sentence (GC.Sniper._CapNote), never "the price you set".
  dialog.reasonText:SetText(decision.cap
    and (decision.followed and GC.Sniper._CapNote(deal)
      or GC.L["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."])
    or foreverPass and (deal.refSource == "group" and GC.Sniper._GroupNote(deal)
      or GC.Sniper._ForeverNote(decision.forever, decision.ceiling,
        decision.refUnit or decision.exitUnit, decision.stressProfit))
    or GC.SniperDecision.ReasonText(firstReason))

  -- The verdict block is drawn by drawVerdict (above), off Core/CheckVerdict.lua. The item's
  -- own name is not repeated here -- the header carries it, and "Buy 3 × Argentleaf for 453g"
  -- said the same thing the primary button says two inches below it.
  drawVerdict(deal, decision, market)

  local publicStatus = decision.status or "WATCH"
  local computedStatus = decision.computedStatus or publicStatus
  local diagnosticReasons = table.concat(decision.reasons or {}, ", ")
  if GC.BuyOverLimit and GC.BuyOverLimit.Shown(decision) then
    -- Past the player's own limits ("Buy anyway"): their call, not a verdict.
    dialog.decisionStatusText:SetText(GC.L["YOUR CALL"])
  elseif decision.cap then
    -- The player's own price decided this, not the market engine: a realm lot is carried as
    -- WATCH plus a candidate (the shape onDialogPrimaryClick buys a lot on) and a commodity as
    -- SAFE, and neither word says why the Buy is offered. The board's chip says YOUR PRICE.
    dialog.decisionStatusText:SetText(decision.followed and GC.L["GROUP"] or GC.L["YOUR PRICE"])
  elseif foreverPass then
    dialog.decisionStatusText:SetText(GC.Sniper._ForeverLabel(decision.forever))
  elseif decision.computedStatus == "SAFE" and publicStatus == "WATCH" then
    dialog.decisionStatusText:SetText(GC.L["WATCH (computed SAFE)"])
  else
    dialog.decisionStatusText:SetText(publicStatus)
  end
  -- The item ID leads the line because this diagnostic is the only place it survives: the
  -- header shows "item <id>" for exactly as long as Item:ContinueOnItemLoad takes to replace
  -- it with the localized name, and a name is not an identity -- tiered reagents share one
  -- name across several IDs. Without this, a shadow observation transcribed from the dialog
  -- cannot be attributed to an item afterwards.
  dialog.diagnosticText:SetText((GC.L["item=%d computed=%s public=%s buyable=%s reasons=%s"]):format(
    deal.itemID, computedStatus, publicStatus, decision.buyable and "yes" or "no",
    diagnosticReasons ~= "" and diagnosticReasons or "none"))
  resizeDialogDiagnostics()
  dialog.stampedUnit = average
  dialog.stampedTotal = entryTotal
  if dialog.qtyBox and quantity > 0 then dialog.qtyBox.editBox:SetText(tostring(quantity)) end
  dialog.unitPriceText:SetText(displayDecisionAmount(average))
  dialog.totalCostText:SetText(displayDecisionAmount(entryTotal))
  dialog.exitUnitText:SetText(displayDecisionAmount(decision.exitUnit))
  dialog.profitText:SetText(displayDecisionAmount(decision.stressProfit))
  dialog.mvText:SetText(displayDecisionAmount(market.marketValue))
  -- Formatted, not printed raw. These three cells were showing "856146.0", "95.4%" and
  -- "3384s" in a 64px column: a trailing .0 on a figure whose last five digits carry no
  -- decision, a tenth of a percent nobody acts on, and an age in seconds. See
  -- GC.Util.FormatCount / FormatElapsed for why each rounds the way it does.
  -- Sold a day as the demand cap read it (GC.SniperDecision.CapPerDay).
  dialog.soldText:SetText(GC.Util.FormatCount(GC.SniperDecision.CapPerDay(market)) or "-")
  dialog.sellThroughText:SetText(market.sellThroughBps
    and ("%d%%"):format(math.floor(market.sellThroughBps / 100 + 0.5)) or "-")
  dialog.sourceAgeText:SetText(sourceAge and GC.Util.FormatElapsed(sourceAge) or "-")
  if decision.status == "SAFE" then
    dialog.profitText:SetTextColor(GC.Kit.Tokens.color.safe[1], GC.Kit.Tokens.color.safe[2], GC.Kit.Tokens.color.safe[3])
  else
    dialog.profitText:SetTextColor(GC.Kit.Tokens.color.danger[1], GC.Kit.Tokens.color.danger[2], GC.Kit.Tokens.color.danger[3])
  end
  dialog.mvNote:Hide()
  if refreshQtyRow then refreshQtyRow() end
end

local function copyReasons(reasons)
  local copy = {}
  for i = 1, #(reasons or {}) do copy[i] = reasons[i] end
  return copy
end

local function purchaseFacts(deal, quote)
  local decision = quote and quote.decision
  if not decision or quote.itemID ~= deal.itemID
      or type(quote.total) ~= "number" or quote.total <= 0 then
    return nil
  end
  local market = quote.market or {}
  -- Live price caps: a buy on the player's own price, realm lot or commodity. What it cost is
  -- exact -- the buyout PlaceBid paid, the quote a commodity Confirm paid -- and it is recorded
  -- wherever a sniper buy is: the session, the ledger, the acquisition batch the Sell tab's
  -- cost basis comes from. What it never had is the engine's decision evidence: no stress exit,
  -- no region reference, no decision version. None is invented. `cap` stands in its place, and
  -- each store takes what it honestly can: the ledger row goes up with no evidence group at all
  -- (GC.Ledger.RecordSniperBuy), the acquisition batch has no resale target, and the old flip
  -- queue, which cannot hold a buy without one, records nothing. It claims no profit either.
  --
  -- A WoW: Forever buy (a decision carrying its `ceiling`) has no engine evidence either, so it
  -- is recorded in the same evidence-free shape (`cap = true` is the stores' "no decision
  -- evidence" flag), with the profit its own decision worked out.
  if decision.cap or decision.ceiling then
    local candidate = type(decision.candidate) == "table" and decision.candidate or nil
    local quantity
    if candidate then
      quantity = (type(candidate.quantity) == "number" and candidate.quantity >= 1)
        and math.floor(candidate.quantity) or 1
    elseif decision.status == "SAFE" and decision.buyable and quote.quantity == decision.quantity then
      quantity = quote.quantity
    else
      return nil
    end
    return {
      itemID = deal.itemID,
      quantity = quantity,
      total = quote.total,
      unitDisplay = math.floor(quote.total / quantity),
      cap = true,
      expectedProfit = decision.ceiling and math.max(0, decision.stressProfit or 0) or 0,
    }
  end
  -- Sniper phase 2: a realm lot has no SAFE decision to anchor a cost basis to -- it is bought
  -- on a candidate, one named auction at one named price -- but a purchase is a purchase and
  -- gold that left the player's bags has to be recorded. `unverified` is the fact that carries
  -- what was NOT known: the price was checked against the region reference, the sale speed was
  -- never measured. It rides onto the ledger row so the site can tell the two apart later.
  local candidate = (decision.status == "WATCH" and type(decision.candidate) == "table")
    and decision.candidate or nil
  if candidate then
    local reference = decision.reference
    if type(reference) ~= "number" or reference ~= reference or reference <= 0 then return nil end
    local quantity = (type(candidate.quantity) == "number" and candidate.quantity >= 1)
      and math.floor(candidate.quantity) or 1
    return {
      itemID = deal.itemID,
      quantity = quantity,
      total = quote.total,
      unitDisplay = math.floor(quote.total / quantity),
      decisionVersion = decision.version,
      decisionStatus = decision.status,
      decisionReasons = copyReasons(decision.reasons),
      unverified = true,
      -- The region reference is the only price anything measured for this item, so it is also
      -- the honest posting target: GC.Data.RecordFlip stores it as the flip's targetUnit and
      -- the Sell tab prices against it.
      stressUnit = math.floor(reference),
      expectedProfit = math.max(0, math.floor(decision.estProfit or 0)),
      recommendedQuantity = quantity,
      -- A realm item carries no verification block, so there is no source timestamp behind it.
      -- 0 rather than nil: the ledger's own validator takes a non-negative integer, and "no
      -- fact" is the truth here rather than a missing field.
      sourceAt = market.sourceAt or 0,
    }
  end
  if decision.status ~= "SAFE" or not decision.buyable
      or quote.quantity ~= decision.quantity then
    return nil
  end
  return {
    itemID = deal.itemID,
    quantity = quote.quantity,
    total = quote.total,
    unitDisplay = math.floor(quote.total / quote.quantity),
    decisionVersion = decision.version,
    decisionStatus = decision.status,
    decisionReasons = copyReasons(decision.reasons),
    stressUnit = decision.exitUnit,
    expectedProfit = decision.stressProfit,
    recommendedQuantity = decision.quantity,
    sourceAt = market.sourceAt,
  }
end

-- A confirmed commodity attempt can outlive the AH UI. This item-keyed, non-interactive
-- status keeps uncertain detached terminals visible to diagnostics/chat without pinning or
-- mutating a pooled row that may now belong to another Check.
local detachedCommodityStatus = {}
GC.Sniper.detachedCommodityStatus = detachedCommodityStatus

-- A confirmed attempt whose ownership _ReleaseStrandedConfirmed has already given up, kept
-- itemID -> { pending, at } for one last chance to be recorded. Confirm had reached Blizzard,
-- so the gold may well have left the player's bags; before this, a success that arrived after
-- the release was written down NOWHERE -- the sniper had let go, and Core/PurchaseCapture.lua
-- had stood down at the Start precisely because the sniper owned the attempt. A table field
-- rather than a file local: this chunk sits near Lua's 200-local ceiling (see the addon's engineering notes).
GC.Sniper._strandedConfirmed = {}

-- The one released attempt still inside its window, or nil. Commodity terminal events carry no
-- attempt identifier at all, so with two records in hand attribution would be a guess: fail
-- closed and record neither. Ten minutes is far past any real round trip, and expiry is checked
-- here rather than on a timer so a dead session cannot leave a record alive forever.
local function takeStrandedConfirmed()
  local records = GC.Sniper._strandedConfirmed
  local now = GetTime()
  local found, foundID, count = nil, nil, 0
  for itemID, record in pairs(records) do
    if now - (record.at or 0) > 600 then
      records[itemID] = nil
    else
      found, foundID, count = record.pending, itemID, count + 1
    end
  end
  if count ~= 1 then return nil end
  records[foundID] = nil
  return found
end

-- Whether any record above is still inside its window. The BUY tab asks before it books a late
-- success of its own (UI/BuyFrame.lua's mayOwnTerminal): a stranded confirm on both sides makes
-- the event nobody's to take. Read-only, so asking never consumes; and a field on GC.Sniper, not a
-- file local, for the same ceiling reason as the table itself.
--
-- A confirmed attempt that has let go of the shared purchase slot counts too. Esc on a dialog at
-- "confirming" drains the attempt into a confirmed tombstone and releases the slot; a confirmed
-- attempt still in flight holds the slot, but is listed all the same so the answer does not
-- depend on which of the two the release happens to reach first. Either way its success is still
-- owed to THIS window. Left out, a stranded BUY record took that success (the slot was free, a
-- record was live), booked it as a BUY purchase, and the confirmed tombstone -- which is never
-- retired on a timer -- refused every later commodity Buy with "waiting for previous commodity
-- purchase to settle" until /reload.
function GC.Sniper.HasStrandedConfirmed()
  if GC.Sniper._ConfirmedOwed() then return true end
  local now = GetTime()
  for _, record in pairs(GC.Sniper._strandedConfirmed) do
    if now - (record.at or 0) <= 600 then return true end
  end
  return false
end

local function consumePurchasedDeal(deal, boughtQty)
  -- `deal` may be the purchase's own copy of the board entry (the realm path copies it at the
  -- click, so a bid that never lands cannot rewrite the price the board is showing), which is
  -- why identity alone is no longer proof of which entry was bought.
  if deals[deal.itemID] == deal or (deal.boardDeal and deals[deal.itemID] == deal.boardDeal) then
    deals[deal.itemID] = nil
  end
  -- The key poll's own copy of the realm board (see its onRows) survives a completed pass, so
  -- a bought realm lot has to be taken out of it too or the next pass puts it straight back.
  if GC.Sniper._realmDeals then GC.Sniper._realmDeals[deal.itemID] = nil end
  -- A full-scan buy resolves against the LIVE deal finishRequery swapped in, not the original
  -- stale scan entry. Drop that consumed listing so it cannot reappear on the next refresh.
  for i = #scanDeals, 1, -1 do
    if scanDeals[i].itemID == deal.itemID then table.remove(scanDeals, i) end
  end
  -- WoW: Forever: the bought lead leaves the board until the next scan (GC.ForeverDeals.Drop),
  -- unless the buy took less than the row found: an Items row's buy is one lot (PlaceBid) and a
  -- commodity buy stops at the wallet's share, and dropping the row hid the rest until the next
  -- scan (review 2026-11-06: 18 Items rows held 159 lots, the first buys 18 of them). It stays
  -- with what is left (GC.ForeverDeals.Bought, which keeps that count through the board's
  -- rebuilds); it is `stale`, so its next click Checks the live book: an empty book takes it off
  -- ("listing gone"), one with nothing left under the ceiling sends it to Hidden.
  if GC.ForeverDeals and GC.ForeverDeals.Drop then
    local board = deal.boardDeal or deal
    if board.forever and type(boughtQty) == "number" and GC.ForeverDeals.Bought then
      GC.ForeverDeals.Bought(deal.itemID, boughtQty, board)
    else
      GC.ForeverDeals.Drop(deal.itemID, board)
    end
  end
end

local function recordPurchaseFacts(deal, purchase)
  local session = GC.Sniper.session
  session.buys = session.buys + 1
  session.spent = session.spent + purchase.total
  session.estProfit = session.estProfit + purchase.expectedProfit
  -- What the buy makes at the AH value, for a market buy; anything else counts its own profit.
  local board = deal.boardDeal or deal
  local target = board.forever == "market" and board.refSource ~= "group" and GC.DealCard
    and GC.DealCard.AtPrice(purchase.quantity, purchase.total, board.refUnit, board.depositUnit) or nil
  local makes = (target and target > purchase.expectedProfit) and target or purchase.expectedProfit
  session.targetProfit = (session.targetProfit or 0) + makes
  if GC.SessionStats then GC.SessionStats.Note(session, deal, purchase.total, purchase.quantity, makes) end
  local now = time()
  -- `purchase` is the one immutable final-quote object shared by both stores.
  local context = GC.Ledger.Context()
  local ledgerEntry = GC.Ledger.RecordSniperBuy(deal, purchase, context, now)
  GC.Data.RecordFlip(deal, purchase, now)
  if GC.Acquisitions and GC.Acquisitions.RecordGoldCap then
    GC.Acquisitions.RecordGoldCap(deal, purchase, context, now, ledgerEntry and ledgerEntry.key or nil)
  end
  -- Delivered by mail: BUY and the craft queue count it as held from now on (retail only).
  if GC.MailStock then GC.MailStock.Bought(context and context.char, deal.itemID, purchase.quantity) end
  -- WoW: Forever's gear flips (Core/ForeverGearFlips.lua): held from now on too, and a piece bought
  -- from a gear flip row is recorded with the price its Check named and its hold, on this character.
  -- `deal` is the bid's own copy of the row (GC.Sniper._LotPurchaseDeal), which carries both.
  if GC.ForeverGearFlips then GC.ForeverGearFlips.Bought(context, deal, purchase.quantity, now) end
  updateSellTabLabel()
  consumePurchasedDeal(deal, purchase.quantity)
end

-- A success with no purchase facts (no price anyone can record) still sent `quantity` units of
-- the item to the mailbox: BUY and the craft queue count them as held from now on (retail only),
-- as recordPurchaseFacts does for a priced one. Nothing without a quantity. A field, not a local:
-- this chunk sits near Lua's 200-local ceiling.
function GC.Sniper._MailedUnpriced(itemID, quantity)
  if not GC.MailStock then return end
  local context = GC.Ledger.Context()
  GC.MailStock.Bought(context and context.char, itemID, quantity)
end

local function reportDetachedCommodity(pending, note)
  local deal = pending and pending.deal
  local itemID = (deal and deal.itemID) or (pending and pending.itemID)
  if not itemID then return end
  detachedCommodityStatus[itemID] = {
    token = pending.token,
    deal = deal,
    quote = pending.quote,
    note = note,
  }
  local text = (GC.L["%s: %s"]):format(GC.Sniper._ItemLabel(itemID), note)
  if frame then frame.status:SetText(text) end
  if GC.Print then GC.Print(text) end
end

local function settleDetachedConfirmed(pending, terminal)
  -- A confirmed purchase has answered, or been given up on: whatever window was held behind it
  -- gets its next step now (GC.Sniper._HandOffSettled), not at its own quote's expiry. Every
  -- caller has already let go of the attempt's slot.
  GC.Sniper._HandOffSettled()
  local deal = pending and pending.deal
  -- "after AH close" only for an attempt the auction house actually closed on (resetAllPurchases
  -- marks it), or when it is closed now. A purchase whose row the player took over -- Escape at
  -- "confirming", then the same row opened again -- settles here too, with the auction house open
  -- the whole time (fix round 1, minor 3).
  local closed = pending and pending.acrossClose or not ahOpen
  if terminal == "success" then
    local purchase = deal and purchaseFacts(deal, pending.quote)
    if purchase then
      recordPurchaseFacts(deal, purchase)
      reportDetachedCommodity(pending, (closed and GC.L["bought %d after AH close"]
        or GC.L["bought %d"]):format(purchase.quantity))
      return
    end
    local quote = pending and pending.quote
    if deal and quote and quote.itemID == deal.itemID then GC.Sniper._MailedUnpriced(deal.itemID, quote.quantity) end
    reportDetachedCommodity(pending, GC.L["purchase total unavailable. Check your mail"])
    return
  end
  if terminal == "unavailable" then
    reportDetachedCommodity(pending, GC.L["purchase total unavailable. Check your mail"])
  else
    reportDetachedCommodity(pending, closed and GC.L["confirmed commodity purchase failed after AH close"]
      or GC.L["commodity purchase failed"])
  end
end

local function confirmedAttemptOwnsRow(pending)
  local row = pending and pending.row
  local deal = pending and pending.deal
  return row and deal and row.purchaseStage == "confirming"
    and row.purchaseToken == pending.token
    and row.purchaseDeal == deal
    and row.deal == deal
    and row.quoteSnapshot == pending.quote
    and pending.itemID == deal.itemID
end

resolvePurchase = function(row, success, note, purchase, purchaseDeal)
  -- A row still "confirming" is resolved only by its confirmed purchase's own terminal event
  -- (nothing else may: abortRowPurchase, the quiet-zone release and the error path all leave a
  -- confirmed attempt alone), so this is that purchase settling -- and a window held behind it
  -- (the player closed this one with Escape and opened the next) gets its next step once the
  -- row is resolved (GC.Sniper._HandOffSettled).
  local settled = row.purchaseStage == "confirming"
  -- A confirmed commodity attempt can outlive its visible row across an AH close. Its deal is
  -- captured at the hardware Confirm click and must win over a row that was reset/repooled.
  local deal = purchaseDeal or row.purchaseDeal or row.deal
  if deal then
    activeItemID[deal.itemID] = nil
    if deal.isCommodity then
      if commodityPurchase and commodityPurchase.row == row then commodityPurchase = nil end
      -- Unconditional (not gated on the check above): some callers (the confirmed-failure and
      -- unavailable branches in GC.Sniper.OnCommodityPurchase*) already nil commodityPurchase
      -- themselves before calling in here, so this attempt's own claim would otherwise survive
      -- past its terminal event. Release() is a no-op unless "sniper" is still the owner, so
      -- calling it here for every commodity resolution is always safe.
      -- ...unless a drain holds it for a Start cancelled before its answer came (load-bearing
      -- round, I-1): abortRowPurchase drains, then resolves here, and releasing it anyway gave the
      -- slot back at once -- the late quote then lit the BUY tab's CONFIRM. GC.Sniper._EndDrainHold
      -- ends that hold.
      if GC.PurchaseSlot and not (commodityDraining and commodityDraining.holdsSlot) then
        GC.PurchaseSlot.Release("sniper")
      end
    elseif deal.auctionID then
      pendingAuction[deal.auctionID] = nil
    end
    if success and GC.Caps and GC.Caps.For(deal.itemID) then
      -- Final review S3: a buy at the player's price is clamped (Max units per buy, the wallet
      -- limit) and takes its row off the board, while the rest of the wall -- or the next lot at
      -- the same price -- sits at the same floor with less behind it: news to neither ratchet. Both
      -- let go, so the next look reports it; the ring's memory stays, so it does not ring again.
      GC.Caps.Rearm(deal.itemID)
      GC.Sniper._capPoll:Rearm(deal.itemID)
    end
    if success then
      if not purchase and deal.isCommodity then
        -- There is no trustworthy cost basis without the final server quote. Keep the row
        -- frozen for mailbox inspection rather than inventing a total from a search result.
        row.purchaseStage = "frozen"
        row.purchaseDeal = nil
        row.decisionSnapshot = nil
        row.quoteSnapshot = nil
        row.armedLevels = nil
        row.armedItemID = nil
        -- `refreshRows()` only preserves pinned rows. Keep this unresolved server success
        -- visible (and its discovery deal excluded from a second attempt) until AH close or
        -- the player inspects the mailbox, rather than letting the pool repurpose it.
        activeItemID[deal.itemID] = true
        if dialog and dialog.row == row then
          dialog.primaryBtn:Disable()
          setDialogStatus(GC.L["purchase total unavailable. Check your mail"], 1, 0.3, 0.3)
        end
        if frame then frame.status:SetText(GC.L["purchase total unavailable. Check your mail"]) end
        refreshRows()
        if settled then GC.Sniper._HandOffSettled() end
        return
      end
      if purchase then
        recordPurchaseFacts(deal, purchase)
      else
        -- A realm lot, bought at its buyout, that arrived with no purchase facts. An item auction
        -- has no server quote step at all -- PlaceBid pays exactly the price the dialog showed
        -- -- so there is nothing unknown to freeze the row over. A buy on the player's own price
        -- and an unverified realm buy both come with facts (OnPurchaseCompleted builds them off
        -- the candidate, purchaseFacts) and are recorded like any sniper buy in the branch
        -- above; only a lot whose facts could not be built lands here -- no candidate with a
        -- buyout, or a realm verdict with no reference to anchor a cost basis to -- and nothing
        -- trustworthy is left to record it from. What it must still do is stop the board
        -- advertising a listing that is now gone. One lot of the row: a realm lot's own copy.
        -- WoW: Forever's gear flips (Core/ForeverGearFlips.lua): the piece is held from now on all
        -- the same, and recorded from the bid's own copy of its row, which carries its price and hold --
        -- the rescan's "sniped (listing changed on rescan)" included, a buy taken as made.
        if GC.ForeverGearFlips then
          GC.ForeverGearFlips.Bought(GC.Ledger.Context(), deal, deal.qty or 1, time())
        end
        consumePurchasedDeal(deal, deal.boardDeal and deal.qty or nil)
      end
    end
  end

  row.purchaseStage = nil
  row.purchaseDeal = nil
  row.decisionSnapshot = nil
  row.quoteSnapshot = nil
  row.armedLevels = nil
  row.armedItemID = nil
  if dialog and dialog.row == row then
    dialog.row = nil
    dialog:Hide()
  end
  -- WoW: Forever: a buy from the list by the DEALS key, with the cursor at rest on its row: the row
  -- is let go, or it would show the bought deal until the cursor moved, and the cursor comes onto
  -- whatever deal is drawn there next.
  local fromList = GC.Sniper._listBid ~= nil and GC.Sniper._listBid.row == row
  local under = fromList and hoveredRow == row
  if fromList then GC.Sniper._listBid = nil end
  if under then clearHover() end
  if frame and note then frame.status:SetText(note) end
  refreshRows()
  if under and row.deal and row:IsShown() and row:IsMouseOver() then row:GetScript("OnEnter")(row) end
  -- The deal that came up in its place is asked for now, not on the mark's next tick: AUTO, let go by
  -- the same purchase, took the auction house's next turn in between (owner's recording, 2026-12-22).
  if fromList and GC.Sniper._TickOneClick then GC.Sniper._TickOneClick() end
  if settled then GC.Sniper._HandOffSettled() end
end

-- Cancel button / Esc / a Buy click on a different row all fund into this: reset every bit of
-- bookkeeping for `row`'s purchase without crediting the session. A plain
-- resolvePurchase(row, false, ...) alone would leave a "requerying" row's
-- awaitingRequery/awaitingKeyInfo/pendingRequerySend entry dangling (keyed by itemID) --
-- exactly the kind of leftover that let a late search-results event resolve against this row
-- again after it's been reused for an unrelated deal.
local function abortRowPurchase(row, note, retainLivePause)
  local deal = row.purchaseDeal or row.deal
  local pending = commodityPurchase
  local requeryAttempt
  if pending and pending.row == row and pending.confirmed then
    -- Confirm has already reached Blizzard. Esc/OnHide must not cancel, clear, or unpin that
    -- ownership; only a terminal event (or the retained close tombstone) may settle it.
    return
  end
  if deal then
    local attempt = awaitingRequery[deal.itemID]
    if attempt and attempt.row == row then
      requeryAttempt = attempt
      awaitingRequery[deal.itemID] = nil
      awaitingKeyInfo[deal.itemID] = nil
      pendingRequerySend[deal.itemID] = nil
      if attempt.sent then GC.Sniper._FenceDrain(deal.itemID, attempt) end
    else
      local wait = GC.Sniper._drainWaitRequery[deal.itemID]
      if wait and wait.row == row and wait.deal == deal then
        requeryAttempt = wait
        GC.Sniper._drainWaitRequery[deal.itemID] = nil
      end
      awaitingKeyInfo[deal.itemID] = nil
      pendingRequerySend[deal.itemID] = nil
    end
  end
  if pending and pending.row == row and not pending.cancelRequested then
    -- CancelCommoditiesPurchase is non-protected; Esc/OnHide must settle an opened server
    -- session too, otherwise a hidden dialog can leave a commodity transaction stranded.
    C_AuctionHouse.CancelCommoditiesPurchase()
    pending.cancelRequested = true
  end
  drainCommodityPurchase(row)
  resolvePurchase(row, false, note)
  if not retainLivePause then GC.Sniper._ResumePausedLiveRequery(requeryAttempt) end
end

-- Fix 3 (no flash-open-then-close): a listing that's already gone by the time the dialog would
-- show its numbers used to close the dialog within the same click that opened it -- worse with
-- the Task 8 pre-warm cache, where a stale-but-fresh-looking cache can resolve to nil the
-- instant openDialog consumes it. The only explanation landed in the tiny main-window status
-- line, which is nowhere near where the player's eye was. This clears the SAME purchase-pin
-- bookkeeping resolvePurchase's failure path clears (activeItemID, commodityPurchase/
-- pendingAuction) -- deliberately NOT crediting the session, same as resolvePurchase(row,
-- false, ...) never does -- but when the dialog IS showing THIS row, it leaves the dialog up
-- with an explanatory status instead of hiding it: primary button reads "Gone" and stays
-- disabled, Cancel is relabeled "Close", and dialog.row is cleared so the row itself is free to
-- be reused by the next refreshRows() while the dialog keeps talking about the deal that just
-- died. If the dialog is on some OTHER row (or isn't open at all), there is nothing to show --
-- today's silent bookkeeping-only cleanup is exactly right there.
--
-- Verified both of createDialog's own paths still work with dialog.row left nil afterward:
-- (1) OnHide (`d:SetScript("OnHide", ...)` below) reads `local row = dialog.row` and does
-- `if not row then return end` BEFORE calling abortRowPurchase -- so a hardware click on the
-- relabeled "Close" button (still just `dialog:Hide()`) triggers OnHide, which no-ops past that
-- guard instead of double-aborting a purchase that's already fully cleared. (2) onBuyClick's
-- reuse/steal-back checks are both `dialog.row == row` and `dialog and dialog.row` (truthy) --
-- with dialog.row nil neither fires, so a Buy click on ANY row (the same one or a different
-- one) falls straight through to openDialog(row, deal), the ordinary open path.
local function showGoneState(row, message)
  local deal = row.purchaseDeal or row.deal
  if deal then
    activeItemID[deal.itemID] = nil
    if deal.isCommodity then
      if commodityPurchase and commodityPurchase.row == row then commodityPurchase = nil end
    elseif deal.auctionID then
      pendingAuction[deal.auctionID] = nil
    end
  end
  row.purchaseStage = nil
  row.purchaseDeal = nil

  if dialog and dialog.row == row then
    dialog.row = nil
    dialog.primaryBtn:Disable()
    setPrimaryLabel(GC.L["Gone"])
    setDialogStatus(message, 1, 0.3, 0.3)
    dialog.cancelBtn:SetLabel(GC.L["Close"])
    -- Fix 2 x Fix 3 (review): the row just left its purchase stage, so the Quantity box/
    -- quick-fill must grey out too -- without this they'd keep whatever editable state the
    -- "ready" stage last painted, on a dialog whose deal is already dead.
    if refreshQtyRow then refreshQtyRow() end
    -- Nothing left on it for the DEALS key to press: its next press closes it (GC.Sniper._DeadEnd).
    GC.Sniper._MarkDeadEnd(nil)
  end
end

-- The dialog's armed `row` ("ready") no longer holds the quote it was armed on: the button offers
-- Refresh (stage "expired"), and its click is a Check -- a new decision from a new read, never a
-- purchase on the old one. `text` says why on the status line, in r/g/b. Fields, not locals:
-- this chunk sits near Lua's 200-local ceiling.
function GC.Sniper._ExpireArm(row, text, r, g, b)
  row.purchaseStage = "expired"
  dialog.primaryBtn:Enable()
  setPrimaryLabel(GC.L["Refresh"])
  setDialogStatus(text, r, g, b)
  if refreshQtyRow then refreshQtyRow() end -- Fix 2: "expired" is not "ready" -- box/quick-fill grey out until Refresh re-arms
end

-- Review M1, fix round 3: a commodity purchase this window has started and not confirmed -- the
-- "buying", "confirm" and "requote" stages -- holds the client's one purchase and the shared slot,
-- and nothing bounded it: a window left at Confirm kept it open while the claim stamped at Start
-- went stale after GC.PurchaseSlot.MAX_SECONDS, the BUY tab took the slot over and started a
-- purchase of its own, and the lit Confirm then confirmed a purchase the client no longer held for
-- this window. Two tabs each believed they owned one purchase.
--
-- The design is BUY's own (its armStall/retireStalled), chosen over re-stamping the claim for as
-- long as a dialog holds the purchase: with a stall on every started stage, a claim can only ever
-- go stale after the purchase it stood for has been handed back, so the slot's staleness rule --
-- the fail-safe for a claim somebody leaked -- can never hand over a purchase that is still live.
-- Re-stamping indefinitely would have made that fail-safe dead for this window, tied the claim to a
-- ticker and a visible drawer, and let one forgotten quote shut the BUY tab out for the session.
-- So: every started stage re-stamps the claim when it is entered and arms a timer well inside the
-- claim's life; a timer that finds its stage still current hands the purchase back (Cancel, which
-- is only ever ours to send here, because the slot is still ours) and offers Refresh -- a Check,
-- never the old quote. A confirmed attempt is not this timer's: it is owed its answer.
--
-- Returns false, with the attempt dropped (GC.Sniper._LostSlot), when the claim cannot be
-- re-stamped -- the slot is somebody else's -- so a caller never arms a wait for a purchase that is
-- no longer its own (fix round 4, n1). `pending.stallEnds` is when this wait runs out, for the
-- countdown (GC.Sniper._TickConfirmCountdown).
function GC.Sniper._ArmStall(pending, seconds)
  if GC.PurchaseSlot and not GC.PurchaseSlot.Claim("sniper") then
    GC.Sniper._LostSlot(pending.row, pending)
    return false
  end
  pending.stall = (pending.stall or 0) + 1
  pending.stallEnds = GetTime() + seconds
  pending.countdownShown = nil
  local stall = pending.stall
  if C_Timer and C_Timer.After then
    C_Timer.After(seconds, function() GC.Sniper._RetireStall(pending, stall) end)
  end
  return true
end

function GC.Sniper._RetireStall(pending, stall)
  -- Three guards, each pinned by a spec (fix round 4, m1): another attempt's timer never touches
  -- this one; a confirmed purchase is owed its answer and never cancelled; and a re-armed wait
  -- (a new quote) has its own timer, so this one is spent.
  if commodityPurchase ~= pending or pending.confirmed or pending.stall ~= stall then return end
  local row = pending.row
  -- And the Cancel only ever goes into a slot that is this window's (fix round 4, n1): otherwise
  -- the client's one purchase is somebody else's, and it would be theirs that went back.
  if GC.PurchaseSlot and GC.PurchaseSlot.Owner() ~= "sniper" then
    GC.Sniper._LostSlot(row, pending)
    return
  end
  -- A Start the server never answered is not a quote that expired (fix round 4, n3).
  local text = pending.priceReceived and GC.L["quote expired. Refresh to re-check the price"]
    or GC.L["no answer from the auction house"]
  if dialog and dialog.row == row then
    if not pending.cancelRequested then
      C_AuctionHouse.CancelCommoditiesPurchase()
      pending.cancelRequested = true
    end
    drainCommodityPurchase(row)
    row.purchaseDeal = nil
    row.quoteSnapshot = nil
    requoteArmToken = requoteArmToken + 1 -- a loud hold still counting belonged to this quote
    hideRequoteBanner()
    GC.Sniper._ExpireArm(row, text, 0.898, 0.283, 0.302)
    if frame then frame.status:SetText(text) end
  else
    -- No window shows it (its OnHide would already have aborted it): let the row go the way a
    -- Cancel does.
    abortRowPurchase(row, text)
  end
end

-- The seconds a quote has left, on the buy window's status line once LIM.CONFIRM_COUNTDOWN_SECONDS
-- remain, rewritten once a second by the auction house ticker (fix round 4, m2) -- as Blizzard's
-- own buy dialog shows them, so a Confirm aimed at the last second is not a surprise Refresh. Only
-- while Confirm can be clicked: a line that says why it cannot (not enough gold, a loud hold) stays.
function GC.Sniper._TickConfirmCountdown()
  -- A requote's countdown is on the Confirm button (below). Once the row has left "requote" -- the
  -- player clicked Confirm, and the button is dark on "confirming" -- the digit goes with it; every
  -- other way out of "requote" labels the button itself.
  if dialog and dialog.countdownOnButton
      and not (dialog.row and dialog.row.purchaseStage == "requote") then
    dialog.countdownOnButton = nil
    if dialog.row and dialog.row.purchaseStage == "confirming" then setPrimaryLabel(GC.L["Confirm"]) end
  end
  local pending = commodityPurchase
  local row = pending and pending.row
  if not (row and not pending.confirmed and pending.stallEnds and dialog and dialog.row == row
      and (row.purchaseStage == "confirm" or row.purchaseStage == "requote")
      and dialog.primaryBtn:IsEnabled()) then
    return
  end
  local left = math.ceil(pending.stallEnds - GetTime())
  if left < 1 or left > LIM.CONFIRM_COUNTDOWN_SECONDS or left == pending.countdownShown then return end
  -- A warn requote hides the banner, so its red "old -> new per unit" line is the only thing in the
  -- dialog that says the price moved: it is never written over (fix round 5, m2). Nor added to:
  -- that line is two lines of figures already, and at scale 1.3 the seconds after it wrapped to a
  -- third that rose into the Details toggle (final micro round). The seconds go on the full-width
  -- Confirm button instead, red like the rest of the requote, which has room for "Confirm (9)" at
  -- every scale.
  if row.purchaseStage == "requote" then
    pending.countdownShown = left
    dialog.countdownOnButton = true
    setPrimaryLabel(("%s (%d)"):format(GC.L["Confirm"], left), 1, 0.35, 0.35)
    return
  end
  pending.countdownShown = left
  setDialogStatus((GC.L["quote expires in %d s. Click Confirm to buy"]):format(left), 1, 0.82, 0)
end

-- The other half (review M1): Confirm finds the shared slot is not this window's. However it
-- happened, the client's one purchase is somebody else's now, so nothing may be confirmed -- and
-- nothing cancelled either: CancelCommoditiesPurchase would hand back THEIR purchase. The attempt
-- is dropped as bookkeeping only (no tombstone, whose Cancel on the next price update would reach
-- theirs just the same), and the window offers Refresh: a Check, which the gate then holds while
-- the other window's purchase is in flight.
function GC.Sniper._LostSlot(row, pending)
  if commodityPurchase == pending then commodityPurchase = nil end
  if not (dialog and dialog.row == row) then
    -- No window on it: the row goes back to the board, still without a Cancel.
    resolvePurchase(row, false, GC.L["another purchase took over: nothing was confirmed"])
    return
  end
  row.purchaseDeal = nil
  row.quoteSnapshot = nil
  hideRequoteBanner()
  GC.Sniper._ExpireArm(row, GC.L["another purchase took over: nothing was confirmed"], 1, 0.3, 0.3)
  if frame then frame.status:SetText(GC.L["another purchase took over: nothing was confirmed"]) end
end

-- Somebody else's Start has replaced the client's one commodity purchase (Core/Init.lua's
-- foreignQuote): Blizzard's own buy window, or another addon. A tombstone not confirmed waited on
-- a late quote that cannot be told from theirs now, and the Cancel it sent on every price update
-- is what sent their purchase back for the tombstone's whole 20 seconds (owner, 2026-10-23): it
-- goes, without one. A purchase of this window's not confirmed is gone from the server as well,
-- and is dropped the way a lost slot drops one, its slot let go. A confirmed one is left alone:
-- its answer comes ahead of anything of theirs, and it may have taken gold.
function GC.Sniper._OnForeignPurchase()
  local tombstone = commodityDraining
  if tombstone and not tombstone.confirmed then
    commodityDraining = nil
    GC.Sniper._EndDrainHold(tombstone)
  end
  local pending = commodityPurchase
  if pending and not pending.confirmed then
    GC.Sniper._LostSlot(pending.row, pending)
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("sniper") end
  end
end

-- Follow-up P1: a confirmed purchase has just settled -- succeeded, failed, answered unavailable,
-- or been given up on by the stranded release. Buy on the window in front of the player was
-- held behind it (dark, "waiting for previous commodity purchase to settle") and stayed dark until
-- its own quote expired, thirty seconds on, although the purchase settled within a second: the
-- owner called that a hang. The window gets its next step now. And that step is a Check, not Buy:
-- the window was armed before the purchase landed, and the gold that purchase took -- or, for the
-- same item, the units -- may be exactly what its decision counted on. That holds for a window the
-- player had not clicked yet too, so any armed window is handed Refresh, clicked or not. Nothing
-- is touched while another confirmed purchase is still owed, or on a window not armed: a Check in
-- flight decides afresh when it lands.
function GC.Sniper._HandOffSettled()
  if GC.Sniper._PurchaseOwed() then return end
  -- Fix round 2: the BUY tab's button waits over a confirm of this window's too (its
  -- owedElsewhere); it reads BUY again now rather than on its next repaint.
  if GC.Buy and GC.Buy.RefreshIfShown then GC.Buy.RefreshIfShown() end
  local row = dialog and dialog.row
  if not (row and row.purchaseStage == "ready") then return end
  -- The button named as it reads: the Refresh label, drawn upper-case (Theme.Button's
  -- SetUppercase is `text:upper()`), in the player's language (fix round 1, nit 2).
  GC.Sniper._ExpireArm(row, GC.L["previous commodity purchase settled. %s to re-check the price"]
    :format(GC.Util.Upper(GC.L["Refresh"])), 1, 0.82, 0)
end

-- Fix round 1 (minor 2): a window armed while a confirmed purchase is still owed its answer says
-- so from the moment it arms -- Buy dark, the waiting line on both status lines -- the same state
-- the Buy gate in onDialogPrimaryClick shows on a click. Armed lit and green instead ("price
-- confirmed -- click Buy to purchase"), it told the player "ready" twice -- at the arm and after
-- every quantity change -- over a Buy the click then refused. Returns true when it held the
-- window, so an arm path writes nothing after it. Only the armed window ("ready") the dialog is
-- showing; the settle hands it Refresh (GC.Sniper._HandOffSettled).
function GC.Sniper._HoldWhileOwed(row)
  if not (GC.Sniper._PurchaseOwed() and dialog and row and dialog.row == row
      and row.purchaseStage == "ready") then
    return false
  end
  dialog.primaryBtn:Disable()
  setDialogStatus(GC.L["waiting for previous commodity purchase to settle"], 1, 0.82, 0)
  if frame then frame.status:SetText(GC.L["waiting for previous commodity purchase to settle"]) end
  return true
end

-- The auction house ticker's half of the hand-off (fix round 2). BUY's own terminal paths hand
-- nothing to this window, so the ticker watches what this window waits for (GC.Sniper._PurchaseOwed)
-- and acts on the edge where the BUY tab lets go -- its confirm answered, its purchase landed,
-- failed or given up, the slot released. That is the Sniper's own settle, seen from the other
-- side, and it gets the same answer: ANY armed window is handed Refresh, clicked or not (review M2,
-- fix round 3). A window armed lit before BUY spent carries a decision the spend has overtaken --
-- the gold, and with it the wallet limit, went down -- and it used to be reachable only if the hold
-- had marked it: a realm lot armed on a 100g limit bid its 80g after BUY had left a 50g one. Only
-- BUY's edge: the Sniper's own settle already hands off from its events.
function GC.Sniper._TickOwedHold()
  local owed = GC.Sniper._PurchaseOwed()
  local was = GC.Sniper._lastOwed
  GC.Sniper._lastOwed = owed
  if was == "buy" and owed == nil then GC.Sniper._HandOffSettled() end
end

-- The Buy click's half of the same edge, without the ticker's memory (onDialogPrimaryClick reads
-- nothing the ticker writes before its protected call). An arm notes the BUY tab's side of it:
-- how many times BUY had taken the shared slot (GC.PurchaseSlot.Takes) and whether BUY was owed
-- an answer. A click then asks whether BUY has taken the slot since, or was owed at the arm and
-- is not now (the caller has just asked GC.Sniper._HoldWhileOwed) -- either way, a BUY purchase
-- may have spent what this window's decision counted on, and the window is handed Refresh.
function GC.Sniper._NoteArmForBuy(row)
  local slot = GC.PurchaseSlot
  row.armedBuy = (slot and slot.Takes)
    and { takes = slot.Takes("buy"), owed = GC.Sniper._PurchaseOwed() == "buy" } or nil
end

function GC.Sniper._BuySpentSinceArm(row)
  local armed, slot = row.armedBuy, GC.PurchaseSlot
  if not (armed and slot and slot.Takes) then return false end
  return armed.owed or slot.Takes("buy") ~= armed.takes
end

-- Expires a quote nobody clicked within LIM.ARM_TIMEOUT_SECONDS -- but never dead-ends the
-- player: the primary button flips to "Refresh" (stage "expired"), whose click re-runs the
-- live requery for fresh numbers. Refresh is NOT a purchase call, so looping through
-- expired -> Refresh -> ready any number of times stays compliant.
local function scheduleArmTimeout(row, deal, decision)
  C_Timer.After(LIM.ARM_TIMEOUT_SECONDS, function()
    if row.purchaseStage == "ready" and row.deal == deal and row.decisionSnapshot == decision
        and dialog and dialog.row == row then
      -- Task 2 restyle: red, not amber (Theme.color.red's own literal values -- see
      -- setDialogStatus's own comment for why this file hardcodes rather than reads the live
      -- table). The Kit's status color rule is green on armReady's own Buy confirmation, red on
      -- refusal OR expiry, fgDim (setDialogStatus's own default) everywhere else.
      GC.Sniper._ExpireArm(row, GC.L["quote expired. Refresh to re-check the price"], 0.898, 0.283, 0.302)
    end
  end)
end

-- Puts the dialog into the pre-purchase-call "ready" state: numbers reflect the best price
-- known so far (a watchlist snapshot, or the live quote finishRequery just landed), primary
-- button reads "Buy" and is enabled, and the ARM_TIMEOUT clock starts. Shared by openDialog
-- (non-stale deals arm immediately) and finishRequery (stale deals arm once the live requery
-- resolves) so there is exactly one place that flips this stage on.
-- `hold` (final review m3): the first arm of a window stop-and-open opened waits
-- LIM.REQUOTE_ARM_SECONDS before Buy takes a click (armLoudConfirm, calm).
local function armReady(row, deal, decision, levels, hold)
  if not decision or not decision.buyable or decision.status ~= "SAFE" or not deal.isCommodity then
    return
  end
  row.purchaseStage = "ready"
  row.purchaseDeal = nil
  row.decisionSnapshot = decision
  row.quoteSnapshot = nil
  GC.Sniper._NoteArmForBuy(row)
  -- The book this decision was made on, kept ON THE ROW and stamped with the item it belongs
  -- to. The client holds ONE commodity search buffer, and a dialog armed off a hover pre-warm
  -- cache (openDialog's own shortcut, up to LIM.PREWARM_TTL_SECONDS old) opens with that
  -- buffer already holding whatever the verify walk or a drill-down looked at last. The Buy
  -- click's final re-evaluation used to read the buffer blind and refuse the purchase --
  -- "the price moved and the trade is no longer safe" on a price that had not moved, which
  -- a second Check fixed only because a Check re-fills the buffer with this item.
  -- dialog.bookLevels cannot carry this: the dialog is a session-long singleton and the same
  -- field is cleared and overwritten by later stages.
  row.armedLevels = levels
  row.armedItemID = deal.itemID
  activeItemID[deal.itemID] = true
  -- Guarded like every sibling stage (armCheck, scheduleArmTimeout, applyRequeryResult's realm
  -- branch): a requery can land for a row the dialog has since moved off, and without this it
  -- painted ANOTHER deal's dialog as armed -- enabled Buy button, green "click Buy", this
  -- deal's numbers -- over the row the player is actually looking at. The row's own arming
  -- above is unconditional; only the screen has to belong to it.
  if dialog and dialog.row == row then
    hideRequoteBanner()
    if hold then
      armLoudConfirm(row, GC.L["Buy"], true)
    else
      -- A hold still counting belongs to an arm this one replaces.
      requoteArmToken = requoteArmToken + 1
      dialog.primaryBtn:Enable()
      setPrimaryLabel(GC.L["Buy"])
    end
    dialog.bookLevels = levels
    setDialogHeader(deal, decision)
    stampDialogFromDecision(deal, decision)
    -- The dialog's OWN status must flip here -- the requery path otherwise leaves its
    -- "checking live price..." text up even though the button just enabled, and the player
    -- reads the stale text right up until the quote expires.
    setDialogStatus(GC.L["price confirmed. Click Buy to purchase"], 0.25, 0.85, 0.25)
  end
  scheduleArmTimeout(row, deal, decision)
  if updateBuyAffordance then updateBuyAffordance() end
end

local function armCheck(row, deal, decision, note, clearSnapshots)
  activeItemID[deal.itemID] = nil
  row.purchaseStage = "check"
  row.purchaseDeal = nil
  if clearSnapshots then
    row.decisionSnapshot = nil
    row.quoteSnapshot = nil
    row.armedLevels = nil
    row.armedItemID = nil
    if dialog then dialog.bookLevels = nil end
  else
    row.decisionSnapshot = decision
    row.quoteSnapshot = nil
  end
  if dialog and dialog.row == row then
    dialog.primaryBtn:Enable()
    hideRequoteBanner()
    setPrimaryLabel(GC.L["Check"])
    setDialogHeader(deal, clearSnapshots and { status = "WATCH", reasons = { "requote_broke_safety" } } or decision)
    stampDialogFromDecision(deal, clearSnapshots and { status = "WATCH", reasons = { "requote_broke_safety" } } or decision)
    -- Inside the guard with the rest of the dialog. The quiet-zone release (and the auction
    -- house error path) calls this for EVERY mid-flight row, and each one used to overwrite the
    -- status line of whatever the dialog was showing -- so a player reading one item's check
    -- watched it say "Check again" about a different one. The window's own status line below
    -- is the right place for a board-wide message and still gets it.
    setDialogStatus(note or GC.L["live verification required"], 1, 0.82, 0)
  end
  if frame then frame.status:SetText(note or GC.L["live verification required"]) end
end

-- The dialog keeps its book depth only as display/quantity context. Every approval and total
-- still comes from the immutable SniperDecision snapshot, never from this UI cache.
local function availableFromLevels(levels)
  local total = 0
  for _, level in ipairs(levels or {}) do total = total + (level.quantity or 0) end
  return total > 0 and total or nil
end

-- Live price caps, addon task 5: the deal a capped item's own drilled result builds, once
-- GC.Caps.DecideRealm/DecideCommodity finds a lot/book at or under the player's price. Same
-- shape a GC.DealMath.Evaluate deal carries (the renderer reads either one identically) --
-- `mv`/`estProfit` degrade to no-reference/`-unit` gracefully since a capped item needs no
-- market value to qualify (GC.Caps.For's own contract: the cap IS the player's own price).
-- `discount`/`profit`/`tier` are given the same values an ordinary deal falls back to; nothing
-- reads a "CAP" tier, so there is no reason to invent one.
--
-- A value table is not proof of an mv: GC.Data.GetItemValue answers gear the import lists only
-- in `T:` with its region reference and no mv at all (Core/Data.lua's target-only branch), and
-- that is exactly the gear a cap exists for. It degrades like no value at all.
--
-- `capTotal` is what the decision's units really cost (its entryTotal). An ordinary row's total
-- is its unit price times its quantity, but a commodity cap buys up a ladder of levels, and
-- "cheapest level x quantity" put 2000g on a row whose buy costs 2900g. The row's total cell and
-- the total sort (SORT_VALUE.price) read this first.
local function buildCapDeal(itemID, isCommodity, decision, cap)
  local unit = decision.unit
  local value = GC.Data.GetItemValue(itemID)
  -- What reselling the units this row buys at the market would make after the cut, against what
  -- they cost -- the whole buy, as every other row's PROFIT is. It was one unit's resale against
  -- the cheapest level: "-5s 37c" beside a x400 row's 400g total (in game 2026-09-23), and the
  -- wrong sign outright for a buy that spans dearer levels. Kept on the row, not dropped: it is
  -- the one place the board says what the player's own price is worth to the market. Measured
  -- by the yardstick every row uses (GC.DealMath.Measure, review M5): no market, or a realm item
  -- with no region reference, is no yardstick -- `mv` stays nil and the row shows a dash
  -- (setRowDeal).
  local measured = GC.DealMath and GC.DealMath.Measure(unit, decision.quantity, value, decision.entryTotal)
  local mv = measured and value.mv or nil
  -- A followed group's row is measured against the lower of the group's usual price and the
  -- market's, the yardstick its price is held to (GC.Caps.DealLimit): DISC and PROFIT then say
  -- what the deal is worth, where they read 0% and a dash (owner, 2026-10-25).
  if cap.followed and cap.usual and GC.DealMath and not (mv and mv <= cap.usual) then
    measured = GC.DealMath.Measure(unit, decision.quantity, { mv = cap.usual }, decision.entryTotal)
    mv = measured and cap.usual or nil
  end
  local estProfit = measured and measured.profit or -decision.entryTotal
  return {
    itemID = itemID,
    isCommodity = isCommodity,
    unitPrice = unit,
    qty = decision.quantity,
    capTotal = decision.entryTotal,
    auctionID = decision.candidate and decision.candidate.auctionID or nil,
    mv = mv,
    discount = measured and measured.discount or 0,
    profit = estProfit,
    estProfit = estProfit,
    tier = "WATCH",
    cap = cap.c,
    capGroup = cap.group,
    capManual = cap.manual,
    capFollowed = cap.followed,
    -- Same flag every full-scan-derived deal carries: this snapshot is not itself the last
    -- word, and openDialog's first click on it is a live re-Check, exactly like any other
    -- `.stale` row -- never an arm straight off a background read.
    stale = true,
  }
end

-- Live price caps: a commodity cap decided on `levels` within the player's own per-buy limits --
-- Max units per buy and the wallet limit, as GC.SniperDecision.BuyLimits works them out from
-- the settings and the gold in the bags right now. `quantity` asks for exactly that many units
-- (a quantity the player chose, or the one a quote was armed on); nil asks for the most the rule
-- allows. Every place that decides a cap on a book comes through here, so no two of them can
-- apply a different limit. Table fields, not locals: this chunk sits near Lua's 200-local
-- ceiling.
function GC.Sniper._DecideCap(cap, levels, quantity)
  return GC.Caps.DecideCommodity(cap, levels,
    GC.SniperDecision.BuyLimits(GC.db.settings.sniper, GetMoney()), quantity)
end

-- The cap that governs the quantity controls of `row`, or nil when the market engine does: a
-- commodity row armed on a cap decision (GC.Caps.DecideCommodity) takes every quantity from the
-- cap rule -- units at or under the player's own price, inside their own limits. Keyed on the
-- ARMED decision, not on the deal: a cap row the market approved instead (nothing left under
-- the cap) is the market's to size, and its quote is still held to the cap on the way in.
function GC.Sniper._RowCap(row, deal)
  local armed = row and row.decisionSnapshot
  if not (armed and armed.cap and deal and deal.isCommodity) then return nil end
  return GC.Caps and GC.Caps.For(deal.itemID) or nil
end

-- Final review M1: what the player's own price says about the lot a realm verdict named for a
-- YOUR PRICE row (`deal.cap`) -- nil when the item has no cap or the lot keeps to it. The unit is
-- the lot's own (buyout over its size, the unit DecideRealm compares), and the item level the
-- lot's own against the cap's `l`. Either or both, in the words the loud requote uses.
function GC.Sniper._CapMiss(deal, decision)
  local cap = deal and deal.cap and GC.Caps and GC.Caps.For(deal.itemID)
  local candidate = decision and decision.candidate
  if not (cap and candidate and candidate.buyout) then return nil end
  local unit = math.floor(candidate.buyout / math.max(1, candidate.quantity or 1))
  local level = candidate.itemLevel or 0
  local parts = {}
  if unit > cap.c then
    parts[#parts + 1] = (GC.L["Above your price: quoted %s, your price %s"]):format(
      GC.Util.FormatMoney(unit), GC.Util.FormatMoney(cap.c))
  end
  if (cap.l or 0) > 0 and level < cap.l then
    parts[#parts + 1] = (GC.L["Item level %d, below the %d your price is for"]):format(level, cap.l)
  end
  if #parts == 0 then return nil end
  return table.concat(parts, " · ")
end

-- What YOUR PRICE means on a cap row, for its tooltip (the row's OnEnter, which the verdict chip
-- sits inside): the player's own price decided it, and the alert group that price came from --
-- the name the item cell leaves out when it has no room for it. nil for a row that is not a cap.
function GC.Sniper._CapNote(deal)
  if not (deal and deal.cap) then return nil end
  if deal.capGroup and deal.capFollowed then
    return (GC.L["Listed at or under the deal price of a group you follow (%s)"]):format(deal.capGroup)
  end
  if deal.capGroup then
    return (GC.L["Listed at or under the price you set on goldcap.gg (group: %s)"]):format(deal.capGroup)
  end
  return GC.L["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."]
end

-- WoW: Forever: the sentence on a scan row of an item in a group the player follows (Core/ForeverDeals.lua
-- marks it capGroup/capFollowed), which a cap row's note says on retail. Only for a row priced by the
-- group (refSource "group"); nil for any other row.
function GC.Sniper._GroupNote(deal)
  if not (deal and deal.forever and deal.refSource == "group" and deal.capGroup) then return nil end
  return (GC.L["Listed at or under the deal price of a group you follow (%s)"]):format(deal.capGroup)
end

-- The status line over Buy once a cap lot is armed: at or under the player's own price, or the
-- price of a group they follow (decision.followed, Core/Caps.lua), which is not theirs.
function GC.Sniper._CapArmText(decision)
  if type(decision) == "table" and decision.followed then
    return GC.L["at or under the group's price. Click Buy to purchase"]
  end
  return GC.L["at or under your price. Click Buy to purchase"]
end

-- WoW: Forever rows (Core/ForeverDeals.lua): the kind, and the whole sentence for the tooltip. `kind` is "vendor" (under what a vendor pays: exact profit) or "market"
-- (far under the scan's AH value: a resale nobody has measured the speed of), or "gearflip" (a piece
-- goldcap.gg's gear flips buy under its usual price, Core/ForeverGearFlips.lua), under market too.
function GC.Sniper._ForeverLabel(kind)
  return (kind == "market" or kind == "gearflip") and GC.L["Under market"] or GC.L["Below vendor"]
end

-- The row tooltip's one Forever line: what to buy at and against what, left, and what the buy
-- makes, right. The whole sentence (_ForeverNote) ran three lines under the item's own tooltip,
-- and the owner found the block below the item too long to read (2026-11-21); the inspector
-- still carries the sentence. A market deal's profit is an estimate, so it reads "~+".
function GC.Sniper._ForeverTipLine(deal)
  if not (deal and deal.forever and deal.ceiling and deal.refUnit) then return nil end
  local text = deal.forever == "gearflip" and GC.L["buy at %s or less, usual price %s"]
    or deal.forever == "market" and GC.L["buy at %s or less, AH value %s"] or GC.L["buy at %s or less, vendor pays %s"]
  local left = text:format(GC.Util.FormatMoney(deal.ceiling), GC.Util.FormatMoney(deal.refUnit))
  local right
  if type(deal.estProfit) == "number" and deal.estProfit > 0 then
    right = (deal.forever ~= "vendor" and "~+" or "+") .. GC.Util.FormatMoney(deal.estProfit)
  end
  return left, right
end

function GC.Sniper._ForeverNote(kind, ceiling, ref, profit)
  local text = kind == "gearflip"
    and GC.L["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."]
    or kind == "market"
    and GC.L["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."]
    or GC.L["Buy at or under %s: a vendor pays %s each. This buy makes %s."]
  return text:format(GC.Util.FormatMoney(ceiling), GC.Util.FormatMoney(ref), GC.Util.FormatMoney(profit or 0))
end

-- The tooltip card's model for a DEALS row (UI/DealCard.lua draws it; Core/DealCard.lua decides
-- each part). `verdict`: the row's live verdict (verdictFor); `pinned`: whether it is watched.
-- Every note the row's tooltip used to carry keeps its meaning here, as a short line: a refusal's
-- reason when there is no limit to measure it by, a cap's or a followed group's note, the Forever
-- buy line when the scale cannot be drawn, a realm item with no reference, an Items board flip's
-- facts, and a watched placeholder's. GoldCap's own item lines (the region price and its item
-- level, the Forever sell verdict, data age) follow as facts, minus what the scale already shows.
function GC.Sniper._CardModel(deal, verdict, pinned)
  local DC, B = GC.DealCard, GC.Kit.Tokens.blizzard
  local _, _, profit = GC.BoardRows.Figures(deal, verdict)
  local cheapest = DC.Cheapest(deal, verdict)
  local scale = deal.forever and deal.refSource ~= "group"
    and DC.Scale(cheapest, deal.ceiling, deal.refUnit, deal.forever) or nil
  local big = DC.Big(deal, verdict, profit)
  local notes = {}
  local function note(text, color) if text then notes[#notes + 1] = { text = text, color = color } end end
  if DC.Refused(verdict) and not big then
    note(GC.BoardRows.Reason(verdict) or GC.L["live verification required"], B.text2)
  end
  if showRefused() and GC.Sniper._RefusedByCheck(deal) then
    note((GC.L["Refused deals stay on the list while %s at the top is lit. Click it to hide them."]):format(
      WIN.InlineIcon(frame and frame.verifyBtn, GC.L["REFUSED %d"]:format(refusedCount))), B.text3)
  end
  note(GC.Sniper._CapNote(deal), B.profit)
  if deal.forever then
    if not scale and deal.refSource ~= "group" then
      local left, right = GC.Sniper._ForeverTipLine(deal)
      if left then note(right and (left .. "  " .. right) or left, B.text2) end
    end
    note(GC.Sniper._GroupNote(deal), B.profit)
  end
  if not GC.Sniper._RealmValue(deal.itemID) and GC.Sniper._RealmNeedsReference(deal.itemID) then
    note(GC.SniperDecision.ReasonText("realm_no_reference"), B.text3)
  end
  for _, detail in ipairs(GC.Sniper._RowDetails(deal)) do note(detail.text, detail.color) end
  -- The buy limit counts what the account holds (Core/Holdings.lua): one line where that lowered it.
  if type(deal.held) == "number" and deal.held > 0 then
    note(GC.L["You already hold %d"]:format(deal.held), B.text3)
  end
  if deal.pinPlaceholder then
    note(GC.L["Watching: pinned, but not a deal right now"], B.text3)
    note(GC.Sniper._WatchNote(deal), B.text3)
  end
  -- Only while the player keeps GoldCap's lines in item tooltips (Settings > Tooltips).
  local shown = GC.db and GC.db.settings and GC.db.settings.tooltip
  local lines = shown and GC.Tooltip and GC.Tooltip.ItemLines
    and GC.Tooltip.ItemLines(deal.itemID, time(), GC.Sniper._RowItemLink(deal.itemID, deal)) or nil
  return { deal = deal, verdict = verdict, now = GetTime, big = big, scale = scale,
    chips = DC.Chips(deal), notes = notes, facts = DC.Facts(lines, scale ~= nil),
    hints = DC.Hints(deal, pinned, GC.Sniper._Dressable(deal.itemID)) }
end

-- Writes a row's item cell from the parts setRowDeal left on it (`_nameParts`: the name with its
-- quantity, the cap row's group suffix, the watching suffix, the line under the name, which starts
-- with its own newline, and that line without the sell chance), leaving the group out when the cell has no room for
-- it, and the line under the name when the name alone takes both of a row's two lines (owner,
-- 2026-10-25: "more than two lines is not needed"). The line's facts are in the row's tooltip; a
-- name is never cut. Asked again by the row's own OnSizeChanged (createRow): decided once at the
-- stamp, the group stayed cut after the window narrowed and never came back after it widened,
-- because a row whose deal did not move skips its repaint (review M6).
function GC.Sniper._FitRowName(row)
  local parts = row and row._nameParts
  if not parts then return end
  local text = row.nameText
  local name = parts[1] .. parts[2] .. parts[3]
  text:SetText(name)
  if parts[2] ~= "" and text.IsTruncated and text:IsTruncated() then
    name = parts[1] .. parts[3]
    text:SetText(name)
  end
  name = GC.Sniper._PlaceNew(row, name, parts.new)
  local under = parts[4] or ""
  if under == "" then text:SetText(name) return end
  text:SetText(name .. under)
  if not (text.GetNumLines and text:GetNumLines() > 2) then return end
  -- Too long with the sell chance: the line without it (parts[5]), then the kind alone (parts[6], where the
  -- line leads with it), then the name alone.
  text:SetText(name .. (parts[5] or ""))
  if text:GetNumLines() <= 2 then return end
  if (parts[6] or "") ~= "" then
    text:SetText(name .. parts[6])
    if text:GetNumLines() <= 2 then return end
  end
  text:SetText(name)
end

-- The line under a row's name led by `kind`, its VERDICT words in their colour, where the game draws no
-- VERDICT column (UI/SniperFrame_Camelot.lua): `under` as GC.Sniper._RowNotes returns it, "" or a line
-- starting "\n". No kind leaves it as it is.
function GC.Sniper._KindInLine(kind, under)
  if not kind then return under end
  if under == "" then return "\n" .. kind end
  return "\n" .. kind .. GC.Util.Colored(GC.Kit.Tokens.color.dealMuted, " · ") .. under:sub(2)
end

-- A watched row's market reference, for its tooltip: the figures on the row are measured
-- against it and nothing has checked them live. nil when the row had no market to measure by.
function GC.Sniper._WatchNote(deal)
  if not (deal and deal.pinPlaceholder and deal.marketKnown and deal.mv) then return nil end
  return (GC.L["Market %s · unverified until a live Check"]):format(GC.Util.FormatMoney(deal.mv))
end

-- Caps fixes 3b: a commodity cap row goes on the board the player is looking at -- the store
-- sortedDeals renders for Commodities, which `mode` picks: scanDeals once a full scan has run,
-- the watchlist map before. It used to follow _liveTracksScanDeals instead, which only turns
-- true once the watch set has members (three distinct prices churned, or a pin) -- so at the
-- start of every visit a cap hit landed in the watchlist map, under a board reading scanDeals.
-- The ring and the ratchet were spent on a row nobody could see.
function GC.Sniper._PutCapRow(itemID, capDeal)
  if mode == "fullscan" then
    scanDeals = GC.FullScan.ApplyLiveObservation(scanDeals, itemID, capDeal, WIN.ROW_CAP)
  else
    deals[itemID] = capDeal
  end
end

-- The other half: once the cap no longer holds for this item, its row leaves whichever store it
-- was put on. The watch loop's own plain write (driver.onObservation) goes to the store
-- _liveTracksScanDeals names, which is not always the one above; a drill has no plain write at
-- all. Only a CAP row is touched -- a market row for the item is the market's to keep or drop.
function GC.Sniper._DropCapRow(itemID)
  local held = deals[itemID]
  if held and held.cap then deals[itemID] = nil end
  for i = #scanDeals, 1, -1 do
    if scanDeals[i].itemID == itemID and scanDeals[i].cap then table.remove(scanDeals, i) end
  end
end

-- Caps fixes 3e: the board's current cap row for the opportunity `deal` stands for, or nil once
-- it has left. Tables are rebuilt all the time -- a re-drill of the same lot, a watch-loop pass
-- over the same book -- so a waiting ring follows the CURRENT row: for a realm item the same
-- auction (a different lot is a different opportunity, with a ring of its own if it is news),
-- for a commodity the item's cap row on the board _PutCapRow writes to.
function GC.Sniper._BoardCapRow(deal)
  local itemID = deal.itemID
  if not deal.isCommodity then
    local held = GC.Sniper._realmDeals[itemID]
    return (held and held.cap and held.auctionID == deal.auctionID) and held or nil
  end
  if mode ~= "fullscan" then
    local held = deals[itemID]
    return (held and held.cap) and held or nil
  end
  for _, held in ipairs(scanDeals) do
    if held.itemID == itemID then return held.cap and held or nil end
  end
  return nil
end

-- Queues the board-ring for a cap row just put on the board -- if it is news (GC.Caps.IsNews:
-- a lot not yet announced, or a commodity price better than the last one announced). Nothing is
-- remembered here; drainCapPings commits the announcement when the ring plays. One entry per
-- item: a newer row for the item replaces whatever was still waiting for it.
function GC.Sniper._QueueCapPing(capDeal)
  if not (GC.Caps and GC.Caps.IsNews(capDeal)) then return end
  for i = #pendingCapPings, 1, -1 do
    if pendingCapPings[i].deal.itemID == capDeal.itemID then table.remove(pendingCapPings, i) end
  end
  pendingCapPings[#pendingCapPings + 1] = { deal = capDeal, at = GetTime() }
end

-- `levels` is an optional pre-built book (from driver.commodityBook) the caller already has --
-- onObservation below passes its own so the same poll's book is not fetched twice. Every other
-- call site omits it and gets the old behaviour of building its own.
--
-- M8: this is not only a reader. On the cap path it WRITES the commodity board (the cap deal
-- goes into scanDeals/deals), files that deal's verdict, and queues its board-ring into
-- pendingCapPings -- see the cap branch below.
evaluateLiveCommodityDeal = function(itemID, levels)
  levels = levels or driver.commodityBook(itemID)
  if not levels then return nil end
  local result = driver.commodityResult(itemID)
  local avail = (result and result.avail) or availableFromLevels(levels)
  -- Task 5: a capped commodity is judged against the player's OWN price first -- the whole
  -- reason GC.Caps.For needs no market reference to fire (Core/Caps.lua's own contract). Only
  -- when there is nothing to buy under the cap (or not one unit fits the player's wallet limit)
  -- does this fall through to the ordinary region/market-value Evaluate below, exactly like any
  -- other item: a capped item that is not currently a deal by its own price can still be one
  -- by the market's.
  local cap = GC.Caps and GC.Caps.For(itemID)
  if cap then
    local capDecision = GC.Sniper._DecideCap(cap, levels)
    local capDeal = capDecision and buildCapDeal(itemID, true, capDecision, cap)
    -- A followed group's row under the player's Min profit is no row (GC.DealMath.GroupRowAdmits):
    -- the units under the cap are still there, so below nothing is forgotten, the cap row comes
    -- down and the market judges the item as any other.
    if capDeal and GC.DealMath and not GC.DealMath.GroupRowAdmits(capDeal, GC.db.settings.sniper) then capDeal = nil end
    if capDeal then
      GC.Sniper._PutCapRow(itemID, capDeal)
      -- Addon task 6: queued for the board-ring (drained by refreshRows(), see pendingCapPings)
      -- only while it is news by GC.Caps' own dedup -- an unchanged or worse floor on a re-poll
      -- stays silent. Queued BEFORE the stamp below, whose refreshRows() is what drains it:
      -- by then the cap deal is already on the board, so the ring has a row to land on.
      GC.Sniper._QueueCapPing(capDeal)
      local capLive = { isCommodity = true, levels = levels, avail = avail, decision = capDecision }
      -- Final review I1: the verdict is filed against the deal the CAP DECISION built, at the
      -- price that row is asking. A background drill is started from { itemID, unitPrice =
      -- hit.floor } -- the browse floor -- so resolvePrewarm's own stamp landed under a price
      -- no row on the board was showing, and verdictFor (which matches item AND asking price)
      -- then answered nil for the very row this just built: no CAP bucket, no label, no rank,
      -- until the player ran a manual Check. resolvePrewarm skips its stamp when the result
      -- carries a cap decision, so this is the only one.
      stampVerdict(capDeal, capLive)
      return capLive
    end
    -- The floor rose back above the cap (or the book emptied) -- forget the last announced
    -- price so the NEXT time this item dips under the cap, even at the same price as before,
    -- it rings again as the new opportunity it is, instead of staying silenced by a price the
    -- board hasn't shown in a while.
    --
    -- Final review m6: only then. Units at or under the cap that the wallet limit will not pay
    -- for, or that are the player's own (the book above leaves those out; the client's own first
    -- level does not -- driver.commodityFloor), are the same floor the book pass reported:
    -- forgotten, it was reported and drilled again on every pass.
    local under = false
    for _, level in ipairs(levels) do
      if level.unitPrice and level.unitPrice <= cap.c then under = true; break end
    end
    local first = not under and driver.commodityFloor and driver.commodityFloor(itemID) or nil
    if not under and not (first and first <= cap.c) then GC.Caps.Forget(itemID) end
    GC.Sniper._DropCapRow(itemID)
  end
  return {
    isCommodity = true,
    levels = levels,
    avail = avail,
    decision = evaluateLive(itemID, levels),
  }
end

-- Apply an authoritative live decision and preserve the same fetched depth for the quantity
-- controls. The decision remains the only purchase gate; `levels` never approves a buy alone.
-- How a realm lot's live decision stands against the player's gold and limits, read the same way by
-- the buy window arming on it (applyRequeryResult) and by BUY in the list bidding on it at once
-- (GC.Sniper._OneClick). `refuse`: "gold" (it costs more than the player has), "wallet" (past the
-- per-buy wallet share), "units" (more than Max units per buy), or nil.
function GC.Sniper._LotArm(deal, decision, money)
  local capLot = decision.cap == true
  local ceilingLot = decision.ceiling ~= nil
  local total = decision.candidate.buyout
  local settings = GC.db.settings.sniper
  local limits = capLot and GC.SniperDecision.BuyLimits(settings, money)
    or ceilingLot and GC.ForeverDeals.BuyLimits(settings, money, deal.forever or decision.forever)
    or nil
  -- The player's "Max gold per buy" and "Min discount %" (GC.SniperDecision.PlayerFilters). A cap
  -- or ceiling lot has the gold cap in its limits already, and its ceiling holds the discount
  -- (GC.ForeverDeals.CeilingFor); any other lot (retail's, checked against its region price) is
  -- held to both here: the gold cap as a per-buy limit, which "Buy anyway" may go past, and the
  -- discount against the price the row's own discount is measured on.
  local maxBuy, minDiscount
  if GC.SniperDecision.PlayerFilters then maxBuy, minDiscount = GC.SniperDecision.PlayerFilters(settings) end
  if maxBuy == false then maxBuy, minDiscount = nil, nil end
  if not (capLot or ceilingLot) and maxBuy then
    limits = { maxQuantity = math.huge, budget = maxBuy, cap = maxBuy, capped = true }
  end
  local unit = total / math.max(1, decision.candidate.quantity or 1)
  local refuse
  if total > money then
    refuse = "gold"
  elseif (capLot or ceilingLot or limits) and not (limits and total <= limits.budget) then
    refuse = "wallet"
  elseif ceilingLot and (decision.candidate.quantity or 1) > limits.maxQuantity then
    refuse = "units"
  elseif minDiscount and not (capLot or ceilingLot) and type(deal.mv) == "number" and deal.mv > 0
      and unit > deal.mv * (1 - minDiscount) + 1e-9 then
    refuse = "discount"
  end
  -- Which per-buy limit a "wallet" refusal is: the gold cap when the lot costs more than it.
  local capPast = refuse == "wallet" and limits ~= nil and limits.cap ~= nil and total > limits.cap
  return { capLot = capLot, ceilingLot = ceilingLot, total = total, limits = limits, refuse = refuse,
    capPast = capPast }
end

-- Why the lot is not lit for a plain Buy (`arm`, GC.Sniper._LotArm), in the buy window's words.
function GC.Sniper._RefusalText(arm)
  if arm.refuse == "gold" then
    return (GC.L["not enough gold: total %s, you have %s"]):format(GC.Util.FormatMoney(arm.total),
      GC.Util.FormatMoney(GetMoney()))
  elseif arm.refuse == "units" then
    return GC.L["This lot holds more units than your Max units per buy."]
  elseif arm.refuse == "discount" then
    return GC.SniperDecision.ReasonText("price_rose")
  end
  -- Past "Max gold per buy" (arm.capPast) or the wallet share: the words name which.
  return GC.SniperDecision.ReasonText(arm.capPast and "buy_cap" or "capital_limit")
end

local function applyRequeryResult(row, itemID, live)
  local deal = row.deal
  if not deal or deal.itemID ~= itemID then return end
  -- Final review m3: the first answer a window stop-and-open opened gets (openDialog marks it) is
  -- the one whose arm waits. Taken here, whatever the answer is: a later arm follows a click of
  -- the player's own.
  local hold = dialog and dialog.row == row and dialog.holdFirstArm or nil
  if dialog and dialog.row == row then dialog.holdFirstArm = nil end
  local decision = live and live.decision
  if decision then
    deal.isCommodity = live.isCommodity and true or false
    if live.avail then deal.avail = live.avail end
    if dialog then
      dialog.deal = deal
      dialog.bookLevels = live.levels
    end
    if live.isCommodity and decision.buyable then
      -- A cap decision is the player's own price, not the engine's safety verdict. Written before
      -- armReady, whose affordance check has the last word on both lines: a Buy held behind a
      -- confirmed purchase still owed its answer says "waiting" there too (GC.Sniper._HoldWhileOwed).
      if frame then
        frame.status:SetText(decision.cap and GC.Sniper._CapArmText(decision)
          or decision.ceiling and GC.Sniper._ForeverArmText(decision, deal)
          or GC.L["live safety confirmed. Click Buy to purchase"])
      end
      armReady(row, deal, decision, live.levels, hold)
    elseif not live.isCommodity and decision.status == "WATCH" and decision.candidate then
      -- Sniper phase 2: a realm lot, checked live and found under its region reference. The
      -- decision is deliberately not `buyable` -- nothing here measured how fast this item
      -- sells -- so this arms its own way rather than through armReady, and the button says
      -- what it is: a buy the player is making on their own judgement, not on a verdict.
      --
      -- A live price cap arms here too (GC.Caps.DecideRealm names a candidate the same way),
      -- and its judgement is also the player's -- but a judgement already made, as a price, on
      -- goldcap.gg. "Unverified" and "sale speed unknown" describe a lot measured against a
      -- region reference; a cap lot says what it is instead: at or under your price.
      --
      -- Final review M1: and a YOUR PRICE row can land here WITHOUT a cap decision -- the Check
      -- found no lot at the player's price (bought between the ring and the click) and the region
      -- verdict named another. Nothing then said that lot is above the player's price, or below
      -- the item level it is for, and the next click placed the bid: a realm lot has no quote
      -- step to catch it. So the window says so (GC.Sniper._CapMiss) and holds Buy the way a
      -- loud requote holds Confirm.
      -- WoW: Forever: a lot under the row's ceiling (GC.Sniper._DecideCeilingLot). Its profit is
      -- the vendor's exact price, not a guess at resale, so it arms as a plain Buy, inside the
      -- Forever per-buy wallet limit (GC.ForeverDeals.BuyLimits). How the lot stands against the
      -- gold and the limits is GC.Sniper._LotArm's, which BUY in the list reads too.
      local arm = GC.Sniper._LotArm(deal, decision, GetMoney())
      local capLot, ceilingLot = arm.capLot, arm.ceilingLot
      local capMiss = not capLot and GC.Sniper._CapMiss(deal, decision) or nil
      local label = (capLot or ceilingLot) and GC.L["Buy"] or GC.L["BUY (unverified)"]
      row.purchaseStage = "ready"
      row.purchaseDeal = nil
      row.decisionSnapshot = decision
      row.quoteSnapshot = nil
      GC.Sniper._NoteArmForBuy(row)
      activeItemID[deal.itemID] = true
      if dialog and dialog.row == row then
        hideRequoteBanner()
        -- A hold still counting belongs to an arm this one replaces (armLoudConfirm).
        requoteArmToken = requoteArmToken + 1
        -- The same bare "Buy" armReady puts on a commodity, which is the word every "click Buy"
        -- status line in every locale names.
        setPrimaryLabel(label)
        setDialogHeader(deal, decision)
        stampDialogFromDecision(deal, decision)
        -- Affordability, checked here rather than through updateBuyAffordance: that helper
        -- ends by writing "price confirmed. Click Buy to purchase" in green, which is a
        -- promise this path is not allowed to make. Final review m2: and, at the player's own
        -- price, their own per-buy wallet limit -- the one a commodity at it already keeps to
        -- (GC.Caps.DecideCommodity).
        local limits = arm.limits
        if arm.refuse == "gold" then
          dialog.primaryBtn:Disable()
          setDialogStatus(GC.Sniper._RefusalText(arm), 1, 0.3, 0.3)
          -- Neither this nor the two refusals below is the DEALS key's to press (GC.Sniper._DeadEnd).
          GC.Sniper._MarkDeadEnd(row)
        elseif arm.refuse == "wallet" then
          -- Past the wallet share alone, and the gold pays for it: the player may buy it anyway,
          -- warned on the first click and bought on the second (GC.BuyOverLimit.FirstClick).
          local quantity = decision.candidate.quantity or 1
          local past = limits and not (ceilingLot and quantity > limits.maxQuantity) and GC.BuyOverLimit
            and GC.BuyOverLimit.Mark(decision, { quantity = quantity, under = quantity, gold = GetMoney(),
              budget = limits.budget, share = limits.share, cap = limits.cap, lot = true })
          local note = GC.Sniper._RefusalText(arm)
          if past then
            setPrimaryLabel(GC.L["Buy anyway"])
            GC.Sniper._AmberStatus(note)
            if not GC.Sniper._HoldWhileOwed(row) then dialog.primaryBtn:Enable() end
          else
            dialog.primaryBtn:Disable()
            setDialogStatus(note, 1, 0.3, 0.3)
          end
          GC.Sniper._MarkDeadEnd(row)
        elseif arm.refuse == "units" then
          -- Plan 3c, Decision 5: Max units per buy holds for a Forever buy of either kind, and a
          -- lot is bought whole.
          dialog.primaryBtn:Disable()
          setDialogStatus(GC.Sniper._RefusalText(arm), 1, 0.3, 0.3)
          GC.Sniper._MarkDeadEnd(row)
        elseif arm.refuse == "discount" then
          -- Under its region price, but not by the player's "Min discount %" (GC.Sniper._LotArm).
          dialog.primaryBtn:Disable()
          setDialogStatus(GC.Sniper._RefusalText(arm), 1, 0.3, 0.3)
          GC.Sniper._MarkDeadEnd(row)
        else
          if capMiss then
            armLoudConfirm(row, label)
            setDialogStatus(capMiss, 1, 0.3, 0.3)
          elseif hold then
            armLoudConfirm(row, label, true)
            setDialogStatus(capLot and GC.Sniper._CapArmText(decision)
              or ceilingLot and GC.Sniper._ForeverArmText(decision, deal)
              or GC.L["price checked a moment ago. Whether it sells is your call"])
          elseif capLot then
            dialog.primaryBtn:Enable()
            setDialogStatus(GC.Sniper._CapArmText(decision), 0.25, 0.85, 0.25)
          elseif ceilingLot then
            dialog.primaryBtn:Enable()
            setDialogStatus(GC.Sniper._ForeverArmText(decision, deal), 0.25, 0.85, 0.25)
          else
            dialog.primaryBtn:Enable()
            setDialogStatus(GC.L["price checked a moment ago. Whether it sells is your call"], 1, 0.82, 0)
          end
          -- Last word on a bid that would be lit, now or after its hold: it waits over a confirmed
          -- commodity purchase still owed its answer (the Buy gate, review M2), and says so now
          -- rather than on the click (fix round 1). A bid the gold or the wallet limit refuses
          -- keeps saying that instead (fix round 2).
          GC.Sniper._HoldWhileOwed(row)
        end
      end
      scheduleArmTimeout(row, deal, decision)
    else
      -- A sentence, not the engine's token: "source_stale" names the gate, it does not tell the
      -- player that the import is two hours old and that a Companion sync needs a /reload to be
      -- seen. The token itself is still on the reason line and in the diagnostic above it.
      --
      -- A buy only the wallet limit refused (decision.needsGold) is not asked again from here:
      -- the pane offers Buy, held, with the gold the character needs beside it. A Check would
      -- only come back with the same answer until the gold is there, and when it is,
      -- GC.Sniper.OnPlayerMoney asks it again.
      local needs = decision.needsGold
      -- A pane can open on a pre-warm a few seconds old, from before gold arrived and after its
      -- PLAYER_MONEY had fired: then the gold already covers it, and the pane offers its Check
      -- rather than a held Buy nothing would ask again (review M-3) -- saying so, not repeating
      -- the wallet-limit refusal the old answer carried.
      local covered = needs and needs <= GetMoney()
      local note
      if covered then
        needs = nil
        note = GC.L["you have enough gold for this now. Check again"]
      elseif needs and live.isCommodity and GC.BuyOverLimit and GC.BuyOverLimit.Raisable(decision, GetMoney()) then
        -- The gold pays for it and only the share refuses: the amount may go past the share
        -- (GC.Sniper._MayRaise), and the pane says how.
        note = GC.L["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."]
      elseif needs then
        note = (GC.L["not enough gold on this character: you need %s"]):format(GC.Util.FormatGoldCeil(needs))
      else
        note = GC.SniperDecision.ReasonText(decision.reasons[1] or "live_verification_required")
      end
      armCheck(row, deal, decision, note, false)
      if needs and dialog and dialog.row == row then
        setPrimaryLabel(GC.L["Buy"])
        dialog.primaryBtn:Disable()
      end
      -- The market has answered no: the Check the button offers would only come back with this
      -- answer again (Discord 2026-12-11: the key kept checking a deal that was gone), so the
      -- DEALS key closes the window instead (GC.Sniper._DeadEnd). Not when the gold has just
      -- come in, and not over an answer that is only "not yet" (GC.Sniper._AnswerStands): those
      -- Checks are new questions.
      if not covered and GC.Sniper._AnswerStands(decision) and dialog and dialog.row == row then
        GC.Sniper._MarkDeadEnd(row)
      end
    end
  else
    showGoneState(row, GC.L["listing gone: already bought out or price changed"])
    -- Caps fixes 4a, round 2, the safety net: a capped item's ratchets let go of it, so the next
    -- cap round (or book pass) reports it again even at the price it showed. A Check that came
    -- back empty for a reason of the client's own -- a search that met an unanswered keys batch --
    -- otherwise deleted a YOUR PRICE row for good while the lot sat there. Only the ratchets: the
    -- ring's memory stays, so a lot that was really there does not ring a second time.
    if GC.Caps and GC.Caps.For(itemID) then
      GC.Caps.Rearm(itemID)
      GC.Sniper._capPoll:Rearm(itemID)
    end
    if deals[itemID] then deals[itemID] = nil end
    if GC.Sniper._realmDeals then GC.Sniper._realmDeals[itemID] = nil end -- same reason as consumePurchasedDeal
    -- WoW: Forever: the lead comes off the board until the next scan says otherwise
    -- (GC.ForeverDeals.Drop); a board rebuilt from the same fold would put it straight back.
    if GC.ForeverDeals and GC.ForeverDeals.Drop then GC.ForeverDeals.Drop(itemID, deal) end
    for i = #scanDeals, 1, -1 do
      if scanDeals[i].itemID == itemID then table.remove(scanDeals, i) end
    end
    if frame then frame.status:SetText(GC.L["gone / price changed"]) end
  end
  -- The Check the player just ran is the most authoritative thing anyone knows about this
  -- item, so it replaces whatever the background walk had recorded. Without this, cancelling
  -- out of a dialog that said AVOID would drop the player back onto a row still wearing the
  -- gold Buy button an older background verdict had earned it.
  stampVerdict(deal, live, true)
  refreshRows()
end

-- Same BUY_TIMEOUT window as before (covers both PlaceBid and StartCommoditiesPurchase
-- waiting on their respective completion/quote events), but freezes the dialog with an
-- explanatory status instead of auto-resolving the purchase as failed: PlaceBid's completion
-- event is UNVERIFIED to always fire, so silently unpinning here could let the player
-- re-attempt a buy whose bid may in fact still land. The row stays pinned until Cancel.
--
-- A commodity no longer freezes (review M1, fix round 3): Start went out and no quote came back,
-- and the purchase and the slot claim are this window's until somebody hands them back. The
-- stage is under the same stall as "confirm" and "requote" (GC.Sniper._ArmStall), for
-- LIM.START_STALL_SECONDS rather than this timeout's eight (fix round 4): handed back, Refresh
-- offered, inside the claim's life. A realm bid keeps the freeze -- PlaceBid claims no slot, and
-- its completion may still land. A bid from the list opens the window here to say so
-- (GC.Sniper._RevealBid).
local function scheduleBuyTimeout(row, deal, token)
  local pending = commodityPurchase
  if deal.isCommodity and pending and pending.row == row and pending.token == token then
    GC.Sniper._ArmStall(pending, LIM.START_STALL_SECONDS)
    return
  end
  C_Timer.After(LIM.BUY_TIMEOUT_SECONDS, function()
    if row.purchaseToken == token then GC.Sniper._RevealBid(row) end
    if row.purchaseStage == "buying" and row.purchaseDeal == deal and row.purchaseToken == token
        and (not deal.isCommodity or (commodityPurchase and commodityPurchase.row == row
          and commodityPurchase.token == token))
        and dialog and dialog.row == row then
      dialog.primaryBtn:Disable()
      setDialogStatus(GC.L["no purchase confirmation received. Cancel and retry"])
      GC.Sniper._MarkStuck(row, token)
    end
  end)
end

-- ---------------------------------------------------------------------------
-- Task-3 buy-after-scan requery: the FIRST Buy click on a `.stale` (full-scan) deal never
-- arms straight off the scan snapshot. openDialog pins the row ("requerying") and disables
-- the dialog's primary button, issues a fresh driver.sendSearch(itemID) (guarding the item
-- key not being cached yet -- see GC.Sniper.OnItemKeyInfo below), and waits for the matching
-- search-results event. finishRequery() then either hands the row a real, non-stale live
-- deal and calls armReady (dialog numbers refresh from the live quote, primary button
-- enables as "Buy" -- the very NEXT click is the real purchase call, exactly like a
-- watchlist deal) or gives up gracefully (Fix 3: showGoneState -- the dialog stays open with
-- a "Gone" explanation instead of flashing shut, row unpinned). No C_AuctionHouse purchase
-- call is ever reached from this path -- only
-- PlaceBid/StartCommoditiesPurchase/ConfirmCommoditiesPurchase inside onDialogPrimaryClick
-- complete a purchase, unchanged.
-- ---------------------------------------------------------------------------

-- Issues the fresh live query for a requery, but ONLY when the throttle system is ready.
-- SendSearchQuery silently no-ops while IsThrottledMessageSystemReady() is false -- which it
-- routinely is for a beat right after a Full Scan (the scan's own browse paging saturates
-- the throttle) -- so if we're not ready, park the itemID in pendingRequerySend and let
-- GC.Sniper.OnThrottleReady flush it. The 8s requery timeout remains the ultimate fallback.
local function isCurrentRequeryAttempt(attempt)
  return attempt and awaitingRequery[attempt.itemID] == attempt
    and attempt.row.purchaseStage == "requerying"
    and attempt.row.purchaseToken == attempt.token
    and attempt.row.deal == attempt.deal
end

--
-- Caps fixes 4a, round 2: parked too while a keys batch is unanswered -- the caps poll the Deals
-- boards, so one is out often. Sent on top of it the Check comes back empty ("listing gone", the
-- row deleted) and takes the batch's answer with it. The batch's own answer brings the next turn
-- (its fold's deferred OnThrottleReady), where step 1 sends it; the hold is bounded by
-- LIM.CHECK_HOLD_SECONDS, after which the batch is given up and the Check goes regardless.
--
-- The hold is the timer's to end, not a second reading of the clock (caps fixes 5i): GetTime() is
-- cached for the frame, so the arbiter the timer calls could read a hair under the hold, say "not
-- yet" -- and with no second timer and the batch lost, the Check sat parked to its eight-second
-- timeout and came back "gone". The timer marks the hold expired and step 1 honours the mark.
-- Armed once per attempt, from here or from step 1 -- whichever finds the batch out first.
function GC.Sniper._HoldCheck(attempt)
  if attempt.heldSince then return end
  attempt.heldSince = GetTime()
  if C_Timer and C_Timer.After then
    C_Timer.After(LIM.CHECK_HOLD_SECONDS, function()
      if pendingRequerySend[attempt.itemID] ~= attempt then return end
      attempt.holdExpired = true
      if driver.isReady() then GC.Sniper.OnThrottleReady() end
    end)
  end
end

local function issueRequerySearch(attempt)
  if not isCurrentRequeryAttempt(attempt) then return end
  local held = GC.Sniper._KeysOutstanding()
  if driver.isReady() and not held then
    -- The item's variant keys first, where they are owed: the search goes once they are in.
    local naming = not GC.Sniper._VersionKeyed(attempt.deal) and GC.Sniper._VariantsOwed(attempt.itemID)
      and GC.Sniper._SendNaming(attempt.itemID, attempt)
    if naming == "sent" then return end
    if naming == "wait" then pendingRequerySend[attempt.itemID] = attempt return end
    attempt.sent = true
    attempt.overBatch = GC.Sniper._OrphanLive()
    driver.sendSearch(attempt.itemID, attempt.deal)
    return
  end
  pendingRequerySend[attempt.itemID] = attempt
  if held then GC.Sniper._HoldCheck(attempt) end
end

-- An item's variant keys, learnt by its name. WoW: Forever files an item with random suffixes
-- ("... of the Eagle") under one key per suffix, and its bare key answers no lots at all: a Check
-- of Carving Knife asked 2140/11/0/0 three times and was told 0 lots each time, while Blizzard's
-- own pane asked 2140/11/14315/0 and got 119 (probe 08.11). A keys batch on the bare key names no
-- suffix either; a browse by the item's name names every one of them, with its cheapest price and
-- how many are up. So where the variants are owed (GC.Sniper._VariantsOwed: never on retail, see
-- UI/SniperFrame_Camelot.lua) the name goes first, and the search after it asks the cheapest
-- variant's own key (driver.variantKey, off GC.Sniper._NamedEntry).
GC.Sniper._named = GC.Sniper._named or {}

function GC.Sniper._VariantsOwed() return false end

-- Whether a row names the very key its Check searches (WoW: Forever's row of one version): nothing is
-- owed of its item's other keys then.
function GC.Sniper._VersionKeyed(deal)
  return type(deal) == "table" and deal.slot ~= nil and deal.keySuffix ~= nil
end

-- What the last browse by this item's name said, while it stands: an entry shaped like the key
-- polls' ({ itemID, variants = { { itemLevel, itemSuffix, battlePetSpeciesID, floor } } }), or nil
-- -- also when that browse found no lots of the item at all.
function GC.Sniper._NamedEntry(itemID)
  local named = GC.Sniper._named[itemID]
  if not named or GetTime() - named.at > LIM.NAMED_TTL_SECONDS then return nil end
  return named.entry
end

-- Whether a browse by this item's name has answered lately, lots or none.
function GC.Sniper._NamedFresh(itemID)
  local named = GC.Sniper._named[itemID]
  return named ~= nil and GetTime() - named.at <= LIM.NAMED_TTL_SECONDS
end

-- The item's name in the client's own language, the words its auction house is searched by.
function GC.Sniper._NameOf(itemID)
  local info = driver.getKeyInfo(itemID)
  local name = type(info) == "table" and info.itemName or nil
  if (type(name) ~= "string" or name == "") and C_Item and C_Item.GetItemNameByID then
    name = C_Item.GetItemNameByID(itemID)
  end
  return type(name) == "string" and name ~= "" and name or nil
end

-- A browse by name of ours is out and not yet answered.
function GC.Sniper._NamingBusy()
  local out = GC.Sniper._naming
  return out ~= nil and GetTime() - out.at <= LIM.NAMING_SECONDS
end

-- Sends the browse by the item's name, under the rules every browse of ours keeps. `attempt` is a
-- Check waiting on the answer, parked again once it lands (GC.Sniper._TakeNaming); a browse for
-- this same item already out takes it along. Answers:
--   "sent"  a browse for the item is out, and the Check waits on it;
--   "wait"  one cannot go yet -- the throttle, a keys batch, a scan paging, a browse still on the
--           wire (an abandoned pass's last page), another item's browse by name -- and every one of
--           those ends with an answer that brings the next turn;
--   nil     none will: the item has no name the client knows, or the list is the player's own
--           search, which nothing of ours writes over. The bare key is all there is then.
function GC.Sniper._SendNaming(itemID, attempt)
  if GC.Sniper._NamingBusy() then
    local out = GC.Sniper._naming
    if out.itemID ~= itemID then return "wait" end
    if attempt then out.attempt = attempt end
    return "sent"
  end
  local name = GC.Sniper._NameOf(itemID)
  if not name or GC.Sniper._BrowseOwned() then return nil end
  if GC.Sniper._browseOutAt and time() - GC.Sniper._browseOutAt <= LIM.SCAN_WATCHDOG_SECONDS then
    GC.Sniper._namingAfterBrowse = true -- its answer asks for the turn (GC.Sniper.OnBrowseResults)
    return "wait"
  end
  if not driver.isReady() or GC.Sniper._KeysOutstanding() or GC.Sniper._bookPass:IsPaging() then
    return "wait"
  end
  GC.Sniper._naming = { itemID = itemID, attempt = attempt, at = GetTime() }
  trace("naming: item " .. tostring(itemID))
  -- GoldCap's, not the player's: UI/AuctionHouseTab.lua's hook leaves Blizzard's pane alone for it.
  local tab = GC.AuctionHouseTab
  if tab then tab.addonBrowse = true end
  local order = Enum and Enum.AuctionHouseSortOrder
  C_AuctionHouse.SendBrowseQuery({ searchString = name, filters = {}, itemClassFilters = {},
    sorts = order and { { sortOrder = order.Price, reverseSort = false } } or {} })
  if tab then tab.addonBrowse = false end
  if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("naming") end
  GC.Sniper._browseOutAt = time()
  return "sent"
end

-- Lets go of the browse by name out, and parks the Check that waited on it to be asked again: a
-- message dropped (it may have been this one), the player's own search on the list.
function GC.Sniper._DropNaming()
  local out = GC.Sniper._naming
  if not out then return end
  GC.Sniper._naming = nil
  -- The browse marked out was this one (nothing else of ours browses while it is out).
  GC.Sniper._browseOutAt = nil
  local attempt = out.attempt
  if attempt and not attempt.sent and isCurrentRequeryAttempt(attempt) then
    pendingRequerySend[attempt.itemID] = attempt
  end
end

-- The answer to that browse: every key of the item with lots up, with its cheapest price, kept as
-- the variants driver.variantKey chooses from. A Check that waited on it is parked to search the
-- variant on the next ready turn. Returns whether the answer was taken.
function GC.Sniper._TakeNaming()
  local out = GC.Sniper._naming
  if not out then return false end
  if not GC.Sniper._NamingBusy() then
    GC.Sniper._naming = nil
    return false
  end
  -- A scan paging the list owns what lands on it: no browse by name goes while one pages, and the
  -- pass waits for one that is out (OnThrottleReady's passWants), so this is the pass's page.
  if GC.Sniper._bookPass:IsPaging() then return false end
  local browsed = C_AuctionHouse.GetBrowseResults() or {}
  -- A keys batch written off just before this browse went (the arbiter does that for a held Check)
  -- may answer first: its late answer is dropped, and this browse's own is still to come.
  if GC.Sniper._IsOrphanAnswer(browsed) then return true end
  local variants = {}
  for _, row in ipairs(browsed) do
    local key = type(row) == "table" and row.itemKey or nil
    if type(key) == "table" and key.itemID == out.itemID and (row.totalQuantity or 0) > 0
        and type(row.minPrice) == "number" then
      variants[#variants + 1] = { itemLevel = key.itemLevel or 0, itemSuffix = key.itemSuffix or 0,
        battlePetSpeciesID = key.battlePetSpeciesID or 0, floor = row.minPrice }
    end
  end
  GC.Sniper._naming = nil
  GC.Sniper._named[out.itemID] = { at = GetTime(),
    entry = #variants > 0 and { itemID = out.itemID, variants = variants } or nil }
  trace(("naming: item %s, %d keys with lots"):format(tostring(out.itemID), #variants))
  local attempt = out.attempt
  if attempt and not attempt.sent and isCurrentRequeryAttempt(attempt) then
    pendingRequerySend[attempt.itemID] = attempt
  end
  -- The ready tick may well have come before this answer did, and the quiet zone a Check opens
  -- holds back every other caller of the arbiter: the turn that sends the Check is asked for here.
  GC.Sniper._DeferTurn()
  return true
end

-- Final review S2 (ii): the deadline belongs to the ask that is out. A Check asked a second time
-- (finishRequery) gets a timeout of its own, and the first ask's lapses unheard.
local function scheduleRequeryTimeout(attempt)
  attempt.deadline = (attempt.deadline or 0) + 1
  local deadline = attempt.deadline
  C_Timer.After(LIM.REQUERY_TIMEOUT_SECONDS, function()
    if attempt.deadline ~= deadline then return end
    if isCurrentRequeryAttempt(attempt) then
      -- The server might still send an untagged result after this timeout. Fence it before
      -- returning the row to Check, so it cannot become a quote for a subsequent same-item
      -- click. The player can retry once that old result is consumed (or the AH is reset).
      local itemID = attempt.itemID
      awaitingRequery[itemID] = nil
      awaitingKeyInfo[itemID] = nil
      pendingRequerySend[itemID] = nil
      if attempt.sent then GC.Sniper._FenceDrain(itemID, attempt) end
      applyRequeryResult(attempt.row, itemID, nil)
      GC.Sniper._ResumePausedLiveRequery(attempt)
    end
  end)
end

local function finishRequery(attempt, liveDeal)
  if not isCurrentRequeryAttempt(attempt) then return end
  -- Final review S2 (ii): nothing came back for a Check that went out over a keys batch given up
  -- (attempt.overBatch) -- and a search sent over an unanswered batch comes back empty whatever
  -- is listed (GC.SellWalk.Advance, seen in game). Asked once more before the window
  -- says "gone" and the row comes down; the first answer has landed, so nothing is left to drain.
  if liveDeal == nil and attempt.overBatch and not attempt.retried then
    attempt.retried, attempt.overBatch, attempt.sent = true, nil, false
    scheduleRequeryTimeout(attempt)
    issueRequerySearch(attempt)
    return
  end
  local itemID = attempt.itemID
  awaitingRequery[itemID] = nil
  awaitingKeyInfo[itemID] = nil
  pendingRequerySend[itemID] = nil
  -- An unconfirmed tombstone that OnCommodityPriceUpdated stamped with this exact requery
  -- (row + token), or one laid before this Check started, is retired here rather than by its 20s
  -- timer; see _RetireFencedTombstone.
  GC.Sniper._RetireFencedTombstone(attempt)
  applyRequeryResult(attempt.row, itemID, liveDeal)
  GC.Sniper._ResumePausedLiveRequery(attempt)
end

-- Returns the attempt it registered, or nil when no query could be started (an older sent
-- search for this item still has to drain first). A caller that fences something on the new
-- attempt's token -- the requote tombstone below does -- has to be able to tell the two apart:
-- a fence stamped with a token no attempt carries is never consumed, and the tombstone then
-- refused every commodity Buy for its full drain window even after a fresh Check had answered.
-- `warming`: the search a hover sent for this very row and not yet answered (GC.Sniper._TakeWarm).
-- It is this Check's search then, and nothing more is sent.
local function startRequery(row, deal, warming)
  local itemID = deal.itemID
  local draining = GC.Sniper._DrainFence(itemID)
  if draining or awaitingRequery[itemID] then
    -- A prior sent search for this item must drain before any new authoritative Check can
    -- exist. Give only that drain case a distinct wait owner; the old result will clear ONLY
    -- this wait, never arm this row or revive a newer Check.
    if draining then
      row.purchaseToken = (row.purchaseToken or 0) + 1
      local wait = { row = row, itemID = itemID, token = row.purchaseToken, deal = deal, draining = draining }
      GC.Sniper._drainWaitRequery[itemID] = wait
      if GC.Sniper._pausedLiveRequery then GC.Sniper._pausedLiveRequery = wait end
    end
    row.purchaseStage = "check"
    row.purchaseDeal = nil
    -- Pinned while the window shows the row, as the branch below pins it (follow-up 2): the
    -- window still owns the item -- the player's Check is the next thing to happen to it, once
    -- the old answer drains -- so a cap ping for it is settled there, not rung over the window
    -- after the bell floor. Released here left the ring the floor was holding for the same lot to
    -- play late over the very window the player was reading (drainCapPings). Closing the window
    -- (abortRowPurchase -> resolvePurchase) or the Check that follows moves the pin on. No window
    -- on the row, nothing to own it: released, as before.
    activeItemID[itemID] = (dialog and dialog.row == row) or nil
    if dialog and dialog.row == row then
      dialog.primaryBtn:Enable()
      setPrimaryLabel(GC.L["Check"])
    end
    setDialogStatus(GC.L["waiting for previous search result to settle"], 1, 0.82, 0)
    if frame then frame.status:SetText(GC.L["waiting for previous search result to settle"]) end
    return nil
  end
  row.purchaseToken = (row.purchaseToken or 0) + 1
  -- `afterTombstone`: the unconfirmed tombstone already down when this Check started, if any --
  -- this Check's answer is proof enough to retire it (GC.Sniper._RetireFencedTombstone).
  local attempt = { row = row, itemID = itemID, token = row.purchaseToken, deal = deal, sent = false,
    afterTombstone = commodityDraining }
  -- Stop Live before registering or sending the authoritative Check. This comment used to claim
  -- Init.lua dispatches the scanner's throttle-ready hook first, which stopped being true once
  -- the slot arbiter (GC.Sniper.OnThrottleReady/_GrantWatchSlot) took over allocation: a parked
  -- Check now wins its slot outright through the arbiter regardless of this branch. `scanning`
  -- itself is permanently false besides -- the Live button that used to flip it true is gone
  -- (see the comment above GC.Sniper._ResumeLiveScanner) -- so the `elseif scanning` arm below
  -- is retained-but-unreachable, not removed: `scanning` is still read in several other places
  -- in this file (e.g. the pause/resume pair the Check requery path calls unconditionally), and
  -- restoring Live means restoring one function and one button, not untangling those reads.
  if GC.Sniper._pausedLiveRequery then
    -- A replacement Check is already taking over a paused dialog session. Preserve the
    -- original user's Live intent but hand ownership to the new immutable attempt.
    GC.Sniper._pausedLiveRequery = attempt
  elseif scanning then
    stopScanning()
    GC.Sniper._pausedLiveRequery = attempt
  end
  row.purchaseStage = "requerying"
  row.purchaseDeal = nil
  activeItemID[itemID] = true
  if refreshQtyRow then refreshQtyRow() end -- Fix 2: "requerying" is not "ready" -- box/quick-fill grey out until the live requote lands
  if frame then frame.status:SetText(GC.L["checking live price..."]) end

  awaitingRequery[itemID] = attempt
  scheduleRequeryTimeout(attempt)
  if warming then
    attempt.sent, attempt.overBatch = true, warming.overBatch
    -- It went out before any tombstone now down: a hover sends nothing over one. Its answer says
    -- nothing about the purchase cancelled since, whose late quote may still be on its way.
    attempt.afterTombstone = nil
    return attempt
  end

  -- Guard against the item key not being cached: GetItemKeyInfo (via driver.getKeyInfo) can
  -- return nil for an itemID nothing has queried yet this session. When it does, wait for
  -- ITEM_KEY_ITEM_INFO_RECEIVED (GC.Sniper.OnItemKeyInfo below) and retry once from there,
  -- rather than calling driver.sendSearch on a key WoW hasn't resolved yet.
  if driver.getKeyInfo(itemID) then
    issueRequerySearch(attempt)
  else
    awaitingKeyInfo[itemID] = attempt
  end
  return attempt
end

-- ---------------------------------------------------------------------------
-- Task 8: hover pre-warm of the buy requery (spec §4). Row OnEnter (see createRow's OnEnter
-- below) calls maybeStartPrewarm(self.deal) on every hover; this issues the SAME live query
-- startRequery would for a `.stale` deal, but into resolvePrewarm instead of finishRequery --
-- the result lands on deal.prewarm and NOTHING here ever opens, arms, or otherwise touches the
-- row/dialog. openDialog (below) is the only consumer: a fresh (<= LIM.PREWARM_TTL_SECONDS old)
-- deal.prewarm lets it skip straight to applyRequeryResult instead of calling startRequery, so
-- the dialog opens already armed. A stale/absent cache falls back to today's flow unchanged.
-- ---------------------------------------------------------------------------

-- Deliberately does NOT park behind pendingRequerySend the way issueRequerySearch does: a
-- pre-warm that missed its throttle window is worth nothing later that a fresh one issued on
-- the next hover wouldn't do better, and letting it queue would risk a parked pre-warm send
-- winning a throttle slot the T7 OnThrottleReady flush order reserves for scan traffic /
-- pendingRequerySend first -- simplest and safest is: not ready right now -> skip, hovering
-- again retries.
-- `auto` marks the background-verification caller (tickAutoVerify below). It relaxes exactly
-- one guard: the `.stale` requirement, which exists because a hover pre-warm is only ever
-- useful to openDialog's own stale-deal shortcut. Background verification wants a verdict for
-- whatever the player is looking at, stale or not. Relaxed explicitly rather than by deleting
-- the guard: today every deal on the board comes from the full scan and is therefore stale, so
-- deleting it would look correct and quietly make the auto path depend on that staying true.
--
-- **Returns true only if a query actually went out.** Eleven of the twelve paths through this
-- function are declines, and two of them never clear on their own: an item whose key the
-- client has not cached (a pre-warm may not chase ITEM_KEY_ITEM_INFO_RECEIVED the way
-- startRequery does) and one parked behind the untagged-result drain fence. A caller that
-- cannot tell "sent" from "declined" treats a permanently unsendable row as work in progress
-- -- which is exactly how one bad row at the top of the list starved every row beneath it.
local function maybeStartPrewarm(deal, auto, find)
  if not deal then return end
  if not auto and not deal.stale then return end -- hover pre-warm only helps the two-click full-scan flow
  if not ahOpen then return end -- fix round 1 M-3: no AH session live (window can stay open/re-shown via /goldcap with leftover deals after AH close) -- nothing to query against
  -- fix round 1 I-3: re-hovering a deal with a still-fresh cache has nothing to gain from a second
  -- query -- unless, for a hover on WoW: Forever, other searches have gone since: BUY in the list
  -- bids only on a lot whose search is still the client's last (GC.Sniper._PrewarmLatest).
  if deal.prewarm and (GetTime() - deal.prewarm.at) <= LIM.PREWARM_TTL_SECONDS
      and (auto or GC.Sniper._PrewarmLatest(deal.prewarm)) then return end
  if activeItemID[deal.itemID] then return end -- a purchase (or its own live dialog requery) is already in flight for this item
  -- Final fix wave (item 2), coordinator ruling restoring spec §4: gate narrowed from
  -- GC.Sniper.IsBusy() (which also covered a paging Full Scan) to purchase traffic ONLY --
  -- the quiet zone is open while a purchase attempt is mid-flight server-side (armed/
  -- requerying/buying/confirming on some row, not necessarily this one), so a pre-warm still
  -- never competes with a real buy requery on the shared throttled message system. Pre-warm
  -- MAY fire during a scan now: it's ready-gated (driver.isReady() below, plus the "one
  -- pre-warm in flight globally" slot), so at worst it costs the scan a single browse-page
  -- throttle slot for one cycle -- a one-cycle pagination delay, not starvation.
  if GC.Sniper.IsPurchaseQuiet() then return end
  if prewarmAttempt then return end -- one pre-warm in flight globally
  -- Caps fixes 4a, round 1: never over an unanswered keys batch -- see canDrillNow. Here as well
  -- as there because this is the one sender the drill, the verify walk and a hover all reach.
  if GC.Sniper._KeysOutstanding() then return end
  -- WoW: Forever, for the player's own next deal alone: right after a buy the search goes in place of
  -- the message the client holds back for itself (UI/SniperFrame_Camelot.lua's _refreshHeld).
  local ahead = not auto and GC.Sniper._refreshHeld or nil
  if not ahead and not driver.isReady() then return end -- never parks -- see comment above

  local itemID = deal.itemID
  if GC.Sniper._DrainFence(itemID) then return end -- an old untagged result must drain first
  -- Same item-key-not-cached guard startRequery uses, but pre-warm just skips instead of
  -- chasing ITEM_KEY_ITEM_INFO_RECEIVED -- this is a best-effort warm, not a purchase the
  -- player is blocked on; the dialog's own startRequery fallback still does the real,
  -- patient wait if the player clicks Buy before the key is ever resolved.
  if not driver.getKeyInfo(itemID) then return end
  -- The last gate before the query goes out, and the only one that costs anything: under a
  -- throttle flag that has stopped changing, this is the addon's forced send for the window,
  -- and the Sell tab's pricing walk gets its own. Asked HERE rather than beside the isReady
  -- read above so a decline further up (a cached warm, an uncached key) never spends it.
  if not ahead and driver.claimSend and not driver.claimSend() then return end
  -- The item's variant keys first, where they are owed (GC.Sniper._VariantsOwed): this turn is the
  -- browse by its name, and the next one searches the variant it names. Searched on its bare key,
  -- an item filed under one key per suffix comes back with no lots, and the row reads "gone".
  if not GC.Sniper._VersionKeyed(deal) and GC.Sniper._VariantsOwed(itemID) then
    if ahead then return end -- a browse waits for a turn of its own
    return GC.Sniper._SendNaming(itemID) == "sent"
  end

  prewarmToken = prewarmToken + 1
  -- `find`: the check of something AUTO found (a drill, the gear loop's), counted when it answers.
  -- `auto`: a background Check (the verify walk's, the gear loop's), never a hover.
  -- `overBatch`: as a Check's own (issueRequerySearch), for a click that takes this search over.
  local attempt = { itemID = itemID, token = prewarmToken, deal = deal, sent = true, find = find, auto = auto,
    overBatch = GC.Sniper._OrphanLive(), ahead = ahead }
  prewarmAttempt = attempt
  if ahead then GC.Sniper._refreshHeld = false end
  driver.sendSearch(itemID, deal)
  -- Which of the client's searches was this one (WoW: Forever counts them; nil on retail).
  attempt.seq = GC.Sniper._searchSeq

  -- Ultimate fallback so a pre-warm that never gets a matching event (or one whose deal was
  -- superseded before it landed) can't wedge the "one in flight globally" slot shut forever.
  C_Timer.After(LIM.REQUERY_TIMEOUT_SECONDS, function()
    if prewarmAttempt == attempt then
      prewarmAttempt = nil
      GC.Sniper._FenceDrain(itemID, attempt)
    end
  end)
  return true
end

-- A live Check of a row something has just found, the background walk's own way: no dialog, no
-- purchase call. Whether a query went out. (WoW: Forever's gear loop, UI/SniperGearLoop_Camelot.lua.)
function GC.Sniper._CheckNow(deal) return maybeStartPrewarm(deal, true, true) == true end

-- The auction house is free again and a search sent ahead (maybeStartPrewarm's `ahead`) has no
-- answer: it was the one thrown away, and is asked again, in its turn. WoW: Forever's.
function GC.Sniper._AheadLost()
  local lost = prewarmAttempt
  if not (lost and lost.ahead) then return end
  prewarmAttempt = nil
  local row = GC.Sniper._AimRow()
  if row and row.deal and GC.Sniper._RowKey(row.deal) == GC.Sniper._RowKey(lost.deal) then GC.Sniper._HoverPrewarm(row) end
end

-- Whether a search for the row `deal` is on has gone out and is not answered yet.
function GC.Sniper._Warming(deal)
  return prewarmAttempt ~= nil and GC.Sniper._RowKey(prewarmAttempt.deal) == GC.Sniper._RowKey(deal)
    and GC.Sniper._VersionKeyed(prewarmAttempt.deal) == GC.Sniper._VersionKeyed(deal)
end

-- A row's hover pre-warm (its OnEnter). Caps fixes 4a, round 2: one refused only because a keys
-- batch was out is owed, and asked again on the first arbiter turn after the batch is gone
-- (GC.Sniper.OnThrottleReady calls this with no row) -- if the pointer is still on that row.
-- OnEnter fires once; without this the warm was simply lost, and the first click paid for it.
-- Returns whether a query went out.
function GC.Sniper._HoverPrewarm(row)
  GC.Sniper._AwaitTurn(nil) -- its own search is not held back by the hold it asks for
  if row == nil then
    row = GC.Sniper._hoverOwed
    if not row or GC.Sniper._KeysOutstanding() then return false end
    GC.Sniper._hoverOwed = nil
    if GC.Sniper._AimRow() ~= row or not row.deal or not (row.IsVisible and row:IsVisible()) then return false end
  elseif GC.Sniper._oneClickRows then
    GC.Sniper._warmRow = row -- GC.Sniper._PointerRow
    GC.Sniper._warmItem = row.deal and GC.Sniper._RowKey(row.deal) -- GC.Sniper._TickOneClick
  end
  if not row.deal then return false end
  -- AUTO's turn: GC.Sniper._TickOneClick asks again once it is over, or the pointer is on BUY.
  if GC.Sniper._bidNeedsItsSearch and not GC.Sniper._PressDue(row) and not GC.Sniper._RowsMayHold() then
    GC.Sniper._warmItem = nil
    return false
  end
  if maybeStartPrewarm(row.deal) then
    GC.Sniper._hoverOwed = nil
    return true
  end
  if GC.Sniper._KeysOutstanding() then
    GC.Sniper._hoverOwed = row
    GC.Sniper._AwaitTurn(row)
  elseif GC.Sniper._oneClickRows and GC.Sniper._OneClickOn() then
    -- WoW: Forever: BUY in the list bids at once on a lot a hover has just checked
    -- (GC.Sniper._OneClick), so a hover refused for any reason -- the throttle, another Check in
    -- flight -- is owed too, and goes on the arbiter's next turn ahead of AUTO's own traffic. Not
    -- while its answer stands as the client's last search: that one is asked nothing more.
    -- Nor one waiting on the item's name: that browse waits for AUTO's class to be read, and a turn
    -- spent asking would claim the send for nothing.
    local warm = row.deal.prewarm
    if not (warm and GetTime() - warm.at <= LIM.PREWARM_TTL_SECONDS and GC.Sniper._PrewarmLatest(warm))
        and (GC.Sniper._VersionKeyed(row.deal) or not GC.Sniper._VariantsOwed(row.deal.itemID)) then
      GC.Sniper._hoverOwed = row
      -- Refused with the auction house free, it is not a turn it lacks, and nobody waits for it.
      if prewarmAttempt or not driver.isReady() then GC.Sniper._AwaitTurn(row) end
    end
  end
  return false
end

-- Records what the live query just said about `deal`, re-renders the list around it, and rings
-- once on the transition into buyable.
--
-- `data` is exactly the liveDeal shape finishRequery/applyRequeryResult consume, so `buyable`
-- here is armReady's own gate verbatim (SAFE + buyable + commodity) -- one place decides what
-- "you can buy this" means, and this is not a second one. nil data means the listing is gone.
--
-- Called from every pre-warm landing, hover ones included: a hover already pays for the query,
-- so there is no reason for it not to leave a verdict behind.
-- `manual` marks a verdict the player asked for by clicking Check, and it changes two things.
--
-- It does not ring: the ping exists to say "something became buyable while you were not
-- looking", and somebody reading the dialog they just opened is looking.
--
-- And the row is not pruned from the list while the player is reading the answer, however the
-- Check turned out. Answering "what about this one?" by making it disappear is not an answer --
-- the row stays, wearing the engine's own word for the refusal. It survives the background
-- walk's own re-checks (a kept row is still on screen, so it still gets re-checked) but not a
-- price change: a new asking price is a new question, and nobody has asked it yet. Nor does it
-- survive the player leaving the pane (GC.Sniper._LeavePane): kept for good, every refused
-- Check left an AVOID row behind, and in game 2026-09-23 half the board was them.
stampVerdict = function(deal, data, manual, background)
  if not deal or not deal.itemID then return end
  local stood = verdictFor(deal)
  -- The one place the table grows, so the one place it is trimmed: a refusal past
  -- LIM.REFUSAL_TTL_SECONDS is let go whether or not its item is still on the board to read it.
  local now = GetTime()
  for itemID, v in pairs(verdicts) do
    if GC.Sniper._RefusalLapsed(v, now) then verdicts[itemID] = nil end
  end
  local previous = verdicts[GC.Sniper._RowKey(deal)]
  local samePrice = previous and previous.unitPrice == deal.unitPrice
  -- A buy, for the bell: SAFE, or a lot the Check would buy (GC.BoardRows.Bucket's BUY).
  local wasBuyable = samePrice and (previous.buyable or (previous.unverified and GC.BoardRows.Bucket(previous) == "BUY"))
  local kept = manual or (samePrice and previous.manual) or nil
  local decision = data and data.decision
  local buyable = (decision and decision.buyable and decision.status == "SAFE"
    and data.isCommodity) and true or false
  -- Sniper phase 2: a realm lot the check found under its region reference. It is not buyable
  -- and never will be -- nothing measures how fast a realm item sells -- but it was not
  -- REFUSED either, and the refused-rows filter below must not treat it as one. Without this
  -- flag every realm row disappeared from the board the moment its own check came back, which
  -- is the one moment it finally had something to say.
  local unverified = (decision and decision.candidate and decision.status == "WATCH") and true or nil
  local status, reason, token
  if not data then
    status, reason, token = "Gone", GC.L["listing gone: bought out or repriced"], "gone"
  else
    status = decision and decision.status or "WATCH"
    token = decision and decision.reasons and decision.reasons[1]
    reason = GC.SniperDecision.ReasonText(token or "live_verification_required")
  end
  verdicts[GC.Sniper._RowKey(deal)] = {
    unitPrice = deal.unitPrice, at = GetTime(), manual = kept,
    buyable = buyable, unverified = unverified, status = status, reason = reason, code = token,
    stressProfit = data and data.decision and data.decision.stressProfit,
    est = deal.estProfit or deal.profit or 0, -- what the row stood at then (GC.BoardRows.OrderProfit)
    -- The rest of the buy the check planned, so the row shows that buy and not discovery's
    -- guess at it (GC.BoardRows.Figures): how many, and what they cost across the levels.
    quantity = decision and decision.quantity, entryTotal = decision and decision.entryTotal,
    -- Live price caps, addon task 6: carried through so GC.BoardRows.Bucket/Label (read off
    -- THIS table, not off `decision` directly -- see verdictFor) can rank/label a cap row ahead
    -- of an ordinary SAFE/WATCH one. GC.Caps.DecideRealm/DecideCommodity both set it.
    cap = decision and decision.cap or nil,
    -- A followed group's cap (GC.Caps decisions carry it): the chip reads GROUP.
    followed = decision and decision.followed or nil,
    -- What the buy needs, when the wallet limit alone refused it (SniperDecision.Evaluate):
    -- renderList keeps the row, GC.BoardRows labels it "needs <gold>".
    needsGold = decision and decision.needsGold or nil,
    -- Refused for the player's own minimum profit: forgotten when a setting changes
    -- (GC.Sniper.OnSettingsChanged), so a minimum brought down does not leave the row hidden.
    underMinimum = token == "profit_below_minimum" or nil,
    -- A gear flip waiting for the gear loop's next read of its class (SniperDecision's
    -- market_unread): renderList keeps the row for the Check after that read.
    waiting = decision and decision.waiting or nil,
    -- WoW: Forever's kind and an item's sales a day: a lot whose resale they measure is a buy on
    -- the board (GC.BoardRows.Bucket's BUY).
    forever = decision and decision.forever or nil, perDay = decision and decision.perDay or nil,
    -- The cheapest levels this check read, for the check panel's ladder when it opens on this
    -- verdict after the book itself has gone (dialog.bookLevels is the panel's, and cleared).
    levels = data and GC.Sniper._KeepLevels(data.levels) or nil,
  }
  -- `background`: nobody pressed for this answer. A refusal then leaves the row where it is until the
  -- others go too (Core/BoardHold.lua); one the player's own press got takes it off at once, for the next
  -- deal to come up under the pointer. One the board had already hidden stays hidden.
  if GC.BoardHold then
    local key = GC.Sniper._RowKey(deal)
    if not (background and refusedByCheck(deal, verdicts[key])) then
      GC.BoardHold.Drop(key)
    elseif not refusedByCheck(deal, stood) then
      GC.BoardHold.Put(key, now, stood, previous)
    end
  end
  refreshRows()

  -- A row leaving the board has to account for itself where the player is looking. The count on
  -- the toolbar toggle is the standing answer, but it is a number on a button nobody watches,
  -- and refusals do not arrive evenly: the walk competes for one throttled slot, so a run of
  -- them lands together and the list visibly shortens with nothing on screen explaining it.
  -- Reported here, at the one place a verdict is ever recorded, rather than from renderList --
  -- that runs on hover and on every repaint, and a status line that fires on hover would say
  -- this over and over about rows that left minutes ago. `manual` is excluded because a Check
  -- the player ran themselves does not remove its own row while they read it (see this
  -- function's own contract) and announcing a removal that did not happen is its own lie; the
  -- row leaves when the player leaves its pane, which is their own doing. refreshRows above has
  -- already recomputed refusedCount, so the number quoted is the one the toggle is about to show.
  -- A row still in its place says it as it goes (GC.Sniper._TickLeaving).
  if not manual and not buyable and not unverified and not (decision and (decision.needsGold or decision.waiting))
      and not isPinned(deal.itemID) and not GC.Sniper._Leaving(deal) then
    GC.Sniper._SayHidden()
  end

  local buys = buyable or (unverified and GC.BoardRows.Bucket(verdicts[GC.Sniper._RowKey(deal)]) == "BUY")
  if manual or not buys or wasBuyable then return end -- ping the transition only, never every re-check
  -- Final review I6: a cap decision rings through drainCapPings instead (the cap branch of
  -- evaluateLiveCommodityDeal/evaluateLiveItemDeal queues the deal into pendingCapPings, and it
  -- rings once its row is on screen). A commodity cap decision is SAFE and buyable, so without
  -- this the same opportunity rang twice -- two different bells for one price. The cap ring
  -- observes the same per-item floor this one does; see drainCapPings.
  if decision and decision.cap then return end
  -- Per ITEM, never a global mute. A watched item whose floor is reset every few seconds is a
  -- real sequence of opportunities and every one of them still SHOWS -- but a bell every five
  -- seconds stops carrying information, and two different items must never silence each other.
  local key = GC.Sniper._RowKey(deal)
  local rang = GC.Sniper._rangAt[key]
  if rang and (GetTime() - rang) < LIM.RING_FLOOR_SECONDS then return end
  GC.Sniper._rangAt[key] = GetTime()
  -- Find the row by the SAME key the verdict itself is filed under -- item and asking price --
  -- and NOT by table identity the way pingNewHotDeals does. That difference is the whole bug
  -- behind "the Buy button appeared but it never made a sound": identity is right for a HOT
  -- ping, which fires within one merge of the tables it was handed, but a verdict outlives the
  -- table it was measured on. Streaming re-evaluates on every browse page and MergeDeals
  -- splices in FRESH tables each time, so by the time a query came back the row was usually
  -- carrying an equal-but-different table, no row matched, and the ping was dropped on the
  -- floor. Row-not-on-screen must still mean no sound -- a ping with nothing to look at is
  -- noise -- but "not on screen" has to mean what the player sees, not what Lua allocated.
  for i = 1, #rows do
    local row = rows[i]
    if row.deal and GC.Sniper._RowKey(row.deal) == key
        and row.deal.unitPrice == deal.unitPrice and row:IsShown() then
      flashRow(row)
      -- A deal: the item is looked at more often for a while (GC.Sniper._hot). A lot is not: its
      -- Check is the gear loop's.
      if buyable and GC.Sniper._hot then GC.Sniper._hot:Mark(deal.itemID) end
      -- The player's pick (UI/DealSound.lua); it was always the raid's ready check, at the
      -- master volume, until players asked for a quieter one (owner, 2026-11-23). A lot rings
      -- no more often than WoW: Forever's gear loop lets it (GC.Sniper._GearRingDue).
      local sniper = GC.db and GC.db.settings and GC.db.settings.sniper
      if GC.DealSound and sniper and (buyable or GC.Sniper._GearRingDue(sniper)) then GC.DealSound.Ring(sniper) end
      return
    end
  end
end

-- How many rows the live check has taken off the board, on the status line. Not over a full scan: Auto's
-- checks go on under it, and this note, said again with every one of them, held the line the scan's own
-- words belong on.
function GC.Sniper._SayHidden()
  if refusedCount == 0 or (GC.ForeverScan and GC.ForeverScan.Running and GC.ForeverScan.Running()) then return end
  GC.Sniper._hiddenShown = (GC.L["%d hidden: the live check refused them"]):format(refusedCount)
  setStatus(GC.Sniper._hiddenShown, 4)
end

-- Whether a deal on the screen still waits for its first answer: one the walk or the drill has in hand.
function GC.Sniper._AwaitsAnswer()
  local pending = GC.Sniper._pendingRows or {}
  for i = 1, #rows do
    local deal = rows[i].deal
    if deal and not deal.kind and pending[GC.Sniper._RowKey(deal)] and not verdictFor(deal)
        and GC.Sniper._RowOnScreen(rows[i]) then
      return true
    end
  end
  return false
end

-- The refused rows still in their places leave together (Core/BoardHold.lua), on the auction house's
-- clock; at once when nobody is looking at the board.
function GC.Sniper._TickLeaving()
  local hold = GC.BoardHold
  if not (hold and hold.Any()) then return end
  local seen = view == "deals" and frame ~= nil and frame:IsVisible()
  if seen and not hold.Due(GetTime(), GC.Sniper._AwaitsAnswer()) then return end
  local gone = seen and not showRefused()
  hold.Clear()
  refreshRows()
  if gone then GC.Sniper._SayHidden() end
end

-- The player has left the pane that showed `deal`'s Check -- closed it, or opened another row.
-- The keep stampVerdict gave that Check ends here, so from now on its verdict is filed like any
-- background one: a refusal hides with the rest and is counted in the toolbar's HIDDEN, a Buy
-- keeps its own two-minute rule. The answer stayed readable for as long as the pane was open.
-- A row the player watches (a pin) keeps showing its verdict all the same -- renderList exempts
-- pins from the refused-rows filter outright. Returns whether there was a keep to let go of, so
-- a caller with no render of its own ahead knows to ask for one. A field, not a local: this
-- chunk sits near its 200-local ceiling.
function GC.Sniper._LeavePane(deal)
  local v = deal and deal.itemID and verdicts[GC.Sniper._RowKey(deal)]
  if not (v and v.manual) then return false end
  v.manual = nil
  return true
end

-- The pre-warm result landing (or failing to materialize into a live deal): stamps
-- deal.prewarm on the EXACT deal table maybeStartPrewarm captured, records the verdict, and
-- releases the "one in flight" slot. `data` mirrors exactly what finishRequery's own `liveDeal`
-- argument would be for the same event -- nil means "gone / price changed", handled identically
-- by applyRequeryResult whenever this cache gets consumed.
--
-- Never touches row.purchaseStage/activeItemID/the dialog -- that is still the entire point of
-- this being a separate path from finishRequery. stampVerdict below it re-renders the list,
-- which is a read of the same purchase state, never a write to it.
-- Whether a background answer still stands for the click (openDialog). A gear flip's weighed the
-- lots the gear loop had read of the item's other keys, and whether it had read them lately
-- (evaluateLiveItemDeal's `otherKey`, `fresh`): once either has changed, the click sends a Check of
-- its own. A refusal that waits for that read is a gear flip's too. A piece whose search read its
-- whole market (`oneKey`) never weighed that freshness, so it does not count for it. Nor does an
-- answer naming a lot the auction house has refused as gone since (GC.Sniper._LotDead): the window
-- Checks again and BUY in the list opens it, and that Check passes the lot over.
function GC.Sniper._PrewarmStands(itemID, data)
  local decision = type(data) == "table" and data.decision
  local candidate = type(decision) == "table" and decision.candidate
  if type(candidate) == "table" and GC.Sniper._LotDead(candidate.auctionID) then return false end
  if not (type(decision) == "table" and (decision.forever == "gearflip" or decision.waiting)) then return true end
  return GC.Sniper._GearOtherKeyFloor(itemID, data.searched) == data.otherKey
    and (data.oneKey == true or GC.Sniper._GearMarketFresh(itemID) == data.fresh)
end

local function resolvePrewarm(itemID, data)
  local attempt = prewarmAttempt
  if not attempt or attempt.itemID ~= itemID then return end
  local deal = attempt.deal
  prewarmAttempt = nil
  -- A WoW: Forever row's first background Check is counted by its board, once per appearance,
  -- whether the walk or the gear loop asked; any other is counted when it is the check of a find.
  -- That answer, when it is a buy, is a deal (DEALS' AUTO readout, Core/AutoReadout.lua).
  local counted = false
  if deal and deal.forever and GC.ForeverDeals and GC.ForeverDeals.Checked then
    counted = attempt.auto and GC.ForeverDeals.Checked(GC.Sniper._RowKey(deal)) or false
  elseif attempt.find and GC.AutoReadout then
    GC.AutoReadout.Note("checked")
    counted = true
  end
  if not deal then return end
  deal.prewarm = { data = data, at = GetTime(), token = attempt.token, seq = attempt.seq }
  -- WoW: Forever: a press on BUY in the list that waits for this answer has it before the verdict
  -- redraws the board: a lot that is gone is said in the buy window, not by its row leaving.
  local opened = GC.Sniper._AimAnswered and GC.Sniper._AimAnswered(deal)
  -- Final review I1: a cap decision has already filed its own verdict, against the deal the cap
  -- BUILT (evaluateLiveItemDeal/evaluateLiveCommodityDeal). `deal` here is whatever the drill
  -- was started from -- for a queued cap hit, a bare { itemID, unitPrice = hit.floor } stand-in
  -- at the browse floor -- so stamping it again would overwrite the row's verdict with one
  -- filed under a price nothing on the board is asking. The pre-warm cache above is still set:
  -- that is keyed by the attempt, not by price.
  -- The row the player is pointing at is asked about for them: refused, it leaves at once, and the next deal
  -- comes up under the pointer. Kept in its place with the rest, it stood there pale, and the click already on
  -- its way opened the buy window on a lot that was gone (0.69.0).
  local aim = GC.Sniper._oneClickRows and GC.Sniper._AimRow() or nil
  local theirs = aim and aim.deal and GC.Sniper._RowKey(aim.deal) == GC.Sniper._RowKey(deal) or false
  if not opened and not (data and data.decision and data.decision.cap) then stampVerdict(deal, data, nil, not theirs) end
  -- The render above leaves the row under the cursor as it was, and BUY in the list, or the DEALS key,
  -- would buy at a price the row does not show.
  local under = GC.Sniper._oneClickRows and hoveredRow or nil
  if under and under.deal and GC.Sniper._RowKey(under.deal) == GC.Sniper._RowKey(deal) then
    GC.Sniper._RepaintRow(under)
  end
  -- The lightning mark comes up with the answer, not on its own next tick; and where the answer took
  -- the row off the board, the deal that came up under the pointer is next in line at once.
  if GC.Sniper._TickOneClick then GC.Sniper._TickOneClick() end
  if counted and data and GC.AutoReadout and GC.BoardRows.IsBuy(verdicts[GC.Sniper._RowKey(deal)]) then
    GC.AutoReadout.Note("deals")
  end
end

-- ---------------------------------------------------------------------------
-- Background verification. The player asked for automatic BUYING; that cannot be built and
-- deliberately is not. Purchase calls (StartCommoditiesPurchase, ConfirmCommoditiesPurchase,
-- PlaceBid) are protected: the client runs them only out of a hardware input handler, and
-- automating gameplay actions violates the Terms of Use besides
-- (spec/sniper_purchase_wiring_spec.lua asserts that statically, on purpose).
--
-- What IS buildable is everything except the final click. This runs the same live query a
-- Check runs, on the handful of rows the player is actually looking at, so the list carries
-- real verdicts instead of thirty identical Check clicks. The click that spends gold stays
-- exactly where it was.
-- ---------------------------------------------------------------------------
-- One step of the walk: pick the row that most needs a live look and spend one query on it.
-- Returns true only if a query actually went out, which is what makes it usable as a slot
-- consumer -- see GC.Sniper.OnThrottleReady, where "does the walk want this slot" is answered
-- by trying to take it. Deliberately does NOT gate on driver.isReady(): the arbiter calls this
-- from inside the throttle-ready handler, where readiness is the event's own premise, and
-- maybeStartPrewarm re-checks it anyway before sending.
-- Everything that makes the walk stand down no matter whose turn it is. Its own function
-- because BOTH entry points need it and they need it at different moments: the arbiter asks
-- before offering a slot, the ticker asks before spending its once-a-second turn -- and a
-- stood-down walk must not burn that turn, which is the whole reason this is checked ahead of
-- the clock rather than inside the walk.
local function verifyWalkStandsDown()
  -- Shared throttle budget: while the player is busy on Blizzard's own AH panes -- posting,
  -- buying a browse result, or reading their own search -- their click outranks this
  -- background walk.
  if GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy and GC.AuctionHouseTab.PlayerIsBusy() then return true end
  if not ahOpen then return true end
  if view ~= "deals" then return true end -- the Sell tab is up; verifying what nobody is reading just costs throttle
  if not frame or not frame:IsShown() then return true end
  if prewarmAttempt then return true end -- one query in flight globally, shared with the hover pre-warm
  if GC.Sniper.IsSearchCritical() then return true end -- a Check or a purchase owns the search slot
  if GC.Sniper._KeysOutstanding() then return true end -- see canDrillNow: never over a keys batch
  return false
end

-- The walk's slice of the board: the first LIM.VERIFY_TOP_ROWS rows that can become BUY --
-- commodities, and rows whose item key is not cached yet, which are treated as such until
-- known -- followed by the first LIM.VERIFY_TOP_ROWS realm rows (gear, pets, recipes). One
-- slice in plain board order used to serve both, and the moment realm rows joined the board
-- (0.9.0) their five-figure leads filled the top 24 outright: every commodity sat below the
-- cut, never got its first look, and the board showed no BUY for hours -- "it only finds
-- items now". A realm row can only ever verify to WATCH (armReady refuses it), so it must not
-- starve the rows the walk exists for; it still gets its facts, after them. Published as a
-- field rather than a new top-level local: this file is at its 200-local ceiling.
--
-- Since the two boards (0.9.2) the list handed in only ever holds ONE of the two kinds, so the
-- split below is no longer what saves the commodities -- the board switch is. It is kept
-- because it costs one already-cached lookup per row and because it is the cheaper guarantee
-- of the two: nothing here has to know which store the caller read.
function GC.Sniper._VerifySlice(list)
  local slice, realmRows = {}, {}
  local wallet
  for i = 1, #list do
    local deal = list[i]
    -- A row the wallet limit alone held back (its verdict's needsGold) takes no seat while the
    -- character's gold does not cover it: it ranks high on the board, and a low-gold character's
    -- top rows filled with buys it could not make, re-checked every two minutes, while the
    -- affordable deal beneath them never got its first look (review I-2). Gold arriving gives
    -- it a seat back -- and the walk's first claim (stepVerifyWalk, GC.Sniper.OnPlayerMoney).
    local v = verdicts[GC.Sniper._RowKey(deal)]
    local seated = true
    if v and v.needsGold and v.unitPrice == deal.unitPrice then
      wallet = wallet or GetMoney()
      seated = v.needsGold <= wallet
    elseif v and GC.Sniper._Leaving(deal) then
      seated = false -- on its way out: the row beneath takes its turn
    end
    if seated then
      -- `deal.isCommodity` is not an answer to "is this a commodity". Every row the scan puts on
      -- the board is built with isCommodity = false -- Core/FullScan.lua fills that field in as a
      -- constant, and so does the realm poll -- so reading it put EVERY row in the realm half and
      -- the split this function exists for never happened in the game at all. Only a live
      -- commodity check ever sets it TRUE (applyRequeryResult); anything else is unknown, and the
      -- client is asked instead. An item key the client has not cached yet answers nil, which
      -- counts as commodity-capable: a row must never be parked behind the gear on a fact nobody
      -- has yet.
      local info = deal.isCommodity ~= true and driver.getKeyInfo(deal.itemID) or nil
      local realm = info ~= nil and not info.isCommodity
      if realm then
        if #realmRows < LIM.VERIFY_TOP_ROWS then realmRows[#realmRows + 1] = deal end
      elseif #slice < LIM.VERIFY_TOP_ROWS then
        slice[#slice + 1] = deal
      end
    end
  end
  for i = 1, #realmRows do slice[#slice + 1] = realmRows[i] end
  return slice
end

-- How long verdict `v` stands before the walk asks about `deal` again. WoW: Forever's gear loop
-- answers a longer time for the rows whose lots it reads itself (UI/SniperGearLoop_Camelot.lua).
function GC.Sniper._RecheckSeconds(_deal, v)
  return v.status == "AVOID" and LIM.VERIFY_AVOID_INTERVAL_SECONDS or LIM.VERIFY_INTERVAL_SECONDS
end

local function stepVerifyWalk()
  if verifyWalkStandsDown() then return false end

  local now = GetTime()
  -- The slice the last render published (see renderList), not a fresh one: same list, none of
  -- the work. Only a walk that runs before anything has ever rendered builds its own.
  local list = GC.Sniper._verifySlice or GC.Sniper._VerifySlice(renderList())
  local limit = #list

  -- First of all, a row the wallet limit ALONE held back whose gold the character now holds
  -- (its verdict's needsGold). Gold arriving is the one change that turns it into a buy, so it
  -- goes to the front of the queue -- ahead of rows nothing has checked -- rather than waiting
  -- out a refusal's re-check interval. GC.Sniper.OnPlayerMoney also brings the walk forward.
  for i = 1, limit do
    local deal = list[i]
    local v = verdicts[GC.Sniper._RowKey(deal)]
    if v and v.needsGold and v.unitPrice == deal.unitPrice and not deal.pinPlaceholder
        and not GC.Sniper._IsWatched(deal.itemID) and v.needsGold <= GetMoney() then
      if maybeStartPrewarm(deal, true) then
        verifyWalkAt = now + LIM.VERIFY_WALK_SECONDS
        return true
      end
    end
  end

  -- Two passes over the SAME top-`limit` slice, in renderList()'s own order (best-first as of
  -- Commit 1's estProfit ranking). Pass 1 gives first claim on the walk's one query per tick to
  -- rows with no verdict at their current asking price -- never checked at all, or checked at a
  -- price that has since moved, which is the same "know nothing about this" state. Without this
  -- priority, an already-verified row sitting ahead of a brand-new one in the list could keep
  -- winning every tick's single slot forever, and the new row would never get its first look.
  -- Pass 2 only runs (finds anything) when pass 1 sent nothing, and covers rows that already
  -- carry a same-price verdict but are due for a recheck -- see the interval comment inside it.
  for i = 1, limit do
    local deal = list[i]
    -- Already covered by the watch loop, which re-reads its live book far more often than
    -- this walk could. Spending a slot here would buy nothing and starve an unwatched row.
    -- A placeholder is skipped too -- there is nothing to buy and its unitPrice may be 0, so
    -- verifying one would burn a search slot and stamp a verdict keyed to a meaningless price.
    if not GC.Sniper._IsWatched(deal.itemID) and not deal.pinPlaceholder then
      local v = verdicts[GC.Sniper._RowKey(deal)]
      if not (v and v.unitPrice == deal.unitPrice) then
        -- Stop on a query actually going out -- one per walk at most. A row that DECLINED to
        -- send is not progress and must not end the walk: its blocker may never clear (an
        -- uncached item key, the drain fence), and treating it as work in flight is what let one
        -- row at the top hold the whole list hostage. Move on and check the next one.
        if maybeStartPrewarm(deal, true) then
          verifyWalkAt = now + LIM.VERIFY_WALK_SECONDS
          return true
        end
      end
    end
  end
  for i = 1, limit do
    local deal = list[i]
    if not GC.Sniper._IsWatched(deal.itemID) and not deal.pinPlaceholder then
      -- Read `verdicts` directly rather than through verdictFor: re-checking is on its own
      -- cadence, and a refusal that verdictFor still honours is exactly the thing whose price
      -- may have moved underneath it since. Only reached for a row pass 1 already confirmed
      -- carries a same-price verdict (a mismatched or absent one would have sent above and
      -- returned) -- an AVOID verdict gets the long leash, everything else the normal one.
      local v = verdicts[GC.Sniper._RowKey(deal)]
      if v and v.unitPrice == deal.unitPrice then
        if (now - v.at) >= GC.Sniper._RecheckSeconds(deal, v) then
          if maybeStartPrewarm(deal, true) then
            verifyWalkAt = now + LIM.VERIFY_WALK_SECONDS
            return true
          end
        end
      end
    end
  end
  return false
end

-- The ticker path. The arbiter (GC.Sniper.OnThrottleReady) is where the walk gets its slot
-- while anything else is competing for one; this is what keeps it moving when nothing is --
-- an idle Auction House produces no throttle-ready traffic to ride on, and the walk still has
-- rows to cover. Readiness is checked BEFORE the once-a-second gate, deliberately: letting a
-- busy moment consume the walk's turn meant the turn was mostly spent at the one instant it
-- could do nothing, with the next opening a whole second away.
local function tickAutoVerify()
  -- Stand-down first, readiness second. The two used to be the other way round, which cost
  -- nothing while readiness was a plain read -- and everything while it was not: the old
  -- GC.Util.ThrottleReady spent a forced permit on being ASKED, so this line took the addon's
  -- one send under a stuck flag four times a second and then handed it to a walk that was
  -- standing down anyway. Nobody else got a turn. Readiness is now a pure read (see
  -- Core/Util.lua) and the permit is claimed where a query is actually issued.
  if verifyWalkStandsDown() then return end
  if not driver.isReady() then return end
  local now = GetTime()
  if now < verifyWalkAt then return end
  -- Stamped before the walk rather than after a successful send: the walk sorts and filters the
  -- whole deals list, and re-running that four times a second only to find nothing due is the
  -- cost this gate exists to avoid. Everything that could make the turn a waste has already
  -- been asked above, so what is being spent here is a turn the walk genuinely wanted.
  verifyWalkAt = now + LIM.VERIFY_WALK_SECONDS
  stepVerifyWalk()
end

-- PLAYER_MONEY (Core/Init.lua). Gold arriving is news for three things, and each hears it at once
-- rather than on its own clock:
--   * the "not enough gold" line, which a render repaints (refreshRows -> _PaintGoldLine);
--   * every row the wallet limit alone held back whose gold is now covered: the walk takes those
--     first (stepVerifyWalk), and runs on the next tick instead of waiting out its second;
--   * that row's pane, when it is open on the held Buy: it is asked again through its own Check
--     (startRequery), exactly what the pane's Check does. A Check, never a purchase -- Buy comes
--     back only if that Check approves it (applyRequeryResult -> armReady), and the purchase
--     stays in onDialogPrimaryClick.
-- A field, not a local: this chunk sits near its 200-local ceiling.
-- The open pane's Buy, held because only the wallet limit refused it (its decision's needsGold),
-- asked again the way its own Check asks -- a live Check, never a purchase. `covered` says
-- whether the needsGold it names still stands in the way.
local function askHeldPaneAgain(covered)
  local row = dialog and dialog.row
  local held = row and row.purchaseStage == "check" and row.decisionSnapshot or nil
  if held and held.needsGold and covered(held.needsGold) then
    dialog.primaryBtn:Disable()
    setPrimaryLabel(GC.L["Buy"])
    setDialogStatus(GC.L["checking live safety..."])
    startRequery(row, row.deal)
  end
end

function GC.Sniper.OnPlayerMoney()
  -- Nothing visible for a window nobody is looking at (review M-4): looting fires this over and
  -- over. The next render reads the gold when the window is shown, and so does the walk.
  if not (frame and frame:IsShown()) then return end
  local wallet = GetMoney()
  askHeldPaneAgain(function(needsGold) return needsGold <= wallet end)
  for _, v in pairs(verdicts) do
    if v.needsGold and v.needsGold <= wallet then
      verifyWalkAt = 0
      break
    end
  end
  refreshRows()
end

-- A saved setting changed (UI/SettingsFrame.lua). The gold a held row names was worked out at
-- the wallet share, units and floors the player had then, and gold arriving -- PLAYER_MONEY,
-- above -- was the only thing that asked such a row again: raise the share to get past a
-- "needs 40k" and nothing moved until the verdict aged out (review 2026-09-27). Those verdicts
-- are thrown away, which puts their rows back among the ones nothing has checked, and the walk
-- runs on the next tick; the open pane's held Buy is asked again at once.
function GC.Sniper.OnSettingsChanged()
  for itemID, v in pairs(verdicts) do
    if v.needsGold or v.underMinimum then verdicts[itemID] = nil end
  end
  verifyWalkAt = 0
  askHeldPaneAgain(function() return true end)
  if frame and frame:IsShown() then refreshRows() end
  -- A minimum changed here rebuilds the board in that repaint, not on the clock: said from here.
  GC.Sniper._NoteUnderMinimum(true)
end

-- Router functions the Init.lua event frame dispatches into.

function GC.Sniper.OnItemKeyInfo(itemID)
  local attempt = awaitingKeyInfo[itemID]
  if not attempt then return end -- not something Task-3 requery is waiting on for this item
  awaitingKeyInfo[itemID] = nil
  if not isCurrentRequeryAttempt(attempt) then return end

  if driver.getKeyInfo(itemID) then
    issueRequerySearch(attempt) -- retry: key is cached now; exact attempt owns the send
  else
    finishRequery(attempt, nil) -- still uncached after the retry -- give up gracefully
  end
end

-- Browse events fire for ANY browse query, not just this addon's Full Scan -- the sniper
-- window is standalone, so the player can open Blizzard's own Auction House browse tab
-- mid-scan. Guard on scanRunning so a manual browse never gets mistaken for scan progress
-- (and, symmetrically, never hijacks an in-flight scan's status/paging once ours already
-- claimed the running state).
-- Sniper phase 2: a keys batch answers on the SAME browse events a pass does, and replaces the
-- browse buffer with its own rows. While one is outstanding those rows belong to the poll, not
-- to a pass -- and the arbiter never grants a keys call while a pass is paging, so the two can
-- never be waiting on the same event. Both browse events are routed here rather than only the
-- documented one: if a client ever answers a keys call with the "added" event instead, the
-- poll still folds its results rather than silently stalling out for the whole session.
-- Whether a keys batch is still waiting for its browse event. Also where that wait is given
-- up: _keysBatch is dropped with it, because it is the list of items the fold treats as
-- "asked about" -- left behind, the NEXT fold (a later batch, or a browse page that arrives
-- after the timeout) reads a stale list and deletes realm rows nobody asked about this time.
function GC.Sniper._KeysOutstanding()
  local sentAt = GC.Sniper._keysAwaiting
  if not sentAt then return false end
  local owner = GC.Sniper._keysOwner
  -- The short allowance: the Sell and BUY tabs' own batches always, and every batch while one of
  -- those two tabs is on screen (see LIM.KEYS_SELL_TIMEOUT_SECONDS).
  local short = owner == "sell" or owner == "buy" or view == "sell" or view == "buy"
  local limit = short and LIM.KEYS_SELL_TIMEOUT_SECONDS or LIM.KEYS_TIMEOUT_SECONDS
  if (time() - sentAt) < limit then return true end
  GC.Sniper._WriteOffKeys("timeout")
  return false
end

-- Gives up on the keys batch that is out, whatever the reason -- its wait ran out, the client
-- said it dropped a message (OnThrottledMessageDropped), or a search of the player's own went out
-- on top of it (driver.sendSearch). Caps fixes 4a, round 1: one place, so all three do the same
-- two things beside clearing the wait.
--
-- A cap batch stamps the caps' pacing exactly as an answer does (GC.Sniper._CapsReleased): the
-- breath after it is owed to whoever sat through the wait, and a written-off LAST batch of a round
-- still starts the rest between rounds.
--
-- And what it asked about is remembered for a while as an ORPHAN. Written off is not proven gone:
-- the event carries no identity, so the answer may still come. Before the caps' poll no keys batch
-- was ever out on a board where Auto pages, but a cap batch is -- so a late answer, arriving after
-- the next pass has sent its query, was read as that pass's first page: a Commodities board
-- rebuilt from a hundred capped items. An answer that speaks only of the orphan's items is
-- recognised as the orphan's and swallowed (GC.Sniper._IsOrphanAnswer).
function GC.Sniper._WriteOffKeys(why)
  local owner, asked = GC.Sniper._keysOwner, GC.Sniper._keysBatch
  trace("keys: written off (" .. tostring(why) .. ", " .. tostring(owner) .. ")")
  if GC.BuyWaitDiag then
    GC.BuyWaitDiag.Note("keys", "written off", ("%s owner=%s after %ss"):format(tostring(why), tostring(owner),
      GC.Sniper._keysAwaiting and (time() - GC.Sniper._keysAwaiting) or "?"))
  end
  if owner == "caps" then
    GC.Sniper._CapsReleased(GC.Sniper._keysAwaiting)
    GC.Sniper._NoteCapBatch("given up (" .. tostring(why) .. ")", asked)
  end
  if type(asked) == "table" and #asked > 0 then
    local set = {}
    for i = 1, #asked do set[asked[i]] = true end
    GC.Sniper._keysOrphan = { asked = set, untilAt = GetTime() + LIM.KEYS_TIMEOUT_SECONDS }
  end
  GC.Sniper._keysAwaiting = nil
  GC.Sniper._keysBatch = nil
  GC.Sniper._keysOwner = nil
end

-- Whether a batch given up may still be answering: its orphan is kept (above) until its answer
-- has been recognised or LIM.KEYS_TIMEOUT_SECONDS have passed. A search sent meanwhile may meet
-- it at the auction house and come back empty (final review S2, finishRequery).
function GC.Sniper._OrphanLive()
  local orphan = GC.Sniper._keysOrphan
  return (orphan ~= nil and GetTime() < orphan.untilAt) or nil
end

-- Final review S2 (iii): the last few cap batches, newest first -- how long each took to answer,
-- or why it was given up -- for `/gc board`, so LIM.CAPS_BATCH_SIZE can be tuned on what the
-- client actually does. `asked` is the batch's own list.
function GC.Sniper._NoteCapBatch(outcome, asked)
  local log = GC.Sniper._capBatchLog or {}
  table.insert(log, 1, ("%s x%d"):format(outcome, type(asked) == "table" and #asked or 0))
  while #log > 8 do table.remove(log) end
  GC.Sniper._capBatchLog = log
end

-- Whether `browsed` is the late answer of the batch last written off: something came back, and
-- every row is about an item that batch asked for and `current` (the batch out now, if any, as a
-- set) did not. Consumes the orphan when it says yes. A pass's page is never mistaken for one: it
-- names items of four whole classes (or of everything), not a hundred the player picked.
function GC.Sniper._IsOrphanAnswer(browsed, current)
  local orphan = GC.Sniper._keysOrphan
  if not orphan then return false end
  if GetTime() >= orphan.untilAt then
    GC.Sniper._keysOrphan = nil
    return false
  end
  local any = false
  for i = 1, #(browsed or {}) do
    local key = browsed[i].itemKey
    local itemID = key and key.itemID
    if not (itemID and orphan.asked[itemID]) then return false end
    if current and current[itemID] then return false end
    any = true
  end
  if not any then return false end
  GC.Sniper._keysOrphan = nil
  trace("keys: late answer of a written-off batch, dropped")
  return true
end

-- The caps' poll has let go of the interlock -- an answer landed, or the batch was written off;
-- `sentAt` is when it went out (time()). Starts the breath it stands aside for, and after the
-- round's last batch the rest between rounds (see _TrySendCapBatch).
--
-- The breath is at least as long as the batch held the interlock, up to the Sell tab's eight
-- seconds. While a batch is out no background search of ours goes (canDrillNow, the verify walk,
-- the watch loop), so this is their time: a flat two seconds after an eight-second answer left
-- them a fifth of the round; this leaves them half of it or better, however slowly the auction
-- house answers.
function GC.Sniper._CapsReleased(sentAt)
  local now = GetTime()
  local held = type(sentAt) == "number" and (time() - sentAt) or 0
  GC.Sniper._capsLandedAt = now
  GC.Sniper._capsGap = math.min(LIM.KEYS_SELL_TIMEOUT_SECONDS,
    math.max(LIM.CAPS_BATCH_GAP_SECONDS, held))
  if not GC.Sniper._capPoll:HasPending() then GC.Sniper._capsRoundDoneAt = now end
end

-- One arbiter turn, a frame from now: what an answer that frees the keys interlock owes whoever it
-- kept waiting -- a parked Check, a queued drill, the next batch. Nothing of ours sends while a
-- batch is out, so no readiness event may come to bring that turn otherwise. Deferred rather than
-- called: the answer's own fold finishes first, and the arbiter still decides who goes.
function GC.Sniper._DeferTurn()
  if C_Timer and C_Timer.After then
    C_Timer.After(0, function() if GC.Sniper.OnThrottleReady then GC.Sniper.OnThrottleReady() end end)
  end
end

-- Final review S1 (b): whether Blizzard's Buy pane is showing results of the player's own search
-- (UI/AuctionHouseTab.lua's PlayerOwnsBrowseList), or another addon's search is at work on the list
-- (AnotherAddonOwnsBrowseList). Asked by everything that writes the browse buffer -- every keys
-- batch, the book pass, Auto's next pass -- beside PlayerIsBusy, and by nothing else. Fails open.
-- Whose it is, for the Auto chip: "browse" for the player's own, "other" for another addon's, nil.
function GC.Sniper._BrowseHeldBy()
  -- The player's own search in the BUY tab (UI/BuySearch.lua): from the moment it may go until its
  -- answer has landed, or its late answer stopped being owed.
  if GC.BuySearch and GC.BuySearch.OwnsBrowse() then return "browse" end
  local tab = GC.AuctionHouseTab
  if not tab then return nil end
  if tab.PlayerOwnsBrowseList and tab.PlayerOwnsBrowseList() then return "browse" end
  if tab.AnotherAddonOwnsBrowseList and tab.AnotherAddonOwnsBrowseList() then return "other" end
  return nil
end

function GC.Sniper._BrowseOwned()
  return GC.Sniper._BrowseHeldBy() ~= nil
end

-- The player's own browse query just went out (UI/AuctionHouseTab.lua's hooks). A keys batch still
-- out lost its answer to it, and the answer coming is the player's: given up now, not folded.
--
-- Follow-up 2: and a pass that is paging is abandoned. Its query was just replaced by the
-- player's, so its next page would be the player's answer, and the RequestMoreBrowseResults after
-- it would page the player's query. Auto hears the pass is over and starts a fresh one once it
-- may (its start waits while the player's results are shown -- GC.Sniper._BrowseOwned); a manual
-- scan keeps what it had already streamed in.
function GC.Sniper._OnPlayerBrowse()
  if GC.Sniper._keysAwaiting then GC.Sniper._WriteOffKeys("player search") end
  GC.Sniper._DropNaming() -- the player's search replaces it on the list
  if GC.Sniper._bookPass:IsPaging() then
    trace("pass: abandoned for the player's own search")
    abortFullScan()
    feedAuto("scanFinished")
  end
end

-- Several consumers share the one outstanding batch: the Items board's realm poll ("sniper"), the
-- BUY tab's floor refresh ("buy"), the Sell tab's bulk fill ("sell") and the player's caps ("caps",
-- on the Deals boards and the Sold tab -- caps fixes 4a). Only one batch is ever out, but the
-- ANSWER arrives as an untagged browse event whoever sent it, so the batch has to say whose it was.
-- _keysOwner is that record, written beside _keysAwaiting by whichever sender spent the slot and
-- cleared on every path that gives the wait up. Without it a BUY refresh's rows would be folded
-- into the realm poll, which reads a silence about an item as "sold out" and would wipe the Items
-- board on every BUY refresh.
function GC.Sniper._FoldKeysBatch()
  -- An expired wait is not a wait. _KeysOutstanding gives it up (and drops the list of items
  -- it asked about with it), so a browse page arriving long after the batch was written off is
  -- the PASS's page and is folded as one -- rather than being read as the batch's answer and
  -- deleting every realm row that answer does not mention.
  if not GC.Sniper._KeysOutstanding() then return false end
  local browsed = C_AuctionHouse.GetBrowseResults()
  -- A written-off batch answering late, while a newer one is out: not the newer one's answer,
  -- which is still coming (see _WriteOffKeys). Swallowed, and the wait goes on.
  local current = {}
  for _, itemID in ipairs(GC.Sniper._keysBatch or {}) do current[itemID] = true end
  if GC.Sniper._IsOrphanAnswer(browsed, current) then return true end
  -- Final review S1 (a): an answer naming an item this batch never asked about is not its answer
  -- -- the player's own search, another addon's browse, a late BUY or Sell answer sharing an item
  -- with it. Folded, it said every asked item had no listing left. The batch it was mistaken for
  -- is written off (its answer went with that search, or is still coming, and the orphan check
  -- knows it if it does), and this one is left alone. Only a batch that says what it asked can
  -- tell (every sender records it); one that does not is taken at its word, as before.
  if GC.Sniper._keysBatch then
    for i = 1, #(browsed or {}) do
      local key = browsed[i].itemKey
      local itemID = key and key.itemID
      if itemID and not current[itemID] then
        GC.Sniper._WriteOffKeys("foreign answer")
        return false
      end
    end
  end
  trace("keys: answer landed after " .. (time() - GC.Sniper._keysAwaiting) .. "s")
  if GC.BuyWaitDiag then
    GC.BuyWaitDiag.Note("keys", "answered", ("owner=%s after %ss"):format(tostring(GC.Sniper._keysOwner), time() - GC.Sniper._keysAwaiting))
  end
  local owner, sentAt = GC.Sniper._keysOwner, GC.Sniper._keysAwaiting
  GC.Sniper._keysAwaiting = nil
  GC.Sniper._keysOwner = nil
  if owner == "buy" then
    -- The realm poll's own fold is what normally consumes _keysBatch (see its onRows driver);
    -- BUY's does not need the list, so it is dropped here rather than left to be read as the
    -- NEXT batch's "what we asked about".
    GC.Sniper._keysBatch = nil
    if GC.Buy and GC.Buy.FoldRefresh then GC.Buy.FoldRefresh(browsed) end
    -- The turn the polls' own folds schedule, owed here too (caps fixes 5i): a batch still out
    -- after the player went back to Deals held a Check there for the whole hold otherwise.
    GC.Sniper._DeferTurn()
    return true
  end
  if owner == "sell" then
    -- The Sell tab's bulk price fill: same one batch, same reason to drop the asked-about
    -- list here -- the realm poll's fold would read it as its own.
    GC.Sniper._keysBatch = nil
    if GC.Sell and GC.Sell.FoldBulk then GC.Sell.FoldBulk(browsed) end
    GC.Sniper._DeferTurn() -- as BUY's, above
    return true
  end
  if owner == "caps" then
    -- The caps' own poll (caps fixes 4a). Its fold consumes _keysBatch, like the realm poll's,
    -- and is handed it too: an item the batch asked for and got no row for has no listing left,
    -- and the poll re-arms it so the same price listed again is news (Core/KeyPoll.lua's Fold).
    GC.Sniper._CapsReleased(sentAt)
    GC.Sniper._NoteCapBatch((time() - sentAt) .. "s", GC.Sniper._keysBatch)
    GC.Sniper._capPoll:Fold(browsed, GC.Sniper._keysBatch)
    return true
  end
  -- The cycle is over once nothing is left to hand out; the Items board's own loop starts
  -- the next one after a breather (see _TrySendKeysBatch). Asked before the fold, which renders
  -- the board: what the empty board says depends on whether this was the look's last answer.
  local roundDone = not GC.Sniper._keyPoll:HasPending()
  if roundDone then GC.Sniper._itemsLooked, GC.Sniper._itemsAsked = true, nil end
  GC.Sniper._keysFoldedThisCycle = (GC.Sniper._keysFoldedThisCycle or 0) + #(GC.Sniper._keysBatch or {})
  GC.Sniper._keyPoll:Fold(browsed, GC.Sniper._keysBatch)
  if roundDone then GC.Sniper._keysCycleDoneAt = time() end
  if GC.Sniper._Board() == "items" then GC.Sniper._PaintBoardReadout() end
  return true
end

-- AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED (Core/Init.lua). The client is saying it threw one
-- of our throttled messages away -- so whatever was waiting for the reply is waiting for
-- nothing. It was counted for `/gc sell` and nothing else, and the waits then ran their full
-- course: eight seconds of the one search slot held by a pre-warm whose answer had already been
-- discarded, and a keys batch that stopped the realm poll for the same eight.
--
-- The event carries no identity, so this cannot prove the dropped message was ours. It is still
-- the right trade: the worst case is a live pre-warm abandoned early, which costs one wasted
-- query and stamps no verdict -- against a search slot wedged shut for everyone. Deliberately
-- NOT fenced into requeryDraining either: a message that never reached the server cannot
-- produce the late untagged result that fence exists for.
function GC.Sniper.OnThrottledMessageDropped()
  -- The first drop after a search sent ahead is the client's own message, pushed out by it.
  if prewarmAttempt and prewarmAttempt.ahead == true then
    prewarmAttempt.ahead = "alone"
    return
  end
  if GC.Sniper._keysAwaiting then GC.Sniper._WriteOffKeys("dropped") end
  prewarmAttempt = nil
  GC.Sniper._DropNaming()
  -- Re-arm whoever is next rather than waiting for a readiness event that may not come: the
  -- arbiter sends at most one message and refuses on its own if the system is genuinely busy.
  -- Claimed like any other send this addon makes off its own clock -- a client that is dropping
  -- messages must not be answered with one more message per drop.
  if driver.isReady() and (not driver.claimSend or driver.claimSend()) then
    GC.Sniper.OnThrottleReady()
  end
end

-- The Sniper's requests still out, for the Sell tab to read (GC.Sell's _OtherRequestOut): until
-- one is answered, an auction-house error the Sell tab hears may be its answer. They outlive what
-- sent them -- Abort (the switch to Sell, a dialog, the player's own search) stops a pass paging
-- at once while the page it sent just before is still on the wire (review NM-C), and a search
-- stays out whatever became of the pre-warm, Check or drill that sent it (NM-F).
--   _browseOutAt: when the pass's last browse send went out, until any browse answer -- the
--     client answers browse sends in order, one buffer.
--   _searchesOut: every search still out -- this window's (driver.sendSearch) and the BUY tab's
--     quote (UI/BuyFrame.lua) -- by the key it went out with: `{ itemID, at }`. Each is answered
--     by its own item's commodity answer, or its own key's item answer; a newer search's answer
--     does not answer an older one (review sell-fix4 N5).
GC.Sniper._browseOutAt = nil
GC.Sniper._searchesOut = {}

function GC.Sniper._SearchKey(key)
  return table.concat({ key.itemID or 0, key.itemLevel or 0, key.itemSuffix or 0, key.battlePetSpeciesID or 0 }, ":")
end

function GC.Sniper._NoteSearchSent(key)
  if type(key) ~= "table" or type(key.itemID) ~= "number" then return end
  GC.Sniper._searchesOut[GC.Sniper._SearchKey(key)] = { itemID = key.itemID, at = time() }
end

-- `key` nil: a commodity answer, which names the item alone.
function GC.Sniper._SearchAnswered(itemID, key)
  local answered = type(key) == "table" and GC.Sniper._SearchKey(key) or nil
  for id, out in pairs(GC.Sniper._searchesOut) do
    if out.itemID == itemID and (answered == nil or answered == id) then GC.Sniper._searchesOut[id] = nil end
  end
end

-- Whether one is still out: sent, unanswered, and not older than its own timeout -- the scan's
-- stall watchdog for a page, the Check's for a search. One that has had that long without a word
-- is not coming.
function GC.Sniper.RequestOut()
  local now = time()
  if GC.Sniper._browseOutAt and now - GC.Sniper._browseOutAt <= LIM.SCAN_WATCHDOG_SECONDS then return true end
  -- The BUY tab's search of the auction house, still unanswered (UI/BuySearch.lua).
  if GC.BuySearch and GC.BuySearch.Pending() then return true end
  for id, out in pairs(GC.Sniper._searchesOut) do
    if now - out.at <= LIM.REQUERY_TIMEOUT_SECONDS then return true end
    GC.Sniper._searchesOut[id] = nil
  end
  return false
end

function GC.Sniper.OnBrowseResults()
  GC.Sniper._browseOutAt = nil
  -- A Check that waited for this browse to land before browsing its item's name goes next turn.
  if GC.Sniper._namingAfterBrowse then
    GC.Sniper._namingAfterBrowse = nil
    GC.Sniper._DeferTurn()
  end
  if GC.Sniper._FoldKeysBatch() then return end
  if GC.Sniper._TakeNaming() then return end
  -- The BUY tab's search, once no keys batch has claimed the answer (nothing of ours sends one
  -- over the other): its own answer, or the late one of a request it gave up.
  if GC.BuySearch and GC.BuySearch.OnBrowseResults() then return end
  if GC.Sniper._GearBrowse() then return end -- WoW: Forever's gear loop's own page
  if not GC.Sniper._bookPass:IsPaging() then return end -- not our scan; ignore a manual Blizzard AH browse
  -- A pass that has not sent its query yet has no page to receive: whatever this event
  -- carries (a keys answer written off as lost, the player's own browse) is not ours.
  if GC.Sniper._bookPass:PendingStart() then return end
  -- ...and one that has may still be handed a written-off batch's late answer (_WriteOffKeys).
  -- Only then is the whole list read: the client builds it anew on every call.
  if GC.Sniper._keysOrphan and GC.Sniper._IsOrphanAnswer(C_AuctionHouse.GetBrowseResults()) then return end
  lastBrowseEventAt = time()
  trace("pass: page landed")
  GC.Sniper._bookPass:OnResultsUpdated()
end

-- `added` is the event's own rows (addedBrowseResults): the pass folds those, not the whole list.
function GC.Sniper.OnBrowseResultsAdded(added)
  GC.Sniper._browseOutAt = nil
  if GC.Sniper._FoldKeysBatch() then return end
  if GC.Sniper._TakeNaming() then return end
  if GC.BuySearch and GC.BuySearch.OnBrowseResults() then return end -- see OnBrowseResults
  if GC.Sniper._GearBrowse(added) then return end
  if not GC.Sniper._bookPass:IsPaging() then return end
  if GC.Sniper._bookPass:PendingStart() then return end -- see OnBrowseResults
  if GC.Sniper._keysOrphan and GC.Sniper._IsOrphanAnswer(C_AuctionHouse.GetBrowseResults()) then return end
  lastBrowseEventAt = time()
  GC.Sniper._bookPass:OnResultsAdded(added)
end

-- Hands the watch loop exactly one send. The grant is a window, not a flag the scanner keeps:
-- advance() runs synchronously inside OnSystemReady, so opening the window around that one
-- call is what bounds the loop to a single query per turn.
function GC.Sniper._GrantWatchSlot()
  local scanner = GC.Sniper.scanner
  if not scanner or not scanner.Wants or not scanner:Wants() then return false end
  watchGrant = true
  -- pcall, not a bare call. If the scanner throws, the `watchGrant = false` below would never
  -- run and Scanner.advance()'s veto would stay permanently open -- the watch loop would then
  -- take every ready tick for the rest of the session, which is the exact failure this arbiter
  -- exists to prevent. And OnThrottleReady is a shared handler: Init.lua runs
  -- GC.Sell.OnThrottleReady() right after it, so an escaping error takes the Sell tab's quote
  -- walk down too. The error is deliberately swallowed rather than surfaced -- a broken
  -- optional poll must not break the throttle chain a purchase Check depends on, the same
  -- reasoning that already pcall-guards AuctionHouseTab.Install.
  local ok, sent = pcall(scanner.OnSystemReady, scanner)
  watchGrant = false
  -- The loop reports back whether a search actually went out, and a turn it did not spend is
  -- not the arbiter's to report as spent: Core/Scanner.lua's advance() sends nothing when every
  -- item in the set is waiting on an item key the client has not cached, and the verify walk
  -- behind it went hungry for a query nobody made. Only an explicit `false` counts as "did not
  -- send": a scanner that threw (ok == false) is treated as before -- the turn was spent trying
  -- -- and so is any older caller whose answer is nothing at all.
  if ok and sent == false then return false end
  -- Cycle time is MEASURED, never estimated: this project has not measured Blizzard's throttle
  -- interval and will not invent one. Count grants against the set size; every time the count
  -- wraps, one full pass has completed and its wall-clock is the number the UI shows.
  -- A wrap is the loop landing back on the item it started this pass on, which takes one MORE
  -- grant than the set has members (n grants visit every member once; the (n+1)th repeats the
  -- first) -- ">=" here would stamp every pass one grant short, permanently, not just the
  -- first. The grant that detects the wrap is also the first grant of the next pass, so the
  -- count restarts at 1 for it rather than 0. Counted even if the pcall above just swallowed a
  -- throw: the arbiter still spent this turn on the watch loop, and that is what is being
  -- timed -- not whether the scanner's own bookkeeping succeeded. A turn that sent nothing has
  -- already returned above and is not counted -- it visited nobody, so it timed nothing.
  GC.Sniper._grants = (GC.Sniper._grants or 0) + 1
  if #GC.Sniper._liveTargets > 0 and GC.Sniper._grants > #GC.Sniper._liveTargets then
    local started = GC.Sniper._passStartedAt
    if started then GC.Sniper._cycleSeconds = GetTime() - started end
    GC.Sniper._passStartedAt = GetTime()
    GC.Sniper._grants = 1
  end
  return true
end

-- The cheap global preconditions maybeStartPrewarm checks before it will send anything: no
-- AH session, a pre-warm already in flight, the quiet zone, or a throttle that is not
-- ready all refuse every caller equally, whatever item is asked about. Asked FIRST, before the
-- drill queue is charged for a send, because a queue that charges for a refusal lets one
-- undrillable item spend the whole 60/min budget on nothing. The per-item guards
-- (uncached item key, the drain fence, a still-fresh cached pre-warm) stay inside
-- maybeStartPrewarm -- they are what the returned "did it actually send" answer is for.
local function canDrillNow()
  if not ahOpen then return false end
  -- Same two gates the verify walk stands down for (verifyWalkStandsDown). A drill is a
  -- background query against the deals board: with the Sell tab on screen nobody is reading
  -- what it answers, and while the player is working Blizzard's own auction house panes their
  -- click outranks it. Without these the drill queue took slots out from under the Sell tab's
  -- pricing walk and out from under the player's own search.
  if view ~= "deals" then return false end
  if GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy and GC.AuctionHouseTab.PlayerIsBusy() then return false end
  if prewarmAttempt then return false end
  if GC.Sniper.IsPurchaseQuiet() then return false end
  -- Caps fixes 4a, round 1: never over an unanswered keys batch, whoever sent it. A search sent on
  -- top of one takes its answer with it, and comes back empty itself (Services/Sell/Walk.lua's
  -- GC.SellWalk.Advance, seen in game). The batch's own answer brings the next ready tick.
  if GC.Sniper._KeysOutstanding() then return false end
  return driver.isReady() and true or false
end

-- AUCTION_HOUSE_THROTTLED_SYSTEM_READY handler: a parked authoritative Check always consumes
-- the next slot before anything else -- the Check has already stopped Live in startRequery, so
-- this works in watchlist mode without a scanner collision. Below that, a queued drill-down
-- outranks the book pass's own send: a drill-down is a specific item the pass already flagged
-- as worth a live look, and design doc §3 wants that live look before the pass pages on to the
-- next batch of rows. The book pass's own send comes next -- not a background page like the
-- old round-robin "browse" slot, but the one send that keeps the loop discovering anything at
-- all -- and only what is left (the watch loop and the verify walk) alternates turns, so
-- whichever of the two is hungry alone takes every slot instead of one going idle.
-- One keys batch for the Items board, if this is a moment one may go: the Items board is on
-- screen, the poll has something to ask, no batch is out, no pass is paging, the browse
-- buffer is settled, the player is not busy on Blizzard's panes, and the throttle will take
-- it. Returns true when a batch was sent.
--
-- Called from three places, and the last two are the fix for a board that never filled:
-- the ready-tick arbiter (step 3 below), the end of every pass, and the switch to the Items
-- board. Under Auto a pass pages back to back, and the one ready tick that follows its last
-- page arrives BEFORE that page lands -- so at every tick the pass was still paging, and in
-- the breather between passes no tick comes at all. 362 targets, `pending=true`, and not one
-- batch sent in thirteen passes, measured in game. The end of a pass is exactly the settled
-- buffer this batch needs, so it is asked for there; the next pass then waits on the answer
-- (passWants is gated on _KeysOutstanding, and so is Auto's start below).
--
-- Generalised over WHO is asking, because the BUY tab needs the same one batch on the same
-- one interlock (see _FoldKeysBatch's _keysOwner note): `poll` answers HasPending()/NextBatch()
-- like Core/KeyPoll.lua does, `wants()` is the caller's own "is my board the one on screen"
-- predicate, and `who` is the name the answer comes back under. Everything below `wants()` is
-- addon-wide law and is deliberately NOT the caller's to override: one batch outstanding, never
-- across a pass's browse buffer, never while the player is using Blizzard's own panes.
--
-- Caps fixes 4a, round 1: and every veto the arbiter holds its own sends to lives here too, so
-- that no path to a keys batch -- the arbiter, the auction-house ticker's nudges, the end of a
-- pass, a board switch, BUY's and the Sell tab's own calls -- can skip one: a purchase in flight
-- (the quiet zone), a parked Check waiting for the slot, and a search of ours still unanswered (a
-- pre-warm, which is also every drill and verify check), which a batch sent on top of it would
-- take the answer of -- the same collision canDrillNow refuses in the other direction.
function GC.Sniper._TrySendKeysBatchFor(poll, who, wants, playerBusy)
  if GC.Sniper.IsPurchaseQuiet() or next(pendingRequerySend) ~= nil or prewarmAttempt then
    return false
  end
  -- A browse by an item's name is out (GC.Sniper._SendNaming): a batch answers into the same list.
  if GC.Sniper._NamingBusy() then return false end
  -- ...and the watch loop's search, the one search of ours the pre-warm slot does not cover.
  local scanner = GC.Sniper.scanner
  if scanner and scanner.Awaiting and scanner:Awaiting() then return false end
  -- Final review m9: ...and a search another tab left on the wire -- a BUY hover quote or the Sell
  -- walk's own, still waiting for its answer after a switch to Deals.
  if (GC.Buy and GC.Buy.QuotePending and GC.Buy.QuotePending())
      or (GC.Sell and GC.Sell.SearchPending and GC.Sell.SearchPending()) then
    return false
  end
  if playerBusy == nil then
    playerBusy = (GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy
      and GC.AuctionHouseTab.PlayerIsBusy()) or false
  end
  -- Final review S1 (b): a keys batch answers into the browse list the player's own search is on.
  if not playerBusy and GC.Sniper._BrowseOwned() then playerBusy = true end
  -- "Buffer settled" is asked as "no pass fetching or about to" -- not as
  -- HasFullBrowseResults(): opening the auction house straight onto the Items board has sent
  -- no browse at all, so that answer is false until a pass runs, and with the pass paused for
  -- this board it never does. The board sat empty from the first second, measured in game.
  if not (wants() and not playerBusy
      and poll:HasPending() and not GC.Sniper._bookPass:IsPaging()
      and not GC.Sniper._bookPass:PendingStart()
      and not GC.Sniper._KeysOutstanding()) then
    return false
  end
  if not driver.isReady() then return false end
  -- Claimed under the asker's own name: GC.Util.ClaimThrottleSend paces one forced send per
  -- consumer per stuck window, so BUY's refresh and the Items poll do not spend each other's.
  -- driver.claimSend is the Sniper's own spelling of that call and stays the path for "sniper",
  -- since specs that load this file without Core/Util.lua rely on its "no pacing" fallback.
  if who == "sniper" or who == "caps" then
    if driver.claimSend and not driver.claimSend() then return false end
  elseif GC.Util and GC.Util.ClaimThrottleSend and not GC.Util.ClaimThrottleSend(who) then
    return false
  end
  local batch = poll:NextBatch()
  if not batch or #batch == 0 then return false end
  local keys = {}
  for i = 1, #batch do keys[i] = C_AuctionHouse.MakeItemKey(batch[i]) end
  GC.Sniper._keysAwaiting = time()
  GC.Sniper._keysOwner = who
  GC.Sniper._drillShare.sinceBatch = 0
  -- What this batch asked about, by name. The fold needs it to tell "no row came back for
  -- this item" (sold out, or repriced) from "this item was not in the batch at all".
  GC.Sniper._keysBatch = batch
  -- The cycle counters are the Items poll's own accounting (`/gc board` reports them against
  -- its target set); a BUY refresh is not part of that cycle and must not inflate it.
  if who == "sniper" then
    GC.Sniper._keysThisCycle = (GC.Sniper._keysThisCycle or 0) + #keys
  end
  if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteAddonSearch then GC.AuctionHouseTab.NoteAddonSearch() end
  trace("keys: SearchForItemKeys x" .. #keys .. " (" .. who .. ")")
  if GC.BuyWaitDiag then GC.BuyWaitDiag.Note("keys", "armed", ("owner=%s x%d"):format(who, #keys)) end
  C_AuctionHouse.SearchForItemKeys(keys, {})
  if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend(who == "sniper" and "keys" or who) end
  -- Its answer is what the Buy pane's list shows next: the veil says so (UI/AuctionHouseTab.lua).
  if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteAddonBrowse then GC.AuctionHouseTab.NoteAddonBrowse() end
  return true
end

function GC.Sniper._TrySendKeysBatch(playerBusy)
  local poll = GC.Sniper._keyPoll
  -- The Items board keeps its own cycle going: with the pass paused for this board nothing
  -- else ever calls BeginCycle, so an exhausted cycle would be the last one of the visit.
  -- A breather between cycles keeps a small poll set from hammering the one search slot.
  if view == "deals" and GC.Sniper._Board() == "items" and poll:Count() > 0
      and not poll:HasPending() and not GC.Sniper._KeysOutstanding()
      and (time() - (GC.Sniper._keysCycleDoneAt or 0)) >= LIM.KEYS_CYCLE_BREATHER_SECONDS then
    GC.Sniper._keysLastCycle = GC.Sniper._keysThisCycle or 0
    GC.Sniper._keysThisCycle = 0
    GC.Sniper._keysFoldedThisCycle = 0
    poll:BeginCycle()
    trace("keys: new cycle (Items board)")
  end
  return GC.Sniper._TrySendKeysBatchFor(poll, "sniper", function()
    return view == "deals" and GC.Sniper._Board() == "items"
  end, playerBusy)
end

-- Caps fixes 4a: one batch of the caps' own poll (GC.Sniper._capPoll), if this is a moment one
-- may go. Unlike the realm poll's it does not ask which board is on screen: the player's caps are
-- watched on both Deals boards -- and on the Sold tab, which sends nothing of its own -- for as
-- long as the auction house is open and the window is up. Everything else is the same addon-wide
-- law _TrySendKeysBatchFor holds every keys batch to -- one outstanding, never across a pass's
-- browse buffer, never while the player is on Blizzard's own panes, never over a purchase, a
-- parked Check or an unanswered search of ours, the throttle claimed under the Sniper's own name.
-- No second throttle, no bypass.
--
-- Round 1: not on the Sell or BUY tab. Those run searches of their own -- the Sell tab's pricing
-- walk, BUY's quotes -- and a search sent on top of an unanswered keys batch takes its answer and
-- comes back empty itself (GC.SellWalk.Advance, seen in game): cap batches under the
-- walk cost the player their prices. The player's own tab wins; the caps resume on Deals or Sold.
--
-- Fairness. The batch holds the one keys interlock until it answers, and a round is one batch per
-- hundred caps; sent back to back they would keep the Items board's poll, the BUY refresh, the Sell
-- tab's bulk fill and Auto's next pass waiting for the whole round -- and, since no background
-- search of ours goes over an unanswered batch, the drills and the verify walk as well. So after
-- every answer (or a batch written off) the poll stands aside for LIM.CAPS_BATCH_GAP_SECONDS --
-- longer than any of those takes to ask again -- or for as long as that batch held the interlock
-- if that was longer (GC.Sniper._CapsReleased), and rests LIM.CAPS_ROUND_BREATHER_SECONDS between
-- two rounds.
-- Why the caps' poll stands still right now by its own rules, in a few words for `/gc board`
-- (follow-up 4), or nil. _TrySendCapBatch refuses on exactly these; the addon-wide gates
-- (_TrySendKeysBatchFor) and the pacing are the board's to add.
function GC.Sniper._CapPollPause()
  if GC.Sniper._capPoll:Count() == 0 then return "no caps" end
  if not GC.Sniper.IsAHOpen() then return "auction house closed" end
  if not GC.Sniper.IsWindowShown() then return "window hidden" end
  if view == "sell" or view == "buy" then return view .. " tab" end
  -- Final review S2 (i): not when a Check is coming -- the buy window up (its Check, a Refresh,
  -- stop-and-open's own) or the pointer on a board row (its hover pre-warm, the click after it).
  -- A search sent over an unanswered batch comes back empty, and a batch answers in seconds.
  if dialog and dialog:IsShown() then return "buy window up" end
  if hoveredRow then return "pointer on a row" end
  return nil
end

function GC.Sniper._TrySendCapBatch(playerBusy)
  local poll = GC.Sniper._capPoll
  if GC.Sniper._CapPollPause() then return false end
  local now = GetTime()
  local landed = GC.Sniper._capsLandedAt
  if landed and (now - landed) < (GC.Sniper._capsGap or LIM.CAPS_BATCH_GAP_SECONDS) then return false end
  if not poll:HasPending() then
    local done = GC.Sniper._capsRoundDoneAt
    if GC.Sniper._KeysOutstanding() then return false end
    if done and (now - done) < LIM.CAPS_ROUND_BREATHER_SECONDS then return false end
    poll:BeginCycle()
  end
  return GC.Sniper._TrySendKeysBatchFor(poll, "caps", function() return true end, playerBusy)
end

-- The auction-house ticker's once-a-second ask for the keys batches that have no other sender to
-- bring them a ready tick. A field, not a local: this chunk sits near Lua's 200-local ceiling.
function GC.Sniper._TickKeys()
  -- Final review S1 (b): a batch still out once the player is busy -- or reading their own search
  -- on Blizzard's Buy pane -- is given up rather than left to be read as the answer to whatever
  -- they send next. Nothing of ours sends another while they are.
  if GC.Sniper._keysAwaiting and (GC.Sniper._BrowseOwned() or (GC.AuctionHouseTab
      and GC.AuctionHouseTab.PlayerIsBusy and GC.AuctionHouseTab.PlayerIsBusy())) then
    GC.Sniper._WriteOffKeys("player busy")
  end
  if GC.Sniper._drillQueue:Depth() > 0 and canDrillNow() then
    -- Final review m7: with a drill that could go now, the arbiter decides, as on a ready tick:
    -- an Items round still asking goes first (its step 1c), else the drill, else the caps' batch
    -- and the Items board's.
    GC.Sniper.OnThrottleReady()
  else
    if GC.Sniper._Board() == "items" and view == "deals" and not GC.Sniper._KeysOutstanding() then
      GC.Sniper._TrySendKeysBatch()
    end
    -- The caps' own poll (caps fixes 4a), on the Deals boards and the Sold tab -- which has no
    -- other sender at all to bring it a ready tick. It owns its own pacing, gates and claim.
    GC.Sniper._TrySendCapBatch()
  end
  -- The BUY tab has exactly the same problem and no clock of its own at all: with Auto
  -- paused for it (setView's "pause:buy") nothing on that tab sends anything, so no ready
  -- tick ever arrives to carry its twenty-second refresh. Same once-a-second ask; the
  -- helper owns the interval, the view gate and the claim.
  if GC.Buy and GC.Buy.Tick then GC.Buy.Tick() end
  -- And the Sell tab's bulk price fill, asked for by a press of Refresh that found the
  -- slot taken: nothing else on that tab would carry the retry.
  if GC.Sell and GC.Sell.Tick then GC.Sell.Tick() end
end

-- WoW: Forever's browse of all gear between scans (UI/SniperGearLoop_Camelot.lua, which replaces
-- these three). Nothing on retail: no turn is ever taken, no browse answer is ever its own.
function GC.Sniper._GearShare() return false end
function GC.Sniper._GearTurn() return false end
function GC.Sniper._GearWindowPage() return false end
function GC.Sniper._GearWindowPaging() return false end
-- What a Check made of a gear loop find, for its journal (UI/SniperGearLoop_Camelot.lua).
function GC.Sniper._GearOutcome() end
function GC.Sniper._GearBrowse() return false end
-- Whether a lot the Check would buy may ring now: WoW: Forever's gear loop keeps its own gap
-- between bells (UI/SniperGearLoop_Camelot.lua). Always, without it.
function GC.Sniper._GearRingDue() return true end
-- The cheapest lot of an item's keys but `key` that WoW: Forever's gear loop read lately, for a gear
-- flip's Check (UI/SniperGearLoop_Camelot.lua). None, without it.
function GC.Sniper._GearOtherKeyFloor() return nil end
-- Whether that loop read the item's class whole lately. Never, without it.
function GC.Sniper._GearMarketFresh() return false end

-- Whether Auto is on with the Deals board on screen and nothing holding it but the Items board
-- itself (GC.Sniper._SetBoard pauses Auto's own pass there). Asked by that gear loop.
-- `windowAside`: the buy window's pause ("dialog") is let through too: the gear loop asks it to
-- tell a buy window, which it waits out, from anything else, which ends its round.
function GC.Sniper._AutoOnItems(windowAside)
  if not ahOpen or view ~= "deals" or not (frame and frame:IsShown()) then return false end
  if not autoScan or autoScan:State() == "OFF" or GC.Sniper._Board() ~= "items" then return false end
  for reason in pairs(autoScan:PauseReasons()) do
    if reason ~= "items" and not (windowAside and reason == "dialog") then return false end
  end
  return true
end

function GC.Sniper.OnThrottleReady()
  -- 1. A parked Check requery always wins outright: a player is waiting on it, and it has
  -- already stopped the loop as a courtesy besides.
  --
  -- Unless a keys batch is still unanswered (round 2, see issueRequerySearch): then it stays parked
  -- -- nothing else of ours sends while one is out anyway -- until the batch's answer brings the
  -- next turn, or until the hold is over (GC.Sniper._HoldCheck's timer, or LIM.CHECK_HOLD_SECONDS
  -- read off the clock), when the batch is given up for it.
  --
  -- And parked while the throttle cannot take it (caps fixes 5i). This is not only reached from a
  -- readiness event: a batch's answer brings its turn through a deferred call, which is now the
  -- Check's usual way out -- and a search sent while the system is not ready is dropped by the
  -- client without a word, leaving the Check to its eight-second timeout. The next ready turn
  -- sends it; nothing else of ours goes ahead of it meanwhile.
  for itemID, attempt in pairs(pendingRequerySend) do
    if not isCurrentRequeryAttempt(attempt) then
      pendingRequerySend[itemID] = nil
    else
      local held = GC.Sniper._KeysOutstanding()
      if held then
        GC.Sniper._HoldCheck(attempt)
        if not attempt.holdExpired and (GetTime() - attempt.heldSince) < LIM.CHECK_HOLD_SECONDS then
          return
        end
      end
      if not driver.isReady() then return end
      if held then GC.Sniper._WriteOffKeys("check") end
      pendingRequerySend[itemID] = nil
      local naming = not GC.Sniper._VersionKeyed(attempt.deal) and GC.Sniper._VariantsOwed(itemID)
        and GC.Sniper._SendNaming(itemID, attempt)
      if naming == "sent" then return end
      if naming == "wait" then pendingRequerySend[itemID] = attempt return end
      attempt.sent = true
      attempt.overBatch = GC.Sniper._OrphanLive()
      driver.sendSearch(itemID, attempt.deal)
      return
    end
  end

  -- The BUY tab's own line, while that tab is up: the player waits on it too, and everything else of
  -- ours stands aside for its question while it is out.
  if view == "buy" and GC.Buy and GC.Buy.OnThrottleReady then
    GC.Buy.OnThrottleReady()
    if GC.Buy.QuotePending() then return end
  end

  -- A purchase attempt in flight (the quiet zone -- see GC.Sniper.IsPurchaseQuiet) owns the
  -- throttled search slot until it resolves. Nothing below this line may compete with it: not
  -- a drill-down, not the book pass's own page, not the watch loop, not the verify walk.
  -- Without this, a purchase confirmation waiting on its terminal event was still losing slots
  -- to the scan/watch/verify traffic underneath it, which is what stretched "confirming
  -- purchase..." out to 5-10s on a busy board -- the confirm call itself was never slow, the
  -- SLOT was busy. Asked as the zone, not as `next(activeItemID) ~= nil`: that read also
  -- counted a frozen row's permanent display pin, which stopped the board for good.
  -- WoW: Forever's gear loop goes first while only the buy window holds it, a page of the class it
  -- reads and nothing else (UI/SniperGearLoop_Camelot.lua's GC.Sniper._GearWindowPage says why that
  -- leaves the window's bid alone). A no-op on retail.
  -- WoW: Forever: ahead of that page too, the lot the player's next press is for (GC.Sniper._AimOwed).
  if GC.Sniper._AimOwed() and GC.Sniper._HoverPrewarm() then return end
  if GC.Sniper._GearWindowPage() then return end
  if GC.Sniper.IsPurchaseQuiet() then return end

  -- 1b. A hover pre-warm that was refused for a keys batch (round 2, GC.Sniper._HoverPrewarm):
  -- the player's pointer outranks the background drills.
  if GC.Sniper._hoverOwed and GC.Sniper._HoverPrewarm() then return end

  -- Steps 3 and 4 below both REPLACE the client's single browse buffer -- the same buffer
  -- Blizzard's own Browse pane is showing when the player is using it. Nothing stopped them:
  -- the reported symptom was the player's Browse jumping to some item page with a spinner on it
  -- while they were reading their own search. Their pane outranks both. (Step 1 is the player's
  -- own Check, step 2 and the tail ask this for themselves.)
  local playerBusy = (GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy
    and GC.AuctionHouseTab.PlayerIsBusy()) and true or false

  -- 1c. An Items round that still has batches to ask shares the slot with the drills it feeds
  -- (GC.DrillQueue.SlotTurn). It used to go ahead of every drill (the owner, 2026-10-11: "only
  -- after about twenty seconds did anything appear"; measured 2026-10-13, drills ahead of every
  -- batch held a round's third batch 15.4 s). But with 600 targets and 407 caps a round is always
  -- pending, so drills only got the gaps between rounds: in 0.33.0, 16 of 33 key-poll hits aged out
  -- of the queue undrilled. Now a batch, then a drill while a hit is queued, and a hit near its age
  -- limit before any batch. The caps keep their place ahead of the Items batch, and every veto
  -- stays in _TrySendKeysBatchFor. A turn given to the drills that none can take (stale hits, a
  -- declined send) falls through to the batches below, so no slot is left idle.
  if view == "deals" and GC.Sniper._Board() == "items" and GC.Sniper._keyPoll:HasPending() then
    local queue = GC.Sniper._drillQueue
    local turn = GC.DrillQueue.SlotTurn({ batch = true, drill = queue:Depth() > 0 and canDrillNow(),
      urgent = queue:Urgent(), run = GC.Sniper._drillShare.sinceBatch })
    if turn == "batch" then
      if GC.Sniper._TrySendCapBatch(playerBusy) then return end
      if GC.Sniper._TrySendKeysBatch(playerBusy) then return end
    end
  end

  -- 1d. WoW: Forever's gear loop on the Items board shares the slot with the Checks of its finds
  -- and the drills below by the same rule: a page, then a Check or a drill. A no-op on retail.
  if GC.Sniper._GearShare(playerBusy, canDrillNow) then return end

  -- 2. Queued drill-downs, bounded by DrillQueue's own per-minute budget. Runs the SAME search
  -- path startRequery/evaluateLive use (maybeStartPrewarm -> resolvePrewarm -> stampVerdict),
  -- never a dialog, never a purchase call.
  --
  -- Peek, then charge. Three outcomes, and only one of them costs a send: nothing can drill at
  -- all this turn (fall through to the book pass, budget untouched); the head is describing a
  -- floor the book has since moved off, so no query was ever worth making for it (dropped, no
  -- charge, and the next hit gets this turn instead -- once, so a queue full of stale entries
  -- cannot be walked in one tick); or it is live and sendable, in which case Pop charges and a
  -- per-item decline inside maybeStartPrewarm (uncached item key, the drain fence, a fresh
  -- cached pre-warm) re-queues it for the next ready tick.
  --
  -- Fair share (whole-market coverage): with thousands of fact-bearing commodities the queue is
  -- never empty, and drills going first every slot stretched a 7-14 s pass to minutes. While the
  -- pass has a page waiting too, drills take at most LIM.DRILL_SHARE slots in a row; the pass
  -- gets the next one (steps 4 and 5 below grant it and end the run through _NotePassSlot).
  -- passWants is the same question step 4 asks; nothing between here and there sends and falls
  -- through, so it cannot change on the way down. drillStoodAside is what /gc board's drillShare
  -- counts the pass's page by: a live head that could have been sent -- the throttle, the gates
  -- and the per-minute budget all allowing it -- stood aside, not merely "something is queued".
  local share = GC.Sniper._drillShare
  local passWants = GC.Sniper._bookPass:Wants() and not playerBusy
    and not GC.Sniper._KeysOutstanding() and not GC.Sniper._BrowseOwned()
    and not GC.Sniper._NamingBusy() -- a page sent now would be read as that browse's answer
  local drillsYield = passWants and share.run >= LIM.DRILL_SHARE
  local drillStoodAside = false
  for _ = 1, 2 do
    local hit = GC.Sniper._drillQueue:Peek()
    if not hit or not canDrillNow() then break end
    -- Any book may be the one that saw this floor: commodities come from the book pass, realm
    -- items from the key poll, caps from their own poll (caps fixes 4a -- the only one that ever
    -- sees a capped item nothing else lists), and none knows about the others' items. The hit is
    -- still worth a query as long as ONE of them still shows the price it was queued for. A
    -- poll's entry is read by the floor its hit test judged (Core/KeyPoll.lua's `judged`): the
    -- collapsed floor as a rule, but for a cap with an item level the cheapest variant at that
    -- level (caps fixes 4c) -- the price that hit was queued at, not the aggregate under it.
    local booked = GC.Sniper._bookPass:Book()[hit.itemID]
    local polled = GC.Sniper._keyPoll:Book()[hit.itemID]
    local capped = GC.Sniper._capPoll:Book()[hit.itemID]
    local live = (booked ~= nil and booked.floor == hit.floor)
      or (polled ~= nil and polled.judged == hit.floor)
      or (capped ~= nil and capped.judged == hit.floor)
    if not live then
      GC.Sniper._drillQueue:Drop(hit)
    elseif drillsYield then
      drillStoodAside = GC.Sniper._drillQueue:HasBudget()
      break
    else
      -- Pop is what charges the per-minute budget, and it REFUSES once that budget is spent.
      -- Its answer was thrown away: the drill went out anyway, past the budget, and the entry
      -- it never removed stayed at the head of the queue to do the same again on the next
      -- ready tick. No answer means no send.
      if not GC.Sniper._drillQueue:Pop() then break end
      if maybeStartPrewarm({ itemID = hit.itemID, unitPrice = hit.floor }, true, true) then
        share.sinceBatch = share.sinceBatch + 1
        if passWants then
          share.run = share.run + 1
          share.drills = share.drills + 1
        else
          share.run = 0
        end
        return
      end
      -- Declined (an uncached item key, the drain fence, a fresh cached warm). Back in the
      -- queue carrying its ORIGINAL age and confidence, so a hit that can never be sent still
      -- ages out instead of sitting at the head for the rest of the session -- see
      -- Core/DrillQueue.lua. Marked declined, so it no longer goes first once it is urgent.
      hit.declined = true
      GC.Sniper._drillQueue:Push(hit)
      break
    end
  end

  -- 2b. The player's caps (caps fixes 4a): one batch of their own poll, on either Deals board or
  -- the Sold tab. Ahead of the realm poll's batch, which would otherwise take every turn on the
  -- Items board -- its answer brings its next batch straight away -- while the caps' own breath
  -- after each answer (see _TrySendCapBatch) is what hands the turns back the other way.
  if GC.Sniper._TrySendCapBatch(playerBusy) then return end

  -- 3. One batch of item keys (Core/KeyPoll.lua), and only between book-pass pages. A keys
  -- call REPLACES the browse buffer, so one granted mid-pass would delete the page the pass is
  -- still folding -- hence both guards: IsPaging() goes false the moment the last page lands,
  -- but HasFullBrowseResults() is what says the buffer is settled and not mid-fetch. The batch
  -- is capped at 100 keys inside NextBatch (more than 100 disconnects the client), and only
  -- one may be outstanding at a time; the timeout is there so a browse event that never
  -- arrives cannot stop the poll for the rest of the session.
  --
  -- HasPending() is asked FIRST on purpose: with no poll set (no import, or nothing realm-side
  -- worth watching) nothing below is evaluated and this costs one table lookup per slot.
  --
  -- Deals view only, like the watch loop and the verify walk below (and unlike the book pass,
  -- which Auto already pauses for the Sell tab). This batch is one throttled message per
  -- ready tick, and with a realm-side poll set of any size it is pending again the moment
  -- it lands -- so with the Sell tab on screen it took EVERY slot ahead of the pricing walk,
  -- which runs after this handler and only ever saw the flag false: "PRICING…" at 0/20,
  -- 121 ready events, not one of them ours. The player is looking at the Sell tab; the poll
  -- refreshes a board nobody is reading.
  --
  -- And the ITEMS board only (0.9.2), for exactly the same reason one step finer: this poll
  -- fills that board and no other, so on Commodities it was spending the slot on rows the
  -- player cannot see -- at the commodity scan's and the Sell walk's expense. Switching to
  -- Items resumes it on the next ready tick with no state to restore: HasPending() is true
  -- again the moment the cycle has anything left to ask about.
  if GC.Sniper._TrySendKeysBatch(playerBusy) then return end

  -- The BUY tab's floor refresh: the same one batch, the same interlock, one board lower. It
  -- can never contend with the line above -- that one runs only on Deals, this one only on
  -- BUY -- so the order between them is arbitrary and the pair together is still at most one
  -- throttled message per grant. It sits above the pass and the tail for the reason the Items
  -- batch does: the player is looking at the board it fills, and its prices are what the next
  -- click spends gold on.
  if GC.Buy and GC.Buy.TrySendRefresh and GC.Buy.TrySendRefresh(playerBusy) then return end

  -- 4 and 5 ALTERNATE. The book pass and the tail below (the watch loop and the verify walk)
  -- take every other grant when both want one, and every grant when only one of them does.
  --
  -- The pass used to win outright, and that was measured wrong in the client: with Auto on,
  -- rows sat on "..." for five minutes and never got a verdict, then every one of them got
  -- one within seconds of Auto being switched off. Discovery is worth first refusal, but it
  -- is not worth the whole slot: a browse page finds new floors, and only the verify walk
  -- turns a row on screen into an answer. A pass that never yields is a board that never
  -- speaks. With Auto's two-second breather the pass is pending again almost immediately, so
  -- "outright" meant "always".
  --
  -- Wants() is asked rather than tried, because OnThrottleReady both answers and acts.
  -- Not while a keys batch is still outstanding. Both answer on the SAME browse events and
  -- both replace the client's one browse buffer, so a page sent under an outstanding batch is
  -- folded into the poll instead of into the pass (_FoldKeysBatch runs first and returns) --
  -- the pass loses the page it was waiting for, and the fold, believing the page is the batch's
  -- own answer, deletes every realm row the batch had asked about. The batch is capped at
  -- LIM.KEYS_TIMEOUT_SECONDS, so this can never hold the pass for long. (passWants itself is
  -- asked above the drill step, which needs the same answer for its fair share.)
  -- WoW: Forever's gear loop takes the pass's place in this alternation while the pass is idle
  -- (it never runs beside one); a no-op on retail.
  if GC.Sniper._GearTurn(playerBusy) then return end

  if passWants and GC.Sniper._slotTurn ~= "tail" then
    if GC.Sniper._bookPass:OnThrottleReady() then
      GC.Sniper._NotePassSlot(drillStoodAside)
      GC.Sniper._slotTurn = "tail"
      return
    end
  end

  -- 5. What's left: the watch loop and the verify walk, round-robin, exactly as before minus
  -- "browse" (now item 4 above). Both stand down when the Deals view isn't the one on screen --
  -- polling for a screen nobody is looking at was never the point, and the Sell tab is the
  -- consumer that starves first when a background loop treats every ready tick as its own.
  --
  -- The verify walk running here at all is a bug fix, not a tidy-up. It used to live only on
  -- the 0.25s ticker, sending only if it happened to catch the throttled system idle -- but
  -- this handler gives the slot away synchronously the instant it opens, so under Auto, with
  -- the browse scan always hungry, the ticker essentially never saw an idle moment. The walk
  -- therefore only ran once the scan STOPPED. That is the whole of "stopping the scan deleted
  -- my deals": the rows had been sitting there unverified the entire time, and stopping is
  -- simply when the checks finally got to run and refuse them.
  --
  -- Round-robin rather than a two-way boolean: begin at whoever follows the last one served and
  -- take the first that is hungry, so a consumer with nothing to do never costs a slot and
  -- neither can starve the other. The walk is asked by TRYING it -- deciding whether it wants a
  -- slot is the same work as taking one, so stepVerifyWalk both answers and acts.
  --
  -- Note: the verify walk already skips a row with a fresh verdict (stepVerifyWalk's pass-1
  -- check), and a drill-down verdict lands in the exact same verdicts table via stampVerdict --
  -- so "the verify walk keeps running only for rows that have no drill-down verdict" (design
  -- doc §3) is already true with no further guard needed here.
  --
  -- And the Sell tab's pricing walk, while the tab is on screen. A pass that is not Auto's goes on
  -- paging behind the tab: WoW: Forever's scan asks for one after reading the full list
  -- (Core/ForeverScan.lua), and the tab switch only stops a pass when Auto is off. Core/Init.lua
  -- hands the readiness event to this arbiter first and to the Sell tab after it, so with the watch
  -- loop and the verify walk standing down the pass took every slot, and the walk read the flag
  -- false behind each page: twenty seconds of a tab pricing nothing (owner's Sell journal,
  -- 2026-12-09, `yield not-ready` while the scan was browsing). As a member here it gets every
  -- other turn. It is asked by trying, like the verify walk: GC.Sell.OnThrottleReady answers
  -- whether it sent, and a turn it could not use (a key not cached yet, a post on the wire, the
  -- player busy) goes to the pass in the same call. It claims under its own name, as ever.
  for step = 0, #SLOT_ORDER - 1 do
    local index = (slotTurn - 1 + step) % #SLOT_ORDER + 1
    local who = SLOT_ORDER[index]
    local served = false
    if who == "watch" then
      local scanner = GC.Sniper.scanner
      if scanner and scanner.Wants and view == "deals" and scanner:Wants() then
        served = GC.Sniper._GrantWatchSlot()
      end
    elseif who == "verify" then
      served = stepVerifyWalk()
    elseif view == "sell" and GC.Sell and GC.Sell.OnThrottleReady then
      served = GC.Sell.OnThrottleReady() == true
    end
    if served then
      slotTurn = index % #SLOT_ORDER + 1
      GC.Sniper._slotTurn = "pass"
      return
    end
  end

  -- None of the tail wanted the turn the pass just yielded, so it is the pass's after all.
  -- This is what keeps "alternate" from manufacturing idle slots: a tail with nothing to do
  -- never costs the scan a page.
  if passWants and GC.Sniper._bookPass:OnThrottleReady() then
    GC.Sniper._NotePassSlot(drillStoodAside)
    GC.Sniper._slotTurn = "tail"
    return
  end
  -- ...or the gear loop's, when the tail had nothing to ask.
  if GC.Sniper._GearTurn(playerBusy, true) then return end
  trace("arbiter: slot unused (passWants=" .. tostring(passWants) .. ")")
end

-- ---------------------------------------------------------------------------
-- The quiet zone: the one predicate every search sender asks before it sends.
--
-- It replaces `next(activeItemID) ~= nil`, which was the wrong question in both directions.
-- activeItemID is a DISPLAY pin as well as a purchase pin -- resolvePurchase's "frozen" branch
-- (a server success with no final quote) sets it deliberately for the rest of the AH session,
-- so one such purchase used to veto every drill-down, book-pass page, watch poll and verify
-- check until the player closed the auction house: the board froze on "AUTO · SCANNING" with
-- every row showing "..." and no verdict ever landing again. And it was too narrow the other
-- way: a commodity purchase that owns the client's single commodity flow (commodityPurchase /
-- the commodityDraining tombstone) is not necessarily pinned to any row's itemID at all.
--
-- What the zone protects is the client's ONE commodity-search buffer and the throttled search
-- slot the player is waiting on. A stage is quiet when the answer to "is something of ours
-- outstanding at the server for this row" is yes: the live requery a Check is waiting on, the
-- server quote and its Confirm, the confirm itself. "check", "expired" and "frozen" are not:
-- nothing is in flight, the player is reading, and the board must keep working underneath.
--
-- Nor is "ready", and counting it as quiet was the expensive mistake. An armed quote has nothing
-- outstanding at the auction house: the numbers are already in, and the addon is waiting on a
-- human being to read them and click. Counting it as quiet froze every search consumer in the
-- addon for as long as the dialog stood there -- LIM.ARM_TIMEOUT_SECONDS of a dead board, and
-- the Sell tab stuck on "Waiting for the purchase to finish…" -- for a purchase nobody had
-- made yet. Nothing about the gold depends on the freeze: the Buy click spends from the
-- immutable decision snapshot the Check already took (see onDialogPrimaryClick), not from the
-- client's search buffer, so a background search cannot move a single number the player is
-- reading. Everything from the purchase call onward stays quiet, exactly as before.
function GC.Sniper._StageIsQuiet(stage)
  return stage == "requerying" or stage == "buying"
    or stage == "confirm" or stage == "requote" or stage == "confirming"
end

-- The raw read, with no expiry: is the zone open right now. Split out from IsPurchaseQuiet
-- below so the bounded veto can ask the same question again after it has released what it can.
function GC.Sniper._QuietZoneOpen()
  if commodityPurchase or commodityDraining then return true end
  local shown = dialog and dialog.row
  if shown and GC.Sniper._StageIsQuiet(shown.purchaseStage) then return true end
  for i = 1, #rows do
    local stage = rows[i].purchaseStage
    -- Cheap first: a pooled row is idle (stage nil) almost always, and this runs on every
    -- throttle-ready event.
    if stage and GC.Sniper._StageIsQuiet(stage) then return true end
  end
  return false
end

-- The bounded half of the veto. Commodity purchase events carry no attempt identifier and, as
-- this batch learned the hard way, may never arrive at all: an "Internal auction error" fires
-- none of the three terminal events, so the attempt that raised it holds the zone open for
-- good. Everything still mid-flight is therefore returned to the player as a Check they can
-- re-run, the unconfirmed tombstones are dropped, and the board starts moving again.
--
-- Never touches a CONFIRMED attempt (in either slot) or the row it owns: gold may have moved,
-- so freeing that row for a silent retry could buy the same lot twice. Those settle through
-- their own terminal event or GC.Sniper._ReleaseStrandedConfirmed, and the row they own is
-- released by the NEXT window once that has happened.
function GC.Sniper._ReleaseQuietZone()
  local note = GC.L["no answer from the auction house"] .. GC.L[". Check again"]
  for i = 1, #rows do
    local row = rows[i]
    local stage = row.purchaseStage
    local owned = (commodityPurchase and commodityPurchase.confirmed and commodityPurchase.row == row)
      or (commodityDraining and commodityDraining.confirmed and commodityDraining.row == row)
    if stage and GC.Sniper._StageIsQuiet(stage) and not owned then
      local deal = row.purchaseDeal or row.deal
      if deal and deal.itemID then
        -- Retire the requery bookkeeping exactly as scheduleRequeryTimeout does: a search that
        -- was actually sent still has to drain before a new authoritative Check can exist, or
        -- its late untagged result becomes a quote for the next click.
        local attempt = awaitingRequery[deal.itemID]
        awaitingRequery[deal.itemID] = nil
        awaitingKeyInfo[deal.itemID] = nil
        pendingRequerySend[deal.itemID] = nil
        if attempt and attempt.sent then GC.Sniper._FenceDrain(deal.itemID, attempt) end
        armCheck(row, deal, nil, note, true)
      else
        row.purchaseStage = nil
        row.purchaseDeal = nil
      end
    end
  end
  local pending = commodityPurchase
  if pending and not pending.confirmed then
    -- Non-protected, and the same settle abortRowPurchase performs: an opened server session
    -- must not be left hanging just because nothing answered it here.
    if not pending.cancelRequested then
      C_AuctionHouse.CancelCommoditiesPurchase()
      pending.cancelRequested = true
    end
    commodityPurchase = nil
  end
  if commodityDraining and not commodityDraining.confirmed then
    GC.Sniper._EndDrainHold(commodityDraining)
    commodityDraining = nil
  end
  refreshRows()
end

-- Whether the client bids only on a lot its current item results still hold. WoW: Forever does: a
-- PlaceBid on a lot another search has pushed out of them goes nowhere, with no event and no error
-- (diag/forever-item-bid, 2026-11-25: the Check's search, then three of the board's own searches,
-- then the bid -- nothing sent, "no purchase confirmation received"; the same lot searched again
-- and bid -- bought at once). UI/SniperFrame_Camelot.lua sets it. Retail was never measured, and
-- keeps what it did.
GC.Sniper._bidNeedsItsSearch = false

-- BUY in the DEALS list bidding at once on a lot a hover has just checked (GC.Sniper._OneClick).
-- UI/SniperFrame_Camelot.lua turns it on for WoW: Forever, with the client's searches counted
-- (GC.Sniper._searchSeq) and the player's switch (GC.Sniper._OneClickOn). On retail BUY opens the
-- buy window, as it always has.
GC.Sniper._oneClickRows = false
function GC.Sniper._OneClickOn() return false end
-- Whether a hover's answer (deal.prewarm) is still from the client's last item search. Retail counts
-- no searches, and asks nothing of it.
function GC.Sniper._PrewarmLatest() return true end

-- The lots the auction house answered "The item was not found." to a bid on (Core/DeadLots.lua).
-- UI/SniperFrame_Camelot.lua keeps them for WoW: Forever: told each bid (Core/PurchaseCapture.lua's
-- hook) and each answer to an item search (Core/Init.lua), it marks the bid's lot at the refusal
-- (Core/Init.lua, before either window hears it), and the lot readers (driver.itemLots,
-- driver.itemResult) pass a marked lot over. Retail keeps no such lots.
function GC.Sniper._LotBid() end
function GC.Sniper._LotsAnswered() end
function GC.Sniper._LotRefused() return nil end
function GC.Sniper._LotBought() end
function GC.Sniper._LotDead() return false end

-- The window armed on a realm lot, on a client that bids only on a lot its search still holds: the
-- auction house's search stays the lot's from the arm to the click, or to the arm's own expiry
-- (LIM.ARM_TIMEOUT_SECONDS moves the stage on), as the BUY tab holds its own (GC.Buy.HoldsSearch).
-- One thing goes all the same: a page of the browse already open, which leaves the lot in its
-- results (measured 01.12.2026, UI/SniperGearLoop_Camelot.lua's GC.Sniper._GearWindowPage).
-- _StageIsQuiet leaves "ready" out on purpose, for a commodity, whose buy reads no search.
function GC.Sniper._HoldsLotSearch()
  if not GC.Sniper._bidNeedsItsSearch then return false end
  local row = dialog and dialog.IsShown and dialog:IsShown() and dialog.row
  if row then
    return row.purchaseStage == "ready" and row.deal ~= nil and not row.deal.isCommodity or false
  end
  -- The same hold for the lot that BUY in the list, or the DEALS key, would bid on at once
  -- (GC.Sniper._OneClick): its search stays the client's last for as long as a press looks to be coming
  -- (GC.Sniper._LotWanted). A page of AUTO's gear browse still goes (GC.Sniper._GearWindowPage).
  -- And while that lot's search is still out: one sent behind it makes its answer old before it lands.
  -- And while it waits for its turn to be sent (GC.Sniper._AimOwed).
  local aim = GC.Sniper._AimRow()
  if not aim or not aim.deal then
    GC.Sniper._rowHold.key = nil
    return false
  end
  if GC.Sniper._OneClick(aim) then return GC.Sniper._LotWanted(aim) end
  if not GC.Sniper._OneClickOn() then return false end
  if GC.Sniper._Warming(aim.deal) then
    if not GC.Sniper._PressDue(aim) then GC.Sniper._rowHold.last = GetTime() end
    return true
  end
  return GC.Sniper._AimOwed() and (GC.Sniper._PressDue(aim) or GC.Sniper._RowsMayHold())
end

-- Whether the pointer is on the row's BUY button.
function GC.Sniper._OnBuy(row)
  local btn = row and row.buy
  return btn ~= nil and btn.IsMouseOver ~= nil and btn:IsShown() and btn:IsMouseOver() or false
end

-- Whether a press on `row` is all but made: the pointer is on its BUY, a press already waits on it, or the key
-- or the wheel is buying.
function GC.Sniper._PressDue(row)
  local aim = GC.Sniper._keyAim
  return GC.Sniper._OnBuy(row) or (GC.Sniper._rowWait ~= nil and GC.Sniper._rowWait.row == row)
    or GC.Sniper._WheelBuys() or (aim ~= nil and GetTime() - aim.at <= LIM.PREWARM_TTL_SECONDS)
end

-- The rows a pointer goes over and AUTO share one search slot. `since` and `last`: when the rows began to keep
-- it from AUTO, and when they last did. `turn`: until when it is AUTO's. `key` and `from`: the deal under the
-- pointer, and since when its lot has been ready there: a pointer at rest has one wait, not one after another.
GC.Sniper._rowHold = { since = 0, last = 0, turn = 0 }

-- Whether a row under the pointer, with no press due (GC.Sniper._PressDue), may have the slot now. Its own
-- search takes one from AUTO as the wait for a press does, so both ask here. The rows' time begins after each
-- turn of AUTO's, and once they have left the slot alone for as long as one.
function GC.Sniper._RowsMayHold()
  local hold, now = GC.Sniper._rowHold, GetTime()
  if now < hold.turn then return false end
  if hold.turn > hold.since or now - hold.last >= LIM.AUTO_TURN_SECONDS then hold.since = now end
  if now - hold.since >= LIM.ROW_HOLD_SECONDS and autoScan:State() ~= "OFF" then
    hold.turn = now + LIM.AUTO_TURN_SECONDS
    return false
  end
  hold.last = now
  return true
end

-- Whether a press on the checked lot of `row` looks to be coming: one is due (GC.Sniper._PressDue), of the key or
-- the wheel for LIM.PRESS_HOLD_SECONDS from its last turn or the lot's answer, or the pointer came onto the row
-- within LIM.ROW_HOLD_SECONDS and the rows' time is not up. After that the searches go on, and the lot is searched
-- again as the pointer comes onto BUY (GC.Sniper._TickOneClick) or with the next press.
function GC.Sniper._LotWanted(row)
  if GC.Sniper._OnBuy(row) or (GC.Sniper._rowWait and GC.Sniper._rowWait.row == row) then return true end
  local now, warm = GetTime(), row.deal and row.deal.prewarm
  if not warm then return false end
  if GC.Sniper._PressDue(row) then
    local pressed = GC.Sniper._keyAim and GC.Sniper._keyAim.at or 0
    return now - math.max(warm.at, pressed) <= LIM.PRESS_HOLD_SECONDS
  end
  local hold, key = GC.Sniper._rowHold, GC.Sniper._RowKey(row.deal)
  if hold.key ~= key then hold.key, hold.from = key, now end
  return now - hold.from <= LIM.ROW_HOLD_SECONDS and GC.Sniper._RowsMayHold()
end

-- How many seconds more the pointer on BUY keeps AUTO's searches waiting, or nil: DEALS' readout says it.
function GC.Sniper._LotHeldFor()
  local aim = GC.Sniper._bidNeedsItsSearch and GC.Sniper._AimRow() or nil
  if not (aim and aim.deal and GC.Sniper._OnBuy(aim) and GC.Sniper._OneClick(aim)) then return nil end
  return math.max(0, LIM.PREWARM_TTL_SECONDS - (GetTime() - aim.deal.prewarm.at))
end

-- Whether the search of the row the next press is for waits for a turn at the auction house, and
-- the row it waits for (or nil, none). WoW: Forever's (UI/SniperFrame_Camelot.lua).
function GC.Sniper._AimOwed() return false end
function GC.Sniper._AwaitTurn() end

-- The row the pointer is on: the hovered one, or -- on WoW: Forever, for BUY in the list -- the row a
-- hover last warmed while the pointer is still within it. Its BUY button takes the mouse from the row
-- (the row's OnLeave, as GC.Sniper._RowUnderCursor says), and the click comes from there.
function GC.Sniper._PointerRow()
  if hoveredRow then return hoveredRow end
  local row = GC.Sniper._warmRow
  if row and row.IsVisible and row:IsVisible() and row.IsMouseOver and row:IsMouseOver() then return row end
  return nil
end

-- The row the next press buys from: the one the pointer is on, or -- for as long after a press of
-- the DEALS key as a hover's answer stands -- the one the key is on (GC.Sniper._StepTarget). Its lot is
-- asked for ahead of the press, and its button carries the lightning mark. With the wheel buying
-- (GC.Sniper._WheelBuys) it is the key's for as long as that is on.
function GC.Sniper._AimRow()
  local aim = GC.Sniper._keyAim
  if aim and GetTime() - aim.at <= LIM.PREWARM_TTL_SECONDS or GC.Sniper._WheelBuys() then
    return GC.Sniper._StepTarget()
  end
  return GC.Sniper._PointerRow()
end

-- Whether the lot a Buy click would bid on has left the client's item results all the same: a
-- search the hold above cannot stop (another addon's, the player's own) pushed it out. Asked once
-- per lot (row.lotSearchedAgain): a lot its own search again still does not show is bid on as
-- before, so a key read wrong can never keep the window turning Buy into Check.
function GC.Sniper._LotLeftSearch(row, deal, candidate)
  if not GC.Sniper._bidNeedsItsSearch or deal.isCommodity or type(candidate) ~= "table" then return false end
  if row.lotSearchedAgain == candidate.auctionID then return false end
  local key = GC.Acquisitions.LotItemKey(deal.itemID, candidate)
  local okN, n = pcall(C_AuctionHouse.GetNumItemSearchResults, key)
  for i = 1, (okN and type(n) == "number") and n or 0 do
    local ok, info = pcall(C_AuctionHouse.GetItemSearchResultInfo, key, i)
    if ok and type(info) == "table" and info.auctionID == candidate.auctionID then return false end
  end
  return true
end

function GC.Sniper.IsPurchaseQuiet()
  -- The BUY tab owns the shared commodity purchase slot right now -- the same veto a sniper
  -- attempt would hold. GC.PurchaseSlot.MAX_SECONDS expires nothing by itself; IsBusy() is what
  -- applies that bound, so a leaked BUY claim cannot veto the scanner/pre-warm/drill queue/
  -- arbiter for the rest of the session the way a bare Owner() check would.
  if GC.PurchaseSlot and GC.PurchaseSlot.Owner() == "buy" and GC.PurchaseSlot.IsBusy() then return true end
  -- BUY 2.0 week 2: a gear line's read holds the auction house's search from its first search to
  -- its bid -- PlaceBid buys only while the lot's own buy search is the current one, so a drill, a
  -- keys batch, a pass page or the Sell walk sent in between would make the bid buy nothing.
  if GC.Buy and GC.Buy.HoldsSearch and GC.Buy.HoldsSearch() then return true end
  -- The same hold for this window's lot, where the client needs it (GC.Sniper._HoldsLotSearch).
  if GC.Sniper._HoldsLotSearch() then return true end
  if not GC.Sniper._QuietZoneOpen() then
    GC.Sniper._quietSince = nil
    return false
  end
  local now = GetTime()
  if not GC.Sniper._quietSince then
    GC.Sniper._quietSince = now
    return true
  end
  if now - GC.Sniper._quietSince <= LIM.QUIET_ZONE_MAX_SECONDS then return true end
  -- A dialog on screen keeps the zone for as long as it is up: the player is mid-purchase and
  -- the pass is paused for the dialog anyway (GC.Sniper.NotifyDialogOpened), so there is
  -- nothing to release and nobody being starved. Closing it resolves the row.
  if dialog and dialog.IsShown and dialog:IsShown() then return true end
  GC.Sniper._ReleaseQuietZone()
  if GC.Sniper._QuietZoneOpen() then
    -- A confirmed attempt survived the release. Restart the clock rather than re-running the
    -- release on every single call for the rest of its life.
    GC.Sniper._quietSince = now
    return true
  end
  GC.Sniper._quietSince = nil
  return false
end

-- D: true while a Full Scan is paging (or queued to start) or a purchase attempt is mid-flight
-- -- GC.Sell's own quote walker (Services/Sell/Walk.lua) checks this before every send and simply
-- refuses/waits while it's true, so the Sell tab's traffic can never compete with, or queue
-- ahead of, a scan or a buy requery on the shared throttled message system.
function GC.Sniper.IsBusy()
  if GC.Sniper._bookPass:IsPaging() then return true end
  return GC.Sniper.IsPurchaseQuiet()
end

-- Whether something the PLAYER is waiting on owns the throttled search slot: a
-- Check requery, or a purchase in flight -- the quiet zone above, in one word.
-- Short-lived, and nothing else may take the slot out from under it.
--
-- Deliberately narrower than IsBusy, which also counts the full browse scan. The
-- Sell tab used to stand aside for IsBusy, and under Auto the browse scan runs
-- back to back with a two-second breather forever -- so the Sell tab could never
-- price anything at all, and Refresh looked hung until a reload happened to
-- catch a gap. A background convenience does not get to starve the screen the
-- player is actually looking at; the scan may run slightly slower for it, and
-- its own watchdog and Auto's retry already cover a disturbed pass.
function GC.Sniper.IsSearchCritical()
  return GC.Sniper.IsPurchaseQuiet()
end

-- Task 9 fix round 1 (I4): one-line accessor over the existing `ahOpen` local (set true on
-- OnAuctionHouseShow, false on OnAuctionHouseClosed) -- GC.SellOwned.Request checks
-- this before ever calling C_AuctionHouse.QueryOwnedAuctions, so a stray owned-lots refresh
-- (e.g. the tab-show/ghost-Refresh paths firing after the player has already left the AH) can't
-- issue a query with no live session to answer it.
function GC.Sniper.IsAHOpen()
  return ahOpen
end

-- Shared by both the dialog-requery router branch and the Task 8 pre-warm branch below, so
-- the two paths always shape a search result into a "liveDeal" the exact same way -- a
-- deal.prewarm cache and a live finishRequery landing are indistinguishable to
-- applyRequeryResult by construction, not by coincidence.
--
-- M8: this is not only a reader. On the cap path it WRITES the Items board (the cap deal goes
-- into GC.Sniper._realmDeals), files that deal's verdict, and queues its board-ring into
-- pendingCapPings -- see the cap branch below.
-- `deal`: the row the search was for, whose own ceiling a WoW: Forever lot is held to.
local function evaluateLiveItemDeal(itemID, deal)
  if not driver.itemResult(itemID) then return nil end
  -- Live price caps, addon task 5: judged against the player's own price FIRST -- see the
  -- matching branch in evaluateLiveCommodityDeal above for why GC.Caps.For needs no market
  -- reference to fire, and Core/Caps.lua for the contract. Falls through to the ordinary
  -- realm/region verdict below when no lot qualifies under the cap.
  local cap = GC.Caps and GC.Caps.For(itemID)
  if cap then
    local capDecision = GC.Caps.DecideRealm(cap, driver.itemLots(itemID))
    -- A followed group's gear far under its usual price is left off as a flip is
    -- (GC.Sniper._GearPastReach): the price, not a find. The player's own price is theirs.
    if capDecision and cap.followed and GC.Sniper._GearPastReach(itemID, capDecision.unit, cap.usual) then
      capDecision = nil
    end
    local capDeal = capDecision and buildCapDeal(itemID, false, capDecision, cap)
    -- Under the player's Min profit, as on the commodity side (GC.DealMath.GroupRowAdmits).
    if capDeal and GC.DealMath and not GC.DealMath.GroupRowAdmits(capDeal, GC.db.settings.sniper) then capDeal = nil end
    if capDeal then
      GC.Sniper._realmDeals[itemID] = capDeal
      GC.FullScan.CapDeals(GC.Sniper._realmDeals, WIN.ROW_CAP)
      -- Addon task 6: queued for the board-ring while it is news by GC.Caps' own dedup -- a
      -- realm lot rings once per resolved auctionID, however many drills/polls see it again.
      GC.Sniper._QueueCapPing(capDeal)
      local capLive = { isCommodity = false, decision = capDecision }
      -- Final review I1, exactly as on the commodity side above: the verdict belongs to the row
      -- the cap decision built, at the qualifying lot's own unit price -- not to the browse
      -- floor the drill was queued at. See evaluateLiveCommodityDeal for the whole account.
      stampVerdict(capDeal, capLive)
      return capLive
    end
    -- Follow-up 2: these are the item's lots, read live, and not one of them is at or under the
    -- player's price at its item level -- proof the YOUR PRICE row is wrong, however long the keys
    -- batch's aggregate floor says otherwise. It used to stand until the next cap batch let it
    -- go. It comes down now, the way a listing that has gone does (applyRequeryResult); only a cap
    -- row, the realm poll keeps its own. No ratchet is let go: the lots are not gone, and the poll
    -- re-reports the floor the moment it moves. A buy window this Check came from keeps its own row
    -- and says what the lot it names misses (GC.Sniper._CapMiss).
    local held = GC.Sniper._realmDeals[itemID]
    if held and held.cap then GC.Sniper._realmDeals[itemID] = nil end
  end
  -- WoW: Forever: a row from the player's own scan buys one auction at or under its ceiling,
  -- named by its auctionID -- the live per-auction walk's own answer (GC.Sniper._DecideCeilingLot).
  -- The lots are walked only for an item with a ceiling: on retail, never.
  -- A gear flip's also weighs the item's other keys, which this search does not read, and whether
  -- the gear loop read them lately: the answer keeps what it weighed (`otherKey`, `fresh`) and under
  -- which key (`searched`), for the click it stands for (GC.Sniper._PrewarmStands).
  local key = deal and GC.Sniper._RowKey(deal) or itemID
  if GC.ForeverDeals and GC.ForeverDeals.CeilingFor and GC.ForeverDeals.CeilingFor(key) then
    local lots = driver.itemLots(itemID)
    local searched = driver.lastSearchKey[itemID]
    local otherKey, fresh = GC.Sniper._GearOtherKeyFloor(itemID, searched), GC.Sniper._GearMarketFresh(itemID)
    -- The search read the piece's whole market: its key names no suffix and the loop read no other
    -- key of it (SniperDecision._GearFlipLot's `oneKey`). The key it went out with, else the bare one.
    local oneKey = ((type(searched) == "table" and searched.itemSuffix) or 0) == 0 and otherKey == nil
    local ceilingLot = GC.Sniper._DecideCeilingLot(itemID, lots, driver.ownItemLots(itemID), otherKey, fresh, oneKey, key)
    if ceilingLot then
      GC.Sniper._GearOutcome(itemID, ceilingLot, #lots, key)
      return { isCommodity = false, decision = ceilingLot, otherKey = otherKey, fresh = fresh, oneKey = oneKey,
        searched = searched }
    end
  end
  -- Sniper phase 2: a realm item the import carries a region reference for gets the realm
  -- verdict -- a real comparison of the cheapest COMPARABLE lot against a price measured
  -- across the region, naming that exact auction as a candidate. It is still never SAFE and
  -- never `buyable`; what changed is that there is now something honest to compare against.
  --
  -- Everything else keeps v1's behaviour exactly: Evaluate with no commodity book, which
  -- visibly explains why it remains WATCH and never constructs a candidate at all.
  local stored = GC.Data.GetItemValue(itemID)
  if stored and stored.kind == "realm_item" then
    -- Every realm item answers here, with or without a region reference. Without one there is
    -- no board row for it any more (Core/DealMath.lua), but a PIN is an explicit instruction
    -- and a pinned row can still be Checked -- and the answer it gets has to be the sentence
    -- that says what would change it, not a comparison against a two-listing median.
    local value = GC.Sniper._RealmValue(itemID)
    return { isCommodity = false, decision = GC.SniperDecision.EvaluateRealm(
      driver.itemLots(itemID), value and value.mv or nil, value and value.refIlvl or 0,
      GC.db.settings.sniper) }
  end
  return { isCommodity = false, decision = evaluateLive(itemID, nil) }
end

-- WoW: Forever: the client reads the bid's own search again by itself once the bid is through, a
-- moment later and with no search sent (measured 2026-12-22), so the next lot of the row just bought
-- from is known without asking: its row is checked on that answer, as on a hover's. Only while no
-- other search has gone since the bid, and never on the lot just bought, should the list still
-- hold it.
function GC.Sniper._NextLot(itemID)
  local bought = GC.Sniper._boughtLot
  if not bought or bought.itemID ~= itemID or bought.seq ~= GC.Sniper._searchSeq then return end
  local row = GC.Sniper._AimRow()
  local deal = row and row.deal
  if not deal or row.purchaseStage or GC.Sniper._RowKey(deal) ~= bought.key then return end
  local data = evaluateLiveItemDeal(itemID, deal)
  local candidate = data and data.decision and data.decision.candidate
  if not candidate or data.decision.cap then return end
  GC.Sniper._boughtLot = nil
  deal.prewarm = { data = data, at = GetTime(), seq = GC.Sniper._searchSeq }
  stampVerdict(deal, data)
  if hoveredRow == row then GC.Sniper._RepaintRow(row) end
end

-- The old search a Check waited out (startRequery's drain case) has answered. The Check of a row the
-- gear loop keeps (`live`, WoW: Forever alone) goes out now, if its window still shows that row
-- waiting: the loop Checks its finds by itself, and the versions of an item stand side by side, so a
-- press while such a check was on its way asked for a second press (2026-12-17). A search, never a
-- purchase: Buy arms on its answer as after any Check. Every other row keeps the second press.
function GC.Sniper._AfterDrain(wait)
  local row, deal = wait.row, wait.deal
  if not (deal.live or GC.Sniper._VersionKeyed(deal)) then return end
  if not (dialog and dialog:IsVisible() and dialog.row == row) then return end
  if row.purchaseStage ~= "check" or row.purchaseToken ~= wait.token then return end
  dialog.primaryBtn:Disable()
  setDialogStatus(GC.L["checking live price..."])
  startRequery(row, deal)
end

-- Both search-result events can carry EITHER consumer, BOTH, or neither: a dialog-open
-- requery (awaitingRequery[itemID]) and a hover pre-warm (prewarmAttempt.itemID == itemID) are
-- independent, separately-keyed waiters on the same underlying SendSearchQuery/
-- COMMODITY-equivalent traffic. openDialog retires the matching prewarm attempt for an itemID
-- starts a real purchase flow for it (see openDialog below), so in practice the two rarely
-- overlap -- but nothing here depends on that; each branch is a no-op when its own slot
-- doesn't match, regardless of what the other one does.
--
-- `itemKey` is the key the event says it answers (Core/Init.lua passes it on). Every waiter here
-- -- a drain, a Check, a pre-warm or drill -- is waiting for the search driver.sendSearch sent, so
-- an answer to another key of the same item is none of theirs (driver.answersSearch, caps fixes
-- 5b): not even a drain's, whose own answer is still on its way.
function GC.Sniper.OnItemSearchResults(itemID, itemKey)
  GC.Sniper._SearchAnswered(itemID, itemKey or { itemID = itemID })
  if not driver.answersSearch(itemID, itemKey) then return end
  if requeryDraining[itemID] then
    local draining = requeryDraining[itemID]
    local wait = GC.Sniper._drainWaitRequery[itemID]
    requeryDraining[itemID] = nil
    GC.Sniper._FinishDrainWait(itemID, draining)
    if wait and wait.draining == draining then GC.Sniper._AfterDrain(wait) end
    return -- consume the old untagged result before any authoritative Check can restart
  end
  local attempt = awaitingRequery[itemID]
  local isPrewarm = prewarmAttempt and prewarmAttempt.itemID == itemID
  if not attempt and not isPrewarm then -- neither a Task-3 dialog requery nor a Task 8 pre-warm for this item (e.g. the watchlist scanner's own search)
    GC.Sniper._NextLot(itemID)
    return
  end
  if attempt and not isCurrentRequeryAttempt(attempt) then
    -- A newer Check advanced the row token. Do not even inspect this old result: it belongs
    -- to no current attempt and must not stamp a live decision/cache by coincidence.
    awaitingRequery[itemID] = nil
    awaitingKeyInfo[itemID] = nil
    pendingRequerySend[itemID] = nil
    if not isPrewarm then return end
    attempt = nil
  end
  local liveDeal = evaluateLiveItemDeal(itemID, (attempt or prewarmAttempt).deal)
  if attempt then finishRequery(attempt, liveDeal) end
  if isPrewarm then resolvePrewarm(itemID, liveDeal) end
end

function GC.Sniper.OnCommoditySearchResults(itemID)
  GC.Sniper._SearchAnswered(itemID)
  if requeryDraining[itemID] then
    local draining = requeryDraining[itemID]
    requeryDraining[itemID] = nil
    GC.Sniper._FinishDrainWait(itemID, draining)
    return -- consume the old untagged result before any authoritative Check can restart
  end
  local attempt = awaitingRequery[itemID]
  local isPrewarm = prewarmAttempt and prewarmAttempt.itemID == itemID
  if not attempt and not isPrewarm then return end -- neither a Task-3 dialog requery nor a Task 8 pre-warm for this item (e.g. the watchlist scanner's own search)
  if attempt and not isCurrentRequeryAttempt(attempt) then
    awaitingRequery[itemID] = nil
    awaitingKeyInfo[itemID] = nil
    pendingRequerySend[itemID] = nil
    -- The requery is no longer the row's (a repaint replaced the deal under the dialog, or the
    -- token moved on), so its result arms nothing -- but the result still proves the cancelled
    -- attempt's late quote has been delivered, which is all the tombstone fenced on this
    -- requery was waiting for. Dropping the requery without this left the Buy refused for the
    -- tombstone's full 20 seconds.
    GC.Sniper._RetireFencedTombstone(attempt)
    if not isPrewarm then return end
    attempt = nil
  end
  local liveDeal = evaluateLiveCommodityDeal(itemID)
  if attempt then finishRequery(attempt, liveDeal) end
  if isPrewarm then resolvePrewarm(itemID, liveDeal) end
end

function GC.Sniper.OnPurchaseCompleted(auctionID)
  -- Before anything reads a list again: the client's own can still hold the lot for a moment.
  GC.Sniper._LotBought(auctionID)
  local row = pendingAuction[auctionID]
  if not row then return end
  local deal = row.purchaseDeal
  -- Sniper phase 2: an item auction has no server quote step -- PlaceBid pays exactly the
  -- buyout the dialog showed -- so the immutable fact this purchase is recorded from can be
  -- built right here, from the candidate the click bought on, in the same shape the commodity
  -- path hands purchaseFacts. nil facts still resolve the row; they just record nothing.
  local decision = row.decisionSnapshot
  local candidate = decision and decision.candidate
  local facts = (deal and candidate and candidate.buyout) and purchaseFacts(deal, {
    itemID = deal.itemID,
    quantity = candidate.quantity,
    total = candidate.buyout,
    market = marketForDecision(deal.itemID),
    decision = decision,
  }) or nil
  if deal and not facts then GC.Sniper._MailedUnpriced(deal.itemID, candidate and candidate.quantity or deal.qty) end
  if deal and GC.Sniper._oneClickRows then
    GC.Sniper._boughtLot = { itemID = deal.itemID, key = GC.Sniper._RowKey(deal), seq = GC.Sniper._searchSeq }
  end
  resolvePurchase(row, true,
    deal and (GC.L["sniped for "] .. GC.Util.CoinText(deal.unitPrice * deal.qty)) or GC.L["purchase complete"],
    facts)
end

-- Read-only ownership checks used by Core/PurchaseCapture.lua's post-call observers. The
-- Sniper installs its in-flight state immediately before issuing its hardware-click purchase
-- call, so the passive hook can identify our call without issuing or changing any AH action.
function GC.Sniper.OwnsCommodityPurchase(itemID, quantity)
  local pending = commodityPurchase
  if not pending or pending.itemID ~= itemID then return false end
  if quantity == nil then return true end
  local decision = pending.row and pending.row.decisionSnapshot
  return decision and decision.quantity == quantity or false
end

function GC.Sniper.OwnsAuctionPurchase(auctionID)
  return pendingAuction[auctionID] ~= nil
end

-- BUY 2.0: whether a realm bid of this window is waiting for its answer. The BUY tab does not bid
-- or start over it: an auction house error names no request.
function GC.Sniper.BidOut()
  return next(pendingAuction) ~= nil
end

-- Fix round 1 (minor 1): a confirmed attempt the server has just re-quoted (see the "confirming"
-- branch of OnCommodityPriceUpdated below: the price moved, nothing was bought, and the purchase
-- waits for another Confirm), with no window left to confirm it from -- the player closed it with
-- Escape, which works at "confirming", and is looking at another row or at the same row opened
-- again. Left there, the attempt was un-confirmed and re-armed with no window: the next window
-- stayed dark to its own expiry and then answered "finish the pending buy first" on a lit Buy;
-- on the same row opened again (whose new Check moved the token on, so the re-quote was ignored)
-- it stayed "confirmed" until the stranded release reported, for a purchase that never happened,
-- "purchase total unavailable -- inspect mailbox". Nobody can click Confirm, so it is cancelled:
-- drained into an unconfirmed tombstone that remembers it was once confirmed (a late success
-- still lands on "inspect mailbox"), its own row let go if it still holds it, the player told in
-- chat and on the status line, and whoever waited on it handed Refresh. A field, not a local: this
-- chunk sits near Lua's 200-local ceiling.
function GC.Sniper._DropRequotedConfirm(pending)
  local row = pending.row
  local holdsRow = row.purchaseToken == pending.token and row.purchaseStage == "confirming"
  local deal = pending.deal
  pending.confirmed = nil
  pending.wasConfirmed = true
  pending.lastDeal = deal
  pending.deal, pending.quote = nil, nil
  C_AuctionHouse.CancelCommoditiesPurchase()
  pending.cancelRequested = true
  drainCommodityPurchase(row)
  -- A row the same row's new Check has taken over is that Check's, and is not touched.
  if holdsRow then resolvePurchase(row, false) end
  reportDetachedCommodity({ token = pending.token, itemID = pending.itemID, deal = deal },
    GC.L["price changed after you closed the buy window: nothing was bought"])
  GC.Sniper._HandOffSettled()
end

function GC.Sniper.OnCommodityPriceUpdated(unitPrice, totalPrice)
  if commodityDraining then
    -- Price updates are non-terminal. Keep draining through every one, and re-send Cancel for
    -- a cancelled server session. A confirmed tombstone must never be cancelled after Confirm.
    if not commodityDraining.confirmed then C_AuctionHouse.CancelCommoditiesPurchase() end
    -- A Start cancelled unanswered has had its answer now: its drain is over, and the slot it
    -- held for it goes back (final money review I1).
    GC.Sniper._EndDrainHold(commodityDraining)
    return
  end
  local pending = commodityPurchase
  local row = pending and pending.row
  -- The one purchase in flight is confirmed, so this update is its re-quote, whatever the row's
  -- token now says -- and no window is showing that row at "confirming" to take it.
  if pending and pending.confirmed and row and not (dialog and dialog.row == row
      and row.purchaseStage == "confirming" and row.purchaseToken == pending.token) then
    GC.Sniper._DropRequotedConfirm(pending)
    return
  end
  if not row or pending.itemID == nil or pending.token == nil
      or row.purchaseToken ~= pending.token then
    return -- a late event cannot take ownership of a newer row/token
  end
  if row.purchaseStage == "confirming" then
    -- A price update AFTER Confirm is the server re-quoting, not a stray echo: the price moved
    -- between the quote and the Confirm click, the purchase did not happen, and Blizzard's own
    -- buy dialog handles exactly this by showing the new price and asking for another click
    -- (Blizzard_AuctionHouseBuyDialog.lua keeps COMMODITY_PRICE_UPDATED live through
    -- BuyState.Purchasing). No terminal event ever follows a re-quote, so treating the stage as
    -- deaf here left the attempt confirmed-and-owned forever: the dialog sat on "confirming
    -- purchase...", and after an AH close the confirmed tombstone refused every later commodity
    -- Buy with "waiting for previous commodity purchase to settle" until /reload. Unconfirm the
    -- attempt -- no gold moved -- and let the ordinary requote path below judge the new price
    -- exactly as it would have before Confirm (cancel on broken safety, else re-arm Confirm).
    if not pending.confirmed then return end
    pending.confirmed = nil
    -- Unconfirmed, but not forgotten. Confirm had already reached Blizzard once, and wiping the
    -- deal and quote with the flag left a late terminal event with nothing to say at all: the
    -- attempt was dropped in silence, and a player whose gold had moved was told nothing. These
    -- two are read by the drained-tombstone path below and by nothing else -- never by the
    -- Confirm gate, which still requires a fresh quoteSnapshot for the price now on offer.
    pending.wasConfirmed = true
    pending.lastDeal = pending.deal
    pending.deal = nil
    pending.quote = nil
    row.quoteSnapshot = nil
    row.purchaseStage = "buying"
    if dialog and dialog.row == row then dialog.cancelBtn:Enable() end
    -- The BUY tab's button was waiting behind this confirm (its owedElsewhere) and nothing is owed
    -- now: it says so at once rather than on its next repaint (review n1, fix round 3).
    if GC.Buy and GC.Buy.RefreshIfShown then GC.Buy.RefreshIfShown() end
  end
  local deal = row.purchaseDeal
  local decision = row.decisionSnapshot
  if not deal or deal.itemID ~= pending.itemID or not decision or not decision.buyable
      or decision.status ~= "SAFE" then
    return
  end
  pending.priceReceived = true

  -- The client keeps ONE commodity search buffer, shared with every other search this addon
  -- and the player make, so "what is in the buffer" is not the same question as "what is this
  -- item's book". driver.commodityResult is the proof: it reads level 1 for THIS itemID, and
  -- comes back nil when the buffer belongs to something else. Only then is the buffer this
  -- item's book; otherwise fall back to the book this attempt was actually armed on, which is
  -- the one the SAFE decision was made against. The server's totalPrice below is still the
  -- authority for what the entry costs -- the book only says what is being bought into.
  local levels = driver.commodityResult(deal.itemID) and driver.commodityBook(deal.itemID) or nil
  if not levels and row.armedItemID == deal.itemID then levels = row.armedLevels end
  if not levels and dialog and dialog.row == row then levels = dialog.bookLevels end
  -- Live price caps, final review C1: a capped commodity is re-judged HERE against the player's
  -- own price too, not against the market. Running the market engine over a cap decision asks
  -- it about an item a cap exists precisely BECAUSE the market has nothing to say: it answered
  -- invalid/demand_limit/thin-market, the quote was cancelled, the row requeried, the cap
  -- decided it again, the server quoted again -- a loop no amount of clicking could break, and
  -- a capped commodity simply could not be bought.
  --
  -- Caps fixes 2e/2f: judged for EXACTLY the armed quantity -- the one Confirm will buy
  -- (quoteSnapshot.quantity below) -- not for every unit the book has under the cap. The stamp
  -- below used to write that larger number into the quantity box while Confirm bought the armed
  -- one. `capFresh` is the cap decision for that quantity on this book, or `false` when the book
  -- cannot fill it at or under the cap (or there is no book to judge by), and GC.Caps.QuoteOk
  -- holds the server's quote to it: an average at or under the cap is not enough, the quote may
  -- cost no more than those units do (Core/Caps.lua says why). Anything it refuses falls through
  -- to the branch below, which is already the "re-check what remains" path a book that shrank
  -- under the plan takes -- and whatever that approves is then loud, never a quiet Confirm.
  local finalDecision
  -- A buy the player took past their own limits ("Buy anyway") is judged again past them, by the
  -- rule that armed it (GC.Sniper._DecideOver): the quote may cost no more than its units do on the
  -- book, and the character's gold has to pay it. Never re-judged under the limits it is past.
  local past = decision.over ~= nil
  local cap = not past and deal.cap and GC.Caps and GC.Caps.For(deal.itemID) or nil
  local capFresh
  if cap then capFresh = levels and GC.Sniper._DecideCap(cap, levels, decision.quantity) or false end
  local capOk = past or not GC.Caps or GC.Caps.QuoteOk(deal, unitPrice, totalPrice, capFresh)
  if past then
    finalDecision = GC.Sniper._DecideOver(row, deal, levels, decision.quantity, totalPrice)
      or { status = "AVOID", buyable = false, reasons = { "requote_broke_safety" } }
  end
  if capFresh and capOk then
    -- What Confirm pays is the server's quote, which QuoteOk has just held to the book's own
    -- cost of these units: the same, or less. The stamp and the purchase record read this.
    capFresh.entryTotal = totalPrice
    capFresh.entryUnitDisplay = math.floor(totalPrice / capFresh.quantity)
    finalDecision = capFresh
  end
  finalDecision = finalDecision or evaluateLive(deal.itemID, levels, decision.quantity, totalPrice)
  if not finalDecision.buyable or finalDecision.status ~= "SAFE" then
    -- Visual price-change thresholds are never economic approval. A 1-copper or sub-5%
    -- repriced order that breaks the fixed safety decision cancels immediately.
    C_AuctionHouse.CancelCommoditiesPurchase()
    pending.cancelRequested = true
    local tombstone = drainCommodityPurchase(row)
    -- Owner-reported 2026-09-11: Buy on a 64-unit plan while 38 remained bounced here, and the
    -- old answer -- "the price moved, Check again" -- then refused the very next Buy for the
    -- tombstone's full 20s. The quote breaking the plan does not mean nothing is worth buying:
    -- it means the book moved under the plan. So re-run the same live requery Check would, and
    -- let the decision engine pick the largest quantity the book now fills safely (38 here).
    -- The re-armed dialog still needs the player's Buy click; no purchase call is issued from
    -- this event. finishRequery retires the tombstone once THIS requery's result lands: a
    -- search reply sent after the Cancel is proof no stray quote for the cancelled attempt is
    -- still on its way. Snapshots are cleared as before -- the next decision comes from the
    -- fresh book, never from the one the quote just contradicted.
    row.purchaseDeal = nil
    row.decisionSnapshot = nil
    row.quoteSnapshot = nil
    row.armedLevels = nil
    row.armedItemID = nil
    if dialog and dialog.row == row then
      dialog.bookLevels = nil
      dialog.primaryBtn:Disable()
      hideRequoteBanner()
      setPrimaryLabel(GC.L["Buy"])
    end
    setDialogStatus(GC.SniperDecision.ReasonText("requote_broke_safety") .. " "
      .. GC.L["re-checking what remains at a safe price..."], 1, 0.82, 0)
    if frame then frame.status:SetText(GC.L["re-checking what remains at a safe price..."]) end
    local restarted = startRequery(row, (row.deal and row.deal.itemID == deal.itemID) and row.deal or deal)
    -- Only a wait that will actually be settled can retire this tombstone: whoever settles it
    -- matches on the row and token stamped here, and a fence carrying a token nothing holds is
    -- never consumed -- which used to leave every later Buy refused with "waiting for previous
    -- commodity purchase to settle" until the tombstone's own 20-second timer ran out.
    --
    -- There are two such waits. Normally it is the fresh requery, retired by finishRequery when
    -- its result lands. When the requery could not even start -- an older sent search for this
    -- item still has to drain first -- startRequery registers a drain wait instead, and THAT is
    -- the thing that will be settled (GC.Sniper._FinishDrainWait, which retires the tombstone
    -- the same way). Either is a real event with a real owner; only "neither" waits for a timer.
    local owner = restarted or GC.Sniper._drainWaitRequery[deal.itemID]
    if tombstone and owner and owner.row == row then
      tombstone.fenceRow = row
      tombstone.fenceToken = owner.token
    end
    return
  end

  local market = marketForDecision(deal.itemID)
  row.quoteSnapshot = {
    token = pending.token,
    itemID = deal.itemID,
    quantity = decision.quantity,
    total = totalPrice,
    decision = finalDecision,
    market = { sourceAt = market.sourceAt },
  }
  -- The quote waits at Confirm (or a loud requote) for the player, and the purchase with it: the
  -- claim is re-stamped now and the wait bounded well inside the claim's life (review M1) -- and
  -- never past the server's own quote, when the client can say when that runs out (fix round 4,
  -- m2). A slot that is no longer this window's ends it here (GC.Sniper._LostSlot).
  local window = GC.PurchaseSlot and GC.PurchaseSlot.QuoteSeconds
    and GC.PurchaseSlot.QuoteSeconds(LIM.CONFIRM_STALL_SECONDS) or LIM.CONFIRM_STALL_SECONDS
  if not GC.Sniper._ArmStall(pending, window) then return end
  if dialog and dialog.row == row then
    dialog.bookLevels = levels
    stampDialogFromDecision(deal, finalDecision)
  end

  -- Fix 2: the server's own live quote can exceed what's in the player's bags even when the
  -- dialog's earlier stamp looked affordable (gold spent elsewhere mid-flow, or the quote
  -- simply landed higher than the last book read) -- Confirm must never be clickable against
  -- a purchase that would fail server-side anyway. Read ONCE, above the severity split: the
  -- two requote branches below used to enable Confirm without asking, so the exact case that
  -- most often outruns the player's gold -- a price that just rose -- was the one case where
  -- the affordability gate did not run.
  local affordable = totalPrice <= GetMoney()

  -- What this row was going to cost, which every armed decision now carries -- a cap decision
  -- included (Core/Caps.lua: the sum over exactly the units it chose). The old stand-in for a
  -- cap, cheapest level x quantity, called a cap spanning two levels a 1.45x "PRICE ROSE" on its
  -- own honest quote. The fallback only keeps the arithmetic safe: no plan, no ratio.
  local entryTotal = decision.entryTotal or totalPrice
  local severity, ratio = GC.DealMath.RequoteSeverity(
    entryTotal, totalPrice, LIM.REQUOTE_WARN_RATIO, LIM.REQUOTE_LOUD_RATIO)
  -- Task 7: a cap is the player's own price, not a market read -- a quote above it is always
  -- loud, however small the rise from the entry total looked (the entry total may already have
  -- been at or near the cap, so an ordinary "warn"-sized move can still cross it). The same
  -- verdict the cap branch above reached (`capOk`, true whenever Core/Caps.lua is not loaded), so
  -- a quote that may hold units above the cap is loud too, whatever else approved it.
  local capBreach = not capOk
  if capBreach then severity = "loud" end
  if severity == "none" then
    row.purchaseStage = "confirm"
    if dialog and dialog.row == row then
      requoteArmToken = requoteArmToken + 1
      hideRequoteBanner()
      setPrimaryLabel(GC.L["Confirm"])
      if affordable then
        dialog.primaryBtn:Enable()
      else
        dialog.primaryBtn:Disable()
      end
      if refreshQtyRow then refreshQtyRow() end -- "confirm" is not "ready" -- box/quick-fill stay greyed out
    end
    if affordable then
      setDialogStatus((GC.L["quote %s. Click Confirm to buy"]):format(GC.Util.CoinText(totalPrice)))
      if frame then
        frame.status:SetText((GC.L["quote %s. Click Confirm to buy"]):format(GC.Util.CoinText(totalPrice)))
      end
    else
      setDialogStatus(GC.L["not enough gold for this quote. Cancel"], 1, 0.3, 0.3)
      if frame then frame.status:SetText(GC.L["not enough gold for this quote. Cancel"]) end
    end
    return
  end

  row.purchaseStage = "requote"
  local detail = (GC.L["%s -> %s per unit    total %s -> %s"]):format(
    GC.Util.FormatMoney(math.floor(entryTotal / decision.quantity)), GC.Util.FormatMoney(unitPrice),
    GC.Util.FormatMoney(entryTotal), GC.Util.FormatMoney(totalPrice))
  -- Final review M2: a breached cap is not a price MOVE, and reporting it as one put "PRICE
  -- ROSE 1.0x" on screen over a quote that had simply crossed the player's own ceiling -- the
  -- entry it is measured against was already AT the cap, so the multiple is about 1 by
  -- construction and says nothing. Name the two numbers that actually decide it instead: what
  -- the server is asking, and what the player said they would pay. The arming is unchanged --
  -- this is still the loud requote, with its countdown and its explicit second click.
  --
  -- Caps fixes 2f: a breach whose AVERAGE is still at or under the cap -- the quote costs more
  -- than the book's own units under the cap, or the book cannot fill the quantity under it -- is
  -- not "above your price" by that number, and saying so would print a quote under the price it
  -- claims to break. It says what is actually known: some of it may be.
  local loudHead
  if capBreach and unitPrice > deal.cap then
    loudHead = (GC.L["Above your price: quoted %s, your price %s"]):format(
      GC.Util.FormatMoney(unitPrice), GC.Util.FormatMoney(deal.cap))
  elseif capBreach then
    loudHead = GC.L["The price moved: part of this quote may be above your price"]
  else
    loudHead = (GC.L["PRICE ROSE %.1fx"]):format(ratio)
  end
  if dialog and dialog.row == row then
    if severity == "loud" then
      showRequoteBanner(loudHead, detail)
      -- armLoudConfirm re-enables Confirm once its countdown is up; a quote the player cannot
      -- pay for never gets that far, so the countdown is not started at all.
      if affordable then
        armLoudConfirm(row)
      else
        requoteArmToken = requoteArmToken + 1
        dialog.primaryBtn:Disable()
        setPrimaryLabel(GC.L["Confirm"], 1, 0.35, 0.35)
      end
    else
      requoteArmToken = requoteArmToken + 1
      hideRequoteBanner()
      if affordable then
        dialog.primaryBtn:Enable()
      else
        dialog.primaryBtn:Disable()
      end
      setPrimaryLabel(GC.L["Confirm"], 1, 0.35, 0.35)
    end
    if refreshQtyRow then refreshQtyRow() end -- "requote" is not "ready" -- box/quick-fill stay greyed out
  end
  if severity == "loud" and GC.db and GC.db.settings and GC.db.settings.sniper.sound then
    PlaySound(SOUNDKIT.RAID_WARNING)
  end
  if not affordable then
    -- The rise itself is already on the banner and in the stamped figures; what the player
    -- needs from the status line is why the button is dead.
    setDialogStatus(GC.L["not enough gold for this quote. Cancel"], 1, 0.3, 0.3)
    if frame then frame.status:SetText(GC.L["not enough gold for this quote. Cancel"]) end
    return
  end
  setDialogStatus(detail, 1, 0.3, 0.3)
  -- "still safe" is a claim the cap has just contradicted, so a breach says on the status line
  -- exactly what the banner says (M2).
  if frame then
    frame.status:SetText(capBreach and loudHead
      or (GC.L["price rose %.1fx, still safe. Confirm"]):format(ratio))
  end
end

function GC.Sniper.OnCommodityPriceUnavailable()
  if commodityDraining then
    local pending = commodityDraining
    commodityDraining = nil
    GC.Sniper._EndDrainHold(pending) -- a terminal event: the drain is over (I1)
    if pending.confirmed then
      -- This tombstone survived AH close. Its row may already be repooled, so freeze/report
      -- only detached item facts; never estimate a total or mutate an unrelated new Check.
      settleDetachedConfirmed(pending, "unavailable")
    end
    return -- terminal event for the cancelled/closed attempt, never the next one
  end
  local pending = commodityPurchase
  -- A terminal event with nothing owning the flow retires the record-only slot a released
  -- confirmed attempt left behind (see GC.Sniper._ReleaseStrandedConfirmed): the server has
  -- answered, so nothing later may be credited to it. Unavailable is not a purchase, and the
  -- release already told the player to inspect the mailbox -- there is nothing to record.
  if not pending then
    -- ...unless the BUY tab is holding a stranded confirm of its own. A commodity event carries
    -- no attempt identifier, so with a record on both sides this one cannot be shown to answer
    -- the Sniper's: dropping it here would leave the next success free to be taken by whichever
    -- window asked first. Fail closed, the same answer GC.Buy.mayOwnTerminal gives the other way.
    if GC.Buy and GC.Buy.HasStranded and GC.Buy.HasStranded() then return end
    takeStrandedConfirmed()
    return
  end
  if pending.confirmed then
    commodityPurchase = nil
    if confirmedAttemptOwnsRow(pending) then
      resolvePurchase(pending.row, true, GC.L["purchase total unavailable. Check your mail"], nil, pending.deal)
    else
      settleDetachedConfirmed(pending, "unavailable")
    end
    return
  end
  local row = pending.row
  if not row or row.purchaseToken ~= pending.token or row.purchaseDeal == nil then return end
  C_AuctionHouse.CancelCommoditiesPurchase()
  -- The server could not fill the quantity the plan asked for. That is not the same as the
  -- item being gone: a 64-unit plan with 38 left on the book lands here too, and the old
  -- "Gone" answer sent the player away from a buy that was still there for the taking
  -- (owner-reported 2026-09-11). So this is a terminal event for the attempt -- the slot is
  -- freed, nothing is credited, no tombstone (the server closed the session itself) -- and
  -- then the same live requery Check would run re-arms the dialog at whatever the fresh book
  -- fills safely. A book with nothing left still ends in "Gone", through applyRequeryResult.
  -- The re-armed Buy is the player's click; no purchase call is issued from this event.
  local deal = row.purchaseDeal
  commodityPurchase = nil
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("sniper") end
  row.purchaseDeal = nil
  row.decisionSnapshot = nil
  row.quoteSnapshot = nil
  row.armedLevels = nil
  row.armedItemID = nil
  if dialog and dialog.row == row then
    dialog.bookLevels = nil
    dialog.primaryBtn:Disable()
    hideRequoteBanner()
    setPrimaryLabel(GC.L["Buy"])
  end
  setDialogStatus(GC.L["not enough units left for that quantity, re-checking what remains..."], 1, 0.82, 0)
  if frame then frame.status:SetText(GC.L["not enough units left for that quantity, re-checking what remains..."]) end
  startRequery(row, (row.deal and row.deal.itemID == deal.itemID) and row.deal or deal)
  refreshRows()
end

function GC.Sniper.OnCommodityPurchaseSucceeded()
  if commodityDraining then
    local pending = commodityDraining
    commodityDraining = nil
    GC.Sniper._EndDrainHold(pending) -- a terminal event: the drain is over (I1)
    if not pending.confirmed then
      -- An attempt the server re-quoted after Confirm is unconfirmed again (no gold moves on a
      -- re-quote) and this one was then cancelled -- but Confirm HAD reached Blizzard once, so
      -- a success landing here means the purchase went through after all. Deliberately not
      -- recorded from the retained quote: the server replaced that price, and a cost basis
      -- taken from a total nobody was charged is worse than no row at all. The player is told
      -- to inspect the mailbox instead, which is the same answer every other "confirmed but
      -- unquotable" outcome gives.
      if pending.wasConfirmed then
        settleDetachedConfirmed({ token = pending.token, itemID = pending.itemID,
          deal = pending.lastDeal }, "unavailable")
      end
      return
    end
    settleDetachedConfirmed(pending, "success")
    return
  end
  local pending = commodityPurchase
  if not pending then
    -- Nothing owns the flow any more. A confirmed attempt whose ownership was released while
    -- the server stayed silent (GC.Sniper._ReleaseStrandedConfirmed) keeps its immutable quote
    -- in a record-only slot for exactly this: the success is late, but the gold left the bags
    -- and the books have to say so.
    --
    -- Not while the BUY tab holds a stranded confirm too: the event says nothing about which
    -- window's purchase it answers, and booking it here would put a goldcap_sniper row on the
    -- site for a purchase that may well have been BUY's. Fail closed, exactly as
    -- GC.Buy.mayOwnTerminal does when this side is the one holding a record.
    if GC.Buy and GC.Buy.HasStranded and GC.Buy.HasStranded() then return end
    local stranded = takeStrandedConfirmed()
    if stranded then settleDetachedConfirmed(stranded, "success") end
    return
  end
  if not pending.confirmed then return end
  if not confirmedAttemptOwnsRow(pending) then
    commodityPurchase = nil
    settleDetachedConfirmed(pending, "success")
    return
  end
  local row = pending.row
  local deal = pending.deal
  local quote = pending.quote
  if not deal or not quote or quote.token ~= pending.token or quote.itemID ~= pending.itemID
      or not quote.decision or quote.decision.status ~= "SAFE" then
    -- Frozen: no price to record, but the quote this attempt confirmed says how many were bought.
    if quote and quote.token == pending.token and quote.itemID == pending.itemID then
      GC.Sniper._MailedUnpriced(pending.itemID, quote.quantity)
    end
    resolvePurchase(row, true, GC.L["purchase total unavailable. Check your mail"])
    return
  end
  local purchase = purchaseFacts(deal, quote)
  if not purchase then GC.Sniper._MailedUnpriced(deal.itemID, quote.quantity) end
  resolvePurchase(row, true, purchase and (GC.L["bought %d x %s"]):format(purchase.quantity,
    GC.Sniper._ItemLabel(deal.itemID))
    or GC.L["purchase total unavailable. Check your mail"], purchase, deal)
end

function GC.Sniper.OnCommodityPurchaseFailed()
  if commodityDraining then
    local pending = commodityDraining
    commodityDraining = nil
    GC.Sniper._EndDrainHold(pending) -- a terminal event: the drain is over (I1)
    if pending.confirmed then settleDetachedConfirmed(pending, "failed") end
    return -- terminal event for the cancelled/closed attempt, never the next one
  end
  local pending = commodityPurchase
  -- Same retirement as the unavailable path above: the server answered the released attempt,
  -- and a failure is proof no gold moved, so the record-only slot is dropped without a word.
  if not pending then
    -- And the same refusal: with a stranded confirm on the BUY side too, this failure cannot be
    -- shown to be the answer to the Sniper's. Dropping the record on it would free the NEXT
    -- success to be booked as the Sniper's when it was the other window's.
    if GC.Buy and GC.Buy.HasStranded and GC.Buy.HasStranded() then return end
    takeStrandedConfirmed()
    return
  end
  if pending.confirmed then
    commodityPurchase = nil
    if confirmedAttemptOwnsRow(pending) then
      resolvePurchase(pending.row, false, GC.L["commodity purchase failed"])
    else
      settleDetachedConfirmed(pending, "failed")
    end
    return
  end
  local row = pending.row
  if not row or row.purchaseToken ~= pending.token or row.purchaseDeal == nil then return end
  commodityPurchase = nil
  resolvePurchase(row, false, GC.L["commodity purchase failed"])
end

-- AUCTION_HOUSE_SHOW_ERROR (Core/Init.lua). Observed live 2026-09-11: the red "Internal
-- auction error." the player saw over the columns came with no commodity terminal event and no
-- search result behind it, so every wait this addon had open at that moment was waiting for
-- something that never arrived -- which is how a purchase ended up owning the search slot for
-- the rest of the session, and how a Check sat on "..." until its own timeout. Blizzard
-- documents no ordering guarantee either way, so this treats the error as the terminal event
-- it appeared to be, and every path below is written to be harmless if a real one still lands.
--
-- Not a purchase call and not a cancel: an unconfirmed attempt is settled here as failed
-- (nothing was confirmed, so no gold moved), and CancelCommoditiesPurchase stays where it
-- already lives. A CONFIRMED attempt is never resolved from here for the same reason the
-- confirming timeout does not resolve one -- gold may have moved and the row must not be freed
-- for a retry that buys the same lot twice; it is told what happened and left to its own
-- terminal event or GC.Sniper._ReleaseStrandedConfirmed. A success that already landed
-- resolved its row and cleared the slot, so there is nothing here for this to swallow.
-- The wiki documents one payload argument, `error` (Enum.AuctionHouseError), and no public
-- mapping to text. Blizzard_AuctionHouseUI carries its own table, so ask the client for the
-- sentence and fall back to our own rather than reimplementing 27 error strings. The asking is
-- Core/Util.lua's AuctionHouseErrorText -- AuctionHouseUtil.GetErrorText, the lookup the default
-- UI prints with. This read `_G.AuctionHouseErrorMessages`, a table the client does not have,
-- so every error said the generic sentence.
function GC.Sniper.OnAuctionHouseError(errorCode)
  -- Final money review M1: an error only a Sell post can raise is that post's answer, and none of
  -- this window's -- a Buy window can stay open over the Sell tab. Read as the purchase's own, it
  -- settled an unconfirmed purchase and let the slot go with the Start's answer still coming. The
  -- mirror of the Sell tab ignoring the codes only a bid can raise (GC.Sell._ErrorKind).
  if GC.Sell and GC.Sell._ErrorKind and GC.Sell._ErrorKind(errorCode) == "post" then return end
  local text = (GC.Util and GC.Util.AuctionHouseErrorText and GC.Util.AuctionHouseErrorText(errorCode))
    or GC.L["the auction house reported an error"]
  -- WoW: Forever: a bid the mouse wheel made from the list, on a lot somebody bought first (the "item
  -- was not found" below). Nothing was bought and nothing of it is on its way, and the player is
  -- buying one deal after another: no window comes up, the row is let go at the end of this, once the
  -- searches out have been retired, and its item is asked for again.
  local passed = GC.Sniper._ListBid()
  if not (passed and passed.wheel and GC.Sniper._LotDead(passed.row.purchaseDeal.auctionID)) then passed = nil end

  local pending = commodityPurchase
  local row = pending and pending.row
  if row and row.purchaseToken == pending.token and GC.Sniper._StageIsQuiet(row.purchaseStage) then
    if pending.confirmed then
      if dialog and dialog.row == row then
        dialog.cancelBtn:Enable()
        setDialogStatus(text, 1, 0.3, 0.3)
        GC.Sniper._MarkStuck(row, row.purchaseToken)
      end
    elseif row.purchaseStage == "buying" and not pending.priceReceived then
      -- Load-bearing round (M-2): a code a purchase shares with a post or a search, landing while
      -- the Start has had no answer, may be somebody else's -- and the Start's own answer is then
      -- still coming. Cancelled and drained, the slot held for it (drainCommodityPurchase), never
      -- settled with the slot let go: the late quote would reach whichever window started next.
      abortRowPurchase(row, text)
    else
      commodityPurchase = nil
      if commodityDraining and not commodityDraining.confirmed then
        GC.Sniper._EndDrainHold(commodityDraining)
        commodityDraining = nil
      end
      resolvePurchase(row, false, text)
    end
  end

  -- An item auction's bid (PlaceBid) in the buy window: no purchase slot and no quote, so nothing
  -- above settles it, and its completion may still land. The window says the error at once instead
  -- of waiting out its timeout, and leaves Cancel (and the keys) as the way out; nothing is resolved.
  -- A bid from the list has no window yet: it opens to say this.
  if not passed then GC.Sniper._RevealBid() end
  local open = dialog and dialog.row
  if open and open.purchaseStage == "buying" and open.purchaseDeal and not open.purchaseDeal.isCommodity then
    local lot = open.purchaseDeal.auctionID
    if GC.Sniper._LotDead(lot) then
      -- WoW: Forever: this bid's own "The item was not found." (Core/Init.lua had the lot marked
      -- before this ran, GC.Sniper._LotRefused). Nothing was bought and nothing of it is still on
      -- its way, so the purchase is let go here: the window says what happened in its own words and
      -- offers Check, whose search passes the lot over (driver.itemLots) and arms the next one while
      -- it is still a deal. Never a bid from here: the Check is the player's next press. Let go in
      -- `pendingAuction` too, or a later read with the lot passed over would take it as bought
      -- (driver.onDeal).
      pendingAuction[lot] = nil
      text = GC.L["Already gone: someone bought it first, or the auction house no longer has it"] .. GC.L[". Check again"]
      armCheck(open, open.deal, { status = "WATCH", reasons = { "live_verification_required" } }, text, false)
    else
      setDialogStatus(text, 1, 0.3, 0.3)
      GC.Sniper._MarkStuck(open, open.purchaseToken)
    end
  end

  -- Every live Check waiting on a search result, retired exactly as its own timeout retires
  -- it: a search that was actually sent still has to drain before a new authoritative Check
  -- can exist, and the row goes back to a button the player can press again.
  local note = GC.L["auction house error"] .. GC.L[". Check again"]
  for itemID, attempt in pairs(awaitingRequery) do
    awaitingRequery[itemID] = nil
    awaitingKeyInfo[itemID] = nil
    pendingRequerySend[itemID] = nil
    if attempt.sent then GC.Sniper._FenceDrain(itemID, attempt) end
    if attempt.row and attempt.deal and attempt.row.purchaseStage == "requerying" then
      armCheck(attempt.row, attempt.deal, nil, note, true)
    end
    GC.Sniper._ResumePausedLiveRequery(attempt)
  end
  if prewarmAttempt then
    if prewarmAttempt.sent then GC.Sniper._FenceDrain(prewarmAttempt.itemID, prewarmAttempt) end
    prewarmAttempt = nil
  end

  if passed then
    text = GC.L["Already gone: someone bought it first, or the auction house no longer has it"]
    resolvePurchase(passed.row, false, text)
  end

  -- The client's own words, held on the status line long enough to be read -- the board is
  -- otherwise repainting a progress line several times a second over the top of it.
  setStatus(text, 10)
end

-- Armed by the hardware Confirm click for the exact attempt it confirmed. A confirmed attempt
-- normally settles through one of the three terminal events within a second or two; when none
-- ever arrives (dropped event, disconnect mid-buy, a server that answered with nothing) the
-- attempt must not hold the single commodity slot -- owned or as a tombstone -- until /reload,
-- with every later Buy refused. Release the bookkeeping and tell the player the honest thing:
-- the buy may or may not have gone through, inspect the mailbox. Deliberately NOT a resolve of
-- the row: gold may have moved, so the row is never freed for a silent retry here -- closing the
-- dialog does that, and only after this release has cleared the ownership that would otherwise
-- make Esc/Cancel a no-op. Bound to `pending` by identity, so a later attempt in either slot is
-- never touched.
function GC.Sniper._ReleaseStrandedConfirmed(pending)
  if not pending or not pending.confirmed then return end
  local stranded = false
  if commodityPurchase == pending then commodityPurchase = nil; stranded = true end
  if commodityDraining == pending then commodityDraining = nil; stranded = true end
  if not stranded then return end
  -- Whether this attempt still owns its row has to be asked BEFORE the settle, and the row has
  -- to be frozen after it. Releasing the ownership above is what lets the player close the
  -- dialog -- but it also made the row look unowned to the quiet-zone release, which about a
  -- minute later handed it back as "Check again": the same lot, on a row whose buy may already
  -- have been paid for, one click from being bought a second time. "frozen" is the same state
  -- resolvePurchase leaves a server success it cannot price at, and it is not a quiet stage, so
  -- the quiet-zone release passes it by.
  local row = confirmedAttemptOwnsRow(pending) and pending.row or nil
  settleDetachedConfirmed(pending, "unavailable")
  -- One record per item, kept for a late terminal event to find (see takeStrandedConfirmed).
  if pending.itemID and pending.deal and pending.quote then
    GC.Sniper._strandedConfirmed[pending.itemID] = { pending = pending, at = GetTime() }
  end
  if not row then return end
  row.purchaseStage = "frozen"
  row.purchaseDeal = nil
  row.decisionSnapshot = nil
  row.quoteSnapshot = nil
  row.armedLevels = nil
  row.armedItemID = nil
  -- Keeps the deal off the board (refreshRows only preserves pinned rows) until the player
  -- closes the dialog themselves, exactly as the unpriced-success freeze does.
  if pending.itemID then activeItemID[pending.itemID] = true end
  if dialog and dialog.row == row then
    dialog.primaryBtn:Disable()
    dialog.cancelBtn:Enable()
    setDialogStatus(GC.L["purchase total unavailable. Check your mail"], 1, 0.3, 0.3)
  end
  refreshRows()
end

-- Sniper v3 §3 pause routers, forwarded from Core/Init.lua's MAIL_SHOW/MAIL_CLOSED dispatch
-- (MAIL_SHOW is also the P2 ledger's own inbox-scan trigger -- this is a second, independent
-- forward of the same event, not a replacement). Reading mail and driving the Sniper's own
-- Full Scan both hammer the throttled message system, so Auto yields for the whole mailbox
-- visit exactly like it does for a buy dialog or the player's own search.
function GC.Sniper.OnMailShow()
  feedAuto("pause:mail")
end

function GC.Sniper.OnMailClosed()
  feedAuto("resume:mail")
end

-- At an auction house open the mailbox is shut: the client runs one of these interactions at a
-- time, and opening this one closed the other. In game 2026-09-23 `/gc board` showed Auto paused
-- on "mail" at the auction house -- a MAIL_SHOW with no MAIL_CLOSED after it, which is how the
-- mailbox left by walking straight to an auctioneer can look, and nothing but an auction house
-- CLOSE let go of it, so it held Auto for the whole visit. Asked of the client first
-- (Core/Util.lua's MailboxOpen), and open only when it says so (a missing or failing call reads as
-- shut): a broken read must never hold Auto.
function GC.Sniper._ClearStaleMailPause()
  if GC.Util.MailboxOpen() ~= true then feedAuto("resume:mail") end
end

-- AutoScan pause hooks for the buy-confirmation dialog (spec §3's throttle-priority rule).
-- Called from openDialog / the dialog's own OnHide below -- future dialog work must keep both
-- call sites intact. Clearing pendingBrowsePage/pendingFullScanStart on open (regardless of
-- whether Auto itself is even on) means GC.Sniper.OnThrottleReady's scan-traffic-first order
-- (see its own comment) can never win a race against the live requery this dialog is about
-- to issue for a stale deal -- the next ready throttle slot always goes to the player's own
-- pending purchase, not a parked scan page.
function GC.Sniper.NotifyDialogOpened()
  -- (fix round 1, C1) abortFullScan(), not a bare poke at pendingBrowsePage/
  -- pendingFullScanStart -- those two flags only cover a scan PARKED waiting on the throttle
  -- system. A scan already mid-paging has scanRunning=true with neither flag set, and the
  -- machine's own addPause("dialog") (fed below) only aborts a scan it itself started
  -- (state=="SCANNING") -- a MANUAL "Scan" click is invisible to it. Leaving scanRunning
  -- stuck true forever (nothing else would ever clear it once the player's own browse query
  -- starts landing) means: the Scan button stays permanently "already in progress" (dead),
  -- GC.Sniper.IsBusy() never returns false again (deadlocks GC.Sell's throttle gate), and
  -- worse -- OnBrowseResults/OnBrowseResultsAdded are gated ONLY on scanRunning, not on whose
  -- query it was, so the player's own Browse-tab search would get ingested as if it were the
  -- next page of OUR scan. abortFullScan() clears all of that (and bumps fullScanToken,
  -- invalidating any in-flight watchdog closure from the aborted pass) regardless of who
  -- started it.
  local wasScanning = GC.Sniper._bookPass:IsPaging()
  abortFullScan()
  if wasScanning and frame then
    frame.status:SetText(GC.L["full scan interrupted. Confirm your purchase"])
  end
  feedAuto("pause:dialog") -- if THIS was an Auto-driven scan, cancelFullScan's own status wins below
end

function GC.Sniper.NotifyDialogClosed()
  feedAuto("resume:dialog")
end

-- What a click on the dialog's primary button does -- everything but the protected call itself.
-- It runs inside GC.PurchaseCall.Click (Core/PurchaseCall.lua), fenced off with
-- securecallfunction, and answers the one purchase call to make ("start" | "confirm" | "bid"
-- and its two arguments) plus what to run once the call is made; nothing, for a click that
-- makes none. Every check below still runs before the call and every piece of bookkeeping
-- after it, in the same click -- WoW: Forever only needs the call not to share an execution
-- with what these reads may have picked up.
-- A realm lot's purchase, as the bid takes it (planDialogPrimaryClick's comments on each line): a
-- copy of the board's deal with the candidate's auction, size, unit price and item key, kept on the
-- row and filed by auction for its answer. Answers the copy. Data only: it runs before the bid.
function GC.Sniper._LotPurchaseDeal(row, deal, candidate)
  local purchaseDeal = {}
  for key, value in pairs(deal) do purchaseDeal[key] = value end
  purchaseDeal.boardDeal = deal -- so consumePurchasedDeal can still find the entry it came from
  purchaseDeal.auctionID = candidate.auctionID
  purchaseDeal.qty = math.max(1, candidate.quantity or 1) -- never 0: unitPrice divides by it below
  purchaseDeal.unitPrice = math.floor(candidate.buyout / purchaseDeal.qty)
  purchaseDeal.itemKey = GC.Acquisitions.LotItemKey(deal.itemID, candidate)
  -- A gear flip's: what the Check would post it at, under another copy of the piece when one is up for
  -- less than the row's own post (SniperDecision._GearFlipLot).
  if candidate.postUnit then purchaseDeal.postUnit, purchaseDeal.topUnit = candidate.postUnit, candidate.topUnit end
  row.purchaseDeal = purchaseDeal
  pendingAuction[purchaseDeal.auctionID] = row
  return purchaseDeal
end

local function planDialogPrimaryClick()
  -- Shut by the player and on its way out (createDialog's d.close): nothing on it is asked of the
  -- server any more.
  if dialog.slider and dialog.slider:Leaving() then return end
  local row = dialog.row
  if not row then return end
  local stage = row.purchaseStage

  if stage == "confirm" or stage == "requote" then
    local pending = commodityPurchase
    local quoteSnapshot = row.quoteSnapshot
    if not pending or pending.row ~= row or pending.token ~= row.purchaseToken
        or not quoteSnapshot or quoteSnapshot.token ~= pending.token
        or quoteSnapshot.itemID ~= pending.itemID
        or not quoteSnapshot.decision or quoteSnapshot.decision.status ~= "SAFE"
        or not quoteSnapshot.decision.buyable then
      return
    end
    -- Review M1, fix round 3: only while the shared slot is still this window's. If it is not,
    -- the client's one purchase is somebody else's -- a Confirm would confirm theirs, and a
    -- Cancel would hand it back -- so neither is sent (GC.Sniper._LostSlot).
    if GC.PurchaseSlot and GC.PurchaseSlot.Owner() ~= "sniper" then
      GC.Sniper._LostSlot(row, pending)
      return
    end
    -- Hardware click only: the event prepares a quote; it never confirms one. The token and
    -- immutable final decision must still be current at this exact click.
    return "confirm", quoteSnapshot.itemID, quoteSnapshot.quantity, function()
      -- Preserve the immutable server quote/deal with the attempt itself. Dialog hide and AH
      -- close are UI/session transitions, not proof that a confirmed server purchase vanished.
      pending.confirmed = true
      pending.deal = row.purchaseDeal
      pending.quote = quoteSnapshot
      -- Re-stamped at Confirm, not only taken at Start (fix round 2): a claim goes stale
      -- GC.PurchaseSlot.MAX_SECONDS after it was stamped, and a player who read the quote for half a
      -- minute left a claim the BUY tab could take over while this purchase was owed its answer. The
      -- same owner re-claiming always succeeds (Core/PurchaseSlot.lua), as BUY's armStall relies on.
      if GC.PurchaseSlot then GC.PurchaseSlot.Claim("sniper") end
      row.purchaseStage = "confirming"
      dialog.primaryBtn:Disable()
      dialog.cancelBtn:Disable()
      setDialogStatus(GC.L["confirming purchase..."])
      if frame then frame.status:SetText(GC.L["confirming purchase..."]) end
      if refreshQtyRow then refreshQtyRow() end -- Fix 2: purchase call already issued -- box/quick-fill must stay greyed out
      -- The confirming stage had no timeout at all: both buttons are disabled here, so if the
      -- server's terminal event never arrived the dialog sat on "confirming purchase..." with no
      -- way out. 15s, written inline because this chunk is at Lua's 200-local ceiling.
      --
      -- What this may NOT do is resolve the purchase. ConfirmCommoditiesPurchase has already been
      -- called, so gold may well have moved; marking it failed or freeing the row for a retry
      -- could buy the same lot twice. The attempt stays confirmed and owned -- a late success
      -- still settles through the tombstone -- and the only thing that changes is that the player
      -- is told what happened and can close the window.
      local confirmedToken = pending.token
      if C_Timer and C_Timer.After then
      C_Timer.After(20, function()
        if row.purchaseStage ~= "confirming" or row.purchaseToken ~= confirmedToken then return end
        if not (dialog and dialog.row == row) then return end
        dialog.cancelBtn:Enable()
        setDialogStatus(GC.L["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."], 1, 0.82, 0)
        GC.Sniper._MarkStuck(row, confirmedToken)
      end)
      -- Far beyond any real server round trip, so a genuine terminal event always lands first --
      -- see GC.Sniper._ReleaseStrandedConfirmed and LIM.STRANDED_RELEASE_SECONDS.
      C_Timer.After(LIM.STRANDED_RELEASE_SECONDS, function() GC.Sniper._ReleaseStrandedConfirmed(pending) end)
      end
    end
  end

  if stage == "expired" then
    -- Refresh: NOT a purchase call -- re-runs the same live requery the dialog opened with,
    -- so a player who read the numbers past the quote window is never dead-ended into
    -- Cancel. finishRequery re-arms "ready" with fresh numbers (or closes on gone/changed).
    dialog.primaryBtn:Disable()
    setPrimaryLabel(GC.L["Buy"])
    setDialogStatus(GC.L["checking live price..."])
    startRequery(row, row.deal)
    return
  end

  if stage == "check" then
    dialog.primaryBtn:Disable()
    setPrimaryLabel(GC.L["Check"])
    setDialogStatus(GC.L["checking live safety..."])
    startRequery(row, row.deal)
    return
  end

  if stage ~= "ready" then
    return -- every other stage's primary button is disabled; guard anyway against a stray click
  end

  -- A quantity typed into the box commits on OnEditFocusLost, and a WoW EditBox keeps focus when
  -- the player clicks a Button. Committing it runs GoldCap's own re-evaluation and repaint
  -- (applyChosenQty -> evaluateLive, stampDialogFromDecision -> FormatMoney), and WoW: Forever's
  -- taint engine blocks a protected call that follows such reads in the same click (3b ledger).
  -- So this click only commits: the player sees the total for the quantity they typed, and the
  -- next click buys it -- a total nobody has seen is not bought on the same click.
  if dialog.qtyBox and dialog.qtyBox.editBox:HasFocus() then
    dialog.qtyBox.editBox:ClearFocus()
    -- Past the limits, the amber line the commit wrote names Buy anyway instead.
    if row.purchaseStage == "ready" and dialog.primaryBtn:IsEnabled()
        and not (row.decisionSnapshot and row.decisionSnapshot.over) then
      setDialogStatus(GC.L["Press Buy again to buy this quantity"], 0.25, 0.85, 0.25)
    end
    return
  end

  -- Second overall click. Two shapes of purchase reach this point, and each has its own gate.
  -- A commodity may only be bought on a current SAFE, buyable decision, exactly as before.
  -- A realm lot can never be either -- nothing measures how fast a realm item sells -- so it
  -- is gated on the candidate instead: one specific auction, at one specific buyout, that a
  -- live check found under the region reference (GC.SniperDecision.EvaluateRealm). Anything
  -- without one of the two stays Check-only, regardless of legacy discovery tier.
  local deal = row.deal
  local decision = row.decisionSnapshot
  local candidate = decision and decision.status == "WATCH" and decision.candidate or nil
  if candidate and not (candidate.auctionID and candidate.buyout and candidate.buyout > 0) then
    candidate = nil
  end
  if not deal.isCommodity and not candidate then
    armCheck(row, deal, decision or { status = "WATCH", reasons = { "live_verification_required" } },
      GC.L["live verification required"], false)
    return
  end
  if deal.isCommodity and (not decision or decision.status ~= "SAFE" or not decision.buyable) then
    armCheck(row, deal, decision or { status = "WATCH", reasons = { "live_verification_required" } },
      GC.L["live verification required"], false)
    return
  end
  -- A confirmed commodity purchase has not answered yet -- this window's (a tombstone carried
  -- across an auction house close, or one still in flight whose window the player closed with
  -- Escape) or the BUY tab's (fix round 2: GC.PurchaseSlot.ConfirmOwed, the one rule both windows
  -- start by). It may already have taken gold this buy's own checks still see, so nothing is bought
  -- over it, commodity or realm lot (review M2). Dark, not lit and refusing (review M3): a Check
  -- cannot retire it, only its answer or the stranded release can -- and the moment one does, this
  -- window is handed Refresh (GC.Sniper._HandOffSettled, follow-up P1; GC.Sniper._TickOwedHold for
  -- the BUY tab's).
  if GC.Sniper._HoldWhileOwed(row) then return end
  -- The ticker's hand-off, asked now rather than up to a quarter of a second from now (fix round 4,
  -- n2): a click that lands just after the BUY tab let go of a purchase must not buy on a decision
  -- that purchase has overtaken. The hand-off turns this window into Refresh; the click is spent.
  -- Asked of the purchase slot and of what this row's own arm noted (GC.Sniper._BuySpentSinceArm),
  -- never of GC.Sniper._TickOwedHold's memory: that is written by the 0.25 s auction house ticker,
  -- and WoW: Forever blocked this click for reading state the ticker writes (3c beta taint log --
  -- the ticker's execution was tainted, and the taint rode in on GC.Buy._owedUntil).
  if GC.Sniper._BuySpentSinceArm(row) then
    GC.Sniper._HandOffSettled()
    return
  end
  if commodityDraining and deal.isCommodity then
    -- Fail closed while the tombstone is young, but not forever: an attempt whose terminal
    -- event never arrives (a cancel, an auction house error) would otherwise refuse every
    -- later commodity Buy until the player reloaded -- with the Buy button sitting enabled,
    -- saying the purchase was possible. Only an unconfirmed tombstone reaches here, and only
    -- for a commodity: PlaceBid answers on its own event.
    if (GetTime() - (commodityDraining.drainingAt or 0)) <= LIM.DRAIN_TIMEOUT_SECONDS then
      -- Young and unconfirmed: this click becomes a Check (not a purchase call). Refusing it
      -- left a lit Buy that did nothing (in game 2026-09-23); the Check's answer is the proof
      -- that retires the tombstone (GC.Sniper._RetireFencedTombstone) and re-arms Buy.
      dialog.primaryBtn:Disable()
      setDialogStatus(GC.L["the last attempt is still settling, checking the price again..."], 1, 0.82, 0)
      startRequery(row, deal)
      return
    end
    commodityDraining = nil
  end
  if commodityPurchase and commodityPurchase.row ~= row then
    -- Only ONE commodity purchase may be in flight at a time. Unreachable in practice --
    -- opening a second dialog already refuses/replaces per the guard in onBuyClick -- kept as
    -- a last-resort guard against orphaning the pending one.
    setDialogStatus(GC.L["finish the pending buy first"], 1, 0.3, 0.3)
    setStatus(GC.L["finish the pending buy first"])
    return
  end

  -- BUY 2.0: one purchase at a time addon-wide. A realm lot waits while the BUY tab has a bid or a
  -- purchase out, as a commodity waits on the shared slot below. Before anything is written for a
  -- purchase: this click makes none.
  if not deal.isCommodity and ((GC.Buy and GC.Buy.BidOut and GC.Buy.BidOut())
      or (GC.PurchaseSlot and GC.PurchaseSlot.Owner() == "buy" and GC.PurchaseSlot.IsBusy())) then
    setDialogStatus(GC.L["finish the pending buy first"], 1, 0.3, 0.3)
    setStatus(GC.L["finish the pending buy first"])
    return
  end
  -- WoW: Forever: a lot that has left the client's item results is not bid on -- the bid would go
  -- nowhere (GC.Sniper._LotLeftSearch). This click becomes its Check, as a settling commodity's
  -- does above: no purchase call, the lot searched again, Buy armed on what comes back. So does a
  -- click on a lot the auction house has refused as gone since this window armed on it, in either
  -- window (GC.Sniper._LotDead): its Check passes the lot over.
  if candidate and GC.Sniper._LotDead(candidate.auctionID) then
    dialog.primaryBtn:Disable()
    setDialogStatus(GC.L["checking live price..."])
    startRequery(row, deal)
    return
  end
  if GC.Sniper._LotLeftSearch(row, deal, candidate) then
    row.lotSearchedAgain = candidate.auctionID
    dialog.primaryBtn:Disable()
    setDialogStatus(GC.L["checking live price..."])
    startRequery(row, deal)
    return
  end
  -- A single lot past the player's wallet share ("Buy anyway"): one PlaceBid and no quote to stop
  -- at, so this click only warns and turns the button into Confirm; the next one bids.
  if not deal.isCommodity and GC.BuyOverLimit and GC.BuyOverLimit.FirstClick(decision) then
    setPrimaryLabel(GC.L["Confirm"])
    stampDialogFromDecision(deal, decision)
    GC.Sniper._AmberStatus((GC.L["Past your limit. Click %s to buy."]):format(GC.L["Confirm"]))
    return
  end

  local purchaseDeal = deal
  local call, first, second, sent -- the one purchase call this click makes, and what it then says
  row.quoteSnapshot = nil
  row.purchaseToken = (row.purchaseToken or 0) + 1
  local token = row.purchaseToken
  row.purchaseStage = "buying"
  -- The button stays enabled until the call has been made: WoW: Forever refuses
  -- StartCommoditiesPurchase and PlaceBid from a click whose own button was disabled before them
  -- (beta 2026-09-28: this plan bought when another button ran it, and was blocked from this
  -- one). The purchaseStage write above is the double-click guard; the button goes busy in the
  -- returned closure, straight after the call, in the same click. The Quantity row's repaint
  -- rides there too (Fix 2), for the same reason and the one below.
  if deal.isCommodity then
    if GC.PurchaseSlot and not GC.PurchaseSlot.Claim("sniper") then
      -- The BUY tab owns the shared commodity purchase slot right now -- refuse exactly as the
      -- "another commodity purchase already in flight" guard above does, and put the row back
      -- the way it was before this click started mutating it for a purchase that never fired.
      row.purchaseStage = "ready"
      if refreshQtyRow then refreshQtyRow() end
      setDialogStatus(GC.L["finish the pending buy first"], 1, 0.3, 0.3)
      setStatus(GC.L["finish the pending buy first"])
      return
    end
    row.purchaseDeal = purchaseDeal
    commodityPurchase = { row = row, itemID = deal.itemID, token = token }
    call, first, second, sent = "start", deal.itemID, decision.quantity, GC.L["buying commodity..."]
  else
    -- A realm lot. The candidate IS the identity of what is being bought -- one auction, one
    -- price -- so the purchase takes that identity here: resolvePurchase clears pendingAuction
    -- by deal.auctionID, and the completion line quotes deal.unitPrice * deal.qty, the same
    -- unit * qty = total convention the commodity path uses.
    --
    -- On a COPY, not on the board's own deal. These three fields used to be written straight
    -- onto the row's deal, so a bid that never landed left the board advertising the candidate's
    -- lot price and size instead of what the scan had actually seen -- a price nothing had
    -- confirmed. resolvePurchase and OnPurchaseCompleted both already prefer row.purchaseDeal.
    purchaseDeal = GC.Sniper._LotPurchaseDeal(row, deal, candidate)
    -- Its item key is the identity the acquisition store keys a position by. Without it
    -- GC.Acquisitions.PositionKey returns nil for an item auction, the batch is stored with no
    -- position at all, and ReconcileSale -- which only ever considers batches that have one --
    -- can never match the sale to it: the stock stays "on hand" forever and every later "You
    -- paid" line is averaged over items the player has already sold. The whole ItemKey comes from
    -- the candidate, the lot's own search result: level, random suffix and pet species, the key
    -- Core/PurchaseCapture.lua files an ordinary AH buy under and SELL keys the same item by in
    -- the bags and on the player's own lot. With the suffix left at 0, an axe "of the Bear"
    -- bought here was filed under a key SELL never builds, and showed "no cost".
    -- PlaceBid's bidAmount is the TOTAL price for the auction's whole lot, not a per-unit
    -- price, and candidate.buyout is exactly that total -- the number the player just read on
    -- the dialog. It is passed through untouched rather than recomputed from unitPrice * qty,
    -- which floors and could bid a copper under the buyout.
    call, first, second, sent = "bid", candidate.auctionID, candidate.buyout, GC.L["placing bid..."]
  end
  return call, first, second, function()
    -- Not when the client already answered inside the call and gave the row back.
    if row.purchaseStage == "buying" and row.purchaseToken == token then dialog.primaryBtn:Disable() end
    if refreshQtyRow then refreshQtyRow() end
    setDialogStatus(sent)
    if frame then frame.status:SetText(sent) end
    scheduleBuyTimeout(row, purchaseDeal, token)
  end
end

-- The dialog's own primary button OnClick -- the ONLY way PlaceBid, StartCommoditiesPurchase
-- and ConfirmCommoditiesPurchase are ever reached from this file: GC.PurchaseCall.Click makes
-- the call synchronously inside this click, from what planDialogPrimaryClick answered.
local function onDialogPrimaryClick()
  GC.PurchaseCall.Click(planDialogPrimaryClick)
end

-- ---------------------------------------------------------------------------
-- Fix 2 (quantity selector + affordability, commodities only -- an item auction is one
-- atomic lot, so there is nothing here to pick). The dialog's Quantity row lets the player
-- shrink (never grow past what's on the board) a commodity purchase below FullScan/Scanner's
-- own suggested qty, either by typing a number into the box or clicking one of the four
-- 25/50/75/100% quick-fill buttons -- both paths funnel through applyChosenQty (below) so
-- there is exactly one place that re-evaluates the immutable live decision for a new qty and
-- re-stamps the dialog. The widgets themselves are built in createDialog, further down; these are the
-- pure(ish) helpers that drive them, defined here so armReady/startRequery/
-- onDialogPrimaryClick/OnCommodityPriceUpdated/scheduleArmTimeout (all ABOVE this point in the
-- file) can already call refreshQtyRow/updateBuyAffordance via the forward declarations next
-- to the decision stamper.
-- ---------------------------------------------------------------------------

-- Sums a raw commodity order-book's level quantities (driver.commodityBook's own shape,
-- cached as dialog.bookLevels by the same live query that produced the decision) -- the total currently listed across every
-- level the dialog fetched (bounded by LIM.MAX_BOOK_LEVELS, same cap driver.commodityBook itself
-- applies).
local function sumLevelQty(levels)
  local total = 0
  for _, level in ipairs(levels) do
    total = total + (level.quantity or 0)
  end
  return total
end

-- The Quantity box's clamp ceiling, and what a 100% quick-fill resolves to. Priority order:
-- the LIVE book's own total (most trustworthy -- it is exactly what SniperDecision just read for
-- THIS deal), then deal.avail (FullScan/Scanner's own totalQuantity snapshot, Fix 1), then
-- deal.qty as a last resort (never less than what's already being proposed) -- floored at 1 so
-- a degenerate 0 can never make the controls unusable.
local function qtyMaxAvailable(deal)
  -- Live price caps (caps fixes 2f): on a row armed by the player's own price the ceiling is what
  -- that price allows on this book NOW, inside the player's own limits -- never the whole book,
  -- whose dearer units the cap rule would refuse. Now, not at the Check: after the wallet drops
  -- the rule allows fewer, and a ceiling held at the armed quantity had 100% ask the rule for
  -- units it refuses, disarming the dialog with no reason worth reading (caps fixes 5g). "of N"
  -- keeps its own floor at the box -- see refreshQtyRow -- and the armed quantity itself is
  -- judged again at the quote, against the gold in the bags then (GC.Caps.QuoteOk).
  local cap = dialog and GC.Sniper._RowCap(dialog.row, deal)
  if cap then
    local most = dialog.bookLevels and GC.Sniper._DecideCap(cap, dialog.bookLevels)
    return most and most.quantity or 1
  end
  -- A Forever row: what its ceiling allows on this book now, inside the player's own limits --
  -- never the whole book, whose dearer units the ceiling refuses.
  local ceilingPlan = dialog and dialog.bookLevels and GC.Sniper._DecideCeiling(deal.itemID, dialog.bookLevels)
  if ceilingPlan then return ceilingPlan.buyable and ceilingPlan.quantity or 1 end
  local maxQty
  if dialog and dialog.bookLevels then
    maxQty = sumLevelQty(dialog.bookLevels)
  end
  if not maxQty or maxQty < 1 then maxQty = deal.avail end
  if not maxQty or maxQty < 1 then maxQty = deal.qty end
  if not maxQty or maxQty < 1 then maxQty = 1 end
  return maxQty
end
-- The same ceiling, for the check panel's ALL chip (UI/SniperInspector.lua).
GC.Sniper._QtyMax = qtyMaxAvailable

-- Keeps the dialog's Quantity row (box + "of N" label + quick-fill buttons, or the
-- non-commodity "(whole lot)" fallback) in sync with the CURRENT dialog.deal and
-- dialog.row.purchaseStage. Embedded in stampDialogFromDecision (so every re-stamp re-syncs it
-- for free) plus called explicitly from every stage transition that does not produce a new
-- decision: startRequery, onDialogPrimaryClick's buying/confirming,
-- OnCommodityPriceUpdated's confirm/requote, and scheduleArmTimeout's expired branch -- the
-- same stage list the machine comment above (Task-3 requery section) enumerates.
refreshQtyRow = function()
  if not dialog or not dialog.qtyBox then return end -- dialog not built yet
  local deal = dialog.deal
  if not deal then return end
  local editable = (dialog.row ~= nil and dialog.row.purchaseStage == "ready" and deal.isCommodity)
    or GC.Sniper._MayRaise(dialog.row)

  if deal.isCommodity then
    dialog.qtyLotText:Hide()
    dialog.qtyBox:Show()
    local known = deal.avail
    if not known and dialog.bookLevels then
      local bookTotal = sumLevelQty(dialog.bookLevels)
      if bookTotal > 0 then known = bookTotal end
    end
    -- A cap row's "of N" is the ceiling its box clamps to (qtyMaxAvailable), not the whole book --
    -- but never below the quantity the box is showing, which is exactly what Buy starts: after
    -- the wallet drops the rule's ceiling can sit under the armed number until the player picks
    -- a new one. A Forever row armed by its ceiling reads the same way: the box clamps to what
    -- the ceiling allows (qtyMaxAvailable), and "of" the whole book would offer units it refuses.
    local armed = dialog.row and dialog.row.decisionSnapshot
    if GC.Sniper._RowCap(dialog.row, deal) or (armed and armed.ceiling) then
      known = math.max(qtyMaxAvailable(deal), armed.quantity or 1)
    end
    if known then
      dialog.qtyOfLabel:SetText((GC.L["of %d"]):format(known))
      dialog.qtyOfLabel:Show()
    else
      dialog.qtyOfLabel:Hide()
    end
    for _, btn in pairs(dialog.quickFillBtns) do btn:Show() end
  else
    -- A lot cannot be split -- there is nothing to type or quick-fill against.
    dialog.qtyBox:Hide()
    dialog.qtyOfLabel:Hide()
    dialog.qtyLotText:Show()
    -- The lot the Check found and Buy bids on (final review m4), not the board row's own lot.
    local armed = dialog.row and dialog.row.decisionSnapshot
    dialog.qtyLotText:SetText((GC.L["%d (whole lot)"]):format(armed and armed.quantity or deal.qty))
    for _, btn in pairs(dialog.quickFillBtns) do btn:Hide() end
  end

  local eb = dialog.qtyBox.editBox
  if editable then
    eb:EnableMouse(true)
    eb:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
    for _, btn in pairs(dialog.quickFillBtns) do btn:Enable() end
  else
    eb:ClearFocus() -- a stage transition mid-edit must not leave an uncommitted focus behind
    eb:EnableMouse(false)
    eb:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3], 1)
    for _, btn in pairs(dialog.quickFillBtns) do btn:Disable() end
  end
  -- The footer's stepper (UI/SniperInspector.lua) follows the box, and the box goes back where
  -- the footer puts it: the Show above is for the panel without that module.
  -- ALL keeps to the limits, so a pane the wallet share refused (GC.Sniper._MayRaise) leaves it dark.
  local all = editable and dialog.row.purchaseStage == "ready"
  for _, btn in ipairs({ dialog.qtyMinus or false, dialog.qtyPlus or false, dialog.qtyAll or false }) do
    if btn then
      local on = btn == dialog.qtyAll and all or btn ~= dialog.qtyAll and editable
      if on then btn:Enable() else btn:Disable() end
    end
  end
  if dialog.ladderBlock and GC.SniperInspector then GC.SniperInspector.Refresh(dialog, true) end
end

-- Only meaningful while the dialog is genuinely offering a "click Buy" decision (stage
-- "ready") -- every other stage either already fired the purchase call or is itself gating the
-- button for its own reason (loud requote's countdown, a buy timeout, ...), and this must
-- never override that. Reads dialog.stampedTotal, the number the decision stamper just put ON
-- SCREEN (not a raw deal.unitPrice*qty), so what disables the button is always the same figure
-- the player is looking at.
updateBuyAffordance = function()
  if not dialog or not dialog.row then return end
  local row = dialog.row
  if row.purchaseStage ~= "ready" then return end
  local total = dialog.stampedTotal
  -- No figure on screen to refuse on: the Buy armReady lit stays lit -- unless it has to wait.
  if not total then GC.Sniper._HoldWhileOwed(row) return end
  if total > GetMoney() then
    dialog.primaryBtn:Disable()
    setDialogStatus((GC.L["not enough gold: total %s, you have %s"])
      :format(GC.Util.FormatMoney(total), GC.Util.FormatMoney(GetMoney())), 1, 0.3, 0.3)
  elseif not GC.Sniper._HoldWhileOwed(row) then
    -- A Buy that would be lit waits while a confirmed purchase is still owed its answer (fix
    -- round 1, GC.Sniper._HoldWhileOwed); one the gold refuses anyway says so instead (round 2).
    -- Not inside a hold (armLoudConfirm): its own timer comes back here when it is over.
    if dialog.armHold ~= requoteArmToken then dialog.primaryBtn:Enable() end
    if row.decisionSnapshot and row.decisionSnapshot.over then
      -- Past the player's limits (Core/BuyOverLimit.lua): the panel says what, in the theme's amber.
      GC.Sniper._AmberStatus((GC.L["Past your limit. Click %s to buy."]):format(GC.L["Buy anyway"]))
    else
      setDialogStatus(GC.L["price confirmed. Click Buy to purchase"], 0.25, 0.85, 0.25)
    end
  end
end

-- Applies a player-chosen quantity (typed into the box, or one of the 25/50/75/100%
-- quick-fill buttons) to the dialog's live purchase attempt. Guarded to the exact identity/
-- stage the controls themselves are only ever editable in -- a stray call from a race (box
-- focus-lost firing after the row moved on) is a silent no-op, never a crash or a purchase
-- against the wrong row. activeItemID/row.purchaseStage are untouched -- this is a
-- re-evaluation of the SAME pinned purchase attempt, not a new one.
-- `manual`: the player's own "+", "-" or typed number, the only ones that may take the buy past
-- their limits ("Buy anyway", GC.Sniper._DecideOver). From a pane the wallet share alone refused
-- (GC.Sniper._MayRaise) that is the only way on.
local function applyChosenQty(row, n, manual)
  if not dialog or dialog.row ~= row then return end
  local raising = GC.Sniper._MayRaise(row)
  if row.purchaseStage ~= "ready" and not raising then return end
  local deal = dialog.deal
  if not deal or not deal.isCommodity then return end

  -- A player-selected quantity is a new safety decision, not a legacy UI price recomputation.
  -- It reuses the exact live book captured by the authoritative requery; missing depth fails
  -- closed rather than falling back to a discovery quote or an estimated total.
  --
  -- Live price caps (caps fixes 2f): on a row armed by the player's own price that decision is
  -- the cap rule's -- exactly n units at or under the cap, inside their own limits. The market
  -- engine knows nothing about an item a cap exists for (any number disarmed the dialog), and
  -- where it does know the item it would arm units above the cap whenever the average held.
  local cap = GC.Sniper._RowCap(row, deal)
  local decision
  if cap then
    decision = dialog.bookLevels and GC.Sniper._DecideCap(cap, dialog.bookLevels, n) or nil
    -- Nothing allowed at all, while the book does hold a unit at or under the price: the only
    -- limit left that can refuse one unit is the wallet's. Said as that, not as the generic
    -- "needs a live price check" -- the ceiling qtyMaxAvailable offers falls back to one here, and
    -- the player would otherwise click 100% and be told nothing true (caps fixes 5, review 1).
    if not decision and dialog.bookLevels and not GC.Sniper._DecideCap(cap, dialog.bookLevels)
        and GC.Caps.DecideCommodity(cap, dialog.bookLevels, { maxQuantity = 1, budget = math.huge }) then
      decision = { status = "WATCH", reasons = { "capital_limit" } }
    end
  else
    decision = evaluateLive(deal.itemID, dialog.bookLevels, n)
  end
  if manual and not (decision and decision.buyable and decision.status == "SAFE") then
    decision = GC.Sniper._DecideOver(row, deal, dialog.bookLevels, n) or (raising and row.decisionSnapshot) or decision
  end
  if raising and decision == row.decisionSnapshot then
    -- Nothing past the share buys that many: the pane stays as it was, and so does its amount.
    if dialog.qtyBox then dialog.qtyBox.editBox:SetText(tostring(decision.quantity or 1)) end
    return
  end
  if not decision or not decision.buyable or decision.status ~= "SAFE" then
    armCheck(row, deal, decision or { status = "WATCH", reasons = { "live_verification_required" } },
      GC.SniperDecision.ReasonText((decision and decision.reasons and decision.reasons[1])
        or "live_verification_required"), false)
    return
  end

  if raising then
    -- Raised past the share from a refused pane: armed the way a Check arms one.
    armReady(row, deal, decision, dialog.bookLevels)
  else
    row.decisionSnapshot = decision
    row.quoteSnapshot = nil
    setDialogHeader(deal, decision)
    stampDialogFromDecision(deal, decision)
    updateBuyAffordance()
    scheduleArmTimeout(row, deal, decision)
  end
  setPrimaryLabel(decision.over and GC.L["Buy anyway"] or GC.L["Buy"])
end

-- Shared by the Quantity box's OnEditFocusLost commit and every 25/50/75/100% quick-fill
-- button -- both must land on the exact same clamped qty for the exact same deal, or a 100%
-- click and a hand-typed max could disagree with each other on the same deal.
local function applyQuickFillQty(pct)
  if not dialog or not dialog.row then return end
  local row = dialog.row
  if row.purchaseStage ~= "ready" then return end
  local deal = dialog.deal
  if not deal or not deal.isCommodity then return end

  local maxQty = qtyMaxAvailable(deal)
  local n = math.floor(maxQty * pct / 100) -- 100% => maxQty exactly (100/100 = 1)
  if n < 1 then n = 1 end
  if n > maxQty then n = maxQty end
  if dialog.qtyBox then dialog.qtyBox.editBox:SetText(tostring(n)) end
  applyChosenQty(row, n)
end

-- The Quantity box's commit (qtyBox.onCommit, wired in createDialog; `self` is its EditBox).
-- Commits a typed quantity: parse, clamp to [1, qtyMaxAvailable(deal)], write the clamped value
-- back into the box (so a rejected out-of-range number never sits there un-corrected), and only
-- call applyChosenQty when the clamped result actually differs from the deal's current qty -- an
-- unchanged commit (re-typing the same number, or tabbing through untouched) has nothing to
-- re-evaluate. The player's own number (typed, or the stepper's "+"/"-") may go past the limits
-- to every unit listed that the character's gold pays for (GC.BuyOverLimit.Top); a commit the
-- DEALS key's press made (GC.Sniper._PressPrimary, `dialog.byKey`) keeps to them.
function GC.Sniper._CommitQty(self)
  if not dialog or not dialog.row then return end
  local row = dialog.row
  local raising = GC.Sniper._MayRaise(row)
  if row.purchaseStage ~= "ready" and not raising then return end
  local deal = dialog.deal
  if not deal or not deal.isCommodity then return end

  local manual = not dialog.byKey
  local maxQty = qtyMaxAvailable(deal)
  if manual and GC.BuyOverLimit then maxQty = math.max(maxQty, GC.BuyOverLimit.Top(dialog.bookLevels, GetMoney())) end
  local currentQty = row.decisionSnapshot and row.decisionSnapshot.quantity or deal.qty
  local n = tonumber(self:GetText())
  if not n then n = currentQty end
  n = math.floor(n + 0.5)
  if n < 1 then n = 1 end
  if n > maxQty then n = maxQty end
  self:SetText(tostring(n))

  if n ~= currentQty or (raising and manual) then
    applyChosenQty(row, n, manual)
  end
end

-- ---------------------------------------------------------------------------
-- Sniper v3 dialog layout constants. The dialog is split into a TOP-anchored block (title,
-- item header, grid, notes, status -- every one of these keeps a FIXED offset from the
-- dialog's TOP edge) and a BOTTOM-anchored block (banner, buttons -- fixed offset from the
-- dialog's BOTTOM edge). Because `dialog` is positioned by a single CENTER point, growing its
-- height via SetHeight moves the TOP edge up and the BOTTOM edge down by half the delta each
-- -- so the two blocks drift apart and the requote banner's fixed offset from the bottom
-- block lands it in exactly the gap that opened up between them. This is the same mechanism
-- the pre-Theme dialog used (see hideRequoteBanner/showRequoteBanner); only the pixel budget
-- below is new, sized for the wider Theme fonts and the added item-header row.
-- ---------------------------------------------------------------------------
-- DG itself (the constants this comment block describes) now lives up by
-- resizeDialogDiagnostics (F4, whole-branch review): that function's drawer-era status anchor
-- needs DG.CONTROLS_H, and a local must be declared before the earliest function that closes
-- over it (same chunk-order requirement CH was moved for -- see CH's own comment). This marker
-- comment stays here UNMOVED: sniper_purchase_wiring_spec's "keeps purchase calls in the
-- hardware-click handler" test locates it by exact source text as onDialogPrimaryClick's own
-- section boundary.
-- ---------------------------------------------------------------------------

-- Fix 2: a bordered box with a recolorable border, for the Quantity EditBox's focus ring.
-- Duplicated from SettingsFrame.lua's own private `borderedBox` (that one is a file-local
-- there, not reachable from here) rather than shared -- this is the only other Theme-styled
-- EditBox in the addon, and pulling a two-file dependency out of a settings-panel-only helper
-- for one reuse isn't worth it.
-- Task 2 restyle: badge.png (margin 6 -- BADGE_SLICE, Theme.lua) replaces the old flat
-- SetColorTexture fill + four hand-drawn 1px edge textures. Sized 64x18 (makeQtyEditBox's own
-- call below), margin 6 is well under half the smallest edge (9) -- Theme.lua's own nine-slice
-- invariant. badge.png has no ring counterpart (ROUNDED_BUTTON.badge.ring is nil, Theme.lua),
-- so the "border" is simulated the same trick a ring would give: an outer sliced badge tinted
-- the border/focus color, and a second one inset 1px on every side tinted Theme.color.bg, so
-- only a 1px rounded rim of the outer layer ever shows.
local function qtyBorderedBox(parent)
  local f = CreateFrame("Frame", nil, parent)
  local outer = Theme.ShapeTexture(f, "BACKGROUND", "chip", Theme.color.border)
  outer:SetAllPoints()

  local inner = Theme.ShapeTexture(f, "BORDER", "chip", Theme.color.bg)
  inner:SetPoint("TOPLEFT", 1, -1)
  inner:SetPoint("BOTTOMRIGHT", -1, 1)

  -- After SetTexture (inside Theme.SlicedTexture), recolor only via SetVertexColor -- same rule
  -- every other sliced surface in this file follows (Theme.Card:SetTint, Theme.Button
  -- SetVariant/OnEnable/OnDisable).
  function f:SetBorderColor(c)
    outer:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
  end

  return f
end

-- Fix 2: small numeric EditBox for the dialog's Quantity row -- same bordered-box + EditBox
-- idiom as SettingsFrame.lua's makeEditBox (mono font, gold border on focus, Escape/Enter
-- clear focus), NOT shared with it: bindNumberField's commit policy (clamp to a static
-- min/max, always write back to GC.db.settings.sniper) has nothing in common with this box's
-- (clamp to the LIVE order book via qtyMaxAvailable, commit through applyChosenQty) -- only
-- the widget shell is worth imitating, wired up separately in createDialog below.
local function makeQtyEditBox(parent, width, height)
  local box = qtyBorderedBox(parent)
  box:SetSize(width, height)

  local eb = CreateFrame("EditBox", nil, box)
  eb:SetPoint("TOPLEFT", 4, -1)
  eb:SetPoint("BOTTOMRIGHT", -4, 1)
  eb:SetAutoFocus(false)
  eb:SetNumeric(true)
  eb:SetJustifyH("CENTER")
  eb:SetMaxLetters(6) -- nothing plausible (even a full LIM.MAX_BOOK_LEVELS-deep book) needs more digits
  eb:SetFont(Theme.FONT_MONO, 12 * Theme.Scale(), "")
  eb:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
  eb:SetScript("OnEscapePressed", eb.ClearFocus)
  eb:SetScript("OnEnterPressed", eb.ClearFocus) -- commits via OnEditFocusLost, wired by the caller
  eb:SetScript("OnEditFocusGained", function() box:SetBorderColor(Theme.color.gold) end)
  -- The caller (createDialog) wires its own OnEditFocusLost on top of this one -- SetScript
  -- REPLACES rather than chains, so the border-reset here would be lost if the caller used
  -- SetScript directly. box.onCommit is the extension point: the border always resets first,
  -- then whatever commit logic the caller attached runs.
  eb:SetScript("OnEditFocusLost", function(self)
    box:SetBorderColor(Theme.color.border)
    if box.onCommit then box.onCommit(self) end
  end)

  Theme.OnRescale(function(scale)
    eb:SetFont(Theme.FONT_MONO, 12 * scale, "")
  end)

  box.editBox = eb
  return box
end

-- CH.TITLEBAR is needed by the check drawer's anchor below (its top hugs the title bar), so
-- the table is declared here rather than down by createHeaderRow, which is its other consumer
-- -- a chunk-order requirement: a local declared after this function's body is compiled is not
-- an upvalue of it, it would resolve as an (absent) global instead.
local CH = {}
CH.TITLEBAR = 32    -- matches Theme.TitleBar's own fixed bar height (Theme.lua)
CH.BTN_H = 26 -- toolbar row: Auto / Scan / Refused-Hidden, all "plaque" buttons
-- The boards' tabs, in their order: the game's icon for each (a kit glyph where the client lacks the
-- file), the name, and the line under it. WoW: Forever's BLACKWATER tab is UI/SniperBlackwater_Camelot.lua's.
-- The toolbar's square buttons (WIN.ICON_* are their icons).
CH.SQUARE_W, CH.SQUARE_ICON = 32, 20
CH.WHEEL_W = 76 -- WHEEL's least width; it grows to its word in the player's language
CH.BOARD_TABS = {
  { id = "commodities", icon = "Interface\\Icons\\INV_Misc_Bag_10", glyph = "bag" },
  { id = "items", icon = "Interface\\Icons\\INV_Sword_39", glyph = "hero" },
}
CH.HEADER = 16      -- column header row height
-- Docked into the Auction House, the host's portrait overhangs the rail's top-left corner
-- (measured in the 2026-08-24 screenshot: logo top ~= 59px, portrait bottom ~= 70px at 1x);
-- 28 clears it with margin. Passed to rail.SetTopInset in SetDocked below.
CH.DOCK_RAIL_INSET = 28
-- One strata up from whatever the window itself is in. The check drawer shifts the deals list
-- aside (applyPanelInset), but it slides in over the rows and is an OPAQUE sheet precisely so
-- the rows underneath do not ghost through it. A texture cannot cross a strata boundary, so "opaque" only holds while the
-- drawer is in a HIGHER strata than the rows; land the two in the SAME strata and the fight
-- is decided by frame level instead, which a scroll child can win. That is exactly what
-- docking started doing: GC.Sniper.SetDocked adopts the auction house's own strata for the
-- window, and if the host sits in DIALOG the window lands level with a drawer hardcoded to
-- DIALOG. Derived from the host rather than pinned, so no future host can reproduce it.
-- Capped below TOOLTIP: a purchase sheet must never draw over a tooltip.
CH.STRATA_ABOVE = {
  BACKGROUND = "LOW", LOW = "MEDIUM", MEDIUM = "HIGH", HIGH = "DIALOG",
  DIALOG = "FULLSCREEN", FULLSCREEN = "FULLSCREEN_DIALOG",
  FULLSCREEN_DIALOG = "FULLSCREEN_DIALOG", TOOLTIP = "TOOLTIP",
}

-- Builds the single reusable confirmation dialog (see createDialog/openDialog usage below).
-- Created lazily on the first Buy click of a session, same pattern as GoldCapImportDialog --
-- never built eagerly alongside the sniper frame itself.
local function createDialog()
  local d = CreateFrame("Frame", nil, frame)
  -- C1: this is an UNNAMED frame (CreateFrame(..., nil, ...)) published under a global name.
  -- Escape no longer travels through UISpecialFrames (see the OnKeyDown at the end of this
  -- function for why), but the name stays: it is how a player or another addon can reach this
  -- sheet at all, and how /framestack names it when something needs reporting.
  _G.GoldCapSniperConfirm = d
  -- Collapsed-by-default placeholder; applyDetailsState (below, once the toggle and evidence
  -- rows it drives actually exist) overwrites this from the restored setting before the
  -- dialog is ever shown -- openDialog always stamps immediately after this returns.
  d.fixedHeight = DG.FIXED_HEIGHT_CLOSED
  -- Match the two actual anchors: grid→diagnostic and diagnostic→status.
  d.diagnosticGaps = Theme.pad.xs + Theme.pad.xs
  d.diagnosticMinimumHeight = DG.DIAGNOSTIC_MIN_H
  d.baseHeight = d.fixedHeight + d.diagnosticGaps + d.diagnosticMinimumHeight
  d:SetSize(DG.WIDTH, d.baseHeight)
  -- Re-derived on every show and on every dock/undock, never pinned: see CH.STRATA_ABOVE.
  d.raiseStrata = function()
    local host = (frame and frame.GetFrameStrata and frame:GetFrameStrata()) or "HIGH"
    d:SetFrameStrata(CH.STRATA_ABOVE[host] or "DIALOG")
    -- Belt and braces. SetFrameStrata reassigns the level within the new strata, so this comes
    -- after it: should the two ever land in one strata anyway, the level still decides, and a
    -- scroll child cannot out-level this.
    local base = (frame and frame.GetFrameLevel and frame:GetFrameLevel()) or 0
    d:SetFrameLevel(base + 50)
  end
  d.raiseStrata()
  -- Check drawer (Sniper v4): full-height sheet on the window's right edge. TOP+BOTTOM
  -- anchors own the height -- the engine ignores every SetHeight below them, so the
  -- dialog's height bookkeeping (baseHeight/fixedHeight and their call sites) keeps
  -- running as harmless no-ops and the bottom-anchored controls/banner block just sits
  -- at the drawer's foot with the middle stretching.
  d:SetWidth(DG.WIDTH)
  -- Inside the window's right gutter, where the Sell tab's item panel stands (owner, 2026-10-11:
  -- the two panels read as two different products), and still from under the title bar to the
  -- foot: docked, the drawer has no height to spare. `dx` px right of that while it slides in
  -- (Theme.Slide, below).
  d.place = function(dx)
    d:ClearAllPoints()
    d:SetPoint("TOPRIGHT", frame, "TOPRIGHT", (dx or 0) - WIN.CONTENT_RIGHT_GUTTER, -CH.TITLEBAR)
    d:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", (dx or 0) - WIN.CONTENT_RIGHT_GUTTER, 0)
  end
  d.place(0)
  -- The Sell item panel's own card (UI/Sell/Inspector.lua): the panel colour, rounded, with a
  -- faint ring. It was the window's darker ground with a hairline down its left edge, and read
  -- as a black sheet beside the Sell tab's (owner, 2026-10-11).
  -- Opaque by design (alpha 1, not 0.97): at 0.97 the Deals rows underneath ghosted through
  -- just enough to read as a rendering bug in the first in-game pass. The panel now also
  -- shifts the list out from behind it on wide windows (applyPanelInset, createFrame) --
  -- opacity is what keeps the narrower/docked case, which still overlays, honest instead.
  d.sheet = Theme.ShapeTexture(d, "BACKGROUND", "panel",
    { Theme.color.panel[1], Theme.color.panel[2], Theme.color.panel[3], 1 })
  d.sheet:SetAllPoints()
  d.ring = Theme.ShapeTexture(d, "BORDER", "panel",
    GC.Kit.Tokens.ink((Theme.color.border[4] or 0.06) * 2), true)
  d.ring:SetAllPoints()
  d:EnableMouse(true)
  -- In from the right as it opens, as the Sell item panel does. It goes at once: its hide is what
  -- gives a Check up (OnHide, below), and that is not put off for an animation.
  if Theme.Slide then d.slider = Theme.Slide(d, d.place) end
  -- The player's own close (Escape, the X, CANCEL): out the way it came, as the Sell item panel
  -- goes (owner, 2026-10-11), and given up as a Check once it is out of sight, by the OnHide
  -- below, 0.12 s on; its BUY answers nothing meanwhile (planDialogPrimaryClick). A purchase open
  -- on the server goes at once: its cancel is not put off for an animation. Every other close (a
  -- purchase that resolved, another row's Buy, a tab or the window going) is a Hide, at once.
  d.close = function()
    local pending = commodityPurchase
    local open = pending ~= nil and d.row ~= nil and pending.row == d.row
    if d.slider and not open then d.slider:Shut() else d:Hide() end
  end

  -- Task 2 restyle: the old mono "CONFIRM PURCHASE" kicker (d.title) is gone from the top of
  -- the header -- that text now lives in d.subtitle, under the item name, where it reads as a
  -- caption on the item rather than a document title above it. Nothing pins d.title (grepped
  -- every spec before removing it), so there is no field to keep/Hide() here.
  local icon = d:CreateTexture(nil, "ARTWORK")
  icon:SetSize(DG.ICON, DG.ICON)
  icon:SetPoint("TOPLEFT", Theme.pad.m, -Theme.pad.m)
  d.icon = icon

  -- Task 2 restyle: width 60 (was 56/48 -- see the pill rebuild in UI/Kit/Chip.lua's T.Chip, and its
  -- own comment for why the pill lands at 20px tall rather than 24). Anchored -pad.m,
  -- -(pad.m+6) so the 20-tall pill's vertical center lines up with the 32px icon's own center
  -- (icon top is -pad.m, so its center sits at -(pad.m+16); a 20-tall pill centered there tops
  -- out at -(pad.m+16)+10 = -(pad.m+6)). This deliberately drops M13's old "never drift from
  -- the list's own tier column" sync: the dialog's chip now needs to fit "SUSPECT" at this
  -- bigger geometry, and the two surfaces (row chip, dialog chip) have diverged on purpose.
  -- Check panel v3: the header is IDENTITY and nothing else -- the item, and the one key that
  -- gets you out. "CONFIRM PURCHASE" (a document title above the thing it titled) and the tier
  -- chip both left: the chip is the imported snapshot's opinion, which belongs beside the
  -- verdict that disagrees with it, not level with the item's own name.
  -- Shut from its own X, as the Sell item panel is (owner, 2026-10-11: "ESC" printed where the
  -- other panel has a button), and from Escape (the OnKeyDown at the end): one Hide either way,
  -- whose OnHide gives a Check up and keeps a sent purchase the server's.
  local closeBtn = Theme.Button(d, "ghost", "badge")
  closeBtn:SetSize(22, 20)
  closeBtn:SetPoint("TOPRIGHT", -(Theme.pad.s + 2), -(Theme.pad.m + DG.ICON / 2 - 10))
  closeBtn:SetLabel("X")
  closeBtn:SetScript("OnClick", function() d.close() end)
  d.closeBtn = closeBtn

  -- The name as the Sell item panel sets it: 15, and wrapped rather than cut with "…" (the
  -- owner's rule). DG.HEADER_NAME_W keeps it clear of the X.
  local nameText = Theme.Label(d, 15)
  nameText:SetWidth(DG.HEADER_NAME_W)
  nameText:SetJustifyH("LEFT")
  nameText:SetWordWrap(true)
  d.nameText = nameText
  -- The head as tall as the name it holds and never shorter than the icon's room, the name
  -- centred on the icon while it fits beside it. setDialogHeader runs this after every name it
  -- sets, the late one from the item cache too; a head that changes height restacks the blocks.
  d.headerH = DG.HEADER_H
  d.fitHeader = function()
    nameText:SetText(nameText:GetText() or "") -- laid out at its width before it is measured
    local h = nameText:GetStringHeight() or 0
    nameText:ClearAllPoints()
    -- With the caps line under it (UI/SniperInspector.lua's "COMMODITY · 412 LISTED"), the two
    -- are centred on the icon together.
    -- The caps line wraps (a piece of gear's kind, item level and level it requires): as tall as it is.
    local kindH = 0
    if d.kindText then
      d.kindText:SetWidth(DG.HEADER_NAME_W)
      kindH = math.max(12, math.ceil(d.kindText:GetStringHeight() or 0))
    end
    nameText:SetPoint("TOPLEFT", icon, "TOPRIGHT", Theme.pad.s, -math.max(0, math.floor((DG.ICON - h - kindH) / 2)))
    if d.kindText then
      d.kindText:ClearAllPoints()
      d.kindText:SetPoint("TOPLEFT", nameText, "BOTTOMLEFT", 0, -2)
    end
    local headerH = math.max(DG.HEADER_H, math.ceil(Theme.pad.m + h + kindH + Theme.pad.s))
    if headerH ~= d.headerH then
      d.headerH = headerH
      if d.layoutBlocks then d.layoutBlocks() end
    end
  end
  d.fitHeader()

  -- Hover tooltip over the icon + name, same as a row (see createRow) -- Texture and
  -- FontString objects can't take mouse scripts themselves, so this is an invisible Frame
  -- spanning both, the same pattern createHeaderRow's own header hit-frames use.
  local itemHit = CreateFrame("Frame", nil, d)
  itemHit:SetPoint("TOPLEFT", icon, "TOPLEFT")
  -- One corner pair, both off the icon, with the name's own column added to the right edge:
  -- anchoring the bottom to nameText instead would size the hit region to a single line of
  -- text and leave the lower half of the icon dead.
  itemHit:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT",
    Theme.pad.s + DG.HEADER_NAME_W, 0)
  itemHit:EnableMouse(true)
  local function showDealTooltip(self)
    if not dialog.deal then return end
    -- Outside the window, never over it -- the dialog sits on top of the board this tooltip
    -- would otherwise cover (Theme.ItemTooltipOutside; see its own comment for the geometry).
    GC.Sniper._ShowItemTooltip(self, dialog.deal.itemID, showDealTooltip, select(2, GC.Sniper._DealVersion(dialog.deal)))
    GameTooltip:Show()
  end
  itemHit:SetScript("OnEnter", showDealTooltip)
  itemHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
  d.itemHit = itemHit

  -- THE ANSWER (check panel v3). Edge to edge and tinted: the verdict word, one figure that
  -- changes UNIT rather than going blank, its caption, and the sentence saying why. What goes
  -- in each slot is decided in Core/CheckVerdict.lua -- this block only draws it.
  local heroBlock = CreateFrame("Frame", nil, d)
  d.heroBlock = heroBlock

  -- A flat wash with two hairlines, not Theme.Card: the band runs the full width of the sheet,
  -- and a rounded card inset by pad.s reads as a plaque sitting ON the panel rather than as the
  -- panel's own answer. stampDialogFromDecision tints all three through d.setHeroTone below.
  local heroFill = heroBlock:CreateTexture(nil, "BACKGROUND")
  heroFill:SetAllPoints()
  local heroEdgeTop = heroBlock:CreateTexture(nil, "BORDER")
  heroEdgeTop:SetPoint("TOPLEFT")
  heroEdgeTop:SetPoint("TOPRIGHT")
  heroEdgeTop:SetHeight(1)
  local heroEdgeBottom = heroBlock:CreateTexture(nil, "BORDER")
  heroEdgeBottom:SetPoint("BOTTOMLEFT")
  heroEdgeBottom:SetPoint("BOTTOMRIGHT")
  heroEdgeBottom:SetHeight(1)
  -- Exposed as one call rather than three tinted fields: the wash and the two hairlines are a
  -- single visual decision (which colour this verdict is), and stampDialogFromDecision has no
  -- business knowing there are three textures. Guarded at every call site anyway -- the verdict
  -- specs stamp a hand-built fakeDialog that has none of this.
  d.setHeroTone = function(c)
    heroFill:SetColorTexture(c[1], c[2], c[3], 0.075)
    heroEdgeTop:SetColorTexture(c[1], c[2], c[3], 0.22)
    heroEdgeBottom:SetColorTexture(c[1], c[2], c[3], 0.22)
  end
  d.setHeroTone(Theme.color.fgDim)

  -- The verdict word: "Won't buy" / "Buy less" / "Clear to buy". Not a status code -- the old
  -- "LIVE VERDICT · REFUSED" named the machine's state, not the player's answer.
  local verdictLabel = Theme.Num(heroBlock, 9, true)
  verdictLabel:SetJustifyH("LEFT")
  verdictLabel:SetPoint("TOPLEFT", Theme.pad.m, -Theme.pad.s)
  d.verdictLabel = verdictLabel

  -- The figure. Two widgets sharing one slot rather than one that re-fonts itself: Theme.Num
  -- registers its size in the kit's rescale table at creation (see widgetFonts in UI/Kit/Fonts.lua), so a
  -- SetFont behind Theme's back would be undone the next time the player changes UI scale.
  -- verdictAmount carries the numbers; heroText carries "Can't price this" at the same weight,
  -- which is the whole point of the unpriceable case -- a dash would read as a missing value
  -- rather than as a refusal to invent one.
  local verdictAmount = Theme.Num(heroBlock, 22, true)
  verdictAmount:SetJustifyH("LEFT")
  verdictAmount:SetPoint("TOPLEFT", Theme.pad.m, -(Theme.pad.s + DG.HERO_KICKER_H + Theme.pad.xs))
  verdictAmount:SetPoint("RIGHT", -Theme.pad.m, 0)
  verdictAmount:SetWordWrap(false)
  verdictAmount:SetMaxLines(1)
  d.verdictAmount = verdictAmount

  local heroText = Theme.Label(heroBlock, 16)
  heroText:SetPoint("TOPLEFT", Theme.pad.m, -(Theme.pad.s + DG.HERO_KICKER_H + Theme.pad.xs + 2))
  heroText:SetPoint("RIGHT", -Theme.pad.m, 0)
  heroText:SetWordWrap(false)
  heroText:SetMaxLines(1)
  heroText:Hide()
  d.heroText = heroText

  -- The caption under the figure, wrapped: what the figure is OF. It used to sit beside the
  -- amount reading "EST. PROFIT AFTER AH CUT" on every verdict, including the ones with no
  -- figure at all.
  local verdictAmountNote = Theme.Label(heroBlock, 10)
  verdictAmountNote:SetPoint("TOPLEFT", Theme.pad.m,
    -(Theme.pad.s + DG.HERO_KICKER_H + Theme.pad.xs + DG.HERO_FIGURE_H + Theme.pad.xs))
  verdictAmountNote:SetPoint("RIGHT", -Theme.pad.m, 0)
  verdictAmountNote:SetWordWrap(true)
  verdictAmountNote:SetHeight(DG.HERO_CAPTION_H)
  verdictAmountNote:SetJustifyV("TOP")
  verdictAmountNote:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3])
  d.verdictAmountNote = verdictAmountNote

  -- The sentence: why the engine answered the way it did. Wraps now (it did not before -- a
  -- one-line SetWordWrap(false) headline is what put the "…" in the owner's screenshot).
  local verdictHead = Theme.Label(heroBlock, 12)
  verdictHead:SetPoint("TOPLEFT", Theme.pad.m, -(DG.HERO_H - Theme.pad.s - DG.HERO_SENTENCE_H))
  verdictHead:SetPoint("RIGHT", -Theme.pad.m, 0)
  verdictHead:SetWordWrap(true)
  verdictHead:SetHeight(DG.HERO_SENTENCE_H)
  verdictHead:SetJustifyV("TOP")
  d.verdictHead = verdictHead

  -- Kept as a field, never drawn: the old third copy of the same profit figure the hero and the
  -- facts already carry. Two specs stamp a fakeDialog that supplies it, so the field survives;
  -- the widget is hidden at construction and nothing shows it again.
  local verdictSub = Theme.Label(heroBlock, 10)
  verdictSub:SetPoint("TOPLEFT", Theme.pad.m, -DG.HERO_H)
  verdictSub:Hide()
  d.verdictSub = verdictSub

  -- THE RECONCILIATION. Only built into the layout when the board's tier and this verdict
  -- disagree; the tier chip lives here rather than in the header because that is the one place
  -- the tier is worth reading -- next to the sentence explaining why it is not the answer.
  local reconcileBlock = CreateFrame("Frame", nil, d)
  d.reconcileBlock = reconcileBlock

  local tierChip = Theme.Chip(reconcileBlock)
  tierChip:SetWidth(60)
  tierChip:SetPoint("TOPLEFT", Theme.pad.m, -Theme.pad.s)
  d.tierChip = tierChip

  local reconcileText = Theme.Label(reconcileBlock, 10)
  reconcileText:SetPoint("TOPLEFT", tierChip, "TOPRIGHT", Theme.pad.s, 0)
  reconcileText:SetPoint("RIGHT", -Theme.pad.m, 0)
  reconcileText:SetWordWrap(true)
  reconcileText:SetHeight(DG.RECONCILE_H - Theme.pad.s)
  reconcileText:SetJustifyV("TOP")
  reconcileText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  d.reconcileText = reconcileText

  -- HOW MANY. Its own block now, and out of the layout entirely on a refusal: the box and its
  -- four quick-fill chips were the bulk of what a player had to read past to reach the reason,
  -- on a verdict where nothing could be bought at any quantity.
  local qtyBlock = CreateFrame("Frame", nil, d)
  d.qtyBlock = qtyBlock

  local qtyLabel = Theme.Num(qtyBlock, 9)
  qtyLabel:SetJustifyH("LEFT")
  qtyLabel:SetPoint("TOPLEFT", Theme.pad.m, -(Theme.pad.s + 4))
  qtyLabel:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  qtyLabel:SetText(GC.L["QTY"])
  d.qtyLabel = qtyLabel

  -- Non-commodity fallback ("N (whole lot)"): takes the box's place after the label, bounded on
  -- the right so a long lot count ellipsizes instead of growing past the sheet (an unbounded
  -- single-point FontString grows without limit).
  local qtyLotText = Theme.Num(qtyBlock, 12)
  qtyLotText:SetJustifyH("LEFT")
  qtyLotText:SetPoint("TOPLEFT", qtyLabel, "TOPRIGHT", Theme.pad.s, 0)
  qtyLotText:SetPoint("RIGHT", -Theme.pad.m, 0)
  qtyLotText:SetWordWrap(false)
  qtyLotText:SetMaxLines(1)
  qtyLotText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  d.qtyLotText = qtyLotText

  local qtyBox = makeQtyEditBox(qtyBlock, 64, DG.QTY_BOX_H)
  qtyBox:SetPoint("LEFT", qtyLabel, "RIGHT", Theme.pad.s, 0)
  d.qtyBox = qtyBox

  local qtyOfLabel = Theme.Label(qtyBlock, 11) -- dim "of N" -- shown when the true available qty is known
  qtyOfLabel:SetPoint("LEFT", qtyBox, "RIGHT", Theme.pad.s, 0)
  qtyOfLabel:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  qtyOfLabel:Hide()
  d.qtyOfLabel = qtyOfLabel

  qtyBox.onCommit = GC.Sniper._CommitQty

  -- Quick-fill: four small ghost buttons that jump straight to a percentage of
  -- qtyMaxAvailable(deal) and commit immediately via applyChosenQty (the same path
  -- qtyBox.onCommit uses). Their own row under the box -- four 36px chips plus "of N" do not
  -- fit beside it at 320 wide.
  local quickFillBtns = {}
  local prevBtn
  for i = 1, #DG.QTY_QUICKFILL_PCTS do
    local pct = DG.QTY_QUICKFILL_PCTS[i]
    local btn = Theme.Button(qtyBlock, "ghost", "badge")
    btn:SetSize(DG.QTY_QUICKFILL_W, DG.QTY_QUICKFILL_H)
    if prevBtn then
      btn:SetPoint("TOPLEFT", prevBtn, "TOPRIGHT", Theme.pad.xs, 0)
    else
      btn:SetPoint("TOPLEFT", Theme.pad.m, -(Theme.pad.s + 24))
    end
    btn:SetLabel(pct .. "%")
    btn:SetScript("OnClick", function() applyQuickFillQty(pct) end)
    quickFillBtns[pct] = btn
    prevBtn = btn
  end
  d.quickFillBtns = quickFillBtns

  -- THE FACTS. Four rows, each label / meter-or-leader / value. The meter's tick is the
  -- engine's OWN threshold, so a short bar reads as a shortfall rather than as a small number;
  -- a fact with no honest ceiling gets the leader line instead, which is what stops the bars
  -- from competing with the figure above them. Fixed Y per row, like the evidence grid below
  -- and for the same reason: a chained anchor would let one wrapped row reflow the rest.
  local factsBlock = CreateFrame("Frame", nil, d)
  d.factsBlock = factsBlock
  d.factRows = {}
  for i = 1, DG.FACT_ROWS do
    local y = -(Theme.pad.s + (i - 1) * DG.FACT_ROW_H)
    local rowFacts = {}

    rowFacts.label = Theme.Label(factsBlock, 11)
    rowFacts.label:SetPoint("TOPLEFT", Theme.pad.m, y - 2)
    rowFacts.label:SetWidth(DG.FACT_LABEL_W)
    rowFacts.label:SetWordWrap(false)
    rowFacts.label:SetMaxLines(1)
    rowFacts.label:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])

    rowFacts.value = Theme.Num(factsBlock, 11)
    rowFacts.value:SetPoint("TOPRIGHT", -Theme.pad.m, y - 2)
    rowFacts.value:SetWidth(DG.FACT_VALUE_W)
    rowFacts.value:SetWordWrap(false)
    rowFacts.value:SetMaxLines(1)

    local meterX = Theme.pad.m + DG.FACT_LABEL_W + Theme.pad.s
    local meterY = y - math.floor((DG.FACT_ROW_H - DG.FACT_METER_H) / 2)
    local meter = CreateFrame("Frame", nil, factsBlock)
    meter:SetSize(DG.FACT_METER_W, DG.FACT_METER_H)
    meter:SetPoint("TOPLEFT", meterX, meterY)
    meter:Hide()
    rowFacts.meter = meter

    local track = meter:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(GC.Kit.Tokens.color.ink[1], GC.Kit.Tokens.color.ink[2], GC.Kit.Tokens.color.ink[3], 0.055)

    rowFacts.fill = meter:CreateTexture(nil, "ARTWORK")
    rowFacts.fill:SetPoint("TOPLEFT")
    rowFacts.fill:SetPoint("BOTTOMLEFT")
    rowFacts.fill:SetWidth(1)

    -- The engine's threshold, drawn ON the bar. Without it a 41% fill is just a short bar;
    -- with it the bar says "the line is at 70 and this is under it".
    rowFacts.tick = meter:CreateTexture(nil, "OVERLAY")
    rowFacts.tick:SetPoint("TOP")
    rowFacts.tick:SetPoint("BOTTOM")
    rowFacts.tick:SetWidth(1)
    rowFacts.tick:SetColorTexture(GC.Kit.Tokens.color.ink[1], GC.Kit.Tokens.color.ink[2], GC.Kit.Tokens.color.ink[3], 0.38)

    rowFacts.leader = factsBlock:CreateTexture(nil, "BACKGROUND")
    rowFacts.leader:SetHeight(1)
    rowFacts.leader:SetWidth(DG.FACT_METER_W)
    rowFacts.leader:SetPoint("TOPLEFT", meterX, meterY - 2)
    rowFacts.leader:SetColorTexture(GC.Kit.Tokens.color.ink[1], GC.Kit.Tokens.color.ink[2], GC.Kit.Tokens.color.ink[3], 0.045)
    rowFacts.leader:Hide()

    d.factRows[i] = rowFacts
  end

  -- Details toggle: the full transcript is opt-in, collapsed by default, restored per the
  -- player's own last choice (GC.db.settings.sniper.dialogDetailsOpen).
  -- "badge", not "plaque": DG.TOGGLE_H is 22px and PLAQUE_SLICE (12) is not below half of it
  -- (Theme.lua's own margin invariant), so plaque would notch this button's corners.
  local detailsToggle = Theme.Button(d, "ghost", "badge")
  detailsToggle:SetHeight(DG.TOGGLE_H)
  d.detailsToggle = detailsToggle

  -- Label/value grid: one row per number, aligned two-column (Theme.Label left, Theme.Num
  -- right). Fixed Y per row -- a chained anchor would let a wrapped neighbour reflow the rows
  -- underneath it.
  local gridBlock = CreateFrame("Frame", nil, d)
  d.gridBlock = gridBlock
  -- Anchored from the start, not only once layoutBlocks first places it: the wrapped Reason
  -- below is measured off the grid's width, and a grid closed at construction had none.
  gridBlock:SetPoint("TOPLEFT", d, "TOPLEFT", 0, -DG.HEADER_H)
  gridBlock:SetPoint("TOPRIGHT", d, "TOPRIGHT", 0, -DG.HEADER_H)
  local function gridRow(index, label)
    local y = -(Theme.pad.s + (index - 1) * DG.GRID_ROW_H)
    local labelFS = Theme.Label(gridBlock, 11)
    labelFS:SetPoint("TOPLEFT", Theme.pad.m, y)
    labelFS:SetText(label)

    local valueFS = Theme.Num(gridBlock, 12)
    valueFS:SetPoint("TOPRIGHT", -Theme.pad.m, y)
    -- Bounded on the left by its own label, right-justified, single line: an unbounded
    -- TOPRIGHT-only FontString grows leftward without limit, and the Reason row's full
    -- sentence was painting straight past the dialog's edge onto whatever the window sat over.
    valueFS:SetPoint("LEFT", labelFS, "RIGHT", Theme.pad.s, 0)
    valueFS:SetJustifyH("RIGHT")
    valueFS:SetWordWrap(false)
    valueFS:SetMaxLines(1)
    return labelFS, valueFS
  end

  -- The ten immutable decision/evidence fields -- collapsed behind Details above. Every pair
  -- this loop builds is tracked in d.evidenceRows purely so applyDetailsState (below) can
  -- Show()/Hide() both halves of each row together; the values themselves are still stamped
  -- unconditionally by stampDialogFromDecision whether the row is visible or not, so expanding
  -- Details never shows anything stale.
  d.evidenceRows = {}
  local function evidenceRow(index, label)
    local labelFS, valueFS = gridRow(index, label)
    d.evidenceRows[#d.evidenceRows + 1] = { label = labelFS, value = valueFS }
    return valueFS
  end
  local decisionStatusText = evidenceRow(1, GC.L["Status"])
  local unitPriceText = evidenceRow(2, GC.L["Entry price (avg fill)"])
  local totalCostText = evidenceRow(3, GC.L["Entry total"])
  local exitUnitText = evidenceRow(4, GC.L["Stress exit unit"])
  local profitText = evidenceRow(5, GC.L["Stress profit"])
  local mvText = evidenceRow(6, GC.L["Market reference"])
  local soldText = evidenceRow(7, GC.L["Sold/day"])
  local sellThroughText = evidenceRow(8, GC.L["Sell-through"])
  local sourceAgeText = evidenceRow(9, GC.L["Source age"])
  -- The Reason is a sentence, and one line of this grid cut it to "The profit does not clear
  -- your..." (in game 2026-09-23). So it wraps under itself, left-justified, in the label face.
  -- The rulebook's text trap applies: a wrapping FontString held to a fixed height draws
  -- nothing, and gridRow's LEFT anchor (vertically centred on the label) plus a TOPRIGHT would
  -- fix one. Both anchors sit on its top edge and it is never given a height -- the client sizes
  -- it to its lines, and layoutBlocks grows the transcript by what it measures.
  local reasonY = -(Theme.pad.s + (DG.GRID_ROWS - 1) * DG.GRID_ROW_H)
  local reasonLabel = Theme.Label(gridBlock, 11)
  reasonLabel:SetPoint("TOPLEFT", Theme.pad.m, reasonY)
  reasonLabel:SetText(GC.L["Reason"])
  local reasonText = Theme.Label(gridBlock, 12)
  reasonText:SetPoint("TOPLEFT", reasonLabel, "TOPRIGHT", Theme.pad.s, 0)
  reasonText:SetPoint("TOPRIGHT", -Theme.pad.m, reasonY)
  reasonText:SetJustifyH("LEFT")
  reasonText:SetWordWrap(true)
  d.evidenceRows[#d.evidenceRows + 1] = { label = reasonLabel, value = reasonText }
  d.decisionStatusText = decisionStatusText
  d.unitPriceText, d.totalCostText, d.exitUnitText = unitPriceText, totalCostText, exitUnitText
  d.profitText, d.mvText, d.soldText = profitText, mvText, soldText
  d.sellThroughText, d.sourceAgeText, d.reasonText = sellThroughText, sourceAgeText, reasonText

  -- Stacks the blocks that are actually shown and measures what that costs. Called from every
  -- authoritative stamp (carrying the verdict's own shape) and from every Details toggle.
  -- A block with nothing to say is HIDDEN, not left as a reserved hole -- reserved holes are
  -- what made this panel read as a column of dashes on a refusal.
  --
  -- The four facts and the ten-row transcript share one slot rather than stacking: four of
  -- those ten rows ARE the facts, and reserving both at once is what made the toggle refuse to
  -- open inside the docked AH drawer and then tell the player to enlarge a window that has no
  -- resize handle.
  local function layoutBlocks(shape)
    shape = shape or d.blockShape or {}
    d.blockShape = shape
    local y = -d.headerH
    -- A pixel in from each side: the hero's wash runs edge to edge, and over the card's ring it
    -- would cut the ring away down the band's height.
    local function place(block, height, shown)
      if not shown then block:Hide() return end
      block:ClearAllPoints()
      block:SetPoint("TOPLEFT", d, "TOPLEFT", 1, y)
      block:SetPoint("TOPRIGHT", d, "TOPRIGHT", -1, y)
      block:SetHeight(height)
      block:Show()
      y = y - height
    end
    -- The panel as UI/SniperInspector.lua draws it: the hero, the cheapest listings, the tiles (on
    -- WoW: Forever the receipt), and the footer it pins to the bottom. The four facts, the reconciliation, the
    -- quantity block and the transcript behind Details are not stacked: the facts and the
    -- transcript were a column of dashes on most verdicts and said the reason a third and a
    -- fourth time (owner, 2026-11-21), the quantity is the footer's stepper now. The stack below
    -- this branch is the panel without that module, as the headless specs load it.
    if d.ladderBlock then
      local inspect = d.inspect or {}
      place(heroBlock, inspect.heroH or DG.HERO_H, true)
      for _, block in ipairs({ reconcileBlock, qtyBlock, factsBlock, gridBlock }) do block:Hide() end
      detailsToggle:Hide()
      -- The cheapest listings, then the tiles or the receipt, as much as the panel holds
      -- (GC.SniperInspector.Stack).
      for _, part in ipairs(GC.SniperInspector.Stack(d)) do place(part.block, part.height, part.on) end
      d.evidenceTop = y - Theme.pad.xs
      d.evidenceTopOpen, d.evidenceTopClosed = d.evidenceTop, d.evidenceTop
      d.fixedHeightClosed = -y + DG.STATUS_H + (d.footerH or DG.CONTROLS_H)
      d.fixedHeightOpen, d.fixedHeight = d.fixedHeightClosed, d.fixedHeightClosed
      return
    end
    local reconcile = shape.reconcile and true or false
    -- Default TRUE: the shape is only known once a decision has been stamped, and before that
    -- the panel is showing a quantity it fully intends to buy.
    local actionable = shape.actionable ~= false
    -- No transcript to offer (a realm lot, CheckVerdict's `details`): no toggle, and the facts
    -- stand whatever the saved Details choice is. The choice itself is kept for the next lot.
    local details = shape.details ~= false
    local open = details and d.detailsOpen and true or false
    local qty = actionable and shape.qty ~= false
    place(heroBlock, DG.HERO_H, true)
    place(reconcileBlock, DG.RECONCILE_H, reconcile)
    place(qtyBlock, DG.QTY_BLOCK_H, qty)
    place(factsBlock, DG.FACTS_H, not open)
    -- The wrapped Reason (above) runs past its own row by whatever its sentence needs; the
    -- transcript takes that much more, and so does every budget measured below.
    local reasonH = d.reasonText:GetStringHeight()
    local gridH = DG.GRID_H + math.max(0, math.ceil((type(reasonH) == "number" and reasonH or 0) - DG.GRID_ROW_H))
    place(gridBlock, gridH, open)

    if details then
      y = y - Theme.pad.xs
      detailsToggle:ClearAllPoints()
      detailsToggle:SetPoint("TOPLEFT", Theme.pad.m, y)
      detailsToggle:SetPoint("TOPRIGHT", -Theme.pad.m, y)
      detailsToggle:Show()
      y = y - DG.TOGGLE_H
    else
      detailsToggle:Hide()
    end

    -- One number now, not an open/closed pair: this IS the current layout either way.
    -- resizeDialogDiagnostics still falls back to the old pair for the hand-built fakeDialogs
    -- in the verdict specs, which never run this function.
    d.evidenceTop = y - Theme.pad.xs
    d.evidenceTopOpen, d.evidenceTopClosed = d.evidenceTop, d.evidenceTop

    local above = d.headerH + DG.HERO_H + (reconcile and DG.RECONCILE_H or 0)
      + (qty and DG.QTY_BLOCK_H or 0) + (details and DG.TOGGLE_BLOCK_H or 0) + DG.STATUS_H + DG.CONTROLS_H
    local openBefore = d.fixedHeightOpen
    d.fixedHeightClosed = above + DG.FACTS_H
    -- With no transcript, "open" is the facts too: the fit guard below and applyDetailsState
    -- measure nothing taller than what is drawn.
    d.fixedHeightOpen = details and (above + gridH) or d.fixedHeightClosed
    -- Kept in step here too, not only in applyDetailsState: a verdict can drop the quantity
    -- block without the Details state changing at all, and resizeDialogDiagnostics measures
    -- the flowing block below off this number.
    d.fixedHeight = open and d.fixedHeightOpen or d.fixedHeightClosed
    -- A longer Reason grows the open transcript, and the fit guard ran only on a toggle, a
    -- resize and construction (review M1): a three- or four-line Reason pushed an open grid into
    -- the status line and Buy of a docked drawer that cannot grow. Re-run the same guard,
    -- quietly, whenever this layout needs more than the last one did. The preference it
    -- persists is the one already standing (open), and the guard closes only this session's
    -- view; the layout it ends in is not a growth, so this does not recurse.
    if open and openBefore and d.fixedHeightOpen > openBefore and d.applyDetailsState then
      local quiet = d.detailsQuiet
      d.detailsQuiet = true
      d.applyDetailsState(true)
      d.detailsQuiet = quiet
    end
  end
  d.layoutBlocks = layoutBlocks

  -- Sits between the grid and the status line; shown only when the clamp above actually bit.
  local mvNote = Theme.Label(d, 11)
  mvNote:SetPoint("TOPLEFT", Theme.pad.m, -DG.FIXED_HEIGHT_CLOSED)
  mvNote:SetPoint("RIGHT", -Theme.pad.m, 0)
  mvNote:SetWordWrap(true)
  mvNote:SetTextColor(Theme.color.red[1], Theme.color.red[2], Theme.color.red[3])
  mvNote:Hide()
  d.mvNote = mvNote

  -- Hidden unless GC.db.settings.sniper.debug is on (see resizeDialogDiagnostics) -- this is
  -- what a bug report gets copied from, not something a player one click from spending gold
  -- needs to see by default. The text it is given stays byte-identical either way.
  local diagnosticText = Theme.Label(d, 11)
  diagnosticText:SetPoint("TOPLEFT", Theme.pad.m, -DG.FIXED_HEIGHT_CLOSED)
  diagnosticText:SetPoint("RIGHT", -Theme.pad.m, 0)
  diagnosticText:SetHeight(d.diagnosticMinimumHeight)
  diagnosticText:SetJustifyH("LEFT")
  diagnosticText:SetWordWrap(true)
  diagnosticText:Hide()
  d.diagnosticText = diagnosticText

  -- Task 2 restyle: Theme.Num (was Theme.Label(d, 11)), CENTER-justified (Theme.Num defaults
  -- RIGHT) -- a centered status line reads as a system message, not a left-aligned label/value
  -- row like the grid above it. setDialogStatus (above) still owns text/color.
  local status = Theme.Num(d, 10)
  status:SetJustifyH("CENTER")
  status:SetPoint("TOPLEFT", Theme.pad.m, -DG.FIXED_HEIGHT_CLOSED)
  status:SetPoint("RIGHT", -Theme.pad.m, 0)
  status:SetWordWrap(true)
  d.status = status

  -- Applies (and, on a real toggle click, flips and persists) whether the evidence grid is
  -- shown. `dialog` -- the module upvalue -- is still nil the one time this runs from inside
  -- createDialog itself, seeding the initial state; openDialog's own stampDialogFromDecision
  -- call, right after `dialog = dialog or createDialog()`, performs the first real resize.
  local function applyDetailsState(open)
    -- d.detailsOpen starts as the RAW request and is persisted immediately, before the F5
    -- spill guard below can downgrade it -- sniper_dialog_verdict_spec's "persists the open/
    -- closed choice" test pins this exact `cfg.dialogDetailsOpen = d.detailsOpen` line (a
    -- protected spec this task may not modify), so the persisted value has to keep riding on
    -- d.detailsOpen itself rather than a second requestedOpen local. Net effect is the same
    -- either way: a saved "open" preference survives a momentarily short window and takes
    -- effect again once it's resized back up, because it was written here, before the guard
    -- had a chance to force d.detailsOpen back to false for this session's visuals.
    -- `dialog` gates the write too (same nil-during-construction predicate the status write
    -- below already relies on): the one call that runs before `dialog` exists is createDialog's
    -- own construction seed above, and that seed is GoldCap's boot value, not a player's choice
    -- -- earlier builds let it fall straight through to cfg, so every fresh dialog re-persisted
    -- false and no saved-default migration (Core/Init.lua's migrateSniperDialogDetails) could
    -- ever stick. Every real caller -- the toggle's own OnClick, and the resize re-apply in
    -- createFrame's OnSizeChanged (below) -- already has `dialog` set, so this changes nothing
    -- for an actual player action or a real resize.
    d.detailsOpen = open and true or false
    local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
    if cfg and dialog then cfg.dialogDetailsOpen = d.detailsOpen end
    -- F5 (whole-branch review): the open grid is a fixed-offset block below the toggle, not
    -- something the drawer can grow to fit -- SetHeight is an anchor-overridden no-op (see
    -- createDialog's own drawer-anchor comment), so a short window can't be rescued by growing
    -- around the open layout the way the old centered modal could. Refuse the open instead of
    -- silently spilling the grid past the drawer's actual bottom -- a lying toggle (says "open"
    -- while the rows are cut off) is worse than a plain refusal. This runs AFTER the persist
    -- above on purpose (see that comment): only this session's visuals get forced shut.
    --
    -- (fix round, "docked SHOW DETAILS dead") The diagnostic block (diagnosticGaps +
    -- diagnosticMinimumHeight) is only ever laid out by resizeDialogDiagnostics's debugOn
    -- branch -- a normal player draws nothing there. Reserving it here unconditionally made the
    -- guard demand DG.FIXED_HEIGHT_OPEN(548) + 8 + 36 = 592 even for players who will never see
    -- a diagnostic block at all, and the docked AH drawer (~565px, no resize handle) can never
    -- clear that -- a dead toggle with an impossible instruction. Same predicate
    -- resizeDialogDiagnostics itself reads, so the two can never disagree about what's reserved.
    local debugOn = (cfg and cfg.debug) and true or false
    -- Check panel v3: measured against THIS verdict's own open layout (layoutBlocks writes
    -- d.fixedHeightOpen from the blocks actually shown), not against a worst case that assumed
    -- every block was present. A refusal has no quantity block, so it clears the docked
    -- drawer's ceiling by 50px the old fixed budget spent on a control it did not draw.
    local openHeight = d.fixedHeightOpen or DG.FIXED_HEIGHT_OPEN
    local needed = openHeight + (debugOn and (d.diagnosticGaps + d.diagnosticMinimumHeight) or 0)
    -- Check panel v2 fix round 1: `d:SetSize` (createDialog, above) always gives `d` a real,
    -- positive height before this ever runs, and every anchor in this dialog resolves against
    -- that already-sized frame -- `h` is not actually expected to come back nil/0 here. The
    -- `h and h > 0` half of this check is defensive widening, not a reachable scenario: if the
    -- engine ever DID hand back an unresolved height, treating it as "fits" is the safer failure
    -- than refusing a saved/default "open" over a number this guard can't trust yet.
    local h = d:GetHeight()
    if d.detailsOpen and h and h > 0 and h < needed then
      d.detailsOpen = false
      -- Check panel v2 fix round 1: `dialog` (the module upvalue) is still nil the one time
      -- this guard runs from inside createDialog's own construction-time seed (see this
      -- function's opening comment) -- that seed is not a player action, so it must stay
      -- silent instead of announcing "Enlarge the window..." before the player has touched
      -- anything. Every later call (the toggle's own OnClick) has `dialog` set.
      --
      -- Fix wave: `d.detailsQuiet` additionally silences this during createFrame's OnSizeChanged
      -- re-apply (below) -- a drag-resize re-runs this guard on every pixel crossed, and without
      -- the quiet flag a downsize past the fit floor would spam this status line the whole way
      -- down instead of just quietly closing the grid.
      if dialog and not d.detailsQuiet then setDialogStatus(GC.L["Enlarge the window to see details"]) end
    end
    -- layoutBlocks (called at the foot of this function) rewrites both of these for the shape
    -- that is actually on screen; the DG constants are the construction-time seed, before any
    -- verdict has been stamped.
    d.fixedHeight = d.detailsOpen and (d.fixedHeightOpen or DG.FIXED_HEIGHT_OPEN)
      or (d.fixedHeightClosed or DG.FIXED_HEIGHT_CLOSED)
    -- Task 2 restyle: uppercase kit-value labels (were "Show/Hide details"); the
    -- `d.detailsToggle:SetLabel(` call prefix itself is the pinned text (sniper_dialog_
    -- verdict_spec's "Details toggle wiring" describe block), not these strings.
    d.detailsToggle:SetLabel(d.detailsOpen and GC.L["HIDE DETAILS ▲"] or GC.L["SHOW DETAILS ▼"])
    for _, pair in ipairs(d.evidenceRows) do
      if d.detailsOpen then
        pair.label:Show()
        pair.value:Show()
      else
        pair.label:Hide()
        pair.value:Hide()
      end
    end
    -- The facts block and the transcript share one slot, so opening or closing Details moves
    -- everything under them. Runs AFTER the fit guard above has settled d.detailsOpen.
    layoutBlocks()
    if dialog then resizeDialogDiagnostics() end
  end
  detailsToggle:SetScript("OnClick", function() applyDetailsState(not d.detailsOpen) end)
  local savedCfg = GC.db and GC.db.settings and GC.db.settings.sniper
  applyDetailsState(savedCfg and savedCfg.dialogDetailsOpen)
  -- Exposed so createFrame's OnSizeChanged (below) can re-apply the saved preference on every
  -- resize without reaching into createDialog's locals -- the only handle the rest of the file
  -- gets on this closure, same idiom as f.applyPanelInset.
  d.applyDetailsState = applyDetailsState

  -- Anchored off the BOTTOM, above the stacked buttons, and hidden by default. (F6b
  -- correction) In the old centered modal, showing it grew the dialog by exactly its own
  -- height, visibly changing the window's shape. In the check drawer that SetHeight is an
  -- anchor-overridden no-op (see createDialog's own drawer-anchor comment) -- the banner is
  -- now a fixed slot in the bottom-anchored block, always reserved whether shown or not. The
  -- slot sits ABOVE the status line (DG.CONTROLS_H + DG.STATUS_H + pad.xs up from the bottom),
  -- so the status stays glued to the buttons and the empty slot never reads as a gap between
  -- them; F4's resizeDialogDiagnostics anchors `status` at DG.CONTROLS_H to match.
  -- Task 2 restyle: Theme.Card(small=true) -- a rounded plaque.png/PLAQUE_SLICE(12) alarm
  -- instead of Theme.Panel's flat rectangle + T.EdgeBorder. Sized LIM.REQUOTE_BANNER_HEIGHT (46)
  -- tall by up to DG.WIDTH-2*pad.m (296) wide -- margin 12 is well under half the smallest
  -- edge (23) either way. Fill tinted red@0.2 at construction (the `fill` argument), the same
  -- SetVertexColor path slicedTexture always uses -- SetColorTexture on `.bg` (the old call)
  -- would have stripped the texture file the moment it became a real sliced surface.
  local banner = Theme.Card(d, { Theme.color.red[1], Theme.color.red[2], Theme.color.red[3], 0.2 }, nil, true)
  banner:SetHeight(LIM.REQUOTE_BANNER_HEIGHT)
  banner:SetPoint("BOTTOMLEFT", Theme.pad.m, DG.CONTROLS_H + DG.STATUS_H + Theme.pad.xs)
  banner:SetPoint("BOTTOMRIGHT", -Theme.pad.m, DG.CONTROLS_H + DG.STATUS_H + Theme.pad.xs)

  local bannerHead = Theme.Label(banner, 12)
  bannerHead:SetPoint("TOPLEFT", Theme.pad.s, -Theme.pad.xs)
  bannerHead:SetTextColor(Theme.color.red[1], Theme.color.red[2], Theme.color.red[3])
  banner.head = bannerHead

  local bannerDetail = Theme.Label(banner, 11)
  bannerDetail:SetPoint("TOPLEFT", bannerHead, "BOTTOMLEFT", 0, -Theme.pad.xs)
  bannerDetail:SetPoint("RIGHT", -Theme.pad.s, 0)
  bannerDetail:SetWordWrap(true)
  banner.detail = bannerDetail

  banner:Hide()
  d.banner = banner

  -- "badge", not "plaque": DG.CANCEL_H is 22px (Task 2 restyle, was 20), another shared/pinned
  -- constant (see detailsToggle's own comment above) -- PLAQUE_SLICE (12) is not below half
  -- of 22 (11), BADGE_SLICE (6) is.
  -- Bottom-most, UNDER the primary (mockup order: BUY, then CANCEL) -- the secondary action
  -- sits furthest from the verdict it declines.
  local cancelBtn = Theme.Button(d, "ghost", "badge")
  cancelBtn:SetHeight(DG.CANCEL_H)
  cancelBtn:SetPoint("BOTTOMLEFT", Theme.pad.m, Theme.pad.m)
  cancelBtn:SetPoint("BOTTOMRIGHT", -Theme.pad.m, Theme.pad.m)
  -- Task 2 restyle: uppercase display only -- every setDialogHeader/close-flow call site below
  -- still passes "Cancel"/"Close" and dialog.cancelBtn.label reads back exactly that.
  cancelBtn:SetUppercase(true)
  cancelBtn:SetLabel(GC.L["Cancel"])
  cancelBtn:SetScript("OnClick", function() GC.Sniper._CancelDialog() end)
  d.cancelBtn = cancelBtn

  -- Full-width primary button, directly above Cancel: the single most-clicked control in this
  -- window. "plaque" is safe here (unlike cancelBtn/detailsToggle above): DG.PRIMARY_H is 32px
  -- (Task 2 restyle, was 26 -- the kit's "big buy" height), and PLAQUE_SLICE (12) IS below half
  -- of that (16). Height stays DG.PRIMARY_H -- that constant also drives DG.CONTROLS_H/
  -- DG.FIXED_HEIGHT_*, so it isn't a per-button size free to change here.
  local primaryBtn = Theme.Button(d, "primary", "plaque")
  primaryBtn:SetHeight(DG.PRIMARY_H)
  primaryBtn:SetPoint("BOTTOMLEFT", Theme.pad.m, Theme.pad.m + DG.CANCEL_H + Theme.pad.xs)
  primaryBtn:SetPoint("BOTTOMRIGHT", -Theme.pad.m, Theme.pad.m + DG.CANCEL_H + Theme.pad.xs)
  -- Task 2 restyle: uppercase display only -- setPrimaryLabel's "Buy"/"Check" calls elsewhere
  -- in this file are untouched, and dialog.primaryBtn.label still reads back the exact string.
  primaryBtn:SetUppercase(true)
  primaryBtn:SetLabel(GC.L["Buy"])
  primaryBtn:SetScript("OnClick", onDialogPrimaryClick)
  d.primaryBtn = primaryBtn
  -- A button that comes back from dark is a new thing to press too (GC.Sniper._PressPrimary).
  if primaryBtn.HookScript then
    primaryBtn:HookScript("OnEnable", function() d.primarySince = GetTime() end)
  end

  -- The panel's ladder, tiles and footer (UI/SniperInspector.lua). WATCH pins the item, HIDE
  -- hides it from the board and closes the panel, the stepper commits like a typed quantity.
  if GC.SniperInspector then
    GC.SniperInspector.Build(d, {
      watch = function() if d.deal then GC.Sniper._TogglePin(d.deal.itemID) end end,
      hide = function()
        if d.deal and GC.Sniper._ToggleHidden(d.deal.itemID) then d.close() end
      end,
      step = function(delta) GC.Sniper._StepQty(d, delta) end,
      all = function() applyQuickFillQty(100) end,
      through = function(units) GC.Sniper._SetQty(d, units) end,
    })
  end

  -- Esc (via UISpecialFrames) hides the dialog. Before Confirm that follows the ordinary
  -- abort path; after Confirm abortRowPurchase deliberately preserves server ownership, so
  -- Esc can never discard the token/final quote while a terminal event is still possible.
  d:SetScript("OnHide", function()
    -- Hidden mid-slide, it is put back home and opaque for the next open.
    if d.slider then d.slider:Settle() end
    -- Panel-inset reset comes first and unconditionally, same reasoning as
    -- GC.Sniper.NotifyDialogClosed() right below it: the deals list must snap back to the
    -- plain gutter anchor whenever the sheet stops covering it, regardless of why it closed.
    if frame and frame.applyPanelInset then frame.applyPanelInset(false) end
    -- The sheet's own item hover (d.itemHit) opens a tooltip that only its OnLeave closes, and
    -- a sheet that closes under a stationary cursor -- a resolved purchase, Escape, the window
    -- going away -- never delivers one. Same release clearHover does for a deal row.
    GameTooltip:Hide()
    -- Unconditional -- fires whether this close was a resolved purchase, a hardware Cancel,
    -- or Esc, and regardless of whether `row` below is still set. AutoScan's own "dialog"
    -- pause reason cares only that the dialog is no longer up, not why.
    GC.Sniper.NotifyDialogClosed()
    dialog.decision = nil
    dialog.book = nil
    -- The requote baseline (see stampDialogFromBook) must not survive past this dialog
    -- session -- otherwise a stale stampedUnit/Total from THIS deal could be misread as the
    -- baseline for whatever the dialog gets reused for next.
    dialog.stampedUnit = nil
    dialog.stampedTotal = nil
    dialog.bookLevels = nil -- Fix 2: the Quantity box's clamp ceiling must not survive past this dialog session either
    dialog.deadEnd = nil -- GC.Sniper._MarkDeadEnd: the mark is this window's, never the next one's
    -- The player is leaving this Check's pane, however it closed -- Cancel, Escape, a purchase
    -- that resolved, or a Buy click on another row (abortRowPurchase hides the window first) --
    -- so its refusal now hides like any other (GC.Sniper._LeavePane).
    local left = GC.Sniper._LeavePane(dialog.deal)
    local row = dialog.row
    if not row then
      -- Normal close: resolvePurchase already cleared this before hiding, and renders right
      -- after. A "Gone" window the player closes has no render ahead of it, so ask for one
      -- whenever a keep was let go.
      if left then refreshRows() end
      return
    end
    dialog.row = nil
    -- Final review m8: the player said no to this lot; stop-and-open waits before offering the
    -- item again.
    GC.Sniper._HoldCapOpen(row.deal, LIM.CAP_REOPEN_AFTER_CANCEL_SECONDS)
    abortRowPurchase(row, GC.L["purchase canceled"])
  end)

  -- Mirror of the OnHide reset above: every time the sheet actually shows, the deals list
  -- shifts aside behind it (still gated on the window being wide enough -- see applyPanelInset).
  d:SetScript("OnShow", function()
    -- The window's own strata can have changed since this sheet was built -- docking adopts
    -- the auction house's -- and the sheet's opacity is only worth anything while it is in a
    -- strata above the rows it covers.
    d.raiseStrata()
    if frame and frame.applyPanelInset then frame.applyPanelInset(true) end
  end)

  -- Escape closes the drawer = cancel -- and ONLY the drawer. It used to be registered in
  -- UISpecialFrames, and CloseSpecialWindows hides every shown entry it holds: one press
  -- cancelled the check, closed the whole GoldCap window behind it, and (docked) handed the
  -- auction house back to Blizzard's own tab, for a player who only wanted out of the sheet.
  -- So the drawer captures the keypress itself and swallows ONLY Escape, exactly the way the
  -- settings overlay does (UI/SettingsFrame.lua) -- see there for why SetPropagateKeyboardInput
  -- is evaluated per keystroke rather than set once, and note that while the Quantity box has
  -- focus its own OnEscapePressed fires first and only clears focus.
  d:EnableKeyboard(true)
  d:SetScript("OnKeyDown", function(self, key)
    -- On its way out it is shut already: the next Escape is the window's, as on the Sell panel.
    if key == "ESCAPE" and not (d.slider and d.slider:Leaving()) then
      self:SetPropagateKeyboardInput(false)
      d.close()
    else
      self:SetPropagateKeyboardInput(true)
    end
  end)
  -- The mouse wheel over the window presses its main button, when the player has turned that on
  -- (GC.Sniper.WheelStep). The window takes the wheel only then (openDialog): left off, the wheel
  -- goes through it to the list underneath as it always has. A key binding on the wheel cannot do
  -- this job, because the dock under the docked window takes the wheel (UI/AuctionHouseTab.lua)
  -- and it never reaches the binding over the window.
  d:SetScript("OnMouseWheel", function() GC.Sniper.WheelStep() end)

  return d
end

-- Re-applies the player's SAVED Details preference to the window `d`, quietly: the fit guard may
-- still close it for this window (applyDetailsState), but says nothing while it does. Run on
-- every resize (createFrame's OnSizeChanged) and on every open (openDialog). A field, not a
-- local: this chunk sits near Lua's 200-local ceiling.
function GC.Sniper._ApplySavedDetails(d)
  if not (d and d.applyDetailsState) then return end
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  d.detailsQuiet = true
  d.applyDetailsState(cfg and cfg.dialogDetailsOpen)
  d.detailsQuiet = nil
end

-- The pre-warm openDialog has just fenced (`warming`), let back through its fence as the Check of
-- `deal`, or nil when it asked about something else, another version of the item. Its answer,
-- landing a moment before the click, arms the window (openDialog's cached pre-warm), and landing a
-- moment after it is worth no less. Waited out instead, a click quicker than the auction house threw
-- that answer away and then needed a second Check (Discord #bug-reports, 2026-12-22). A field, not a
-- local: this chunk sits near Lua's 200-local ceiling.
function GC.Sniper._TakeWarm(warming, deal)
  if not warming or requeryDraining[deal.itemID] ~= warming or awaitingRequery[deal.itemID] then return nil end
  if GC.Sniper._RowKey(warming.deal) ~= GC.Sniper._RowKey(deal)
      or GC.Sniper._VersionKeyed(warming.deal) ~= GC.Sniper._VersionKeyed(deal) then return nil end
  requeryDraining[deal.itemID] = nil
  return warming
end

-- Opens the dialog for `row`/`deal`: this is the row Buy button's entire OnClick job now, for
-- BOTH item and commodity deals, stale or not. Numbers are populated from the snapshot deal
-- immediately; a `.stale` full-scan deal then either consumes a fresh Task 8 pre-warm cache
-- (dialog opens already armed -- no requery in flight, primary enabled straight away) or kicks
-- the existing Task-3 requery machinery (dialog stays open, primary disabled) instead of
-- arming right away.
local function openDialog(row, deal, bidOn)
  -- This IS "purchase start" for `deal`'s itemID: from here on the row is about to be pinned
  -- (via startRequery or armReady, both below) for this purchase attempt, so any pre-warm
  -- still in flight for the SAME item is now moot -- release the "one in flight globally" slot
  -- rather than let it linger and (harmlessly, but pointlessly) resolve into a deal.prewarm
  -- cache nobody will ever read. A pre-warm in flight for a DIFFERENT item is untouched.
  local warming = prewarmAttempt and prewarmAttempt.itemID == deal.itemID and prewarmAttempt or nil
  if warming then
    -- Its response is untagged. Retire the warm behind the same drain fence a cancelled Check
    -- uses before this dialog can issue an authoritative query for the same item -- unless this
    -- dialog's Check is that very query (GC.Sniper._TakeWarm, below).
    if warming.sent then GC.Sniper._FenceDrain(deal.itemID, warming) end
    prewarmAttempt = nil
  end

  -- The one way to another row that leaves the window up: one still showing "Gone" (its
  -- dialog.row is already clear, so nothing hides it on the way). The player has left that
  -- Check's pane all the same. No render here -- the row being opened is not frozen yet, and
  -- the next render (its own Check's) files the change.
  if dialog then GC.Sniper._LeavePane(dialog.deal) end
  dialog = dialog or createDialog()
  dialog.row = row
  dialog.primarySince = GetTime()
  GC.Sniper._PaintKeyHint()
  if dialog.EnableMouseWheel then dialog:EnableMouseWheel(GC.Sniper.WheelStepOn()) end
  -- Final review m3: opened by stop-and-open (drainCapPings), not by the player -- its first arm
  -- waits (applyRequeryResult). Every other open starts without the mark.
  dialog.holdFirstArm = GC.Sniper._capOpening and true or nil
  dialog.cancelBtn:Enable()
  -- Fix 3: a prior visit may have left this relabeled "Close" (showGoneState) -- every fresh
  -- open is a normal purchase attempt again, never a "the thing you were looking at is gone"
  -- notice, so the label must reset unconditionally regardless of what the dialog last showed.
  dialog.cancelBtn:SetLabel(GC.L["Cancel"])
  dialog.cancelBtn:Enable()
  dialog.stuck = nil
  dialog.deadEnd = nil
  hideRequoteBanner()
  dialog.deal = deal
  local discovery = { status = deal.status or "WATCH", reasons = { deal.reason or "live_verification_required" },
    board = GC.Sniper._BoardBuy(deal, verdictFor(deal)) }
  setDialogHeader(deal, discovery)
  stampDialogFromDecision(deal, discovery)
  if discovery.board and dialog.qtyBox then dialog.qtyBox.editBox:SetText(tostring(discovery.board.quantity)) end
  if dialog.slider then dialog.slider:Open() else dialog:Show() end
  -- Follow-up 2: a quiet close is the window's own, not the next one's. A long Reason that stopped
  -- the transcript fitting closed it for that window (layoutBlocks' fit guard) and kept the saved
  -- preference -- but left the flag every later layout reads shut, so the next window opened with
  -- Details closed however short its Reason, until SHOW DETAILS or a resize. Every open starts
  -- from what the player chose, measured against this window's own Reason, stamped just above.
  GC.Sniper._ApplySavedDetails(dialog)
  GC.Sniper.NotifyDialogOpened()

  -- `bidOn`: BUY in the list has bid already, on this hover's answer (GC.Sniper._PlanRowBuy). The
  -- window shows the lot the bid went on and asks nothing: no arm, no Check.
  if bidOn then
    deal.isCommodity = false
    if bidOn.avail then deal.avail = bidOn.avail end
    dialog.deal = deal
    dialog.bookLevels = bidOn.levels
    setPrimaryLabel(GC.L["Buy"])
    setDialogHeader(deal, bidOn.decision)
    stampDialogFromDecision(deal, bidOn.decision)
    return
  end

  local prewarm = deal.prewarm
  deal.prewarm = nil -- consumed either way below: a hit is used once, a miss/expiry is discarded so it can't be read again next open
  if deal.stale and prewarm and (GetTime() - prewarm.at) <= LIM.PREWARM_TTL_SECONDS
      and GC.Sniper._PrewarmStands(deal.itemID, prewarm.data) then
    -- Task 8: feed the cached result into the exact same tail finishRequery uses to arm the
    -- button -- the dialog opens already armed, no "checking live price..." beat, no second
    -- SendSearchQuery. applyRequeryResult sets purchaseStage/activeItemID itself (via armReady
    -- or the nil-liveDeal branch), so there is nothing to pre-stage here.
    applyRequeryResult(row, deal.itemID, prewarm.data)
    -- A different-row handoff may have retained the old Check's Live pause through this
    -- openDialog call. A pre-warm resolves synchronously and does not call startRequery, so
    -- release that old owner here instead of leaving Live paused forever.
    if GC.Sniper._pausedLiveRequery and GC.Sniper._pausedLiveRequery.row ~= row then
      GC.Sniper._ResumePausedLiveRequery(GC.Sniper._pausedLiveRequery)
    end
  else
    dialog.primaryBtn:Disable()
    setPrimaryLabel(GC.L["Check"])
    -- Task 2 restyle: the discovery stamp just above already routed through
    -- stampDialogFromDecision's refusal branch (discovery.buyable is always nil), so without
    -- this the kicker would read REFUSED for the couple of ticks a real check takes -- override
    -- to the neutral CHECKING state for exactly that window. Guarded the same way every other
    -- verdictLabel/verdictAmount write is.
    if dialog.verdictLabel then
      -- Check panel v3: the kicker slot says the ANSWER in words now, so "LIVE VERDICT ·
      -- CHECKING" would be the only line left speaking the old machine-status voice.
      dialog.verdictLabel:SetText(GC.L["Checking..."])
      dialog.verdictLabel:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
    end
    if dialog.verdictAmount then
      dialog.verdictAmount:SetText("-")
      -- Item 3 (addon polish batch): the dialog is a session-long singleton, and the refusal
      -- branch above only Hides this widget -- it never resets its color, since a real refusal
      -- has nothing to show at all. Without this, a dash left over from an earlier buyable
      -- (green) check rendered CHECKING in leftover green, exactly like verdictLabel right
      -- above already resets.
      dialog.verdictAmount:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
      dialog.verdictAmount:Show()
    end
    -- Check panel v3: the discovery stamp above may have left the words "Can't price this"
    -- sitting in the figure's own slot, and the dash is now drawn over the top of them --
    -- they share the slot precisely because only one of the two is ever the answer.
    if dialog.heroText then dialog.heroText:Hide() end
    -- Same reason the amount is re-tinted: this band is a session-long singleton and would
    -- otherwise still be wearing the last deal's verdict colour while it says "Checking...".
    if dialog.setHeroTone then dialog.setHeroTone(Theme.color.fgDim) end
    -- The caption is shown but EMPTIED: whatever the discovery stamp captioned belongs to a
    -- figure that is no longer on screen.
    if dialog.verdictAmountNote then
      dialog.verdictAmountNote:SetText("")
      dialog.verdictAmountNote:Show()
    end
    if GC.SniperInspector then GC.SniperInspector.Pending(dialog) end
    setDialogStatus(GC.L["checking live safety..."])
    startRequery(row, deal, GC.Sniper._TakeWarm(warming, deal)) -- pins the row ("requerying"); only a SAFE commodity decision arms Buy
  end
end

local function onBuyClick(row)
  local deal = row.deal
  -- An Items board entry (a header, a Rare finds row) is never a purchase: no drill, no window.
  if not deal or deal.kind then return end
  -- A bid from the list is out, with no window of its own: the same refusal as below.
  if GC.Sniper._ListBid() then
    setStatus(GC.L["finish the pending buy first"])
    return
  end

  if dialog and dialog.row == row then
    -- Already this row's dialog (e.g. it got buried); nothing else to do.
    if dialog.slider then dialog.slider:Open() else dialog:Show() end
    return
  end

  if dialog and dialog.row then
    local otherStage = dialog.row.purchaseStage
    if otherStage == "buying" or otherStage == "confirm" or otherStage == "requote"
        or otherStage == "confirming" then
      -- A purchase call has already been issued for the row the dialog is showing (between
      -- Start/PlaceBid and its resolution) -- never silently abandon that to open a different
      -- row's dialog; the player must resolve it or explicitly Cancel first.
      setStatus(GC.L["finish the pending buy first"])
      return
    end
    -- The other row is only "ready" or "requerying" -- no purchase call in flight yet. This
    -- is a row replacement, not an ordinary Cancel: retain the paused Live intent until
    -- startRequery can transfer it to the new immutable Check. Resuming here would let
    -- Scanner:Start emit an untagged search in the gap before openDialog registers the new row.
    abortRowPurchase(dialog.row, nil, true)
  end

  openDialog(row, deal)
end
-- For a press on BUY in the list that waited and has only the window to show (WoW: Forever).
GC.Sniper._OpenRow = onBuyClick

-- Whether BUY in the list may bid on the row's lot at once (WoW: Forever, GC.Sniper._oneClickRows,
-- the player's switch GC.Sniper._OneClickOn): the lot a hover has just checked (deal.prewarm, at most
-- LIM.PREWARM_TTL_SECONDS old) whose search is still the client's last one (Forever bids only on a
-- lot its last item search holds, GC.Sniper._PrewarmLatest), on the terms the buy window would light a
-- plain Buy for it (GC.Sniper._LotArm), with no buy window up and nothing else being bought. Reads
-- only: it runs inside the click, before the bid. Answers the hover's answer, or nil and why.
function GC.Sniper._OneClick(row)
  if not (GC.Sniper._oneClickRows and GC.Sniper._OneClickOn()) then return nil, "off" end
  local deal = row and row.deal
  if not deal or deal.kind or deal.isCommodity or deal.cap then return nil, "kind" end
  if row.purchaseStage ~= nil then return nil, "stage" end
  if dialog and dialog.row and dialog.IsShown and dialog:IsShown() then return nil, "window" end
  if commodityPurchase or commodityDraining or next(pendingAuction) ~= nil or GC.Sniper._PurchaseOwed() then
    return nil, "buying"
  end
  if (GC.Buy and GC.Buy.BidOut and GC.Buy.BidOut())
      or (GC.PurchaseSlot and GC.PurchaseSlot.Owner() == "buy" and GC.PurchaseSlot.IsBusy()) then
    return nil, "buying"
  end
  local warm = deal.prewarm
  if not warm or GetTime() - warm.at > LIM.PREWARM_TTL_SECONDS then return nil, "unchecked" end
  if not GC.Sniper._PrewarmLatest(warm) then return nil, "searched since" end
  local data = warm.data
  local decision = type(data) == "table" and not data.isCommodity and data.decision or nil
  local candidate = type(decision) == "table" and decision.status == "WATCH" and decision.candidate or nil
  if not (candidate and candidate.auctionID and candidate.buyout and candidate.buyout > 0) then
    return nil, "no lot"
  end
  -- A plain Buy only: a lot under the row's ceiling. A lot only under a region reference arms as
  -- "BUY (unverified)", and a YOUR PRICE lot has its own window (GC.Sniper._CapMiss); both open it.
  if decision.cap or decision.ceiling == nil then return nil, "unverified" end
  if not GC.Sniper._PrewarmStands(deal.itemID, data) then return nil, "stale" end
  local refuse = GC.Sniper._LotArm(deal, decision, GetMoney()).refuse
  if refuse then return nil, refuse end
  if GC.Sniper._LotLeftSearch(row, deal, candidate) then return nil, "left search" end
  return data
end

-- Whether the lightning mark has stood on `row` for `seconds`, for the answer the row carries now
-- (`_lit`, GC.Sniper._PaintOneClickMark). Reads only.
function GC.Sniper._MarkStands(row, seconds)
  local lit = GC.Sniper._lit
  return lit ~= nil and lit.row == row and lit.warm == row.deal.prewarm and GetTime() - lit.at >= seconds
end

-- What BUY in the list does when GC.Sniper._OneClick allows: everything but the bid itself, inside
-- GC.PurchaseCall.Click (Core/PurchaseCall.lua), as planDialogPrimaryClick is for the window's Buy.
-- Before the bid only data is written -- the purchase's identity, the row's stage (the double-click
-- guard) -- and nothing on screen: the row says so after it (GC.Sniper._ShowRowBid).
-- Only under the lightning mark, standing for the very answer the bid is made on: the lot may have come
-- up since the player last looked (GC.Sniper._MarkStands).
function GC.Sniper._PlanRowBuy(row)
  local data = GC.Sniper._OneClick(row)
  if not data then return end
  if not GC.Sniper._MarkStands(row, row == GC.Sniper._boughtRow and LIM.NEXT_SETTLE_SECONDS or 0) then return end
  local deal, decision = row.deal, data.decision
  local candidate = decision.candidate
  row.quoteSnapshot = nil
  row.purchaseToken = (row.purchaseToken or 0) + 1
  local token = row.purchaseToken
  row.purchaseStage = "buying"
  row.decisionSnapshot = decision
  activeItemID[deal.itemID] = true
  deal.prewarm = nil
  local purchaseDeal = GC.Sniper._LotPurchaseDeal(row, deal, candidate)
  GC.Sniper._rowBid, GC.Sniper._boughtRow = row, row
  -- This bid's own quiet zone: with buys back to back and no window up, the clock of the first ran on
  -- until GC.Sniper._ReleaseQuietZone let go of a bid just made.
  GC.Sniper._quietSince = nil
  return "bid", candidate.auctionID, candidate.buyout, function()
    GC.Sniper._ShowRowBid(row, deal, data, purchaseDeal, token)
  end
end

-- After BUY in the list has bid: the row itself says it is being bought (setRowDeal), and no window
-- opens. The window came for the second a bid takes, moved the list under the player's pointer and
-- had to go before the next deal could be bought (owner, 2026-12-22). It opens when there is something
-- to say (GC.Sniper._RevealBid). Not when the client already answered inside the call and gave the
-- row back.
function GC.Sniper._ShowRowBid(row, deal, data, purchaseDeal, token)
  if row.purchaseStage ~= "buying" or row.purchaseToken ~= token then return end
  GC.Sniper._listBid = { row = row, token = token, deal = deal, data = data }
  -- A window left on "Gone", with no row of its own: the player has moved on from it.
  if dialog and dialog:IsShown() and not dialog.row then dialog.close() end
  GC.Sniper._RepaintRow(row)
  if frame then frame.status:SetText(GC.L["placing bid..."]) end
  scheduleBuyTimeout(row, purchaseDeal, token)
end

-- The bid BUY in the list has out with no window up, `row`'s alone when given, or nil.
function GC.Sniper._ListBid(row)
  local bid = GC.Sniper._listBid
  if not bid or (row and bid.row ~= row) then return nil end
  if bid.row.purchaseStage ~= "buying" or bid.row.purchaseToken ~= bid.token then return nil end
  return bid
end

-- The buy window for a bid made from the list (openDialog's `bidOn`), waiting on the answer as after
-- the window's own Buy: the auction house has answered with an error, or not at all. With the player on
-- another tab, or the GoldCap window hidden, there is nowhere to open it: the bid is let go of, as
-- leaving DEALS lets go of an open window's.
function GC.Sniper._RevealBid(row)
  local bid = GC.Sniper._ListBid(row)
  if not bid then return end
  if view ~= "deals" or not (frame and frame:IsVisible()) then
    abortRowPurchase(bid.row, GC.L["no answer from the auction house"])
    return
  end
  GC.Sniper._listBid = nil
  openDialog(bid.row, bid.deal, bid.data)
  dialog.primaryBtn:Disable()
  if refreshQtyRow then refreshQtyRow() end
  setDialogStatus(GC.L["placing bid..."])
  GC.Sniper._RepaintRow(bid.row)
end

-- The list's BUY button, first: on WoW: Forever it bids at once where GC.Sniper._OneClick allows,
-- the bid made by GC.PurchaseCall.Click inside this click. The DEALS key's press comes through here
-- too (GC.Sniper.StepKey). Whether it bid; when it did not, the press waits for the lot's answer
-- (GC.Sniper._RowBuyWaits) or opens the buy window (onBuyClick), as it always has, and as it does on
-- retail.
function GC.Sniper._RowBuyBid(row)
  GC.Sniper._rowBid = nil
  if GC.Sniper._oneClickRows then
    GC.PurchaseCall.Click(GC.Sniper._PlanRowBuy, row)
  end
  local bid = GC.Sniper._rowBid == row
  GC.Sniper._rowBid = nil
  -- The lot that comes under the pointer next is asked for (GC.Sniper._TickOneClick), the same
  -- item's next lot included, and at once: a player who is buying has the rows' time anew
  -- (GC.Sniper._RowsMayHold).
  if bid then
    GC.Sniper._warmItem, GC.Sniper._rowHold.last, GC.Sniper._rowHold.turn = nil, 0, 0
  end
  return bid
end

-- Whether a press on BUY in the list that did not bid waits in the row for the lot's answer instead of
-- opening the buy window. Never here: WoW: Forever's own is in UI/SniperFrame_Camelot.lua.
function GC.Sniper._RowBuyWaits() return false end

-- Whether the player can actually see `row` on the board. IsVisible alone says only that the row
-- and every parent up to the screen are shown -- and the board is a real ScrollFrame
-- (createFrame's UIPanelScrollFrameTemplate) over a row pool that is not virtualised: every
-- stamped row is shown, anchored at its slot down the scroll child (createRow), and one scrolled
-- out of view is clipped, not hidden, so it stays IsVisible. So the row's middle must also lie
-- inside the ScrollFrame's own edges. Both are read off the engine (Region:GetTop/GetBottom);
-- the rows are descendants of the ScrollFrame at the same scale, so the numbers compare
-- directly. Before its first layout a row has no edges yet, and that is a "not yet": the drain
-- asks again on the next render or tick.
--
-- Two sheets can lie over the list, and only one of them hides a row. The settings sheet
-- (UI/SettingsFrame.lua) covers the whole content area, every row entire, at every width, so
-- while it is up no row is on screen; the ticker picks the ring up once it closes. The check
-- drawer does not count: it pushes the list aside rather than lying over it (applyPanelInset). A field, not a local: this chunk sits near Lua's 200-local ceiling.
function GC.Sniper._RowOnScreen(row)
  if not row:IsVisible() then return false end
  if GC.SettingsUI and GC.SettingsUI.IsShown and GC.SettingsUI.IsShown() then return false end
  local scroll = frame and frame.scroll
  if not scroll then return false end
  local top, bottom = row:GetTop(), row:GetBottom()
  local viewTop, viewBottom = scroll:GetTop(), scroll:GetBottom()
  if not (top and bottom and viewTop and viewBottom) then return false end
  local middle = (top + bottom) / 2
  return middle <= viewTop and middle >= viewBottom
end

-- The buy window's main button, pressed by a key or the mouse wheel: the same call its own OnClick
-- makes, inside the same hardware event, so Check, Buy and Confirm each still take one press of
-- their own. A key reaches a button the mouse cannot (a dark one, or one on a window on its way
-- out), so the button is read first and nothing happens unless a click could land on it, and
-- only once it has shown what it says for half a second (LIM.STEP_SETTLE_SECONDS). Nothing
-- is disabled before the call: on WoW: Forever that refuses it (Core/PurchaseCall.lua). Answers
-- "primary" when it pressed, nil when it did not. A field, not a local: this chunk sits near Lua's
-- 200-local ceiling.
function GC.Sniper._PressPrimary()
  if not (frame and frame:IsVisible() and dialog and dialog:IsVisible()) then return nil end
  if dialog.slider and dialog.slider:Leaving() then return nil end
  local btn = dialog.primaryBtn
  if not (btn and btn:IsVisible() and btn:IsEnabled()) then return nil end
  -- Only a button that has shown what it says for LIM.STEP_SETTLE_SECONDS: since the window
  -- opened, since its word changed (setPrimaryLabel) and since it came back from dark (OnEnable).
  if GetTime() - (dialog.primarySince or 0) < LIM.STEP_SETTLE_SECONDS then return nil end
  -- A buy past the player's limits is bought with the mouse alone, Buy anyway and Confirm alike
  -- (GC.BuyOverLimit.KeyMayPress).
  local row = dialog.row
  local armed = row and (row.quoteSnapshot and row.quoteSnapshot.decision or row.decisionSnapshot)
  if GC.BuyOverLimit and not GC.BuyOverLimit.KeyMayPress(armed) then return nil end
  -- A number typed into the amount, which this press commits, keeps to the limits (qtyBox.onCommit).
  dialog.byKey = true
  onDialogPrimaryClick()
  dialog.byKey = nil
  return "primary"
end

-- The buy window has nothing left for the DEALS key to press (Discord 2026-12-11: a player buying
-- by key without looking at the screen kept pressing on a deal that was gone). Marked where the
-- window says so: "Gone" (showGoneState), a Check the market answered no (applyRequeryResult), and
-- a lot the gold or the per-buy limits refuse. The mark holds while the window still shows that
-- very answer: the same row, at the same stage, on the same decision, under the same word, so a
-- new Check or an arm lets it go without being told. Fields, not locals: this chunk sits near
-- Lua's 200-local ceiling.
-- The refusals a second Check may well not repeat: no live book read yet, a piece's market not
-- read lately, a deposit the auction house did not quote, no listings in the answer, a quote that
-- moved. A refusal headed by one of these is "not yet", and the key's press is still that Check.
GC.Sniper._CHECK_AGAIN = { live_verification_required = true, market_unread = true,
  deposit_missing = true, book_missing = true, requote_broke_safety = true }

-- Whether a Check's refusal is the market's answer, which the next Check would give again.
function GC.Sniper._AnswerStands(decision)
  local reasons = type(decision) == "table" and decision.reasons
  local headline = type(reasons) == "table" and reasons[1] or nil
  return headline ~= nil and not GC.Sniper._CHECK_AGAIN[headline]
end

function GC.Sniper._MarkDeadEnd(row)
  if not dialog then return end
  dialog.deadEnd = { row = row or false, stage = row and row.purchaseStage,
    snap = row and row.decisionSnapshot, word = dialog.primaryWord }
end

-- Whether the window is such a dead end for the key: marked as one, given up on its purchase
-- (GC.Sniper._DialogStuck, what Cancel is then the way out of), or holding a buy past the player's
-- limits, which only the mouse takes (GC.BuyOverLimit.KeyMayPress). Never with a purchase the
-- server is still answering.
function GC.Sniper._DeadEnd()
  if not (dialog and dialog:IsVisible()) then return false end
  if GC.Sniper._DialogStuck() then return true end
  if GC.Sniper._DialogBusy() then return false end
  local mark, row = dialog.deadEnd, dialog.row
  if mark and mark.row == (row or false) and mark.word == dialog.primaryWord
      and (not row or (row.purchaseStage == mark.stage and row.decisionSnapshot == mark.snap)) then
    return true
  end
  local armed = row and row.purchaseStage == "ready" and row.decisionSnapshot
  return (armed and GC.BuyOverLimit and not GC.BuyOverLimit.KeyMayPress(armed)) and true or false
end

-- The key's press on a dead end: the window closes as its Cancel (or Close) does, and a deal still
-- on the board hands the pick to the next deal the key could open, so the press after this opens
-- that one and not this one again. Worked out before the close, which may render the board
-- without the deal. Waits LIM.STEP_SETTLE_SECONDS from the button's word, as a press of it would.
-- Answers "close", or nil when it waits.
function GC.Sniper._LeaveDeadEnd()
  if dialog.slider and dialog.slider:Leaving() then return nil end
  if GetTime() - (dialog.primarySince or 0) < LIM.STEP_SETTLE_SECONDS then return nil end
  -- The keys take the board from the cursor, as MovePick does: a row the cursor rests on keeps its
  -- deal through every render, so the press after this would open the deal just left again.
  if hoveredRow then
    clearHover()
    refreshRows()
  end
  local left = dialog.row and dialog.row.deal
  if left then
    local list, at = GC.Sniper._DealRows(), nil
    for i, r in ipairs(list) do
      if GC.Sniper._RowKey(r.deal) == GC.Sniper._RowKey(left) then at = i end
    end
    for i = (at or #list) + 1, #list do
      if GC.Sniper._RowOpens(list[i]) then
        GC.Sniper._pick = { key = GC.Sniper._RowKey(list[i].deal), slot = at }
        GC.Sniper._pickCursor = GC.Util.CursorMark()
        break
      end
    end
  end
  GC.Sniper._CancelDialog()
  return "close"
end

-- The DEALS key's name at the right end of the buy window's main button ("F"), so a player who has
-- set the key sees that it presses this button, and one who has not is never shown a stray letter.
-- Written at every open (openDialog): a key set or cleared meanwhile shows on the next window. The
-- client's short form, as the action bars print their keys (GetBindingText's second argument).
function GC.Sniper._PaintKeyHint()
  local btn = dialog and dialog.primaryBtn
  if not (btn and GetBindingKey and GetBindingText) then return end
  local key = GetBindingKey("GOLDCAP_SNIPER_STEP")
  local text = key and GetBindingText(key, 1) or ""
  -- Not on a buy past the player's limits, which the key does not press (GC.BuyOverLimit.KeyMayPress).
  local row = dialog.row
  local armed = row and (row.quoteSnapshot and row.quoteSnapshot.decision or row.decisionSnapshot)
  if dialog.primaryWord == GC.L["Buy anyway"]
      or (GC.BuyOverLimit and not GC.BuyOverLimit.KeyMayPress(armed)) then
    text = ""
  end
  if text == "" then
    if btn.keyHint then btn.keyHint:Hide() end
    return
  end
  if not btn.keyHint then
    btn.keyHint = Theme.Num(btn, 10)
    btn.keyHint:SetPoint("RIGHT", btn, "RIGHT", -Theme.pad.m, 0)
    btn.keyHint:SetJustifyH("RIGHT")
    btn.keyHint:SetWordWrap(false)
  end
  btn.keyHint:SetText(text)
  btn.keyHint:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  btn.keyHint:Show()
end

-- Whether a click on `row` would open its buy window: the gate the row's own left click has (a
-- deal, not an Items board header or a Rare finds line; its button shown and enabled).
function GC.Sniper._RowOpens(row)
  local deal = row and row.deal
  return deal ~= nil and not deal.kind and row:IsShown() and row.buy ~= nil and row.buy:IsShown()
    and row.buy:IsEnabled()
end

-- ---------------------------------------------------------------------------
-- The DEALS pick: the deal the player has chosen with the keys (DEALS: next deal / previous deal),
-- framed the way a row under the cursor is (its wash and rail) and showing what the cursor would
-- show there: the item's own tooltip and the deal card under it. It is not the hover: the hover
-- pins its row against renders (hoveredRow, refreshRows), and a pick stays for as long as the
-- player reads down the board, through purchases and hides, so it must not hold any row still.
-- It is kept as the item and its place among the deals: every render draws it again on the row
-- now carrying that item, or, once the item has left the board (bought, hidden, gone), on the deal
-- that moved up into its place, with that deal's tooltip. The cursor coming onto a row hands
-- control back to the mouse (ClearPick). Fields, not locals: this chunk sits near Lua's 200-local
-- ceiling.
GC.Sniper._pick = nil      -- { key (GC.Sniper._RowKey), slot } or nil
GC.Sniper._pickRow = nil   -- the row the pick is drawn on
GC.Sniper._pickTip = nil   -- the row's name whose tooltip the pick last drew (deal tables are rebuilt)

-- The board's deals in order, as rows: shown, carrying a deal, not a header or a label line.
function GC.Sniper._DealRows()
  local list = {}
  for i = 1, #rows do
    local row = rows[i]
    if row:IsShown() and row.deal and not row.deal.kind then list[#list + 1] = row end
  end
  return list
end

-- The row the pick stands on, and its place in the list: the row carrying its item, else the deal
-- now in its place (the last one when the list got shorter); nil without a pick or a deal.
function GC.Sniper._PickedRow(list)
  local pick = GC.Sniper._pick
  if not pick then return nil end
  list = list or GC.Sniper._DealRows()
  if #list == 0 then return nil end
  for i, row in ipairs(list) do
    if GC.Sniper._RowKey(row.deal) == pick.key then return row, i end
  end
  local i = math.min(pick.slot, #list)
  return list[i], i
end

-- The deal the buy window is open on, lit under it wherever this render put it.
function GC.Sniper._PaintOpen()
  local deal = dialog and dialog.row and dialog.row.deal or nil -- let go as the window shuts
  local key, was, now = deal and not deal.kind and GC.Sniper._RowKey(deal) or nil, GC.Sniper._openRow, nil
  for i = 1, key and #rows or 0 do
    local row = rows[i]
    if row:IsShown() and row.deal and not row.deal.kind and GC.Sniper._RowKey(row.deal) == key then
      now = row
      break
    end
  end
  GC.Sniper._openRow = now
  if was and was ~= now then GC.Sniper._PaintLight(was) end
  if now then GC.Sniper._PaintLight(now) end
end

-- Draws the pick where it stands now: its row lit, and the tooltip when the
-- deal under it is not the one the tooltip last showed (`showTip` draws it regardless). Called
-- from every render (refreshRows) and from the keys. Hides nothing of the hover's.
function GC.Sniper._PaintPick(showTip)
  local row, i = GC.Sniper._PickedRow()
  local was = GC.Sniper._pickRow
  GC.Sniper._pickRow = row
  if was and was ~= row then GC.Sniper._PaintLight(was) end
  if not row then
    if GC.Sniper._pickTip then GameTooltip:Hide() end
    GC.Sniper._pickTip = nil
    return
  end
  GC.Sniper._pick.key, GC.Sniper._pick.slot = GC.Sniper._RowKey(row.deal), i
  GC.Sniper._PaintLight(row)
  -- While the buy window is up its own panel is what the player reads; the tooltip waits for it.
  if dialog and dialog:IsVisible() then return end
  if (showTip or GC.Sniper._pickTip ~= GC.Sniper._RowKey(row.deal)) and row.drawTooltip then
    GC.Sniper._pickTip = GC.Sniper._RowKey(row.deal)
    row.drawTooltip(row)
  end
end

-- The pick goes: its frame and the tooltip it drew. The cursor coming onto a row (its OnEnter),
-- the window hiding and another tab do this.
function GC.Sniper.ClearPick()
  if not GC.Sniper._pick then return end
  local was = GC.Sniper._pickRow
  if GC.Sniper._pickTip then GameTooltip:Hide() end
  GC.Sniper._pick, GC.Sniper._pickRow, GC.Sniper._pickTip = nil, nil, nil
  if was then GC.Sniper._PaintLight(was) end
  GC.Sniper._pickCursor = nil
end

-- Whether the keys still have the board: a pick, and the cursor where it was at the last key press
-- (GC.Util.CursorStill). A row's OnEnter and OnLeave then come from the board sliding under a
-- cursor at rest (_ScrollToRow), and the rows leave the pick and its tooltip alone.
function GC.Sniper._PickHoldsCursor()
  return GC.Sniper._pick ~= nil and GC.Util.CursorStill(GC.Sniper._pickCursor)
end

-- Scrolls the board just enough to show `row` whole (the rows hang from the scroll child, so its
-- top edge against the child's gives its place).
function GC.Sniper._ScrollToRow(row)
  local scroll = frame and frame.scroll
  if not (scroll and content and row) then return end
  local top, rowTop, rowBottom = content:GetTop(), row:GetTop(), row:GetBottom()
  if not (top and rowTop and rowBottom) then return end
  local offset, height = top - rowTop, rowTop - rowBottom
  local current, shown = scroll:GetVerticalScroll(), scroll:GetHeight()
  local target = current
  if offset < current then target = offset elseif offset + height > current + shown then target = offset + height - shown end
  target = math.max(0, math.min(target, scroll:GetVerticalScrollRange()))
  if target ~= current then scroll:SetVerticalScroll(target) end
end

-- Cancel on the buy window (its button's OnClick, and the DEALS keys that leave the window). A
-- commodity purchase session open server-side (Start called, Confirm not) is cancelled first:
-- CancelCommoditiesPurchase is safe to call from anywhere (unlike Start/Confirm/PlaceBid), and it
-- is only ever called from here, on the player's own click or key press. OnHide does the actual
-- local-state reset.
function GC.Sniper._CancelDialog()
  local row = dialog.row
  if row then
    local stage = row.purchaseStage
    if (stage == "buying" or stage == "confirm" or stage == "requote")
        and row.purchaseDeal and row.purchaseDeal.isCommodity then
      C_AuctionHouse.CancelCommoditiesPurchase()
      local pending = commodityPurchase
      if pending and pending.row == row then pending.cancelRequested = true end
    end
  end
  dialog.close()
end

-- The buy window's purchase has stopped waiting on the player: the window has said what went
-- wrong (an auction house error, or no answer in time) and left Cancel as the way out. `dialog.stuck`
-- is { row, token }, set where the window says so, and holds only for that attempt of that row.
-- The keys then do what Cancel does (Discord #bug-reports, 2026-11-30: a lot gone from the auction
-- house left the window on "The item was not found." and the Hide key did nothing; the mouse had
-- to click Cancel).
function GC.Sniper._MarkStuck(row, token)
  if dialog and dialog.row == row then dialog.stuck = { row = row, token = token } end
end

function GC.Sniper._DialogStuck()
  local s = dialog and dialog.stuck
  if not (s and dialog.row == s.row and s.row.purchaseToken == s.token) then return false end
  local cancel = dialog.cancelBtn
  return cancel ~= nil and cancel:IsEnabled() and true or false
end

-- Whether the buy window holds a purchase the server is answering: the keys leave it alone then,
-- as a click on another row does (onBuyClick), unless the window has stopped waiting (_DialogStuck).
function GC.Sniper._DialogBusy()
  local stage = dialog and dialog.row and dialog.row.purchaseStage
  return stage == "buying" or stage == "confirm" or stage == "requote" or stage == "confirming"
end

-- DEALS: next deal (delta 1) and previous deal (-1). The pick moves one deal down or up the board,
-- scrolling it into view and showing its tooltip. From no pick it starts where the player is: the
-- buy window's deal, the row under the cursor, else the top (next) or the bottom (previous). With
-- the buy window up and no purchase in it, the window closes: the key skips that deal. Answers the
-- picked row, or nil.
function GC.Sniper.MovePick(delta)
  if not (frame and frame:IsVisible()) or view ~= "deals" then return nil end
  local from
  if dialog and dialog:IsVisible() then
    if GC.Sniper._DialogBusy() and not GC.Sniper._DialogStuck() then return nil end
    from = dialog.row
    GC.Sniper._CancelDialog()
  end
  -- The keys take the board from the cursor: the row under it lets go of its wash, its hold and
  -- its tooltip, as if the cursor had left it, and the next move starts from it.
  local hovered = hoveredRow
  if hovered then
    clearHover()
    refreshRows()
  end
  local list = GC.Sniper._DealRows()
  if #list == 0 then return nil end
  local at = nil
  local picked, pickedAt = GC.Sniper._PickedRow(list)
  from = from or picked or hovered
  for i, row in ipairs(list) do
    if row == from then at = i end
  end
  if not at and picked then at = pickedAt end
  local i
  if at then
    i = math.max(1, math.min(#list, at + delta))
  else
    i = delta > 0 and 1 or #list
  end
  local row = list[i]
  GC.Sniper._pick = { key = GC.Sniper._RowKey(row.deal), slot = i }
  GC.Sniper._pickCursor = GC.Util.CursorMark()
  GC.Sniper._ScrollToRow(row)
  GC.Sniper._PaintPick(true)
  return row
end

-- DEALS: hide deal. Hides the deal the player is on from the board (the buy window's, else the
-- pick's, else the one under the cursor), as the buy window's own Hide does; it can be shown again
-- from the board's HIDDEN list. Never a purchase in flight, and never an item that is hidden
-- already (that would show it again). The pick stays in its place, so the next deal moves up into
-- it with its tooltip. Answers the itemID hidden, or nil.
function GC.Sniper.HideKey()
  if not (frame and frame:IsVisible()) or view ~= "deals" then return nil end
  local deal, at
  if dialog and dialog:IsVisible() then
    if GC.Sniper._DialogBusy() and not GC.Sniper._DialogStuck() then return nil end
    deal = dialog.row and dialog.row.deal or dialog.deal
  end
  local list = GC.Sniper._DealRows()
  if not deal then
    local row = GC.Sniper._PickedRow(list) or hoveredRow
    if row and GC.Sniper._ListBid(row) then return nil end
    deal = row and row.deal
  end
  if not (deal and deal.itemID and not deal.kind) then return nil end
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if cfg and cfg.hiddenItems and cfg.hiddenItems[deal.itemID] then return nil end
  for i, row in ipairs(list) do
    if GC.Sniper._RowKey(row.deal) == GC.Sniper._RowKey(deal) then at = i end
  end
  if dialog and dialog:IsVisible() then GC.Sniper._CancelDialog() end
  -- Kept on the place, so the render inside the hide draws the pick on the deal moving up.
  GC.Sniper._pick = { key = GC.Sniper._RowKey(deal), slot = at or (GC.Sniper._pick and GC.Sniper._pick.slot) or 1 }
  GC.Sniper._pickCursor = GC.Util.CursorMark()
  GC.Sniper._ToggleHidden(deal.itemID)
  return deal.itemID
end

-- The deal a press of the DEALS key is for with no buy window up: the pick (nothing when it cannot
-- open), else the row under the cursor, else the deal the key was last on, else the top deal the
-- player can see. The pick comes first because it is always the newer choice: the cursor entering a
-- row clears it (createRow's OnEnter), and the keys start it from that row. Not a deal the mouse wheel
-- passes over, while it buys (GC.Sniper._WheelPass), nor, but for the one under the cursor, a refused one
-- on its way out: a press there takes it off, and the next deal comes up under the cursor.
function GC.Sniper._StepTarget()
  if view ~= "deals" or not ahOpen or not (frame and frame:IsVisible()) then return nil end
  if GC.Sniper._pick then
    local row = GC.Sniper._PickedRow()
    return row and GC.Sniper._RowOpens(row) and row or nil
  end
  local under = GC.Sniper._PointerRow()
  if under and GC.Sniper._RowOpens(under) and GC.Sniper._RowOnScreen(under)
      and not GC.Sniper._WheelPasses(under) then return under end
  local key, top = GC.Sniper._keyAim and GC.Sniper._keyAim.key, nil
  for i = 1, #rows do
    local row = rows[i]
    if GC.Sniper._RowOpens(row) and GC.Sniper._RowOnScreen(row) and not GC.Sniper._WheelPasses(row)
        and not GC.Sniper._Leaving(row.deal) then
      if key == nil or GC.Sniper._RowKey(row.deal) == key then return row end
      top = top or row
    end
  end
  return top
end

-- The DEALS key (Bindings.xml's GOLDCAP_SNIPER_STEP, published on the window as
-- GoldCapSniperStep). With the buy window up, one press is its main button (_PressPrimary above).
-- With none up, it opens a deal (GC.Sniper._StepTarget) through the row's own click path and its gate
-- (_RowOpens), the pick scrolled into view. That press does nothing more: the next one is the
-- window's. Only with the auction house open: a window opened with nothing to check would only be in
-- the way. A buy window with nothing left for the key to press (GC.Sniper._DeadEnd) is closed by the
-- press instead, so the key never goes dead on a deal that is gone.
--
-- WoW: Forever: a press buys the deal at once where a click on its BUY would (GC.Sniper._OneClick),
-- once the lightning mark has stood on it for LIM.STEP_SETTLE_SECONDS: a wheel bound to the key must
-- not buy what nobody has read (LIM.STEP_SETTLE_SECONDS says what happened). Until then the press asks
-- for the lot, as a click does, and for LIM.PREWARM_TTL_SECONDS after it the deal the key is on has its
-- lot asked for by itself (GC.Sniper._AimRow): one press a deal down the list. While a bid is out a
-- press does nothing.
-- Answers "primary", "bid", "wait", "open", "close" or nil.
function GC.Sniper.StepKey()
  if not (frame and frame:IsVisible()) then return nil end
  if dialog and dialog:IsVisible() then
    -- A window with nothing left to press closes instead, and the next press opens the next deal.
    if GC.Sniper._DeadEnd() then return GC.Sniper._LeaveDeadEnd() end
    return GC.Sniper._PressPrimary()
  end
  if GC.Sniper._ListBid() then return nil end
  local target = GC.Sniper._StepTarget()
  if not target then return nil end
  if GC.Sniper._oneClickRows and GC.Sniper._OneClickOn() then
    GC.Sniper._keyAim = { key = GC.Sniper._RowKey(target.deal), at = GetTime() }
    if GC.Sniper._OneClick(target) then
      local seen = GC.Sniper._RowOnScreen(target)
      if seen and GC.Sniper._MarkStands(target, LIM.STEP_SETTLE_SECONDS) then
        return GC.Sniper._RowBuyBid(target) and "bid" or nil
      end
      -- A mark lit out of sight has not been read: its half second starts as it comes into view.
      if not seen then GC.Sniper._lit = nil end
      if GC.Sniper._pick then GC.Sniper._ScrollToRow(target) end
      GC.Sniper._PaintOneClickMark()
      return "wait"
    end
  end
  if GC.Sniper._pick then GC.Sniper._ScrollToRow(target) end
  if GC.Sniper._RowBuyWaits(target) then return "wait" end
  -- The pick's tooltip gives way to the window's own panel; the next render draws it again on
  -- whatever deal stands in the pick's place once the window has gone.
  if GC.Sniper._pickTip then GameTooltip:Hide() end
  GC.Sniper._pickTip = nil
  onBuyClick(target)
  return "open"
end

-- The mouse wheel over the buy window: each notch the client reports is one press of the main button, as
-- with the key. On WoW: Forever while WHEEL is lit; on retail, which has no such button, once the player has
-- turned it on in Settings (settings.sniper.wheelStep, off by default: a wheel turned over the window by
-- habit must not buy). A Forever player who had turned it on before the button came keeps it as it was.
-- The window takes the wheel only while this is on (openDialog at every open, _PaintWheel as WHEEL turns).
function GC.Sniper.WheelStepOn()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if not cfg then return false end
  if not GC.Sniper._oneClickRows then return cfg.wheelStep == true end
  return cfg.wheelBuy ~= false and (cfg.wheelStep == true or GC.Sniper._WheelBuys())
end

function GC.Sniper.WheelStep()
  if not GC.Sniper.WheelStepOn() then return nil end
  if GC.Sniper._oneClickRows and GC.Sniper._DeadEnd() then return GC.Sniper._WheelClose() end
  return GC.Sniper._PressPrimary()
end

-- WoW: Forever: a buy window with nothing left for the wheel to press (GC.Sniper._DeadEnd) is closed by
-- it once it has said so for LIM.STEP_SETTLE_SECONDS. The wheel is for buying one deal after another, and
-- a "Gone" sent the player to the window's buttons with the mouse (owner, 2026-12-27). Its deal leaves the
-- board if the market refused it, and the wheel passes it over (GC.Sniper._WheelPass).
function GC.Sniper._WheelClose()
  if dialog.slider and dialog.slider:Leaving() then return nil end
  if GetTime() - (dialog.primarySince or 0) < LIM.STEP_SETTLE_SECONDS then return nil end
  local deal = dialog.row and dialog.row.deal or dialog.deal
  GC.Sniper._CancelDialog()
  if deal then
    GC.Sniper._WheelPass(deal)
    GC.Sniper._LetRefusedGo(deal)
  end
  return "close"
end

-- A deal whose Check the player ran stays on the board with its refusal until they leave the pane
-- (stampVerdict's `manual`). Under the wheel it goes as one the background walk refused does.
function GC.Sniper._LetRefusedGo(deal)
  local key = GC.Sniper._RowKey(deal)
  local verdict = verdicts[key]
  local held = GC.BoardHold and GC.BoardHold.Of(key)
  if not (held or verdict and verdict.manual) then return end
  if held then GC.BoardHold.Drop(key) end
  if verdict then verdict.manual = nil end
  refreshRows()
end

-- The WHEEL button beside SCAN (WoW: Forever), there unless "Buy with the mouse wheel" is off in Settings.
-- Lit, a turn of the wheel anywhere on the DEALS tab is a press for the next deal; dark, the wheel
-- scrolls the list, everywhere (owner, 2026-12-27: the pointer had to be held on one small button).
-- TSM presses its Buyout with a macro on Ctrl and the wheel, which the auction house's own scrolling
-- takes first, so its players have to keep the pointer off the window.
-- `_wheelLit` is this visit's alone, never saved: a wheel left buying from another day would spend gold
-- on a player who only means to read the list.
function GC.Sniper._WheelOffered()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  return GC.Sniper._oneClickRows == true and cfg ~= nil and cfg.wheelBuy ~= false and GC.Sniper._OneClickOn()
    and ahOpen and view == "deals" and not (GC.Blackwater and GC.Blackwater.Active and GC.Blackwater.Active())
end

function GC.Sniper._WheelBuys()
  return GC.Sniper._wheelLit == true and GC.Sniper._WheelOffered()
end

function GC.Sniper._ToggleWheel()
  GC.Sniper._wheelLit = not GC.Sniper._wheelLit and GC.Sniper._WheelOffered() or nil
  GC.Sniper._wheelPassed, GC.Sniper._keyAim = nil, nil
  if GC.Sniper._wheelLit then
    GC.Sniper.ClearPick() -- the keys' pick would hold the wheel on one deal
    setStatus(GC.L["The wheel buys. Press the button to scroll again"], 6)
  end
  GC.Sniper._PaintWheel()
  if GC.Sniper._TickOneClick then GC.Sniper._TickOneClick() end
end

-- The deals the wheel passes over for a minute: a lot it may not take (the player's gold or limits), one
-- nobody answered for, one whose window it closed. The next one down is then its next press.
local PASS_SECONDS = 60
function GC.Sniper._WheelPass(deal)
  GC.Sniper._wheelPassed = GC.Sniper._wheelPassed or {}
  GC.Sniper._wheelPassed[GC.Sniper._RowKey(deal)] = GetTime() + PASS_SECONDS
end

function GC.Sniper._WheelPasses(row)
  local till = GC.Sniper._wheelPassed and GC.Sniper._wheelPassed[GC.Sniper._RowKey(row.deal)]
  return till ~= nil and GetTime() < till and GC.Sniper._WheelBuys()
end

-- What a turn of the wheel comes to when the lot of its deal cannot be bought at once: `why`,
-- GC.Sniper._OneClick's word. A lot gone or no longer a deal leaves the board, and the next deal takes its
-- place; one past the player's gold or limits says so on the status line and is passed over. The buy
-- window opens only for a purchase it has to make itself, which the wheel goes on with there: a
-- commodity's, or one at the player's own price. `waited`: the row has waited for the answer, and none came.
-- Answers "gone", "refused", "wait" or "open".
function GC.Sniper._WheelAnswered(row, why, waited)
  local deal = row.deal
  local data = deal.prewarm and deal.prewarm.data
  local decision = data and data.decision
  if why == "no lot" and decision and decision.needsGold then
    setStatus((GC.L["not enough gold on this character: you need %s"]):format(
      GC.Util.FormatGoldCeil(decision.needsGold)), 4)
    GC.Sniper._WheelPass(deal)
    return "refused"
  elseif why == "no lot" and not (decision and (decision.cap or decision.buyable)) then
    -- A row under the cursor is left as it stands by every render: let go, so the next deal takes it.
    local under = hoveredRow == row
    if under then clearHover() end
    GC.Sniper._LetRefusedGo(deal)
    stampVerdict(deal, data)
    if under and row.deal and row:IsShown() and row:IsMouseOver() then row:GetScript("OnEnter")(row) end
    -- Still there: a deal the player starred, or one waiting for its market to be read again.
    if row.deal and GC.Sniper._RowKey(row.deal) == GC.Sniper._RowKey(deal) then GC.Sniper._WheelPass(deal) end
    return "gone"
  elseif why == "gold" or why == "wallet" or why == "units" or why == "discount" then
    setStatus(GC.Sniper._RefusalText(GC.Sniper._LotArm(deal, data.decision, GetMoney())), 4)
    GC.Sniper._WheelPass(deal)
    return "refused"
  elseif why == "stale" or why == "left search" then
    return "wait" -- the next notch has it searched again (GC.Sniper._RowBuyWaits)
  elseif waited and (why == "unchecked" or why == "searched since") then
    setStatus(GC.L["no answer from the auction house"], 4)
    GC.Sniper._WheelPass(deal)
    return "refused"
  end
  onBuyClick(row)
  return "open"
end

-- One notch of the wheel over the DEALS tab. The WHEEL button dark: `delta` scrolls the list, three rows
-- a notch. Lit: a press for the deal the DEALS key would take (GC.Sniper._StepTarget), the one under the
-- pointer or else the first the player can see, framed in gold (GC.Sniper._PaintWheel). It buys only once
-- the lightning mark has stood on that deal for LIM.STEP_SETTLE_SECONDS, so one flick, forty notches of
-- it, never takes the deal that moves up in its place. A lot not checked yet is asked for in the row, and
-- no window opens to say it is gone (GC.Sniper._WheelAnswered): buttons to reach for with the mouse are
-- what the wheel is there to spare (owner, 2026-12-27).
-- Answers "scroll", "bid", "wait", "gone", "refused", "open", "close", "primary" or nil.
function GC.Sniper._BoardWheel(delta)
  if not GC.Sniper._WheelBuys() then
    GC.Sniper._ScrollBoard(delta)
    return "scroll"
  end
  if GC.SettingsUI and GC.SettingsUI.IsShown and GC.SettingsUI.IsShown() then return nil end
  if dialog and dialog:IsVisible() then return GC.Sniper.WheelStep() end
  if GC.Sniper._ListBid() then return nil end
  local row = GC.Sniper._StepTarget()
  if not row then
    -- Every deal in sight passed over: on down the list.
    if GC.Sniper._wheelPassed then GC.Sniper._ScrollBoard(-1) end
    return nil
  end
  -- Kept on this deal while the board is built again around it, as the DEALS key keeps its own.
  GC.Sniper._keyAim = { key = GC.Sniper._RowKey(row.deal), at = GetTime() }
  if GC.Sniper._OneClick(row) and GC.Sniper._MarkStands(row, LIM.STEP_SETTLE_SECONDS) then
    if not GC.Sniper._RowBuyBid(row) then return nil end
    -- Read by GC.Sniper.OnAuctionHouseError: refused as gone, this bid opens no window.
    if GC.Sniper._listBid then GC.Sniper._listBid.wheel = true end
    return "bid"
  end
  if GC.Sniper._RowBuyWaits(row, true) then return "wait" end
  -- Its lot can be bought: a notch does once the mark has stood.
  local data, why = GC.Sniper._OneClick(row)
  if data then
    GC.Sniper._PaintOneClickMark()
    return "wait"
  end
  return GC.Sniper._WheelAnswered(row, why)
end

function GC.Sniper._ScrollBoard(delta)
  local scroll = frame and frame.scroll
  if not scroll then return end
  local target = scroll:GetVerticalScroll() - delta * WIN.ROW_HEIGHT * 3
  scroll:SetVerticalScroll(math.max(0, math.min(target, scroll:GetVerticalScrollRange())))
end

-- The WHEEL button, whether the window takes the wheel outside its list, and the gold frame on the deal
-- the next turn is for. From the auction house ticker, the mark's own clock and the button's press.
function GC.Sniper._PaintWheel()
  local btn = frame and frame.wheelBtn
  if not btn then return end
  local offered, buys = GC.Sniper._WheelOffered(), GC.Sniper._WheelBuys()
  if offered ~= btn:IsShown() then
    if offered then btn:Show() else btn:Hide() end
    -- The divider, and the status line that runs up to it, make room for the button; so does the plaque.
    frame.toolbarDivider:SetPoint("RIGHT", offered and btn or frame.fullScanBtn, "LEFT", -Theme.pad.s, 0)
    frame._visitPlace = nil
    GC.Sniper._PlaceVisit()
  end
  if buys ~= (btn.buys == true) then
    btn.buys = buys
    btn:SetVariant(buys and "active" or "ghost")
    local tint = buys and Theme.color.gold or Theme.color.fg -- the glyph as its label
    if btn.leadIcon then btn.leadIcon:SetVertexColor(tint[1], tint[2], tint[3], 1) end
    frame:EnableMouseWheel(buys)
    if dialog and dialog.EnableMouseWheel then dialog:EnableMouseWheel(GC.Sniper.WheelStepOn()) end
  end
  local row = buys and not (dialog and dialog:IsVisible()) and GC.Sniper._AimRow() or nil
  local aim = frame.wheelAim
  if not row then
    aim:Hide()
  elseif not aim:IsShown() or aim.row ~= row then
    aim.row = row
    aim:ClearAllPoints()
    GC.Sniper._AroundRow(aim, row)
    aim:Show()
  end
end

-- The DEALS key's label in the Key Bindings list, in the player's language: called from Init once
-- the locale is active, as GC.SellUI_RefreshBindingName is for the posting queue's.
function GC.Sniper.RefreshBindingName()
  _G.BINDING_NAME_GOLDCAP_SNIPER_STEP = GC.L["DEALS: next step"]
  _G.BINDING_NAME_GOLDCAP_DEALS_NEXT = GC.L["DEALS: next deal"]
  _G.BINDING_NAME_GOLDCAP_DEALS_PREV = GC.L["DEALS: previous deal"]
  _G.BINDING_NAME_GOLDCAP_DEALS_HIDE = GC.L["DEALS: hide deal"]
end

-- Live price caps, addon task 6: drains pendingCapPings (see refreshRows()'s own comment).
-- pingNewHotDeals is reused verbatim -- the SAME flash + PlaySound(MAP_PING) + FlashClientIcon
-- a full-scan HOT deal gets, never a second PlaySound for this bell. When the player has opted
-- in (settings.sniper.capStopAndOpen), onBuyClick is reused verbatim too: it is the row's own
-- click-path function, and openDialog inside it already calls GC.Sniper.NotifyDialogOpened
-- (the stop) before showing the dialog (the open) -- the exact reaction a manual click on the
-- row would trigger. Neither call reaches a protected purchase function: those stay behind
-- onDialogPrimaryClick's own hardware click, untouched (spec/sniper_purchase_wiring_spec.lua).
--
-- Caps fixes 3e: nothing here is spent on a row the player cannot see. Each entry waits in
-- pendingCapPings (see its declaration) until the row carrying its deal is on screen
-- (GC.Sniper._RowOnScreen above) -- IsShown is true of a row on a hidden board, tab or window,
-- which is where the ring and the open used to go -- and until the item's bell floor has
-- passed. Only then is the lot announced (GC.Caps.Announce) and the floor stamped again.
--
-- The open is a second obligation on the same entry and waits on its own: for `allowOpen` (the
-- ticker's drain; a render's drain rings only, since a render also runs inside a closing
-- dialog's OnHide, and a window opened from there would open under the one closing), for a
-- player not busy on Blizzard's own panes, and for the screen to hold no other dialog -- then it
-- is retried on the next drain, which is how it follows the other dialog closing. An open
-- announces the lot too, bell or no bell, and so does the buy window already being on screen for
-- the item: that ping is settled on the spot.
drainCapPings = function(allowOpen)
  local pings = pendingCapPings
  pendingCapPings = {}
  local now = GetTime()
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  local stopAndOpen = (cfg and cfg.capStopAndOpen) and true or false
  local busy = GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy
    and GC.AuctionHouseTab.PlayerIsBusy() or false
  local ring, openRow = {}, nil
  for _, ping in ipairs(pings) do
    -- The board's current row for this opportunity, or nil: expired, or the row has left.
    local deal = (now - ping.at) <= LIM.CAP_PING_WAIT_SECONDS and GC.Sniper._BoardCapRow(ping.deal) or nil
    -- Round 3: the buy window is on screen for this very item and owns its live state -- armed or
    -- re-checking, the item pinned in activeItemID -- so the player is already looking at what
    -- this ping is about. The ping -- queued by that window's own Check when it saw a better price
    -- or a cheaper lot, or still pending from before the player opened the window by hand -- is
    -- settled here: announced, with no bell and no open, and it leaves the queue. Left queued, it
    -- rang the moment the player cancelled, and the next tick reopened the window on what they had
    -- just declined.
    --
    -- Round 4: only while pinned. A window that has let go of the item -- a Check that came back
    -- not buyable (armCheck releases the pin), or the "listing gone" notice left up with no row
    -- (showGoneState) -- shows nothing a background drill finds afterwards: the lot it found is
    -- on the board, not in that window. That ping takes the ordinary road, a bell where it lands
    -- and an open once the window is out of the way -- which is exactly when stop-and-open
    -- matters: the window it opened found its lot sniped, and a repost lands a minute later.
    if deal and activeItemID[deal.itemID] and dialog and dialog:IsShown() and dialog.deal
        and dialog.deal.itemID == deal.itemID then
      GC.Caps.Announce(deal)
      deal = nil
    end
    local row
    if deal then
      ping.deal = deal
      for i = 1, #rows do
        if rows[i].deal == deal and GC.Sniper._RowOnScreen(rows[i]) then row = rows[i]; break end
      end
    end
    -- Final review I6: the cap bell is floored per item exactly like the verdict bell is
    -- (stampVerdict's own GC.Sniper._rangAt / LIM.RING_FLOOR_SECONDS, and its comment for why
    -- this is per item and not a global mute). A capped commodity whose book churns under the
    -- cap re-announces on every improvement, and every one of those SHOWS -- but a bell every
    -- few seconds stops carrying information. Caps fixes 3e, round 1: a ring the floor holds back
    -- is HELD, unannounced, and plays once the floor has passed -- never spent in silence. The
    -- floor is not only this bell's (stampVerdict stamps it for an ordinary verdict too), so a
    -- silent spend lost the cap row's only ring to a bell rung for something else.
    local rang = row and GC.Sniper._rangAt[deal.itemID]
    if row and not ping.rung and not (rang and (now - rang) < LIM.RING_FLOOR_SECONDS) then
      ping.rung = true
      if GC.Caps.Announce(deal) then
        GC.Sniper._rangAt[deal.itemID] = now
        ring[#ring + 1] = deal
        if GC.Sniper._hot then GC.Sniper._hot:Mark(deal.itemID) end
      end
    end
    -- Final review I5: never out of the player's hands. onBuyClick refuses to replace a dialog
    -- whose row has a purchase call in flight, but a dialog merely "ready" or "requerying" it
    -- aborts and replaces -- fine for a click the player made, wrong for a background poll: a
    -- cap hit landing while they were reading a Check swapped the window under their cursor,
    -- and the next click went to a row they had not chosen. Any dialog on screen for a
    -- DIFFERENT row -- or for none, a listing that has gone -- owns the screen; this waits.
    -- One window per drain: a pass that finds three cap rows at once must not open three
    -- dialogs in a row, each replacing the last before it can be read.
    -- Final review m8: and not while this item's own floor between opens holds
    -- (GC.Sniper._HoldCapOpen: the ring floor after an open, longer after a cancel).
    if row and allowOpen and stopAndOpen and not ping.opened and not openRow and not busy
        and not (dialog and dialog:IsShown() and dialog.row ~= row)
        and (GC.Sniper._capOpenHold[deal.itemID] or 0) <= now then
      ping.opened = true
      openRow = row
      GC.Sniper._HoldCapOpen(deal, LIM.RING_FLOOR_SECONDS)
      -- Round 2: the open IS the announcement. A ring the floor was holding back is settled here,
      -- silently -- the window in front of the player says more than a bell would. Left news, the
      -- lot was queued again by every re-decision of it (the watch loop, the dialog's own Check)
      -- as a fresh entry that had never opened, and the next tick reopened the window the player
      -- had just cancelled -- until the floor passed and a late bell rang over it.
      if not ping.rung then
        ping.rung = true
        GC.Caps.Announce(deal)
      end
    end
    if deal and (not ping.rung or (stopAndOpen and not ping.opened)) then
      pendingCapPings[#pendingCapPings + 1] = ping
    end
  end
  pingNewHotDeals(ring)
  -- Last, once the queue is whole again: opening renders, and that render drains the queue too.
  -- Marked as this drain's open for openDialog (final review m3): its first arm waits.
  if openRow then
    GC.Sniper._capOpening = true
    local ok, err = pcall(onBuyClick, openRow)
    GC.Sniper._capOpening = nil
    if not ok then error(err, 0) end
  end
end

-- The Auction House ticker's half of the drain: rings for rows that came on screen without a
-- render (the window shown, the tab switched back), and every open. A field, not a local: this
-- chunk sits near Lua's 200-local ceiling.
function GC.Sniper._TickCapPings()
  if #pendingCapPings > 0 then drainCapPings(true) end
end

-- Final review m8: itemID -> GetTime() before which stop-and-open does not open that item again.
-- Pushed out, never pulled in, by an open (LIM.RING_FLOOR_SECONDS) and by the player cancelling
-- the window of a YOUR PRICE row (LIM.CAP_REOPEN_AFTER_CANCEL_SECONDS, the dialog's OnHide).
-- Emptied when the auction house closes.
GC.Sniper._capOpenHold = {}
function GC.Sniper._HoldCapOpen(deal, seconds)
  if not (deal and deal.cap and deal.itemID) then return end
  local untilAt = GetTime() + seconds
  if (GC.Sniper._capOpenHold[deal.itemID] or 0) < untilAt then
    GC.Sniper._capOpenHold[deal.itemID] = untilAt
  end
end

-- Cancels/resets non-confirmed work and clears tracking tables on AH close. A confirmed
-- commodity purchase becomes a retained tombstone instead: its exact quote may still receive
-- a late success and must not be silently lost.
local function resetAllPurchases()
  -- This bookkeeping also protects late server events after the visible AH has gone away, so
  -- it deliberately runs even in a headless/hidden UI state.
  local confirmed = commodityPurchase
  if confirmed and confirmed.confirmed then
    commodityPurchase = nil
    commodityDraining = confirmed
    confirmed.acrossClose = true -- what settleDetachedConfirmed tells the player it settled after
  end
  for i = 1, #rows do
    local row = rows[i]
    row.purchaseStage = nil
    row.purchaseDeal = nil
  end
  for k in pairs(pendingAuction) do pendingAuction[k] = nil end
  for k in pairs(activeItemID) do activeItemID[k] = nil end
  for k in pairs(awaitingRequery) do awaitingRequery[k] = nil end
  for k in pairs(awaitingKeyInfo) do awaitingKeyInfo[k] = nil end
  for k in pairs(pendingRequerySend) do pendingRequerySend[k] = nil end
  for k in pairs(requeryDraining) do requeryDraining[k] = nil end
  for k in pairs(GC.Sniper._drainWaitRequery) do GC.Sniper._drainWaitRequery[k] = nil end
  GC.Sniper._pausedLiveRequery = nil -- AH close must never revive a prior Live session
  GC.Sniper._lastOwed = nil -- the ticker that watched it stops with the session (_TickOwedHold)
  -- Task 8: an AH close mid-pre-warm must release the "one in flight globally" slot too --
  -- otherwise a leftover prewarm attempt could block every hover pre-warm for the rest of the
  -- session (its own C_Timer.After fallback would eventually clear it, but there is no reason
  -- to wait LIM.REQUERY_TIMEOUT_SECONDS out when the AH session it belonged to just ended anyway).
  prewarmAttempt = nil
  if not (commodityDraining and commodityDraining.confirmed) then
    commodityPurchase = nil
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("sniper") end
    -- The slot is given back here with the session; the drain that held it (final money review
    -- I1) is over, and its timer must not later free a slot a drain of the next visit holds.
    if commodityDraining then commodityDraining.holdsSlot = nil end
    commodityDraining = nil
  end
  -- T6: a programmatic Hide() (this runs on AH close) doesn't reliably fire the row's own
  -- OnLeave, so clear the hover pin here too -- otherwise it could sit pinned to a hidden
  -- row across the next Auction House session. clearHover() (fix round 1, IMPORTANT-2): a
  -- bare `hoveredRow = nil` released the pin but left the row's highlight/rail textures
  -- painted -- nothing else ever hides `row.highlight` (setRowDeal only touches `rail`), so a
  -- row left hovered when the AH closes kept a permanent gold wash until hovered and left
  -- again. The keys' pick goes with it, for the same reason.
  clearHover()
  GC.Sniper.ClearPick()
  -- BUY in the list's own (WoW: Forever): a bid out, a press waiting, the key's deal, the lot bought last.
  GC.Sniper._listBid, GC.Sniper._rowWait, GC.Sniper._keyAim, GC.Sniper._boughtLot = nil, nil, nil, nil
  GC.Sniper._boughtRow = nil
  if dialog then
    dialog.row = nil
    requoteArmToken = requoteArmToken + 1 -- invalidate any countdown still in flight
    hideRequoteBanner()
    dialog:Hide()
  end
end

-- ---------------------------------------------------------------------------
-- Row widgets (Sniper v3): built entirely from COLUMNS + anchorColumns (see above) instead of
-- the old per-field chain of independent fixed offsets -- one loop positions every fixed
-- column, and the flex "item" cell (icon + name, built directly rather than via a themed
-- factory) soaks up whatever width is left between the icon and the first fixed column.
--
-- Build (buildRowCell) and layout (layoutRow) are split so a responsive column-drop change
-- (applyColumnVisibility, above createRow's forward declaration) can re-run JUST the layout
-- pass -- re-anchoring/showing/hiding the SAME widgets -- on every existing pooled row without
-- rebuilding anything.
-- ---------------------------------------------------------------------------
local function buildRowCell(row, col)
  if col.key == "tier" then
    local chip = Theme.TierMark(row)
    row.tierChip = chip
    return chip
  elseif col.key == "buy" then
    local btn = Theme.Button(row, "primary", "badge")
    btn:SetHeight(22)
    -- Task 2 restyle: uppercase display only -- setRowDeal's "Buy"/"Check"/verdict.status
    -- ("AVOID") calls below are untouched, and row.buy.label still reads back the exact string.
    btn:SetUppercase(true)
    btn:SetLabel(GC.L["Check"])
    btn:SetScript("OnClick", function()
      GC.Sniper._keyAim = nil -- the mouse has the list again (GC.Sniper._AimRow)
      if not GC.Sniper._RowBuyBid(row) and not GC.Sniper._RowBuyWaits(row) then onBuyClick(row) end
    end)
    row.buy = btn
    return btn
  else
    local fs = Theme.Num(row, col.size, col.bold)
    fs:SetWordWrap((col.lines or 1) > 1)
    fs:SetMaxLines(col.lines or 1)
    row[NUM_FIELD[col.key]] = fs
    return fs
  end
end

layoutRow = function(row)
  local flexAnchor = anchorColumns(row, hiddenColumns, function(col) return row.cells[col.key] end)
  -- anchorColumns shows every fixed cell unconditionally; a watching row (pin placeholder) has
  -- no action to take, so hide the Buy button back down after the fact. Nor has an Items board
  -- section header, an empty section's line or a Rare finds row (GC.Sniper._PaintBoardEntry).
  if row.deal and (row.deal.pinPlaceholder or row.deal.kind) then row.buy:Hide() end
  -- nameText is the one flexible widget, anchored on BOTH sides (icon's RIGHT, the first
  -- VISIBLE fixed column's LEFT via flexAnchor) so it soaks up whatever space is left over --
  -- this can never again drift out of sync with where the Buy button actually sits, since
  -- every visible fixed column between them is one link in the same anchorColumns chain, and
  -- a dropped optional column just isn't a link in that chain at all.
  row.nameText:ClearAllPoints()
  row.nameText:SetPoint("LEFT", row.icon, "RIGHT", Theme.pad.xs + (row.nameInset or 0), 0)
  row.nameText:SetPoint("RIGHT", flexAnchor.frame, flexAnchor.point, -Theme.pad.s, 0)
end

-- A row's fills and its gold edge stand a little past its cells, so that the edge runs round the icon
-- and BUY and not across them (WIN.ROW_EDGE is the room the list keeps for it).
function GC.Sniper._AroundRow(region, row)
  region:SetPoint("TOPLEFT", row, "TOPLEFT", 1 - WIN.ROW_EDGE, -1)
  region:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", WIN.ROW_EDGE - 1, 1)
end

createRow = function(parent, index)
  local row = CreateFrame("Frame", nil, parent)
  -- Under the row before it, not at index * WIN.ROW_HEIGHT: a row grows to hold a name that
  -- wraps (GC.Sniper._FitRowHeights), and the rows below move down with it.
  local above = rows[index - 1]
  if above then
    row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
    row:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
  else
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", WIN.ROW_EDGE, 0)
    row:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -WIN.ROW_EDGE, 0)
  end
  row:SetHeight(WIN.ROW_HEIGHT)

  -- E.1 zebra + hover: full-width BACKGROUND textures, drawn behind every other row widget
  -- (including the Buy button) regardless of creation order -- BACKGROUND always renders
  -- under ARTWORK. The zebra fill alternates by POOL index, not by the deal's position in
  -- the current sorted view, so it stays visually stable across a resort/rescan instead of
  -- flickering as rows are reassigned to different deals.
  -- Rounded fills inset 1px top/bottom (2px total), and past the row's cells on both sides
  -- (GC.Sniper._AroundRow). The fill is 30px tall after the insets (32px row height minus 2px), so
  -- margin 12 <= 15 = half of 30, satisfying the constraint.
  local zc = Theme.color.zebra
  local zebra = row:CreateTexture(nil, "BACKGROUND")
  Theme.SetShape(zebra, "control")
  zebra:SetVertexColor(zc[1], zc[2], zc[3], (index % 2 == 1) and zc[4] or 0)
  GC.Sniper._AroundRow(zebra, row)
  row.zebra = zebra

  -- Persistent full-row wash for a pinned (watched) row, so tracking an item reads at a
  -- glance instead of hanging on a 2px rail alone. Sublevel 1 (above the zebra fill), created
  -- BEFORE the hover highlight at the same sublevel so the hover wash still draws on top of
  -- it -- same-sublevel textures stack in creation order (the HOT flash texture below is
  -- created after both and so draws topmost of the three). Shown/hidden by setRowDeal off the
  -- pin state; the watch color at low alpha, matching the rail it accompanies.
  local pc = Theme.color.watch
  local pinBg = row:CreateTexture(nil, "BACKGROUND", nil, 1)
  Theme.SetShape(pinBg, "control")
  pinBg:SetVertexColor(pc[1], pc[2], pc[3], 0.09)
  GC.Sniper._AroundRow(pinBg, row)
  pinBg:Hide()
  row.pinBg = pinBg

  local hc = Theme.color.hover
  local highlight = row:CreateTexture(nil, "BACKGROUND", nil, 1) -- sublevel 1: above zebra, still under ARTWORK
  Theme.SetShape(highlight, "control")
  highlight:SetVertexColor(hc[1], hc[2], hc[3], 0.09)
  GC.Sniper._AroundRow(highlight, row)
  highlight:Hide()
  row.highlight = highlight
  row.ring = Theme.ShapeTexture(row, "BORDER", "control", { hc[1], hc[2], hc[3], 0.55 }, true)
  GC.Sniper._AroundRow(row.ring, row)
  row.ring:Hide()

  -- The new-HOT-deal ping fades its OWN texture. It used to animate row.highlight's alpha,
  -- which left the hover wash inheriting whatever alpha the animation last wrote.
  local flash = row:CreateTexture(nil, "BACKGROUND", nil, 1)
  Theme.SetShape(flash, "control")
  flash:SetVertexColor(hc[1], hc[2], hc[3], 0.35)
  GC.Sniper._AroundRow(flash, row)
  flash:Hide()
  row.flash = flash

  -- Sniper v3 §3 ping: 1.5s alpha fade-out flash for a newly-surfaced HOT deal (see
  -- pingNewHotDeals/flashRow above advanceBrowseScan). Built once per pooled row rather than
  -- per-flash -- an AnimationGroup is a real object with nontrivial construction cost, and
  -- rows are reused across scans/passes via the same pool. It targets its OWN dedicated
  -- texture (`flash`, above) rather than `highlight` -- the highlight is shown/hidden purely
  -- by OnEnter/OnLeave (see below) and must never inherit whatever alpha an in-flight
  -- animation last wrote. OnFinished hides `flash` and resets its alpha back to 1 so a later
  -- flash isn't dimmed.
  --
  -- (fix round 1, "insurance from cannot-verify") The group is built on the ROW frame
  -- (`row:CreateAnimationGroup()`), not `flash:CreateAnimationGroup()` -- Frame is
  -- unambiguously a supported AnimationGroup owner; Texture's support for the same call
  -- wasn't independently verified against the live client, so this avoids betting createRow
  -- (which every pooled row, and therefore refreshRows() itself, depends on) on a Region-API
  -- gap. SetTarget points the specific Alpha animation at `flash` instead.
  local flashAnim = row:CreateAnimationGroup()
  local flashAlpha = flashAnim:CreateAnimation("Alpha")
  flashAlpha:SetTarget(flash)
  flashAlpha:SetFromAlpha(1)
  flashAlpha:SetToAlpha(0)
  flashAlpha:SetDuration(1.5)
  flashAlpha:SetSmoothing("OUT")
  flashAnim:SetScript("OnFinished", function()
    flash:Hide()
    flash:SetAlpha(1)
  end)
  row.flashAnim = flashAnim

  -- A watched row's 3px left rail (setRowDeal). Inset 6px top/bottom (kit value) so it reads as a
  -- short accent mark rather than a bar spanning the full row edge to edge.
  local rail = row:CreateTexture(nil, "BACKGROUND", nil, 2)
  rail:SetPoint("TOPLEFT", 1 - WIN.ROW_EDGE, -6)
  rail:SetPoint("BOTTOMLEFT", 1 - WIN.ROW_EDGE, 6)
  rail:SetWidth(3)
  rail:SetColorTexture(Theme.color.watch[1], Theme.color.watch[2], Theme.color.watch[3])
  rail:Hide()
  row.rail = rail

  local icon = row:CreateTexture(nil, "ARTWORK")
  icon:SetSize(WIN.ICON_SIZE, WIN.ICON_SIZE)
  icon:SetPoint("LEFT")
  row.icon = icon

  -- Wraps, never cut with "…": the row grows to hold it (GC.Sniper._FitRowHeights).
  local nameText = Theme.Label(row, 12)
  nameText:SetWordWrap(true)
  nameText:SetJustifyH("LEFT")
  row.nameText = nameText
  row.newTag = GC.Sniper._NewTag(row)

  row.cells = {}
  for _, col in ipairs(COLUMNS) do
    if not col.flex then
      row.cells[col.key] = buildRowCell(row, col)
    end
  end
  layoutRow(row)

  -- A + E.1: hover tooltip and highlight/rail on the row ITSELF, not an overlay on top of the
  -- Buy button -- a Frame's OnEnter/OnLeave don't consume mouse events, so the button (a
  -- separate child widget) keeps handling its own clicks exactly as before. row.deal is nil
  -- for an empty/hidden pooled row (refreshRows clears it before Hide()), so there is nothing
  -- to show a tooltip for even if a stray event ever reached a hidden frame.
  --
  -- T6: OnEnter also claims `hoveredRow` (see its declaration above) so refreshRows() pins
  -- this row's content for as long as the mouse stays over it -- streaming can call
  -- refreshRows() many times a second while a scan pages, and without this a merge could
  -- swap the deal under the cursor between the mouse landing and a click resolving. OnLeave
  -- releases the pin and immediately calls refreshRows() to catch up on anything it missed
  -- while frozen -- otherwise a stale row could sit there until the next unrelated refresh.
  --
  -- Task 8: OnEnter is also the hover pre-warm trigger (maybeStartPrewarm no-ops instantly
  -- unless self.deal is `.stale`, idle, and the throttle system is ready) -- deliberately NOT
  -- undone on OnLeave, unlike the hover pin above: leaving the row mid-query doesn't cancel
  -- anything, the result is still cached on the deal for whichever row/dialog eventually reads
  -- it.
  row:EnableMouse(true)
  -- The item cell's room follows the row's width; a cap row's group is re-decided with it, and a
  -- new width can wrap the cell differently, so the rows are fitted again (not on a height change:
  -- that is the fit itself).
  row:SetScript("OnSizeChanged", function(self, width)
    GC.Sniper._FitRowName(self)
    if width ~= self._sizedWidth then
      self._sizedWidth = width
      GC.Sniper._QueueRowFit()
    end
  end)
  -- The row's tooltip: drawn on enter, and again when the compare key goes down or up under the
  -- cursor (GC.Sniper._ShowItemTooltip), so it reads the row and does nothing else.
  local function drawRowTooltip(self)
    if not self.deal or (self.deal.kind and self.deal.kind ~= "rare") then return end
    if self.deal.kind == "rare" then return GC.Sniper._RareTooltip(self, drawRowTooltip) end
    -- Outside the window, never over it -- a row's own item tooltip used to cover the board
    -- it is describing (Theme.ItemTooltipOutside; see its own comment for the geometry).
    GC.Sniper._ShowItemTooltip(self, self.deal.itemID, drawRowTooltip, select(2, GC.Sniper._DealVersion(self.deal)))
    -- The item's own lines and nothing else: what GoldCap says about the deal -- the live check,
    -- the profit, the buy limit, a cap's or a group's note, an Items board flip's facts -- is the
    -- card docked under it (UI/DealCard.lua, built by GC.Sniper._CardModel). Mixed into the item's
    -- own lines and other addons', it read as clutter (owner, 2026-11-21).
    GameTooltip:Show()
    if not (GC.DealCardUI and GC.DealCard) then return end
    GC.DealCardUI.Show(self, GC.Sniper._CardModel(self.deal, verdictFor(self.deal), isPinned(self.deal.itemID)), frame)
  end
  -- The keys' pick (GC.Sniper._PaintPick) draws the same tooltip the cursor does.
  row.drawTooltip = drawRowTooltip
  row:SetScript("OnEnter", function(self)
    -- A section header or an empty section's line is a label, not a row to point at: no wash,
    -- no hold, no tooltip.
    if self.deal and self.deal.kind and self.deal.kind ~= "rare" then return end
    -- The board sliding under a cursor at rest is the keys' doing, not the player pointing.
    if GC.Sniper._PickHoldsCursor() then return end
    -- The cursor on a row takes over from the keys: their pick and its tooltip go.
    GC.Sniper.ClearPick()
    hoveredRow = self
    GC.Sniper._PaintLight(self)
    -- GoldCap's own price block under the item's tooltip stands aside for every row: a deal row's
    -- card carries its lines (GC.Sniper._CardModel), and a Rare finds row has no price
    -- (GC.Sniper._RareTooltip). Set on every enter: the row is pooled.
    self.goldcapOwnLines = self.deal and true or nil
    if not self.deal then return end
    GC.Sniper._BeginInspect(self)
    if self.deal.kind ~= "rare" then GC.Sniper._HoverPrewarm(self) end
    drawRowTooltip(self)
  end)
  row:SetScript("OnLeave", function(self)
    GC.Sniper._EndInspect(self)
    self.leftPressed = nil
    -- Under a cursor at rest the keys have the board (OnEnter above): the pick's wash and tooltip
    -- stay, whichever row the board slid out from under the cursor.
    if GC.Sniper._PickHoldsCursor() then return end
    if hoveredRow == self then
      clearHover()
      refreshRows()
    else
      GC.Sniper._PaintLight(self)
    end
    -- A left press that started on this row and then dragged off it (cursor left before the
    -- button came back up) must not act when it eventually lifts somewhere else -- see
    -- OnMouseUp below.
    self.leftPressed = nil
    GameTooltip:Hide()
  end)

  -- Right-click pins. Left-click acts on the whole row. Both mouse-down and mouse-up are
  -- wired, not RegisterForClicks: `row` is a plain Frame, so it has no RegisterForClicks at
  -- all (that is a Button method -- the guarded call that used to sit here was a no-op
  -- dressed up as intent). The first attempt used OnMouseUp alone and did not fire from a
  -- trackpad two-finger tap; OnMouseDown alone is the same single-phase bet in the other
  -- direction, so GC.Sniper._RowPinEvent listens to both and latches so one physical
  -- right-click press toggles exactly once -- see its own comment.
  --
  -- Firing the PIN on the press is fine HERE and only here: pinning is a reversible view
  -- preference, not a purchase. Nothing on THIS path (the pin dispatch) reaches a protected
  -- call -- _RowPinEvent is a plain settings-list mutation.
  --
  -- The left-click ACTION is different: it runs the exact same onBuyClick as row.buy's own
  -- OnClick (buildRowCell, above), on release, gated by `leftPressed` -- armed only by a down
  -- that landed on this row and cleared by OnLeave, so a press that drags off the row before
  -- releasing is not this row's click, and a right-click or a disabled/hidden Buy button never
  -- fires it. This mirrors ordinary button-click semantics rather than adding a new one: it
  -- does not reach a protected call directly, and everything downstream of onBuyClick (Check,
  -- the dialog, the eventual purchase) still runs its own live re-verification and still needs
  -- its own separate hardware click to arm a purchase.
  row:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then self.leftPressed = true end
    GC.Sniper._RowPinEvent(self, "down", button)
  end)
  row:SetScript("OnMouseUp", function(self, button)
    -- A left click anywhere on the row is the row's action (the same handler as row.buy);
    -- the button itself sits above the row and keeps its own click. Disabled = no action. A
    -- ctrl- or shift-click is the item's own (try it on, link it), never the row's action.
    if button == "LeftButton" and self.leftPressed then
      self.leftPressed = nil
      if not GC.Sniper._RowItemClick(self) and self.buy and self.buy:IsShown() and self.buy:IsEnabled() then
        onBuyClick(self)
      end
    end
    GC.Sniper._RowPinEvent(self, "up", button)
  end)

  row:Hide()
  return row
end

-- Simple single-line tooltip wired to OnEnter/OnLeave; shared by every control below that
-- just needs a plain hover explanation (no title/body split, no dynamic content).
-- I4: HookScript, not SetScript -- `widget` here is a Theme.Button (fullScanBtn/toggleBtn),
-- which already owns its own OnEnter/OnLeave for the hover-brighten (see Theme.lua's
-- T.Button). SetScript would silently REPLACE that handler and kill the hover-brighten
-- effect; HookScript runs this in addition to it.
local function setPlainTooltip(widget, text)
  widget:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(GC.Util.ClientText(text), 1, 1, 1, 1, true)
    GameTooltip:Show()
  end)
  widget:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- E.3/E.4: validates a saved window table before ever handing it to SetPoint/SetHeight/
-- SetWidth -- corrupted or hand-edited SavedVariables must never be trusted at face value.
local function isValidSavedWindow(win)
  return type(win) == "table" and type(win.point) == "string"
    and type(win.x) == "number" and type(win.y) == "number"
end

-- A saved position is only meaningful on the screen it was saved on, and nothing has ever
-- checked it: a resolution change, a UI-scale change, an eyefinity setup unplugged, or a
-- hand-edited SavedVariables can put the remembered offsets anywhere. The window then opens
-- off-screen, and an off-screen window cannot be dragged back -- the title bar you would drag
-- it by is off-screen with it, which is the whole bug. Offsets are measured from UIParent, so
-- half of the matching UIParent dimension keeps the anchor within the middle half of the
-- screen whichever corner it is anchored to: some of the window, including its title bar, is
-- always reachable. (`/goldcap reset`, and Settings' RESET WINDOW, are the way out if it ever
-- lands somewhere unhelpful anyway.)
local function clampWindowOffset(value, screen)
  if type(value) ~= "number" or type(screen) ~= "number" or screen <= 0 then return value end
  local limit = screen / 2
  if value < -limit then return -limit end
  if value > limit then return limit end
  return value
end

local function clampWindowHeight(h)
  if h < WIN.RESIZE_MIN_HEIGHT then return WIN.RESIZE_MIN_HEIGHT end
  if h > WIN.RESIZE_MAX_HEIGHT then return WIN.RESIZE_MAX_HEIGHT end
  return h
end

-- T5: width is now resizable too (previously only height could change -- see the WIN.FRAME_WIDTH
-- comment near the top), so the saved geometry needs the same clamp on the other axis.
local function clampWindowWidth(w)
  if w < WIN.RESIZE_MIN_WIDTH then return WIN.RESIZE_MIN_WIDTH end
  if w > WIN.RESIZE_MAX_WIDTH then return WIN.RESIZE_MAX_WIDTH end
  return w
end

-- Persists point/x/y (E.3) and width+height (E.4, T5) together under one saved-variables key.
-- Called via hooksecurefunc(frame, "StopMovingOrSizing", ...) in createFrame -- that native
-- method is the one thing BOTH hardware-driven geometry changes have in common now: dragging
-- calls it via Theme.TitleBar's own title-bar sub-frame (frame:StartMoving/StopMovingOrSizing,
-- Theme.lua), and the resize grip calls it directly (see createFrame's resizeHandle). Hooking
-- the method itself -- rather than an OnDragStop/OnMouseUp script -- means this fires no
-- matter which of those two hardware paths triggered the change, without needing a reference
-- to Theme.TitleBar's internal drag region (which Theme.lua doesn't expose).
local function persistWindowGeometry(f)
  -- A docked window's anchors belong to the auction-house host (GC.Sniper.SetDocked below);
  -- persisting them would overwrite the FLOATING geometry this field exists to remember.
  if f.goldcapDockHost then return end
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if not cfg then return end
  local point, _, _, x, y = f:GetPoint(1)
  if not point then return end
  cfg.window = { point = point, x = x, y = y, width = f:GetWidth(), height = f:GetHeight() }
end

-- D: Deals/Sell view switcher. Full Scan/Live are separate widgets untouched by this and stay
-- clickable in both views. Sell's own container, rows, and bag-count refresh are entirely
-- GC.Sell's responsibility (built once by GC.Sell.Attach in createFrame) -- this function only
-- toggles the Deals-side widgets and the rail buttons' active state.
-- The rail button owns its whole active look (fill/ring/glow/recolor) AND the
-- functional gating: active == Disable()d, exactly the contract the old text
-- recolor version enforced.
local function setTabActive(btn, active)
  btn:SetActive(active)
end

local function setView(v)
  if view == v or not frame then return end
  local previousView = view
  view = v
  -- A rail click can swap the view out from under a stationary cursor, and a row that hides
  -- that way never gets its own OnLeave (see clearHover's comment) -- so the hover pin stayed
  -- on a row nobody was pointing at, freezing that slot out of every later refreshRows(). The
  -- window's OnHide and the AH-close reset already release it here; this path did not.
  clearHover()
  GC.Sniper.ClearPick()
  -- One throttled search slot serves the whole addon: a Deals scan running behind the Sell
  -- tab starved the pricing walk's queries silently (see GC.SellWalk.Advance). Auto
  -- pauses for as long as Sell is shown and resumes leaving it -- Sold never queries the AH,
  -- so switching to/from Sold neither pauses nor resumes this reason.
  if v == "sell" then
    feedAuto("pause:sell")
  elseif previousView == "sell" then
    feedAuto("resume:sell")
  end
  -- Same reason, same shape, for the BUY tab (see Core/AutoScan.lua's pause:buy).
  if v == "buy" then
    feedAuto("pause:buy")
  elseif previousView == "buy" then
    feedAuto("resume:buy")
  end
  -- A scan started by the Scan button is not Auto's, and Auto is the only thing those two feeds
  -- reach: addPause does nothing at all while the machine is OFF. So a manual pass carried on
  -- paging behind the Sell and Sold tabs -- replacing the browse buffer under the player's own
  -- Browse pane and taking throttle slots from the pricing walk, with no pause reason anywhere
  -- that could ever stop it. Auto's own passes still pause and resume as before.
  if v ~= "deals" and autoScan:State() == "OFF" and GC.Sniper._bookPass:IsPaging()
      and not GC.Sniper._ReadsBehindTab() then
    abortFullScan()
  end
  local isDeals = (v == "deals")
  -- The purchase sheet is the Deals board's: left open, it lay over the Sell tab (owner,
  -- 2026-10-11). Hidden the way the window's own hide does it: its OnHide gives a Check up as
  -- Escape does, and keeps a sent purchase the server's.
  if not isDeals and dialog then dialog:Hide() end
  if isDeals then
    frame.scroll:Show()
    frame.headerRow:Show()
    updateHeaderSortIndicators() -- re-draw the heading labels, see its comment
    if frame.restampRows then frame.restampRows() end -- and the rows under them, same reason
  else
    frame.scroll:Hide()
    frame.headerRow:Hide()
  end
  -- Deals-only toolbar chrome (verify/scan/auto/divider/session; `status` is handled below). Note:
  -- refreshSessionText re-Shows f.sessionText on its own clock whenever it runs, so it carries
  -- a `view ~= "deals"` early return of its own -- this loop's Hide() here would otherwise be
  -- undone by the very next 0.25s tick.
  for _, w in ipairs(frame.dealsChrome) do
    if isDeals then w:Show() else w:Hide() end
  end
  -- The status line is shown on Deals only. Sell writes every message through it too (UI/Sell/
  -- Dock.lua's setStatus) and says each one in its own dock; off Deals the line sits over the tab's
  -- own controls (Sell's MY LOTS, seen 2026-10-09 once the window's glass stopped hiding it). Back
  -- on Deals, a message Sell left in it is cleared rather than shown as if it were about the board.
  -- Written again as it is shown: a one-line FontString hidden and shown again can keep its text
  -- undrawn, and setting the text it already holds does not redraw it (the engineering notes' "Text").
  if isDeals then
    local text = frame.status:GetText() or ""
    if GC.Sell and text == GC.Sell._lastStatus then text = "" end
    frame.status:SetText("")
    frame.status:SetText(text)
    frame.status:Show()
  else
    frame.status:Hide()
    if frame.liveDot then frame.liveDot:SetState(nil) end -- and the light beside AUTO with it
  end
  -- The blanket Show() above just unconditionally showed f.sessionText even if the session has
  -- zero buys (e.g. switching to Deals before ever buying this AH visit) -- re-derive right
  -- away instead of trusting that Show and waiting up to 0.25s for the ticker to hide it again.
  if isDeals then refreshSessionText() end
  -- A label that comes back from the hide above undrawn (the same thing that blanks the
  -- headings) is written again: AUTO, SCAN, HIDDEN and the board chips stamp every time.
  if isDeals then
    refreshAutoButton()
    refreshScanButton()
    if refreshVerifyButton then refreshVerifyButton() end
    GC.Sniper._PaintBoardChips()
  end
  GC.Sniper._PaintWheel()
  setTabActive(frame.dealsTab, isDeals)
  setTabActive(frame.sellTab, v == "sell")
  setTabActive(frame.soldTab, v == "sold")
  setTabActive(frame.buyTab, v == "buy")
  -- WoW: Forever's HERO (UI/HeroFrame.lua): a rail button and a tab only where that file loaded.
  if frame.heroTab then setTabActive(frame.heroTab, v == "hero") end
  if frame.farmTab then setTabActive(frame.farmTab, v == "farm") end -- and its FARM (UI/FarmFrame.lua)
  if v == "sell" then
    if GC.Sell.Show then GC.Sell.Show() end
  elseif GC.Sell.Hide then
    GC.Sell.Hide()
  end
  if v == "sold" then
    if GC.Sold and GC.Sold.Show then GC.Sold.Show() end
  elseif GC.Sold and GC.Sold.Hide then
    GC.Sold.Hide()
  end
  if v == "buy" then
    if GC.Buy and GC.Buy.Show then GC.Buy.Show() end
  elseif GC.Buy and GC.Buy.Hide then
    GC.Buy.Hide()
  end
  -- HERO reads only saved data, like Sold: it neither pauses Auto nor resumes it.
  if v == "hero" then
    if GC.Hero and GC.Hero.Show then GC.Hero.Show() end
  elseif GC.Hero and GC.Hero.Hide then
    GC.Hero.Hide()
  end
  -- FARM too: it reads the farm record alone.
  if v == "farm" then
    if GC.Farm and GC.Farm.Show then GC.Farm.Show() end
  elseif GC.Farm and GC.Farm.Hide then
    GC.Farm.Hide()
  end
  -- WoW: Forever's BLACKWATER board follows the rail: up on Deals while it is chosen, gone elsewhere.
  if GC.Blackwater and GC.Blackwater.OnView then GC.Blackwater.OnView(v) end
end

-- Another tab's own control taking the player to a view, the same way that view's rail button
-- does: the Sold tab's OPEN SELL, beside the bag items that fetch more on the auction house.
-- A table field rather than an export of setView, so the file's local count does not move.
function GC.Sniper.ShowView(v)
  if GC.SettingsUI and GC.SettingsUI.Hide then GC.SettingsUI.Hide() end
  setView(v)
end

-- Settings' OnHide (SettingsFrame.lua) calls this on every close path -- Escape, DONE, the
-- gear, a rail click, or the window closing -- to re-apply the active tab's Disable() that
-- setTabActive normally owns.
-- Settings enables every rail button for as long as it's open (see its own OnShow), so
-- closing it has to hand that Disable() back to whichever tab is actually current.
function GC.Sniper.RefreshRailActive()
  if not frame then return end
  setTabActive(frame.dealsTab, view == "deals")
  setTabActive(frame.sellTab, view == "sell")
  setTabActive(frame.soldTab, view == "sold")
  setTabActive(frame.buyTab, view == "buy")
  if frame.heroTab then setTabActive(frame.heroTab, view == "hero") end
  if frame.farmTab then setTabActive(frame.farmTab, view == "farm") end
end

-- ---------------------------------------------------------------------------
-- Chrome (Sniper v3): Theme.Panel + Theme.TitleBar replace BasicFrameTemplateWithInset;
-- everything below the title bar is stacked top-down with named row-height constants and
-- Theme.pad gaps instead of ad-hoc absolute offsets. CH itself is declared up by createDialog
-- now (the check drawer's TOPRIGHT anchor needs CH.TITLEBAR too, and a local must be declared
-- before the earliest function that closes over it) -- this comment stays here as the doc for
-- CH.BTN_H/CH.HEADER's consumers below.
-- ---------------------------------------------------------------------------

local function createHeaderRow(f)
  local header = CreateFrame("Frame", nil, f)
  header:SetPoint("TOPLEFT", f, "TOPLEFT", WIN.CONTENT_LEFT, f.headerY)
  header:SetPoint("TOPRIGHT", f, "TOPRIGHT", -WIN.CONTENT_RIGHT_GUTTER, f.headerY)
  header:SetHeight(CH.HEADER)
  f.headerRow = header -- D: setView shows/hides this alongside f.scroll for the Sell tab

  -- sortKey (E.2), when present, makes the header clickable: OnMouseDown sets/toggles the
  -- module-local sortOverride and re-renders. Columns without an entry here (item/trend/buy)
  -- stay inert, exactly as "Item" always was. I6: "unit" is sortable too (its own SORT_VALUE
  -- key) -- unlike "total", "unit" is never one of the responsively-dropped columns, so it's
  -- always available as a by-price sort even at window widths where "total" itself is hidden.
  local SORT_KEY = { tier = "tier", disc = "pct", unit = "unit", total = "price", profit = "profit" }
  -- Uppercase in the key, never through :upper(): Lua's upper is byte-wise and leaves
  -- every non-ASCII letter alone, so a translated header would come back half-cased.
  local HEADER_TEXT = { item = GC.L["ITEM"], tier = GC.L["VERDICT"], disc = GC.L["DISC"],
    unit = GC.L["UNIT"], total = GC.L["PRICE"], profit = GC.L["PROFIT"], trend = GC.L["TREND"], sells = GC.L["SELLS"],
    buy = "" }
  local TOOLTIP = {
    tier = {
      GC.L["Verdict"],
      GC.L["SAFE = the live check approved this buy, at the profit shown"],
      GC.L["WATCH = the live check refused it. Hover the row for the reason"],
      GC.L["… = a live check is queued for this row"],
      GC.L["- = nothing is checking this row right now"],
    },
    disc = { GC.L["Discount"], GC.L["Discount vs market value from your GoldCap import"] },
    unit = { GC.L["Unit price"], GC.L["Per-unit price of this auction"] },
    total = { GC.L["Price"], GC.L["Total cost to buy this auction"] },
    -- This column used to be measured against a lot size the engine would never approve --
    -- a day's sold volume, capped at 200 -- while Check would go on to authorise one unit.
    -- Rows advertised five figures and the very next click refused them, which is not a
    -- caveat, it is the addon lying to the player. Both sides now multiply by the SAME
    -- quantity: SniperDecision.DemandCap, called once at discovery and again live.
    --
    -- What honestly remains is a difference of EVIDENCE, not of arithmetic. Discovery reads
    -- the import's snapshot of stock and turnover; Check reads the order book that exists at
    -- the moment of the click. So Check can still land lower or refuse -- because the market
    -- moved, not because the number here was inflated on purpose.
    profit = { GC.L["Profit"],
      GC.L["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."],
      GC.L["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."],
      GC.L["Sort by it to decide what to Check first, not to decide what to buy."] },
  }

  local function buildHeaderCell(col)
    local hit = CreateFrame("Frame", nil, header)
    hit:SetHeight(CH.HEADER)
    local baseText = HEADER_TEXT[col.key] or ""
    local label = Theme.Num(hit, 9)
    -- One line, no wrapping -- the same pair buildRowCell puts on every deals row cell, and
    -- the same one the Sold and Sell headings carry. It is not cosmetic here: this label is
    -- SetAllPoints() onto a cell only CH.HEADER (16px) tall, and a wrapped line that does not
    -- fit the height it is given is not drawn at all. The whole heading row came out blank
    -- in-game with the hairline under it still showing and the cells still raising their
    -- tooltips -- text that is there, in a box that refuses to draw it.
    label:SetWordWrap(false)
    label:SetMaxLines(1)
    label:SetAllPoints()
    label:SetJustifyH(col.num and "RIGHT" or "LEFT")
    label:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3], Theme.color.fgDim[4] or 1)
    label:SetText(baseText)
    hit.label = label
    hit.baseText = baseText -- updateHeaderSortIndicators re-stamps from this on every re-show

    local tooltipLines = TOOLTIP[col.key]
    local sortKey = SORT_KEY[col.key]
    if tooltipLines then
      hit:EnableMouse(true)
      hit:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(GC.Util.ClientText(tooltipLines[1]), 1, 0.82, 0)
        for i = 2, #tooltipLines do
          GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(tooltipLines[i])), GC.Kit.Tokens.blizzard.tipWhite[1], GC.Kit.Tokens.blizzard.tipWhite[2], GC.Kit.Tokens.blizzard.tipWhite[3], true)
        end
        GameTooltip:Show()
      end)
      hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end
    if sortKey then
      -- E.2 + responsive drop: sortHeaders[sortKey] keeps pointing at this label even while
      -- the column is hidden (hit:Hide() below via anchorColumns), so an active sort on a
      -- since-hidden column (e.g. "total"/price) stays in full effect -- sortedDeals/
      -- applySortOverride never look at header visibility -- only its ▼/▲ indicator simply
      -- isn't visible until the column comes back (updateHeaderSortIndicators still writes to
      -- the FontString; SetText on a hidden widget is harmless, it just isn't drawn).
      hit:EnableMouse(true)
      sortHeaders[sortKey] = { label = label, base = baseText }
      hit:SetScript("OnMouseDown", function() onHeaderSortClick(sortKey) end)
    end
    return hit
  end

  header.cells = {}
  for _, col in ipairs(COLUMNS) do
    if not col.flex then
      header.cells[col.key] = buildHeaderCell(col)
    end
  end

  local itemHit = CreateFrame("Frame", nil, header)
  itemHit.label = Theme.Num(itemHit, 9)
  itemHit.label:SetWordWrap(false) -- see buildHeaderCell above for why both of these matter
  itemHit.label:SetMaxLines(1)
  itemHit.label:SetAllPoints()
  itemHit.label:SetJustifyH("LEFT")
  itemHit.label:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3], Theme.color.fgDim[4] or 1)
  itemHit.label:SetText(GC.L["ITEM"])
  -- A click puts the newest rows first, and another one the usual order back (onHeaderSortClick's
  -- "new"); its arrow is drawn as every sortable heading's. The player's choice from an earlier
  -- session is in force from the first render.
  itemHit:EnableMouse(true)
  sortHeaders.new = { label = itemHit.label, base = GC.L["ITEM"] }
  itemHit:SetScript("OnMouseDown", function() onHeaderSortClick("new") end)
  itemHit:SetScript("OnEnter", function(self)
    local tip = GC.Kit.Tokens.blizzard.tipWhite
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(GC.Util.ClientText(GC.L["Item"]), 1, 0.82, 0)
    GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(GC.L["Click: the newest rows first, by when each came onto the board. Click again: the usual order."])), tip[1], tip[2], tip[3], true)
    GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(GC.L["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."])), tip[1], tip[2], tip[3], true)
    GameTooltip:Show()
  end)
  itemHit:SetScript("OnLeave", function() GameTooltip:Hide() end)
  local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
  if cfg and cfg.newestFirst and GC.BoardNew and not sortOverride then
    sortOverride = GC.BoardNew.ToggleSort(nil)
    updateHeaderSortIndicators()
  end

  -- Exposed so the heading spec can reach the ITEM cell, which is not in header.cells (the flex
  -- column has no themed cell of its own).
  header.itemCell = itemHit

  -- Re-anchors the visible-only column chain (see anchorColumns) and the item header cell's
  -- RIGHT edge to match -- callable again on a resize (applyColumnVisibility) without
  -- rebuilding any header widget. M7: assigned to the module-local `layoutHeaderRow` (forward-
  -- declared above, alongside createRow/layoutRow), not a field on `f` -- see that
  -- declaration's comment for why.
  layoutHeaderRow = function()
    local flexAnchor = anchorColumns(header, hiddenColumns, function(col) return header.cells[col.key] end)
    itemHit:ClearAllPoints()
    itemHit:SetPoint("TOPLEFT", header, "TOPLEFT")
    itemHit:SetPoint("BOTTOMRIGHT", flexAnchor.frame, "BOTTOMLEFT", -Theme.pad.s, 0)
  end
  layoutHeaderRow()

  -- 1px rule under the mono column labels, the same border color used elsewhere as a hairline
  -- (the toolbar divider) -- separates the header row from the
  -- first data row now that the labels themselves are small and dim rather than a filled bar.
  header.underline = header:CreateTexture(nil, "ARTWORK")
  header.underline:SetHeight(1)
  header.underline:SetColorTexture(Theme.color.border[1], Theme.color.border[2],
    Theme.color.border[3], Theme.color.border[4])
  header.underline:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT")
  header.underline:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT")

  return header
end

local function createFrame()
  local f = CreateFrame("Frame", "GoldCapSniperFrame", UIParent)
  -- WoW: Forever: the verdict column carries "Ниже НПС"/"Below vendor", not retail's four-letter
  -- tier, so it is wider (set before any header or row is anchored from COLUMNS).
  for _, col in ipairs(COLUMNS) do
    if col.key == "tier" then col.w = isForever() and WIN.FOREVER_TIER_W or WIN.TIER_W end
  end
  -- Hidden from the start, before any script is set: the client makes a frame shown, and Show()
  -- on a shown frame runs no OnShow. Every opener (Toggle, SetDocked, OnAuctionHouseShow) shows
  -- it, so its first appearance goes through OnShow like every later one -- which takes off the
  -- "tab" pause Auto is armed with while the window is not up (owner, WoW: Forever 11.10: AUTO lit
  -- with nothing scanning on the first visit), and the first Toggle no longer hides the window it
  -- has just made.
  f:Hide()

  -- The window's dark glass: a gradient card with a soft shadow (UI/Kit/Card.lua's Theme.Window).
  f.windowPanel = Theme.Window(f) -- SetDocked drops its frame while the window sits in the AH frame

  local savedWindow = GC.db and GC.db.settings and GC.db.settings.sniper and GC.db.settings.sniper.window
  local restoreWidth, restoreHeight = WIN.FRAME_WIDTH, WIN.FRAME_HEIGHT
  if isValidSavedWindow(savedWindow) then
    if type(savedWindow.width) == "number" then restoreWidth = clampWindowWidth(savedWindow.width) end
    if type(savedWindow.height) == "number" then restoreHeight = clampWindowHeight(savedWindow.height) end
  end
  f:SetSize(restoreWidth, restoreHeight)

  -- Sniper v3 responsive column drop: establish the correct drop state up front from the
  -- window's actual starting width, so the very first header/row layout already reflects it
  -- instead of waiting for a later resize event (see applyColumnVisibility, and the
  -- f:SetScript("OnSizeChanged", ...) below that keeps it current afterward -- M8).
  hiddenColumns = computeHidden(restoreWidth - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER)

  -- T5: BOTH width and height are resizable now (previously only height -- see WIN.FRAME_WIDTH's
  -- own comment above); the column grid no longer needs a fixed width to stay aligned, since
  -- every column anchors relative to its neighbor (see COLUMNS/anchorColumns).
  f:SetResizable(true)
  f:SetResizeBounds(WIN.RESIZE_MIN_WIDTH, WIN.RESIZE_MIN_HEIGHT, WIN.RESIZE_MAX_WIDTH, WIN.RESIZE_MAX_HEIGHT)

  -- E.3 window position: ClearAllPoints then either the saved point/x/y (validated, clamped
  -- to the screen -- see clampWindowOffset -- and guarded by pcall against a corrupted/
  -- hand-edited SavedVariables value) or the original CENTER default.
  f:ClearAllPoints()
  local restored = false
  if isValidSavedWindow(savedWindow) then
    restored = pcall(f.SetPoint, f, savedWindow.point,
      clampWindowOffset(savedWindow.x, UIParent and UIParent:GetWidth()),
      clampWindowOffset(savedWindow.y, UIParent and UIParent:GetHeight()))
  end
  if not restored then
    f:ClearAllPoints()
    f:SetPoint("CENTER")
  end

  f:SetMovable(true)
  f:EnableMouse(true) -- blocks clicks from passing through to whatever's behind the window

  -- Layering. This window shipped with neither of these, so it sat at UIParent's own level:
  -- under the auction house, under the bags, under every Blizzard panel a goldmaker has
  -- open at once -- and clicking it did not bring it forward, because only a TOPLEVEL frame
  -- raises itself within its strata. Both are required; strata alone still loses to a
  -- sibling at HIGH, and toplevel alone cannot climb out of a lower strata.
  --
  -- HIGH, not DIALOG: the confirmation sheet above sits at DIALOG precisely so it clears
  -- this window, and Blizzard's own popups live there too. See GC.Sniper.SetDocked, which
  -- undoes both while the window is a child of the auction house panel.
  f:SetFrameStrata("HIGH")
  f:SetToplevel(true)
  -- The skin's frame overlay goes back above the content: the strata change moved its level.
  f.windowPanel:Lift()

  -- Chrome: Theme.TitleBar owns the drag region (title bar only, not the whole window),
  -- the close button (outer top-right), and the gear (inboard-left of close).
  local titleBar = Theme.TitleBar(f, GC.L["GoldCap Sniper"])
  -- Classic's title plate says "GoldCap" over the top edge of the floating window: its own title
  -- would say it twice, so it shows only docked, where the plate is gone.
  f.windowPanel:CoverTitle(titleBar.title)
  f.closeBtn = titleBar.close
  -- Kept as a field so docked mode (GC.Sniper.SetDocked below) can blank the duplicate
  -- chrome: inside the auction house the AH frame already provides the title and the close.
  f.titleBar = titleBar
  -- hooksecurefunc, not an OnDragStop/OnMouseUp script: see persistWindowGeometry's own
  -- comment for why the method-hook is what unifies both hardware-driven geometry changes.
  hooksecurefunc(f, "StopMovingOrSizing", persistWindowGeometry)

  -- Rail (Sniper v4): the Deals/Sell/Sold/Buy switcher is a 76px left rail of big
  -- targets (Theme.Rail), not a row of 50x18 ghost tabs. The f.dealsTab/
  -- f.sellTab/f.soldTab/f.buyTab FIELDS survive on purpose: setView and
  -- updateSellTabLabel address the buttons only through them.
  local rail = Theme.Rail(f)
  rail.frame:SetPoint("TOPLEFT")
  rail.frame:SetPoint("BOTTOMLEFT")
  -- Settings overlays the content but not the rail, so a rail click must dismiss it first --
  -- and closing it re-disables the active tab (RefreshRailActive above), which is why the tabs
  -- are enabled while Settings is open (SettingsFrame.lua's own OnShow).
  rail.buttons.deals:SetScript("OnClick", function()
    if GC.SettingsUI and GC.SettingsUI.Hide then GC.SettingsUI.Hide() end
    setView("deals")
  end)
  rail.buttons.sell:SetScript("OnClick", function()
    if GC.SettingsUI and GC.SettingsUI.Hide then GC.SettingsUI.Hide() end
    setView("sell")
  end)
  rail.buttons.sold:SetScript("OnClick", function()
    if GC.SettingsUI and GC.SettingsUI.Hide then GC.SettingsUI.Hide() end
    setView("sold")
  end)
  rail.buttons.buy:SetScript("OnClick", function()
    if GC.SettingsUI and GC.SettingsUI.Hide then GC.SettingsUI.Hide() end
    setView("buy")
  end)
  -- HERO's button exists only where UI/HeroFrame.lua added it to Theme.RAIL_ORDER (WoW: Forever).
  if rail.buttons.hero then
    rail.buttons.hero:SetScript("OnClick", function()
      if GC.SettingsUI and GC.SettingsUI.Hide then GC.SettingsUI.Hide() end
      setView("hero")
    end)
  end
  -- And FARM's, where UI/FarmFrame.lua added it.
  if rail.buttons.farm then
    rail.buttons.farm:SetScript("OnClick", function()
      if GC.SettingsUI and GC.SettingsUI.Hide then GC.SettingsUI.Hide() end
      setView("farm")
    end)
  end
  f.rail = rail
  f.dealsTab, f.sellTab, f.soldTab = rail.buttons.deals, rail.buttons.sell, rail.buttons.sold
  f.buyTab = rail.buttons.buy
  f.heroTab = rail.buttons.hero
  f.farmTab = rail.buttons.farm
  setTabActive(f.dealsTab, true) -- Deals is the default view
  setTabActive(f.sellTab, false)
  setTabActive(f.soldTab, false)
  setTabActive(f.buyTab, false)
  if f.heroTab then setTabActive(f.heroTab, false) end
  if f.farmTab then setTabActive(f.farmTab, false) end

  -- Settings entry lives on the rail now; TitleBar still builds its gear for
  -- other callers, this window just doesn't show two of them.
  titleBar.gear:Hide()
  rail.gear:SetScript("OnClick", function() GC.SettingsUI.Toggle() end)
  -- Item 8 (addon polish batch): point the field at the live control, not the hidden
  -- title-bar one just above -- a trap for future code reading f.gearBtn expecting a wired
  -- Settings button.
  f.gearBtn = rail.gear

  -- Theme.TitleBar anchors the title at the window's own LEFT edge, which the rail now covers
  -- (it owns x in [0, RAIL_W]) -- without this the title text renders underneath/behind the
  -- rail. SetDocked's blank/restore (UI/SniperFrame.lua) only calls title:SetText, so it is
  -- unaffected by this re-anchor.
  titleBar.title:ClearAllPoints()
  titleBar.title:SetPoint("LEFT", titleBar.bar, "LEFT", WIN.CONTENT_LEFT, 0)

  -- B: import staleness. Staleness lives in the title bar since the tab row died; the gear
  -- there is hidden (rail.gear owns Settings now, see above), so the strip is free. Right-
  -- justified against the close button, hidden until refreshStaleText() (called on AH show
  -- and after every full scan) says otherwise.
  local staleText = Theme.Label(f, 11)
  staleText:SetPoint("RIGHT", f.closeBtn, "LEFT", -Theme.pad.m, 0)
  staleText:SetJustifyH("RIGHT")
  staleText:SetWordWrap(false)
  staleText:Hide()
  f.staleText = staleText

  -- Row 2 (now the only row below the title bar -- the empty ex-tab row it used to share
  -- with staleText is gone), left-to-right: Auto pill, status line, session block, divider,
  -- Scan, Refused/Hidden. Sniper v4 toolbar rework: the three buttons all share the same
  -- "plaque" rounded chrome (Theme.Button's rounded arg from the rail kit) at height 26
  -- (CH.BTN_H), and every label on this row is UPPERCASE mono.
  local row2Y = -(CH.TITLEBAR + Theme.pad.xs)

  -- Auto: now anchored top-LEFT of the content column (was top-right) -- the rail kit put
  -- navigation on its own strip at the window's left edge, so the toolbar's own left edge is
  -- free, and Auto (the most-used control) gets the first, most consistent anchor point.
  -- Same click handler/tooltip as before; only the anchor and label case changed.
  local autoBtn = Theme.Button(f, "ghost", "plaque")
  autoBtn:SetSize(132, CH.BTN_H)
  autoBtn:SetPoint("TOPLEFT", f, "TOPLEFT", WIN.CONTENT_LEFT, row2Y)
  autoBtn:SetLabel(GC.L["AUTO"])
  -- The toolbar wears the game's icons (owner, 2026-11-23, variant B): a pocket watch on AUTO.
  autoBtn:SetLeadIcon(WIN.ICON_AUTO, "clock")
  f.autoBtn = autoBtn

  local function onAutoToggleClick()
    local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
    if autoScan:State() == "OFF" then
      if scanning then stopScanning() end
      if cfg then cfg.auto = true end
      -- Switching Auto on asks for scans: it takes the Buy list back from the player's own search,
      -- as SCAN does, rather than starting behind it in AUTO · WAITING: YOUR AH SEARCH.
      local tab = GC.AuctionHouseTab
      if tab and tab.ReleaseBrowseList then tab.ReleaseBrowseList() end
      feedAuto("toggleOn")
      -- (fix round 1, I4) toggleOn always arms with a clean reason set (AutoScan.lua wipes
      -- `reasons` on toggleOn), so re-seed "tab" immediately if the window isn't actually up
      -- -- defensive/unreachable in practice (this button lives INSIDE the window), but kept
      -- symmetric with the real case in GC.Sniper.OnAuctionHouseShow.
      if not frame or not frame:IsShown() then feedAuto("tabHidden") end
      -- (fix wave, I1) Same reason toggleOn wipes "tab": a Sell-view pause made while AUTO was
      -- off was silently dropped -- addPause is a no-op in state OFF (Core/AutoScan.lua) -- so
      -- an off/on cycle made while the Sell tab is showing used to leave Auto free to browse
      -- the AH right underneath the pricing walk's own throttled search. The Sell view is a
      -- standing reason exactly like the hidden tab above, so it gets the same re-seed.
      if view == "sell" then feedAuto("pause:sell") end
      if view == "buy" then feedAuto("pause:buy") end -- same standing reason as sell above
      if GC.Sniper._Board() == "items" then feedAuto("pause:items") end -- same standing reason, see _SetBoard
    elseif not GC.Sniper._CarryOnPastPlayerSearch() then
      if cfg then cfg.auto = false end
      feedAuto("toggleOff")
    end
  end
  autoBtn:SetScript("OnClick", onAutoToggleClick)
  -- Built when hovered, not once (GC.Sniper._AutoTooltip), and again once a second while it is up.
  -- HookScript, as setPlainTooltip does, so Theme.Button's own hover stays.
  autoBtn:HookScript("OnEnter", function(self) GC.Sniper._AutoTipOn(self) end)
  autoBtn:HookScript("OnLeave", function()
    GC.Sniper._AutoTipOff()
    GameTooltip:Hide()
  end)

  -- The refused-rows toggle, in the slot the Live button vacated (see below). Background
  -- verification (tickAutoVerify) hides rows a live Check has refused, and a shorter list with
  -- nothing explaining it is its own lie -- this is the number and the switch. One button with
  -- two variants (never two swapped by Show/Hide), per the addon's engineering notes. Anchored top-RIGHT now
  -- (was Scan's slot): it and Scan swap sides of the row so Auto/Refused-Hidden bookend it.
  local verifyBtn = Theme.Button(f, "ghost", "plaque")
  -- Square, a rogue in stealth with the count on him (owner, 2026-11-23, variant B): HIDDEN or
  -- REFUSED is said in the tooltip's first line, and the room goes to the status line.
  verifyBtn:SetSize(CH.SQUARE_W, CH.BTN_H)
  verifyBtn:SetIconOnly(WIN.ICON_HIDDEN, "filter", CH.SQUARE_ICON)
  verifyBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -WIN.CONTENT_RIGHT_GUTTER, row2Y)
  verifyBtn:SetLabel(GC.L["HIDDEN 0"])
  local verifyTip
  verifyBtn:SetScript("OnClick", function(self)
    local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
    if not cfg then return end
    cfg.showRefused = not showRefused()
    if GC.BoardHold then GC.BoardHold.Clear() end
    refreshRows()
    refreshVerifyButton() -- a render no longer paints the toolbar (see refreshRows)
    if GameTooltip and GameTooltip:IsOwned(self) then verifyTip(self) end -- it says what the next click does
  end)
  -- A live tooltip rather than setPlainTooltip's fixed text. "It seems to work sometimes" is
  -- not a report anyone can act on, and the walk is invisible by nature -- so it says what it
  -- has actually done: how many of the rows it is responsible for carry a verdict, and how
  -- long ago the last one landed. A stalled walk shows up here as a number that stops moving.
  verifyTip = function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(GC.Util.ClientText(self.label or GC.L["HIDDEN %d"]:format(0)), 1, 1, 1)
    GameTooltip:AddLine(GC.Util.ClientText(GC.L["Background check"]), GC.Kit.Tokens.blizzard.tipWhite[1], GC.Kit.Tokens.blizzard.tipWhite[2], GC.Kit.Tokens.blizzard.tipWhite[3])
    local list = renderList()
    local every = list[1] and GC.Sniper._RecheckSeconds(list[1], { status = "BUY" }) or LIM.VERIFY_INTERVAL_SECONDS
    -- Lit, the refused rows are on the list, and this sentence would say they are not.
    if not showRefused() then
      GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText((GC.L["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."])
        :format(LIM.VERIFY_TOP_ROWS, every))), GC.Kit.Tokens.blizzard.tipWhite[1], GC.Kit.Tokens.blizzard.tipWhite[2], GC.Kit.Tokens.blizzard.tipWhite[3], true)
    end
    GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(GC.Sniper._RefusedHint())), GC.Kit.Tokens.blizzard.tipWhite[1], GC.Kit.Tokens.blizzard.tipWhite[2], GC.Kit.Tokens.blizzard.tipWhite[3], true)

    local checked, newest = 0, nil
    for i = 1, math.min(#list, LIM.VERIFY_TOP_ROWS) do
      local v = verdicts[GC.Sniper._RowKey(list[i])]
      if v and v.unitPrice == list[i].unitPrice then
        checked = checked + 1
        if not newest or v.at > newest then newest = v.at end
      end
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(GC.Util.ClientText((GC.L["Checked: %d of the top %d on screen"]):format(
      checked, math.min(#list, LIM.VERIFY_TOP_ROWS))), GC.Kit.Tokens.blizzard.tipSoft[1], GC.Kit.Tokens.blizzard.tipSoft[2], GC.Kit.Tokens.blizzard.tipSoft[3])
    GameTooltip:AddLine(GC.Util.ClientText(newest
      and (GC.L["Last result: %ds ago"]):format(math.floor(GetTime() - newest))
      or GC.L["Last result: none yet this visit"]), GC.Kit.Tokens.blizzard.tipSoft[1], GC.Kit.Tokens.blizzard.tipSoft[2], GC.Kit.Tokens.blizzard.tipSoft[3])
    GameTooltip:AddLine(GC.Util.ClientText((GC.L["Refused so far: %d"]):format(refusedCount)), GC.Kit.Tokens.blizzard.tipSoft[1], GC.Kit.Tokens.blizzard.tipSoft[2], GC.Kit.Tokens.blizzard.tipSoft[3])
    local watched = #GC.Sniper._liveTargets
    if watched > 0 then
      GameTooltip:AddLine(GC.Util.ClientText((GC.L["Watching closely: %d item%s"]):format(watched, watched == 1 and "" or "s")), GC.Kit.Tokens.blizzard.tipSoft[1], GC.Kit.Tokens.blizzard.tipSoft[2], GC.Kit.Tokens.blizzard.tipSoft[3])
      GameTooltip:AddLine(GC.Util.ClientText(GC.Sniper._cycleSeconds
        and (GC.L["Full pass over them: %.1fs"]):format(GC.Sniper._cycleSeconds)
        or GC.L["Full pass over them: measuring..."]), GC.Kit.Tokens.blizzard.tipSoft[1], GC.Kit.Tokens.blizzard.tipSoft[2], GC.Kit.Tokens.blizzard.tipSoft[3])
    end
    GameTooltip:Show()
  end
  verifyBtn:HookScript("OnEnter", verifyTip)
  verifyBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
  f.verifyBtn = verifyBtn

  local fullScanBtn = Theme.Button(f, "ghost", "plaque")
  -- Square, a spyglass whose ring turns while it scans (owner, 2026-11-23, variant B); SCAN or
  -- SCANNING… is the tooltip's first line.
  fullScanBtn:SetSize(CH.SQUARE_W, CH.BTN_H)
  fullScanBtn:SetIconOnly(WIN.ICON_SCAN, "search", CH.SQUARE_ICON)
  fullScanBtn:SetPoint("RIGHT", verifyBtn, "LEFT", -Theme.pad.xs, 0)
  fullScanBtn:SetLabel(GC.L["SCAN"])
  fullScanBtn:SetScript("OnClick", onFullScanClick)
  local scanHelp = isForever() and GC.L["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."]
    or GC.L["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."]
  fullScanBtn:HookScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(GC.Util.ClientText(self.label or GC.L["SCAN"]), 1, 1, 1)
    local help = GC.Sniper._AtBlackwater() and GC.ForeverScan.BlackwaterText() or scanHelp
    GameTooltip:AddLine(GC.Util.ClientText(help), GC.Kit.Tokens.blizzard.tipWhite[1], GC.Kit.Tokens.blizzard.tipWhite[2], GC.Kit.Tokens.blizzard.tipWhite[3], true)
    -- WoW: Forever: when the next full list comes, the number on the spyglass in words.
    local wait = isForever() and GC.ForeverScan and GC.ForeverScan.DueIn and not GC.ForeverScan.IsBusy()
      and not (GC.ForeverScan.FullListOn and GC.ForeverScan.FullListOn()) and GC.ForeverScan.DueIn() or nil
    if wait then
      local soft = GC.Kit.Tokens.blizzard.tipSoft
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(GC.Util.ClientText(wait > 0
        and (GC.L["Next full list in %d min."]):format(math.ceil(wait / 60))
        or GC.L["The next full list is ready: press SCAN, or Auto asks for it on its own."]), soft[1], soft[2], soft[3], true)
    end
    GameTooltip:Show()
  end)
  fullScanBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
  f.fullScanBtn = fullScanBtn

  -- WHEEL: whether the mouse wheel buys on this tab or scrolls it (GC.Sniper._WheelOffered). In words, not
  -- an icon alone like its neighbours: lit, it spends gold.
  local wheelBtn = Theme.Button(f, "ghost", "plaque")
  wheelBtn:SetSize(CH.WHEEL_W, CH.BTN_H)
  wheelBtn:SetLeadIcon(nil, "wheel")
  wheelBtn:SetPoint("RIGHT", fullScanBtn, "LEFT", -Theme.pad.xs, 0)
  wheelBtn:SetLabel(GC.L["WHEEL"])
  local function fitWheel() wheelBtn:FitLabels({ GC.L["WHEEL"] }, CH.WHEEL_W) end
  if wheelBtn.FitLabels and Theme.OnRescale then fitWheel(); Theme.OnRescale(fitWheel) end
  wheelBtn:SetScript("OnClick", function() GC.Sniper._ToggleWheel() end)
  setPlainTooltip(wheelBtn, GC.L["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."])
  wheelBtn:Hide()
  f.wheelBtn = wheelBtn

  -- The divider sits left of Scan, between it and the status line (GC.Sniper._PlaceVisit moves it).
  f.toolbarDivider = f:CreateTexture(nil, "ARTWORK")
  f.toolbarDivider:SetSize(1, 16)
  f.toolbarDivider:SetColorTexture(Theme.color.border[1], Theme.color.border[2],
    Theme.color.border[3], Theme.color.border[4])
  f.toolbarDivider:SetPoint("RIGHT", fullScanBtn, "LEFT", -Theme.pad.s, 0)

  -- Hidden by default: refreshSessionText only Shows it once GC.Sniper.session has a buy this visit
  -- (see that function). Its place is GC.Sniper._PlaceVisit's; its card's right edge is the buttons'.
  if GC.SessionStats then
    f.sessionText = GC.SessionStats.New(f, CH.BTN_H)
    f.sessionText.edge = verifyBtn
  end

  -- Re-derives the toggle's label and look from `refusedCount`, which renderList recomputes on
  -- every render. Same contract as refreshAutoButton/refreshScanButton: driven off the 0.25s
  -- ticker and off refreshRows, rather than hooked into every place a verdict can land, so a
  -- new path cannot silently leave a stale number on screen.
  refreshVerifyButton = function(target)
    local owner = target or frame
    local btn = owner and owner.verifyBtn
    if not btn then return end
    local show = showRefused()
    -- Through GC.L: these two were the last labels on the toolbar still stamped in English on
    -- every client, because the first paint used the wrapped "HIDDEN 0" and every repaint after
    -- it came through here.
    -- Stamped every time, for the reason refreshAutoButton gives -- this button's remembered
    -- on/off is the very field the 3c beta's taint log named.
    local n = refusedCount + (GC.Sniper._hiddenItemCount or 0)
    btn:SetLabel((show and GC.L["REFUSED %d"] or GC.L["HIDDEN %d"]):format(n))
    -- The number on the icon; the words are the tooltip's first line (createFrame).
    if btn.SetCount then btn:SetCount(n) end
    btn:SetVariant(show and "active" or "ghost")
  end
  refreshVerifyButton(f)

  -- The "Live" button is gone. It started a second, narrower scan loop over the
  -- items the last Full Scan had turned up (or, failing that, the imported
  -- watchlist), which is a real capability -- but Auto is strictly broader: it
  -- re-browses the whole auction house on a loop and finds everything Live would,
  -- plus everything Live's fixed target list could not. The two also fought each
  -- other -- starting Live forcibly switched Auto off -- with nothing in the
  -- interface saying so, which left two adjacent buttons that could not be told
  -- apart. Scan (once) and Auto (continuously) is the whole story.
  --
  -- The scanner itself stays: the Check flow pauses and resumes it, and the deal
  -- rows it produces are still the ones a Full Scan feeds.

  -- Theme.Num (mono), not Theme.Label (native font): the status line sits in the same row as
  -- three mono-labeled plaque buttons now, and the native-font Label read as a mismatched
  -- typeface against them. fgMuted, not fg: this is secondary readout text, same as the
  -- session block beside it, not a control label.
  local status = Theme.Num(f, 10)
  status:SetJustifyH("LEFT")
  -- Anchored LEFT and RIGHT, so its width is fixed and its height is its own: never given a
  -- height, the client sizes it to its lines (the rulebook's text trap: a wrapping FontString
  -- held to a fixed height draws nothing). A message too long for one line takes a second,
  -- centred on the row, instead of ending in "...": the line has the whole row up to the
  -- divider, the session readout having moved to the chips' row.
  status:SetWordWrap(true)
  status:SetMaxLines(2)
  local muted = Theme.color.fgMuted
  status:SetTextColor(muted[1], muted[2], muted[3], muted[4] or 1)
  -- The light that says Auto is working (refreshAutoButton paints it), between AUTO and the line.
  -- The line keeps its place whether the light is lit or not, so nothing shifts when it goes out.
  f.liveDot = Theme.LiveDot(f)
  f.liveDot:SetPoint("LEFT", autoBtn, "RIGHT", Theme.pad.m, 0)
  status:SetPoint("LEFT", f.liveDot.dot, "RIGHT", Theme.pad.s, 0)
  status:SetPoint("RIGHT", f.toolbarDivider, "LEFT", -Theme.pad.s, 0)
  status:SetText(GC.L["Open the Auction House to begin scanning."])
  f.status = status

  -- Row 3: the board switch -- COMMODITIES | ITEMS N, the Sell tab's own deck chips
  -- (UI/Sell/Toolbar.lua's deckButtons/Toolbar.PaintDeckSwitch) applied to the same kind of question. Two
  -- boards, because the rows are two different promises: a commodity row is region-priced,
  -- live-verifiable and can become BUY, a realm row is a lead on gear/pets/recipes that can
  -- only ever be WATCH. See GC.Sniper._Board.
  --
  -- Its OWN row, directly above the headings, exactly where Sell puts its deck switch -- not
  -- in the control row above. That row is AUTO + status + SCAN + HIDDEN and 480 of the 600
  -- content pixels a 720-wide window has; two chips in it leave the status line about 80px,
  -- and a status line that does not fit its box is not drawn at all (see `status` above), so
  -- the longest, most useful messages would be the ones that vanished. One list row is the
  -- cheaper price.
  local boardY = row2Y - (CH.BTN_H + Theme.pad.s)
  -- The boards are tabs (Theme.BoardTab, owner 2026-11-23): the game's icon for the board, its
  -- name, a line saying what is on it, and its count on the icon. The row is a tab tall.
  -- As tall as a tab or the AUTO readout's two lines, whichever is taller (WIN.READOUT_ROW_H).
  f.boardY, f.boardRowH = boardY, math.max(Theme.BOARD_TAB.H, WIN.READOUT_ROW_H) -- for GC.Sniper._LayoutBoardRow
  f.boardChips = {}
  local itemsName, itemsSub, itemsTip = GC.Sniper._ItemsBoardWords()
  local tabWords = {
    commodities = { GC.L["COMMODITIES"], GC.L["herbs, ore, potions"] },
    items = { itemsName, itemsSub },
  }
  local chipPrevious
  for _, tab in ipairs(CH.BOARD_TABS) do
    local id = tab.id
    local chip = Theme.BoardTab(f, tab.icon, tab.glyph)
    chip:SetLabel(tabWords[id][1])
    chip:SetSub(tabWords[id][2])
    chip:Fit()
    if chipPrevious then chip:SetPoint("LEFT", chipPrevious, "RIGHT", Theme.pad.xs, 0)
    else chip:SetPoint("TOPLEFT", f, "TOPLEFT", WIN.CONTENT_LEFT, boardY) end
    chip:SetScript("OnClick", function() GC.Sniper._SetBoard(id) end)
    f.boardChips[id] = chip
    chipPrevious = chip
  end
  setPlainTooltip(f.boardChips.commodities,
    GC.L["Commodities: reagents, consumables, gems and enchants the scan found under their region price. These are the rows a live check can approve for buying."])
  setPlainTooltip(f.boardChips.items, itemsTip)
  GC.Sniper._PaintBoardChips(f)
  -- The line that says the character cannot pay for anything on the board (see
  -- GC.Sniper._PaintGoldLine), in the room the two chips leave in their row: at the top of the
  -- board, above the headings. Parented to a chip so it leaves the screen with the rest of the
  -- Deals chrome on Sell and Sold, and shows only while the paint says so.
  local goldLine = Theme.Label(f.boardChips.items, 10)
  goldLine:SetPoint("LEFT", f.boardChips.items, "RIGHT", Theme.pad.m, 0)
  goldLine:SetPoint("RIGHT", f, "RIGHT", -WIN.CONTENT_RIGHT_GUTTER, 0)
  goldLine:SetJustifyH("LEFT")
  goldLine:SetWordWrap(true)
  goldLine:SetMaxLines(2)
  goldLine:SetTextColor(Theme.color.gold[1], Theme.color.gold[2], Theme.color.gold[3])
  goldLine:Hide()
  f.goldLine = goldLine

  -- "Only what I lack", at the row's right end: the Items board shows only the rows whose item
  -- the account has not collected (GC.Sniper._ItemsDisplay). Parented to the ITEMS chip like the
  -- gold line, so it leaves with the Deals chrome; GC.Sniper._PaintBoardChips shows it on the
  -- Items board only and paints it on or off. As wide as its words in the player's language.
  local lack = Theme.Button(f.boardChips.items, "ghost", "plaque")
  lack:SetSize(150, CH.BTN_H)
  lack:SetPoint("RIGHT", f, "TOPRIGHT", -WIN.CONTENT_RIGHT_GUTTER, boardY - Theme.BOARD_TAB.H / 2)
  lack:SetUppercase(true)
  lack:SetLabel(GC.L["Only what I lack"])
  lack:FitLabels({ GC.L["Only what I lack"] }, 96)
  lack:SetScript("OnClick", function() GC.Sniper._ToggleOnlyLack() end)
  setPlainTooltip(lack,
    GC.L["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."])
  f.lackToggle = lack
  -- What AUTO is doing, at the row's right end under the square buttons: two lines in words, each
  -- fitted whole (GC.Sniper._PaintAutoReadout). Parented to the ITEMS chip like the gold line, so they
  -- leave with the Deals chrome. Hovered, they tell their counts (GC.Sniper._AutoTooltip).
  f.readoutTop = Theme.Label(f.boardChips.items, 12)
  f.readoutBottom = Theme.Label(f.boardChips.items, 12)
  for _, fs in ipairs({ f.readoutTop, f.readoutBottom }) do
    fs:SetJustifyH("RIGHT")
    fs:SetWordWrap(false)
    fs:SetTextColor(Theme.color.fgMuted[1], Theme.color.fgMuted[2], Theme.color.fgMuted[3], Theme.color.fgMuted[4] or 1)
    fs:Hide()
  end
  -- Hover only: a click, or the wheel, goes on to what is under it.
  local readoutHit = CreateFrame("Frame", nil, f.boardChips.items)
  readoutHit.readoutOnly = true
  readoutHit:EnableMouse(true)
  if readoutHit.SetMouseClickEnabled then readoutHit:SetMouseClickEnabled(false) end
  readoutHit:SetScript("OnEnter", function(self) GC.Sniper._AutoTipOn(self) end)
  readoutHit:SetScript("OnLeave", function() GC.Sniper._AutoTipOff() if GameTooltip then GameTooltip:Hide() end end)
  readoutHit:Hide()
  f.readoutHit = readoutHit
  GC.Sniper._PaintBoardChips(f)

  -- Deals-only toolbar chrome: setView shows/hides these alongside the scroll/header
  -- toggle it already drives, so Sell/Sold don't sit under a Deals-specific control/session
  -- row that means nothing on their view. See setView's own comment on this field.
  --
  -- `status` is not in this list: setView alone shows it, on Deals only, and clears what the Sell
  -- tab left in it (GC.Sell.Attach in UI/Sell/Frame.lua captures this same `f` as `UI.window`, and
  -- Dock.SetStatus writes its messages through `UI.window.status:SetText` as well as its dock).
  f.dealsChrome = { verifyBtn, fullScanBtn, autoBtn, f.toolbarDivider,
    f.boardChips.commodities, f.boardChips.items, f.sessionText }

  -- Row 4: column headers, sticky above the scroll area.
  f.headerY = boardY - (f.boardRowH + Theme.pad.xs)
  createHeaderRow(f)

  local scrollTop = f.headerY - (CH.HEADER + Theme.pad.xs)
  local scrollBottom = Theme.pad.m

  local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(scroll) end -- no Blizzard arrows beside a kit panel
  scroll:SetPoint("TOPLEFT", f, "TOPLEFT", WIN.CONTENT_LEFT - WIN.ROW_EDGE, scrollTop)
  scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", WIN.ROW_EDGE - WIN.CONTENT_RIGHT_GUTTER, scrollBottom)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta) GC.Sniper._BoardWheel(delta) end)
  -- The rest of the window takes the wheel only while it buys (GC.Sniper._PaintWheel).
  f:SetScript("OnMouseWheel", function(_, delta) GC.Sniper._BoardWheel(delta) end)
  f.scroll = scroll -- D: setView hides/shows this alongside f.headerRow for the Sell tab

  -- Empty-state panel for the deals board, living where the rows would be. Parented to
  -- `scroll` (not `content`) so it shows/hides with the Deals view via setView's existing
  -- scroll:Hide(), and never scrolls (an empty board has nothing to scroll). Driven solely by
  -- GC.Sniper._UpdateEmptyState from refreshRows -- see that function for what it says when.
  local emptyText = Theme.Label(scroll, 12)
  emptyText:SetPoint("TOP", scroll, "TOP", 0, -WIN.ROW_HEIGHT * 2)
  emptyText:SetPoint("LEFT", scroll, "LEFT", Theme.pad.m * 3, 0)
  emptyText:SetPoint("RIGHT", scroll, "RIGHT", -Theme.pad.m * 3, 0)
  emptyText:SetJustifyH("CENTER")
  emptyText:SetWordWrap(true)
  emptyText:SetSpacing(4)
  emptyText:SetTextColor(Theme.color.fgDim[1], Theme.color.fgDim[2], Theme.color.fgDim[3])
  emptyText:Hide()
  f.emptyText = emptyText
  -- Under the words while a WoW: Forever scan runs: the client's own loading ring
  -- (Blizzard_SharedXML's SpinnerTemplate, as Kit/Button's SetBusy turns it). SpinnerMixin plays it
  -- from OnShow, so it starts hidden. A client without the template keeps the words alone.
  local okSpin, spinner = pcall(CreateFrame, "Frame", nil, scroll, "SpinnerTemplate")
  if okSpin and spinner then
    spinner:SetSize(32, 32)
    spinner:SetPoint("TOP", emptyText, "BOTTOM", 0, -16)
    spinner:Hide()
    f.emptySpinner = spinner
  end

  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(math.max(restoreWidth - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER, 1) + 2 * WIN.ROW_EDGE, WIN.ROW_HEIGHT) -- refreshRows() stamps the real height; OnSizeChanged below keeps width live
  scroll:SetScrollChild(content)
  -- The deal the wheel buys next, while it buys (GC.Sniper._PaintWheel).
  f.wheelAim = CreateFrame("Frame", nil, content)
  f.wheelAim:SetFrameLevel(content:GetFrameLevel() + 6)
  Theme.ShapeTexture(f.wheelAim, "OVERLAY", "control", Theme.color.gold, true):SetAllPoints(f.wheelAim)
  f.wheelAim:Hide()

  -- The rows' half of updateHeaderSortIndicators' job (see its comment for the mechanism).
  -- Leaving Deals hides the rows' PARENT (setView hides `scroll`), so every pooled row still
  -- reports IsShown() and setRowDeal's repaint skip -- which exists so a row whose content
  -- never moved isn't rebuilt several times a second -- declines to touch it on the way back.
  -- Its cells are the same one-line FontStrings the headings are, and they come back from a
  -- parent's hide just as blank. Forgetting what each slot last stamped is what makes the
  -- refresh below write every cell again. A pool that is still empty has nothing to restamp
  -- and no scroll child sized for it yet -- the first real render does both.
  f.restampRows = function()
    if #rows == 0 then return end
    for i = 1, #rows do rows[i]._dealSig = nil end
    refreshRows()
  end
  -- T5/M8: the scroll child's WIDTH is the one piece of the grid Blizzard's ScrollFrame widget
  -- requires an explicit size for (unlike every row inside it, which anchors relatively) --
  -- keep it synced to the live content width so a frame resize re-flows the whole grid.
  -- Observed off `f` (the window frame) rather than `scroll` itself (M8): a ScrollFrame that's
  -- currently hidden (e.g. the Sell tab is showing, so `scroll:Hide()` -- see setView) is not
  -- guaranteed to fire its own OnSizeChanged while hidden, which would silently stop the
  -- Deals grid's column-drop from tracking a resize made while looking at Sell. `f` is never
  -- hidden while the window is open, so this fires regardless of which tab is active. The
  -- header's own width tracks the same WIN.CONTENT_LEFT/WIN.CONTENT_RIGHT_GUTTER margins off `f`
  -- directly, so the derived contentWidth here is exactly the header's width too -- one number
  -- feeds the responsive column-drop decision (applyColumnVisibility) for both.
  --
  -- The check panel always shifts the list aside while it is open, and the list drops columns to
  -- fit (computeHidden, WIN.PANEL_ITEM_MIN): it used to overlay any window under 990px and cover
  -- the list's numbers. One function owns every right-edge anchor
  -- (scroll's BOTTOMRIGHT, f.headerRow's TOPRIGHT, verifyBtn's TOPRIGHT) plus the derived
  -- content width, so they can never drift apart -- called from here on every resize, and from
  -- createDialog's OnShow/OnHide whenever the sheet itself appears or disappears.
  local function applyPanelInset(open)
    local w = f:GetWidth() or 0
    local inset = open and (DG.WIDTH + Theme.pad.m) or 0
    f.panelInset = inset
    local right = -(WIN.CONTENT_RIGHT_GUTTER + inset)
    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", f, "TOPLEFT", WIN.CONTENT_LEFT - WIN.ROW_EDGE, scrollTop)
    scroll:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", right + WIN.ROW_EDGE, scrollBottom)
    f.headerRow:ClearAllPoints()
    f.headerRow:SetPoint("TOPLEFT", f, "TOPLEFT", WIN.CONTENT_LEFT, f.headerY)
    f.headerRow:SetPoint("TOPRIGHT", f, "TOPRIGHT", right, f.headerY)
    verifyBtn:ClearAllPoints()
    verifyBtn:SetPoint("TOPRIGHT", right, row2Y)
    local contentWidth = math.max(w - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER - inset, 1)
    content:SetWidth(contentWidth + 2 * WIN.ROW_EDGE)
    applyColumnVisibility(contentWidth, inset > 0)
    -- The AUTO readout and the visit's result follow the square buttons over.
    GC.Sniper._LayoutBoardRow(f)
    GC.Sniper._PlaceVisit(f)
  end
  f.applyPanelInset = applyPanelInset

  -- OnSizeChanged now fully delegates to applyPanelInset (above), which supersedes what this
  -- handler used to do inline (compute contentWidth off `w` alone, content:SetWidth it,
  -- applyColumnVisibility it) -- passing the dialog's live open/shown state re-evaluates the
  -- inset on every resize too, so dragging the window while the panel is open re-flows the list
  -- and its column drops instead of leaving them at whichever width it started on.
  f:SetScript("OnSizeChanged", function(_, w)
    if not w or w <= 0 then return end
    applyPanelInset(dialog ~= nil and dialog:IsShown())
    -- Fix wave (check panel v2 review): the open evidence grid is a fixed-offset block, not
    -- something that reflows with the drawer -- without this, an open grid painted its rows
    -- straight over BUY/CANCEL when the window shrank to the 470 floor (no SetClipsChildren
    -- anywhere), and enlarging again after an F5 refusal needed a manual toggle click.
    -- Re-applies the SAVED preference (not d.detailsOpen, the live flag) on every resize, so a
    -- downsize closes the grid without eating the player's "open" and an upsize reopens it.
    -- detailsQuiet silences applyDetailsState's own F5 refusal status write (see that
    -- function's guard) so a drag-resize doesn't spam "Enlarge the window..." on every pixel.
    GC.Sniper._ApplySavedDetails(dialog)
  end)

  -- E.4 resize grip: a small BOTTOMRIGHT handle sized/positioned to sit in the scrollbar
  -- gutter (WIN.CONTENT_RIGHT_GUTTER) below the scroll frame's own bottom edge, not on top of the
  -- rows. StartSizing("BOTTOMRIGHT") (T5: both axes, not just "BOTTOM") + SetResizeBounds
  -- above are what actually let both width and height change. Created AFTER scroll (whose
  -- built-in scrollbar is a child one level deeper) and explicitly raised past it, so the
  -- grip always wins the corner's mouse-hit test instead of silently losing clicks to the
  -- scrollbar's own down-arrow button.
  local resizeHandle = CreateFrame("Button", nil, f)
  resizeHandle:SetSize(16, 16)
  resizeHandle:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -Theme.pad.xs, Theme.pad.xs)
  resizeHandle:EnableMouse(true)
  resizeHandle:SetFrameLevel(scroll:GetFrameLevel() + 10)
  local grip = resizeHandle:CreateTexture(nil, "OVERLAY")
  grip:SetAllPoints()
  grip:SetColorTexture(Theme.color.gold[1], Theme.color.gold[2], Theme.color.gold[3], 0.35)
  resizeHandle:SetScript("OnMouseDown", function()
    f:StartSizing("BOTTOMRIGHT")
  end)
  resizeHandle:SetScript("OnMouseUp", function()
    f:StopMovingOrSizing() -- persistWindowGeometry runs via the hooksecurefunc above
  end)
  f.resizeHandle = resizeHandle

  table.insert(UISpecialFrames, "GoldCapSniperFrame") -- Escape closes the window

  -- The DEALS key (Bindings.xml's GOLDCAP_SNIPER_STEP) reaches GC.Sniper.StepKey through this
  -- field, as the posting queue's key reaches GoldCapPostNext: Bindings.xml runs as a chunk of its
  -- own with no way into this file but a global. Looked up at call time, so a spec that replaces
  -- GC.Sniper.StepKey reaches the key too.
  f.GoldCapSniperStep = function() return GC.Sniper.StepKey() end
  -- The keys that choose the deal (Bindings.xml's GOLDCAP_DEALS_NEXT/_PREV/_HIDE), the same way.
  f.GoldCapDealsNext = function() return GC.Sniper.MovePick(1) end
  f.GoldCapDealsPrev = function() return GC.Sniper.MovePick(-1) end
  f.GoldCapDealsHide = function() return GC.Sniper.HideKey() end

  -- D: builds the Sell tab's container, hidden, filling the region below the title bar. Sell
  -- and Sold own their toolbars (their own Auto/Scan-equivalent row), so their containers start
  -- where the Deals toolbar starts (row2Y), not below Deals' header row -- Deals is the only
  -- view with a third (column-header) row. The shared invariant across all three views is
  -- horizontal (WIN.CONTENT_LEFT/WIN.CONTENT_RIGHT_GUTTER) plus the bottom edge (scrollBottom);
  -- rowWidth is initial geometry only -- the Sell tab (GC.Sell.Attach, UI/Sell/Frame.lua) keeps
  -- its own responsive column layout current from this same window's OnSizeChanged hook.
  GC.Sell.Attach(f, {
    panelLeft = WIN.CONTENT_LEFT,
    panelRightInset = WIN.CONTENT_RIGHT_GUTTER,
    top = row2Y,
    bottom = scrollBottom,
    rowWidth = restoreWidth - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER,
    rowHeight = WIN.ROW_HEIGHT,
  })

  GC.Sold.Attach(f, {
    panelLeft = WIN.CONTENT_LEFT,
    panelRightInset = WIN.CONTENT_RIGHT_GUTTER,
    top = row2Y,
    bottom = scrollBottom,
    rowWidth = restoreWidth - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER,
    rowHeight = WIN.ROW_HEIGHT,
  })

  GC.Buy.Attach(f, {
    panelLeft = WIN.CONTENT_LEFT,
    panelRightInset = WIN.CONTENT_RIGHT_GUTTER,
    top = row2Y,
    bottom = scrollBottom,
    rowWidth = restoreWidth - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER,
    rowHeight = WIN.ROW_HEIGHT,
  })

  -- WoW: Forever's HERO tab (UI/HeroFrame.lua), over the same region as Sold.
  if GC.Hero and GC.Hero.Attach then
    GC.Hero.Attach(f, {
      panelLeft = WIN.CONTENT_LEFT,
      panelRightInset = WIN.CONTENT_RIGHT_GUTTER,
      top = row2Y,
      bottom = scrollBottom,
      rowWidth = restoreWidth - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER,
      rowHeight = WIN.ROW_HEIGHT,
    })
  end

  -- And its FARM tab (UI/FarmFrame.lua), over the same region.
  if GC.Farm and GC.Farm.Attach then
    GC.Farm.Attach(f, {
      panelLeft = WIN.CONTENT_LEFT,
      panelRightInset = WIN.CONTENT_RIGHT_GUTTER,
      top = row2Y,
      bottom = scrollBottom,
      rowWidth = restoreWidth - WIN.CONTENT_LEFT - WIN.CONTENT_RIGHT_GUTTER,
      rowHeight = WIN.ROW_HEIGHT,
    })
  end

  -- WoW: Forever's BLACKWATER board (UI/SniperBlackwater_Camelot.lua): a third chip, and its own
  -- board over the headings and the rows.
  if GC.Blackwater and GC.Blackwater.Attach then
    GC.Blackwater.Attach(f, {
      panelLeft = WIN.CONTENT_LEFT,
      panelRightInset = WIN.CONTENT_RIGHT_GUTTER,
      top = f.headerY,
      bottom = scrollBottom,
    })
  end

  -- Sniper v3 §3 sniperTabShown/sniperTabHidden: the Sniper is a standalone floating window,
  -- not an AH-internal tab, so "the player returned to it" is just this window's own
  -- Show/Hide -- no separate tab-selection API to hook.
  --
  -- (fix round 1, I4 ruling) Auto runs ONLY while the Sniper window itself is shown -- a
  -- frame that starts hidden and is never shown this session never fires OnHide, so
  -- GC.Sniper.OnAuctionHouseShow/onAutoToggleClick are what seed the "tab" pause reason for
  -- that case (a toggleOn while the window doesn't exist/isn't shown yet); this OnShow is
  -- what always clears it once the window actually appears, whichever path armed it.
  -- resume:search is fed here too (C3/I3), same defensive rationale as the ahClosed feed
  -- below: a stuck "search" reason should never survive the player simply looking at the
  -- Sniper window again, even if Blizzard's own search box never fired OnEditFocusLost.
  f:SetScript("OnShow", function()
    feedAuto("tabShown")
    if GC.Sniper._Board() == "items" then -- the remembered board, see _SetBoard
      feedAuto("pause:items")
      GC.Sniper._PaintBoardReadout()
    end
    feedAuto("resume:search")
    if GC.ForeverScan and GC.ForeverScan.OnWindowShown then GC.ForeverScan.OnWindowShown() end
    updateHeaderSortIndicators() -- heading labels can come back blank after a hide, see its comment
    if view == "deals" then f.restampRows() end -- and so can the row cells under them
    if view == "sold" and GC.Sold and GC.Sold.Show then GC.Sold.Show() end -- the same, for Sold
    if view == "hero" and GC.Hero and GC.Hero.Show then GC.Hero.Show() end -- and for HERO
    if view == "farm" and GC.Farm and GC.Farm.Show then GC.Farm.Show() end -- and FARM
    if GC.AuctionHouseTab and GC.AuctionHouseTab.OnWindowShown then
      pcall(GC.AuctionHouseTab.OnWindowShown)
    end
  end)
  f:SetScript("OnHide", function()
    feedAuto("tabHidden")
    -- Fix batch (stuck-hover freeze): a hidden window never fires the hovered row's own OnLeave
    -- reliably (see clearHover's comment) -- release the pin here too, or that row is stuck
    -- excluded from every future refreshRows() until the exact same screen position is
    -- re-hovered.
    clearHover()
    GC.Sniper.ClearPick()
    if GC.Sell.ReleaseKeys then GC.Sell.ReleaseKeys() end -- SELL's frame and tooltip go too
    -- F2 (whole-branch review): the drawer is now a CHILD of this window frame (createDialog's
    -- own re-host), not a UIParent-anchored sibling -- hiding the window no longer implies
    -- hiding it. Blizzard's engine hides children visually when a parent hides, but does NOT
    -- flip the child's own shown-flag or fire its OnHide -- so without this, reopening the
    -- window would resurrect a stale drawer (no row, stale decision) still reporting IsShown().
    -- Explicit Hide() fires the drawer's own OnHide (abort runs; its row-guard already makes a
    -- second/redundant Hide() a no-op, so this is safe whether or not the drawer was open).
    if dialog then dialog:Hide() end
    -- Closing the DOCKED window (its X, or Escape) must hand the auction house back to
    -- Blizzard's own tab -- see GC.AuctionHouseTab.OnWindowHidden, which no-ops when the
    -- window is not docked or its mode is not the one showing.
    if GC.AuctionHouseTab and GC.AuctionHouseTab.OnWindowHidden then
      pcall(GC.AuctionHouseTab.OnWindowHidden)
    end
  end)

  refreshScanButton(f)
  refreshAutoButton(f) -- (fix round 1, M1) paint the initial label/visual before the very first Show
  return f
end

-- Whether the addon window is up. Read by UI/AuctionHouseTab.lua so the tab it
-- draws on Blizzard's auction house never claims a state the window is not in.
function GC.Sniper.IsWindowShown()
  return frame ~= nil and frame:IsShown()
end

function GC.Sniper.Toggle()
  frame = frame or createFrame()
  if frame:IsShown() then
    frame:Hide()
  else
    frame:Show()
    refreshStaleText() -- B: keep the banner current even if it's been a while since the last AH visit
    -- D: bag counts (and therefore the Sell tab badge) may be stale from whenever the window
    -- was last open -- cheap to recompute on every show regardless of which tab is active.
    GC.Sell.Refresh(nil, true)
    updateSellTabLabel()
  end
  if GC.AuctionHouseTab and GC.AuctionHouseTab.Refresh then
    pcall(GC.AuctionHouseTab.Refresh)
  end
end

-- Docked mode: the window lives inside a host panel on Blizzard's auction house instead of
-- floating -- UI/AuctionHouseTab.lua owns the host and decides when. Docking neutralizes the
-- free-window chrome that would fight a fixed host: the title-bar drag (Theme.TitleBar's
-- OnDragStart checks IsMovable before StartMoving), the resize grip, and geometry
-- persistence (persistWindowGeometry skips a frame whose goldcapDockHost is set -- saving the
-- host's anchors would corrupt the remembered floating geometry). Undocking restores the
-- saved floating geometry the same way createFrame does on load, and leaves the window
-- HIDDEN: it runs when the auction house closes, and a window popping to mid-screen at that
-- moment would be the addon opening itself unasked.
function GC.Sniper.SetDocked(host)
  if host then
    frame = frame or createFrame()
    frame.goldcapDockHost = host
    frame:SetMovable(false)
    if frame.resizeHandle then frame.resizeHandle:Hide() end
    -- Docked chrome: the auction house already shows a "GoldCap" title and its own close
    -- button, and the AH portrait overlaps where our title text sits -- so the window's own
    -- duplicates go. The BAR stays (every content offset hangs from its height); only the
    -- text and the X are the duplicates. The gear moved to the rail (createFrame) and stays
    -- visible there regardless of dock state -- the titlebar's own gear is permanently hidden.
    if frame.titleBar and frame.titleBar.title then frame.titleBar.title:SetText("") end
    if frame.closeBtn then frame.closeBtn:Hide() end
    frame:SetParent(host)
    -- Give up the floating window's own layering (createFrame: HIGH + toplevel). Docked,
    -- this is a CHILD of the host panel and has to stack WITH it -- keeping HIGH would paint
    -- our content over the auction house's own dropdowns and its close button, and keeping
    -- toplevel would yank the whole thing forward on every click inside it.
    frame:SetFrameStrata(host:GetFrameStrata())
    frame:SetToplevel(false)
    -- The AH frame is the window's frame: the shadow would draw over its border and the strip
    -- above its tabs, and a skin's own ring and ornament would be a second frame inside it.
    if frame.windowPanel then frame.windowPanel:SetDocked(true) end
    -- The drawer follows the window up: adopting the host's strata can otherwise land the
    -- window level with a drawer that was pinned one strata above the UNDOCKED window, and
    -- level with is enough for the deals rows to draw through an opaque sheet.
    if dialog and dialog.raiseStrata then dialog.raiseStrata() end
    -- The settings overlay follows for the same reason: it wins on LEVEL inside the window's
    -- own strata, and the engine reassigns child levels when the parent's strata changes.
    if GC.SettingsUI and GC.SettingsUI.Raise then GC.SettingsUI.Raise() end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT")
    frame:SetPoint("BOTTOMRIGHT")
    if frame.rail and frame.rail.SetTopInset then frame.rail.SetTopInset(CH.DOCK_RAIL_INSET) end
    if frame.rail and frame.rail.SetDocked then frame.rail.SetDocked(true) end -- square, as the window
    if not frame:IsShown() then
      GC.Sniper.Toggle() -- the ordinary open path: stale banner, bag counts, the tab badge
    end
  else
    if not frame or not frame.goldcapDockHost then return end
    frame.goldcapDockHost = nil
    frame:Hide()
    frame:SetParent(UIParent)
    -- Back to a window of its own: see createFrame for why both calls are needed.
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    if frame.windowPanel then frame.windowPanel:SetDocked(false) end
    if dialog and dialog.raiseStrata then dialog.raiseStrata() end
    if GC.SettingsUI and GC.SettingsUI.Raise then GC.SettingsUI.Raise() end
    frame:SetMovable(true)
    if frame.resizeHandle then frame.resizeHandle:Show() end
    if frame.titleBar and frame.titleBar.title then frame.titleBar.title:SetText(GC.L["GoldCap Sniper"]) end
    if frame.closeBtn then frame.closeBtn:Show() end
    frame:ClearAllPoints()
    local cfg = GC.db and GC.db.settings and GC.db.settings.sniper
    local saved = cfg and cfg.window
    local restored = false
    if isValidSavedWindow(saved) then
      restored = pcall(frame.SetPoint, frame, saved.point, -- clamped, same as createFrame's restore
        clampWindowOffset(saved.x, UIParent and UIParent:GetWidth()),
        clampWindowOffset(saved.y, UIParent and UIParent:GetHeight()))
    end
    if not restored then
      frame:ClearAllPoints()
      frame:SetPoint("CENTER")
    end
    local width = (saved and type(saved.width) == "number") and clampWindowWidth(saved.width)
      or WIN.FRAME_WIDTH
    local height = (saved and type(saved.height) == "number") and clampWindowHeight(saved.height)
      or WIN.FRAME_HEIGHT
    pcall(frame.SetSize, frame, width, height)
    if frame.rail and frame.rail.SetTopInset then frame.rail.SetTopInset(0) end
    if frame.rail and frame.rail.SetDocked then frame.rail.SetDocked(false) end
  end
  -- Docked, the title strip is the auction house's: the visit's result stays in the toolbar.
  if frame then GC.Sniper._PlaceVisit() end
end

local searchHooksInstalled = false

-- Sniper v3 §3 player-search detection. AuctionHouseFrame doesn't exist until
-- Blizzard_AuctionHouseUI has loaded (first AH visit of the session), so this is called from
-- GC.Sniper.OnAuctionHouseShow -- by which point the AH frame is guaranteed to exist -- and
-- installs its hooks exactly once (searchHooksInstalled), never re-hooking on later visits.
--
-- Detection rule (documented here since Blizzard exposes no "are the live browse/search
-- results the player's own" flag to just read):
--   pause:search  -- fires the instant the player's own search box gains keyboard focus
--                    (about to type their own query): the live browse/search result state
--                    might stop being OUR scan's at any moment.
--   resume:search -- fires when the search box loses focus (AND our own Sniper window is
--                    shown -- window-visible is the closest available proxy for "the
--                    player's attention is back on the addon", since there's no API to ask
--                    "are the current results the player's search or ours"). Resuming is
--                    deliberately conservative for the same reason a resume always re-issues
--                    a FRESH browse query regardless of what's currently live (see
--                    AutoScan.lua): the worst case of resuming "too early" is clobbering
--                    results the player is still reading.
-- A tab change is not a search: it is GC.Sniper._SyncAside's, asked again on every change.
--
-- (fix round 1, C2) `AuctionHouseFrame.SearchBar` may be a plain container Frame whose actual
-- EditBox child is `.SearchBox` -- HookScript("OnEditFocusGained"/"OnEditFocusLost") on
-- anything that isn't an EditBox RAISES, which would abort GC.Sniper.OnAuctionHouseShow
-- mid-function (no ticker, no toggleOn, the window stops auto-opening) since this is called
-- synchronously from inside it. Resolve the actual box, duck-type it, and wrap both hook
-- installs in pcall as belt-and-braces against any client-version shape this wasn't verified
-- against (see the in-game checklist).
local function installSearchHooks()
  if searchHooksInstalled or not AuctionHouseFrame then return end
  searchHooksInstalled = true

  local searchBar = AuctionHouseFrame.SearchBar
  local box = searchBar and (searchBar.SearchBox or searchBar)
  if box and (box.SetFocus or (box.GetObjectType and box:GetObjectType() == "EditBox")) then
    pcall(function()
      box:HookScript("OnEditFocusGained", function()
        feedAuto("pause:search")
        -- GC.AuctionHouseTab is the one place PlayerIsBusy lives -- record this independently
        -- of the FSM pause reason above, which only governs OUR OWN auto-scan and says nothing
        -- about the verify walk or the watch loop.
        if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteSearchFocus then
          pcall(GC.AuctionHouseTab.NoteSearchFocus, true)
        end
      end)
    end)
    pcall(function()
      box:HookScript("OnEditFocusLost", function()
        if frame and frame:IsShown() then
          feedAuto("resume:search")
        end
        -- Unconditional, unlike the feedAuto resume above: PlayerIsBusy must know the player
        -- left the box even when our own window is closed.
        if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteSearchFocus then
          pcall(GC.AuctionHouseTab.NoteSearchFocus, false)
        end
      end)
    end)
  end

  -- A tab change answers at once rather than on the next tick: a Blizzard tab is known by the
  -- time this runs. Another addon's tab (LibAHTab) clears the display mode only after
  -- SetDisplayMode returns, so the tick a moment later is what sees it; the senders are held
  -- from that same moment by PlayerIsBusy either way.
  --
  -- It used to pause Auto as "your search" on any mode but Buy, lifted only by Buy or a fresh
  -- OnShow of this window -- a pause no event lifts while the window floats beside another tab,
  -- and a buy page our own search opened paused it as well.
  if AuctionHouseFrame.SetDisplayMode then
    pcall(hooksecurefunc, AuctionHouseFrame, "SetDisplayMode", function() GC.Sniper._SyncAside() end)
  end
end

function GC.Sniper.OnAuctionHouseShow()
  -- Task 8 fix round 1 M-3: flips first, unconditionally -- everything below (including an
  -- early-return path this function doesn't have today, but might grow) must see the AH
  -- session as live before any of it runs.
  ahOpen = true
  if GC.SessionStats then GC.SessionStats.Begin(GC.Sniper.session, GetTime()) end

  -- B: independent of autoOpen/window visibility -- the chat warning is meant to reach the
  -- player even if they keep the sniper window closed.
  maybeWarnStale()

  -- Build the scanner on the first AH visit regardless of autoOpen, so a later
  -- manual watchlist Live click has one to drive.
  GC.Sniper.scanner = GC.Sniper.scanner or GC.Scanner.New(driver, GC.db.settings.sniper)
  -- A pin persists in SavedVariables across an AH close, but `_liveTargets` does not -- it is
  -- wiped in OnAuctionHouseClosed like every other live claim. Without this call, a pin made
  -- last session (or with Auto off, which is the only other thing that used to reach
  -- _RefreshWatchSet) sits inert until a scan happens to run: nothing polls it. Must come
  -- after the scanner is built just above, or there is nothing for the refresh to Start.
  GC.Sniper._RefreshWatchSet()
  -- Sniper phase 2: same reasoning for the realm poll. Its set comes from SavedVariables (the
  -- pins) and the import (the site watchlist and the region's targets), none of which the AH
  -- session knows about until something asks -- and the first cycle of the visit is the one
  -- that most needs a set to walk.
  GC.Sniper._RebuildKeyTargets()

  -- Sniper v3 §3: the AutoScan ticker only runs while the AH is open (nothing to drive
  -- otherwise -- SendBrowseQuery would silently no-op with no AH session live). This, the
  -- search-detection hooks, and the ahOpened/toggleOn feed below all run regardless of
  -- autoOpen -- toggleOn re-arms the MACHINE here even if autoOpen keeps the window itself
  -- from appearing, but (fix round 1, I4 ruling) Auto never actually SCANS until the window
  -- is shown, since toggleOn's own tab-seed just below re-adds "tab" if it isn't up yet.
  installSearchHooks()
  -- Same guarantee installSearchHooks carries: this runs synchronously inside
  -- this function, so it must not be able to raise. AuctionHouseTab.Install is
  -- pcall-guarded end to end, and pcall'd again here rather than trusted.
  if GC.AuctionHouseTab and GC.AuctionHouseTab.Install then
    pcall(GC.AuctionHouseTab.Install)
  end
  -- The toolbar repaints come LAST in a tick, after everything the tick writes for the board and
  -- the purchase path (WoW: Forever, 3c beta). A repaint reads the buttons it paints, and the
  -- beta's taint log showed this ticker's execution picking taint up at exactly such a read
  -- (refreshVerifyButton) and carrying it, through what the rest of the tick wrote, into a Buy
  -- click that was then blocked. Nothing written after a repaint can carry what a repaint read.
  autoScanTicker = autoScanTicker or C_Timer.NewTicker(0.25, function()
    -- First, so a tab the player has just opened or left counts before the machine moves.
    GC.Sniper._SyncAside()
    autoScan:Tick(GetTime())
    GC.Sniper._AskFullListWhenDue()
    -- Background verification rides the same clock, for the same reason the toolbar buttons do
    -- (below): one place drives it, so it cannot be forgotten by a path that changes state.
    tickAutoVerify()
    -- And so does the one send that has nothing to ride on. A pass start parks until a grant
    -- (Core/BookPass.lua), but AUCTION_HOUSE_THROTTLED_SYSTEM_READY fires when the system
    -- BECOMES ready -- an idle, already-ready client may never fire one, and a pass that never
    -- sends never arms its own watchdog either, so Auto would sit on SCANNING forever. Only
    -- the START is nudged: a pending page always has a browse event behind it, and polling for
    -- pages at 4Hz would be the throttle hammering this addon has been burned by before.
    -- Claimed, not merely asked: with a throttle flag that has stopped changing, driver.isReady
    -- answers true on every one of these four-a-second ticks, and the arbiter below sends
    -- exactly one message per call -- so without the claim this line alone would page the
    -- auction house four times a second. One forced send per window, the Sell tab gets its own.
    if GC.Sniper._bookPass:PendingStart() and driver.isReady()
        and (not driver.claimSend or driver.claimSend()) then
      GC.Sniper.OnThrottleReady()
    end
    -- The Items board's first batch has the same problem as a pass start: with the pass
    -- paused for this board nothing else brings a ready tick, so a batch that could not go at
    -- the moment of the switch (throttle not ready, a page still landing) waited on luck --
    -- thirty seconds in game. Once a second, ask; the helper itself claims the send.
    local now = GetTime()
    if now - (GC.Sniper._keysPokeAt or 0) >= 1 then
      GC.Sniper._keysPokeAt = now
      GC.Sniper._TickKeys()
      -- WoW: Forever: so has a page of Blackwater's list. The ready event it was to ride went to the
      -- player (BUY's quote, a lot held for their press, the search box), and once they are done
      -- nothing else asks there: the read stood still until it was given up three minutes on.
      if GC.ForeverScan and GC.ForeverScan.AtBlackwater and GC.ForeverScan.AtBlackwater()
          and GC.Sniper._bookPass:Wants() and driver.isReady()
          and (not driver.claimSend or driver.claimSend()) then
        GC.Sniper.OnThrottleReady()
      end
    end
    GC.Sniper._TickLeaving()
    -- The repaints, last (see above). Auto and Scan read the machine the tick just drove; the
    -- session readout rides the same clock so a path that changes GC.Sniper.session cannot
    -- leave it stale; HIDDEN and the board chips are painted here rather than by every render
    -- (see refreshRows).
    refreshAutoButton()
    refreshScanButton()
    if refreshVerifyButton then refreshVerifyButton() end -- made with the window, which may not be yet
    GC.Sniper._PaintBoardChips()
    refreshSessionText()
    GC.Sniper._AgeReadout()
    GC.Sniper._ScanLine()
    GC.Sniper._TickAutoReadout()
  end)
  -- Everything a Buy click's own state is written by runs on clocks of its own, never in the tick
  -- above (WoW: Forever, 3c taint fix, round 1). Each C_Timer callback is its own execution and
  -- starts clean in the client; the tick above reads the widest set of fields in the addon --
  -- the Auto machine first, which Blizzard's own AuctionHouseFrame:SetDisplayMode hook feeds, the
  -- verify walk, the scan pass, the toolbar -- and the beta's log caught exactly that execution
  -- tainted. What it wrote, the Buy click read, and the Buy was blocked. The purchase clock reads
  -- only the purchase path's own state; the board clock only the scan's fold.
  GC.Sniper._purchaseTicker = GC.Sniper._purchaseTicker or C_Timer.NewTicker(0.25, function()
    -- A "your price" ring or open still waiting for its row (caps fixes 3e): a row can come on
    -- screen, a dialog close or the player stop using Blizzard's panes with no render to notice,
    -- and every stop-and-open comes from here -- an open writes the buy window's row.
    GC.Sniper._TickCapPings()
    -- The edge where the BUY tab lets go of a purchase -- its confirm answered, its purchase
    -- landed, failed or given up (fix rounds 2-3): BUY's terminal paths hand nothing to this
    -- window, so every armed window is handed Refresh from here.
    GC.Sniper._TickOwedHold()
    -- The last seconds of a quote waiting at Confirm, in both windows (fix round 4, m2). BUY's
    -- repaints its lines, which its Buy/Confirm click reads.
    GC.Sniper._TickConfirmCountdown()
    if GC.Buy and GC.Buy.TickCountdown then GC.Buy.TickCountdown() end
  end)
  -- WoW: Forever: the vendor prices a Deals row waits on load after the fold did, and each one
  -- that lands is a new row (GC.ForeverDeals.Refresh). The rebuild makes the deal tables the Buy
  -- click reads, and the render writes them onto the rows the player clicks. A fold landing
  -- repaints from the scan itself (Core/ForeverScan.lua). Nothing on retail: no fold.
  if isForever() and GC.ForeverDeals and GC.ForeverDeals.Refresh then
    GC.Sniper._boardTicker = GC.Sniper._boardTicker or C_Timer.NewTicker(0.25, function()
      if GC.ForeverDeals.Refresh(time()) then GC.Sniper.OnForeverFold(true) end
    end)
  end
  -- DEALS' NEW marks: the time each row is on the player's screen, on a clock of its own. The
  -- render it asks for when a mark comes off writes the rows a Buy click reads, so it stays out of
  -- the tick above, as the board clock does.
  GC.Sniper._newTicker = GC.Sniper._newTicker or C_Timer.NewTicker(1, function()
    if GC.Sniper._TickNew() then refreshRows() end
  end)
  -- WoW: Forever: BUY in the list's one click (UI/SniperFrame_Camelot.lua): the lot a buy moves under
  -- a still pointer is asked for as a hover would ask, and the mark says when one click buys. Nothing
  -- on retail.
  if GC.Sniper._TickOneClick then
    GC.Sniper._markTicker = GC.Sniper._markTicker or C_Timer.NewTicker(0.1, GC.Sniper._TickOneClick)
  end
  feedAuto("ahOpened")
  GC.Sniper._ClearStaleMailPause()
  if GC.db.settings.sniper.auto then
    feedAuto("toggleOn") -- re-arms Auto across a /reload or the first AH visit of the session; a no-op once already armed
    -- toggleOn always arms with a clean reason set (AutoScan.lua wipes `reasons`), so
    -- re-seed "tab" immediately whenever the window isn't up yet -- autoOpen==false, or this
    -- is the very first AH visit of the session and the frame hasn't been built at all.
    -- Whenever the window DOES appear (immediately below if autoOpen, or later via a manual
    -- GC.Sniper.Toggle()), its own OnShow -> tabShown clears this the normal way.
    if not frame or not frame:IsShown() then
      feedAuto("tabHidden")
    end
    -- (fix wave, I1) Same wipe, same fix as onAutoToggleClick above: a Sell-view pause made
    -- while AUTO was off is otherwise lost on every AH close/reopen, not just a manual toggle.
    if view == "sell" then feedAuto("pause:sell") end
    if view == "buy" then feedAuto("pause:buy") end
  end

  -- autoOpen gates only whether the WINDOW auto-appears. It does NOT auto-start any
  -- scan: Full Scan is the primary mode (one burst on the player's button press), and
  -- the continuous watchlist scan is opt-in via its own Live button -- auto-running it
  -- on every AH visit was the source of the reported AH lag.
  if not GC.db.settings.sniper.autoOpen then return end
  frame = frame or createFrame()
  frame:Show()
  -- Re-show the previous Full Scan's deals if they persisted across the AH close. Buying
  -- re-queries the live price anyway, and a browse scan has no cooldown to wait out, so
  -- there is no reason to force a re-scan every visit -- the player can always press Full
  -- Scan again for fresher data.
  refreshRows()
  refreshStaleText() -- B: refresh on every AH show, not just once at window creation
  -- D: bag counts (mail may have been fetched since the last visit) and the Sell tab badge --
  -- refreshed regardless of which tab is active, same reasoning as GC.Sniper.Toggle() above.
  GC.Sell.Refresh(nil, true)
  updateSellTabLabel()
  if frame.status then
    if mode == "fullscan" and #scanDeals > 0 then
      frame.status:SetText((GC.L["%d deals from your last scan. Full Scan to refresh"]):format(#scanDeals))
    else
      frame.status:SetText(GC.L["Press Full Scan to find deals."])
    end
  end
end

function GC.Sniper.OnAuctionHouseClosed()
  -- Task 8 fix round 1 M-3: flips first, unconditionally -- idempotent across the double-call
  -- this function already has to tolerate (see below), and must be false before
  -- resetAllPurchases/anything else runs so no code below it could observe a stale "AH still
  -- open" read.
  ahOpen = false
  GC.Sniper._wheelLit, GC.Sniper._wheelPassed = nil, nil -- the wheel scrolls again until its button is pressed
  GC.Sniper._PaintWheel()
  GC.Sniper._browseOutAt, GC.Sniper._searchesOut = nil, {} -- nothing is answered once the auction house has closed
  GC.Sniper._naming = nil -- nor a browse by an item's name (GC.Sniper._SendNaming)

  -- Undock the window from the auction house before anything else tears down: the dock host
  -- is a child of the AH frame and is about to vanish with it. Idempotent (SetDocked(nil)
  -- no-ops on an undocked window), so the double-call above is tolerated here too.
  if GC.AuctionHouseTab and GC.AuctionHouseTab.OnAuctionHouseClosed then
    pcall(GC.AuctionHouseTab.OnAuctionHouseClosed)
  end

  -- Wired from both PLAYER_INTERACTION_MANAGER_FRAME_HIDE and AUCTION_HOUSE_CLOSED (their
  -- overlap on a given close is unverified in 12.0.7 -- see in-game checklist), so this must
  -- tolerate being called twice for one AH visit without double-printing or double-crediting.
  stopScanning()
  for i = #GC.Sniper._liveTargets, 1, -1 do GC.Sniper._liveTargets[i] = nil end
  GC.Sniper._liveTracksScanDeals = false
  abortFullScan()
  -- The next visit's board starts over: what it holds when first looked at is not new to the player
  -- (Core/BoardNew.lua). Idempotent, as the double-call needs.
  if GC.BoardNew then GC.BoardNew.Reset() end

  -- Sniper v3 §3: stop driving the machine's clock once there's nothing left for it to
  -- scan -- both idempotent against the double-call this function already has to tolerate.
  if autoScanTicker then
    autoScanTicker:Cancel()
    autoScanTicker = nil
  end
  for _, key in ipairs({ "_purchaseTicker", "_boardTicker", "_newTicker", "_markTicker" }) do
    if GC.Sniper[key] then
      GC.Sniper[key]:Cancel()
      GC.Sniper[key] = nil
    end
  end
  feedAuto("ahClosed")
  -- Defensive: Blizzard's search EditBox isn't guaranteed to fire OnEditFocusLost as part of
  -- the AH frame's own close teardown, and AutoScan.lua's ahClosed handler only ever ADDS the
  -- "ah" pause reason -- it never clears any other reason already set. A "search"/"mail"
  -- reason left stuck true would otherwise silently block Auto forever on every future AH
  -- visit. Whatever the player's own search/mailbox was doing is moot once the AH session
  -- itself is gone. (fix round 1, C3: resume:mail added for symmetry with resume:search.)
  feedAuto("resume:search")
  feedAuto("resume:mail")
  feedAuto("resume:aside")

  local session = GC.Sniper.session
  if session.buys > 0 and not session.till then
    GC.Print((GC.L["session: %d snipes, spent %s, ~%s est. profit"]):format(
      session.buys, GC.Util.CoinText(session.spent), GC.Util.CoinText(GC.SessionStats and GC.SessionStats.Profit(session)
        or session.estProfit)))
    -- Said once. The figures stay up until the next visit begins (GC.Sniper.OnAuctionHouseShow), so what
    -- the visit came to can still be looked at, and shown, with the auction house closed.
    session.till = GetTime()
  end
  -- The AUTO readout goes with the ticker that painted it, and its laps with the visit: the next
  -- one starts with no "of N" and no "last lap" from this one. Its tooltip's clock stops too.
  GC.Sniper._lastPassAt, GC.Sniper._lapPages = nil, nil
  GC.Sniper._PaintAutoReadout()
  GC.Sniper._AutoTipOff()

  resetAllPurchases()
  -- Clears the live/watchlist `deals` map ONLY. A completed full scan's `scanDeals` array is
  -- deliberately left intact and re-renders on the next AH visit -- see OnAuctionHouseShow's
  -- own comment for why (a browse scan has no cooldown, and every buy re-quotes live anyway).
  -- So this is not "a clean slate": what a closed AH guarantees is that no purchase or Sell
  -- state survives (resetAllPurchases above, GC.Sell.Reset below), not that the board is empty.
  --
  -- Except for a player's price-cap row (caps fixes 3g). An ordinary scan row is an aggregate
  -- that any Check re-verifies; a cap row names a lot, drilled live and labelled "your price",
  -- that only this visit vouched for -- carried over, the next visit showed it before its first
  -- pass had looked at anything. Removed before clearDeals renders, with the rings still waiting
  -- for their rows: the announcement memory they would have spent is itself wiped below
  -- (GC.Caps.ForgetAll), so a lot still there next visit is found, and told, afresh.
  for i = #scanDeals, 1, -1 do
    if scanDeals[i].cap then table.remove(scanDeals, i) end
  end
  pendingCapPings = {}
  GC.Sniper._capOpenHold = {}
  clearDeals()
  -- Sniper v3 §3 ping: a HOT listing that pinged this session should be able to ping again
  -- next session even at the exact same price (a fresh AH visit is a fresh judgment of
  -- what's worth flagging) -- see seenHotDeals' own declaration.
  for key in pairs(seenHotDeals) do seenHotDeals[key] = nil end
  -- Final review I4: the cap board-ring's own memory is exactly the same claim about exactly
  -- the same session ("the player has already been told about this lot"), so it ends with the
  -- session too. Kept, a lot announced hours ago stayed silenced for the rest of the login,
  -- and the auction STILL sitting there at the player's own price was the one thing the next
  -- visit never mentioned. Guarded like every other GC.Caps read in this file.
  if GC.Caps then GC.Caps.ForgetAll() end
  -- What the addon worked out for itself is a claim about a live market and does not survive
  -- the session, exactly like a verdict. Pins do: they are a standing instruction, and they
  -- live in SavedVariables.
  for itemID in pairs(GC.Sniper._churn) do GC.Sniper._churn[itemID] = nil end
  GC.Sniper._churnSeq = 0
  for itemID in pairs(GC.Sniper._rangAt) do GC.Sniper._rangAt[itemID] = nil end
  for itemID in pairs(GC.Sniper._lastPrice) do GC.Sniper._lastPrice[itemID] = nil end
  for itemID in pairs(GC.Sniper._lastQty) do GC.Sniper._lastQty[itemID] = nil end
  -- Same reasoning, and the same session boundary: the book is what each item's floor was the
  -- last time we looked, and the drill queue is a list of prices worth a live look. Kept
  -- across the close, the first pass of the next session says nothing about every item whose
  -- price has not moved since -- the one pass that most needs to speak -- and the queue drills
  -- prices nobody has seen for hours. The wide-pass clock is left alone on purpose (see
  -- Core/BookPass.lua's Reset).
  GC.Sniper._bookPass:Reset(GC.Sniper._AtBlackwater())
  -- What the reset carried for the tooltip answers for at most LIM.LIVE_TOOLTIP_SECONDS after the
  -- close: let it go then, rather than at the next close, which may be hours away (final review
  -- M1). Prune drops only rows past the window, so a timer from an earlier close cannot take
  -- a later close's rows, and never the book of a visit open when it fires.
  if C_Timer and C_Timer.After then
    C_Timer.After(LIM.LIVE_TOOLTIP_SECONDS, function() GC.Sniper._bookPass:Prune() end)
  end
  -- The key poll's book is the same kind of claim about the same session (Core/KeyPoll.lua's
  -- own Reset), and a batch that was in flight when the session ended has nothing left to
  -- answer it -- the counters go with it so the next visit's readout counts its own traffic.
  GC.Sniper._keyPoll:Reset()
  -- The caps' own poll too (caps fixes 4a), and its pacing: a new visit's first round goes at once.
  GC.Sniper._capPoll:Reset()
  GC.Sniper._capsLandedAt = nil
  GC.Sniper._capsRoundDoneAt = nil
  GC.Sniper._capsGap = nil
  GC.Sniper._keysOrphan = nil
  GC.Sniper._hoverOwed = nil
  -- The keys the drill searched with go with that book: they were chosen FROM it (see
  -- driver.variantKey), so keeping them past the close would have a read use one session's
  -- variant for a search the next session has not made yet.
  -- Replaced rather than emptied in place: nothing holds a reference to the table itself, every
  -- reader goes through `driver.lastSearchKey[itemID]` at call time.
  driver.lastSearchKey = {}
  GC.Sniper._keysAwaiting = nil
  GC.Sniper._keysBatch = nil
  GC.Sniper._keysOwner = nil
  GC.Sniper._keysThisCycle = 0
  GC.Sniper._keysLastCycle = 0
  GC.Sniper._ForgetItemsVisit()
  for itemID in pairs(GC.Sniper._realmDeals) do GC.Sniper._realmDeals[itemID] = nil end
  for itemID in pairs(GC.Sniper._rareSeen) do GC.Sniper._rareSeen[itemID] = nil end
  -- The Items chip carries that store's own count, and clearDeals above rendered before this
  -- wipe -- without this the chip would still be claiming rows until the next visit's first
  -- render. (The window is going away either way; a control that lies while it is on screen
  -- for one more frame is still a control that lies.)
  GC.Sniper._PaintBoardChips()
  GC.Sniper._drillQueue:Clear()
  GC.Sniper._wideExtras = nil
  -- Same reasoning for background verdicts, and one more: a verdict is a claim about a live
  -- order book, and there is no live order book once the session is gone. scanDeals survives
  -- the close on purpose (see OnAuctionHouseShow) -- its verdicts must not, or the next visit
  -- opens with gold Buy buttons vouched for by a market nobody has looked at since.
  for itemID in pairs(verdicts) do verdicts[itemID] = nil end
  if GC.BoardHold then GC.BoardHold.Clear() end
  refusedCount = 0
  verifyWalkAt = 0
  GC.Sniper._verifySlice = nil
  -- D: abort any in-flight Sell quote walk/post -- neither can safely resume once the AH
  -- session is gone (same reasoning as resetAllPurchases above for the Deals side).
  GC.Sell.Reset()
  if frame then frame:Hide() end
end

-- `/gc board`: the Items board's supply chain in one chat block -- what the key poll has to
-- ask about, whether a batch is out, what would stop the next one, and how many realm rows
-- the store holds. For a live client showing an empty Items board with nothing on screen
-- that says which gate is closed.
-- `/gc purchase`: the commodity purchase state, for the one question the board dump cannot answer
-- -- why a Buy is being refused. Every refusal in onDialogPrimaryClick reads from what is printed
-- here: the shared slot and its age, the attempt in flight and its stage, the tombstone and
-- whether it is confirmed (a confirmed one is never retired on a timer), the record-only
-- stranded confirms, and the requeries still waiting for a result.
-- /gc taint: which of the fields a purchase click reads, or the auction house ticker writes, the
-- client counts as tainted right now (WoW: Forever, 3c beta: a Buy blocked because the ticker's
-- taint reached it). Read-only on purpose -- a typed command may itself run tainted, and a probe
-- that wrote anything could taint what it measures; issecurevariable answers about the field,
-- not about whoever asks. Plain English, like /gc purchase: it is pasted into a bug report.
function GC.Sniper.DebugTaint()
  local check = _G.issecurevariable
  if type(check) ~= "function" then
    GC.Print("taint: this client has no issecurevariable")
    return
  end
  if type(_G.issecure) == "function" then
    GC.Print(("taint: this command itself runs %s"):format(_G.issecure() and "secure" or "TAINTED"))
  end
  local function report(name, owner, key)
    if type(owner) ~= "table" then
      GC.Print(("taint: %s -- not there"):format(name))
      return
    end
    local ok, secure, by = pcall(check, owner, key)
    if not ok then
      GC.Print(("taint: %s -- %s"):format(name, tostring(secure)))
    elseif secure then
      GC.Print(("taint: %s secure"):format(name))
    else
      GC.Print(("taint: %s TAINTED by %s"):format(name, tostring(by)))
    end
  end
  -- What the clocks write: the auction house ticker's own, the purchase clock's, and the toolbar
  -- labels the ticker stamps last.
  report("GC.Sniper._keysPokeAt (ticker)", GC.Sniper, "_keysPokeAt")
  report("verifyBtn.label (ticker, last)", frame and frame.verifyBtn, "label")
  report("autoBtn.label (ticker, last)", frame and frame.autoBtn, "label")
  report("GC.Sniper._lastOwed (purchase clock)", GC.Sniper, "_lastOwed")
  report("GC.Buy._lastWaiting (purchase clock)", GC.Buy, "_lastWaiting")
  -- What a paint reads off the toolbar buttons: written once, when the window was built -- so
  -- TAINTED here means the window itself was built by a tainted execution.
  for _, name in ipairs({ "verifyBtn", "autoBtn" }) do
    local button = frame and frame[name]
    for _, key in ipairs({ "text", "bg", "roundedMargin" }) do
      report(("%s.%s (built)"):format(name, key), button, key)
    end
  end
  -- The board: what a row click reads.
  local boardRow = rows[1]
  report("board rows[1].deal", boardRow, "deal")
  report("board rows[1].deal.itemID", boardRow and boardRow.deal, "itemID")
  -- What a Buy click reads before its protected call.
  report("GC.Buy._owedUntil", GC.Buy, "_owedUntil")
  report("GC.Buy._attempt", GC.Buy, "_attempt")
  local row = dialog and dialog.row
  report("dialog.row", dialog, "row")
  report("row.purchaseStage", row, "purchaseStage")
  report("row.deal", row, "deal")
  report("row.decisionSnapshot", row, "decisionSnapshot")
  report("row.armedBuy", row, "armedBuy")
  local deal = row and row.deal
  report("deal.itemID", deal, "itemID")
  report("deal.isCommodity", deal, "isCommodity")
  local decision = row and row.decisionSnapshot
  report("decision.status", decision, "status")
  report("decision.quantity", decision, "quantity")
  -- Controls: a field GoldCap wrote while loading, and one Auctionator wrote while loading. If
  -- both read secure while the fields above read TAINTED, addon data is not tainted as such in
  -- this client -- something tainted wrote the ones above.
  report("GC.PurchaseCall's Click (GoldCap, at load)", GC.PurchaseCall, "Click")
  report("Auctionator.Constants (Auctionator, at load)", _G.Auctionator, "Constants")
  -- The last purchase click, as GC.PurchaseCall.Click saw it: whether the click began clean,
  -- and whether it was still clean at its protected call.
  local last = GC.PurchaseCall and GC.PurchaseCall.last
  if last then
    local function word(flag)
      if flag == nil then return "unknown" end
      return flag and "secure" or "TAINTED"
    end
    GC.Print(("taint: last purchase click (%s) began %s, called %s"):format(tostring(last.call),
      word(last.enteredSecure), word(last.calledSecure)))
  else
    GC.Print("taint: no purchase click yet this session")
  end
end

function GC.Sniper.DebugPurchase()
  local function s(v) return tostring(v) end
  local now = GetTime()
  local owner = GC.PurchaseSlot and GC.PurchaseSlot.Owner()
  GC.Print(("slot: owner=%s busy=%s"):format(s(owner),
    s(GC.PurchaseSlot and GC.PurchaseSlot.IsBusy() or false)))
  local pending = commodityPurchase
  if pending then
    GC.Print(("attempt: item=%s token=%s stage=%s confirmed=%s wasConfirmed=%s cancelRequested=%s"):format(
      s(pending.itemID), s(pending.token), s(pending.row and pending.row.purchaseStage),
      s(pending.confirmed), s(pending.wasConfirmed), s(pending.cancelRequested)))
  else
    GC.Print("attempt: none")
  end
  local tomb = commodityDraining
  if tomb then
    GC.Print(("tombstone: item=%s token=%s confirmed=%s wasConfirmed=%s age=%ds fenceToken=%s"):format(
      s(tomb.itemID), s(tomb.token), s(tomb.confirmed), s(tomb.wasConfirmed),
      math.floor(now - (tomb.drainingAt or now)), s(tomb.fenceToken)))
  else
    GC.Print("tombstone: none")
  end
  local stranded = 0
  for _ in pairs(GC.Sniper._strandedConfirmed) do stranded = stranded + 1 end
  local waiting = {}
  for itemID in pairs(awaitingRequery) do waiting[#waiting + 1] = s(itemID) end
  local draining = {}
  for itemID in pairs(requeryDraining) do draining[#draining + 1] = s(itemID) end
  GC.Print(("strandedConfirmed=%d awaitingRequery=[%s] requeryDraining=[%s] quiet=%s"):format(
    stranded, table.concat(waiting, ","), table.concat(draining, ","), s(GC.Sniper.IsPurchaseQuiet())))
  for itemID, status in pairs(detachedCommodityStatus) do
    GC.Print(("detached: item=%s token=%s note=%s"):format(s(itemID), s(status.token), s(status.note)))
  end
end

function GC.Sniper.DebugBoard()
  local function s(v) return tostring(v) end
  local poll, pass = GC.Sniper._keyPoll, GC.Sniper._bookPass
  local data = GC.Data or {}
  local targets = data.TargetIds and #data.TargetIds() or -1
  local watch = data.GetWatchlist and #data.GetWatchlist(0) or -1
  local pins = #GC.Sniper._WatchPins()
  GC.Print(("board: %s view=%s mode=%s ahOpen=%s realmRows=%d scanDeals=%d"):format(
    GC.Sniper._Board(), s(view), s(mode), s(ahOpen), GC.Sniper._RealmCount(), #scanDeals))
  -- `owner` matters as much as `keysAwaiting` does: the BUY tab spends the same one batch, so
  -- "a batch is out" on a board that looks stuck is only half an answer without whose it is.
  GC.Print(("poll: targets=%d pending=%s (site targets=%d watchlist=%d pins=%d) keysAwaiting=%s owner=%s batch=%s thisCycle=%s lastCycle=%s"):format(
    poll:Count(), s(poll:HasPending()), targets, watch, pins,
    GC.Sniper._keysAwaiting and (time() - GC.Sniper._keysAwaiting) .. "s ago" or "nil",
    s(GC.Sniper._keysOwner),
    GC.Sniper._keysBatch and #GC.Sniper._keysBatch or "nil",
    s(GC.Sniper._keysThisCycle), s(GC.Sniper._keysLastCycle)))
  -- The caps' own poll (caps fixes 4a): what it asks about, and where it is in its pacing. Ahead of
  -- that, what became of the prices the file carried (caps fixes 5d): the ones held, the ones the
  -- last sync dropped as unreadable or as a repeat of an item already held, and any held price the
  -- poll is not asking about -- none since every cap is polled, and the first thing to look at if
  -- a price never fires.
  local function ago(at) return at and ("%.1fs ago"):format(GetTime() - at) or "nil" end
  local held = GC.Caps and GC.Caps.Count() or 0
  local malformed, repeated = 0, 0
  if GC.Caps and GC.Caps.Dropped then malformed, repeated = GC.Caps.Dropped() end
  -- Follow-up 4: and why it stands still, when it does -- its own rules first (_CapPollPause), then
  -- the player (Blizzard's Buy tab showing their own search, or busy on the auction house), then a
  -- batch already out.
  local tab = GC.AuctionHouseTab or {}
  local paused = GC.Sniper._CapPollPause()
    or (GC.Sniper._BrowseHeldBy() == "other" and "another addon's search on the auction house")
    or (GC.Sniper._BrowseOwned() and "player's own search on Blizzard's Buy tab")
    or (tab.PlayerIsBusy and tab.PlayerIsBusy() and "player busy on the auction house")
    or (GC.Sniper._KeysOutstanding() and "a keys batch is out")
    or "no"
  GC.Print(("caps: held=%d dropped=%d repeated=%d unpolled=%d targets=%d pending=%s landed=%s roundDone=%s window=%s paused=%s"):format(
    held, malformed, repeated, math.max(0, held - GC.Sniper._capPoll:Count()),
    GC.Sniper._capPoll:Count(), s(GC.Sniper._capPoll:HasPending()),
    ago(GC.Sniper._capsLandedAt), ago(GC.Sniper._capsRoundDoneAt), s(GC.Sniper.IsWindowShown()), paused))
  -- Final review S2 (iii): how long the last cap batches took to answer, or why each was given up.
  GC.Print(("cap batches: size=%d last=[%s]"):format(LIM.CAPS_BATCH_SIZE,
    table.concat(GC.Sniper._capBatchLog or {}, ", ")))
  GC.Print(("gates: paging=%s passWants=%s fullBrowse=%s playerBusy=%s prewarm=%s quiet=%s apiReady=%s"):format(
    s(pass:IsPaging()), s(pass:Wants()),
    s(C_AuctionHouse and C_AuctionHouse.HasFullBrowseResults and C_AuctionHouse.HasFullBrowseResults()),
    s(GC.AuctionHouseTab and GC.AuctionHouseTab.PlayerIsBusy and GC.AuctionHouseTab.PlayerIsBusy()),
    s(prewarmAttempt ~= nil), s(GC.Sniper.IsPurchaseQuiet()),
    s(C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady and C_AuctionHouse.IsThrottledMessageSystemReady())))
  -- Whole-market coverage: the sniper's supply chain -- how many items carry facts at all, how deep
  -- the drill queue is, how many hits it let go undrilled and how many of those the book pass
  -- reported again, how long the last pass took, and how the contended slots split. lost, rehits
  -- and drillShare count since /reload: closing the auction house does not reset them.
  local share, lastPass = GC.Sniper._drillShare, GC.Sniper._lastPass
  GC.Print(("sniper: facts=%d queue=%d lost=%d rehits=%d lastPass=%s drillShare=%d/%d"):format(
    data.FactItemIds and #data.FactItemIds() or 0,
    GC.Sniper._drillQueue:Depth(), GC.Sniper._drillQueue:LostCount(), pass:Rehits(),
    lastPass and ("%s %ds/%d pages"):format(tostring(lastPass.kind), math.floor(lastPass.seconds or 0),
      lastPass.pages or 0) or "none",
    share.drills, share.drills + share.pages))
  -- Every auction-house query the addon sent in the last minute, by sender (GC.Util.NoteSend), and
  -- what the slot rules are working with: the hot items and the caps just found cheap.
  if GC.Util and GC.Util.SendsLine then
    GC.Print(("queries: %s hot=%d cheapCaps=%d"):format(GC.Util.SendsLine(),
      GC.Sniper._hot and GC.Sniper._hot:Count() or 0, GC.Sniper._cheapCaps and GC.Sniper._cheapCaps:Count() or 0))
  end
  local reasons = {}
  for r in pairs(autoScan:PauseReasons()) do reasons[#reasons + 1] = r end
  GC.Print(("auto: state=%s reasons=[%s] pendingStart=%s busy: posting=%s buying=%s otherTab=%s searching=%s browsing=%s ownSearchShown=%s otherAddonSearch=%s"):format(
    autoScan:State(), table.concat(reasons, ","), s(pass:PendingStart()),
    s(tab.PlayerIsPosting and tab.PlayerIsPosting()), s(tab.PlayerIsBuying and tab.PlayerIsBuying()),
    s(tab.PlayerIsUsingAnotherTab and tab.PlayerIsUsingAnotherTab()), s(tab.PlayerIsSearching and tab.PlayerIsSearching()),
    s(tab.PlayerIsBrowsing and tab.PlayerIsBrowsing()), s(GC.Sniper._BrowseHeldBy() == "browse"),
    s(GC.Sniper._BrowseHeldBy() == "other")))
  if GC.Util and GC.Util.TraceDump then
    local t = GC.Util.throttleStats
    GC.Print(("throttle events: queued=%d dropped=%d ready=%d forcedSends=%d"):format(t.queued, t.dropped, t.ready, t.forced))
    for _, line in ipairs(GC.Util.TraceDump(40)) do GC.Print(line) end
  end
end
