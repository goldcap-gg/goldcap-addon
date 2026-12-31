local _, GC = ...

-- The BUY tab: one shopping run at a time, rendered as "what do I still need, what have I
-- already got, what should the rest cost". The arithmetic is entirely Core/BuyRun.lua's --
-- this file owns only the picking of the run, the four things the client alone can answer
-- (bag counts, market value, the price cap setting, the free-line limit), and the drawing.
--
-- Buying (BUY 2.0) is pick, press, press: a left click on a row picks its line for the dock at
-- the foot of the tab and quotes it against the live commodity book (the ticker quotes the line
-- the dock lands on by itself), the dock's one button starts the purchase for exactly that
-- quantity, and a second press confirms the price the server came back with. Both protected
-- C_AuctionHouse calls are reached ONLY from the player's own hardware click on that button or
-- the Enter key (the addon's engineering notes' "Protected actions"), which
-- spec/buy_purchase_wiring_spec.lua pins against this file's source text. A hover explains a line
-- and, after a short rest, reads its book for the tooltip -- never for a purchase.
--
-- Presentation is the Sold tab's (UI/SoldFrame.lua): one COLUMNS table driving both the
-- header row and every pooled row, zebra/hover through the engine's own HIGHLIGHT layer. Its
-- three columns are as wide as what they hold in the player's language (fitColumns), and a name
-- that does not fit wraps. Duplicated rather than shared -- as Sold duplicates it from Deals --
-- because these locals do not cross files.
GC.Buy = {}

local Theme
local container, content
local rows = {}
local geometry
local band

-- The BuyRun object for the run currently on screen (nil until one is picked), the
-- `updatedAt` of the AppRuns run it was built from (see ensureRun), and the itemID -> count
-- map the bags half of `haveOf` reads. Module-local so the whole file agrees on one answer.
local current, currentUpdatedAt
local bagStock = {}

-- The walk covers exactly the bags: the backpack and the five carried bags. The banks are
-- counted too (haveOf below) but never walked -- a bank has no container to walk until it is
-- opened -- so they are asked of the client's own count API instead.
local BUY_BAGS = { 0, 1, 2, 3, 4, 5 }

-- Not a translatable string: a glyph standing in for a number nobody has measured yet.
local DASH = "-"

local BD = {
  HEADER_H = 16,    -- column header row height, matches Deals' CH.HEADER
  -- How long a NOW price is allowed to stand before this tab asks again. Twenty seconds is
  -- the shopping rhythm, not a network budget: the batch costs one throttled message, and a
  -- player working down a run is buying a line every ten to thirty seconds, so anything much
  -- longer has them clicking BUY against a price the board learned two purchases ago.
  REFRESH_SECONDS = 20,
  -- Blizzard's hard ceiling for one SearchForItemKeys call (Core/KeyPoll.lua's MAX_BATCH); a
  -- run longer than this loses its tail rather than disconnecting the client.
  MAX_KEYS = 100,
  -- How long a quote may stand before a click has to ask again. Much shorter than the board's
  -- twenty seconds on purpose: NOW is a number to read, a quote is a number to SPEND, and the
  -- ladder a purchase is planned against goes stale the moment somebody else buys off it.
  QUOTE_SECONDS = 10,
  -- How long a quote waits for the client to hold the item's details (keyInfoIn) before it goes
  -- without them, as it did before it waited: a client that never sends them still gets asked.
  DETAILS_SECONDS = 3,
  -- How long to wait for the client to answer a started purchase before giving the shared slot
  -- back. A commodity purchase that produces no terminal event would otherwise hold the slot
  -- for GC.PurchaseSlot.MAX_SECONDS with the board saying nothing.
  WATCHDOG_SECONDS = 10,
  -- The same fail-safe for the two stages that are waiting on a person rather than on the
  -- server: longer, because reading a price and clicking is a human act. It is NOT what keeps
  -- the attempt inside GC.PurchaseSlot.MAX_SECONDS -- these timers are armed from now, so a
  -- click at t+19 would be watched until t+39 against a claim stamped at t. armStall re-stamps
  -- the claim on every arming, which is what actually holds the two together.
  CONFIRM_SECONDS = 20,
  -- How long a Start cancelled before the server answered it keeps the shared slot, waiting for
  -- that answer to arrive and be swallowed (final money review I1): the Sniper's own bound for the
  -- same wait, LIM.DRAIN_TIMEOUT_SECONDS, and like every hold here inside the claim's life.
  DRAIN_SECONDS = 20,
  -- The last seconds of a quote the CONFIRM button counts down (fix round 4): Blizzard's own buy
  -- dialog shows them from ten (REMAINING_QUOTE_DURATION_THRESHOLD).
  COUNTDOWN_SECONDS = 10,
  -- Deep commodity books run to thousands of price levels and a purchase only ever walks as far
  -- as the cap lets it; the same bound UI/SniperFrame.lua's commodityBook uses.
  MAX_LEVELS = 60,
  LOG_LINES = 20,
  -- How long a stranded confirm is worth keeping. GC.Sniper's _strandedConfirmed uses the same
  -- ten minutes for the same reason: long enough for a server that is merely slow, short enough
  -- that a record cannot still be sitting there when an unrelated purchase of the same item
  -- turns up and gets credited with it.
  STRANDED_SECONDS = 600,
  -- How long the band says a run's plan was recomputed on the site. A day: long enough that a
  -- player who logs in once between sessions still reads it, short enough that it is news.
  NOTICE_SECONDS = 86400,
  -- The next-purchase dock at the foot of the tab: the item on one line, what it costs on the
  -- next, one button that buys. DOCK_H is its least height; it grows to whatever its two lines
  -- need once they wrap (layoutDock). Its buttons are as wide as their labels in the player's
  -- language (fitButton), never less than these.
  DOCK_H = 56,
  DOCK_BUY_MIN_W = 96,
  DOCK_SECOND_MIN_W = 72,
  -- YOUR CAP's least width, and the content widths from which the dock has room for it and for
  -- COST beside the buttons (narrower, the rows say both).
  DOCK_CAP_W = 88,
  DOCK_CAP_MIN = 520,
  DOCK_WIDE = 640,
  -- How long a read of a line's book is still worth drawing (the tooltip's ladder, PRICE EACH, the
  -- dock's sub-line). Much longer than QUOTE_SECONDS: this is a number to read, not one to spend,
  -- and what a click spends is still only a fresh quote of the line's own (planBuyClick).
  LADDER_SECONDS = 60,
  -- How long the pointer has to rest on a row before its tooltip asks the auction house for the
  -- line's book (lookLine): long enough that sweeping the cursor down the list asks nothing.
  LOOK_DWELL_SECONDS = 0.35,
  -- The search box and the filter, in a row of their own under the band: shown for a run longer
  -- than TOOLS_MIN_LINES, or while either is in use -- a short list is read at a glance.
  TOOLS_H = 26,
  TOOLS_MIN_LINES = 8,
  -- A line is a glass card, the Sell tab's (UI/Sell/Row.lua): ROW_H its least pitch, ROW_GAP
  -- between two cards, ROW_PAD above and below what it says, ICON its item's icon. Its name and the
  -- line under it, and each figure and the line under it, sit either side of the card's middle; a
  -- name that wraps grows the card. CELL_RIGHT is how far the figures stand in from its right edge
  -- (the card's inset and its padding), which the headings keep too. A group's heading (TO BUY, TO
  -- CRAFT, AT A VENDOR, BOUGHT) is SECTION_H tall.
  ROW_H = 56,
  ROW_GAP = 4,
  ROW_PAD = 8,
  ICON = 30,
  CELL_RIGHT = 12,
  SECTION_H = 30,
  -- The list picker, a card at the left of the toolbar: its name, how much is bought, a bar.
  PICKER_MIN_W = 180,
  PICKER_MAX_W = 280,
  PICKER_H = 40,
  -- A window at least this wide (undocked and dragged wide) lists the player's lists in a column
  -- of its own on the left, LISTS_W across.
  WIDE_MIN = 880,
  LISTS_W = 196,
  -- BUY 2.0 week 2: the most rows of a lot line's search this tab reads (the Buyout sort puts the
  -- cheapest first, so the first page holds every lot a press could buy).
  MAX_LOTS = 100,
  -- How many other variants one read may arm when the armed one has sold out from under it.
  MAX_REARMS = 3,
  -- ...and for a line that names its versions (the HERO tab's): a browse variant not read yet may
  -- turn out to be another version once its own key answers, and the next one is armed then.
  MAX_REARMS_PINNED = 8,
}

-- When the last batch's answer landed. Zero means "never", which is what makes the first ask
-- on Show() free. Advanced by FoldRefresh alone, not by the send: a batch the client swallowed
-- leaves this where it was, so the next tick retries instead of waiting out a refresh window
-- for prices that never arrived.
local lastRefreshAt = 0
-- The last quote per item: what the cheapest lots actually add up to, kept BD.QUOTE_SECONDS so
-- the COST cell does not snap back to the floor estimate the moment the cursor leaves the row.
local quotes = {}

-- One purchase attempt at a time, addon-wide, and it lives on GC.Buy rather than on a row:
-- rows are pooled and repainted, so a row holding the attempt would hand it to whatever line
-- the next render happened to put at that index. `stage` is the whole machine --
--
--   quoting -> quoted -> started -> confirm -> confirming -> (cleared, on success)
--                           |          |
--                           |          +-> requote   the server's price left the line's cap
--                           +-> failed | expired
--
-- -- and every terminal handler checks it before acting, because a commodity event carries no
-- attempt id (Core/PurchaseSlot.lua) and Core/Init.lua routes one here on ownership alone.
-- `_focus` is the line Enter would buy; `_log` is the last BD.LOG_LINES attempts, for `/gc buy`.
GC.Buy._attempt = nil
GC.Buy._focus = nil
GC.Buy._log = {}

-- What outlives an attempt: confirms that reached the server and were then given up on (see
-- retireStalled). The success may still be coming, and when it does this is the only record of
-- what was bought and for how much -- GC.Sniper keeps exactly such a table, for exactly this, in
-- _strandedConfirmed. Keyed by itemID, because a player can strand one line and carry on down the
-- run: a single slot let the second strand overwrite the first, and the first one's late success
-- was then booked as the wrong item at the wrong price. Good for the auction house session that
-- made it and no longer -- a late event cannot cross a session boundary.
--
--   itemID -> { qty, total, runCode, have, at, session }
--
-- `have` is what the bags and the banks held of the item at the moment it was stranded
-- (carriedOf: HAVE less the mailbox): the warning on that line lifts when that number moves,
-- which is exactly what a delivery that really happened does to it.
GC.Buy._stranded = {}
-- The same for a gear line's bid (BUY 2.0 week 2): a PlaceBid whose answer did not come -- the
-- watchdog gave up, the auction house closed on it, or an error arrived that could be another
-- request's -- keyed by the auctionID its late AUCTION_HOUSE_PURCHASE_COMPLETED will name, so it is
-- booked exactly once. Unlike a commodity event that completion names its auction, so a record is
-- good across an auction house close and reopen too, for BD.STRANDED_SECONDS.
--
--   auctionID -> { itemID, total, runCode, itemKey, have, at }
GC.Buy._bidStranded = {}
local sessionToken = 0

-- Bumped per attempt so a watchdog armed for one purchase cannot retire the next, per recorded
-- purchase so two identical buys in the same second are still two acquisitions, and per ledger
-- row for the same reason -- a buy has no natural dedupe key.
local attemptSeq, acquisitionSeq, ledgerSeq = 0, 0, 0

-- The stages in which the client is holding a purchase of ours: no second attempt may start,
-- no hover may replace the quote, and the passive capture in Core/PurchaseCapture.lua must
-- stand down (GC.Buy.OwnsCommodityPurchase below).
local function inFlight(attempt)
  local stage = attempt and attempt.stage
  return stage == "started" or stage == "confirm" or stage == "confirming" or stage == "bidding"
end

local function setColor(fontString, color)
  if fontString and color then
    fontString:SetTextColor(color[1], color[2], color[3], color[4] or 1)
  end
end

-- Money in the game's own coins, gold grouped in thousands (GC.Util.Money, the Sell tab's): nothing
-- on this tab cuts its text, so an icon escape is never cut mid-escape. A missing figure is DASH.
local function formatAmount(amount)
  if amount == nil then return DASH end
  return GC.Util.Money(amount)
end

-- A price beside the cap it is weighed against: written whole, copper and all, when the two would read
-- the same without it ("the cheapest is 1g 50s, your cap is 1g 50s", owner's recording, 22.12).
function GC.Buy._Apart(amount, other)
  local text = formatAmount(amount)
  if amount and other and amount ~= other and text == formatAmount(other) then return GC.Util.CoinText(amount) end
  return text
end

-- Money as plain text, for a list the player copies out of the game. formatAmount's coins are
-- icon ESCAPES: they draw beautifully in a FontString and come out of an EditBox as
-- |TInterface\MoneyFrame\UI-CopperIcon:0|t.
local function plainAmount(amount)
  if type(amount) ~= "number" then return "" end
  local gold = math.floor(amount / 10000)
  local silver = math.floor((amount % 10000) / 100)
  local copper = amount % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = gold .. "g" end
  if silver > 0 then parts[#parts + 1] = silver .. "s" end
  if copper > 0 or #parts == 0 then parts[#parts + 1] = copper .. "c" end
  return table.concat(parts)
end

-- BUY 2.0's three columns: the item and how many are left to buy (the flex column), what one
-- unit costs, and what the rest of the line costs. A line that is not simply ready to buy says
-- why in one word across the two price columns instead (row.status). `w` is each fixed column's
-- least width; fitColumns widens it to whatever its heading and its cells need in the player's
-- language, so nothing in them is ever cut short.
local COLUMNS = {
  { key = "item",  flex = true },
  { key = "price", w = 72, num = true, size = 12, bold = true },
  { key = "cost",  w = 84, num = true, size = 12, bold = true },
}

-- Already uppercase in the key, and never passed through :upper() -- Lua's upper is byte-wise
-- and would leave every non-ASCII letter in a translated heading alone, coming back half-cased.
-- Keys, not translations: this table is built at FILE SCOPE and GC.L only resolves once
-- ApplyLocale has run at ADDON_LOADED, so headerText() below looks up where the header is
-- actually built.
-- @localised-keys: literals in this table ARE GC.L keys; see the comment above for why the
-- lookup happens where the table is read rather than where it is built. The table has to close
-- with a `}` on its own line -- that is where the spec's scanner stops.
local HEADER_TEXT = {
  item = "ITEM", price = "PRICE EACH", cost = "COST",
}
local function headerText(key) return GC.L[HEADER_TEXT[key] or ""] end

-- The filter's choices, in GC.BuyView.FILTERS' order.
-- @localised-keys: literals in this table ARE GC.L keys, looked up where the filter is drawn.
-- The table closes with a `}` on its own line.
local FILTER_LABEL = {
  all = "All", buy = "To buy", over = "Over cap", vendor = "At a vendor", craft = "To craft",
  done = "Bought", skipped = "Skipped",
}

-- The width a fixed column is drawn at this render (fitColumns), or its least.
local function columnWidth(col)
  return (band and band.colW and band.colW[col.key]) or col.w
end

-- Anchors every fixed COLUMNS entry's RIGHT edge right-to-left off `host`'s own RIGHT edge (in by
-- BD.CELL_RIGHT, where a card's figures stand) at its fitted width; returns the flex ("item")
-- column's anchor pair. The same shape as SniperFrame's anchorColumns, less its column drop: three
-- columns never drop.
local function anchorColumns(host, cellFor)
  local prev, prevPoint = host, "RIGHT"
  local flexAnchor
  for i = #COLUMNS, 1, -1 do
    local col = COLUMNS[i]
    if col.flex then
      flexAnchor = { frame = prev, point = prevPoint }
    else
      local cell = cellFor(col)
      cell:ClearAllPoints()
      cell:SetWidth(columnWidth(col))
      if prevPoint == "RIGHT" then
        cell:SetPoint("RIGHT", prev, "RIGHT", -BD.CELL_RIGHT, 0)
      else
        cell:SetPoint("RIGHT", prev, "LEFT", -Theme.pad.s, 0)
      end
      prev, prevPoint = cell, "LEFT"
    end
  end
  return flexAnchor
end

-- The two price columns together, the gap between them included: the width a row's status word
-- has, and what the item column leaves room for.
local function priceArea()
  local sum, n = 0, 0
  for _, col in ipairs(COLUMNS) do
    if not col.flex then sum, n = sum + columnWidth(col), n + 1 end
  end
  return sum + math.max(0, n - 1) * Theme.pad.s
end

local createRow, layoutRow, headerLayout

-- ---------------------------------------------------------------------------
-- The run, and what only the client knows about it
-- ---------------------------------------------------------------------------

local function settings()
  local db = GC.db
  local s = type(db) == "table" and db.settings or nil
  local sniper = type(s) == "table" and s.sniper or nil
  return type(sniper) == "table" and sniper or nil
end

-- The caps a run menu offers. Whole percents of the run's own reference price, coarse on
-- purpose: this is a decision about how much of a hurry the player is in, not a dial.
local CAP_CHOICES = { 100, 110, 120, 130, 150, 200, 300 }

-- The global cap from Settings, clamped at the READ. UI/SettingsFrame.lua bounds the box on
-- commit, which says nothing about what is already in SavedVariables: a hand-edited file, or one
-- written before the bound existed, hands this a 900 that would quietly triple the cap every
-- purchase is judged against -- and a non-number would error inside Refresh() on every render,
-- taking the whole tab down.
local function globalCapPct()
  local sniper = settings()
  local value = tonumber(sniper and sniper.buyCapPct)
  if not value then return 130 end
  return math.max(100, math.min(300, math.floor(value)))
end

-- The cap this run is actually judged against: its own if it has been given one, the global
-- otherwise. Same clamp, for the same reason.
local function runCapPct(code)
  local db = GC.db
  local caps = type(db) == "table" and db.runCaps or nil
  local value = type(caps) == "table" and code and tonumber(caps[code]) or nil
  if not value then return globalCapPct() end
  return math.max(100, math.min(300, math.floor(value)))
end

local function setRunCapPct(code, pct)
  local db = GC.db
  if type(db) ~= "table" or type(code) ~= "string" or code == "" then return end
  if type(db.runCaps) ~= "table" then db.runCaps = {} end
  db.runCaps[code] = pct
end

-- The lines of a run the player has chosen to craft instead of buy: GC.db.runSplits[code][itemID].
-- Beside the run rather than on it, for the same reason the cap is (see the DRIVER below): a run
-- from the companion is replaced wholesale on every sync. Only ever CREATES the tables when a
-- write needs them -- the read runs on every render, and an empty table written per run code
-- would be SavedVariables growing a row for every run the player ever opened.
local function splitsFor(code, create)
  local db = GC.db
  if type(db) ~= "table" or type(code) ~= "string" or code == "" then return nil end
  if type(db.runSplits) ~= "table" then
    if not create then return nil end
    db.runSplits = {}
  end
  local set = db.runSplits[code]
  if type(set) ~= "table" then
    if not create then return nil end
    set = {}
    db.runSplits[code] = set
  end
  return set
end

-- Marks one line of a run as crafted rather than bought, or clears it. Clearing REMOVES the
-- entry rather than storing false, so a line the player put back leaves nothing behind in
-- SavedVariables to explain later -- the same rule SetArchived follows.
local function setSplit(code, itemID, split)
  local set = splitsFor(code, split and true or false)
  if not set then return end
  set[itemID] = split and true or nil
end

-- The player's own price for one line of a run: GC.db.runLineCaps[code][itemID] = copper per unit.
-- Beside the run, not on it, for the reason the splits are (a companion sync replaces the run
-- wholesale), and created only when a write needs it, for the reason splitsFor gives.
local function lineCapsFor(code, create)
  -- A result opened from the BUY search (UI/BuySearch.lua) keeps the player's price for it for this
  -- session only: it is on no list, and nothing of it is stored.
  if GC.BuySearch and GC.BuySearch.IsCode(code) then return GC.BuySearch._caps end
  local db = GC.db
  if type(db) ~= "table" or type(code) ~= "string" or code == "" then return nil end
  if type(db.runLineCaps) ~= "table" then
    if not create then return nil end
    db.runLineCaps = {}
  end
  local set = db.runLineCaps[code]
  if type(set) ~= "table" then
    if not create then return nil end
    set = {}
    db.runLineCaps[code] = set
  end
  return set
end

-- Stores the player's price for a line, or clears it (nil): a cleared cap leaves nothing behind.
local function setLineCap(code, itemID, copper)
  local set = lineCapsFor(code, copper ~= nil)
  if not set then return end
  set[itemID] = (type(copper) == "number" and copper > 0) and math.floor(copper) or nil
end
GC.Buy._SetLineCap = setLineCap -- spec seam

-- Lines skipped for this session (the dock's Skip, the row menu): GC.Buy._skipped[code][itemID].
-- Session only, on purpose -- the dock says "skipped for this session, it stays on the list".
GC.Buy._skipped = {}
local function isSkipped(line)
  local code = current and current:Code()
  local set = code and GC.Buy._skipped[code]
  return (set and line and set[line.id]) and true or false
end
local function setSkipped(itemID, on)
  local code = current and current:Code()
  if not code then return end
  GC.Buy._skipped[code] = GC.Buy._skipped[code] or {}
  GC.Buy._skipped[code][itemID] = on and true or nil
end

-- The run on screen as the STORE holds it. `current` is the arithmetic object built from it, and
-- the three things the site says ABOUT a run -- it is an alert group's hits, somebody else owns
-- it, it came from a plan -- live on the stored run rather than on the object.
local function shownRunData()
  if not (current and GC.AppRuns and GC.AppRuns.Get) then return nil end
  return GC.AppRuns.Get(current:Code())
end

-- An alert group's live hits: its lines' caps are the group's own target prices, set on
-- goldcap.gg, so nothing here offers to move them.
local function alertRun()
  local shown = shownRunData()
  return shown ~= nil and shown.k == "alert"
end

-- What the site last changed about this run, for as long as it is still news. Written by
-- Core/AppRuns.lua's Adopt when a run it already had came back with different lines; a recompute
-- that only moved a quantity has nothing to count, and says so without the figures rather than
-- with two zeroes.
local function noticeText(code)
  local db = GC.db
  local notices = type(db) == "table" and db.runNotices or nil
  local notice = (type(notices) == "table" and code) and notices[code] or nil
  if type(notice) ~= "table" then return nil end
  local at = tonumber(notice.at)
  if not at or (time() - at) >= BD.NOTICE_SECONDS then return nil end
  local added, removed = tonumber(notice.added) or 0, tonumber(notice.removed) or 0
  if added == 0 and removed == 0 then return GC.L["plan updated on goldcap.gg"] end
  return (GC.L["plan updated on goldcap.gg · +%d -%d lines"]):format(added, removed)
end

-- Bag stock, from the same C_Container walk GC.SellBags.Scan uses. The classify
-- hook is deliberately NOT Sell's: Sell has to tell a commodity from a bonus-id bearing item
-- because it posts them differently, and returns nil -- dropping the stack -- when it cannot.
-- This tab only ever asks "how many of item N am I already carrying", so it keys on the item id
-- alone; borrowing Sell's rule would silently under-count every stack the auction house API has
-- not classified yet and send the player shopping for what is already in the bag.
local function scanBags()
  bagStock = {}
  if not GC.BagStock then return end
  local entries = GC.BagStock.Scan({
    numSlots = function(bag)
      return C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerNumSlots(bag) or 0
    end,
    itemInfo = function(bag, slot)
      if not (C_Container and C_Container.GetContainerItemInfo) then return nil end
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if type(info) ~= "table" then return nil end
      return {
        itemID = info.itemID, stackCount = info.stackCount,
        -- isBound is deliberately dropped, not forwarded. GC.BagStock.Scan skips a bound stack
        -- because the auction house refuses to POST it (Core/BagStock.lua) -- a Sell rule. This
        -- tab asks a different question: a soulbound reagent sitting in the bags is still a
        -- reagent the player does not have to buy, and crafting does not care how it got bound.
        -- Forwarding the flag made HAVE under-count and sent the player shopping for what they
        -- were already carrying.
        isBound = nil,
        hasNoValue = info.hasNoValue, itemName = info.itemName,
        hyperlink = info.hyperlink
          or (C_Container.GetContainerItemLink and C_Container.GetContainerItemLink(bag, slot)) or nil,
      }
    end,
    classify = function(itemID) return ("buy:%d"):format(itemID), nil end,
  }, BUY_BAGS)
  -- Folded into itemID -> count here, once per scan, rather than re-walked per line: `haveOf`
  -- is called for every line of every Refresh(), and a run is dozens of lines long.
  for _, entry in ipairs(entries) do
    bagStock[entry.itemID] = (bagStock[entry.itemID] or 0) + (entry.quantity or 0)
  end
end

-- The count the client keeps for an item across everything the flags ask about. Two shapes of
-- the same call: modern clients carry it on C_Item, older ones as a bare global. Neither, or one
-- that throws, answers nil -- the caller then keeps the bags rather than losing them.
local function itemCount(itemID, includeBank, includeReagentBank, includeAccountBank)
  local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
  if type(fn) ~= "function" then return nil end
  local ok, count = pcall(fn, itemID, includeBank, false, includeReagentBank, includeAccountBank)
  if not ok or type(count) ~= "number" then return nil end
  return count
end

-- Everything the player owns minus what they are carrying: the character bank, the reagent bank
-- and the warband bank together. Subtracted rather than asked for directly because the client
-- has no "bank only" question, and floored at zero because two counts taken a moment apart can
-- disagree -- a negative here would take stock out of the bags the walk just found.
--
-- Known limit: the client only knows what a bank holds once that bank has been opened on this
-- character, so a fresh login can report nothing for stock that is really there. It under-counts
-- HAVE and never over-counts it, which is the safe direction for a shopping list.
local function bankOf(itemID)
  local owned = itemCount(itemID, true, true, true)
  local carried = itemCount(itemID, false, false, false)
  if not owned or not carried then return 0 end
  local bank = owned - carried
  return bank > 0 and bank or 0
end

-- bags, bank, mailbox -- the row tooltip is the one place they are said apart. The mailbox is what
-- Core/MailStock.lua says waits there for this character (retail only, 0 where that file is not
-- loaded): every auction house purchase is delivered by mail, so a line that subtracted only the
-- bags and the banks offered again what was bought and not yet taken, wherever the player held
-- some before buying (`buy` is need - max(have, bought), Core/BuyRun.lua).
--
-- The character is read once, when the client first knows it whole ("Name-Realm"): HAVE is asked
-- for every line of every Refresh, and another character is another UI session.
local mailChar
local function haveSplit(itemID)
  local stock, mail = GC.MailStock, 0
  if stock then
    if not mailChar then
      local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
      local char = context and context.char
      if type(char) == "string" and char:find("-", 1, true) then mailChar = char end
    end
    mail = stock.Count(mailChar, itemID)
  end
  return bagStock[itemID] or 0, bankOf(itemID), mail
end

-- The bags and the banks alone: a stranded purchase's evidence (strandedFor). A purchase of the
-- same item elsewhere moves the mailbox count, and must not lift a warning over units that may
-- still have been bought.
local function carriedOf(itemID)
  local bags, bank = haveSplit(itemID)
  return bags + bank
end

local function haveOf(itemID)
  local bags, bank, mail = haveSplit(itemID)
  return bags + bank + mail
end

-- The reference a line is priced and capped against. The player's own single scan is not one
-- (GC.DealMath.IsOwnScan, the rule Measure applies everywhere else): when it is all
-- GetItemValue has, the community price is asked for directly -- GetItemValue hands back the
-- FRESHER of the two, so the player's scan can hide a community price -- and without one the
-- line has no usual price and no cap. Community prices, and every retail source, pass as before.
local function usualUnit(itemID)
  local value = GC.Data and GC.Data.GetItemValue and GC.Data.GetItemValue(itemID)
  if type(value) ~= "table" then return nil end
  if GC.DealMath.IsOwnScan(value) then
    local community = GC.Data.ForeverReference and GC.Data.ForeverReference(itemID, 0)
    return community and community.source == "crowd" and community.value or nil
  end
  return value.mv
end

-- The crowd reference for an item -- WoW: Forever's prices from other players' scans
-- (Core/Data.lua) -- or nil. The only reference that says whose price it is and how old, which is
-- what the tooltip's Source line needs; every other source answers nil, so retail is untouched.
local function usualRef(itemID)
  local ref = GC.Data and GC.Data.ForeverReference and GC.Data.ForeverReference(itemID, 0)
  if type(ref) ~= "table" or ref.source ~= "crowd" or not ref.value then return nil end
  return ref
end

--- What the character holds of an item now (bags, bank, mail): what a line added by hand is
--- counted from (Core/AppRuns.lua's `h`).
function GC.Buy.HaveOf(itemID) return haveOf(itemID) end

local DRIVER = {
  now = function() return time() end,
  haveOf = haveOf,
  usualUnit = usualUnit,
  usualRef = usualRef,
  versionUnit = function(itemID, version, usual) return GC.Buy._VersionUnit(itemID, version, usual) end,
  -- A run's own cap when it has been given one in the run menu, the global setting otherwise,
  -- clamped at the read either way (see runCapPct/globalCapPct above).
  capPct = runCapPct,
  -- Which of this run's lines are being crafted rather than bought. Asked on every Refresh,
  -- unlike progress: the row menu writes it and re-renders, and the answer has to be current.
  splits = function(code) return splitsFor(code) end,
  -- The player's own price per line (BUY 2.0's cap box, the dock's RAISE CAP), same reasoning.
  lineCaps = function(code) return lineCapsFor(code) end,
  -- What a vendor asks for one of an item (Services/MerchantPrices.lua); whether a purchase of the
  -- line is in the client's hands or got no answer: where a line is bought is not moved under it; and
  -- whether only a read of its lots, not made yet in this auction house session, can say what it goes
  -- for there.
  vendorUnit = function(itemID, listed)
    if not GC.MerchantPrices then return listed end
    return GC.MerchantPrices.BuyUnit(itemID, listed)
  end,
  held = function(line)
    local attempt = GC.Buy._attempt
    return (inFlight(attempt) and attempt.id == line.id) or GC.Buy._Unanswered(line)
  end,
  unread = function(line) return GC.Buy._LotsUnread(line) end,
  -- The run's score, per character and per run code, in SavedVariables: GC.db.buyProgress
  -- ["Name-Realm"][code][itemID] = { bought, spent, boughtAt }. The spec's rule is "the addon
  -- keeps HAVE/spent per character"; without this a /reload read as a run nobody had bought
  -- anything for, while the gold was already gone.
  progress = function(code)
    local db = GC.db
    if type(db) ~= "table" or type(code) ~= "string" or code == "" then return nil end
    local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
    local char = context and context.char or "?"
    db.buyProgress = type(db.buyProgress) == "table" and db.buyProgress or {}
    local mine = db.buyProgress[char]
    if type(mine) ~= "table" then mine = {}; db.buyProgress[char] = mine end
    local forRun = mine[code]
    if type(forRun) ~= "table" then forRun = {}; mine[code] = forRun end
    return forRun
  end,
}

-- The same questions for a run that is NOT on screen, asked by the wide window's list column:
-- its progress is read and never created -- DRIVER.progress makes an empty table for every run it
-- is asked about, and listing twenty runs must not write twenty rows into SavedVariables.
local LIST_DRIVER = setmetatable({
  progress = function(code)
    local db = GC.db
    local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
    local mine = type(db) == "table" and type(db.buyProgress) == "table"
      and db.buyProgress[context and context.char or "?"] or nil
    return type(mine) == "table" and type(mine[code]) == "table" and mine[code] or nil
  end,
}, { __index = DRIVER })

local function runList()
  return (GC.AppRuns and GC.AppRuns.List and GC.AppRuns.List()) or {}
end

--- What this character bought on list `code`, { [itemID] = units }, read and never created (the
--- list column's LIST_DRIVER): the HERO tab tells a piece bought from one still to buy by it.
function GC.Buy.BoughtOn(code)
  local out = {}
  for itemID, saved in pairs(LIST_DRIVER.progress(code) or {}) do
    local n = type(saved) == "table" and tonumber(saved.bought) or nil
    if n and n > 0 then out[itemID] = n end
  end
  return out
end

--- List `code` is written anew (the BLACKWATER board's ADD TO BUY): what this character bought on it, and
--- what it skipped, is forgotten. Another character's count stays its own.
function GC.Buy.StartOver(code)
  local saved = LIST_DRIVER.progress(code) or {}
  for id in pairs(saved) do saved[id] = nil end
  GC.Buy._skipped[code] = nil
end
local openRunMenu -- defined after cycleRun; the band's picker is the only caller
local vendorListText -- defined with the rows; the run menu's "Copy vendor list" reads it

-- The player's own list behind a code -- made in the game or pasted (Core/AppRuns.lua's IsLocal) --
-- or nil for one of goldcap.gg's. Read off the stored run, so a spec's AppRuns double answers too.
local function localRun(code)
  local stored = code and GC.AppRuns and GC.AppRuns.Get and GC.AppRuns.Get(code) or nil
  return (type(stored) == "table" and (stored.origin == "game" or stored.origin == "paste")) and stored or nil
end

-- The run's own name if it has one -- a list made in the game is "List N" in the player's language
-- until it does (Core/AppRuns.lua's Label) -- otherwise its code: never an invented label.
local function runLabel(run)
  if not run then return "" end
  local stored = GC.AppRuns.Label and GC.AppRuns.Get(run:Code())
  if stored then return GC.AppRuns.Label(stored) end
  return run:Name() or run:Code()
end

-- The list on screen, or -- while the BUY search (UI/BuySearch.lua) is up -- the one it put aside:
-- what the item box adds to, and the list a purchase of the search never counts against.
function GC.Buy.CurrentRun()
  local aside = GC.Buy._aside
  if aside then return aside.run end
  return current
end

-- What the list is narrowed to: one of GC.BuyView.FILTERS, and a name to look for. Both belong
-- to the list on screen and are forgotten when another is picked (GC.Buy.SelectRun).
GC.Buy._filter, GC.Buy._query = "all", ""

-- The wide window's list column: how far the rest of the tab starts from the left (0 while the
-- column is hidden), and each list's progress, worked out once per Show, purchase or bag change
-- rather than on every render -- a run that is not on screen needs a BuyRun of its own.
GC.Buy._leftInset = 0
GC.Buy._listMeta = {}

function GC.Buy._SetFilter(key)
  GC.Buy._filter = key or "all"
  GC.Buy.RefreshIfShown()
end

-- Adopts `code` as the shown run and remembers it. A code with no run behind it (the companion
-- dropped it on its next sync, or the saved preference outlived the run) clears the board
-- rather than resurrecting a stale copy.
function GC.Buy.SelectRun(code)
  local run = code and GC.AppRuns and GC.AppRuns.Get and GC.AppRuns.Get(code) or nil
  local sniper = settings()
  -- A list picked is the list on screen: the BUY search, and the list it put aside, go.
  GC.Buy._aside = nil
  if GC.BuySearch and GC.BuySearch.OnListSelected then GC.BuySearch.OnListSelected() end
  -- A new BuyRun object carries no floors at all, so the twenty-second window that was
  -- protecting the OLD run's prices is now protecting nothing -- it would just hold every NOW
  -- cell on an em dash for up to twenty seconds after a cycle-run click or a companion sync
  -- that rebuilt the run under ensureRun(). The window belongs to a run's prices, not to the
  -- tab, so it is given up with them. Reset before the early return too: clearing the board is
  -- just as much a replacement, and the next run picked must not inherit a stale window.
  lastRefreshAt = 0
  GC.Buy._filter, GC.Buy._query = "all", ""
  -- Every change to a list's lines (an item added or taken off, an import) ends here, so the
  -- column's progress is worked out again rather than kept from before it.
  GC.Buy._listMeta = {}
  if band and band.tools then band.tools.search:SetText("") end
  -- A quote is a plan against one run's lines. A purchase already in the client's hands keeps
  -- its attempt -- its terminal event still has to land somewhere, and OnCommodityPurchaseSucceeded
  -- checks the run code before it credits anything to a line.
  if not inFlight(GC.Buy._attempt) then
    GC.Buy._attempt, GC.Buy._focus, GC.Buy._quotedFocus, GC.Buy._picked = nil, nil, nil, nil
  end
  if not run then
    current, currentUpdatedAt = nil, nil
    if sniper then sniper.buyRun = nil end
    return
  end
  if sniper then sniper.buyRun = run.code end
  current = GC.BuyRun.New(run, DRIVER)
  currentUpdatedAt = run.updatedAt
  current:Refresh()
  -- At a merchant, the vendor panel shows the list on screen (UI/BuyVendorPanel.lua).
  if GC.BuyVendorPanel and GC.BuyVendorPanel.OnListChanged then GC.BuyVendorPanel.OnListChanged() end
end

-- Picks up the remembered run, falling back to the first the list offers (app runs first,
-- newest first -- Core/AppRuns.lua's own order), so a first visit lands on something rather
-- than on the empty state with runs sitting right there.
-- Returns whether it (re)built `current`, so Show() can skip a second Refresh() of a run that
-- was just built and refreshed.
local function ensureRun()
  local list = runList()
  if #list == 0 then
    current, currentUpdatedAt = nil, nil
    return false
  end
  local sniper = settings()
  local wanted = sniper and sniper.buyRun
  for _, run in ipairs(list) do
    if run.code == wanted then
      -- Already on it: keep the BuyRun object rather than rebuilding it, so what this session
      -- has already bought against the run survives leaving the tab and coming back.
      --
      -- A run keeps its code across a companion sync while its LINES change (the site's list
      -- was edited, quantities moved), so the code alone does not prove the object is current.
      -- `updatedAt` does -- Core/AppRuns.lua stamps it on every adopted run -- and a newer one
      -- means the object was built from lines that no longer exist. Rebuilding drops this
      -- session's recorded purchases against the old lines, deliberately: they were counted
      -- against quantities the run no longer asks for, and carrying them over would credit
      -- the new lines with buys that were never made for them.
      if not (current and current:Code() == wanted)
          or (run.updatedAt or 0) > (currentUpdatedAt or 0) then
        GC.Buy.SelectRun(run.code)
        return true
      end
      return false
    end
  end
  -- The remembered run is gone (the companion dropped it on its last sync, or it was never
  -- there): fall to the top of the list rather than to the empty state with runs sitting in it.
  GC.Buy.SelectRun(list[1].code)
  return true
end

-- The picker is a cycle, not a dropdown: a player has one or two runs open at a time, and a
-- button that names the next one is a smaller control than a menu for a list that short.
local function cycleRun()
  local list = runList()
  if #list == 0 then return end
  local index = 1
  for i, run in ipairs(list) do
    if current and run.code == current:Code() then
      index = i % #list + 1
      break
    end
  end
  -- One run in the list cycles back onto itself: re-selecting would rebuild the BuyRun object
  -- and forget what this session has already bought against it, for a click that changed
  -- nothing the player can see.
  if current and list[index].code == current:Code() then return end
  GC.Buy.SelectRun(list[index].code)
end

-- Whether a purchase is in the client's hands, for UI/BuyLists.lua: the list on screen is not
-- archived or deleted under it (Finding 1).
function GC.Buy._InFlight() return inFlight(GC.Buy._attempt) end

-- ---------------------------------------------------------------------------
-- The BUY search (UI/BuySearch.lua). While its results are on screen the list is put aside here,
-- whole -- its BuyRun object, its focus -- and `current` is nil; a result opened from them is a run
-- of one line that lives only in memory (GC.BuySearch.CODE, never in GC.db.runs), so the dock,
-- planBuyClick, the quotes, the caps and the stranded-purchase rules all serve it unchanged. Never
-- while a purchase of the line on screen is in the client's hands: CONFIRM belongs to that line.
-- ---------------------------------------------------------------------------

-- The list on screen goes aside (once); answers whether it did, or already had.
function GC.Buy._PutListAside()
  if GC.Buy._aside then return true end
  if inFlight(GC.Buy._attempt) then return false end
  GC.Buy._aside = { run = current, updatedAt = currentUpdatedAt, focus = GC.Buy._focus }
  current, currentUpdatedAt = nil, nil
  GC.Buy._attempt, GC.Buy._focus, GC.Buy._quotedFocus = nil, nil, nil
  return true
end

-- Puts `run` ({ code = GC.BuySearch.CODE, name, lines = { { i, q, n, key? } } }) in the dock, or
-- nothing with nil. What the player has is not subtracted -- the search buys what was asked for --
-- and what this run bought is kept in GC.BuySearch's memory, not in buyProgress.
function GC.Buy._OpenSearchRun(run)
  if not GC.Buy._PutListAside() then return false end
  if inFlight(GC.Buy._attempt) then return false end
  GC.Buy._attempt, GC.Buy._quotedFocus = nil, nil
  if not run then
    current, GC.Buy._focus = nil, nil
    return true
  end
  current = GC.BuyRun.New(run, setmetatable({
    haveOf = function() return 0 end,
    progress = function() return GC.BuySearch.Progress() end,
    -- The player searched the auction house for it: bought there, whatever a vendor asks.
    vendorUnit = function() return nil end,
  }, { __index = DRIVER }))
  current:Refresh()
  GC.Buy._focus = run.lines[1] and (run.lines[1].id or run.lines[1].i) or nil
  return true
end

-- The list put aside comes back -- picked again if it changed or went meanwhile. Answers whether it
-- did: not while a purchase of the opened result is in the client's hands.
function GC.Buy._TakeListBack()
  local aside = GC.Buy._aside
  if not aside then return true end
  if inFlight(GC.Buy._attempt) then return false end
  GC.Buy._aside = nil
  current, currentUpdatedAt, GC.Buy._focus = aside.run, aside.updatedAt, aside.focus
  GC.Buy._attempt, GC.Buy._quotedFocus = nil, nil
  ensureRun()
  return true
end

-- The search added to `code`, one of the player's own lists: that list is now the one aside -- what
-- the search adds to next, what the item box adds to, and the list "Back" brings up -- and the
-- list remembered as on screen. Answers whether it is.
function GC.Buy._SwapAside(code)
  local aside, stored = GC.Buy._aside, localRun(code)
  if not (aside and stored) then return false end
  if not (aside.run and aside.run:Code() == code) then
    aside.run = GC.BuyRun.New(stored, DRIVER)
    aside.run:Refresh()
    aside.updatedAt, aside.focus = stored.updatedAt, nil
  end
  local sniper = settings()
  if sniper then sniper.buyRun = code end
  return true
end

-- The opened result's run, or nil.
function GC.Buy._SearchRun()
  return (current and GC.BuySearch and GC.BuySearch.IsCode(current:Code())) and current or nil
end

-- A list in the picker's menu: the one on screen marked, a favourite's star, its name, how many
-- lines, and where it came from in a word -- the game, the site, or whose it is (UI/BuyLists.lua).
local function runMenuLabel(run)
  local count = type(run.lines) == "table" and #run.lines or 0
  local mark = (current and current:Code() == run.code) and "• " or "   "
  return ("%s%s  ·  %s  ·  %s"):format(mark, GC.BuyLists.Title(run), (GC.L["%d lines"]):format(count),
    GC.BuyLists.Origin(run))
end

-- The run picker's menu: every live list, the current one marked; then the one on screen -- its
-- cap, and everything UI/BuyLists.lua does to a list (rename, favourite, order, export, import,
-- archive, delete); then a new list, an import and the item box; last what has been archived.
-- Returns false when the client has no MenuUtil, so the caller can fall back to cycling.
openRunMenu = function(owner)
  local menu = _G.MenuUtil
  if not (menu and menu.CreateContextMenu) then return false end
  -- A menu draws in the client's font: every entry goes through the helper (the Russian client
  -- drew this menu's "·" as empty boxes).
  local menuText = GC.Util.ClientText
  local list = runList()
  menu.CreateContextMenu(owner, function(_, root)
    -- Many lists scroll inside the menu instead of running it off the screen (both games' Menu).
    if root.SetScrollMode then root:SetScrollMode(600) end
    root:CreateTitle(menuText(GC.L["Runs"]))
    -- Core/AppRuns.lua keeps the alert groups last, whatever the player's order, so the divider
    -- goes in at the first alert run and never again: the alert groups are the tail.
    local alertsTitled = false
    for _, run in ipairs(list) do
      local code = run.code
      if run.k == "alert" and not alertsTitled then
        alertsTitled = true
        root:CreateDivider()
        root:CreateTitle(menuText(GC.L["Alerts"]))
      end
      root:CreateButton(menuText(runMenuLabel(run)), function()
        GC.Buy._ShowRun(code)
      end)
    end
    root:CreateDivider()
    local shown = shownRunData()
    if shown then
      -- A run the site owns -- an alert group's live hits, or somebody else's list the player
      -- follows -- has no cap of its own here: an alert's cap is its own target price.
      local siteManaged = shown.k == "alert" or (type(shown.by) == "string" and shown.by ~= "")
      if shown.k == "alert" then root:CreateTitle(menuText(GC.L["cap: alert target"])) end
      -- A purchase in flight has already committed to this run's `current`: re-capping the lines
      -- out from under it is exactly the hole Finding 1 describes (`settlePurchase` would book the
      -- gold nowhere a bought-count can see it). UI/BuyLists.lua holds archive and delete the same.
      if not siteManaged and not inFlight(GC.Buy._attempt) then
        local code = shown.code
        -- MenuUtil's own submenu shape: an element description with children added to it
        -- displays as one (Blizzard's Menu implementation guide), and CreateRadio(text,
        -- isSelected, setSelected, data) is the same triple UI/SettingsFrame.lua's language picker
        -- hands to CreateRadioContextMenu. The title carries the cap the run is judged against
        -- right now, so a run using the global one still reads as capped rather than as unset.
        local capMenu = root:CreateButton(menuText((GC.L["Cap: %d%%"]):format(runCapPct(code))))
        if capMenu and capMenu.CreateRadio then
          for _, pct in ipairs(CAP_CHOICES) do
            capMenu:CreateRadio(menuText(("%d%%"):format(pct)),
              function(value) return runCapPct(code) == value end,
              function(value)
                setRunCapPct(code, value)
                GC.Buy.RefreshIfShown()
              end, pct)
          end
        end
      end
      GC.BuyLists.FillActions(root, shown)
    end
    -- The run's vendor stops as text to take out of the game: the one part of a run the game
    -- cannot help with. Harmless for a run the site owns too.
    if vendorListText() then
      root:CreateButton(menuText(GC.L["Copy vendor list"]), function()
        local text = vendorListText()
        if text and GC.UI and GC.UI.ShowVendorList then GC.UI.ShowVendorList(text) end
      end)
    end
    -- The same two the wide window's column offers at its top, for a window too narrow for it.
    root:CreateDivider()
    root:CreateButton(menuText(GC.L["New list"]), function() GC.BuyLists.New() end)
    root:CreateButton(menuText(GC.L["Import a list…"]), function() GC.BuyLists.Import() end)
    -- What has been put away, under its own divider: a run leaves the picker but not the addon,
    -- and this is the only way back to it.
    local archivedRuns = (GC.AppRuns and GC.AppRuns.List and GC.AppRuns.List({ archived = true })) or {}
    if #archivedRuns > 0 then
      root:CreateDivider()
      root:CreateTitle(menuText(GC.L["Archived"]))
      for _, archivedRun in ipairs(archivedRuns) do
        local code = archivedRun.code
        local label = GC.AppRuns.Label and GC.AppRuns.Label(archivedRun) or archivedRun.name or code
        root:CreateButton(menuText((GC.L["Restore %s"]):format(label)), function()
          if GC.AppRuns.SetArchived then GC.AppRuns.SetArchived(code, false) end
          GC.Buy._ShowRun(code)
        end)
      end
    end
  end)
  return true
end

-- What this session learned of each item a row named: the name, once the client gave it -- kept, so
-- a row never falls back to the id when the client answers nil for an item it named a moment ago
-- (names turned into ids while the player clicked about the tab) -- true while a row waits for a
-- name the client is fetching, false once the server said there is no such item.
local itemNames = {}

-- The client's own name for the line's item. A run from the companion carries one; a pasted
-- GCR1 string or an item added in the game carries none (Core/AppRuns.lua). GetItemInfo answers
-- nil for an item the client does not have and asks the server for it: the name this session
-- already had stands in, or else the id, until GET_ITEM_INFO_RECEIVED (GC.Buy.OnItemInfo).
-- The ledger and the acquisitions are written with this name, whatever version the line buys.
function GC.Buy._ItemName(line)
  if line.name then return line.name end
  local id = line.itemID
  if C_Item and C_Item.GetItemInfo then
    local ok, name = pcall(C_Item.GetItemInfo, id)
    if ok and type(name) == "string" and name ~= "" then
      itemNames[id] = name
      return name
    end
  end
  local known = itemNames[id]
  if type(known) == "string" then return known end
  if id and known == nil then itemNames[id] = true end
  return "#" .. tostring(id)
end

-- Whether a list keeps the version of an item it is given (`ver`, Core/AppRuns.lua): the bonus ids
-- of a TSM token (Core/ListStrings.lua, Core/TsmMigrate.lua), of a link shift-clicked into the item
-- box (Core/BuyView.lua), of a variant added from the BUY search. False here: retail's lines buy
-- any version, as they always have, and a version on one would stop retail BUY from buying
-- (retail's bonus ids are item levels and upgrades, which the lots of another one never match).
-- WoW: Forever's, where a version is a random suffix, is in UI/BuyFrame_Camelot.lua.
function GC.Buy._KeepsVersions() return false end

-- Whether the caps of list `code` are where its lines stop being worth buying, so that a higher one is
-- never offered. False here; WoW: Forever's BLACKWATER list is one (UI/BuyFrame_Camelot.lua).
function GC.Buy._KeepsCap() return false end

-- A line's name as the tab shows it when the line buys versions of its item (line.version,
-- Core/BuyRun.lua), or nil for the item's own name. `itemName(line)` is GC.Buy._ItemName. Nil here;
-- WoW: Forever's, which names a random suffix, is in UI/BuyFrame_Camelot.lua. A version the client
-- has not loaded yet marks its item in GC.Buy._versionsDue, and GC.Buy.OnItemInfo paints again
-- when it comes; GC.Buy._versionNames keeps each version's name once the client gave it.
function GC.Buy._VersionName() return nil end
-- The link of the one version a line buys, for its row's tooltip while no lot of it is in view (a
-- lot in view shows its own link), or nil for the item's own tooltip. Nil here; WoW: Forever's is
-- in UI/BuyFrame_Camelot.lua.
function GC.Buy._VersionLink() return nil end
GC.Buy._versionsDue = GC.Buy._versionsDue or {}
GC.Buy._versionNames = GC.Buy._versionNames or {}

-- What a row, the dock, a line's menu and cap box, the filter and /gc buy call a line: its
-- version's own name where it buys one ("Soldier's Shield of the Bear", WoW: Forever), else the
-- item's.
local function lineName(line)
  return GC.Buy._VersionName(line, GC.Buy._ItemName) or GC.Buy._ItemName(line)
end

-- A line this tab can actually spend gold on. Everything else -- a vendor stop, a line the bags
-- already cover, a line being crafted rather than bought, a line skipped for this session -- is
-- never quoted, never bought and never the dock's next purchase (planBuyClick, quote,
-- nextOpenAfter and the dock all ask this one question).
local function buyable(line)
  return line ~= nil and not line.vendor and line.kind ~= "craft"
    and not line.done and line.buy > 0 and not isSkipped(line)
end

-- The line on screen with this id: its item id, unless its list has the item on another line too
-- (Core/AppRuns.lua's AddLines). Focus, quotes, caps, skips and purchases all go by it.
local function lineFor(id)
  if not (current and id) then return nil end
  for _, line in ipairs(current:Lines()) do
    if line.id == id then return line end
  end
  return nil
end

-- ---------------------------------------------------------------------------
-- Buying: the quote, and the attempt it becomes
-- ---------------------------------------------------------------------------

-- The live stranded record covering this line, if the warning on it still stands. Read at hover
-- and at render time rather than stamped onto an attempt: an attempt is replaced by the very next
-- hover, and a warning a hover can erase is a warning that WILL be erased -- with a live BUY
-- button under it, one click from buying the same units a second time.
-- A gear line's bids with no answer (GC.Buy._bidStranded) that still cover this line: each may have
-- bought its lot, so the line is not offered past its need. They count until HAVE moves, the late
-- answers land or the records age out. Returns one such bid (or nil) and how many there are.
local function strandedBids(line)
  local holding, bids = nil, 0
  for auctionID, bid in pairs(GC.Buy._bidStranded) do
    if (time() - (bid.at or 0)) > BD.STRANDED_SECONDS then
      GC.Buy._bidStranded[auctionID] = nil
    elseif (bid.id or bid.itemID) == line.id and (bid.have == nil or carriedOf(line.itemID) == bid.have) then
      holding, bids = bid, bids + 1
    end
  end
  return holding, bids
end

-- What the line still offers to buy: its remaining quantity less its unanswered bids (each may
-- already have bought a lot, delivered by mail). Every quantity the tab shows or prices comes from
-- here, so a line with one bid out of three left says two, not three.
local function offered(line)
  local _, bids = strandedBids(line)
  return math.max((line.buy or 0) - bids, 0)
end

local function strandedFor(line)
  if not line then return nil end
  local holding = strandedBids(line)
  -- Held once the unanswered bids could cover what is left to buy.
  if holding and offered(line) <= 0 then return holding end
  local record = GC.Buy._stranded[line.itemID]
  if not record then return nil end
  if record.session ~= sessionToken or (time() - (record.at or 0)) > BD.STRANDED_SECONDS then
    GC.Buy._stranded[line.itemID] = nil
    return nil
  end
  -- Released on evidence, not on a timer. The record itself is kept -- a late success still has
  -- to be bookable -- but the line stops being one the player may not touch.
  if record.have ~= nil and carriedOf(line.itemID) ~= record.have then return nil end
  return record
end

-- Whether a purchase of this line, or one bid of several, is still owed its answer.
function GC.Buy._Unanswered(line) return (strandedBids(line) or strandedFor(line)) ~= nil end

-- Whether a click on this line would do anything at all -- what the Enter key has to know before
-- it decides to swallow the keystroke rather than hand it back to the game. A line waiting for
-- its confirming click counts even though its own BUY quantity may already be spoken for. A line
-- under a stranded confirm never does: its button is disabled (actionLabel), and Enter has to
-- agree with the button -- swallowed, the keystroke did nothing, and it reached planBuyClick for a
-- line the player may not touch.
local function actionable(line)
  if not line then return false end
  if strandedFor(line) then return false end
  local attempt = GC.Buy._attempt
  if attempt and attempt.id == line.id and attempt.stage == "confirm" then return true end
  return buyable(line)
end

-- A gear line's read is fresh only while nothing has searched since its own exact-key search went
-- out (GC.Buy._searchSeq, counted by the post-hooks GC.Buy._WatchSearches installs): PlaceBid buys
-- only while the auction house's current search is a buy search for the lot's own key, and returns
-- with no error and buys nothing otherwise (BUY 2.0 probe, 2026-10-01).
local function quoteFresh(attempt)
  return attempt ~= nil and attempt.stage == "quoted" and attempt.quotedAt ~= nil
    and (time() - attempt.quotedAt) < BD.QUOTE_SECONDS
    and (attempt.armSeq == nil or attempt.armSeq == (GC.Buy._searchSeq or 0))
end

-- A question already on the wire, and still worth waiting for. The client drops a throttled
-- search without a word (AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED is the only hint, and it names
-- nothing), so a `quoting` stage with no answer has to age out the same way a quote does -- or
-- the line sits on "quoting..." for the rest of the session, refusing to ask again.
local function quotePending(attempt)
  return attempt ~= nil and attempt.stage == "quoting"
    and (time() - (attempt.askedAt or 0)) < BD.QUOTE_SECONDS
end

-- A hover's read of another line's book (BUY 2.0's tooltip ladder). It shares the client's one
-- commodity buffer with the dock's quote, so only one of the two is ever out, and it never touches
-- GC.Buy._attempt: what it learns goes to `quotes` for drawing, never for spending. Ages out like
-- a quote, for the same reason: the client drops a throttled search without a word.
GC.Buy._look = nil
local function lookPending()
  local look = GC.Buy._look
  return look ~= nil and (time() - (look.askedAt or 0)) < BD.QUOTE_SECONDS
end

-- The last quote this line got, for the line's whole remaining quantity, while it is inside
-- BD.QUOTE_SECONDS -- or nil. A quote outlives the hover that asked for it: the COST cell keeps its
-- sum, and the button keeps its "BUY n". It is what the line SHOWS, not what a click spends: a
-- click buys only on the line's own attempt holding a fresh quote (planBuyClick), and otherwise asks
-- the auction house again -- which waits while a keys batch is out (quote, GC.Buy._owedByClick).
local function recentQuote(line)
  local recent = quotes[line.id]
  if recent and recent.qty == offered(line) and recent.qty > 0
      and (time() - (recent.at or 0)) <= BD.QUOTE_SECONDS then
    return recent
  end
  return nil
end

-- The whole seconds the quote at CONFIRM has left, while BD.COUNTDOWN_SECONDS or fewer remain, or
-- nil (fix round 4, m2). Said on the dock's second line ("Blizzard's price: X · 9 s left"), never on
-- the button: "CONFIRM (9)" lost its digit to the button's edge in seven languages (fix round 5).
local function quoteSecondsLeft(attempt)
  if not (attempt and attempt.stage == "confirm" and attempt.stallEnds) then return nil end
  local left = math.ceil(attempt.stallEnds - (GetTime and GetTime() or time()))
  if left < 1 or left > BD.COUNTDOWN_SECONDS then return nil end
  return left
end

-- A purchase the OTHER window confirmed is still owed its answer: nothing here may start one (the
-- click refuses, and the line's button waits).
--
-- Final money review: and two more that a Start here would land on. The Sniper holding the slot --
-- a purchase it started and has not confirmed, or the drain of one it cancelled unanswered -- the
-- mirror of the Sniper waiting over a live BUY claim (n1). And this tab's own drain (I1,
-- GC.Buy._StartDrain): the answer to the Start it cancelled is still coming, and a Start now
-- would read it as its own.
local function owedElsewhere()
  if GC.Buy._drain then return true end
  -- BUY 2.0 week 2: a realm bid of the Deals window waiting for its answer. An auction house error
  -- names no request, so this tab does not bid or start over it (GC.Sniper.BidOut).
  if GC.Sniper and GC.Sniper.BidOut and GC.Sniper.BidOut() then return true end
  -- Load-bearing round (M-3): this tab's own confirm the auction house closed on, still owed its
  -- answer (GC.Buy._owedUntil): nothing else starts here over it, as nothing starts in the Sniper.
  if GC.Buy._owedUntil and GC.Buy.ConfirmOwed() then return true end
  local slot = GC.PurchaseSlot
  if not slot then return false end
  local owed = slot.ConfirmOwed and slot.ConfirmOwed()
  if owed ~= nil and owed ~= "buy" then return true end
  return (slot.Owner and slot.Owner() == "sniper" and slot.IsBusy and slot.IsBusy()) and true or false
end

-- "▲N% over ..." for an attempt the cap stopped, against whose ceiling it was (overUsualPct). A
-- site ceiling (`cc`) is an alert group's target on an alert run, and on an ordinary list the cap
-- its owner set on goldcap.gg -- theirs, like one typed here.
local function overText(attempt)
  if attempt.overTarget == "target" and alertRun() then
    return (GC.L["▲%d%% over the alert target"]):format(attempt.overPct)
  elseif attempt.overTarget == "target" or attempt.overTarget == "yours" then
    return (GC.L["▲%d%% over your cap"]):format(attempt.overPct)
  end
  return (GC.L["▲%d%% over usual"]):format(attempt.overPct)
end

-- What the line's own button says right now, whether it is clickable, and -- for the one state
-- that needs a look of its own -- which Theme variant to wear. One function so the render, the
-- Enter key and the attempt log can never disagree about what state a line is in.
-- Returns label, enabled, variant (nil variant means "the focus-driven default").
local function actionLabel(line)
  local attempt = GC.Buy._attempt
  local resting = (GC.L["BUY %d"]):format(offered(line))
  -- Ahead of everything, including a fresh quote for some other line: a confirm reached the
  -- server for THIS item and nothing came back, so the units may already be paid for. Retail
  -- auction house purchases are DELIVERED AS MAIL (Core/Ledger.lua reads them as "Auction won"
  -- invoices), so the mailbox, not the bags, is where the player finds out whether it happened.
  if strandedFor(line) then return GC.L["no answer. Check your mail"], false end
  -- A quote held back for an unanswered keys batch (quote): the ask is taken and will go the moment
  -- the batch is gone. Said like a question already on the wire, not as a resting "BUY n" whose
  -- click could do nothing yet (caps fixes 5i) -- for a line with no fresh quote only: one that has
  -- one keeps its own label, as it did before the batch went out.
  --
  -- Final review m10: and a line that has one, after a click on it: the click asked again (a quote
  -- shown is not one a click spends -- recentQuote) and the ask is waiting too, so the button says
  -- so instead of reading "BUY n", enabled, as if the click had done nothing.
  if GC.Buy._quoteOwed == line.id and not inFlight(attempt)
      and not (attempt and attempt.id == line.id and quoteFresh(attempt))
      and (not recentQuote(line) or GC.Buy._owedByClick == line.id) then
    return GC.L["..."], false
  end
  if not attempt or attempt.id ~= line.id then
    -- Some other line is mid-purchase. A click here cannot start a second one (planBuyClick and
    -- quote both refuse while the client holds a purchase of ours), so the button says so
    -- rather than reading "BUY n", enabled, and doing nothing at all when it is pressed.
    if inFlight(attempt) then return resting, false end
    return resting, true
  end
  local stage = attempt.stage
  -- A question still worth waiting for says so. One the client swallowed has to offer the click
  -- that asks again, or the row reads "quoting..." -- greyed out -- for the rest of the session.
  if stage == "quoting" then
    if quotePending(attempt) then return GC.L["..."], false end
    return resting, true
  end
  if stage == "quoted" then
    -- A gear line: one lot per press, the one its own read chose (GC.BuyLots.Next). With none, the
    -- reason, never a press that could only fail: no cap is no bid at all (a bid has no quote step
    -- to catch a mistake), and a wallet that cannot pay is said before the auction house says it.
    if attempt.lots then
      if attempt.lot then
        if owedElsewhere() then return GC.L["waiting..."], false end
        return (GC.L["BUY ONE · %s"]):format(formatAmount(attempt.lot.buyout)), true
      end
      if attempt.lotWhy == "nocap" then return GC.L["set a cap first"], false end
      if attempt.lotWhy == "wallet" then return GC.L["not enough gold"], false end
      if attempt.lotWhy == "over" then return GC.L["over your cap"], false, "warn" end
      return GC.L["nothing on offer"], false
    end
    if (attempt.qty or 0) > 0 then
      -- Fix round 2: a click here would start a purchase, and one the Sniper confirmed is still
      -- owed its answer (GC.PurchaseSlot.ConfirmOwed): the button waits, as the Sniper's own Buy
      -- does over it, and reads BUY again once that purchase has its answer (the Sniper repaints
      -- this tab when it settles).
      if owedElsewhere() then return GC.L["waiting..."], false end
      -- A partial fill: the cap stopped the ladder part-way, so what is on the button is real
      -- but it is not the whole line. The button wears the over-cap look and the dock's second
      -- line says how many of the line fit; how far over the rest sits is on the log line
      -- OnCommodityResults writes, which is what `/gc buy` prints.
      return (GC.L["BUY %d"]):format(attempt.qty), true, attempt.capped and "warn" or nil
    end
    -- Nothing under the cap. The percentage is the honest reason -- "this costs half again what
    -- it usually does" is a decision the player can make; a greyed-out button is not.
    if attempt.overPct then return overText(attempt), false, "warn" end
    return GC.L["nothing on offer"], false
  end
  if stage == "started" or stage == "bidding" then return GC.L["buying..."], false end
  -- The seconds the quote has left are counted on the dock's second line, not here.
  if stage == "confirm" then return GC.L["CONFIRM"], true end
  if stage == "confirming" then return GC.L["confirming..."], false end
  if stage == "requote" then
    return (GC.L["price moved to %s"]):format(formatAmount(attempt.movedTotal)), true
  end
  if stage == "expired" then return GC.L["took too long. Try again"], true end
  -- Confirm reached the server and nothing came back. Not offered as a retry: the units may
  -- already be paid for, and the mailbox is where the answer is -- an auction house purchase is
  -- delivered as "Auction won" mail, so the bag re-count only settles it once that mail is taken.
  -- A gear line with more to buy than its unanswered bids could cover (strandedFor said nothing
  -- above) goes on: the next press reads its lots again.
  if stage == "unknown" and attempt.lots and attempt.auctionID then return resting, true end
  if stage == "unknown" then return GC.L["no answer. Check your mail"], false end
  if stage == "failed" then return GC.L["purchase failed. Try again"], true end
  return resting, true
end

-- The last BD.LOG_LINES things an attempt did, so `/gc buy` can answer "what happened when I
-- clicked" without a screenshot. `text` defaults to whatever the button is saying, which is
-- already through GC.L and already the shortest true description of the stage.
local function logAttempt(line, text, itemID)
  local attempt = GC.Buy._attempt
  local log = GC.Buy._log
  itemID = (line and line.itemID) or itemID or (attempt and attempt.itemID) or nil
  log[#log + 1] = {
    at = time(),
    itemID = itemID,
    stage = attempt and attempt.stage or nil,
    qty = attempt and attempt.qty or nil,
    total = attempt and (attempt.serverTotal or attempt.total) or nil,
    -- The id is the last honest name. A line that has gone -- the run was swapped under the
    -- purchase -- used to print as "?", which is the one thing `/gc buy` exists not to say.
    text = ("%s · %s"):format(
      (line and lineName(line)) or (itemID and ("#" .. tostring(itemID))) or "?",
      text or (line and actionLabel(line)) or ""),
  }
  while #log > BD.LOG_LINES do table.remove(log, 1) end
end

-- Prunes the table of everything the current session can no longer answer for, and says how much
-- is left. Same shape and the same ten-minute bound as GC.Sniper's takeStrandedConfirmed.
local function liveStranded()
  local records = GC.Buy._stranded
  local found, count = nil, 0
  local now = time()
  for itemID, record in pairs(records) do
    if record.session ~= sessionToken or (now - (record.at or 0)) > BD.STRANDED_SECONDS then
      records[itemID] = nil
    else
      found, count = itemID, count + 1
    end
  end
  return count, found
end

-- Whether this tab is holding a stranded confirm of its own. The Sniper asks before IT books a
-- terminal event nothing else owns (UI/SniperFrame.lua's three no-pending branches): a commodity
-- event carries no attempt identifier, so with a record on both sides the event is nobody's to
-- take -- the same fail-closed answer mayOwnTerminal gives when the Sniper is the one holding
-- one. Asking never consumes a record; liveStranded does prune records that have expired or
-- belong to an earlier session, which is the same ageing the Sniper's mirror applies.
function GC.Buy.HasStranded() return (liveStranded()) > 0 end

-- Whether a purchase this tab confirmed is still owed its answer: Confirm reached the server and
-- neither a terminal event, a re-quote nor the confirming timeout (retireStalled) has spoken since.
-- Half of GC.PurchaseSlot.ConfirmOwed, the rule both windows start by.
--
-- Final money review M3: and a confirm the auction house closed on, until the moment this tab would
-- have stopped waiting for it anyway (its confirming stall, `_owedUntil`) -- across the reopen, as a
-- Sniper confirm carried across a close holds this tab. It went to "unknown" and stopped counting
-- at once, and the Sniper could start while this purchase might still take the gold its own
-- checks were counting.
function GC.Buy.ConfirmOwed()
  local attempt = GC.Buy._attempt
  if attempt ~= nil and attempt.stage == "confirming" then return true end
  local untilAt = GC.Buy._owedUntil
  if untilAt and (GetTime and GetTime() or time()) < untilAt then return true end
  -- A question only: it used to clear the lapsed stamp here, and the 0.25 s auction house ticker
  -- asks it four times a second (GC.Sniper._TickOwedHold), so that write rode every tick into the
  -- one field both purchase clicks read before their protected call. In WoW: Forever the ticker's
  -- execution was tainted, and the Buy it reached was blocked (3c beta taint log). A lapsed stamp
  -- answers false all the same.
  return false
end

-- Final money review I1: a Start cancelled before the server answered it -- the watchdog's -- still
-- has that answer coming, and commodity events name no attempt. With the slot released at once, the
-- Sniper could start in the gap and this Start's late quote reached it (and, the other way round,
-- the Sniper's lit this tab's CONFIRM at a total nobody here quoted). So the slot stays this tab's,
-- the claim re-stamped, until the drain is over: the late quote or failure arrives and is swallowed
-- here (the terminal handlers below), or BD.DRAIN_SECONDS pass. Nothing here starts meanwhile
-- (owedElsewhere).
function GC.Buy._StartDrain()
  local drain = {}
  GC.Buy._drain = drain
  if GC.PurchaseSlot then GC.PurchaseSlot.Claim("buy") end
  if C_Timer and C_Timer.After then
    C_Timer.After(BD.DRAIN_SECONDS, function()
      if GC.Buy._drain == drain then GC.Buy._EndDrain() end
    end)
  end
end

function GC.Buy._EndDrain()
  GC.Buy._drain = nil
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  GC.Buy.RefreshIfShown()
end

-- The auction house ticker's call (UI/SniperFrame.lua, four times a second): repaints the tab once
-- a second while a CONFIRM counts down its last BD.COUNTDOWN_SECONDS (fix round 4, m2).
function GC.Buy.TickCountdown()
  -- Load-bearing round (M-1): the moment whatever this tab waited on lets go -- the Sniper's slot,
  -- a confirm owed its answer, its own drain -- the lines read BUY again, not on the next refresh up
  -- to twenty seconds later. The mirror of the Sniper's own edge (GC.Sniper._TickOwedHold).
  local waiting = owedElsewhere()
  if GC.Buy._lastWaiting and not waiting then GC.Buy.RefreshIfShown() end
  GC.Buy._lastWaiting = waiting
  local attempt = GC.Buy._attempt
  local left = quoteSecondsLeft(attempt)
  if not left or left == attempt.countdownShown then return end
  attempt.countdownShown = left
  GC.Buy.RefreshIfShown()
end

-- The one record a terminal event can honestly be attributed to, consumed. A commodity event
-- carries no attempt id, so with two of them live attribution is a guess: they are ALL dropped and
-- nothing is recorded -- the same fail-closed answer the Sniper gives, and a better one than an
-- acquisition for a purchase that may never have happened. Returns record, consumed.
local function takeStranded()
  local count, itemID = liveStranded()
  if count == 0 then return nil, false end
  if count > 1 then
    GC.Buy._stranded = {}
    logAttempt(lineFor(itemID), GC.L["a purchase landed that GoldCap could not attribute"], itemID)
    GC.Buy.RefreshIfShown()
    return nil, true
  end
  local record = GC.Buy._stranded[itemID]
  GC.Buy._stranded[itemID] = nil
  record.itemID = itemID
  return record, true
end

-- Whether a terminal commodity event is BUY's to answer at all. Core/Init.lua offers all four to
-- this tab first and only passes them on when it says no, so this is the whole boundary between
-- the two windows that can own a purchase.
--
-- Holding the slot is the ordinary answer. A stranded record is the other one: the purchase that
-- left it RELEASED the slot on its way out, so an event gated on ownership alone could never
-- reach the branch that books it. What a stranded record may never do is take an event from
-- somebody who is holding the slot -- that purchase owns its own terminals. ANY claim of theirs,
-- not only one IsBusy still reports: the Sniper re-stamps its claim at every stage it holds a
-- purchase in and at Confirm (GC.Sniper._ArmStall), but a confirmed purchase's success can still
-- land past GC.PurchaseSlot.MAX_SECONDS after the last stamp, with the claim still in place, and a
-- stranded record here would have taken it.
--
-- Nor may it take one when the Sniper holds a stranded confirm of its own. A commodity event
-- carries nothing that could say which window's it is, so with a record on both sides the answer
-- is the same fail-closed no that two records of this tab's own get from takeStranded.
local function mayOwnTerminal()
  if GC.PurchaseSlot then
    local owner = GC.PurchaseSlot.Owner()
    if owner == "buy" then return true end
    if owner ~= nil then return false end
  end
  if GC.Sniper and GC.Sniper.HasStrandedConfirmed and GC.Sniper.HasStrandedConfirmed() then
    return false
  end
  return (liveStranded()) > 0
end

-- Defined with the NOW refresh at the foot of this file (it is the same question a keys batch
-- asks), declared here because the quote path needs it too: an item the client will not sell as
-- a commodity has no commodity book, and telling the two apart is what keeps this tab from
-- reporting an empty market for a lot list that is full.
local askableItem

-- Items the client has answered as ITEMS (ITEM_SEARCH_RESULTS_UPDATED) for a search this tab sent
-- the commodity way, because the item's key was not cached yet and `askableItem` took the unknown
-- for a commodity. The item buffer answers on its own event, which a commodity quote never hears:
-- the line sat on "..." for BD.QUOTE_SECONDS. Said once, remembered for the session.
local seenAsItem = {}

-- One line in the wait log (Core/BuyWaitDiag.lua), when the player has it on.
local function waitNote(wait, what, detail)
  if GC.BuyWaitDiag then GC.BuyWaitDiag.Note(wait, what, detail) end
end

-- Whether the client holds the item's auction house details right now, asked for when it does not.
-- Without them it drops a search for the item without a word: nothing is sent and nothing answers,
-- not even a throttle event, and on WoW: Forever MakeItemKey also leaves the item level out of
-- the key, so it names nothing on sale. There a list line sat on "..." for ten seconds a press,
-- round and round, and nothing could be bought (probe 08.11). The client lets the details go
-- again within seconds there, so this is asked right before a search goes, never remembered;
-- ITEM_KEY_ITEM_INFO_RECEIVED says when they are in (GC.Buy.OnItemKeyInfo).
local function keyInfoIn(itemID)
  if not (C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo and C_AuctionHouse.MakeItemKey) then return true end
  local ok, info = pcall(function() return C_AuctionHouse.GetItemKeyInfo(C_AuctionHouse.MakeItemKey(itemID)) end)
  if ok and type(info) == "table" then return true end
  if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, itemID) end
  return false
end

-- keyInfoIn, or its details asked for BD.DETAILS_SECONDS ago and still not in: then the search goes
-- without them once, and the next one waits again.
GC.Buy._detailsAskedAt = {}
local function detailsReady(itemID)
  local asked = GC.Buy._detailsAskedAt
  if keyInfoIn(itemID) then asked[itemID] = nil return true end
  if not asked[itemID] then asked[itemID] = time() return false end
  if time() - asked[itemID] < BD.DETAILS_SECONDS then return false end
  asked[itemID] = nil
  return true
end

-- Whether the client says this key is a commodity.
local function isCommodityKey(itemKey)
  if not (C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo) then return false end
  local ok, info = pcall(C_AuctionHouse.GetItemKeyInfo, itemKey)
  return ok and type(info) == "table" and info.isCommodity == true
end

-- The client's single commodity buffer read as a price ladder: cheapest level first, in the
-- { unit, qty } shape Core/BuyRun.lua's PurchaseQuantity walks. Level 1 is the probe -- a nil
-- there means the buffer is holding some other item's book entirely, which is the only way this
-- tab can tell its own answer from whatever the last search left behind.
--
-- The player's own units come out of every level: nobody can buy their own auction, so a plan
-- built on them fills from stock that will never be sold. Same subtraction, same reason, as
-- UI/SniperFrame.lua's commodityBook and GC.SellPositions.CheapestCompetingUnit.
local function ladderFor(itemID)
  if not (C_AuctionHouse and C_AuctionHouse.GetNumCommoditySearchResults
      and C_AuctionHouse.GetCommoditySearchResultInfo) then return nil end
  local ok, first = pcall(C_AuctionHouse.GetCommoditySearchResultInfo, itemID, 1)
  if not ok or type(first) ~= "table" then return nil end
  local count = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
  if count > BD.MAX_LEVELS then count = BD.MAX_LEVELS end
  local ladder = {}
  for i = 1, count do
    local info = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
    if type(info) == "table" and info.unitPrice then
      local mine = 0
      if type(info.numOwnerItems) == "number" then
        mine = info.numOwnerItems
      elseif info.containsOwnerItem == true then
        -- A level the client will not split counts as the player's own in full. On the buy side
        -- that errs towards seeing LESS stock than there is, which refuses a fill rather than
        -- planning one that cannot happen.
        mine = info.quantity or 0
      end
      local quantity = (info.quantity or 0) - mine
      if quantity > 0 then ladder[#ladder + 1] = { unit = info.unitPrice, qty = quantity } end
    end
  end
  if #ladder == 0 then return nil end
  return ladder
end

-- How far over its ceiling the cheapest level the cap refused sits, and whose ceiling it is
-- (Core/BuyRun.lua's `capFrom`: "yours", "target" or "default"). Computed whenever the cap
-- stopped the ladder -- before the first unit or part-way through a partial fill.
--
-- A line with an absolute ceiling (the player's own price, or an alert group's target) is
-- measured against THAT number: the site's usual price is not what refused the lot, and an alert
-- set below usual -- which is what an alert is for -- reported a NEGATIVE amount over usual. A
-- percentage that is not over anything is not a reason, so it is left unsaid and the caller says
-- what it says when there is nothing to buy.
local function overUsualPct(line, ladder)
  if not (line and line.cap) then return nil end
  local target = line.capFrom == "target" or line.capFrom == "yours"
  local against = target and line.cap or line.usual
  if not (against and against > 0) then return nil end
  for _, level in ipairs(ladder or {}) do
    if level.unit > line.cap then
      local pct = math.floor(level.unit * 100 / against) - 100
      if pct <= 0 then return nil end
      return pct, line.capFrom
    end
  end
  return nil
end

-- The quote in hand, judged again against its line as the line is now. A cap the player moved
-- (the cap box, the row menu, the dock's raise, the run's percent) or units that arrived since the
-- read change what the next press may spend -- and a press must never spend what the line's cap
-- now refuses. The book is the one the quote read; nothing is asked again. Run on every refresh,
-- so every path that moves a cap is covered by the one place that re-reads it.
-- A gear line's read judged against its line (defined with the lot read, below `failAttempt`).
local judgeLots, armLot

local function rejudgeQuote()
  local attempt = GC.Buy._attempt
  if not (current and attempt and attempt.stage == "quoted" and quoteFresh(attempt)) then return end
  local seen = quotes[attempt.id]
  local line = lineFor(attempt.id)
  -- A gear line: the lot the next press bids on is chosen again from the same rows, so a press can
  -- never bid over a cap that moved down or past a wallet that emptied. A whole-item read that now
  -- finds a lot under a raised cap searches that lot's own key, which is what a bid needs, and so
  -- does an armed one when the raised cap lets a cheaper variant in (GC.Buy._CheaperVariant).
  if line and attempt.lots then
    local lot = judgeLots(attempt, line)
    local cheaper = GC.Buy._CheaperVariant(attempt, line, lot)
    if cheaper then
      GC.Buy._ArmVariant(attempt, cheaper)
    elseif lot and attempt.phase == "all" then
      armLot(attempt, lot)
    end
    return
  end
  if not (line and seen and seen.ladder) then return end
  local qty, total, capped = current:PurchaseQuantity(line.itemID, seen.ladder)
  attempt.qty, attempt.total, attempt.capped = qty, total, capped
  seen.qty, seen.total, seen.capped = qty, total, capped
  attempt.overPct, attempt.overTarget = nil, nil
  if capped then attempt.overPct, attempt.overTarget = overUsualPct(line, seen.ladder) end
end

-- The site measures the cheap hour in UTC; a player reads realm time. The client knows both:
-- C_DateAndTime.GetCurrentCalendarTime() is realm time and date("!*t", GetServerTime()) is the
-- same instant in UTC, so their difference is this realm's offset. Without both there is no
-- offset to apply, and an hour in the wrong timezone is worse than no hour -- nil says nothing.
local function serverHour(utcHour)
  if type(utcHour) ~= "number" or utcHour ~= math.floor(utcHour)
      or utcHour < 0 or utcHour > 23 then return nil end
  if not (C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and GetServerTime and date) then
    return nil
  end
  local localOk, calendar = pcall(C_DateAndTime.GetCurrentCalendarTime)
  if not localOk or type(calendar) ~= "table" or type(calendar.hour) ~= "number" then return nil end
  local utcOk, utc = pcall(date, "!*t", GetServerTime())
  if not utcOk or type(utc) ~= "table" or type(utc.hour) ~= "number" then return nil end
  local offset = (calendar.hour - utc.hour) % 24
  return (utcHour + offset) % 24
end

-- "usually cheapest around 05:00 · -18%". A statement about the last fortnight of this region's
-- hourly history and nothing more: the word is "usually", never "will be". nil whenever the site
-- was not sure enough to send a figure, or the client cannot place the hour.
local function cheapHourText(line)
  if not line or type(line.cheapPct) ~= "number" or line.cheapPct >= 0 then return nil end
  local hour = serverHour(line.cheapHour)
  if not hour then return nil end
  return (GC.L["usually cheapest around %s · %d%%"])
    :format(("%02d:00"):format(hour), math.floor(line.cheapPct))
end

local function throttleReady()
  if GC.Util and GC.Util.ThrottleReady then return GC.Util.ThrottleReady() end
  return (C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady
    and C_AuctionHouse.IsThrottledMessageSystemReady()) or false
end

-- CancelCommoditiesPurchase fires NONE of the three terminal events (the addon's engineering notes), so it is
-- only ever used to hand a started-but-unconfirmed purchase back to the client -- never to end
-- an attempt this tab is still waiting on an event for.
local function cancelStartedPurchase()
  if C_AuctionHouse and C_AuctionHouse.CancelCommoditiesPurchase then
    C_AuctionHouse.CancelCommoditiesPurchase()
  end
end

-- The dock's Cancel at CONFIRM: the quote goes back to the client and the slot with it. Exactly
-- what the confirm stage's own timeout does (retireStalled) minus the "expired" word: the quote
-- had arrived, so nothing is still coming, and CancelCommoditiesPurchase fires no event.
function GC.Buy._CancelConfirm()
  local attempt = GC.Buy._attempt
  if not (attempt and attempt.stage == "confirm") then return false end
  cancelStartedPurchase()
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  logAttempt(lineFor(attempt.id), GC.L["Cancel"])
  GC.Buy._attempt = nil
  GC.Buy.RefreshIfShown()
  return true
end

-- Somebody else's Start has replaced the client's one commodity purchase (Core/Init.lua's
-- foreignQuote): Blizzard's own buy window, or another addon. What this tab still waited on there
-- -- a drain's late quote, a Start unanswered, a quote not confirmed -- is gone from the server,
-- and a Cancel now would hand back THEIRS. Dropped as bookkeeping only, as the Deals window drops
-- its own (GC.Sniper._LostSlot). A confirmed attempt is left alone: its answer comes ahead of
-- anything of theirs, and it may have taken gold.
function GC.Buy._OnForeignPurchase()
  if GC.Buy._drain then GC.Buy._EndDrain() end
  local attempt = GC.Buy._attempt
  if not (attempt and (attempt.stage == "started" or attempt.stage == "confirm")) then return end
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  logAttempt(lineFor(attempt.id), GC.L["another purchase took over: nothing was confirmed"])
  GC.Buy._attempt = nil
  GC.Buy.RefreshIfShown()
end

local armStall, retireStalled

-- Re-armed for whatever the attempt has just become, not once at the start. EVERY post-start
-- stage needs a way out: `started` and `confirming` are waits on the server, `confirm` is a wait
-- on the player, and any of the three left un-timed holds the shared slot and keeps
-- GC.Buy.OwnsCommodityPurchase true -- which stands Core/PurchaseCapture.lua down for that item,
-- so the player's own ordinary auction-house buys of it stop being recorded, until /reload.
-- `stall` is bumped on every arming so only the newest timer of an attempt can fire.
armStall = function(attempt, seconds)
  -- The claim is re-stamped here, not only taken at the start. GC.PurchaseSlot expires a claim
  -- MAX_SECONDS after it was STAMPED, while these timers are armed from now: a confirm click at
  -- t+19 is watched until t+39 against a claim stamped at t, so from t+30 the Sniper could take
  -- the slot out from under a purchase this tab is still holding. Re-claiming by the current
  -- owner always succeeds and re-stamps (Core/PurchaseSlot.lua).
  if GC.PurchaseSlot then GC.PurchaseSlot.Claim("buy") end
  -- When this wait runs out, for the CONFIRM countdown (actionLabel, GC.Buy.TickCountdown).
  attempt.stallEnds = (GetTime and GetTime() or time()) + seconds
  attempt.countdownShown = nil
  if not (C_Timer and C_Timer.After) then return end
  attempt.stall = (attempt.stall or 0) + 1
  local token, stall = attempt.token, attempt.stall
  C_Timer.After(seconds, function() retireStalled(token, stall) end)
end

-- What the player just bought, filed as cost: the addon's OWN basis, which never leaves the
-- client -- the same acquisitions path a hand-entered auction house cost takes
-- (Core/Acquisitions.lua). The site learns about the same purchase through the ledger row
-- recordLedgerBuy writes below; `runCode` rides on both, so either can say which shopping run
-- the gold went to.
local function recordAcquisition(itemID, name, qty, total, at, runCode, itemKey)
  if not (GC.Acquisitions and GC.Acquisitions.Record and GC.Acquisitions.PositionKey) then return end
  local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
  acquisitionSeq = acquisitionSeq + 1
  GC.Acquisitions.Record({
    source = "goldcap_buy",
    itemID = itemID,
    -- A gear lot is filed under its own item key (level, suffix), a commodity under the item.
    positionKey = itemKey and GC.Acquisitions.PositionKey(itemID, itemKey, false)
      or GC.Acquisitions.PositionKey(itemID, nil, true),
    itemName = name,
    quantity = qty,
    total = total,
    acquiredAt = at,
    runCode = runCode,
    character = context and context.char or nil,
    region = context and context.region or nil,
    -- `at` is an epoch second, not money -- but it is still a value %d silently mishandles once
    -- WoW's own client crosses the same +-2^31 ceiling (2038), so it goes through
    -- GC.Util.IntText for the same reason every copper figure in this sweep does.
    evidenceKey = ("goldcap-buy:%d:%s:%d"):format(itemID, GC.Util.IntText(at), acquisitionSeq),
  })
end

-- The same purchase, filed a second time where the site can see it. The acquisition above is the
-- addon's own cost basis and never leaves the client; a ledger row is what the companion
-- uploads, which is how goldcap.gg can say what a shopping run actually cost. `goldcap_buy` is a
-- source the site's API learned in 1.32 -- it ships before this addon version, deliberately, so
-- no player's upload can be rejected for carrying a source the server has not heard of.
--
-- No natural dedupe key exists (two identical buys a second apart are two real buys), so the key
-- carries a counter, exactly as GC.Ledger.RecordSniperBuy's does.
--
-- `mv`: the line's usual price per unit at the moment of the purchase -- the number its cap was
-- built on -- in whole copper, from which the site says how far under market a run was bought.
-- Left off (nil, so the row has no such field) when the line had no usual price.
local function recordLedgerBuy(itemID, name, qty, total, at, runCode, mv)
  if not (GC.Ledger and GC.Ledger.Append) then return end
  local context = GC.Ledger.Context and GC.Ledger.Context() or nil
  ledgerSeq = ledgerSeq + 1
  GC.Ledger.Append({
    key = "buyrun" .. "\1" .. itemID .. "\1" .. at .. "\1" .. ledgerSeq,
    kind = "buy",
    source = "goldcap_buy",
    itemID = itemID,
    itemName = name,
    qty = qty,
    total = total,
    cut = 0,
    deposit = 0,
    pending = false,
    runCode = runCode,
    at = at,
    char = context and context.char or nil,
    region = context and context.region or nil,
    mv = mv,
  })
end

-- Whether the line's last read found nothing on offer, for as long as that read is worth drawing.
function GC.Buy._NoneUp(line)
  local seen = quotes[line.id]
  return seen ~= nil and seen.ladder == false and (time() - (seen.at or 0)) <= BD.LADDER_SECONDS
end

-- The next line still worth buying, starting after `itemID` and wrapping -- so finishing the
-- last line of a run lands on the first one that is still open rather than on nothing. A line just
-- found with nothing on offer waits for the rest: the dock came back to one after every purchase, and
-- the next had to be picked by hand (owner's recording, 22.12).
local function nextOpenAfter(id)
  if not current then return nil end
  local lines = current:Lines()
  if #lines == 0 then return nil end
  local from = 0
  for i, line in ipairs(lines) do
    if line.id == id then from = i break end
  end
  local empty = nil
  for offset = 1, #lines do
    local line = lines[(from + offset - 1) % #lines + 1]
    if buyable(line) then
      if not GC.Buy._NoneUp(line) then return line.id end
      empty = empty or line.id
    end
  end
  return empty
end

-- A read of the dock's line found nothing on offer, or nothing as cheap as a vendor: the dock goes on
-- to the next line that may have something, as it does after a purchase. Not off a line the player
-- picked: that one says so.
function GC.Buy._CarryOn(attempt)
  local line = lineFor(attempt.id)
  -- Gone to a vendor, the repaint took the dock on already (renderRows): its new line is asked for.
  if line and line.vendor and GC.Buy._focus ~= line.id then
    GC.Buy._AskFocus()
    return
  end
  if GC.Buy._attempt ~= attempt or attempt.stage ~= "quoted" or not line
      or not (line.vendor or GC.Buy._NoneUp(line))
      or GC.Buy._focus ~= line.id or GC.Buy._picked == line.id then
    return
  end
  local onward = lineFor(nextOpenAfter(line.id))
  if not onward or GC.Buy._NoneUp(onward) then return end
  GC.Buy._focus = onward.id
  GC.Buy.RefreshIfShown()
  GC.Buy._AskFocus()
end

-- Books one commodity purchase that really happened: against the run it was bought for, as cost
-- in the acquisition store, and as a ledger row for the site. Shared by the ordinary confirmed
-- path and by the late answer to an attempt the confirming timeout had already given up on --
-- the gold left the bags either way.
--
-- The run can be swapped or resynced while a purchase is in the air; crediting these units to
-- lines that were not what was bought against would be worse than not crediting them at all. The
-- cost itself is recorded regardless -- the gold moved and the items are real. The acquisition
-- and the ledger row are the same fact filed twice and are written in the one guard below, so
-- they can never disagree about whether a purchase happened.
-- `id`: the line it was bought for, the item itself unless its list has it on more than one line.
local function settlePurchase(itemID, qty, total, runCode, itemKey, id)
  id = id or itemID
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  qty, total = qty or 0, total or 0
  local line = lineFor(id)
  -- Booked whatever is on screen now -- the BUY search may have put the list aside, with nothing
  -- opened -- since the gold moved either way.
  if qty > 0 and total > 0 then
    local at = time()
    -- Read before RecordPurchase re-counts the line. `usual` is the auction house's price on a line a
    -- vendor sells too, never the merchant's.
    local mv = (line and type(line.usual) == "number" and line.usual > 0)
      and math.floor(line.usual) or nil
    if current and runCode == current:Code() then current:RecordPurchase(id, qty, total, at) end
    -- A purchase from the BUY search is booked like any other, against no list.
    local listCode = not (GC.BuySearch and GC.BuySearch.IsCode(runCode)) and runCode or nil
    recordAcquisition(itemID, line and GC.Buy._ItemName(line) or nil, qty, total, at, listCode, itemKey)
    recordLedgerBuy(itemID, line and GC.Buy._ItemName(line) or nil, qty, total, at, listCode, mv)
    -- On its way to the mailbox: HAVE counts it from now on (Core/MailStock.lua, retail only).
    if GC.MailStock then
      local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
      GC.MailStock.Bought(context and context.char, itemID, qty)
    end
  end
  logAttempt(line, (GC.L["bought %d for %s"]):format(qty, formatAmount(total)), itemID)
  -- The purchase is booked against the run whether or not the units have arrived: the auction
  -- house delivers them as mail. On retail HAVE counts what waits in the mailbox (haveSplit); on
  -- WoW: Forever it moves only once the player empties the mailbox, and `buy` is
  -- need - max(have, bought) so the line is right in the meantime. HAVE is re-counted anyway, and
  -- the next line that still needs something takes the focus, so Enter carries on down the run
  -- without reaching for the mouse.
  scanBags()
  GC.Buy._focus, GC.Buy._picked = nextOpenAfter(id), nil
  -- A result of the BUY search is all its run has: the dock stays on it and says what it came to, and
  -- its row counts one lot fewer.
  if GC.BuySearch and GC.BuySearch.IsCode(runCode) and GC.Buy._SearchRun() then
    GC.Buy._focus = GC.Buy._focus or id
    GC.BuySearch.OnBought(qty)
  end
  -- The dock's line -- the next one, or this same gear line with more to buy -- is read again.
  GC.Buy._quotedFocus = nil
  GC.Buy._listMeta = {}
  GC.Buy.RefreshIfShown()
end

-- A late FAILED or PRICE_UNAVAILABLE for a confirm this tab had given up on is the answer it was
-- waiting for: the purchase did NOT happen. Attributed exactly as takeStranded attributes a
-- success, and no looser: with two records live neither can be named, and the failure is not
-- this tab's to take; with one, it is taken only while the attempt on screen is still that very
-- confirm at `unknown`. Anything else -- the player has moved on to another line, or the failure
-- is from their own purchase on Blizzard's pane, which claims no slot -- is evidence about some
-- other purchase, and a warning lifted on it would leave a live BUY button over units that may
-- still arrive. Returns true only when a record was consumed.
local function dropStrandedOnFailure()
  local count, itemID = liveStranded()
  if count ~= 1 then return false end
  local attempt = GC.Buy._attempt
  if not (attempt and attempt.stage == "unknown" and attempt.itemID == itemID) then return false end
  GC.Buy._stranded[itemID] = nil
  attempt.stage = "failed"
  logAttempt(lineFor(itemID), GC.L["purchase failed. Try again"], itemID)
  GC.Buy.RefreshIfShown()
  return true
end

local function failAttempt(attempt)
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  attempt.stage = "failed"
  logAttempt(lineFor(attempt.id))
  GC.Buy.RefreshIfShown()
end

-- ---------------------------------------------------------------------------
-- A gear line's read (BUY 2.0 week 2). Anything the client will not sell as a commodity is bought
-- one lot per press with PlaceBid, which the BUY 2.0 probe (2026-10-01, both games) measured:
--   * it buys only while the auction house's current search is a BUY search for the lot's exact
--     item key; with any other search in between it returns, says nothing and buys nothing;
--   * a buy search on the bare key (item level 0, suffix 0) finds no lots for gear that has item
--     level or suffix variants -- only the variant's own key does.
-- So a read is two searches. First a SELL search on the bare key: Blizzard's own sell frame sends
-- exactly that for equipment, "so you can compare to similar items" (ConvertItemSellItemKey in
-- Blizzard_AuctionHouseUtil.lua, the same in both games), and its rows are every variant's lots,
-- each with its own item key. Then a buy search on the chosen lot's own key; its answer is what a
-- press bids on, and nothing may search in between (GC.Buy.HoldsSearch, GC.Buy._WatchSearches).
-- ---------------------------------------------------------------------------

local function lotSorts()
  local order = Enum and Enum.AuctionHouseSortOrder and Enum.AuctionHouseSortOrder.Buyout
  if not order then return {} end
  return { { sortOrder = order, reverseSort = false } }
end

-- The rows the client holds for `key`, as the client gives them, and whether that is its whole
-- answer. A key with no rows and no full answer has not been answered yet.
local function readItemRows(key)
  local found = {}
  local ah = C_AuctionHouse
  if not (ah and ah.GetNumItemSearchResults and ah.GetItemSearchResultInfo) then return found, false end
  local n = ah.GetNumItemSearchResults(key) or 0
  for i = 1, math.min(n, BD.MAX_LOTS) do
    local ok, info = pcall(ah.GetItemSearchResultInfo, key, i)
    if ok and type(info) == "table" then found[#found + 1] = info end
  end
  local full = ah.HasFullItemSearchResults and ah.HasFullItemSearchResults(key) or false
  return found, full
end

-- The lot the next press would bid on (GC.BuyLots.Next: at or under the cap, at or above the item
-- level, within the wallet), from the rows of the search the read is on. Only an armed read -- the
-- answer to the lot's own key -- has a lot a press may bid on; the whole-item read only says which
-- key to arm. Returns that lot either way.
judgeLots = function(attempt, line)
  local armed = attempt.phase == "arm"
  local list = (armed and attempt.armLots or attempt.lotList) or {}
  local lot, why = GC.BuyLots.Next(list, line.cap, line.minIlvl, GetMoney and GetMoney() or nil, line.version)
  attempt.lot = armed and lot or nil
  attempt.lotWhy = why
  attempt.qty = attempt.lot and 1 or 0
  attempt.total = attempt.lot and attempt.lot.buyout or 0
  attempt.capped = why == "over"
  return lot
end

-- The armed search, when the throttle lets it go: a buy search on the lot's own key, the player's
-- own lots in rows of their own. `armSeq` is the search count right after it went (the post-hooks
-- count our own send too), so any search after it -- ours, Blizzard's pane, another addon --
-- voids the read (quoteFresh).
local function sendArm(attempt)
  if not (attempt and attempt.armDue) then return false end
  -- Held, like a quote, until the client holds the item's details (GC.Buy.OnItemKeyInfo sends it).
  if not detailsReady(attempt.itemID) then return false end
  if not throttleReady() then return false end
  if GC.Util and GC.Util.ClaimThrottleSend and not GC.Util.ClaimThrottleSend("buy-arm") then return false end
  attempt.armDue, attempt.askedAt = nil, time()
  C_AuctionHouse.SendSearchQuery(attempt.key, lotSorts(), true)
  if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("buy-arm") end
  attempt.armSeq = GC.Buy._searchSeq or 0
  if GC.Sniper and GC.Sniper._NoteSearchSent then GC.Sniper._NoteSearchSent(attempt.key) end
  if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteAddonSearch then GC.AuctionHouseTab.NoteAddonSearch() end
  return true
end

armLot = function(attempt, lot)
  attempt.phase, attempt.stage, attempt.askedAt, attempt.armDue = "arm", "quoting", time(), true
  attempt.key = C_AuctionHouse.MakeItemKey(attempt.itemID, lot.itemLevel or 0, lot.itemSuffix or 0,
    lot.species or 0)
  attempt.lot, attempt.qty, attempt.total, attempt.armLots, attempt.armSeq = nil, 0, 0, nil, nil
  sendArm(attempt)
end

-- What a gear line's read draws (the tooltip's ladder, PRICE EACH, the row's word, the dock's
-- price groups): every variant's lots it has seen, and what the rest of the line would cost, each
-- lot at its own price.
local function noteLots(line, attempt, lot)
  local levels = GC.BuyLots.AsLevels(attempt.lotList, line.minIlvl, line.version)
  -- `false` is a book read and found empty; one that could not be read by its name says nothing.
  local ladder = #levels > 0 and levels
  if not ladder and attempt.unsure then ladder = nil end
  quotes[line.id] = { qty = lot and offered(line) or 0, total = lot
      and GC.BuyLots.Cost(attempt.lotList, offered(line), line.minIlvl, line.version) or 0,
    at = time(), capped = attempt.lotWhy == "over", ladder = ladder,
    lots = attempt.lotList, named = attempt.named, session = sessionToken }
  if ladder ~= nil then current:SeeAuction(line.id, ladder and ladder[1].unit) end
end

-- ITEM_SEARCH_RESULTS_UPDATED, routed by Core/Init.lua: the answer to a gear line's read, or the
-- client refreshing the armed key's lots by itself after a purchase (one lot fewer, no new query).
-- The rows are read under the key this tab sent, the only key the client answers for, so a key
-- with no rows and no full answer yet is not this read's answer. Once a lot's own key is armed, an
-- event about another variant of the item is somebody else's.
function GC.Buy.OnItemResults(itemKey)
  local attempt = GC.Buy._attempt
  local id = type(itemKey) == "table" and itemKey.itemID or nil
  waitNote("event", "ITEM_SEARCH_RESULTS_UPDATED", ("item=%s level=%s attempt=%s/%s look=%s"):format(
    tostring(id), tostring(type(itemKey) == "table" and itemKey.itemLevel or nil),
    attempt and tostring(attempt.itemID) or "none", attempt and tostring(attempt.stage) or "-",
    GC.Buy._look and tostring(GC.Buy._look.itemID) or "none"))
  -- A search sent the commodity way (a hover's look, or a line quoted before the client knew its
  -- key) that the client answers with ITEM rows: the item is not a commodity, and the commodity
  -- event this wait is for will never come. Closed here; the line is asked again as the gear line it
  -- is (`quote` reads `seenAsItem` through askableItem). Never for a key the client calls a
  -- commodity: that answer is somebody else's search.
  if id and not isCommodityKey(itemKey) then
    local look = GC.Buy._look
    local commodityAsk = attempt ~= nil and attempt.stage == "quoting" and not attempt.lots and attempt.itemID == id
    local lookAsk = look ~= nil and look.itemID == id
    if commodityAsk or lookAsk then
      seenAsItem[id] = true
      if lookAsk then GC.Buy._look = nil end
      if commodityAsk then GC.Buy._attempt, GC.Buy._quotedFocus = nil, nil end
      waitNote("quote", "closed by ITEM_SEARCH_RESULTS_UPDATED", ("item=%s was asked as a commodity"):format(id))
      GC.Buy.RefreshIfShown()
      return
    end
  end
  if not (attempt and attempt.lots and type(itemKey) == "table" and itemKey.itemID == attempt.itemID) then
    return
  end
  local sent = attempt.key or {}
  if attempt.phase == "arm" and itemKey.itemLevel ~= nil
      and ((itemKey.itemLevel or 0) ~= (sent.itemLevel or 0) or (itemKey.itemSuffix or 0) ~= (sent.itemSuffix or 0)
        or (itemKey.battlePetSpeciesID or 0) ~= (sent.battlePetSpeciesID or 0)) then
    return
  end
  -- A bid is out: the refresh that follows a purchase is read once its completion has booked it.
  if attempt.stage == "bidding" then
    attempt.refreshed = true
    return
  end
  if not (attempt.stage == "quoting" or (attempt.stage == "quoted" and attempt.phase == "arm")) then return end
  if attempt.armDue then return end
  local line = lineFor(attempt.id)
  if not (current and buyable(line)) then
    GC.Buy._attempt = nil
    return
  end
  local answer, full = readItemRows(sent)
  if #answer == 0 and not full then return end
  -- A whole-item read answered with no rows where the game files an item's variants apart: read on
  -- by the item's name (GC.Buy._StepByName).
  if attempt.phase == "all" and #answer == 0 and GC.Buy._ReadByName(attempt) then
    attempt.byName, attempt.askedAt = true, time()
    GC.Buy._StepByName(attempt)
    return
  end
  GC.Buy._SettleRead(attempt, line, GC.BuyLots.FromRows(answer), sent)
end

-- The lot of another variant an armed read goes on to instead of `lot`, the armed variant's own
-- cheapest under the cap: one the whole-item read saw for less, or any under the cap when the armed
-- variant has none left (sold before its own read, or bought out by this line's last press). Nil
-- when the armed lot is the cheapest known, and once a read has gone on BD.MAX_REARMS times.
-- After a purchase the client refreshes the bought variant alone, and its next lot was offered as
-- it came: 1g 1s for Ranger Leggings with two more of another suffix up at 80s (owner's recording, 22.12).
function GC.Buy._CheaperVariant(attempt, line, lot)
  if attempt.phase ~= "arm" then return nil end
  if (attempt.rearms or 0) >= (line.version and BD.MAX_REARMS_PINNED or BD.MAX_REARMS) then return nil end
  local other = GC.BuyLots.Next(attempt.lotList or {}, line.cap, line.minIlvl, GetMoney and GetMoney() or nil,
    line.version)
  if not other or (lot and other.buyout >= lot.buyout) then return nil end
  return other
end

function GC.Buy._ArmVariant(attempt, lot)
  attempt.rearms = (attempt.rearms or 0) + 1
  armLot(attempt, lot)
end

-- A read's lots in hand: the whole-item read's, which arm the cheapest lot's own key, or the armed
-- key's, which a press bids on.
function GC.Buy._SettleRead(attempt, line, lots, sent)
  GC.Buy._LearnVersions(attempt.itemID, lots)
  if attempt.phase == "arm" then
    attempt.armLots = lots
    attempt.lotList = GC.BuyLots.Replace(attempt.lotList, lots, sent)
  else
    attempt.lotList = lots
  end
  local lot = judgeLots(attempt, line)
  if attempt.phase == "all" and lot and GC.Buy._ReadArmed(attempt, lot) then
    attempt.phase, attempt.armLots, attempt.armSeq = "arm", lots, attempt.keySeq
    lot = judgeLots(attempt, line)
  end
  local cheaper = GC.Buy._CheaperVariant(attempt, line, lot)
  attempt.stage, attempt.quotedAt = "quoted", time()
  noteLots(line, attempt, cheaper or lot)
  if attempt.phase == "all" and lot then
    armLot(attempt, lot)
  elseif cheaper then
    GC.Buy._ArmVariant(attempt, cheaper)
  elseif attempt.phase == "arm" and not lot and attempt.afterBuy then
    -- Bought out, and no other variant to go on to: the item is read whole again on the next tick.
    -- Any other read says what it found.
    GC.Buy._attempt, GC.Buy._quotedFocus = nil, nil
  end
  logAttempt(line)
  GC.Buy.RefreshIfShown()
  GC.Buy._CarryOn(attempt)
end

-- A gear line whose bare key answered no rows, read on by the item's name where the game files an
-- item's variants under keys of their own (GC.Buy._ReadByName: never on retail, whose sell search
-- on the bare key answers every variant; WoW: Forever's is in UI/BuyFrame_Camelot.lua). The browse
-- by name is GC.Sniper's, the one DEALS' Check sends (GC.Sniper._SendNaming), its answer kept a
-- minute; each variant it names is one lot at its cheapest price (GC.BuyLots.FromVariants), and the
-- read goes on as a whole-item read does: the cheapest variant under the cap is armed, and its own
-- key's search reads its lots. What those searches and purchases have shown since stands over the
-- kept browse, which goes on naming a variant sold out: each was searched again, a second apiece,
-- before the one still up (owner's recording, 22.12). With every variant it named gone, the browse is
-- asked anew.
function GC.Buy._ReadByName() return false end

-- Whether a gear line is read by the item's name from the start, its bare key known to answer none of
-- its lots: that search was a throttle turn spent on nothing before every suffixed piece (owner's
-- recording, 22.12). Never on retail; WoW: Forever's is in UI/BuyFrame_Camelot.lua. What a browse by
-- the name said of an item, true for variants filed by suffix, is kept in `_bySuffix` for the session.
function GC.Buy._NameFirst() return false end
GC.Buy._bySuffix = GC.Buy._bySuffix or {}

function GC.Buy._LearnFiling(itemID, entry)
  if not entry then return end -- nothing up says nothing
  local suffixed = false
  for _, v in ipairs(entry.variants) do suffixed = suffixed or (v.itemSuffix or 0) ~= 0 end
  GC.Buy._bySuffix[itemID] = suffixed
end

-- The version of a browse variant (a lot GC.BuyLots.FromVariants made, `lot`) of item `itemID`, a
-- bonus key, or nil when it is not known: a line that names its versions arms only variants of
-- them (Core/BuyLots.lua). Nil here; WoW: Forever's, the one game that reads by name, is in
-- UI/BuyFrame_Camelot.lua.
function GC.Buy._VersionOfKey() return nil end

-- What the session learnt of each key's version from its own rows (GC.Buy._SettleRead): a key whose
-- rows all carry one version is that version, read back by GC.Buy._KnownVersion. A key seen with
-- two, or with a row of no version, is none.
GC.Buy._keyVersions = GC.Buy._keyVersions or {}

-- A field, not a top-level local: this file's local headroom is small (docs/addon/AGENTS.md).
function GC.Buy._VersionKey(itemID, lot)
  return ("%d/%d/%d/%d"):format(itemID or 0, lot.itemLevel or 0, lot.itemSuffix or 0, lot.species or 0)
end

function GC.Buy._LearnVersions(itemID, lots)
  local seen = {}
  for _, lot in ipairs(lots or {}) do
    if lot.auctionID ~= 0 then
      local key = GC.Buy._VersionKey(itemID, lot)
      if lot.ver == nil or (seen[key] ~= nil and seen[key] ~= lot.ver) then
        seen[key] = false
      elseif seen[key] == nil then
        seen[key] = lot.ver
      end
    end
  end
  for key, ver in pairs(seen) do GC.Buy._keyVersions[key] = ver or nil end
end

function GC.Buy._KnownVersion(itemID, lot)
  return GC.Buy._keyVersions[GC.Buy._VersionKey(itemID, lot)]
end

-- One step of that wait, from GC.Buy.Tick: the read goes on once the browse has answered (lots or
-- none), waits while it cannot go yet, goes on with no lots when none will go, and is let go of once
-- the wait outlived BD.QUOTE_SECONDS. Returns whether it is still waiting.
function GC.Buy._StepByName(attempt)
  if GC.Buy._attempt ~= attempt or attempt.stage ~= "quoting" or attempt.phase ~= "all" then
    attempt.byName = nil
    return false
  end
  local id = attempt.itemID
  local fresh, seen = GC.Sniper._NamedFresh(id), quotes[attempt.id]
  local entry = fresh and GC.Sniper._NamedEntry(id) or nil
  local known = entry and seen and seen.named == entry and GC.BuyLots.Known(seen.lots) or nil
  if known and #known == 0 then fresh, entry, known = false, nil, nil end
  if not fresh then
    -- Nobody answered in time: that is not "nothing on offer", and the next press asks again.
    if time() - (attempt.askedAt or 0) >= BD.QUOTE_SECONDS then
      attempt.byName = nil
      GC.Buy.RefreshIfShown()
      return false
    end
    local out = GC.Sniper._SendNaming(id)
    -- The full scan's own pages hold the browse list, and this read holds the pages: each suffixed
    -- piece sat its ten seconds out, and nothing could be bought while a scan ran (owner, 22.12). The
    -- player's purchase goes first; the full list the scan waits for comes all the same.
    if out == "wait" and GC.Sniper.StopBrowsePass then GC.Sniper.StopBrowsePass() end
    if out then return true end
    attempt.unsure = true
  end
  attempt.byName = nil
  local line = lineFor(attempt.id)
  if not (current and buyable(line)) then
    GC.Buy._attempt = nil
    return false
  end
  waitNote("quote", "by name", ("item=%s variants=%s known=%s"):format(id, entry and #entry.variants or 0,
    known and #known or "-"))
  attempt.named = entry
  GC.Buy._LearnFiling(id, entry)
  local lots = known or GC.BuyLots.FromVariants(entry and entry.variants)
  -- A line that names its versions knows each variant's right after the browse (HERO probe P3,
  -- 13.11: the key's sample link answered for all 53 variants then, and was sometimes gone after
  -- the key's own search): one of another version is never armed.
  if line.version then
    for _, lot in ipairs(lots) do lot.ver = lot.ver or GC.Buy._VersionOfKey(id, lot) end
  end
  GC.Buy._SettleRead(attempt, line, lots, attempt.key)
  return false
end

-- A gear line's read begun at its second step, where the first would answer nothing (_NameFirst).
-- Returns whether it was.
function GC.Buy._ReadFirstByName(line)
  if line.exactKey or askableItem(line.itemID) or not GC.Buy._NameFirst(line) then return false end
  attemptSeq = attemptSeq + 1
  local attempt = { id = line.id, itemID = line.itemID, stage = "quoting", token = attemptSeq, askedAt = time(),
    runCode = current and current:Code() or nil, lots = true, phase = "all", byName = true,
    key = C_AuctionHouse.MakeItemKey(line.itemID) }
  GC.Buy._attempt = attempt
  waitNote("quote", "armed", ("item=%s by name at once"):format(line.itemID))
  logAttempt(line)
  -- One that settled at once, off a browse still fresh, has painted itself.
  if GC.Buy._StepByName(attempt) then GC.Buy.RefreshIfShown() end
  return true
end

-- Whether the whole-item read was already the armed one: a buy search (GC.Buy._SendLotRead's answer,
-- kept as the attempt's `keySeq`) on the very key its cheapest lot is filed under, with nothing
-- searched since. That is all PlaceBid asks for, and the same search sent again cost a throttle turn
-- before every buy of plain gear on WoW: Forever (owner's recording, 22.12: the lots on screen, the
-- button on "..." for 1 to 1.8 s more).
function GC.Buy._ReadArmed(attempt, lot)
  local key = attempt.key or {}
  return attempt.keySeq ~= nil and attempt.keySeq == (GC.Buy._searchSeq or 0) and lot.auctionID ~= 0
    and (lot.itemLevel or 0) == (key.itemLevel or 0) and (lot.itemSuffix or 0) == (key.itemSuffix or 0)
    and (lot.species or 0) == (key.battlePetSpeciesID or 0)
end

-- What a unit of the versions a line buys goes for, given what the item goes for: the same, as only
-- WoW: Forever's own scan tells an item's versions apart (UI/BuyFrame_Camelot.lua).
function GC.Buy._VersionUnit(_, _, usual) return usual end

-- A quote that cannot go yet: the line owes it (GC.Buy._ReleaseOwed asks the moment it can), and its
-- button says so (actionLabel). A hover over the line a click is waiting on keeps the click's word.
function GC.Buy._OweQuote(line, clicked)
  GC.Buy._quoteOwed = line.id
  if clicked then
    GC.Buy._owedByClick = line.id
  elseif GC.Buy._owedByClick ~= line.id then
    GC.Buy._owedByClick = nil
  end
  GC.Buy.RefreshIfShown()
end

-- A gear line's first read: a sell search on the bare key, which answers with every variant's lots,
-- the player's own in rows of their own (see "A gear line's read" above). A field, so WoW: Forever,
-- whose server answers no sell search, can read it its own way (UI/BuyFrame_Camelot.lua). Answers
-- true when it was a buy search, which a press may bid on (GC.Buy._ReadArmed): never here.
function GC.Buy._SendLotRead(key, sorts)
  C_AuctionHouse.SendSellSearchQuery(key, sorts, true)
end

-- Asks the auction house for this line's book. One SendSearchQuery, under the addon's own
-- throttle claim, and only when there is nothing better already in hand: a quote younger than
-- BD.QUOTE_SECONDS for this same line is what the next click will spend, and a purchase in
-- flight owns the buffer until it is done.
-- `clicked`: the ask is the player's click, not a hover (final review m10, actionLabel).
local function quote(line, clicked)
  if not buyable(line) then return end
  local attempt = GC.Buy._attempt
  if inFlight(attempt) then return end
  if attempt and attempt.id == line.id
      and (quotePending(attempt) or quoteFresh(attempt)) then return end
  -- A line under a stranded confirm is never re-offered. Its confirm reached the server and
  -- nothing came back, so the units may already be paid for and a fresh quote is an invitation to
  -- buy them twice. Asked of the record, not of the attempt: the attempt is gone the moment the
  -- player's cursor crosses another row.
  if strandedFor(line) then return end
  if not (C_AuctionHouse and C_AuctionHouse.SendSearchQuery and C_AuctionHouse.MakeItemKey) then return end
  -- No auction house session, no question to ask -- and a SendSearchQuery nobody will answer
  -- leaves the board promising a quote that never lands. Same gate as TrySendRefresh's.
  if not (GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()) then return end
  -- Not over an unanswered keys batch -- one still out from the Deals board the player just left,
  -- or this tab's own refresh. A search sent on top of one takes its answer and comes back empty
  -- itself (GC.SellWalk.Advance, seen in game): an empty quote. The line is asked for
  -- again once the batch is gone, if it still has the focus (GC.Buy.Tick).
  -- ...nor over a hover's look still out (lookLine): one question per buffer. Nor over the BUY
  -- search's browse request still unanswered (UI/BuySearch.lua), which a search would answer too.
  -- Nor before the client holds the item's details (keyInfoIn): it would drop the search unsent.
  -- Asked last, so the details are asked for only when nothing else holds the quote back.
  -- ...nor over a browse by an item's name still out (GC.Buy._StepByName), for the same reason.
  local keys = (GC.Sniper._KeysOutstanding and GC.Sniper._KeysOutstanding())
    or (GC.Sniper._NamingBusy and GC.Sniper._NamingBusy()) or false
  local browsing = GC.BuySearch and GC.BuySearch.Pending() or false
  if keys or lookPending() or browsing or not detailsReady(line.itemID) then
    waitNote("quote", "parked", ("item=%s keys=%s look=%s browse=%s details=%s"):format(line.itemID,
      tostring(keys), tostring(lookPending()), tostring(browsing),
      tostring(not (keys or lookPending() or browsing) and "asked" or "-")))
    GC.Buy._OweQuote(line, clicked)
    return
  end
  -- Nor into a throttle that is not ready: a press there did nothing at all, on a button that still
  -- read "BUY 1" (owner's recording, 22.12). The auction house takes the next message about 0.6 s after
  -- one, 1.2 s after a purchase, as the client refreshes the lots itself.
  if not throttleReady() then
    GC.Buy._OweQuote(line, clicked)
    return
  end
  if GC.Buy._ReadFirstByName(line) then return end
  -- Claimed as "buy-quote", not "buy": the NOW batch (TrySendRefresh) already claims "buy", and
  -- under a stuck throttle flag GC.Util paces one forced send per consumer -- sharing a name
  -- would have the board's refresh and the player's own hover taking turns in one window.
  if GC.Util and GC.Util.ClaimThrottleSend and not GC.Util.ClaimThrottleSend("buy-quote") then
    GC.Buy._OweQuote(line, clicked)
    return
  end

  -- A gear line (the client will not sell it as a commodity) is read whole first: a sell search on
  -- the bare key answers with every variant's lots, the player's own in rows of their own so
  -- dropping them hides nobody else's (see "A gear line's read" above). A result opened from the BUY
  -- search is one exact variant already (its browse row's key): its own buy search arms it at once.
  local exact = line.exactKey
  local lotLine = exact ~= nil or not askableItem(line.itemID)
  local key = exact or C_AuctionHouse.MakeItemKey(line.itemID)
  local buySearch = false
  if exact then
    C_AuctionHouse.SendSearchQuery(key, lotSorts(), true)
  elseif lotLine then
    buySearch = GC.Buy._SendLotRead(key, lotSorts()) == true
  else
    C_AuctionHouse.SendSearchQuery(key, {}, false)
  end
  if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("buy-quote") end
  -- Out until its answer lands, in the book the Sell tab reads: a "busy" it draws must not be
  -- taken for a post's refusal there (GC.Sniper.RequestOut; review sell-fix4 M3).
  if GC.Sniper and GC.Sniper._NoteSearchSent then GC.Sniper._NoteSearchSent(key) end
  -- Blizzard's own pane may open this item's buy page in answer; that page is ours, not a buy.
  if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteAddonSearch then GC.AuctionHouseTab.NoteAddonSearch() end
  attemptSeq = attemptSeq + 1
  GC.Buy._attempt = {
    id = line.id, itemID = line.itemID, stage = "quoting", token = attemptSeq, askedAt = time(),
    runCode = current and current:Code() or nil,
    lots = lotLine or nil, phase = lotLine and (exact and "arm" or "all") or nil, key = lotLine and key or nil,
    -- The armed read's search count (quoteFresh), taken after the send the post-hooks counted.
    armSeq = exact and (GC.Buy._searchSeq or 0) or nil,
    keySeq = buySearch and (GC.Buy._searchSeq or 0) or nil,
  }
  waitNote("quote", "armed", ("item=%s %s"):format(line.itemID,
    lotLine and (exact and "buy search, exact key" or "sell search, bare key") or "commodity search"))
  logAttempt(line)
  GC.Buy.RefreshIfShown()
end

-- A hover's look at a line's book, for its tooltip's ladder. Only a line that is not the dock's
-- (the dock's own line is quoted by `quote`), that could be bought, that the client sells as a
-- commodity, and that has no read younger than BD.QUOTE_SECONDS; never while a purchase is in
-- flight, while the dock's quote is being asked for or is fresh, while another look or a keys
-- batch is out, or while the throttle is not ready. Asked under its own throttle claim.
local function lookLine(line)
  if not (line and current) or not buyable(line) then return end
  if line.id == GC.Buy._focus then return end
  local seen = quotes[line.id]
  if seen and seen.ladder ~= nil and (time() - (seen.at or 0)) < BD.QUOTE_SECONDS then return end
  local attempt = GC.Buy._attempt
  if inFlight(attempt) or quotePending(attempt) or quoteFresh(attempt) or lookPending() then return end
  if strandedFor(line) then return end
  if not (C_AuctionHouse and C_AuctionHouse.SendSearchQuery and C_AuctionHouse.MakeItemKey) then return end
  if not (GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()) then return end
  if GC.Sniper._KeysOutstanding and GC.Sniper._KeysOutstanding() then return end
  if GC.Sniper._NamingBusy and GC.Sniper._NamingBusy() then return end
  -- An item whose details the client does not hold is no commodity yet, whatever askableItem
  -- assumes of it, and a look at it is dropped unsent (keyInfoIn), holding the dock's quote back
  -- for ten seconds behind a question nobody asked.
  if not keyInfoIn(line.itemID) then return end
  if not askableItem(line.itemID) or not throttleReady() then return end
  if GC.Util and GC.Util.ClaimThrottleSend and not GC.Util.ClaimThrottleSend("buy-look") then return end
  local key = C_AuctionHouse.MakeItemKey(line.itemID)
  C_AuctionHouse.SendSearchQuery(key, {}, false)
  if GC.Util and GC.Util.NoteSend then GC.Util.NoteSend("buy-look") end
  if GC.Sniper._NoteSearchSent then GC.Sniper._NoteSearchSent(key) end
  if GC.AuctionHouseTab and GC.AuctionHouseTab.NoteAddonSearch then GC.AuctionHouseTab.NoteAddonSearch() end
  GC.Buy._look = { itemID = line.itemID, askedAt = time() }
  waitNote("look", "armed", ("item=%s"):format(line.itemID))
end

-- COMMODITY_SEARCH_RESULTS_UPDATED, routed here by Core/Init.lua. The buffer is addon-wide and
-- every consumer sees every answer, so an event for anything but the item this tab is currently
-- quoting -- or looking at for a tooltip -- belongs to somebody else and is left alone.
function GC.Buy.OnCommodityResults(itemID)
  local pending = GC.Buy._attempt
  waitNote("event", "COMMODITY_SEARCH_RESULTS_UPDATED", ("item=%s attempt=%s/%s look=%s"):format(
    tostring(itemID), pending and tostring(pending.itemID) or "none", pending and tostring(pending.stage) or "-",
    GC.Buy._look and tostring(GC.Buy._look.itemID) or "none"))
  -- A hover's look answered: drawn, never spent. The attempt, whatever it is, is not touched.
  local look = GC.Buy._look
  if look and look.itemID == itemID then
    GC.Buy._look = nil
    local line = lineFor(itemID)
    if current and line then
      local ladder = ladderFor(itemID)
      local qty, total, capped = current:PurchaseQuantity(itemID, ladder or {})
      quotes[itemID] = { qty = qty, total = total, at = time(), capped = capped, ladder = ladder or false }
      if ladder and ladder[1] then current:SetFloor(itemID, ladder[1].unit, time()) end
      current:SeeAuction(itemID, ladder and ladder[1].unit or false)
    end
    GC.Buy.RefreshIfShown()
    if GC.Buy._refreshTooltip then GC.Buy._refreshTooltip(itemID) end
    return
  end
  local attempt = GC.Buy._attempt
  if not attempt or attempt.stage ~= "quoting" or attempt.itemID ~= itemID then return end
  local line = lineFor(itemID)
  if not (current and buyable(line)) then
    GC.Buy._attempt = nil
    return
  end
  local ladder = ladderFor(itemID)
  -- No ladder AND the client now says this is not a commodity (its key was not cached when the
  -- line was asked): the search filled the ITEM buffer, not the commodity one. "Nothing on offer"
  -- would be a false claim about the market, so the line is read again on the next tick, as the
  -- gear line it is.
  if ladder == nil and not askableItem(itemID) then
    GC.Buy._attempt, GC.Buy._quotedFocus = nil, nil
    GC.Buy.RefreshIfShown()
    return
  end
  local qty, total, capped = current:PurchaseQuantity(itemID, ladder or {})
  attempt.qty, attempt.total, attempt.capped = qty, total, capped
  -- The ladder rides along for drawing (the tooltip, PRICE EACH, the dock's raise): `false` is a
  -- book that came back empty, which is news too.
  quotes[itemID] = { qty = qty, total = total, at = time(), capped = capped, ladder = ladder or false }
  -- A line a vendor sells goes to the vendor when this found nothing as cheap (Core/BuyRun.lua).
  current:SeeAuction(itemID, ladder and ladder[1].unit or false)
  -- Computed whenever the cap stopped the ladder, not only when it stopped it before a single
  -- unit: a partial fill needs the same number -- what the REST would have cost -- or the line
  -- silently buys six of ten and says nothing about why the other four stayed behind.
  attempt.overPct, attempt.overTarget = nil, nil
  if capped then attempt.overPct, attempt.overTarget = overUsualPct(line, ladder) end
  attempt.quotedAt = time()
  attempt.stage = "quoted"
  -- The percentage and the cheap hour ride on the log line (the dock says what the cheapest unit
  -- costs against the cap, and the button wears the over-cap variant -- actionLabel). `/gc buy`
  -- is where a player reads them back. Both belong to a refusal: a line the cap was happy with
  -- explains nothing.
  local text = nil
  if capped then
    text = actionLabel(line)
    if qty > 0 and attempt.overPct then text = ("%s %s"):format(text, overText(attempt)) end
    local cheap = cheapHourText(line)
    if cheap then text = ("%s · %s"):format(text, cheap) end
  end
  logAttempt(line, text)
  GC.Buy.RefreshIfShown()
  GC.Buy._CarryOn(attempt)
end

-- COMMODITY_PRICE_UPDATED: the server's answer to StartCommoditiesPurchase, and the first price
-- anybody has actually seen. It does not confirm anything -- see planBuyClick.
--
-- Taken in EVERY post-start stage, not only `started`. A price update arriving in `confirming` is
-- the server RE-QUOTING: the price moved between the quote and the Confirm click, so the purchase
-- did not happen, and no terminal event ever follows -- Blizzard's own buy dialog keeps this
-- event live through its Purchasing state for exactly that reason. The Sniper learned it the hard
-- way (UI/SniperFrame.lua's OnCommodityPriceUpdated): a stage that went deaf here left the
-- attempt owned forever, the button on "confirming...", and every later commodity purchase
-- refused until /reload. One arriving in `confirm` is the same news before the click.
--
-- Every one of them is re-judged against the quote and the cap, so the confirm click can never
-- reach a total nothing has checked: an update that leaves the cap requotes the line instead.
function GC.Buy.OnCommodityPriceUpdated(unitPrice, totalPrice)
  if not mayOwnTerminal() then return false end
  -- The late quote of a Start this tab cancelled unanswered (I1): swallowed, never read as the
  -- answer to anything, the Cancel sent again, and the drain -- and the slot -- over.
  if GC.Buy._drain then
    cancelStartedPurchase()
    GC.Buy._EndDrain()
    return true
  end
  local attempt = GC.Buy._attempt
  if not attempt or not inFlight(attempt) then return false end
  -- A bid is out (a gear line): a commodity event is never its answer, and false hands it to the
  -- Deals window exactly as when this tab holds nothing.
  if attempt.stage == "bidding" then return false end
  local qty = attempt.qty or 0
  local total = type(totalPrice) == "number" and totalPrice
    or (type(unitPrice) == "number" and qty > 0 and unitPrice * qty) or nil
  if not total or qty <= 0 then return true end
  local line = lineFor(attempt.id)
  -- The line is gone: the run was swapped or resynced under the purchase. There is nothing left
  -- to judge the price against and nothing to credit the units to, so the purchase goes back to
  -- the client rather than being confirmed against a run that no longer asks for it.
  if not line then
    cancelStartedPurchase()
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
    -- Logged BEFORE the attempt is cleared, so `/gc buy` can still name the item it was about.
    logAttempt(nil, GC.L["the run changed. Start again"], attempt.itemID)
    GC.Buy._attempt = nil
    GC.Buy.RefreshIfShown()
    return true
  end
  -- Two ways this is still a price the line agreed to: no worse than the quote the player read,
  -- or -- the quote having been optimistic -- inside the line's own cap per unit. An ABSENT cap
  -- is not the third way. A line whose item has no usual price has nothing to cap against, which
  -- makes the quote the only number anybody checked; letting a capless line wave any total
  -- through turned "we could not price this" into "spend what you like".
  local underCap = line.cap ~= nil and math.floor(total / qty) <= line.cap
  if total <= (attempt.total or 0) or underCap then
    attempt.serverTotal = total
    -- Back to `confirm` even from `confirming`: no gold moved, and the price on the button is a
    -- new one, so it needs the player's agreement again exactly as the first one did.
    attempt.stage = "confirm"
    -- Never past the server's own quote, when the client can say when it runs out (fix round 4).
    armStall(attempt, GC.PurchaseSlot and GC.PurchaseSlot.QuoteSeconds
      and GC.PurchaseSlot.QuoteSeconds(BD.CONFIRM_SECONDS) or BD.CONFIRM_SECONDS)
  else
    attempt.movedTotal = total
    attempt.stage = "requote"
    -- Safe after a Confirm that was already sent: a re-quote IS the server saying that confirm
    -- bought nothing. Same reasoning, same call, as the Sniper's own requote path.
    cancelStartedPurchase()
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  end
  logAttempt(line)
  GC.Buy.RefreshIfShown()
  return true
end

-- COMMODITY_PURCHASE_SUCCEEDED. Three ways one can arrive here, and they are not the same event.
function GC.Buy.OnCommodityPurchaseSucceeded()
  if not mayOwnTerminal() then return false end
  local attempt = GC.Buy._attempt
  local stage = attempt and attempt.stage
  -- A bid is out (a gear line): never a commodity event's answer.
  if stage == "bidding" then return false end

  -- One: the purchase this tab confirmed, answered. The only one that books a cost.
  if stage == "confirming" then
    GC.Buy._attempt = nil
    GC.Buy._stranded[attempt.itemID] = nil
    settlePurchase(attempt.itemID, attempt.qty, attempt.serverTotal or attempt.total,
      attempt.runCode)
    GC.Buy._AskFocus()
    return true
  end

  -- Two: a purchase landed while this tab was still holding an unconfirmed one -- the player
  -- confirmed on Blizzard's own buy page, which a search of ours can open, or the event belongs
  -- to somebody else entirely. It ENDS the attempt: left live, its CONFIRM button invited a
  -- second purchase of the same units, and twenty seconds later the watchdog aimed a Cancel at a
  -- purchase that had already succeeded. Nothing is recorded -- this tab never saw the price, and
  -- a cost basis taken from a total nobody was charged is worse than no row at all, which is what
  -- UI/SniperFrame.lua concludes about its own unpriceable successes.
  if attempt and inFlight(attempt) then
    -- Our own Start may still be dangling in the client -- it was never confirmed, so it is ours
    -- to take back. A purchase at `confirm` or `confirming` is NOT cancelled: this success may
    -- well be its own answer, and cancelling a purchase that has already gone through is noise
    -- at best.
    if stage == "started" then cancelStartedPurchase() end
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
    logAttempt(lineFor(attempt.id), GC.L["a purchase landed that GoldCap could not price"])
    GC.Buy._stranded[attempt.itemID] = nil
    GC.Buy._attempt = nil
    scanBags()
    GC.Buy.RefreshIfShown()
    return true
  end

  -- Three: the late answer to an attempt the confirming timeout gave up on. The gold left the
  -- bags, so the books have to say so, at the total the server last quoted for it.
  local stranded, consumed = takeStranded()
  if not stranded then return consumed end
  if attempt and attempt.stage == "unknown" and attempt.itemID == stranded.itemID then
    GC.Buy._attempt = nil
  end
  settlePurchase(stranded.itemID, stranded.qty, stranded.total, stranded.runCode)
  return true
end

-- COMMODITY_PURCHASE_FAILED / COMMODITY_PRICE_UNAVAILABLE. Both say the same thing to this tab:
-- no gold moved, the slot goes back, and the button says so rather than sitting on "buying...".
-- The stage check is the same guard the success path carries, for the same reason.
function GC.Buy.OnCommodityPurchaseFailed()
  if not mayOwnTerminal() then return false end
  if GC.Buy._drain then GC.Buy._EndDrain() return true end -- the drained Start's answer (I1)
  local attempt = GC.Buy._attempt
  if attempt and attempt.stage == "bidding" then return false end -- never a bid's answer
  if attempt and (inFlight(attempt) or attempt.stage == "requote") then
    failAttempt(attempt)
    return true
  end
  return dropStrandedOnFailure()
end

function GC.Buy.OnCommodityPriceUnavailable()
  if not mayOwnTerminal() then return false end
  if GC.Buy._drain then GC.Buy._EndDrain() return true end -- the drained Start's answer (I1)
  local attempt = GC.Buy._attempt
  if attempt and attempt.stage == "bidding" then return false end -- never a bid's answer
  if attempt and (inFlight(attempt) or attempt.stage == "requote") then
    failAttempt(attempt)
    return true
  end
  return dropStrandedOnFailure()
end

-- Read-only ownership, asked by Core/PurchaseCapture.lua's passive hooks. Without it every BUY
-- purchase is filed twice: once here as `goldcap_buy`, and once by the capture as an ordinary
-- `auction_house` buy -- the same gold counted twice in the Sell tab's cost basis. Mirrors
-- GC.Sniper.OwnsCommodityPurchase, including its "a nil quantity means any".
function GC.Buy.OwnsCommodityPurchase(itemID, quantity)
  -- A stranded confirm counts. Its success is still owed, and the capture discarded its own
  -- record of the Start hook while this tab owned the purchase -- so if ownership lapsed here the
  -- capture would file a batch for it too, on top of the one settlePurchase writes.
  --
  -- BOTH the item and the quantity have to match, unlike the live attempt below where a nil
  -- quantity means any: a stranded record is not a purchase in flight, and claiming every buy of
  -- that item would stop the capture recording the player's own unrelated ones.
  local record = GC.Buy._stranded[itemID]
  if record and quantity ~= nil and record.qty == quantity
      and record.session == sessionToken
      and (time() - (record.at or 0)) <= BD.STRANDED_SECONDS then
    return true
  end
  local attempt = GC.Buy._attempt
  if not attempt or attempt.itemID ~= itemID or not inFlight(attempt) or attempt.lots then return false end
  if quantity == nil then return true end
  return attempt.qty == quantity
end

-- What armStall's timer does when it comes due, and the one place an attempt is given up
-- without a terminal event. `token` keeps a timer armed for one attempt from retiring the next;
-- `stall` keeps an earlier arming of the SAME attempt from retiring a stage that has since moved
-- on (a price update re-arms, and the older timer must simply expire quietly).
--
-- A `confirming` attempt is never re-armed for a retry: ConfirmCommoditiesPurchase already
-- reached the server, so gold may well have moved, and offering the line back for another click
-- could buy the same units twice -- the rule the Sniper's own confirming timeout follows. It
-- says so instead, and leaves the correction to the bag re-count that any real delivery brings.
-- A bid that reached the server and got no answer of its own: the lot may be bought. The slot goes
-- back, the attempt says so (`unknown`), and the record keeps what a late
-- AUCTION_HOUSE_PURCHASE_COMPLETED needs to book it exactly once (GC.Buy.OnPurchaseCompleted) --
-- and holds the line from being bought past its need meanwhile (strandedFor).
local function strandBid(attempt, line)
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  GC.Buy._bidStranded[attempt.auctionID] = { itemID = attempt.itemID, id = attempt.id, total = attempt.total,
    runCode = attempt.runCode, itemKey = attempt.itemKey, have = line and carriedOf(line.itemID) or nil, at = time() }
  attempt.stage = "unknown"
end

retireStalled = function(token, stall)
  local attempt = GC.Buy._attempt
  if not attempt or attempt.token ~= token or attempt.stall ~= stall then return end
  if not inFlight(attempt) then return end
  local line = lineFor(attempt.id)
  if attempt.stage == "bidding" then
    strandBid(attempt, line)
    logAttempt(line)
    GC.Buy.RefreshIfShown()
    return
  end
  if attempt.stage ~= "confirming" then
    cancelStartedPurchase()
    -- Unanswered, its answer is still coming: the slot is held for it (GC.Buy._StartDrain). A
    -- quote that did come leaves nothing in flight, and the slot goes back as before.
    if attempt.stage == "started" then
      GC.Buy._StartDrain()
    elseif GC.PurchaseSlot then
      GC.PurchaseSlot.Release("buy")
    end
    attempt.stage = "expired"
    logAttempt(line)
    GC.Buy.RefreshIfShown()
    return
  end
  if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  attempt.stage = "unknown"
  -- Everything a late success would need to book the purchase, kept where the attempt cannot take
  -- it with it -- and keyed by item, so stranding a second line never overwrites the first.
  -- GC.Sniper keeps the same table for the same reason (_strandedConfirmed).
  GC.Buy._stranded[attempt.itemID] = {
    qty = attempt.qty, total = attempt.serverTotal or attempt.total,
    runCode = attempt.runCode, have = line and carriedOf(line.itemID) or nil,
    at = time(), session = sessionToken,
  }
  logAttempt(line)
  GC.Buy.RefreshIfShown()
end

-- AUCTION_HOUSE_CLOSED / the Auctioneer frame going away (Core/Init.lua routes BOTH, deliberately:
-- either can be the last event a session gets). The session that owed this attempt an answer is
-- gone, so no terminal event is ever coming: an attempt left standing would hold the shared slot
-- and keep OwnsCommodityPurchase true until /reload. The stranded record goes with it -- a late
-- success cannot cross a session boundary.
--
-- Idempotent, because on a real close this runs twice. A stage that is already finished with is
-- left exactly as it was: the second call used to clear `unknown` -- the one state whose whole
-- job is to warn that a confirm may have taken gold -- before the player could read it.
function GC.Buy.OnAuctionHouseClosed()
  GC.Buy._stranded = {}
  -- A drain belongs to the session that sent the Start (I1).
  if GC.Buy._drain then
    GC.Buy._drain = nil
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
  end
  -- A quote owed to this session is not the next one's to ask: the line it was for has long lost
  -- the pointer by then, and the button would read "..." until something asked (caps fixes 5i).
  GC.Buy._quoteOwed, GC.Buy._owedByClick = nil, nil
  GC.Buy._quotedFocus, GC.Buy._look = nil, nil
  local attempt = GC.Buy._attempt
  if not attempt then return end
  local stage = attempt.stage
  if stage == "unknown" or stage == "expired" then return end
  if not inFlight(attempt) then
    -- A quote, a refused price, a failure: nothing the next session can use, and nothing it has
    -- to be warned about.
    GC.Buy._attempt = nil
    GC.Buy.RefreshIfShown()
    return
  end
  local line = lineFor(attempt.id)
  if stage == "bidding" then
    -- A bid may have bought (like a confirm): the slot goes, the warning stays, and its late
    -- completion is still booked after the auction house opens again. Nothing to cancel: PlaceBid
    -- has no purchase of its own to hand back.
    strandBid(attempt, line)
  elseif stage ~= "confirming" then
    cancelStartedPurchase()
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
    attempt.stage = "expired"
  else
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
    attempt.stage = "unknown"
    -- Still owed its answer across the reopen, until this tab's own wait for it would have ended
    -- (GC.Buy.ConfirmOwed, final money review M3).
    GC.Buy._owedUntil = attempt.stallEnds
  end
  logAttempt(line)
  GC.Buy.RefreshIfShown()
end

-- The auction house opening. A new session cannot answer for the last one, so whatever the last
-- one left behind is cleared here: the stranded record ages out with its token, and a line the
-- old session gave up on is offered again -- by now the bags say whether the units ever arrived.
function GC.Buy.OnAuctionHouseShow()
  sessionToken = sessionToken + 1
  GC.Buy._stranded = {}
  local attempt = GC.Buy._attempt
  -- ...except a confirm the close hit while it is still owed its answer (load-bearing round, M-3):
  -- its units may still come by mail, and the line keeps saying so instead of offering BUY again.
  if attempt and attempt.stage == "unknown" and GC.Buy.ConfirmOwed() then return end
  if attempt and not inFlight(attempt) then GC.Buy._attempt = nil end
end

local function afterClick(line)
  logAttempt(line)
  GC.Buy.RefreshIfShown()
end

-- What the line's last read of the book said, for GC.BuyView.Status: the attempt's own quote when
-- it is this line's, else a recent read (an earlier quote, a hover's look) still worth drawing.
local function readOf(line)
  local attempt = GC.Buy._attempt
  if attempt and attempt.id == line.id and attempt.stage == "quoted" then
    return { qty = attempt.qty or 0, total = attempt.total, capped = attempt.capped, at = attempt.quotedAt,
             ladder = quotes[line.id] and quotes[line.id].ladder or nil }
  end
  local seen = quotes[line.id]
  if seen and (time() - (seen.at or 0)) <= BD.LADDER_SECONDS then return seen end
  return nil
end

-- The cheapest unit that read found, which PRICE EACH shows for as long as the read is on screen:
-- COST goes by it too (GC.BuyView.CostOf). It fell back to the market price with the quote, and a page
-- at 97c said it cost 2s 70c (owner's recording, 22.12).
function GC.Buy._SeenUnit(line)
  local read = readOf(line)
  return read and read.ladder and read.ladder[1] and read.ladder[1].unit or nil
end

-- A gear line's lots as its last read saw them (the dock's price groups, the tooltip): its own
-- attempt's, returned with the attempt, else a recent read's. nil for a line nobody has read whole.
local function lotsOf(line)
  local attempt = GC.Buy._attempt
  if attempt and attempt.id == line.id and attempt.lots and attempt.lotList then
    return attempt.lotList, attempt
  end
  local seen = quotes[line.id]
  if seen and seen.lots and (time() - (seen.at or 0)) <= BD.LADDER_SECONDS then return seen.lots, nil end
  return nil, nil
end

-- The one word a row and the dock say about a line (GC.BuyView.Status), from what only this tab
-- knows about it.
local function lineStatus(line)
  local read = readOf(line)
  local verdict = nil
  if read and read.ladder ~= nil then
    -- Over the cap the line has now, not the one it was read against: a cap just raised to the cheapest
    -- lot read "the cheapest is 25s, your cap is 25s", with no button, until the next answer (owner's
    -- recording, 22.12).
    local seen = GC.Buy._SeenUnit(line)
    local over = read.capped and not (seen and line.cap and seen <= line.cap)
    verdict = (read.qty or 0) > 0 and "fits" or (over and "over" or nil)
  end
  local byHand = not line.vendor and line.kind ~= "craft" and (line.exactKey ~= nil or not askableItem(line.itemID))
  return GC.BuyView.Status(line, { skipped = isSkipped(line), stranded = strandedFor(line) ~= nil,
    byHand = byHand, quote = verdict })
end

-- The raise the dock offers this line, in copper, or nil: only while its last read found nothing
-- at or under the cap, and never on an alert group's line (its cap is the group's target, set on
-- goldcap.gg). A gear line with no cap at all, which nothing is bid on without, is offered the price of
-- the cheapest lot it found: the button said "set a cap first" and left the typing to the player
-- (owner's recording, 22.12). Nor on a list that keeps its caps (GC.Buy._KeepsCap).
local function raiseOffered(line)
  if not line or alertRun() or (current and GC.Buy._KeepsCap(current:Code())) then return nil end
  local status = lineStatus(line)
  local read = readOf(line)
  if status == "lots" and line.cap == nil then
    return read and read.ladder and read.ladder[1] and read.ladder[1].unit or nil
  end
  if status ~= "over" then return nil end
  local ladder = (read and read.ladder) or (line.floor and { { unit = line.floor, qty = 1 } }) or nil
  local to, vendorUnit = GC.BuyView.RaiseTo(ladder, line.cap, line.usual), line.vendorUnit
  -- Never past what a vendor asks: raised to that, the line is bought wherever it is cheaper.
  if to and vendorUnit and to > vendorUnit then return vendorUnit > line.cap and vendorUnit or nil end
  return to
end

-- Stores `copper` as the line's own cap (nil clears it). The vendor's price is what a line a vendor
-- sells is held to with no cap of its own, and what the cap box opens on: stored, it would shut out the
-- next vendor asking a copper more. So it is stored only where the default cap is lower, and there in
-- full, whatever copper the figure on screen left out.
function GC.Buy._StoreCap(code, id, copper)
  local line = lineFor(id)
  local vendorUnit = line and line.vendorUnit
  if vendorUnit and copper and formatAmount(copper) == formatAmount(vendorUnit) then
    copper = vendorUnit
    setLineCap(code, id, nil)
    current:Refresh()
    line = lineFor(id)
    if line and line.cap == vendorUnit then return end
  end
  setLineCap(code, id, copper)
end

-- Raises the line's own cap to what the dock offered and re-reads the quote already in hand
-- against it -- no second search: the book is the one read a moment ago, and the server's own
-- quote is judged again at Start anyway (OnCommodityPriceUpdated). A stale quote asks again.
local function raiseCap(line)
  local to = raiseOffered(line)
  if not (to and current) then return end
  GC.Buy._StoreCap(current:Code(), line.id, to)
  current:Refresh()
  line = lineFor(line.id)
  if not line then return end
  local attempt = GC.Buy._attempt
  local seen = quotes[line.id]
  if attempt and attempt.id == line.id and quoteFresh(attempt) and seen and seen.ladder then
    rejudgeQuote()
  else
    quote(line, true)
  end
end

-- ---------------------------------------------------------------------------
-- The one hardware click. Nothing in this file calls a protected purchase API: this plans the
-- click and answers the one call to make, and GC.PurchaseCall.Click (Core/PurchaseCall.lua)
-- makes it, synchronously, from inside the same click or Enter key -- fenced off from what
-- this reads, which WoW: Forever would otherwise hold against the call.
-- spec/buy_purchase_wiring_spec.lua reads this file's source text and proves it.
-- ---------------------------------------------------------------------------

local function planBuyClick(line, fromDock)
  if not (line and current) then return end
  local attempt = GC.Buy._attempt

  -- The confirming click. The client only demands a hardware event for the START of a commodity
  -- purchase, so an addon MAY confirm straight from COMMODITY_PRICE_UPDATED -- and this one
  -- never will. The server's price is the first price anybody has actually seen, and agreeing to
  -- it is the player's to do (the addon's engineering notes: "Do not 'helpfully' auto-confirm anything").
  if attempt and attempt.stage == "confirm" and attempt.id == line.id
      and (attempt.qty or 0) > 0 then
    attempt.stage = "confirming"
    return "confirm", attempt.itemID, attempt.qty, function()
      armStall(attempt, BD.CONFIRM_SECONDS)
      afterClick(line)
    end
  end

  -- The client is holding a purchase of ours: a second click can only make trouble.
  if attempt and (attempt.stage == "started" or attempt.stage == "confirming" or attempt.stage == "bidding") then
    return
  end
  if not buyable(line) then return end

  -- Anything but a live quote for THIS line asks the auction house instead of spending: a stale
  -- ladder is a plan against prices somebody else has already bought off. The next click buys.
  if not (attempt and attempt.id == line.id and quoteFresh(attempt)
      and (attempt.qty or 0) > 0) then
    -- The dock's RAISE CAP TO X: a line nothing under its cap can fill has its cap raised to the
    -- price the dock names, and the quote in hand is re-read against it. No purchase call is made
    -- on this click; the next one buys. Only from the dock's own button -- Enter never moves a
    -- cap -- and only on this branch, which makes no protected call at all: what the raise reads
    -- is never read on a click that starts or confirms.
    if fromDock and raiseOffered(line) then
      raiseCap(line)
      afterClick(line)
      return
    end
    -- Focus does not move onto a line a click cannot act on while another line's purchase is in
    -- the client's hands: Enter has to keep pointing at the line waiting for its confirm.
    if not inFlight(attempt) then GC.Buy._focus = line.id end
    quote(line, true)
    return
  end

  -- The one rule (GC.PurchaseSlot.ConfirmOwed): never start over a purchase the Sniper confirmed
  -- that is still owed its answer, whatever the claim below says -- that claim goes stale long
  -- before such a purchase has to have answered. Nor over a purchase the Sniper holds the slot
  -- for, nor while this tab drains a Start it cancelled (owedElsewhere). Said the way the Sniper
  -- says it.
  if owedElsewhere() then
    logAttempt(line, GC.L["waiting for previous commodity purchase to settle"])
    if GC.Print then GC.Print(GC.L["waiting for previous commodity purchase to settle"]) end
    GC.Buy.RefreshIfShown()
    return
  end
  if GC.PurchaseSlot and not GC.PurchaseSlot.Claim("buy") then
    if GC.Print then GC.Print(GC.L["another purchase is in flight"]) end
    return
  end
  -- A gear line: one lot per press, the one the line's own fresh read chose (GC.BuyLots.Next -- at
  -- or under the cap, at or above the item level, within the wallet; judged again on every repaint,
  -- rejudgeQuote). PlaceBid has no quote step, so the lot and its price on the button are the whole
  -- agreement. quoteFresh above holds the read to BD.QUOTE_SECONDS and to the lot's own search
  -- being the auction house's current one; the claim above keeps it the only purchase in flight.
  -- Stage first, call second: Core/PurchaseCapture.lua's PlaceBid hook asks
  -- GC.Buy.OwnsAuctionPurchase inside the call.
  if attempt.lots then
    local lot = attempt.lot
    attempt.auctionID, attempt.total = lot.auctionID, lot.buyout
    attempt.itemKey = { itemID = line.itemID, itemLevel = lot.itemLevel or 0,
      itemSuffix = lot.itemSuffix or 0, battlePetSpeciesID = lot.species or 0 }
    attempt.stage = "bidding"
    return "bid", lot.auctionID, lot.buyout, function()
      -- Not when the client already answered inside the call (an error, a completion).
      if GC.Buy._attempt == attempt and attempt.stage == "bidding" then armStall(attempt, BD.WATCHDOG_SECONDS) end
      afterClick(line)
    end
  end
  -- Stage first, call second: Core/PurchaseCapture.lua's StartCommoditiesPurchase hook runs
  -- inside this very call and asks GC.Buy.OwnsCommodityPurchase whether the purchase is ours.
  attempt.stage = "started"
  return "start", attempt.itemID, attempt.qty, function()
    armStall(attempt, BD.WATCHDOG_SECONDS)
    afterClick(line)
  end
end

-- The dock's one button. Everything, the line included, is looked up inside the plan: the click
-- itself reads nothing before GC.PurchaseCall.Click has fenced it off. The button's parent is the
-- dock (createDock), stamped with the line it shows by paintDock.
local function planBuyButton(button)
  return planBuyClick(lineFor(button:GetParent().lineItemID), true)
end

local function onBuyButtonClick(button)
  GC.PurchaseCall.Click(planBuyButton, button)
end

-- Enter on the BUY tab: the same plan as the button, for the focused line. Everything it reads
-- is read inside the plan, for the reason the button's own is (GC.PurchaseCall.Click).
local function planBuyKey(self, key)
  -- SetPropagateKeyboardInput is combat-protected, and this container has the keyboard for as
  -- long as the BUY tab is up -- including the standalone window, which outlives the auction
  -- house and can be open in a fight. Calling it there raises a protected-function error on
  -- every keystroke. There is no purchase to make in combat anyway (the auction house is not
  -- reachable), so the handler stands down entirely and the key goes where it always would.
  if InCombatLockdown and InCombatLockdown() then return end
  local line
  if (key == "ENTER" or key == "NUMPADENTER") and self.IsMouseOver and self:IsMouseOver() then
    line = lineFor(GC.Buy._focus)
  end
  -- Swallowed ONLY once there is something for it to do. Deciding on the key and the cursor
  -- alone ate Enter -- and with it opening chat -- whenever the cursor happened to be over this
  -- panel with no line focused, which is most of the time a player is reading the board.
  if not actionable(line) then
    if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
    return
  end
  if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
  return planBuyClick(line)
end

local function onBuyKey(self, key)
  GC.PurchaseCall.Click(planBuyKey, self, key)
end

-- ---------------------------------------------------------------------------
-- Rows
-- ---------------------------------------------------------------------------

-- A left click on a row picks its line for the dock and asks for its price -- what a hover did
-- before BUY 2.0. Focus does not move while a purchase is in the client's hands: CONFIRM belongs
-- to that line. Any line may be picked, a vendor or craft line included: the dock explains it.
local function selectLine(line)
  if not line or inFlight(GC.Buy._attempt) then return end
  GC.Buy._focus, GC.Buy._picked = line.id, line.id
  if buyable(line) then quote(line) end
  GC.Buy.RefreshIfShown()
end

-- The dock's second button: Cancel at CONFIRM, Skip on a line over its cap. Never a purchase.
local function onDockSecondaryClick(button)
  local line = lineFor(button:GetParent().lineItemID)
  if not line then return end
  local attempt = GC.Buy._attempt
  if attempt and attempt.id == line.id and attempt.stage == "confirm" then
    GC.Buy._CancelConfirm()
    return
  end
  if inFlight(attempt) then return end
  setSkipped(line.id, true)
  if GC.Buy._focus == line.id then GC.Buy._focus = nextOpenAfter(line.id) end
  GC.Buy.RefreshIfShown()
  GC.Buy._AskFocus()
end

-- The groups a list is shown in, top to bottom: what is left to buy here, what the player crafts,
-- what a vendor sells, and what is already bought.
-- @localised-keys: literals in this table ARE GC.L keys, looked up where a heading is drawn. The
-- table closes with a `}` on its own line.
local SECTION_LABEL = {
  buy = "To buy", craft = "To craft", vendor = "At a vendor", done = "Bought",
}
local SECTION_ORDER = { "buy", "craft", "vendor", "done" }

-- The one list this tab renders, top to bottom: each group's heading and its lines, in the run's
-- own order inside a group (Core/BuyRun.lua's: a reagent a split brought in follows its line, and
-- vendor lines are last). The bought group stays folded under its heading while anything else is on
-- screen, unless the player opened it (GC.Buy._boughtOpen, a click on the heading).
local function buildEntries()
  local entries = {}
  -- No list on screen: no rows, the first-time state instead (paintEmpty), under the item box at
  -- the top (UI/BuyAddBox.lua) that starts a list in the game.
  if not current then return entries end
  local filter, query = GC.Buy._filter or "all", GC.Buy._query or ""
  local lines = current:Lines()
  local groups, shown = {}, 0
  for _, line in ipairs(lines) do
    local status = lineStatus(line)
    if GC.BuyView.Matches(status, lineName(line), filter, query) then
      local key = (status == "craft" or status == "vendor" or status == "done") and status or "buy"
      groups[key] = groups[key] or {}
      table.insert(groups[key], line)
      shown = shown + 1
    end
  end
  for _, key in ipairs(SECTION_ORDER) do
    local group = groups[key]
    if group then
      local open = key ~= "done" or GC.Buy._boughtOpen == true or #group == shown
      entries[#entries + 1] = { kind = "section", key = key, lines = group, open = open }
      if open then
        for _, line in ipairs(group) do entries[#entries + 1] = { kind = "line", line = line } end
      end
    end
  end
  if shown == 0 and #lines > 0 then
    entries[1] = { kind = "hint", text = GC.L["Nothing on this list matches."] }
  end
  return entries
end

-- How tall a painted row is: its least, or what its wrapped text needs. A line's name and the line
-- under it stand either side of the card's middle, so the taller of the two halves decides; a name
-- too long for the item column in the player's language takes a second line rather than losing its
-- end.
local function heightFor(kind, row)
  if kind == "hint" then
    local h = geometry.rowHeight * 2
    if row and row.wide.GetStringHeight then h = math.max(h, math.ceil(row.wide:GetStringHeight() + 12)) end
    return h
  end
  if kind == "section" then return BD.SECTION_H end
  local half = BD.ICON / 2
  if row and row.reagent.GetStringHeight then
    local nameH = row.reagent:GetStringHeight() or 0
    local subH = ((row.sub:GetText() or "") ~= "" and row.sub:GetStringHeight()) or 0
    if subH > 0 then
      half = math.max(half, nameH + 1, subH + 2)
    else
      half = math.max(half, nameH / 2)
    end
  end
  return math.max(BD.ROW_H, math.ceil(2 * half + 2 * BD.ROW_PAD + BD.ROW_GAP))
end

-- A figure, and the line under it that says what it is.
local function buildRowCell(row, col)
  local fs = Theme.Num(row, col.size or 11, col.bold)
  fs:SetJustifyH("RIGHT")
  fs:SetWordWrap(false)
  local note = Theme.Num(row, 9)
  note:SetJustifyH("RIGHT")
  note:SetWordWrap(false)
  return fs, note
end

local function clearRow(row)
  row:EnableMouse(true)
  row.sectionKey = nil
  row.reagent:SetText("")
  row.reagent:Show()
  row.sub:SetText("")
  row.sub:Show()
  row.wide:SetText("")
  row.wide:Hide()
  row.head:SetText("")
  row.head:Hide()
  row.headRight:SetText("")
  row.headRight:Hide()
  row.fold:Hide()
  row.rule:Hide()
  local zc = Theme.color.zebra
  row.card:SetVertexColor(zc[1], zc[2], zc[3], zc[4] or 0.035)
  row.card:Show()
  row.cardRing:Show()
  row.highlight:Show()
  row.selectRing:Hide()
  row.status:SetText("")
  row.status:Hide()
  row:SetAlpha(1)
  row.textLeft = BD.CELL_RIGHT
  row.icon:Hide()
  row.iconEdge:Hide()
  row.tooltipItemID = nil
  row.lineItemID = nil
  for _, col in ipairs(COLUMNS) do
    if not col.flex then
      row.cells[col.key]:SetText("")
      row.cells[col.key]:Show()
      row.notes[col.key]:SetText("")
      row.notes[col.key]:Show()
    end
  end
end

-- @localised-keys: literals in this table ARE GC.L keys, looked up in paintLine: the one word a
-- row says for a line that is not simply ready to buy. `over`, `vendor` and `craft` carry a price
-- and are formatted there. The table closes with a `}` on its own line.
local STATUS_WORD = {
  done = "bought",
  skipped = "skipped for now",
  stranded = "no answer. Check your mail",
  vendor = "at a vendor",
  craft = "craft",
}

-- The line's item: its icon, framed in its quality's colour (a common item's frame is the glass's
-- own edge). The name moves over to make room.
local function paintIcon(row, itemID)
  local icon = nil
  if C_Item and C_Item.GetItemIconByID then
    local ok, texture = pcall(C_Item.GetItemIconByID, itemID)
    icon = ok and texture or nil
  end
  if not icon then return end
  row.icon:SetTexture(icon)
  row.icon:Show()
  local q = Theme.QualityColor and Theme.QualityColor(itemID)
  local edge = q and { q.r, q.g, q.b, 0.9 } or Theme.color.border
  row.iconEdge:SetColorTexture(edge[1], edge[2], edge[3], edge[4] or 1)
  row.iconEdge:Show()
  row.textLeft = BD.CELL_RIGHT + BD.ICON + 10
end

-- The line under a line's name: how many it needs and how many are already in the bags and the bank
-- (for a craft, how many crafts), what a reagent goes into, the item level and realm an alert set,
-- and the cap a press never pays more than: in gold, or "no cap" in amber where there is none.
local function subText(line)
  local parts = {}
  if line.kind == "craft" and line.crafts and line.craft then
    parts[1] = (GC.L["craft %d× (%d per craft)"]):format(line.crafts, line.craft.craftedQty)
  elseif (line.have or 0) > 0 then
    parts[1] = (GC.L["need %d · have %d"]):format(line.need, line.have)
  else
    parts[1] = (GC.L["need %d"]):format(line.need)
  end
  local parent = line.parent and lineFor(line.parent)
  if parent then parts[#parts + 1] = (GC.L["goes into %s"]):format(lineName(parent)) end
  -- An alert group's gear member names the item level its price was set for (caps fixes 5h): the
  -- line is bought by hand on Blizzard's own page, and without this a cheaper copy below that level
  -- was the obvious one to take. An alert hit bound to one realm says which: the auction house
  -- search finds nothing for it on any other.
  if line.minIlvl then parts[#parts + 1] = (GC.L["item level %d+"]):format(line.minIlvl) end
  if line.realmName then parts[#parts + 1] = (GC.L["on %s"]):format(line.realmName) end
  if not (line.vendor or line.kind == "craft" or line.done) then
    if line.cap then
      parts[#parts + 1] = GC.Util.Colored(Theme.color.gold,
        (GC.L["cap %s"]):format(GC.Buy._Apart(line.cap, GC.Buy._SeenUnit(line))))
    else
      parts[#parts + 1] = GC.Util.Colored(Theme.tier.SUSPECT, GC.L["no cap"])
    end
  end
  return table.concat(parts, " · ")
end

local function paintLine(row, line)
  row.tooltipItemID = line.itemID
  row.lineItemID = line.id
  paintIcon(row, line.itemID)
  -- The name in its quality's colour, then how many: what is left to buy, or -- once the line is
  -- done -- what it asked for.
  local name = lineName(line)
  local named = (Theme.WithQuality and Theme.WithQuality(name, line.itemID, 12)) or name
  local count = offered(line) > 0 and offered(line) or line.need
  row.reagent:SetText(("%s %s"):format(named, GC.Util.Colored(Theme.color.fgDim, ("×%d"):format(count))))
  -- Neither a vendor stop nor a craft line is something this tab can act on -- the whole row
  -- reads back, so it does not compete with the lines the player is actually here to buy.
  setColor(row.reagent, (line.vendor or line.kind == "craft") and Theme.color.fgMuted or Theme.color.fg)
  row.sub:SetText(subText(line))
  setColor(row.sub, Theme.color.fgDim)
  -- The line the dock is on: the card's gold edge and a faint gold fill (state, not hover).
  if GC.Buy._focus == line.id then
    local gc = Theme.color.gold
    row.card:SetVertexColor(gc[1], gc[2], gc[3], 0.10)
    row.selectRing:Show()
  end

  local status = lineStatus(line)
  local price, cost = row.cells.price, row.cells.cost
  local seen = GC.Buy._SeenUnit(line)
  if status == "ready" or status == "unpriced" or status == "lots" then
    -- PRICE EACH: the cheapest unit the last read of the book found, else the cheapest seen (NOW),
    -- else the market price -- dimmed, because nobody has looked at the book for it yet. Under it,
    -- how far under the cap one unit is, that it is only the market's price, or that none is up.
    local each = seen or line.floor or line.usual
    price:SetText(formatAmount(each))
    setColor(price, (seen or line.floor) and Theme.color.fg or Theme.color.fgDim)
    if each and (GC.Buy._NoneUp(line) or not (seen or line.floor)) then
      row.notes.price:SetText(GC.Buy._NoneUp(line) and GC.L["nothing on offer"] or GC.L["market price"])
      setColor(row.notes.price, Theme.color.fgDim)
    elseif each and line.cap and each <= line.cap then
      row.notes.price:SetText(each < line.cap and (GC.L["%s under your cap"]):format(formatAmount(line.cap - each))
        or GC.L["at your cap"])
      setColor(row.notes.price, Theme.color.green)
    end
    -- COST: the quote on this line (what the next press spends, or at CONFIRM the server's own
    -- figure) or an estimate, marked as one; under it, for how many.
    local attempt = GC.Buy._attempt
    -- A gear line's attempt is one lot; what the rest of it costs is its read's (noteLots).
    local quotedTotal = attempt and attempt.id == line.id and not attempt.lots
      and (attempt.stage == "quoted" or inFlight(attempt)) and (attempt.serverTotal or attempt.total) or nil
    local total, estimated = GC.BuyView.CostOf(line,
      (quotedTotal and quotedTotal > 0) and { qty = offered(line), total = quotedTotal } or recentQuote(line), seen)
    cost:SetText(total and ((estimated and "~" or "") .. formatAmount(total)) or DASH)
    setColor(cost, (attempt and attempt.id == line.id and attempt.stage == "confirm")
      and Theme.color.goldHi or (estimated and Theme.color.fgDim or Theme.color.fg))
    if total then
      row.notes.cost:SetText((GC.L["for %d"]):format(offered(line)))
      setColor(row.notes.cost, Theme.color.fgDim)
    end
    return
  end
  if status == "over" then
    -- What the cheapest unit asks, in red, and that it is over the cap; nothing to spend.
    local red = Theme.color.red
    price:SetText(GC.Buy._Apart(seen or line.floor, line.cap))
    setColor(price, red)
    row.notes.price:SetText(GC.L["over your cap"])
    setColor(row.notes.price, red)
    cost:SetText(DASH)
    setColor(cost, Theme.color.fgDim)
    row.notes.cost:SetText((GC.L["for %d"]):format(offered(line)))
    setColor(row.notes.cost, Theme.color.fgDim)
    return
  end
  price:Hide()
  cost:Hide()
  row.notes.price:Hide()
  row.notes.cost:Hide()
  local text, color = GC.L[STATUS_WORD[status] or "craft"], Theme.color.fgDim
  if status == "vendor" then
    if line.vendorUnit then text = (GC.L["at a vendor · %s each"]):format(formatAmount(line.vendorUnit)) end
    color = Theme.color.fgMuted
  elseif status == "craft" then
    local compare = GC.BuyRun.CraftText(line)
    if compare then text = (GC.L["craft it · %s each"]):format(formatAmount(compare.unit)) end
    color = (compare and compare.cheaper) and Theme.color.green or Theme.color.fgMuted
  elseif status == "done" then
    color = Theme.color.green
  elseif status == "stranded" then
    color = Theme.color.red
  elseif status == "skipped" then
    -- The ROW frame's alpha, never a texture's: on a texture SetAlpha is the same value
    -- SetVertexColor's fourth argument sets, and would repaint a wash.
    row:SetAlpha(0.5)
  end
  row.status:SetText(text)
  setColor(row.status, color)
  row.status:Show()
end

-- A group's heading: its name and how many lines are in it (the count lit), and on the right what
-- it comes to -- for TO BUY, the cost of every line ready to buy, gear included, as each row says it
-- (an estimate, marked, while any part is one); for BOUGHT, what was spent. BOUGHT folds and unfolds on a click.
local function paintSection(row, entry)
  row.card:Hide()
  row.cardRing:Hide()
  row.reagent:Hide()
  row.sub:Hide()
  row.status:Hide()
  for _, col in ipairs(COLUMNS) do
    if not col.flex then
      row.cells[col.key]:Hide()
      row.notes[col.key]:Hide()
    end
  end
  local key = entry.key
  row.sectionKey = key
  local gold = Theme.color.goldHi or Theme.color.gold
  row.head:SetText(("%s  %s"):format(GC.Util.Upper(GC.L[SECTION_LABEL[key]]),
    GC.Util.Colored(gold, tostring(#entry.lines))))
  setColor(row.head, key == "done" and gold or Theme.color.fgDim)
  row.head:Show()
  local rc = key == "done" and { gold[1], gold[2], gold[3], 0.25 } or Theme.color.border
  row.rule:SetColorTexture(rc[1], rc[2], rc[3], rc[4] or 0.075)
  row.rule:Show()
  local right
  if key == "buy" then
    local sum, estimated, any = 0, false, false
    for _, line in ipairs(entry.lines) do
      local status = lineStatus(line)
      if status == "ready" or status == "lots" then
        local total, est = GC.BuyView.CostOf(line, recentQuote(line), GC.Buy._SeenUnit(line))
        if total then sum, estimated, any = sum + total, estimated or est, true end
      end
    end
    if any then
      right = ("%s  %s"):format(GC.L["COST"], GC.Util.Colored(gold, (estimated and "~" or "") .. formatAmount(sum)))
    end
  elseif key == "done" then
    local spent = 0
    for _, line in ipairs(entry.lines) do spent = spent + (tonumber(line.spent) or 0) end
    if spent > 0 then right = (GC.L["%s spent"]):format(formatAmount(spent)) end
    if Theme.SetIcon then Theme.SetIcon(row.fold, entry.open and "caretDown" or "caretRight", gold) end
    row.fold:Show()
  end
  if right then
    row.headRight:SetText(right)
    setColor(row.headRight, Theme.color.fgDim)
    row.headRight:Show()
  end
  -- Only BOUGHT answers a click; a heading that does nothing takes no hover either.
  if key == "done" then row.highlight:Show() else row.highlight:Hide(); row:EnableMouse(false) end
end

local function paintRow(row, entry)
  clearRow(row)
  if entry.kind == "hint" then
    row.card:Hide()
    row.cardRing:Hide()
    row.reagent:Hide()
    row.sub:Hide()
    row.wide:Show()
    row.wide:SetJustifyH("CENTER")
    row.wide:SetWordWrap(true)
    row.wide:SetText(entry.text)
    setColor(row.wide, Theme.color.fgDim)
    row.wide:SetSpacing(4)
    for _, col in ipairs(COLUMNS) do
      if not col.flex then
        row.cells[col.key]:Hide()
        row.notes[col.key]:Hide()
      end
    end
  elseif entry.kind == "section" then
    paintSection(row, entry)
  elseif entry.kind == "line" then
    paintLine(row, entry.line)
  end
end

-- The width each fixed column needs for what this render shows: its heading and every figure and
-- line under it, as the client measures them in the player's language and at the current scale,
-- never less than the column's own least. The status word spans both price columns, so the widest
-- one widens COST when it has to. Unbounded widths: a cell pinned to its column would answer with
-- the width it had already been cut to. Re-lays the heading out when a width moved.
local function measured(fs)
  if not (fs and fs.GetUnboundedStringWidth) then return nil end
  local width = fs:GetUnboundedStringWidth()
  return type(width) == "number" and math.ceil(width) or nil
end

local function fitColumns(count)
  local want = {}
  for _, col in ipairs(COLUMNS) do
    if not col.flex then
      want[col.key] = col.w
      local hit = band.header and band.header.cells[col.key]
      local w = hit and measured(hit.label)
      if w and w > want[col.key] then want[col.key] = w end
    end
  end
  local statusW = 0
  for i = 1, count do
    local row = rows[i]
    for key in pairs(want) do
      for _, fs in ipairs({ row.cells[key], row.notes[key] }) do
        local w = fs:IsShown() and measured(fs) or nil
        if w and w > want[key] then want[key] = w end
      end
    end
    local w = row.status:IsShown() and measured(row.status) or nil
    if w and w > statusW then statusW = w end
  end
  local area = want.price + Theme.pad.s + want.cost
  if statusW > area then want.cost = want.cost + (statusW - area) end
  local old = band.colW
  band.colW = want
  if headerLayout and not (old and old.price == want.price and old.cost == want.cost) then headerLayout() end
end

-- A row's figures at their fitted widths, right to left from BD.CELL_RIGHT, each above the card's
-- middle with its line under it (both on the middle when neither has one); the status word
-- across the two price columns; the name above the middle and the line under it below, in a width
-- that leaves the figures their room, so a long name wraps rather than running under them and
-- heightFor can ask how tall it came out. A heading: its name at the left, its sum at the right.
layoutRow = function(row)
  local right = BD.CELL_RIGHT
  -- One line for both figures: above the middle when either has a line under it.
  local alone = true
  for _, note in pairs(row.notes) do
    if (note:GetText() or "") ~= "" then alone = false end
  end
  for i = #COLUMNS, 1, -1 do
    local col = COLUMNS[i]
    if not col.flex then
      local w = columnWidth(col)
      local cell, note = row.cells[col.key], row.notes[col.key]
      cell:ClearAllPoints()
      cell:SetWidth(w)
      cell:SetPoint(alone and "RIGHT" or "BOTTOMRIGHT", row, "RIGHT", -right, alone and 0 or 1)
      note:ClearAllPoints()
      note:SetWidth(w)
      note:SetPoint("TOPRIGHT", row, "RIGHT", -right, -2)
      right = right + w + Theme.pad.s
    end
  end
  local area = priceArea()
  row.status:ClearAllPoints()
  row.status:SetPoint("RIGHT", row, "RIGHT", -BD.CELL_RIGHT, 0)
  row.status:SetWidth(area)
  local left = row.textLeft or BD.CELL_RIGHT
  local single = (row.sub:GetText() or "") == ""
  row.reagent:ClearAllPoints()
  row.reagent:SetPoint(single and "LEFT" or "BOTTOMLEFT", row, "LEFT", left, single and 0 or 1)
  row.sub:ClearAllPoints()
  row.sub:SetPoint("TOPLEFT", row, "LEFT", left, -2)
  local width = geometry and geometry.rowWidth or 0
  local textW = math.max(40, width - left - area - BD.CELL_RIGHT - Theme.pad.m)
  if width > 0 then
    row.reagent:SetWidth(textW)
    row.sub:SetWidth(textW)
  end
  row.head:ClearAllPoints()
  row.head:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", row.fold:IsShown() and 22 or 4, 7)
  row.headRight:ClearAllPoints()
  row.headRight:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -BD.CELL_RIGHT, 7)
  row.fold:ClearAllPoints()
  row.fold:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 8)
  row.rule:ClearAllPoints()
  row.rule:SetPoint("LEFT", row.head, "RIGHT", Theme.pad.s, 0)
  if row.headRight:IsShown() then
    row.rule:SetPoint("RIGHT", row.headRight, "LEFT", -Theme.pad.s, 0)
  else
    row.rule:SetPoint("RIGHT", row, "RIGHT", -BD.CELL_RIGHT, 0)
  end
end

-- The player's own cap for a line, typed into UI/BuyCapEditor.lua's price box. Refused while a
-- purchase is in flight -- asked again at commit, because the box can stay open across one
-- starting: the attempt has committed to `current`'s lines and their caps.
local function openCapEditor(anchor, line)
  if not (GC.BuyCapEditor and current and line) or inFlight(GC.Buy._attempt) then return end
  local code, id = current:Code(), line.id
  GC.BuyCapEditor.Open(anchor, {
    title = (GC.L["Cap for %s"]):format(lineName(line)),
    current = line.cap,
    onCommit = function(copper)
      if inFlight(GC.Buy._attempt) then return end
      -- A cap typed as the price on screen covers it: a figure of a gold or more leaves its copper out,
      -- and 1g 50s typed over a lot of 1g 50s 30c read "the cheapest is 1g 50s, your cap is 1g 50s"
      -- (owner's recording, 22.12).
      local now = lineFor(id)
      local seen = now and GC.Buy._SeenUnit(now)
      if seen and copper and copper < seen and formatAmount(copper) == formatAmount(seen) then copper = seen end
      GC.Buy._StoreCap(code, id, copper)
      -- A read judged against the old cap (a gear line's "set a cap first" included) is asked
      -- again on the next tick; a fresh one is judged again on this repaint (rejudgeQuote). At a
      -- merchant, the vendor panel holds the line to the new cap too.
      GC.Buy._quotedFocus = nil
      GC.Buy.RefreshIfShown()
      if GC.BuyVendorPanel and GC.BuyVendorPanel.OnListChanged then GC.BuyVendorPanel.OnListChanged() end
    end,
  })
end

-- The cap of the line on screen with this id, typed (the price box over `anchor`) or put back to
-- the default (nil anchor): for the BUY search's opened result, whose row is in UI/BuySearch.lua.
function GC.Buy._EditLineCap(anchor, id)
  local line = lineFor(id)
  if not line then return end
  if anchor then
    openCapEditor(anchor, line)
  elseif current and not inFlight(GC.Buy._attempt) then
    setLineCap(current:Code(), id, nil)
    GC.Buy._quotedFocus = nil
    GC.Buy.RefreshIfShown()
  end
end

-- The line on screen with this id, as the dock and the tooltip read it (cap, capFrom, usual), or nil.
function GC.Buy._LineFor(id) return lineFor(id) end

-- Right-click on a row: every decision a line carries that is not a purchase -- skip it for this
-- session, raise its cap to what the dock would offer, type a cap of its own or go back to the
-- default, and for a line the site sent a recipe for, buy it or craft it. Nothing here spends
-- gold: it writes a flag or a price and re-renders (spec/buy_purchase_wiring_spec.lua proves no
-- protected call can be reached from a context menu at all).
--
-- Refused while a purchase is in flight, for the reason the run menu refuses a re-cap there:
-- the attempt has already committed to `current`'s lines, and a split or a cap rewrites them, so
-- settlePurchase would book the gold against a line that no longer exists. And on a line already
-- bought, which has nothing left to decide.
local function openRowMenu(owner, line)
  if not (current and line) or line.done or inFlight(GC.Buy._attempt) then return false end
  local menu = _G.MenuUtil
  if not (menu and menu.CreateContextMenu) then return false end
  local code, id = current:Code(), line.id
  local skipped, alert = isSkipped(line), alertRun()
  -- An alert group's cap is its target, set on goldcap.gg; a craft line has none here, nor has a
  -- vendor line with no price to weigh. On one with a price, a cap over it buys on the auction house.
  local canCap = not alert and not (line.vendor and not line.vendorUnit) and line.kind ~= "craft"
  local raiseTo = canCap and line.cap and raiseOffered(line) or nil
  local split = line.kind == "craft"
  -- A line the list's route crafts itself (`make`) has no split: its reagents are lines already.
  local canSplit = line.craft and not line.parent and not line.make
  -- How many batches an unsplit line would need is the same arithmetic Core/BuyRun.lua does once
  -- it IS split: what is left to get, rounded up to a whole craft.
  local crafts = canSplit and (split and (line.crafts or 0)
    or math.ceil(line.buy / math.max(1, line.craft.craftedQty))) or 0
  local own = localRun(code) ~= nil
  local menuText = GC.Util.ClientText
  menu.CreateContextMenu(owner, function(_, root)
    root:CreateTitle(menuText(lineName(line)))
    -- The player's own list is theirs line by line; the list stays when its last line goes.
    if own then
      root:CreateButton(menuText(GC.L["Remove from the list"]), function()
        if inFlight(GC.Buy._attempt) then return end
        GC.AppRuns.RemoveLine(code, id)
        GC.Buy._ShowRun(code)
      end)
    end
    root:CreateButton(menuText(skipped and GC.L["Don't skip"] or GC.L["Skip for now"]), function()
      setSkipped(id, not skipped)
      if not skipped and GC.Buy._focus == id then GC.Buy._focus = nextOpenAfter(id) end
      GC.Buy.RefreshIfShown()
    end)
    if raiseTo then
      root:CreateButton(menuText((GC.L["Raise cap to %s"]):format(formatAmount(raiseTo))), function()
        if inFlight(GC.Buy._attempt) then return end
        local now = lineFor(id)
        if now then raiseCap(now) end
        GC.Buy.RefreshIfShown()
      end)
    end
    if canCap then
      root:CreateButton(menuText(GC.L["Change the cap…"]), function() openCapEditor(owner, lineFor(id)) end)
      if line.capFrom == "yours" then
        root:CreateButton(menuText(GC.L["Use the default cap"]), function()
          if inFlight(GC.Buy._attempt) then return end
          setLineCap(code, id, nil)
          GC.Buy.RefreshIfShown()
        end)
      end
    end
    if canSplit then
      if split then
        root:CreateButton(menuText(GC.L["Buy it whole instead"]), function()
          setSplit(code, id, false)
          GC.Buy.RefreshIfShown()
        end)
      else
        root:CreateButton(menuText((GC.L["Split into reagents (craft %d×)"]):format(crafts)), function()
          setSplit(code, id, true)
          GC.Buy.RefreshIfShown()
        end)
      end
    end
  end)
  return true
end

-- A line explained. First the game's own tooltip for the item, the way the Deals and Sell rows open
-- theirs: beside the window, never over the list it describes (Theme.ItemTooltipOutside). For a gear
-- line whose next lot is known, that lot's own link -- the item level and bonuses a press would buy
-- -- as the Sell rows show a lot's. Under it what only this tab knows: what is left to buy, what
-- the player has and what was bought on this list, what a vendor asks, what the purchase would walk
-- (a commodity's price ladder -- what it takes at each level, and the first it does not -- or a
-- gear line's lots by price and the one it buys next), the market price and -- on WoW: Forever --
-- whose it is and how old, the cap, and the line's other footnotes. GoldCap's own block under item
-- tooltips (UI/Tooltip.lua) stands aside for these rows (`goldcapOwnLines`).
-- GameTooltip draws with the client's own font, which lacks glyphs GoldCap's own face has (the
-- Russian client drew an empty box for "·"): every line goes through GC.Util.ClientText.
local function showLineTooltip(row)
  if not GameTooltip then return end
  local line = row.lineItemID and lineFor(row.lineItemID) or nil
  if not line then return end
  local dim, fg, gold = GC.Kit.Tokens.blizzard.text3, GC.Kit.Tokens.blizzard.text1, GC.Kit.Tokens.blizzard.gold
  local tip = GC.Util.ClientText
  local buyHere = not line.vendor and line.kind ~= "craft" and not line.done
  -- A gear line's lots, and the lot it buys next: the one its armed read chose, else the one the
  -- next read would arm (GC.BuyLots.Next, as judgeLots asks it); `why` says why there is none.
  local lots, own = nil, nil
  if buyHere then lots, own = lotsOf(line) end
  local nextLot, why = own and own.lot or nil, nil
  if lots and not nextLot then
    nextLot, why = GC.BuyLots.Next(lots, line.cap, line.minIlvl, GetMoney and GetMoney() or nil, line.version)
  end
  Theme.ItemTooltipOutside(row, container:GetParent())
  local link = nextLot and nextLot.link or GC.Buy._VersionLink(line)
  if link then
    GameTooltip:SetHyperlink(link)
  else
    GameTooltip:SetItemByID(line.itemID)
  end
  GameTooltip:AddLine(" ")
  local bags, bank, mail = haveSplit(line.itemID)
  if offered(line) > 0 then
    local have = bags + bank
    GameTooltip:AddLine(GC.Util.WrapText(tip(have > 0
      and (GC.L["buy %d of %d, have %d in bags and bank"]):format(offered(line), line.need, have)
      or (GC.L["buy %d of %d"]):format(offered(line), line.need))), dim[1], dim[2], dim[3], true)
  end
  -- HAVE counts the banks and the mailbox as well as the bags, so a line covered by three hundred
  -- of them owes the player where they are. Only when the bank or the mailbox actually holds some.
  if mail > 0 then
    GameTooltip:AddLine(GC.Util.WrapText(tip((GC.L["in bags %d · in bank %d · in the mailbox %d"]):format(bags, bank, mail))),
      dim[1], dim[2], dim[3], true)
  elseif bank > 0 then
    GameTooltip:AddLine(GC.Util.WrapText(tip((GC.L["in bags %d · in bank %d"]):format(bags, bank))), dim[1], dim[2], dim[3], true)
  end
  if (line.bought or 0) > 0 then
    GameTooltip:AddLine(GC.Util.WrapText(tip((GC.L["bought %d for %s"]):format(line.bought, formatAmount(line.spent or 0)))),
      dim[1], dim[2], dim[3], true)
  end
  if line.vendor or (line.vendorUnit and not line.done) then
    local muted = GC.Kit.Tokens.blizzard.text2
    GameTooltip:AddLine(GC.Util.WrapText(tip(line.vendorUnit and (GC.L["a vendor sells it for %s each"]):format(formatAmount(line.vendorUnit))
      or GC.L["a vendor sells it"])), muted[1], muted[2], muted[3], true)
  end
  if buyHere then
    local read = readOf(line)
    if lots then
      -- One lot per press: the lots by price (the dock's groups), the dear ones marked, and the one
      -- the next press buys -- never a walk up the book.
      for _, g in ipairs(GC.BuyLots.Groups(lots, line.cap, line.minIlvl, nil, line.version)) do
        local rc = g.over and GC.Kit.Tokens.blizzard.tierSuspect or dim
        GameTooltip:AddDoubleLine(tip((GC.L["%d at %s"]):format(g.count, formatAmount(g.buyout))),
          tip(g.over and GC.L["over your cap"] or ""), fg[1], fg[2], fg[3], rc[1], rc[2], rc[3])
      end
      if nextLot then
        GameTooltip:AddDoubleLine(tip((GC.L["next to buy: %s"]):format(formatAmount(nextLot.buyout))),
          tip((nextLot.itemLevel or 0) > 0 and (GC.L["ilvl %d"]):format(nextLot.itemLevel) or ""),
          gold[1], gold[2], gold[3], gold[1], gold[2], gold[3])
      elseif why == "nocap" or why == "wallet" then
        local sc = GC.Kit.Tokens.blizzard.tierSuspect
        GameTooltip:AddLine(GC.Util.WrapText(tip(why == "nocap" and GC.L["no cap for this item. Right-click the line to set one"]
          or GC.L["not enough gold"])), sc[1], sc[2], sc[3], true)
      elseif why == "none" then
        GameTooltip:AddLine(tip(GC.L["nothing on offer"]), dim[1], dim[2], dim[3])
      end
    elseif read and read.ladder then
      for _, r in ipairs(GC.BuyView.Ladder(read.ladder, offered(line), line.cap)) do
        local right = (r.take > 0 and (GC.L["you take %d"]):format(r.take)) or (r.over and GC.L["over your cap"]) or ""
        local rc = r.take > 0 and gold or (r.over and GC.Kit.Tokens.blizzard.tierSuspect or dim)
        GameTooltip:AddDoubleLine(tip((GC.L["%d at %s"]):format(r.qty, formatAmount(r.unit))), tip(right),
          fg[1], fg[2], fg[3], rc[1], rc[2], rc[3])
      end
    elseif read and read.ladder == false then
      GameTooltip:AddLine(tip(GC.L["nothing on offer"]), dim[1], dim[2], dim[3])
    elseif line.floor then
      GameTooltip:AddLine(tip((GC.L["cheapest seen %s"]):format(formatAmount(line.floor))), dim[1], dim[2], dim[3])
    end
    local age = read and (lots or read.ladder) and time() - (read.at or time()) or 0
    if age > BD.QUOTE_SECONDS then
      GameTooltip:AddLine(tip((GC.L["seen %s ago"]):format(GC.Util.FormatElapsedWords(age) or "")),
        dim[1], dim[2], dim[3])
    end
  end
  GameTooltip:AddLine(" ")
  if line.usual then
    GameTooltip:AddDoubleLine(tip(GC.L["Market"]), tip((GC.L["%s each"]):format(formatAmount(line.usual))),
      dim[1], dim[2], dim[3], fg[1], fg[2], fg[3])
    -- WoW: Forever: a price other players' scans agreed on says how many and how long ago.
    local note = GC.BuyView.MarketNote(line.usualRef, time())
    if note then
      local ago = GC.Util.FormatElapsedWords(note.age) or GC.Util.FormatElapsedWords(0)
      GameTooltip:AddDoubleLine(tip(GC.L["Source"]), tip(note.scanners == 1 and (GC.L["1 scanner, %s ago"]):format(ago)
        or (GC.L["%d scanners, %s ago"]):format(note.scanners, ago)), dim[1], dim[2], dim[3], dim[1], dim[2], dim[3])
    end
  end
  local alert = alertRun()
  if line.cap and not line.vendor and line.kind ~= "craft" then
    GameTooltip:AddDoubleLine(tip((line.capFrom == "target" and alert) and GC.L["Alert target"] or GC.L["Your cap"]),
      tip((GC.L["%s each"]):format(formatAmount(line.cap))), dim[1], dim[2], dim[3], fg[1], fg[2], fg[3])
  end
  -- The one thing the item's own data cannot know: when this realm usually sells it cheapest.
  -- Not on a vendor line -- the auction house's cheap hour is noise next to a fixed price -- and
  -- not on a done line, which nobody is about to act on.
  local cheap = not line.vendor and not line.done and cheapHourText(line)
  if cheap then GameTooltip:AddLine(GC.Util.WrapText(tip(cheap)), dim[1], dim[2], dim[3], true) end
  -- Where a merged line's NEED came from: a reagent the run already asked for grows the row it has
  -- rather than getting a second one, and a NEED that grew with no explanation cannot be checked.
  if line.forCraft then
    for parentID, qty in pairs(line.forCraft) do
      local parentLine = lineFor(parentID)
      GameTooltip:AddLine(GC.Util.WrapText(tip((GC.L["includes %d for crafting %s"]):format(
        qty, parentLine and lineName(parentLine) or ("#" .. tostring(parentID))))), dim[1], dim[2], dim[3], true)
    end
  end
  -- Craft it or buy it: two numbers about this region's prices now, and never a promise about
  -- what the player will save. Green when crafting is the cheaper of the two, grey otherwise --
  -- including when the auction house has no price to compare against at all.
  local compare = not line.done and GC.BuyRun.CraftText(line) or nil
  if compare then
    local cc = compare.cheaper and GC.Kit.Tokens.blizzard.profit or dim
    local parts = {}
    for _, reagent in ipairs(compare.reagents) do
      parts[#parts + 1] = (GC.L["%d× %s"]):format(
        reagent.qty, lineName({ itemID = reagent.itemID, name = reagent.name }))
    end
    GameTooltip:AddLine(GC.Util.WrapText(tip((GC.L["craft it: %s = %s each"]):format(
      table.concat(parts, " + "), formatAmount(compare.unit)))), cc[1], cc[2], cc[3], true)
    -- The hint names what the right-click would DO, which is the opposite thing on a line that is
    -- already split -- and nothing on a line the list's route crafts itself, which has no split.
    if line.kind == "craft" and not line.make then
      GameTooltip:AddLine(GC.Util.WrapText(tip((GC.L["vs %s at the auction house · right-click to buy it whole"])
        :format(formatAmount(compare.ahUnit)))), cc[1], cc[2], cc[3], true)
    elseif not line.make then
      GameTooltip:AddLine(GC.Util.WrapText(tip((GC.L["vs %s at the auction house · right-click to split"])
        :format(formatAmount(compare.ahUnit)))), cc[1], cc[2], cc[3], true)
    end
  end
  -- What the row's right-click offers, on a line whose cap it can change (Task 11's menu).
  if not line.done and not (line.vendor and not line.vendorUnit) and line.kind ~= "craft" and not alert then
    GameTooltip:AddLine(GC.Util.WrapText(tip(GC.L["right-click to skip or change the cap"])), dim[1], dim[2], dim[3], true)
  end
  GameTooltip:Show()
end

-- A look that answered while its row's tooltip is still up redraws it with the ladder.
function GC.Buy._refreshTooltip(itemID)
  local row = GC.Buy._tooltipRow
  if row and row.lineItemID == itemID and GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(row) then
    showLineTooltip(row)
  end
end

createRow = function(parent)
  local row = CreateFrame("Frame", nil, parent)
  row:SetHeight(BD.ROW_H)

  -- A line is a glass card, the Sell tab's (UI/Sell/Row.lua): a sliced rounded fill and the glass
  -- edge every panel in the kit wears, inset by half of BD.ROW_GAP top and bottom so two cards
  -- stand that far apart. The dock's line wears a gold edge over it (paintLine).
  local inset = BD.ROW_GAP / 2
  local zc = Theme.color.zebra
  row.card = Theme.ShapeTexture(row, "BACKGROUND", "control",
    { zc[1], zc[2], zc[3], zc[4] or 0.035 })
  row.card:SetPoint("TOPLEFT", 2, -inset)
  row.card:SetPoint("BOTTOMRIGHT", -2, inset)
  local gb = Theme.color.border
  row.cardRing = Theme.ShapeTexture(row, "BORDER", "control",
    { gb[1], gb[2], gb[3], gb[4] or 0.075 }, true)
  row.cardRing:SetPoint("TOPLEFT", 2, -inset)
  row.cardRing:SetPoint("BOTTOMRIGHT", -2, inset)
  local gc = Theme.color.gold
  row.selectRing = Theme.ShapeTexture(row, "ARTWORK", "control",
    { gc[1], gc[2], gc[3], 0.38 }, true)
  row.selectRing:SetPoint("TOPLEFT", 2, -inset)
  row.selectRing:SetPoint("BOTTOMRIGHT", -2, inset)
  row.selectRing:Hide()

  -- Hover is the engine's HIGHLIGHT draw layer on a mouse-enabled frame, never an
  -- OnEnter/OnLeave repaint (the addon's engineering notes' "Buttons and hover").
  local hc = Theme.color.hover
  local highlight = row:CreateTexture(nil, "HIGHLIGHT")
  Theme.SetShape(highlight, "control")
  highlight:SetPoint("TOPLEFT", 2, -inset)
  highlight:SetPoint("BOTTOMRIGHT", -2, inset)
  highlight:SetVertexColor(hc[1], hc[2], hc[3], hc[4] or 0.08)
  row.highlight = highlight
  row:EnableMouse(true)

  -- A Frame with the mouse enabled gets OnMouseUp for every button, which is how a row that is
  -- not a Button carries a context menu -- and, in BUY 2.0, how a left click picks the line the
  -- dock buys. Neither is a purchase: the dock's own button is. A click on the BOUGHT heading folds
  -- or unfolds it.
  row:SetScript("OnMouseUp", function(self, button)
    if self.sectionKey then
      if self.sectionKey == "done" and button == "LeftButton" then
        GC.Buy._boughtOpen = not GC.Buy._boughtOpen
        GC.Buy.RefreshIfShown()
      end
      return
    end
    local line = self.lineItemID and lineFor(self.lineItemID) or nil
    if button == "RightButton" then openRowMenu(self, line) return end
    if button == "LeftButton" then selectLine(line) end
  end)

  -- The line explained on hover (showLineTooltip), and -- after a short dwell -- another line's
  -- book read for it (lookLine). Wired ONCE on the pooled row, reading whatever paintRow last
  -- stamped. A hover no longer picks the line: a left click does (selectLine).
  -- `goldcapOwnLines`: UI/Tooltip.lua's block under the item's tooltip stands aside for this row,
  -- whose own lines say the market price the line is capped against and whose it is.
  row.goldcapOwnLines = true
  row:SetScript("OnEnter", function(self)
    GC.Buy._tooltipRow = self
    showLineTooltip(self)
    local line = self.lineItemID and lineFor(self.lineItemID) or nil
    if not line then return end
    if line.id == GC.Buy._focus then
      -- The dock's own line: keep its quote fresh, as the hover always did.
      if buyable(line) and not inFlight(GC.Buy._attempt) then quote(line) end
    elseif C_Timer and C_Timer.After then
      local id = line.id
      C_Timer.After(BD.LOOK_DWELL_SECONDS, function()
        if GC.Buy._tooltipRow == self and self.lineItemID == id then lookLine(lineFor(id)) end
      end)
    end
  end)
  row:SetScript("OnLeave", function()
    GC.Buy._tooltipRow = nil
    if GameTooltip then GameTooltip:Hide() end
  end)

  -- The item's icon in a one-pixel frame of its quality's colour (paintIcon).
  row.iconEdge = row:CreateTexture(nil, "BORDER", nil, 1)
  row.iconEdge:SetSize(BD.ICON + 2, BD.ICON + 2)
  row.iconEdge:SetPoint("LEFT", row, "LEFT", BD.CELL_RIGHT - 1, 0)
  row.iconEdge:Hide()
  row.icon = row:CreateTexture(nil, "ARTWORK")
  row.icon:SetSize(BD.ICON, BD.ICON)
  row.icon:SetPoint("LEFT", row, "LEFT", BD.CELL_RIGHT, 0)
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  row.icon:Hide()

  -- The full-row text used by the "hint" kind -- the empty state.
  row.wide = Theme.Label(row, 11)
  row.wide:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  row.wide:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
  row.wide:Hide()

  -- The item and how many, and under it what the line needs and its cap: both wrap rather than
  -- lose their end (layoutRow gives them a width, heightFor a height).
  row.reagent = Theme.Label(row, 12)
  row.reagent:SetJustifyH("LEFT")
  row.reagent:SetWordWrap(true)
  row.sub = Theme.Num(row, 10)
  row.sub:SetJustifyH("LEFT")
  row.sub:SetWordWrap(true)

  row.cells, row.notes = {}, {}
  for _, col in ipairs(COLUMNS) do
    if not col.flex then row.cells[col.key], row.notes[col.key] = buildRowCell(row, col) end
  end

  -- One word in place of PRICE EACH and COST for a line that is not simply ready to buy, as wide
  -- as the two columns -- which fitColumns widens until the longest such word fits.
  row.status = Theme.Num(row, 11)
  row.status:SetJustifyH("RIGHT")
  row.status:SetWordWrap(false)
  row.status:Hide()

  -- A group's heading (paintSection): its name and count at the left, BOUGHT's fold mark before
  -- them, what the group comes to at the right.
  row.head = (Theme.Heading or Theme.Label)(row, 10)
  row.head:SetJustifyH("LEFT")
  row.head:SetWordWrap(false)
  row.head:Hide()
  row.headRight = Theme.Num(row, 10)
  row.headRight:SetJustifyH("RIGHT")
  row.headRight:SetWordWrap(false)
  row.headRight:Hide()
  row.fold = row:CreateTexture(nil, "ARTWORK")
  row.fold:SetSize(12, 12)
  row.fold:Hide()
  -- A hairline from the heading's name to its sum, gold under BOUGHT, which a click opens.
  row.rule = row:CreateTexture(nil, "ARTWORK")
  row.rule:SetHeight(1)
  row.rule:Hide()

  layoutRow(row)
  return row
end

local function createHeaderRow(parent)
  local header = CreateFrame("Frame", nil, parent)
  header:SetHeight(BD.HEADER_H)
  header.cells = {}
  for _, col in ipairs(COLUMNS) do
    if not col.flex then
      local hit = CreateFrame("Frame", nil, header)
      hit:SetHeight(BD.HEADER_H)
      local label = Theme.Num(hit, 9)
      label:SetWordWrap(false)
      -- One line, hard capped: the label is SetAllPoints() onto a BD.HEADER_H-tall cell, and a
      -- line that does not fit the height it is given is not drawn at all.
      label:SetMaxLines(1)
      setColor(label, Theme.color.fgDim)
      label:SetAllPoints()
      label:SetJustifyH(col.num and "RIGHT" or (col.center and "CENTER" or "LEFT"))
      label:SetText(headerText(col.key))
      hit.label = label
      header.cells[col.key] = hit
    end
  end

  local reagentHit = CreateFrame("Frame", nil, header)
  local reagentLabel = Theme.Num(reagentHit, 9)
  reagentLabel:SetWordWrap(false)
  reagentLabel:SetMaxLines(1)
  setColor(reagentLabel, Theme.color.fgDim)
  reagentLabel:SetAllPoints()
  reagentLabel:SetJustifyH("LEFT")
  reagentLabel:SetText(headerText("item"))
  reagentHit.label = reagentLabel
  -- Not read by any production code; exposed so the behavior spec can reach the ITEM cell.
  header.reagentCell = reagentHit

  headerLayout = function()
    local flexAnchor = anchorColumns(header, function(col) return header.cells[col.key] end)
    reagentHit:ClearAllPoints()
    reagentHit:SetPoint("TOPLEFT", header, "TOPLEFT", BD.CELL_RIGHT, 0)
    reagentHit:SetPoint("BOTTOMRIGHT", flexAnchor.frame, "BOTTOMLEFT", -Theme.pad.s, 0)
  end
  headerLayout()

  local bc = Theme.color.border
  local rule = header:CreateTexture(nil, "ARTWORK")
  rule:SetColorTexture(bc[1], bc[2], bc[3], bc[4])
  rule:SetPoint("BOTTOMLEFT")
  rule:SetPoint("BOTTOMRIGHT")
  rule:SetHeight(1)
  header.rule = rule

  return header
end

-- The headings are stamped once, at build, and this tab spends most of its life hidden behind
-- Deals. A one-line FontString hidden with its parent can come back with its text simply not
-- drawn (see UI/SniperFrame.lua's updateHeaderSortIndicators for the full story), and SetText
-- is what the client needs to draw it again -- so Show() goes through here.
local function restampHeadings()
  local header = band and band.header
  if not header or not header.cells then return end
  -- Cleared before it is set again: SetText with the text the string already holds is a no-op
  -- to the client, and a no-op does not make it draw. Measured in game -- every heading but
  -- NEED came back shown, anchored, its text and string width intact, and blank on screen.
  local function stamp(label, text)
    if not label then return end
    label:SetText("")
    label:SetText(text)
    if label.Hide and label.Show then label:Hide(); label:Show() end
  end
  for key, hit in pairs(header.cells) do stamp(hit.label, headerText(key)) end
  if header.reagentCell then stamp(header.reagentCell.label, headerText("item")) end
end

-- The run's vendor stops as one block of text: what to buy, what each costs and what the trip
-- comes to. Only lines with something still to buy -- this is a shopping list, not an inventory
-- -- and a line the site could not price is named without a price rather than with a blank one.
-- nil when there is nothing to copy, which is also when the run menu offers no copy.
vendorListText = function()
  if not current then return nil end
  local out, total = {}, 0
  for _, line in ipairs(current:Lines()) do
    if line.vendor and line.buy > 0 then
      local unit = line.vendorUnit
      if unit then
        total = total + line.buy * unit
        out[#out + 1] = (GC.L["%d× %s · %s each · %s"]):format(
          line.buy, lineName(line), plainAmount(unit), plainAmount(line.buy * unit))
      else
        out[#out + 1] = (GC.L["%d× %s"]):format(line.buy, lineName(line))
      end
    end
  end
  if #out == 0 then return nil end
  out[#out + 1] = (GC.L["Total: %s"]):format(plainAmount(total))
  return table.concat(out, "\n")
end

-- The toolbar's left end (BUY 2.0): the list picker, a card with the list's name, how much of it is
-- done (and whose it is, and what the site last changed) and a thin bar of that along its foot. The
-- item box takes the rest of the row (layoutBand). The Sell tab's look: glass, a gold tile.
local function createBand(parent)
  -- The picker and its card ride on a frame of their own, hidden with no list on screen.
  local bandFrame = CreateFrame("Frame", nil, parent)
  bandFrame:SetSize(BD.PICKER_MIN_W, BD.PICKER_H)
  local picker = Theme.Button(bandFrame, "ghost", "plaque")
  picker:SetSize(BD.PICKER_MIN_W, BD.PICKER_H)
  picker:SetPoint("TOPLEFT", bandFrame, "TOPLEFT", 0, 0)
  -- A list's name is the player's own words, of any length: in the body face rather than the
  -- buttons' capitals, wrapping beside the tile rather than being cut (layoutBand grows the card to
  -- it), with the caret Theme.Button draws for " ▼" at the card's right end. The button's own label
  -- stays its `.label` and is not drawn.
  if picker.text then picker.text:Hide() end
  picker.name = Theme.Label(picker, 12)
  picker.name:SetPoint("TOPLEFT", picker, "TOPLEFT", 42, -6)
  picker.name:SetJustifyH("LEFT")
  picker.name:SetWordWrap(true)
  setColor(picker.name, Theme.color.fg)
  -- The tile: a gold plate with the BUY glyph on it.
  local gc = Theme.color.gold
  local tile = Theme.ShapeTexture(picker, "ARTWORK", "control", { gc[1], gc[2], gc[3], 0.14 })
  tile:SetSize(26, 26)
  tile:SetPoint("LEFT", picker, "LEFT", 7, 0)
  local glyph = picker:CreateTexture(nil, "OVERLAY")
  glyph:SetSize(16, 16)
  glyph:SetPoint("CENTER", tile, "CENTER", 0, 0)
  if Theme.SetIcon then Theme.SetIcon(glyph, "buy", Theme.color.goldHi or gc) end
  -- A menu of every list the addon holds, with what can be done to the one on screen, a new list
  -- and an import. MenuUtil is the engine's own framework (UI/SettingsFrame.lua's language picker
  -- opens one the same way); a client without it falls back to cycling, which is what the button
  -- used to do and what the headless specs drive.
  picker:SetScript("OnClick", function(self)
    if not openRunMenu(self) then
      cycleRun()
      GC.Buy.RefreshIfShown()
    end
  end)
  picker:SetScript("OnEnter", function(self)
    if not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    GameTooltip:SetText(GC.Util.ClientText(GC.L["Lists: click to switch, make, import or export one"]), 1, 1, 1)
    GameTooltip:Show()
  end)
  picker:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)

  -- How much of the list is done, whose it is and what the site last changed, under the name:
  -- wraps rather than running out of the card.
  local done = Theme.Num(picker, 9)
  done:SetJustifyH("LEFT")
  done:SetWordWrap(true)
  setColor(done, Theme.color.fgDim)

  -- The bar along the card's foot: the glass's edge, gold for the part that is done.
  local bc = Theme.color.border
  local track = picker:CreateTexture(nil, "OVERLAY")
  track:SetColorTexture(bc[1], bc[2], bc[3], bc[4])
  track:SetPoint("BOTTOMLEFT", picker, "BOTTOMLEFT", 8, 3)
  track:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -8, 3)
  track:SetHeight(2)
  local fill = picker:CreateTexture(nil, "OVERLAY", nil, 1)
  fill:SetColorTexture(gc[1], gc[2], gc[3], 0.9)
  fill:SetPoint("BOTTOMLEFT", picker, "BOTTOMLEFT", 8, 3)
  fill:SetHeight(2)
  fill:Hide()

  -- The search box and the filter (BD.TOOLS_MIN_LINES), in a row of their own under the toolbar.
  -- The well and the box are UI/Sell/Toolbar.lua's search, the filter a menu of GC.BuyView.FILTERS.
  local tools = CreateFrame("Frame", nil, parent)
  tools:SetHeight(BD.TOOLS_H)
  tools:Hide()
  local well = CreateFrame("Frame", nil, tools)
  well:SetSize(200, 22)
  well:SetPoint("LEFT", tools, "LEFT", 0, 0)
  local wc = Theme.color.bg or Theme.color.panel
  Theme.ShapeTexture(well, "BACKGROUND", "control", { wc[1], wc[2], wc[3], 1 }):SetAllPoints(well)
  Theme.ShapeTexture(well, "BORDER", "control", GC.Kit.Tokens.ink(0.12), true):SetAllPoints(well)
  local search = CreateFrame("EditBox", nil, well)
  search:SetAutoFocus(false)
  search:SetPoint("TOPLEFT", 10, -2)
  search:SetPoint("BOTTOMRIGHT", -8, 2)
  -- Guarded for busted; in the client a bare EditBox with no font draws no text at all.
  if search.SetFont then
    search:SetFont(Theme.FONT_UI, 11 * Theme.Scale(), "")
    search:SetTextColor(Theme.color.fg[1], Theme.color.fg[2], Theme.color.fg[3], 1)
    Theme.OnRescale(function(scale) search:SetFont(Theme.FONT_UI, 11 * scale, "") end)
  end
  local hint = Theme.Num(well, 10)
  hint:SetJustifyH("LEFT")
  hint:SetPoint("LEFT", well, "LEFT", 10, 0)
  hint:SetText(GC.L["Search"])
  setColor(hint, Theme.color.fgDim)
  local function applyHint()
    if (search:GetText() or "") ~= "" or (search.HasFocus and search:HasFocus()) then hint:Hide() else hint:Show() end
  end
  search:SetScript("OnTextChanged", function(box, byUser)
    GC.Buy._query = (box:GetText() or ""):match("^%s*(.-)%s*$")
    applyHint()
    if byUser then GC.Buy.RefreshIfShown() end
  end)
  search:SetScript("OnEditFocusGained", applyHint)
  search:SetScript("OnEditFocusLost", applyHint)
  search:SetScript("OnEnterPressed", function(box) box:ClearFocus() end)
  search:SetScript("OnEscapePressed", function(box)
    box:SetText("")
    box:ClearFocus()
    GC.Buy._query = ""
    applyHint()
    GC.Buy.RefreshIfShown()
  end)
  local filter = Theme.Button(tools, "ghost", "badge")
  filter:SetSize(96, 20)
  filter:SetPoint("LEFT", well, "RIGHT", Theme.pad.s, 0)
  filter:SetScript("OnClick", function(self)
    local menu = _G.MenuUtil
    if not (menu and menu.CreateContextMenu) then return end
    menu.CreateContextMenu(self, function(_, root)
      for _, key in ipairs(GC.BuyView.FILTERS) do
        root:CreateRadio(GC.Util.ClientText(GC.L[FILTER_LABEL[key]]), function(v) return GC.Buy._filter == v end,
          function(v) GC.Buy._SetFilter(v) end, key)
      end
    end)
  end)

  return { picker = picker, done = done, track = track, fill = fill, frame = bandFrame, h = 0, top = 0,
           tools = { frame = tools, search = search, hint = hint, filter = filter } }
end

-- A button exactly as wide as its label in the player's language, and never under `minW`: the
-- dock's labels change with the purchase's stage (BUY 120, CONFIRM, RAISE CAP TO 1s 87c) and run
-- long in some languages, and a label cut short is a button nobody can read. Unbounded: the
-- button pins its label to its own edges, so GetStringWidth would answer with the cut width.
local function fitButton(btn, minW)
  local fs = btn.text
  local width = fs and fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()
  if type(width) ~= "number" then return end
  btn:SetWidth(math.max(minW, math.ceil(width) + 2 * Theme.pad.m))
end

-- The next-purchase dock at the foot of the tab, the Sell tab's (UI/Sell/Dock.lua): one raised row
-- with the item on the left -- its icon, its name and how many, and under them what it costs or why
-- it cannot be bought -- and on the right YOUR CAP (a click changes it), COST, and the one button
-- that buys: the only hardware entry to a purchase besides Enter. A second button beside it cancels
-- a quote or skips a line. At CONFIRM the dock goes gold, and a bar along its foot runs out with the
-- quote's last seconds.
local function createDock(parent)
  local dock = CreateFrame("Frame", nil, parent)
  dock:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
  dock:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, 0)
  dock:SetHeight(BD.DOCK_H)
  dock.h = BD.DOCK_H
  dock:EnableMouse(true)
  local phc, gb, gc = Theme.color.panelHi or Theme.color.panel, Theme.color.border, Theme.color.gold
  Theme.ShapeTexture(dock, "BACKGROUND", "control", { phc[1], phc[2], phc[3], 1 }):SetAllPoints(dock)
  dock.wash = Theme.ShapeTexture(dock, "BORDER", "control", { gc[1], gc[2], gc[3], 0.10 })
  dock.wash:SetAllPoints(dock)
  dock.wash:Hide()
  dock.ring = Theme.ShapeTexture(dock, "ARTWORK", "control", { gb[1], gb[2], gb[3], gb[4] or 0.075 }, true)
  dock.ring:SetAllPoints(dock)
  dock.countdown = dock:CreateTexture(nil, "OVERLAY")
  dock.countdown:SetColorTexture(gc[1], gc[2], gc[3], 0.9)
  dock.countdown:SetPoint("BOTTOMLEFT", dock, "BOTTOMLEFT", 8, 3)
  dock.countdown:SetHeight(2)
  dock.countdown:Hide()
  dock.iconEdge = dock:CreateTexture(nil, "BORDER", nil, 1)
  dock.iconEdge:SetSize(BD.ICON + 2, BD.ICON + 2)
  dock.iconEdge:SetPoint("LEFT", dock, "LEFT", BD.CELL_RIGHT - 1, 0)
  dock.iconEdge:Hide()
  dock.icon = dock:CreateTexture(nil, "ARTWORK", nil, 1)
  dock.icon:SetSize(BD.ICON, BD.ICON)
  dock.icon:SetPoint("LEFT", dock, "LEFT", BD.CELL_RIGHT, 0)
  dock.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  dock.icon:Hide()
  dock.buy = Theme.Button(dock, "primary", "plaque")
  dock.buy:SetSize(BD.DOCK_BUY_MIN_W, 28)
  dock.buy:SetScript("OnClick", onBuyButtonClick)
  -- The hover keeps the dock line's quote fresh, as a row's hover always did: the press then buys
  -- on its first try. HookScript, so the button's own scripts stay.
  dock.buy:HookScript("OnEnter", function(self)
    local line = lineFor(self:GetParent().lineItemID)
    if line and buyable(line) and not inFlight(GC.Buy._attempt) then quote(line) end
  end)
  dock.second = Theme.Button(dock, "ghost", "plaque")
  dock.second:SetSize(BD.DOCK_SECOND_MIN_W, 28)
  dock.second:SetScript("OnClick", onDockSecondaryClick)
  -- YOUR CAP: a well with the cap in it; a click opens the cap box on it (UI/BuyCapEditor.lua), the
  -- row menu's "Change the cap". Never a purchase.
  dock.cap = CreateFrame("Button", nil, dock)
  dock.cap:SetSize(BD.DOCK_CAP_W, 26) -- over twice the plaque art's 12px slice
  dock.cap:EnableMouse(true)
  dock.cap:RegisterForClicks("LeftButtonUp")
  local wc = Theme.color.bg or Theme.color.panel
  Theme.ShapeTexture(dock.cap, "BACKGROUND", "control", { wc[1], wc[2], wc[3], 1 }):SetAllPoints(dock.cap)
  Theme.ShapeTexture(dock.cap, "BORDER", "control", GC.Kit.Tokens.ink(0.14), true):SetAllPoints(dock.cap)
  local hc = Theme.color.hover
  local capHover = dock.cap:CreateTexture(nil, "HIGHLIGHT")
  Theme.SetShape(capHover, "control")
  capHover:SetAllPoints(dock.cap)
  capHover:SetVertexColor(hc[1], hc[2], hc[3], hc[4] or 0.08)
  dock.cap.value = Theme.Num(dock.cap, 12, true)
  dock.cap.value:SetJustifyH("RIGHT")
  dock.cap.value:SetWordWrap(false)
  dock.cap.value:SetPoint("RIGHT", dock.cap, "RIGHT", -8, 0)
  dock.cap:SetScript("OnClick", function(self)
    openCapEditor(self, lineFor(self:GetParent().lineItemID))
  end)
  dock.capHead = Theme.Num(dock, 9)
  dock.capHead:SetJustifyH("LEFT")
  dock.capHead:SetWordWrap(false)
  dock.capHead:SetPoint("BOTTOMLEFT", dock.cap, "TOPLEFT", 0, 3)
  setColor(dock.capHead, Theme.color.fgDim)
  -- COST: what the press spends, the row's own figure.
  dock.cost = Theme.Num(dock, 12, true)
  dock.cost:SetJustifyH("RIGHT")
  dock.cost:SetWordWrap(false)
  dock.costHead = Theme.Num(dock, 9)
  dock.costHead:SetJustifyH("RIGHT")
  dock.costHead:SetWordWrap(false)
  dock.costHead:SetPoint("BOTTOMRIGHT", dock.cost, "TOPRIGHT", 0, 6)
  setColor(dock.costHead, Theme.color.fgDim)
  -- Both lines wrap rather than cut: a long item name, or a sentence that runs long in the
  -- player's language, takes a second line and the dock grows to hold it (layoutDock).
  dock.title = Theme.Label(dock, 12)
  dock.title:SetJustifyH("LEFT")
  dock.title:SetWordWrap(true)
  dock.sub = Theme.Num(dock, 10)
  dock.sub:SetJustifyH("LEFT")
  dock.sub:SetWordWrap(true)
  return dock
end

-- The dock's geometry for what it now says: right to left the buttons, each as wide as its label,
-- then COST and YOUR CAP when shown; the item's name above the dock's middle and its line under it,
-- between the icon and the leftmost control; and the dock as tall as that text needs. Returns the
-- dock's height.
local function layoutDock(dock)
  local right = nil
  local function place(region, gap)
    region:ClearAllPoints()
    if right then
      region:SetPoint("RIGHT", right, "LEFT", -gap, 0)
    else
      region:SetPoint("RIGHT", dock, "RIGHT", -BD.CELL_RIGHT + 4, 0)
    end
    right = region
  end
  for _, entry in ipairs({ { dock.buy, BD.DOCK_BUY_MIN_W }, { dock.second, BD.DOCK_SECOND_MIN_W } }) do
    local btn = entry[1]
    if btn:IsShown() then
      fitButton(btn, entry[2])
      place(btn, Theme.pad.s)
    end
  end
  if dock.cost:IsShown() then
    dock.cost:ClearAllPoints()
    dock.cost:SetPoint("RIGHT", right or dock, right and "LEFT" or "RIGHT", -16, -6)
    local w = math.max(measured(dock.cost) or 0, measured(dock.costHead) or 0, 60)
    dock.cost:SetWidth(w)
    -- A frame-less figure: the next control stands off its left edge.
    right = dock.cost
  end
  if dock.cap:IsShown() then
    local w = math.max(BD.DOCK_CAP_W, (measured(dock.cap.value) or 0) + 16, measured(dock.capHead) or 0)
    dock.cap:SetWidth(w)
    dock.cap:ClearAllPoints()
    dock.cap:SetPoint("RIGHT", right or dock, right and "LEFT" or "RIGHT", -16, right == dock.cost and 0 or -6)
    right = dock.cap
  end
  local left = dock.icon:IsShown() and (BD.CELL_RIGHT + BD.ICON + 10) or BD.CELL_RIGHT
  local alone = (dock.sub:GetText() or "") == ""
  dock.title:ClearAllPoints()
  dock.title:SetPoint(alone and "LEFT" or "BOTTOMLEFT", dock, "LEFT", left, alone and 0 or 1)
  dock.sub:ClearAllPoints()
  dock.sub:SetPoint("TOPLEFT", dock, "LEFT", left, -2)
  if right then
    dock.title:SetPoint("RIGHT", right, "LEFT", -Theme.pad.m, 0)
    dock.sub:SetPoint("RIGHT", right, "LEFT", -Theme.pad.m, 0)
  else
    dock.title:SetPoint("RIGHT", dock, "RIGHT", -BD.CELL_RIGHT, 0)
    dock.sub:SetPoint("RIGHT", dock, "RIGHT", -BD.CELL_RIGHT, 0)
  end
  local h = BD.DOCK_H
  if dock.title.GetStringHeight then
    local th = dock.title:GetStringHeight() or 0
    local sh = (not alone and dock.sub:GetStringHeight()) or 0
    local half = alone and th / 2 or math.max(th + 1, sh + 2)
    h = math.max(BD.DOCK_H, math.ceil(2 * half + 2 * BD.ROW_PAD))
  end
  if h ~= dock.h then
    dock.h = h
    dock:SetHeight(h)
  end
  return h
end

-- The first-time state, no list on screen (the Sell tab's empty deck, UI/Sell/List.lua): a gold tile
-- with the BUY glyph, NO LIST YET, what the tab is for, the two ways to start a list -- a new one,
-- or one brought in -- and where whole plans come from. Over the middle of the list's place.
local function createEmpty(parent, scroll)
  local empty = CreateFrame("Frame", nil, parent)
  empty:SetSize(64, 64)
  empty:SetPoint("BOTTOM", scroll, "CENTER", 0, 30)
  local gc = Theme.color.gold
  Theme.ShapeTexture(empty, "BACKGROUND", "control", { gc[1], gc[2], gc[3], 0.08 })
    :SetAllPoints(empty)
  Theme.ShapeTexture(empty, "BORDER", "control", { gc[1], gc[2], gc[3], 0.3 }, true)
    :SetAllPoints(empty)
  if Theme.Glow then Theme.Glow(empty, { gc[1], gc[2], gc[3], 0.12 }, 16) end
  empty.icon = empty:CreateTexture(nil, "ARTWORK")
  empty.icon:SetSize(30, 30)
  empty.icon:SetPoint("CENTER", empty, "CENTER", 0, 0)
  if Theme.SetIcon then Theme.SetIcon(empty.icon, "buy", Theme.color.goldHi or gc) end
  empty.title = (Theme.Heading or Theme.Label)(empty, 15)
  empty.title:SetPoint("TOP", empty, "BOTTOM", 0, -14)
  empty.title:SetJustifyH("CENTER")
  empty.title:SetWordWrap(true)
  setColor(empty.title, Theme.color.fg)
  empty.line = Theme.Label(empty, 12)
  empty.line:SetPoint("TOP", empty.title, "BOTTOM", 0, -6)
  empty.line:SetJustifyH("CENTER")
  empty.line:SetWordWrap(true)
  setColor(empty.line, Theme.color.fgDim)
  empty.new = Theme.Button(empty, "primary", "plaque")
  empty.new:SetSize(96, 28)
  empty.new:SetPoint("TOPRIGHT", empty.line, "BOTTOM", -4, -14)
  empty.new:SetScript("OnClick", function() GC.BuyLists.New() end)
  empty.import = Theme.Button(empty, "ghost", "plaque")
  empty.import:SetSize(96, 28)
  empty.import:SetPoint("TOPLEFT", empty.line, "BOTTOM", 4, -14)
  empty.import:SetScript("OnClick", function() GC.BuyLists.Import() end)
  empty.foot = Theme.Num(empty, 10)
  empty.foot:SetPoint("TOP", empty.line, "BOTTOM", 0, -14 - 28 - 12)
  empty.foot:SetJustifyH("CENTER")
  empty.foot:SetWordWrap(true)
  setColor(empty.foot, Theme.color.fgDim)
  empty:Hide()
  return empty
end

-- The first-time state's words, in the width the list has.
local function paintEmpty()
  local empty = band.empty
  if not empty then return end
  if current or GC.Buy._searching then
    empty:Hide()
    return
  end
  local width = math.max(160, math.min(380, (geometry and geometry.rowWidth or 380) - 40))
  empty.title:SetWidth(width)
  empty.line:SetWidth(width)
  empty.foot:SetWidth(width)
  empty.title:SetText(GC.Util.Upper(GC.L["No list yet"]))
  empty.line:SetText(GC.L["Make a list once, buy it here at or under your price."])
  empty.foot:SetText(GC.L["or plan a whole profession on goldcap.gg"])
  empty.new:SetLabel(GC.L["New list"])
  empty.import:SetLabel(GC.L["Import"])
  fitButton(empty.new, 96)
  fitButton(empty.import, 96)
  empty:Show()
end

-- A list with nothing left on it: over its BOUGHT lines, a gold tile with a check, EVERYTHING HERE IS
-- BOUGHT and what it came to. Scrolls with the list it heads (it sits in the list's own content).
local HERO_H = 118

local function createHero(parent)
  local hero = CreateFrame("Frame", nil, parent)
  hero:SetHeight(HERO_H)
  local tile = CreateFrame("Frame", nil, hero)
  tile:SetSize(48, 48)
  tile:SetPoint("TOP", hero, "TOP", 0, -12)
  local gc = Theme.color.gold
  Theme.ShapeTexture(tile, "BACKGROUND", "control", { gc[1], gc[2], gc[3], 0.10 }):SetAllPoints(tile)
  Theme.ShapeTexture(tile, "BORDER", "control", { gc[1], gc[2], gc[3], 0.35 }, true):SetAllPoints(tile)
  if Theme.Glow then Theme.Glow(tile, { gc[1], gc[2], gc[3], 0.14 }, 16) end
  local check = tile:CreateTexture(nil, "ARTWORK")
  check:SetSize(24, 24)
  check:SetPoint("CENTER", tile, "CENTER", 0, 0)
  if Theme.SetIcon then Theme.SetIcon(check, "check", Theme.color.goldHi or gc) end
  hero.title = (Theme.Heading or Theme.Label)(hero, 14)
  hero.title:SetPoint("TOP", tile, "BOTTOM", 0, -12)
  hero.title:SetJustifyH("CENTER")
  hero.title:SetWordWrap(true)
  setColor(hero.title, Theme.color.fg)
  hero.line = Theme.Num(hero, 10)
  hero.line:SetPoint("TOP", hero.title, "BOTTOM", 0, -5)
  hero.line:SetJustifyH("CENTER")
  hero.line:SetWordWrap(true)
  setColor(hero.line, Theme.color.fgDim)
  hero:Hide()
  return hero
end

-- Shown when every line of the list on screen is done and nothing narrows it. Returns the height it
-- takes at the top of the list (0 when hidden).
local function paintHero(entries)
  local hero = band.hero
  if not hero then return 0 end
  local all = current ~= nil and #entries > 0 and entries[1].kind == "section" and entries[1].key == "done"
    and (GC.Buy._filter or "all") == "all" and (GC.Buy._query or "") == ""
  if not all then
    hero:Hide()
    return 0
  end
  local width = math.max(160, (geometry and geometry.rowWidth or 400) - 40)
  hero.title:SetWidth(width)
  hero.line:SetWidth(width)
  hero.title:SetText(GC.Util.Upper(GC.L["Everything here is bought"]))
  local count, spent = 0, 0
  for _, line in ipairs(entries[1].lines) do
    count = count + 1
    spent = spent + (tonumber(line.spent) or 0)
  end
  hero.line:SetText(spent > 0 and (GC.L["bought %d for %s"]):format(count, formatAmount(spent)) or "")
  hero:ClearAllPoints()
  hero:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
  hero:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, 0)
  hero:Show()
  return HERO_H
end

-- A list's progress for the column: `done` of `total` of its own lines, or an alert group's hits.
local function listMeta(run)
  local meta = GC.Buy._listMeta[run.code]
  if meta then return meta end
  local obj = (current and current:Code() == run.code) and current or GC.BuyRun.New(run, LIST_DRIVER)
  if obj ~= current then obj:Refresh() end
  local done, total = GC.BuyView.Progress(obj:Lines())
  meta = { done = done, total = total, hits = run.k == "alert" and obj:Totals().topLines or nil }
  GC.Buy._listMeta[run.code] = meta
  return meta
end

-- The wide window's column: YOUR LISTS, "+ New" and "Import" under it, one entry per list (a
-- favourite's star and its name, wrapping; where it came from; N of M or N hits; a thin progress
-- bar), and where the lists come from under them. A right-click on a list is its menu
-- (UI/BuyLists.lua's FillActions, the same as the picker's for the list on screen).
local function createLists(parent)
  local frame = CreateFrame("Frame", nil, parent)
  frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  frame:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
  frame:SetWidth(BD.LISTS_W)
  frame:Hide()
  local caption = Theme.Num(frame, 9)
  caption:SetJustifyH("LEFT")
  caption:SetWordWrap(true)
  caption:SetWidth(BD.LISTS_W)
  caption:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -6)
  caption:SetText(GC.L["YOUR LISTS"])
  setColor(caption, Theme.color.fgDim)
  local new = Theme.Button(frame, "ghost", "plaque")
  new:SetSize(64, 22)
  new:SetLabel(GC.L["+ New"])
  new:SetScript("OnClick", function() GC.BuyLists.New() end)
  local import = Theme.Button(frame, "ghost", "plaque")
  import:SetSize(64, 22)
  import:SetLabel(GC.L["Import"])
  import:SetScript("OnClick", function() GC.BuyLists.Import() end)
  local footer = Theme.Num(frame, 9)
  footer:SetJustifyH("LEFT")
  footer:SetWordWrap(true)
  footer:SetWidth(BD.LISTS_W)
  footer:SetText(GC.L["Lists come from goldcap.gg through the companion, or make one here with + New."])
  setColor(footer, Theme.color.fgDim)
  return { frame = frame, caption = caption, new = new, import = import, footer = footer, entries = {} }
end

-- One pooled entry of the column, a glass card: the list's first item's icon, its name -- wrapping
-- beside the count rather than running under it -- where it came from under the name, the count on
-- the right, a bar along the foot. The list on screen wears the gold edge. A left click picks the
-- list, a right click opens its menu.
local function listEntry(lists, i)
  local entry = lists.entries[i]
  if entry then return entry end
  local button = Theme.Button(lists.frame, "ghost", "plaque")
  button:SetSize(BD.LISTS_W, 40)
  -- Not a purchase button: the right click is the list's menu (Theme.Button takes the left alone).
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:SetScript("OnClick", function(self, mouseButton)
    if not self.code then return end
    if mouseButton == "RightButton" then
      GC.BuyLists.OpenMenu(self, self.code)
      return
    end
    GC.Buy._ShowRun(self.code)
  end)
  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetSize(24, 24)
  icon:SetPoint("TOPLEFT", button, "TOPLEFT", 7, -7)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  icon:Hide()
  local meta = Theme.Num(button, 10, true)
  meta:SetJustifyH("RIGHT")
  meta:SetWordWrap(false)
  meta:SetPoint("TOPRIGHT", button, "TOPRIGHT", -8, -8)
  button.text:ClearAllPoints()
  button.text:SetJustifyH("LEFT")
  button.text:SetWordWrap(true)
  button.text:SetMaxLines(3)
  local origin = Theme.Num(button, 9)
  origin:SetJustifyH("LEFT")
  origin:SetWordWrap(true)
  origin:SetPoint("TOPLEFT", button.text, "BOTTOMLEFT", 0, -2)
  origin:SetPoint("RIGHT", button, "RIGHT", -8, 0)
  setColor(origin, Theme.color.fgDim)
  local bc = Theme.color.border
  local track = button:CreateTexture(nil, "OVERLAY")
  track:SetColorTexture(bc[1], bc[2], bc[3], bc[4] or 0.075)
  track:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 8, 3)
  track:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -8, 3)
  track:SetHeight(2)
  local fill = button:CreateTexture(nil, "OVERLAY", nil, 1)
  fill:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 8, 3)
  fill:SetHeight(2)
  fill:Hide()
  entry = { button = button, icon = icon, meta = meta, origin = origin, fill = fill }
  lists.entries[i] = entry
  return entry
end

-- "+ New" and "Import" side by side under the caption, each as wide as its label in the player's
-- language; one under the other when the two do not fit the column. Returns where the lists start.
local function layoutListButtons(lists, y)
  local new, import = lists.new, lists.import
  fitButton(new, 48)
  fitButton(import, 48)
  local nw, iw = new:GetWidth() or 0, import:GetWidth() or 0
  new:ClearAllPoints()
  import:ClearAllPoints()
  new:SetPoint("TOPLEFT", lists.frame, "TOPLEFT", 0, y)
  if nw + Theme.pad.s + iw <= BD.LISTS_W then
    import:SetPoint("TOPLEFT", new, "TOPRIGHT", Theme.pad.s, 0)
    return y - 22 - 8
  end
  import:SetPoint("TOPLEFT", new, "BOTTOMLEFT", 0, -4)
  return y - 22 - 4 - 22 - 8
end

local function paintLists()
  local lists = band.lists
  if not (lists and lists.frame:IsShown()) then return end
  local y = -6
  if lists.caption.GetStringHeight then y = y - math.ceil(lists.caption:GetStringHeight()) end
  y = layoutListButtons(lists, y - 6)
  local list = runList()
  local gc, gb = Theme.color.gold, Theme.color.border
  for i, run in ipairs(list) do
    local entry = listEntry(lists, i)
    local meta = listMeta(run)
    local button = entry.button
    local on = current ~= nil and current:Code() == run.code
    button.code = run.code
    button:SetVariant(on and "active" or "ghost")
    if button.SetRing then
      button:SetRing(on and { gc[1], gc[2], gc[3], 0.55 } or { gb[1], gb[2], gb[3], gb[4] or 0.075 })
    end
    button:SetLabel(GC.BuyLists.Title(run))
    -- SetLabel bounds the label at the card's right edge; it wraps short of the count instead.
    local first = type(run.lines) == "table" and run.lines[1] or nil
    local icon = nil
    if first and C_Item and C_Item.GetItemIconByID then
      local ok, texture = pcall(C_Item.GetItemIconByID, first.i)
      icon = ok and texture or nil
    end
    if icon then entry.icon:SetTexture(icon); entry.icon:Show() else entry.icon:Hide() end
    button.text:ClearAllPoints()
    button.text:SetPoint("TOPLEFT", button, "TOPLEFT", icon and 38 or 8, -7)
    button.text:SetPoint("RIGHT", entry.meta, "LEFT", -6, 0)
    entry.origin:SetText(GC.BuyLists.Origin(run))
    entry.meta:SetText(meta.hits and (GC.L["%d hits"]):format(meta.hits)
      or (GC.L["%d of %d"]):format(meta.done, meta.total))
    setColor(entry.meta, meta.hits and Theme.tier.SUSPECT or Theme.color.fgMuted)
    local share = meta.hits and 1 or (meta.total > 0 and meta.done / meta.total or 0)
    if share > 0 then
      local c = meta.hits and Theme.color.green or gc
      entry.fill:SetColorTexture(c[1], c[2], c[3], 0.9)
      entry.fill:SetWidth(math.max(1, (BD.LISTS_W - 16) * share))
      entry.fill:Show()
    else
      entry.fill:Hide()
    end
    local h = 40
    if button.text.GetStringHeight then
      h = math.max(40, math.ceil(button.text:GetStringHeight() + 2 + entry.origin:GetStringHeight() + 18))
    end
    button:SetHeight(h)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", lists.frame, "TOPLEFT", 0, y)
    button:Show()
    y = y - h - 6
  end
  for i = #list + 1, #lists.entries do lists.entries[i].button:Hide() end
  lists.footer:ClearAllPoints()
  lists.footer:SetPoint("TOPLEFT", lists.frame, "TOPLEFT", 0, y - 6)
end

-- The window's width decides the column: shown at BD.WIDE_MIN and wider, and the rest of the tab
-- -- band, tools, headings, rows, dock -- starts after it. Rows are as wide as what is left.
local function applyWidth(width)
  if not (width and width > 0) then return end
  local wide = width >= BD.WIDE_MIN
  GC.Buy._leftInset = wide and (BD.LISTS_W + Theme.pad.m) or 0
  geometry.rowWidth = width - GC.Buy._leftInset
  content:SetWidth(geometry.rowWidth)
  if band and band.lists then
    if wide then band.lists.frame:Show() else band.lists.frame:Hide() end
    band.bodyTop = nil -- the body re-anchors after the column on the next layoutBody
  end
end

-- The toolbar's geometry for what it now says: the picker card as wide as the list's name (from
-- BD.PICKER_MIN_W to BD.PICKER_MAX_W, never more than two fifths of the pane) and as tall as the
-- name and the done line wrapped in it, then the item box in the rest of the row
-- (UI/BuyAddBox.lua), as tall as what it says. The row is as tall as the taller of the two
-- (band.top), and the rest of the tab starts under it.
local function layoutBand()
  local picker = band.picker
  local inset = GC.Buy._leftInset or 0
  local width = math.max(0, (container and container:GetWidth() or 0) - inset)
  -- No list, no picker: the first-time state's box takes the whole row -- and none while the BUY
  -- search is up, whose results take the list's place (UI/BuySearch.lua).
  local shown = current ~= nil and not GC.Buy._searching
  local pickerW, pickerH = 0, 0
  if shown then
    pickerW = BD.PICKER_MIN_W
    local labelW = measured(picker.name)
    if labelW then pickerW = math.min(BD.PICKER_MAX_W, math.max(BD.PICKER_MIN_W, labelW + 42 + 24)) end
    if width > 0 then pickerW = math.min(pickerW, math.max(120, math.floor(width * 0.4))) end
    local textW = pickerW - 42 - 22
    picker:SetWidth(pickerW)
    picker.name:SetWidth(textW)
    band.done:SetWidth(textW)
    band.done:ClearAllPoints()
    band.done:SetPoint("TOPLEFT", picker.name, "BOTTOMLEFT", 0, -2)
    pickerH = BD.PICKER_H
    if picker.name.GetStringHeight then
      pickerH = math.max(BD.PICKER_H,
        math.ceil(6 + picker.name:GetStringHeight() + 2 + (band.done:GetStringHeight() or 0) + 9))
    end
    picker:SetHeight(pickerH)
    band.frame:SetSize(pickerW, pickerH)
    band.frame:ClearAllPoints()
    band.frame:SetPoint("TOPLEFT", container, "TOPLEFT", inset, 0)
    band.frame:Show()
    -- The bar: the share of the list that is done (paintBand), across the card.
    local share = band.share or 0
    if share > 0 then
      band.fill:SetWidth(math.max(1, (pickerW - 16) * share))
      band.fill:Show()
    else
      band.fill:Hide()
    end
  else
    band.frame:Hide()
  end
  local add, addH = band.add, 0
  if add then
    local left = inset + (shown and (pickerW + Theme.pad.s) or 0)
    add.frame:ClearAllPoints()
    add.frame:SetPoint("TOPLEFT", container, "TOPLEFT", left, 0)
    add.frame:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)
    -- The drop reaches no further than the dock's top: over BUY it would take the button's clicks.
    local dock = band.dock
    local room = (container and container.GetHeight and container:GetHeight() or 0)
      - ((dock and dock:IsShown()) and (dock.h or BD.DOCK_H) + Theme.pad.s or 0)
    addH = GC.BuyAddBox.Layout(add, math.max(0, width - (left - inset)), room > 0 and room or nil)
    -- With a list on screen the box's drop (its matches, its note) lies over the rows rather than
    -- pushing them down on every keystroke: the toolbar keeps the well's height alone.
    if current and add.wellH then addH = add.wellH end
  end
  band.top = math.max(addH, shown and (pickerH + Theme.pad.s) or 0)
  band.h = 0
end

-- The picker for the run on screen: its name, how much of it is done (and whose it is, and what
-- the site last changed), the bar of that; and the BUY rail badge's count of lines ready to buy.
local function paintBand()
  local ready = 0
  band.share = 0
  if current and not GC.Buy._searching then
    local shown = shownRunData()
    local sharedBy = (shown and type(shown.by) == "string" and shown.by ~= "") and shown.by or nil
    band.picker:SetLabel(runLabel(current) .. " ▼")
    band.picker.name:SetText(runLabel(current))
    band.picker:Show()
    local lines = current:Lines()
    local doneCount, totalCount = GC.BuyView.Progress(lines)
    -- An alert run is not a shopping list somebody wrote: it is what the group found, and every
    -- line of it is one hit -- the run's own lines, that is: a reagent the player split a hit
    -- into is part of that hit, not another one the group found.
    local doneText = (shown and shown.k == "alert")
      and (GC.L["alert group · %d hits"]):format(current:Totals().topLines)
      or (GC.L["%d of %d done"]):format(doneCount, totalCount)
    if sharedBy then doneText = ("%s · %s"):format(doneText, (GC.L["from %s"]):format(sharedBy)) end
    -- What the site last changed about the plan, for the day it is news.
    local notice = noticeText(current:Code())
    if notice then doneText = ("%s · %s"):format(doneText, notice) end
    band.done:SetText(doneText)
    for _, line in ipairs(lines) do
      if lineStatus(line) == "ready" then ready = ready + 1 end
    end
    if totalCount > 0 then band.share = doneCount / totalCount end
  else
    -- Nothing to name and nothing to count: a picker offering a run that does not exist is worse
    -- than no picker at all. While the BUY search is up the list is aside, and its count stays on
    -- the rail's badge.
    band.picker:Hide()
    band.done:SetText("")
    if GC.Buy._searching then ready = GC.Buy._readyCount or 0 end
  end
  GC.Buy._readyCount = ready
  if GC.Sniper and GC.Sniper.UpdateBuyTabLabel then GC.Sniper.UpdateBuyTabLabel() end
  -- The search and the filter, for a long list or while either is in use.
  local tools = band.tools
  local filter, query = GC.Buy._filter or "all", GC.Buy._query or ""
  local long = current ~= nil and #current:Lines() > BD.TOOLS_MIN_LINES
  if not GC.Buy._searching and (long or filter ~= "all" or query ~= "") then
    tools.filter:SetLabel(GC.L[FILTER_LABEL[filter] or "All"] .. " ▼")
    fitButton(tools.filter, 96)
    tools.frame:Show()
  else
    tools.frame:Hide()
  end
  layoutBand()
end

-- How many lines of the run on screen are ready to buy at or under their cap: the BUY rail
-- button's badge (UI/SniperFrame.lua's GC.Sniper.UpdateBuyTabLabel).
function GC.Buy.ReadyCount() return GC.Buy._readyCount or 0 end

-- Where the column headings and the list sit: under the band, above the dock. Re-anchored only
-- when that changes -- this runs on every render.
local function layoutBody()
  local header, scroll = band.header, band.scroll
  local dock = band.dock
  -- The dock stands a gap above the list's last card, as the cards stand apart.
  local bottom = (dock and dock:IsShown()) and ((dock.h or BD.DOCK_H) + Theme.pad.xs) or 0
  -- Top to bottom: the toolbar (band.top: the picker and the item box), the search and filter, the
  -- headings, the rows.
  local toolsTop = (band.top or 0) + (band.h or 0)
  local top = toolsTop
  local tools = band.tools and band.tools.frame
  if tools and tools:IsShown() then top = top + BD.TOOLS_H end
  local inset = GC.Buy._leftInset or 0
  -- The BUY search's results in place of the headings and the rows, between the item box and the
  -- dock (UI/BuySearch.lua); laid out on every render, as its rows change with every answer.
  local searching = GC.Buy._searching
  if searching then GC.BuySearch.Place(container, inset, band.top or 0, bottom) end
  local listed = current ~= nil
  if band.bodyBottom == bottom and band.bodyTop == top and band.bodyToolsTop == toolsTop
      and band.bodySearching == searching and band.bodyListed == listed then return end
  band.bodyBottom, band.bodyTop, band.bodyToolsTop, band.bodySearching = bottom, top, toolsTop, searching
  band.bodyListed = listed
  if searching then
    header:Hide()
    scroll:Hide()
  else
    -- No list, no headings over the first-time state.
    if listed then header:Show() else header:Hide() end
    scroll:Show()
  end
  if tools then
    tools:ClearAllPoints()
    tools:SetPoint("TOPLEFT", container, "TOPLEFT", inset, -toolsTop)
    tools:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, -toolsTop)
  end
  header:ClearAllPoints()
  header:SetPoint("TOPLEFT", container, "TOPLEFT", inset, -top)
  header:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, -top)
  scroll:ClearAllPoints()
  scroll:SetPoint("TOPLEFT", container, "TOPLEFT", inset, -(top + BD.HEADER_H + Theme.pad.xs))
  scroll:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, bottom)
  if dock then
    dock:ClearAllPoints()
    dock:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", inset, 0)
    dock:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", 0, 0)
  end
end

-- The top of the tab laid out again for the item box's new height -- a match list opening, a line
-- wrapping -- without painting the rows again: it changes on every keystroke in the box.
function GC.Buy._LayoutTop()
  if not (container and band and container:IsShown()) then return end
  layoutBand()
  layoutBody()
end

-- @localised-keys: literals in this table ARE GC.L keys, looked up in dockSubText. The table closes
-- with a `}` on its own line, where the contract spec's scanner stops.
local DOCK_SUB = {
  left = "still on the list: %d at a vendor · %d to craft",
  blizzard = "Blizzard's price: %s",
  blizzard_left = "Blizzard's price: %s · %d s left",
  partial = "%d of %d at or under your cap",
  under = "%s · %s under market",
  at_market = "%s · at market price",
  over = "the cheapest is %s, your cap is %s",
  over_nocheap = "nothing at or under your cap of %s",
  bought = "bought %d for %s",
  have = "already in your bags and bank",
  skipped = "skipped for this session, it stays on the list",
  vendor = "a vendor sells it for %s each",
  vendor_vs = "a vendor sells it for %s each · the auction house asks %s",
  vendor_only = "a vendor sells it",
  craft = "craft it for %s each",
  craft_vs = "craft it for %s each · %s here",
  craft_only = "craft it yourself",
  nocap = "no cap for this item. Right-click the line to set one",
}

-- Which arguments of each sub-line are money (formatted), in order; the rest are counts.
local DOCK_MONEY = { blizzard = { true }, blizzard_left = { true, false },
  under = { true, true }, at_market = { true }, over = { true, true }, over_nocheap = { true },
  bought = { false, true }, vendor = { true }, vendor_vs = { true, true }, craft = { true },
  craft_vs = { true, true }, total = { true }, estimate = { true } }

local function dockSubText(sub)
  if not sub then return "" end
  local money = DOCK_MONEY[sub.key] or {}
  local args = {}
  for i, value in ipairs(sub.args or {}) do
    args[i] = money[i] and formatAmount(value) or value
  end
  if sub.key == "over" then
    args[1], args[2] = GC.Buy._Apart(sub.args[1], sub.args[2]), GC.Buy._Apart(sub.args[2], sub.args[1])
  end
  if sub.key == "total" or sub.key == "error" then return args[1] end
  -- A gear line's lots by price: "9s · 4 lots   10s · 2 lots   19s · over your cap". The first price
  -- over the cap says it for the rest, which only pushed the line onto a second one.
  if sub.key == "lots" then
    local parts = {}
    for _, g in ipairs(sub.groups) do
      local price = formatAmount(g.buyout)
      parts[#parts + 1] = (g.over and (GC.L["%s · over your cap"]):format(price))
        or (g.count == 1 and (GC.L["%s · 1 lot"]):format(price))
        or (GC.L["%s · %d lots"]):format(price, g.count)
      if g.over then break end
    end
    return table.concat(parts, "   ")
  end
  if sub.key == "estimate" then return "~" .. args[1] end
  return (GC.L[DOCK_SUB[sub.key]]):format(unpack(args))
end

-- Paints the dock for the line it is on (GC.Buy._focus), or for the end of the run. The purchase
-- button's words are actionLabel's -- the same answer the Enter key and the attempt log read.
local function paintDock()
  local dock = band and band.dock
  if not dock then return end
  if not current then
    dock:Hide()
    return
  end
  dock:Show()
  local line = lineFor(GC.Buy._focus)
  local d
  if line then
    local attempt = GC.Buy._attempt
    local mine = (attempt and attempt.id == line.id) and attempt or nil
    local status = lineStatus(line)
    local read = readOf(line)
    d = { line = line, status = status,
      attempt = mine and { stage = mine.stage, qty = mine.qty, total = mine.total,
        serverTotal = mine.serverTotal, capped = mine.capped, secondsLeft = quoteSecondsLeft(mine),
        errorText = mine.errorText } or nil,
      quote = recentQuote(line), raiseTo = raiseOffered(line),
      cheapest = (read and read.ladder and read.ladder[1] and read.ladder[1].unit) or line.floor,
      craft = GC.BuyRun.CraftText(line) }
    -- A gear line: its lots by price, from its own read, or the last one still worth drawing.
    local lots, own = lotsOf(line)
    if lots then
      d.lots = { groups = GC.BuyLots.Groups(lots, line.cap, line.minIlvl, nil, line.version),
        why = own and own.lotWhy or nil }
    end
  else
    local t = current:Totals()
    local skipped = 0
    for _, l in ipairs(current:Lines()) do
      if not l.done and isSkipped(l) then skipped = skipped + 1 end
    end
    d = { vendorLeft = t.atVendor or 0, craftLeft = t.toCraft or 0, skippedLeft = skipped }
  end
  local v = GC.BuyDock.View(d)
  dock.lineItemID = line and line.id or nil
  dock.iconEdge:Hide()
  if line then
    local name = lineName(line)
    local named = (Theme.WithQuality and Theme.WithQuality(name, line.itemID, 12)) or name
    local count = offered(line) > 0 and offered(line) or line.need
    dock.title:SetText(("%s %s"):format(named, GC.Util.Colored(Theme.color.fgDim, ("×%d"):format(count))))
    local icon = nil
    if C_Item and C_Item.GetItemIconByID then
      local ok, texture = pcall(C_Item.GetItemIconByID, line.itemID)
      icon = ok and texture or nil
    end
    if icon then
      dock.icon:SetTexture(icon)
      dock.icon:Show()
      local q = Theme.QualityColor and Theme.QualityColor(line.itemID)
      local edge = q and { q.r, q.g, q.b, 0.9 } or Theme.color.border
      dock.iconEdge:SetColorTexture(edge[1], edge[2], edge[3], edge[4] or 1)
      dock.iconEdge:Show()
    else
      dock.icon:Hide()
    end
  else
    dock.title:SetText(v.title == "rest_skipped" and GC.L["The rest is skipped for now"]
      or GC.L["Everything here is bought"])
    dock.icon:Hide()
  end
  dock.sub:SetText(dockSubText(v.sub))
  setColor(dock.sub, (v.mode == "over" and Theme.tier.SUSPECT) or (v.mode == "confirm" and Theme.color.goldHi)
    or (v.mode == "done" and Theme.color.green) or Theme.color.fgDim)
  -- One control, several looks, never two overlaid buttons: SetVariant runs BEFORE Enable/Disable
  -- (it repaints the text in the variant's own colours and would undo the dimmed look), and a
  -- disabled look is Enable() then Disable() -- OnDisable fires on a state CHANGE only.
  if v.primary == "purchase" then
    local label, clickable, variant = actionLabel(line)
    dock.buy:SetVariant(variant or "primary")
    dock.buy:SetLabel(label)
    dock.buy:Enable()
    if not clickable then dock.buy:Disable() end
    dock.buy:Show()
  elseif v.primary == "raise" then
    dock.buy:SetVariant("active")
    dock.buy:SetLabel((line.cap and GC.L["RAISE CAP TO %s"] or GC.L["SET CAP TO %s"])
      :format(GC.Buy._Apart(v.raiseTo, line.cap)))
    dock.buy:Enable()
    dock.buy:Show()
  else
    dock.buy:Hide()
  end
  -- Skip leaves a line on its list; a result opened from the BUY search is on none.
  if v.secondary == "skip" and GC.Buy._SearchRun() then v.secondary = nil end
  if v.secondary then
    dock.second:SetLabel(v.secondary == "cancel" and GC.L["Cancel"] or GC.L["Skip"])
    dock.second:Enable()
    dock.second:Show()
  else
    dock.second:Hide()
  end
  -- YOUR CAP and COST, for a line bought here, where the dock has the room: the cap in gold (or
  -- "no cap" in amber), what the press spends (the server's own figure at CONFIRM, in gold).
  local width = geometry and geometry.rowWidth or 0
  local priced = line ~= nil and not (line.vendor or line.kind == "craft" or line.done)
  if priced and width >= BD.DOCK_CAP_MIN then
    -- One-line strings come back from a hidden tab undrawn unless cleared first (docs/addon/AGENTS.md,
    -- "Text"): each is emptied before it is set.
    dock.capHead:SetText("")
    dock.capHead:SetText(GC.Util.Upper(GC.L["Your cap"]))
    dock.cap.value:SetText("")
    dock.cap.value:SetText(line.cap and GC.Buy._Apart(line.cap, GC.Buy._SeenUnit(line)) or GC.L["no cap"])
    setColor(dock.cap.value, line.cap and Theme.color.fg or Theme.tier.SUSPECT)
    dock.cap:Show()
    dock.capHead:Show()
  else
    dock.cap:Hide()
    dock.capHead:Hide()
  end
  local attempt = GC.Buy._attempt
  local confirming = line ~= nil and attempt ~= nil and attempt.id == line.id and attempt.stage == "confirm"
  local spend
  if priced and width >= BD.DOCK_WIDE and v.mode ~= "over" then
    local quotedTotal = attempt and attempt.id == line.id and not attempt.lots
      and (attempt.stage == "quoted" or inFlight(attempt)) and (attempt.serverTotal or attempt.total) or nil
    local total, estimated = GC.BuyView.CostOf(line,
      (quotedTotal and quotedTotal > 0) and { qty = offered(line), total = quotedTotal } or recentQuote(line),
      GC.Buy._SeenUnit(line))
    if total then spend = (estimated and "~" or "") .. formatAmount(total) end
    setColor(dock.cost, confirming and Theme.color.goldHi or (estimated and Theme.color.fgDim or Theme.color.fg))
  end
  if spend then
    dock.costHead:SetText("")
    dock.costHead:SetText(GC.L["COST"])
    dock.cost:SetText("")
    dock.cost:SetText(spend)
    dock.cost:Show()
    dock.costHead:Show()
  else
    dock.cost:Hide()
    dock.costHead:Hide()
  end
  -- CONFIRM: a gold dock, and its last seconds running out along the foot.
  local gb, gc = Theme.color.border, Theme.color.gold
  if confirming then
    dock.wash:Show()
    dock.ring:SetVertexColor(gc[1], gc[2], gc[3], 0.55)
  else
    dock.wash:Hide()
    dock.ring:SetVertexColor(gb[1], gb[2], gb[3], gb[4] or 0.075)
  end
  local left = confirming and quoteSecondsLeft(attempt) or nil
  if left and width > 16 then
    dock.countdown:SetWidth(math.max(1, (width - 16) * left / BD.COUNTDOWN_SECONDS))
    dock.countdown:Show()
  else
    dock.countdown:Hide()
  end
  layoutDock(dock)
end

local function updateContentWidth()
  if not container or not content then return end
  applyWidth(container:GetWidth())
end

local function renderRows()
  if not content then return end
  -- The BUY search's results stand in for the list (UI/BuySearch.lua): no list rows meanwhile, and
  -- the dock holds the result opened from them, if any.
  GC.Buy._searching = (GC.BuySearch and GC.BuySearch.Shown()) or nil
  -- The dock is on a line whenever there is one to buy: the one the player picked (a purchase
  -- moves it on by itself, settlePurchase), or -- when nothing is picked, or the picked line has
  -- gone from the run -- the first still worth buying. Never moved while a purchase is in the
  -- client's hands: CONFIRM belongs to that line.
  if current and not inFlight(GC.Buy._attempt) then
    local at = lineFor(GC.Buy._focus)
    if not at then
      GC.Buy._focus = nextOpenAfter(nil)
    elseif at.vendor and GC.Buy._picked ~= at.id then
      -- Sent to a vendor under the dock, by whatever said so: on to a line that may have something.
      local onward = lineFor(nextOpenAfter(at.id))
      if onward and not GC.Buy._NoneUp(onward) then GC.Buy._focus = onward.id end
    end
  end
  local entries = GC.Buy._searching and {} or buildEntries()
  -- A filter or search that hides the dock's line moves the dock to the first visible line it can
  -- buy (or, with none, the first visible line, which the dock explains) -- never while a purchase
  -- is in the client's hands, whose CONFIRM belongs to its own line.
  local narrowed = (GC.Buy._filter or "all") ~= "all" or (GC.Buy._query or "") ~= ""
  if current and narrowed and not inFlight(GC.Buy._attempt) then
    local visible, firstBuyable, firstShown = {}, nil, nil
    for _, e in ipairs(entries) do
      if e.line then
        visible[e.line.id] = true
        firstShown = firstShown or e.line.id
        if not firstBuyable and buyable(e.line) then firstBuyable = e.line.id end
      end
    end
    if firstShown and not visible[GC.Buy._focus or -1] then GC.Buy._focus = firstBuyable or firstShown end
  end

  if band.add then GC.BuyAddBox.Paint(band.add) end
  paintBand()

  for i = #rows + 1, #entries do rows[i] = createRow(content) end
  -- Painted first, measured second, laid out last: a column is as wide as the widest thing this
  -- render puts in it, and a row as tall as its wrapped name.
  for i, entry in ipairs(entries) do paintRow(rows[i], entry, i) end
  fitColumns(#entries)
  local y = paintHero(entries)
  for i, entry in ipairs(entries) do
    local row = rows[i]
    layoutRow(row)
    local h = heightFor(entry.kind, row)
    row:SetHeight(h)
    -- TOPLEFT + TOPRIGHT so a row's width tracks content's, which updateContentWidth keeps
    -- current with the real window/dock width.
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
    row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, -y)
    row:Show()
    y = y + h
  end
  for i = #entries + 1, #rows do rows[i]:Hide() end
  content:SetHeight(math.max(1, y))
  paintEmpty()
  paintDock()
  layoutBody()
  paintLists()
  if GC.BuySearch then GC.BuySearch.Paint() end
end

-- Builds the tab's container, hidden, filling the same region Deals' scroll occupies --
-- geometry passed through from createFrame, never re-declared, exactly like GC.Sold.Attach.
function GC.Buy.Attach(f, geo)
  Theme = GC.Theme
  geometry = geo
  container = CreateFrame("Frame", nil, f)
  container:SetPoint("TOPLEFT", f, "TOPLEFT", geo.panelLeft, geo.top)
  container:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -geo.panelRightInset, geo.bottom)
  container:Hide()

  band = createBand(container)

  band.header = createHeaderRow(container)
  band.dock = createDock(container)
  band.lists = createLists(container)
  -- The item box over everything else on the right (UI/BuyAddBox.lua): layoutBand places it.
  band.add = GC.BuyAddBox and GC.BuyAddBox.Create(container) or nil

  local scroll = CreateFrame("ScrollFrame", nil, container, "UIPanelScrollFrameTemplate")
  if Theme.QuietScrollBar then Theme.QuietScrollBar(scroll) end -- no Blizzard arrows beside a kit panel
  band.scroll = scroll
  layoutBody()
  content = CreateFrame("Frame", nil, scroll)
  content:SetSize(geo.rowWidth, geo.rowHeight)
  scroll:SetScrollChild(content)
  band.empty = createEmpty(container, scroll)
  band.hero = createHero(content)
  -- OnSizeChanged is the live path (the resize grip, or the AH tab reparenting the window into
  -- a different-width dock); Show() below is the catch-up path for a frame that was hidden
  -- while that happened, since a hidden frame does not reliably fire OnSizeChanged.
  container:HookScript("OnSizeChanged", function(_, width)
    if not width or width <= 0 then return end
    applyWidth(width)
    -- Lay the rows out again for the new width -- their names wrap to it -- without asking the
    -- client about the run again: a drag fires this many times a second.
    if container:IsShown() and band then renderRows() end
  end)

  -- Enter buys the focused line. A key press is a hardware event, so it may reach the protected
  -- purchase call exactly as the click does -- it goes through the same planBuyClick either way.
  --
  -- Propagation is decided PER KEYSTROKE, never set once (UI/SettingsFrame.lua's OnKeyDown says
  -- why): EnableKeyboard(true) delivers EVERY key here, and a frame that swallowed them all
  -- would eat movement, action bars and Enter-to-chat for as long as this tab is up. Only Enter,
  -- and only while the cursor is actually over this window, is taken; everything else is put
  -- straight back. Each widget call is guarded so the headless specs can run without them.
  if container.EnableKeyboard then container:EnableKeyboard(true) end
  container:SetScript("OnKeyDown", onBuyKey)
  -- The one keystroke that leaves propagation off is an Enter that bought a line. Re-armed on
  -- its release, so combat beginning right after that press cannot leave this container eating
  -- movement, action bars and chat for the rest of the fight (OnKeyDown stands down in combat).
  container:SetScript("OnKeyUp", function(self)
    if InCombatLockdown and InCombatLockdown() then return end
    if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
  end)

  -- The cap box (UI/BuyCapEditor.lua) floats over the list on UIParent; it goes with the tab,
  -- whether the tab is switched away or the window holding it closes.
  container:HookScript("OnHide", function()
    if GC.BuyCapEditor and GC.BuyCapEditor.Close then GC.BuyCapEditor.Close() end
  end)

  GC.Buy._WatchSearches()

  -- The one seam specs use instead of debug.getupvalue.
  GC.Buy._view = { container = container, rows = rows, band = band, dock = band.dock, lists = band.lists,
    add = band.add, empty = band.empty }
end

function GC.Buy.Show()
  if not container then return end
  container:Show()
  -- The dock's line is asked for its price again on the next tick: whatever it knew is from
  -- before the tab was put away -- and the list column's progress is worked out afresh.
  GC.Buy._quotedFocus = nil
  GC.Buy._listMeta = {}
  restampHeadings() -- see its comment: a heading can come back from a hide undrawn
  if GC.BuySearch then GC.BuySearch.Restamp() end
  -- The bags move while this tab is hidden; a Show that trusted the last scan would open on
  -- counts from whenever the player last looked.
  scanBags()
  -- SelectRun already refreshes what it builds, so only a run ensureRun left alone needs one. The
  -- list the BUY search put aside stays aside, and the result it opened stays on screen.
  local rebuilt = (not GC.Buy._aside) and ensureRun()
  if current and not rebuilt then current:Refresh() end
  updateContentWidth()
  renderRows()
  -- Ask for prices the moment the tab is up, rather than waiting for the ticker's next second:
  -- the board draws em dashes until an answer lands, and a second of them is a second of a
  -- shopping list that looks like it does not know anything. The dock's line right behind it.
  GC.Buy.TrySendRefresh()
  GC.Buy._AskFocus()
end

function GC.Buy.Hide()
  if container then container:Hide() end
end

function GC.Buy.RefreshIfShown()
  if container and container:IsShown() and rows and band then
    if current then current:Refresh() end
    rejudgeQuote()
    renderRows()
  end
end

--- GET_ITEM_INFO_RECEIVED (Core/Init.lua): an item a row showed by its id, or a version of an item
--- a row showed by the item's name (GC.Buy._versionsDue, WoW: Forever), has its name now. One
--- repaint a moment after the first such answer, not one per item; an answer for an item no row
--- is waiting on, or a "no such item", repaints nothing. An item this session had already named
--- being fetched again for no version is noted for `/gc buywait` -- the client had let it go.
function GC.Buy.OnItemInfo(itemID, success)
  local due = GC.Buy._versionsDue[itemID] == true
  GC.Buy._versionsDue[itemID] = nil
  local known = itemNames[itemID]
  if known ~= true and not due then
    if type(known) == "string" and GC.BuyWaitDiag then
      GC.BuyWaitDiag.Note("name", "fetched again", tostring(itemID))
    end
    return
  end
  if success == false then
    if known == true then itemNames[itemID] = false end
    return
  end
  if known == true then itemNames[itemID] = nil end
  local timer = _G.C_Timer
  if GC.Buy._namesDue or not (timer and timer.After) then return end
  GC.Buy._namesDue = true
  timer.After(0.2, function()
    GC.Buy._namesDue = nil
    GC.Buy.RefreshIfShown()
  end)
end

-- ---------------------------------------------------------------------------
-- NOW: the floors, refreshed through the addon's one search slot
-- ---------------------------------------------------------------------------

-- Whether an item is something a keys batch can usefully price. C_AuctionHouse.SearchForItemKeys
-- answers with one aggregate row per item key, which is the whole truth for a commodity and
-- only the cheapest variant for anything carrying bonus ids -- so a gear line's "floor" would
-- be a price for some other item's stats. A run is reagents in practice, but a pasted GCR1
-- string can hold anything. Unknown counts as askable: the client answers nil for an item key
-- it has not cached yet, and refusing those would leave a fresh session's whole run unpriced.
-- Declared at the top of the quote path (see there), which asks the same question of a line
-- whose own search came back with no commodity book at all.
askableItem = function(itemID)
  if seenAsItem[itemID] then return false end
  if not (C_AuctionHouse and C_AuctionHouse.GetItemKeyInfo and C_AuctionHouse.MakeItemKey) then
    return true
  end
  local ok, info = pcall(function()
    return C_AuctionHouse.GetItemKeyInfo(C_AuctionHouse.MakeItemKey(itemID))
  end)
  if not ok or type(info) ~= "table" or info.isCommodity == nil then return true end
  return info.isCommodity == true
end

-- Whether the auction house is open and the line is an item sold one by one whose lots this session has
-- not read: a sweep never prices one, so where it is cheaper is not known yet.
function GC.Buy._LotsUnread(line)
  if askableItem(line.itemID) or not (GC.Sniper and GC.Sniper.IsAHOpen and GC.Sniper.IsAHOpen()) then return false end
  local seen = quotes[line.id]
  return not (seen and seen.session == sessionToken)
end

-- Whether a line has a reason to be priced: open (something left to buy), and not a vendor line with
-- no price to weigh against the auction house's. One with a price is asked about like any other: the
-- answer is what brings it back when the auction house is cheaper.
local function priceable(line)
  return line.kind ~= "craft" and not line.done and (not line.vendor or line.vendorUnit ~= nil)
end

-- The ids this run still has a reason to price. Deduplicated --
-- a run may name the same reagent twice -- because a duplicate key spends a slot in a batch
-- that is capped.
local function refreshTargets()
  if not current then return nil end
  local ids, seen = {}, {}
  for _, line in ipairs(current:Lines()) do
    if priceable(line) and not seen[line.itemID] and askableItem(line.itemID) then
      seen[line.itemID] = true
      ids[#ids + 1] = line.itemID
      if #ids >= BD.MAX_KEYS then break end
    end
  end
  return ids
end

-- Cheap "is there anything to even ask about" check for the arbiter's HasPending() below --
-- true only when a line still wants buying, deliberately WITHOUT askableItem's
-- GetItemKeyInfo/MakeItemKey calls: those stay inside refreshTargets/NextBatch, which the
-- arbiter only runs once every other gate has already cleared and it has taken the throttle
-- claim. The stub this replaced always answered true, so an all-done run (nothing open, not
-- vendor) still took the shared throttle claim for a batch that would come back empty --
-- spending a consumer's slot in GC.Util's per-name pacing for nothing.
local function hasPendingLine()
  if not current then return false end
  for _, line in ipairs(current:Lines()) do
    if priceable(line) then return true end
  end
  return false
end

-- Whether a quote this tab asked for is still waiting for its answer (quotePending). Final review
-- m9: UI/SniperFrame.lua's _TrySendKeysBatchFor asks it before any keys batch goes -- a hover quote
-- left on the wire by a switch to Deals is one a cap batch sent on top would take the answer of.
function GC.Buy.QuotePending()
  return quotePending(GC.Buy._attempt) or lookPending()
end

-- BUY 2.0 week 2: whether a gear line's read holds the auction house's search, from the moment its
-- first search goes until the lot is bought, given up or stale. PlaceBid buys only while the lot's
-- own buy search is the current one, so nothing of ours searches meanwhile: GC.Sniper's quiet zone
-- (IsPurchaseQuiet) asks this, and with it the drills, the verify walk, the watch loop, the keys
-- batches, the book pass and the Sell tab's walk all wait. Bounded by BD.QUOTE_SECONDS, and a bid
-- by its watchdog.
function GC.Buy.HoldsSearch()
  local attempt = GC.Buy._attempt
  if not (attempt and attempt.lots) then return false end
  if attempt.stage == "bidding" then return true end
  if attempt.stage == "quoting" then return quotePending(attempt) end
  return attempt.lot ~= nil and quoteFresh(attempt)
end

-- Every search anybody sends -- ours, Blizzard's own pane, another addon -- counted by post-hooks,
-- which observe a call and cannot change it. A gear line's armed read remembers the count its own
-- search left (sendArm), and a press bids only while nothing has searched since (quoteFresh). The
-- calls that refresh or page a result, query owned auctions or bids, or ask for the full dump are
-- counted too: whether they move the current search was not measured, and the worst a count too
-- many costs is one read more before the bid. Each is hooked only where the client has it (all of
-- them exist in both games, wowsrc.py 2026-10-01).
function GC.Buy._WatchSearches()
  if GC.Buy._watching or not (hooksecurefunc and C_AuctionHouse) then return end
  GC.Buy._watching = true
  local function note() GC.Buy._searchSeq = (GC.Buy._searchSeq or 0) + 1 end
  -- The three that start a new answer in the browse list, counted apart: the BUY search pages its
  -- answer only while nobody has sent one of them since (UI/BuySearch.lua).
  local function browsed()
    note()
    GC.Buy._browseSeq = (GC.Buy._browseSeq or 0) + 1
  end
  for _, name in ipairs({ "SendSearchQuery", "SendSellSearchQuery", "SendBrowseQuery",
      "SearchForItemKeys", "SearchForFavorites", "RefreshItemSearchResults",
      "RefreshCommoditySearchResults", "RequestMoreItemSearchResults",
      "RequestMoreCommoditySearchResults", "RequestMoreBrowseResults", "QueryOwnedAuctions",
      "QueryBids", "ReplicateItems" }) do
    local browse = name == "SendBrowseQuery" or name == "SearchForItemKeys" or name == "SearchForFavorites"
    if type(C_AuctionHouse[name]) == "function" then hooksecurefunc(C_AuctionHouse, name, browse and browsed or note) end
  end
end

-- AUCTION_HOUSE_PURCHASE_COMPLETED(auctionID): the one purchase event that names what it answers.
-- The client then refreshes the armed key's lots by itself, one fewer, with no new query; the line
-- is read again from that refresh (OnItemResults) while the dock stays on it, and nothing is sent.
function GC.Buy.OnPurchaseCompleted(auctionID)
  local attempt = GC.Buy._attempt
  if attempt and attempt.stage == "bidding" and attempt.auctionID == auctionID then
    GC.Buy._attempt = nil
    local seen = quotes[attempt.id]
    if seen and seen.lots then seen.lots = GC.BuyLots.Without(seen.lots, auctionID) end
    settlePurchase(attempt.itemID, 1, attempt.total, attempt.runCode, attempt.itemKey, attempt.id)
    local line = lineFor(attempt.id)
    -- One lot per press: the dock stays on a gear line until the line is bought.
    if line and buyable(line) then
      GC.Buy._focus = line.id
      attemptSeq = attemptSeq + 1
      GC.Buy._attempt = { id = line.id, itemID = line.itemID, stage = "quoting", token = attemptSeq, askedAt = time(),
        runCode = attempt.runCode, lots = true, phase = "arm", key = attempt.key, armSeq = attempt.armSeq,
        lotList = attempt.lotList, named = attempt.named, afterBuy = true }
      GC.Buy._quotedFocus = line.id
      -- The dock shows the line it stays on, and Enter acts on it.
      GC.Buy.RefreshIfShown()
      if attempt.refreshed then GC.Buy.OnItemResults(attempt.key) end
    else
      GC.Buy._AskFocus()
    end
    return true
  end
  local record = GC.Buy._bidStranded[auctionID]
  if record and (time() - (record.at or 0)) <= BD.STRANDED_SECONDS then
    GC.Buy._bidStranded[auctionID] = nil
    if attempt and attempt.stage == "unknown" and attempt.auctionID == auctionID then GC.Buy._attempt = nil end
    settlePurchase(record.itemID, 1, record.total, record.runCode, record.itemKey, record.id)
    return true
  end
  return false
end

-- AUCTION_HOUSE_SHOW_ERROR while a bid of this tab is out. An error only a bid can raise
-- (GC.Sell._ErrorKind "bid") is this bid's answer: no gold moved, and the next press reads the lots
-- again. An error only a post can raise is the Sell tab's. Any other names no request and may be
-- another sender's, so the bid is kept as one with no answer (strandBid): its late completion is
-- still booked, and the line is not bought past its need meanwhile. The dock says the error in the
-- client's own words either way.
function GC.Buy.OnAuctionHouseError(code)
  local attempt = GC.Buy._attempt
  if not (attempt and attempt.stage == "bidding") then return false end
  local kind = GC.Sell and GC.Sell._ErrorKind and GC.Sell._ErrorKind(code) or "shared"
  if kind == "post" then return false end
  local line = lineFor(attempt.id)
  attempt.errorText = GC.Util and GC.Util.AuctionHouseErrorText and GC.Util.AuctionHouseErrorText(code) or nil
  if kind == "bid" then
    if GC.PurchaseSlot then GC.PurchaseSlot.Release("buy") end
    attempt.stage = "failed"
  else
    strandBid(attempt, line)
  end
  logAttempt(line, attempt.errorText or GC.L["purchase failed. Try again"])
  GC.Buy.RefreshIfShown()
  return true
end

-- Read-only, for Core/PurchaseCapture.lua's PlaceBid hook: this tab's own bid, or one it gave up on
-- that may still answer, is filed here once (settlePurchase), never a second time by the capture.
function GC.Buy.OwnsAuctionPurchase(auctionID)
  local attempt = GC.Buy._attempt
  if attempt and attempt.stage == "bidding" and attempt.auctionID == auctionID then return true end
  local record = GC.Buy._bidStranded[auctionID]
  return (record ~= nil and (time() - (record.at or 0)) <= BD.STRANDED_SECONDS) or false
end

-- Whether a bid of this tab is waiting for its answer: the Deals window does not bid over it.
function GC.Buy.BidOut()
  local attempt = GC.Buy._attempt
  return (attempt ~= nil and attempt.stage == "bidding") or false
end

-- Asks UI/SniperFrame.lua's arbiter for the one outstanding keys batch this addon allows, on
-- this tab's behalf. Every addon-wide rule (no second batch, not across a book pass's browse
-- buffer, not while the player is on Blizzard's own panes, and the throttle claim) lives
-- there; what belongs here is only what BUY alone knows -- the tab is on screen, a run is
-- shown, and the last answer is old enough to be worth replacing. Returns whether a batch went.
function GC.Buy.TrySendRefresh(playerBusy)
  if not (container and container:IsShown() and current) then return false end
  if not (GC.Sniper and GC.Sniper._TrySendKeysBatchFor and GC.Sniper.CurrentView
      and GC.Sniper.IsAHOpen) then return false end
  -- No auction house session, no question to ask. This window outlives the auction house --
  -- it can be re-shown with /goldcap with yesterday's board still in it -- so a rail click to
  -- BUY lands here with nothing to query against, and a SearchForItemKeys nobody will ever
  -- answer would hold the addon-wide keys interlock shut for the full thirty-second timeout.
  -- Same gate, same reason, as canDrillNow's first line in UI/SniperFrame.lua.
  if not GC.Sniper.IsAHOpen() then return false end
  -- Not while the BUY search is up: the list is not on screen, and a batch answers into the browse
  -- list the search's results and their next page are read from (UI/BuySearch.lua).
  if GC.BuySearch and GC.BuySearch.Shown() then return false end
  if (time() - lastRefreshAt) < BD.REFRESH_SECONDS then return false end
  -- Not over a hover quote still waiting for its answer: a batch sent on top of it would take
  -- that answer (the same collision quote() waits out in the other direction).
  if quotePending(GC.Buy._attempt) or lookPending() then return false end
  -- refreshTargets is handed to the arbiter rather than called here: it walks the whole run
  -- asking the client about every line's item key, and this function runs once a second off
  -- the auction house ticker. Inside NextBatch it runs only on the tick that has already
  -- cleared every gate and taken the throttle claim -- at most once per batch actually sent.
  -- An empty answer is the arbiter's to handle, and it does (it sends nothing).
  return GC.Sniper._TrySendKeysBatchFor({
    HasPending = hasPendingLine,
    NextBatch = refreshTargets,
  }, "buy", function() return GC.Sniper.CurrentView() == "buy" end, playerBusy) and true or false
end

-- A quote held back for an unanswered keys batch or a look (see quote) is asked for once they are
-- gone, and only for the line that still has the focus -- the player has moved on otherwise. One
-- held back for the item's details asks for them again, and goes the moment they are in.
function GC.Buy._ReleaseOwed()
  local owed = GC.Buy._quoteOwed
  -- And not before the throttle lets the ask go: released into a throttle that is not ready, the
  -- quote returns unsent and owes nothing, and the line waits for a press (often on the details'
  -- own event, which comes whenever it comes).
  if not owed or (GC.Sniper and GC.Sniper._KeysOutstanding and GC.Sniper._KeysOutstanding())
      or lookPending() or not throttleReady() then
    return
  end
  waitNote("quote", "released", ("item=%s"):format(owed))
  local byClick = GC.Buy._owedByClick == owed
  GC.Buy._quoteOwed, GC.Buy._owedByClick = nil, nil
  local line = lineFor(owed)
  if line and GC.Buy._focus == owed and container and container:IsShown() then quote(line, byClick) end
  -- The waiting look goes with the debt, whether or not the ask above went out.
  GC.Buy.RefreshIfShown()
end

-- ITEM_KEY_ITEM_INFO_RECEIVED, routed by Core/Init.lua: the client holds an item's details now. A
-- quote or an armed read held back for them goes at once, before the client lets them go again.
function GC.Buy.OnItemKeyInfo(itemID)
  if not itemID then return end
  local attempt = GC.Buy._attempt
  if attempt and attempt.itemID == itemID and attempt.armDue then sendArm(attempt) end
  local owed = lineFor(GC.Buy._quoteOwed)
  if owed and owed.itemID == itemID then GC.Buy._ReleaseOwed() end
end

-- The once-a-second nudge from UI/SniperFrame.lua's auction-house ticker. A ready tick is not
-- enough on its own: Auto is paused for as long as this tab is up, so on a quiet client
-- nothing else sends anything and no readiness event ever fires.
function GC.Buy.Tick()
  local arming = GC.Buy._attempt
  GC.Buy._StepRead()
  if GC.BuyWaitDiag and GC.BuyWaitDiag.On() then
    if arming and arming.stage == "quoting" and not quotePending(arming) and not arming.timedOutNoted then
      arming.timedOutNoted = true
      waitNote("quote", "timed out", ("item=%s after %ds"):format(arming.itemID, time() - (arming.askedAt or 0)))
    end
    local look = GC.Buy._look
    if look and not lookPending() and not look.timedOutNoted then
      look.timedOutNoted = true
      waitNote("look", "timed out", ("item=%s"):format(look.itemID))
    end
  end
  -- The BUY search's request: sent once nothing stands in its way, given up once it waited too long.
  if GC.BuySearch then GC.BuySearch.Tick() end
  -- A quote held back (see quote): asked for again once nothing holds it, ahead of the refresh,
  -- which would otherwise take the moment with a batch of its own.
  GC.Buy._ReleaseOwed()
  GC.Buy._AskFocus()
  GC.Buy.TrySendRefresh()
end

-- What a gear line's read has waiting: its armed search the throttle held back (sendArm), first,
-- ahead of anything that would search over it; then a browse by the item's name (_StepByName).
function GC.Buy._StepRead()
  local attempt = GC.Buy._attempt
  if attempt and attempt.armDue then sendArm(attempt) end
  if attempt and attempt.byName then GC.Buy._StepByName(attempt) end
end

-- The auction house takes a message again (GC.Sniper.OnThrottleReady, with this tab on screen): the
-- dock's line goes on at once. On the tick alone, every step of a read waited out the rest of its
-- second, two or three steps a piece of gear.
function GC.Buy.OnThrottleReady()
  if not (container and container:IsShown()) then return end
  GC.Buy._StepRead()
  GC.Buy._ReleaseOwed()
  GC.Buy._AskFocus()
end

-- A list the player picked or changed, on screen with its first price already asked for.
function GC.Buy._ShowRun(code)
  GC.Buy.SelectRun(code)
  GC.Buy.RefreshIfShown()
  GC.Buy._AskFocus()
end

-- The dock's line is asked for its price once each time the dock moves onto it (a pick, a purchase
-- moving it on, the first line of a run), so its first press can buy: two presses a line, as
-- Blizzard's own buy page. Marked done only once the ask is on the wire or owed. Called wherever the
-- player moves the dock, not on the tick alone: a list picked showed "BUY 1" for half a second or more
-- before it asked (owner's recording, 22.12).
function GC.Buy._AskFocus()
  local focus = GC.Buy._focus
  if focus and focus ~= GC.Buy._quotedFocus and container and container:IsShown() then
    local line = lineFor(focus)
    if line and buyable(line) and not inFlight(GC.Buy._attempt) then quote(line) end
    local attempt = GC.Buy._attempt
    if (attempt and attempt.id == focus) or GC.Buy._quoteOwed == focus then
      GC.Buy._quotedFocus = focus
    end
  end
end

-- The batch's answer, routed here by GC.Sniper._FoldKeysBatch because this tab is what asked.
-- Browse rows are one aggregate per item key: `minPrice` is the cheapest unit on the realm,
-- which is exactly what NOW claims to be. An item the answer does not mention keeps the floor
-- it had -- unlike the Items board, silence here is not news (a run line the auction house has
-- nothing for is simply unbuyable right now), and blanking it would throw away the only price
-- the player had for a line they are still shopping. It does make the item's next price news
-- (Core/BuyRun.lua's NoneSwept).
function GC.Buy.FoldRefresh(browsed)
  local now = time()
  lastRefreshAt = now
  if not current then return end
  local answered = {}
  for i = 1, #(browsed or {}) do
    local row = browsed[i]
    local itemKey = type(row) == "table" and row.itemKey or nil
    local itemID = type(itemKey) == "table" and itemKey.itemID or nil
    local floor = type(row) == "table" and row.minPrice or nil
    if itemID and floor and floor > 0 then
      answered[itemID] = true
      current:SetFloor(itemID, floor, now)
    end
  end
  for _, line in ipairs(current:Lines()) do
    if not answered[line.itemID] then current:NoneSwept(line.itemID) end
  end
  GC.Buy.RefreshIfShown()
  GC.Buy._AskFocus()
end

-- BAG_UPDATE_DELAYED (Core/Init.lua). Fires on every loot, craft, mail and vendor trip for the
-- whole session, so it does nothing at all unless this tab is actually on screen -- a six-bag
-- walk behind Deals costs the player frames and buys nothing. Nothing goes stale by skipping
-- it: Show() rescans before it renders, which is the only moment a hidden tab's counts could
-- have been read.
function GC.Buy.OnBagsChanged()
  if not (container and container:IsShown()) then return end
  scanBags()
  GC.Buy._listMeta = {}
  GC.Buy.RefreshIfShown()
end

-- `/gc buy` (the slash command itself lands with the purchase flow): what the tab believes,
-- printed, so a player can report a wrong count without a screenshot. Same diagnostic register
-- as GC.Sell.DebugPrint -- plain untranslated field=value text, not player-facing copy, so it
-- carries none of the surface's own GC.L keys.
function GC.Buy.DebugPrint()
  -- No run is not a reason to say nothing else. "What happened when I clicked" is the question
  -- this command exists for, and an attempt, a stranded confirm and the log all outlive the run
  -- being swapped away or dropped by the companion -- which is exactly when a player asks.
  if current then
    local totals = current:Totals()
    GC.Print((GC.L["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"]):format(
      runLabel(current), totals.lines, totals.toBuy, totals.atVendor,
      formatAmount(totals.spent), formatAmount(totals.left)))
    local data = shownRunData()
    GC.Print(("run: code=%s name=%s kind=%s from=%s source=%s"):format(
      tostring(current:Code()), tostring(current:Name()),
      tostring(data and data.k or "list"), tostring(data and data.by or "-"),
      tostring(data and data.src or "-")))
  else
    GC.Print(GC.L["Buy: no run selected."])
  end
  local attempt = GC.Buy._attempt
  GC.Print(("attempt: stage=%s item=%s"):format(
    attempt and tostring(attempt.stage) or "none", attempt and tostring(attempt.itemID) or "n/a"))
  local strandedCount, strandedParts = 0, {}
  for itemID, record in pairs(GC.Buy._stranded) do
    strandedCount = strandedCount + 1
    strandedParts[#strandedParts + 1] = ("#%s qty=%s age=%ds"):format(
      tostring(itemID), tostring(record.qty), time() - (record.at or time()))
  end
  GC.Print(("stranded: %d%s"):format(strandedCount,
    strandedCount > 0 and (" (" .. table.concat(strandedParts, ", ") .. ")") or ""))
  for _, line in ipairs(current and current:Lines() or {}) do
    local state = ""
    if line.vendor then state = GC.L["vendor"]
    elseif line.done then state = GC.L["done"]
    elseif line.kind == "craft" then state = GC.L["craft"] end
    GC.Print((GC.L["  %s · need %d · have %d · buy %d · %s"]):format(
      lineName(line), line.need, line.have, line.buy, state))
  end
  local log = GC.Buy._log
  for i = math.max(1, #log - 4), #log do
    GC.Print(("log: %s"):format(log[i].text))
  end
  -- The header row, cell by cell: what the client thinks each heading is, where it sits and
  -- whether it is drawn. A heading can exist, be anchored and still show no text (see
  -- restampHeadings); this is how that is told apart from a cell that is not there at all.
  local header = band and band.header
  if header and header.cells then
    for _, col in ipairs(COLUMNS) do
      local cell = col.flex and header.reagentCell or header.cells[col.key]
      if cell then
        local label = cell.label
        GC.Print(("header %s: shown=%s vis=%s w=%s left=%s right=%s text=%q strw=%s lvl=%s"):format(
          col.key, tostring(cell.IsShown and cell:IsShown()), tostring(cell.IsVisible and cell:IsVisible()),
          tostring(cell.GetWidth and math.floor((cell:GetWidth() or 0) + 0.5)),
          tostring(cell.GetLeft and cell:GetLeft() and math.floor(cell:GetLeft() + 0.5)),
          tostring(cell.GetRight and cell:GetRight() and math.floor(cell:GetRight() + 0.5)),
          tostring(label and label.GetText and label:GetText()),
          tostring(label and label.GetStringWidth and math.floor((label:GetStringWidth() or 0) + 0.5)),
          tostring(cell.GetFrameLevel and cell:GetFrameLevel())))
      end
    end
  end
end

-- ---------------------------------------------------------------------------
-- At a vendor (BUY 2.0 week 2, UI/BuyVendorPanel.lua)
-- ---------------------------------------------------------------------------

-- The vendor panel's question: the current list's lines a merchant could sell -- every line that is
-- bought rather than crafted, not only the site's vendor lines (a quick list has none) -- with
-- what each still needs and its cap, done ones included so a line bought at this merchant can say
-- so. Fresh bag counts: the panel can open while this tab has never been shown this session. A
-- line skipped for the session is left out, as everywhere else. Which of them this merchant sells,
-- at or under its cap, is Core/BuyVendor.lua's Plan; a line already sent to a vendor has only the
-- player's own cap there (Core/BuyRun.lua's merchantCap).
function GC.Buy.VendorLines()
  if not current then ensureRun() end
  if not current then return nil end
  scanBags()
  current:Refresh()
  local lines = {}
  for _, line in ipairs(current:Lines()) do
    -- A merchant has one version of an item: the list's own line of it, not the ones beside it.
    if line.kind ~= "craft" and not line.make and not isSkipped(line) and line.id == line.itemID then
      lines[#lines + 1] = { itemID = line.itemID, buy = line.done and 0 or (line.buy or 0),
        need = line.need, cap = line.merchantCap, name = lineName(line) }
    end
  end
  return { runName = runLabel(current), code = current:Code(), lines = lines }
end

-- A vendor purchase the bags proved (GC.BuyVendor.Settle): booked against the list. The cost in the
-- addon's own acquisitions is booked by Core/VendorBuys.lua, which sees every merchant purchase --
-- this one included, tagged with the list -- so it is filed there once and never here as well. Never
-- a ledger row either: goldcap.gg's ledger is auction house money.
function GC.Buy.RecordVendorPurchase(itemID, qty, spent, runCode)
  -- Credited to the list the press was for, open or not, and to no other: the units were bought
  -- for it, and a list left uncredited because another was opened meanwhile would offer them
  -- again. A list that is not on screen is credited through its saved progress, as a /reload
  -- would read it back.
  if not ((qty or 0) > 0 and type(runCode) == "string") then return end
  local target = current and runCode == current:Code() and current or nil
  if not target then
    local run = GC.AppRuns and GC.AppRuns.Get(runCode)
    if type(run) ~= "table" then return end
    target = GC.BuyRun.New(run, DRIVER)
  end
  local at = time()
  target:RecordPurchase(itemID, qty, spent or 0, at)
  scanBags()
  GC.Buy._listMeta = {}
  GC.Buy.RefreshIfShown()
end
