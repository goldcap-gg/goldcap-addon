-- The Sell tab's view, the part every other file under UI/Sell/ builds on. It loads first
-- (helper.SELL_UI_FILES, both TOCs) and plays the part Services/Sell/State.lua plays for the
-- services: GC.SellUI holds one module table per part of the view, the geometry more than one
-- part lays out by, and the pure helpers that colour text and format money. Calls between the
-- parts go through these tables at call time, never through a copy taken at load, so a spec that
-- replaces a function reaches every caller (spec/sell_ui_structure_spec.lua).
-- The positions module owns all accounting and action-plan decisions.  The view only joins
-- live AH observations, a cached quote stream, and widgets around that single model.
-- wow-auction: docs/superpowers/specs/2026-10-09-addon-ui-kit-and-sell-design.md, Part 2.
local _, GC = ...
local B = GC.Kit.Tokens.blizzard

GC.Sell = GC.Sell or {}

-- Labels for the posting-queue keybinding (Bindings.xml, auto-loaded by the client -- see that
-- file for the binding itself and UI/Sell/Dock.lua's Dock.Build for the handler it calls). Purely
-- cosmetic: the Key Bindings UI falls back to the raw action name if these are missing, so the
-- feature works without them, but a human label is worth the two lines. `_G.` explicit, not a
-- bare assignment, so this is a plain field write on the standard `_G` table rather than a new
-- global luacheck would need to be told about. BINDING_HEADER_GOLDCAP is also the title of the
-- Key Bindings section every GoldCap binding names (Bindings.xml's category attribute), set at
-- load so it is there when the client builds the list on GoldCap's ADDON_LOADED.
_G.BINDING_HEADER_GOLDCAP = "GoldCap"
-- Assigned through GC.SellUI_RefreshBindingName, called from Init once the locale is
-- active. Resolving GC.L here would capture the English fallback: this file loads long
-- before ApplyLocale picks a language, so the binding would read English forever.
function GC.SellUI_RefreshBindingName()
  _G.BINDING_NAME_GOLDCAP_POST_NEXT = GC.L["SELL: post next"]
  _G.BINDING_NAME_GOLDCAP_SELL_NEXT = GC.L["SELL: next item"]
  _G.BINDING_NAME_GOLDCAP_SELL_PREV = GC.L["SELL: previous item"]
  _G.BINDING_NAME_GOLDCAP_SELL_SKIP = GC.L["SELL: skip item"]
end

GC.SellUI = {
  -- Set by GC.Sell.Attach: the tab's own frame (container), the list's and the inspector's scroll
  -- children (content, detailContent), the Sniper window the tab lives in (window, whose `status`
  -- is the toolbar's line), and the list's width and line pitch (rowWidth, rowHeight; the resize
  -- hook keeps rowWidth current). Absent until then: `container == nil` is how the services ask
  -- whether the tab is built.
  -- The pool of rows every render draws from. It only grows.
  rows = {},
  -- The open position, by position key. One at a time.
  expanded = {},
  -- The two chips beside the search, keyed by the same stable ids UI/Sell/Toolbar.lua's CHIP_IDS
  -- carries, and `held`, its "n held back" button. Flags
  -- that NARROW whichever deck is up rather than replacing it -- which is exactly what the five
  -- mutually-exclusive chips this replaced could not express -- so both can be on at once.
  chips = { ready = false, nocost = false, held = false },
  -- One per part of the view, each filled by its own file under UI/Sell/.
  Toolbar = {}, List = {}, Row = {}, Inspector = {}, Book = {}, Dock = {}, PostPanel = {}, CostDialog = {},
}
local UI = GC.SellUI

-- The checks and constants this file shares with the Sell services (Services/Sell/State.lua).
local S = GC.SellState
local Walk = GC.SellWalk
local itemName = GC.SellUtil.itemName
local EMPTY_ANSWER_AGE = GC.Sell.EMPTY_ANSWER_AGE

-- Per-unit framing: a seller reasons in "what did one cost me, what does one fetch, what do I
-- clear on one", not in position totals -- the totals already sit in the summary above the list.
-- `status` carries the recommendation (what to do and at what price) and `action` owns the
-- button. They used to be one column, with the button drawn over the text, which destroyed the
-- only place the target price was ever shown. `listed` is the optional one now: its total is in
-- the summary, whereas the market price is what every decision on this screen turns on.
UI.COLUMNS = {
  { key = "item", flex = true, min = 200 },
  -- The three the posting deck is really about: what this stack fetches at the price GoldCap
  -- would list it at, that price, and how it compares with what it cost. They replaced COST /
  -- MARKET / PROFIT / WHAT TO DO on the row -- four columns whose headings, translated, ran
  -- into one another at every width ("РИНОК / ШТ ПРИБУТОК / ШТ ЩО РОБИТИ", seen in game).
  -- Those four facts did not disappear: they are what the drawer is made of.
  -- PRICE carries a second line -- where that price stands in the live book, "12 340 ahead" -- and
  -- is wide enough for it. MARGIN is no longer a column: it is the line under YOU GET, the figure it
  -- qualifies. In one line to an item both stand left of their figure.
  --
  -- Before them, where the list is wide enough (owner, 2026-12-27), what the line under the name says
  -- in a narrow one: what one cost and how often it sells on TO POST, a lot's time left and the
  -- cheapest lot that is not the player's on MY LOTS (UI/Sell/Look.lua fills them).
  -- `min` is what a numeric column shrinks to before anything is DROPPED. Without it the
  -- shedding order jumped straight from "everything at full width" to "COST/UNIT is gone",
  -- and at the default 720-wide window it landed on the gone side: a seller looking at a
  -- market price and a profit with nothing on screen saying what either was measured against.
  -- `dense` is the width in one line to an item, where a figure's words stand beside it.
  { key = "cost", w = 92, min = 72, num = true },
  { key = "sells", w = 92, min = 70, num = true },
  { key = "left", w = 92, min = 56, num = true },
  { key = "market", w = 104, min = 72, num = true },
  { key = "price", w = 132, dense = 176, min = 92, num = true, bold = true },
  { key = "gross", w = 96, dense = 148, min = 74, num = true, bold = true },
  { key = "listed", w = 96, dense = 100, min = 74, num = true, bold = true },
  { key = "profit", w = 96, min = 76, num = true, bold = true },
  { key = "status", w = 176 },
  -- MY LOTS: what the lot has sold of itself, after the cut, as a green chip, and how many sales
  -- and when on the line under it (UI/Sell/Sold.lua).
  { key = "sold", w = 104, num = true },
  { key = "action", w = 66, dense = 58, min = 52 },
}

-- The side panel a position opens into. W is its whole width; the scroll bar lives INSIDE it
-- (SCROLL_GUTTER) so that docked beside the list or laid over it the panel is one rectangle.
-- DOCK_MIN is the content width from which the list can give the panel its own column and
-- still read; under it the panel is a sheet over the list's right side -- the item names stay
-- visible at the left, which is what a seller picks the next row by.
UI.INSP = { W = 340, GAP = 28, HEAD_H = 58, SCROLL_GUTTER = 26, PAD = 8, DOCK_MIN = 880 }

-- A POSITION row in the list. How tall it is, its icon and how its words stand are its look's, one line
-- or two (UI/Sell/Look.lua's SIZES, put here by Look.Wear). Both looks': GAP between two rows, LEFT and
-- RIGHT what a row keeps at its ends, NAME_GAP from the icon to the name. A name or a stock line too long
-- for its box wraps, and the row grows to hold it: nothing on a row is cut short with "…".
UI.ROW = { GAP = 0, LEFT = 8, RIGHT = 6, NAME_GAP = 10 }
-- What stands before a row's icon, the selling mark or MY LOTS' dot (Row.Style): the mark's button, and
-- the room it takes with the gap after it.
UI.ROW.MARK, UI.ROW.MARK_W = 22, 28
-- The headings' own row over the list, its hairline with it, and the gap under it.
UI.HEAD = { H = 23, GAP = 4 }

-- The GROUPS row under the toolbar (UI/Sell/Toolbar.lua's PaintGroups): its chips' height, the gap
-- between two chips and between two lines of them, and how far down the first line starts.
UI.GROUPS = { TOP = 79, CHIP_H = 20, GAP = 4, LABEL_GAP = 10 }

-- How far down the column headings start: under the toolbar's two rows, and under the GROUPS row while
-- it is up, however many lines its chips wrap onto (PaintGroups sets UI.groupsHeight). The list
-- starts under the headings, and the item panel beside the list at the same height.
function UI.ListTop()
  return 79 + (UI.groupsHeight or 0)
end

-- The dock along the bottom of the tab (owner, 2026-10-10: post from here, not from every row).
-- One row H tall (owner, same day: two tiers and a tier for the item over them were crooked and
-- took the list's room, worst in the auction house). On the posting deck, right to left from POST:
-- SKIP, what the post fetches, the price and how many, centred on CTRL_Y; left of them the item's
-- icon and name, with its stock line under the name, or the player's own post's news in its
-- place. A name too long for its room wraps and the dock grows to hold it. On MY LOTS, CANCEL n at
-- the left with the lot it cancels next and the status line beside it, all on MID_Y. Both measured up
-- from the dock's bottom edge. POST and SKIP are as wide as their words in the player's language
-- (Theme.Button's FitLabels), never under POST_W and SKIP_W. Under WIDE, the content width, the posting
-- row drops YOU GET, which the row already says.
-- OVER_Y is where the item's words end when they stand over the posting row, clear of its heads.
-- STRIP_H is the line under the posting row while a group is picked, how far POST's walk has got
-- through it, and BAR_W its bar (UI/Sell/PostPanel.lua).
-- PAD_Y is what the dock keeps over and under the item's words, PAD at its two ends.
-- BUTTON_GAP stands between POST and SKIP, BOX_LIFT is how far over their middle the boxes' is.
UI.DOCK = { H = 56, PAD = 12, PAD_Y = 7, WIDE = 880, CTRL_Y = 22, MID_Y = 28, GAP = 14,
  BUTTON_H = 28, BUTTON_GAP = 5, BOX_H = 26, BOX_LIFT = 0, ICON = 38, POST_W = 72, SKIP_W = 45, PRICE_W = 88, QTY_W = 56,
  MAX_W = 48, NET_W = 92, STRIP_H = 20, BAR_W = 120, OVER_Y = 54 }

-- The detail panel's head: one row that is a PANEL rather than a line, claiming DR.SLOTS of the
-- list's own pitch. It used to open INLINE under its position, two columns wide, with the lot
-- and purchase rows stacked under it -- ten rows of detail that buried the list it was opened
-- from, and only five book levels because that was all a panel that short could carry.
--
-- It lives in the side panel now (see INSP), one column: the price you are about to list at,
-- then the book that price lands in, all eight levels the view model hands over.
UI.DR = {
  SLOTS = 13,              -- 13 * ROW_H(32) = 416px: a position with stock to price
  SLOTS_BARE = 11,         -- no stock in the bags: no price section, the book moves up
  LINE_H = 20,             -- one book level
  LINES = 8,               -- SellViewModel's own BOOK_ROWS
  HEAD_Y = -10,            -- "YOUR PRICE"
  PRICE_Y = -26,           -- the price the dock posts at
  NOTE_Y = -48,            -- whose price it is and how many go, or what is wrong with it
  CHIPS_Y = -66,           -- the five one-click fills, one segmented strip
  CHIP_H = 22,
  REC_Y = -98,             -- what GoldCap would do and why, two lines of it
  BOOK_Y = -134,           -- where the book section starts when there is a price section
  BOOK_Y_BARE = -84,       -- ...and when there is not
  BAR_MAX = 140,           -- what the bar keeps of the panel once PRICE_W and UNITS_W are out
  BAR_SLICE = 2,           -- bar.png's end caps; under half of BOOK_BAR_H, or the caps overlap and notch
  BAR_MIN = 5,             -- the narrowest fill that still holds both caps
  -- PRICE_W holds "2,147,483[g]" in mono-11 with its coin (~94px): a level's price in the game's
  -- coins, cut short, would cut the coin's escape mid-way.
  PRICE_W = 96, UNITS_W = 40, TAG_W = 40,
  -- "wall", at the start of its own level's bar: the bar starts after it. Measured where the client
  -- can (UI/Sell/Book.lua's paintLadder); this is the fallback, the widest language's word ("стена") in mono-9 at
  -- Theme.Scale() 1.3 with air -- 28 cut it to "ст…" (final review I2).
  WALL_TAG_W = 38,
  NO_REASON_SLOTS = 1,     -- what a postable head gives back when there is no reason to state
  NO_BOOK_SLOTS = 4,       -- what a head without a book gives back: 8 levels less two lines of text
}

-- Text helpers every part paints with. Pure: they read only their arguments and GC.Util, so a file
-- may alias them at load, as the services alias GC.SellUtil.
local fmt = {}
UI.fmt = fmt

function fmt.setColor(fontString, color)
  if fontString and color then fontString:SetTextColor(color[1], color[2], color[3], color[4] or 1) end
end

-- Money as the game writes it, in its own coins (GC.Util.Money). These were plain text ("65g24s")
-- for as long as a cell could be cut short: a FontString cuts an icon escape MID-ESCAPE, which
-- painted lot labels as "bought 17 Aug at 1|..." in game. Nothing in the Sell view is cut any more
-- (the owner's rule): every fixed box an amount lands in is sized for the widest one it can get
-- (DR.PRICE_W, DOCK.NET_W, a purchase's cost in UI/Sell/Inspector.lua); the list's money columns
-- already hold theirs.
--
-- A GC.Sell field, not a top-level local: paint-only (every call site is inside render or
-- drawer/summary paint code, never a click's pre-call body; final review "Headroom").
function GC.Sell._FormatAmount(amount)
  if amount == nil then return GC.L["Unknown"] end
  return GC.Util.Money(amount)
end

function fmt.cell(value)
  return type(value) == "number" and GC.Sell._FormatAmount(value) or tostring(value or "")
end

-- Same inline color escape UI/SoldFrame.lua's partial-cost count uses, for the same reason: the hold-price
-- suffix on the PROFIT/UNIT cell shares one FontString with the number in front of it, so there
-- is no separate region to SetTextColor -- the only way to dim part of the text is to color it
-- inline and close with |r.
function fmt.dimHex() return (GC.Util.Colored(GC.Kit.Tokens.color.rowDim, ""):sub(1, -3)) end

-- Theme.color.cost as an inline escape, for the one number on the stock line that is money.
-- The line under an item name is a run-on -- count, then listed, then what a unit cost -- drawn
-- at size 10 in a single uniform weight, and the owner of a live client said of the cost he had
-- asked to be shown: "I did not even see it, it just sits there." He was right. It is the figure
-- the PRICE / UNIT column two feet to the right is meant to be compared against, and it carried
-- no more emphasis than the word "in". Colouring the amount (never the words around it) gives
-- the eye something to land on without adding a row, a column or a line.
function fmt.moneyHex() return (GC.Util.Colored(GC.Kit.Tokens.color.cost, ""):sub(1, -3)) end

-- A GC.Sell field, not a top-level local: paint-only, same reason as _FormatAmount above
-- (final review "Headroom").
function GC.Sell._InlineColor(color, text)
  return GC.Util.Colored(color, text)
end

-- A heading with its count in gold (owner, 2026-10-09): "UNDERCUT 2", the 2 lit. `format` is the
-- translated heading; its own "%d" takes the number already coloured, so no locale needs a key of
-- its own for it.
function fmt.count(format, count)
  local gold = GC.Theme.color.goldHi or GC.Theme.color.gold
  return (format:gsub("%%d", GC.Sell._InlineColor(gold, tostring(count)), 1))
end

-- A followed group's item, on its row's tooltip (UI/Sell/Row.lua): which group, and its rule in
-- words (Core/GroupRules.lua's Describe). Both lines wrap; nothing is cut.
function fmt.ruleTooltip(position)
  local rule = position and position.rule
  if not (GameTooltip and rule and rule.name) then return end
  GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText((GC.L["Group you follow: %s"]):format(rule.name))), B.tipTitle[1], B.tipTitle[2], B.tipTitle[3], true)
  local words = GC.GroupRules and GC.GroupRules.Describe and GC.GroupRules.Describe(rule)
  if words then GameTooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(words)), B.tipBody[1], B.tipBody[2], B.tipBody[3], true) end
end

-- What a price makes over what one cost once the auction house has taken its 5%, as the row's
-- line under YOU GET and the dock's YOU GET both say it: "+43%" and green, "-20%" and red, and
-- "-0%" in red for a loss under half a percent. Nil when either is not a figure.
-- GC.SellPositions.Margin's arithmetic: this only paints it.
function fmt.margin(unit, paidUnit)
  local pct, loss = GC.SellPositions.Margin(unit, paidUnit)
  if not pct then return nil end
  return (loss and "-" or "+") .. math.abs(pct) .. "%", loss and GC.Theme.color.red or GC.Theme.color.green
end

-- Why a price loses money, as the panel's line under the price and the dock's line under the item
-- both say it, from GC.SellPositions.PriceRisk: under what one cost, or over that and still under
-- the breakeven the 5% cut puts above it. Nil when it does not.
function fmt.lossNote(risk, unit)
  if not risk.belowCost then return nil end
  if unit < risk.paidUnit then return (GC.L["below the %s you paid"]):format(fmt.cell(risk.paidUnit)) end
  return (GC.L["below the %s breakeven"]):format(fmt.cell(risk.breakeven))
end

local exact = GC.SellUtil.exact

local COPPER_PER_GOLD = 10000

-- The Unit/Total cost fields are GOLD, explicitly -- see the field labels in UI/Sell/CostDialog.lua's CostDialog.Build.
-- A player typing "250" means 250 gold, and used to be recorded as 250 COPPER with no unit
-- shown anywhere; that number then drove cost basis, profit and the below-cost warning
-- forever. This is the one place that boundary is crossed, and it is crossed the same way
-- GetCoinTextureString's own rounding implies: round to the nearest copper, never truncate.
local function dialogGoldCopper(edit)
  local value = tonumber(edit:GetText())
  if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge or value < 0 then
    return nil
  end
  local copper = math.floor(value * COPPER_PER_GOLD + 0.5)
  return exact(copper) and copper or nil
end

local function dialogGoldPositive(edit)
  local copper = dialogGoldCopper(edit)
  return copper and copper > 0 and copper or nil
end

-- Exact copper -> a decimal gold string with no trailing noise ("2.5", never "2.5000"), so
-- the Unit/Total fields can keep syncing each other in the same units the player types in.
-- Copper is always an integer count of 1/10000 gold, so this round-trips exactly -- no
-- floating point is involved in this direction, only integer division and remainder.
local function copperToGoldText(copper)
  if not exact(copper) then return "" end
  local whole = math.floor(copper / COPPER_PER_GOLD)
  local remainder = copper - whole * COPPER_PER_GOLD
  if remainder == 0 then return tostring(whole) end
  -- `whole` goes through GC.Util.IntText, not %d: WoW's own string.format raises "integer
  -- overflow attempting to store N" past +-2^31 copper (about 214,748g). `remainder` stays on
  -- %d: it is bounded 0-9999 by COPPER_PER_GOLD above.
  local text = GC.Util.IntText(whole) .. (".%04d"):format(remainder)
  text = (text:gsub("0+$", ""))
  text = (text:gsub("%.$", ""))
  return text
end

-- YOUR PRICE only (the dock's price box, in UI/Sell/PostPanel.lua) -- everything above (the Set-Cost
-- dialog's Unit/Total fields) stays gold-decimal unconditionally, on retail and on WoW: Forever alike, because a
-- purchase cost is always gold-denominated regardless of what the auction house can post.
--
-- Exact copper -> plain coin text ("90c", "1g22s90c", never "1g" with a silent 90c dropped),
-- for the one client where a price can actually carry a copper remainder: where a commodity's
-- step is a copper (GC.Flips.PriceStep(true) == 1 -- see that function's own comment). The
-- owner's own bug report: the gold-decimal box above showed "0.009" for 90c -- correct
-- arithmetic, unreadable, and easy to mistype back wrong. No coin ICONS (GC.Util.CoinText): this
-- is an EditBox the seller retypes, not a read-only label, and `|T...|t` escapes are not
-- something a person can edit. Falls back to the gold-decimal text unconditionally on any other
-- client -- retail's box is byte-identical to before this existed.
--
-- An item's price on that client reads in the same coin text and never shows copper: what the
-- box holds is effectivePostUnit's (Services/Sell/State.lua), on the item's whole-silver grid
-- (a green posted at 1s 10c on WoW: Forever never went up, owner, 2026-11-06), so it is "3s" and
-- a copper the seller types for an item comes back as the next whole silver, as a typed copper
-- does on retail's own box.
local function copperToPriceText(copper)
  if not exact(copper) then return "" end
  if GC.Flips.PriceStep(true) ~= 1 then return copperToGoldText(copper) end
  if copper == 0 then return "0c" end
  local gold = math.floor(copper / COPPER_PER_GOLD)
  local silver = math.floor((copper % COPPER_PER_GOLD) / 100)
  local rest = copper % 100
  local parts = {}
  if gold > 0 then parts[#parts + 1] = gold .. "g" end
  if silver > 0 then parts[#parts + 1] = silver .. "s" end
  if rest > 0 then parts[#parts + 1] = rest .. "c" end
  return table.concat(parts)
end

-- The inverse of copperToPriceText, and YOUR PRICE's own parse -- everywhere else (the Set-Cost
-- dialog) keeps reading dialogGoldPositive/dialogGoldCopper directly, gold-decimal always.
-- Accepts "1g22s90c" or any subset of those three suffixes, in order, each optional; a bare
-- number with none of them is read as GOLD, through the exact same parser as retail's own box
-- and the Set-Cost dialog (UI/Sell/CostDialog.lua) (B2: a bare number used to mean copper here and gold
-- everywhere else on this same tab -- a typed "5" was 5g in the cost box and 5c one control
-- down). An explicit g/s/c suffix is still the one way to reach sub-gold precision on Forever.
-- Falls back to dialogGoldPositive unconditionally on a client with no copper grid at all, so
-- retail typing is exactly what it always was. The copper read here is not what an item posts
-- at: effectivePostUnit and BuildPostPlan round it up onto the item's whole silver (see
-- copperToPriceText above).
local function priceBoxCopper(box)
  if GC.Flips.PriceStep(true) ~= 1 then return dialogGoldPositive(box) end
  local text = (box:GetText() or ""):gsub("%s+", ""):lower()
  if text == "" then return nil end
  if not text:find("[gsc]") then
    return dialogGoldPositive(box)
  end
  local gold = tonumber(text:match("^(%d+)g")) or 0
  local silver = tonumber(text:match("g?(%d+)s")) or 0
  local rest = tonumber(text:match("s?(%d+)c")) or 0
  local copper = gold * COPPER_PER_GOLD + silver * 100 + rest
  return exact(copper) and copper > 0 and copper or nil
end

-- The dialog's gold fields and YOUR PRICE's box both read and write these, so they live here.
fmt.goldPositive, fmt.goldText = dialogGoldPositive, copperToGoldText
fmt.priceText, fmt.priceBoxCopper = copperToPriceText, priceBoxCopper

-- Skip reasons in words a seller would actually read, never GC.PostQueue's own internal token
-- -- see that module's own `evaluate` comment for what each one means structurally. A silently
-- short queue is the same lie as a silently short deals list; naming the reason in plain words
-- is what keeps it from being a DIFFERENT lie instead.
-- @localised-keys: literals in this table ARE GC.L keys, looked up where the table is
-- READ, not here. This is file scope, and GC.L only resolves once ApplyLocale has run
-- at ADDON_LOADED -- a lookup here captures the English fallback and keeps it in every
-- language. The table has to close with a `}` on its own line: that is where the
-- contract spec's scanner stops.
UI.SKIP_TEXT = {
  no_fresh_price = "needs a fresh price. Press REFRESH",
  below_breakeven = "would sell at a loss",
  unresolved_identity = "GoldCap can't pin down which bag stack this is",
  -- Core/PostQueue.lua's below_vendor: a vendor pays at least as much for it after the AH's cut.
  below_vendor = "a vendor pays more: sell it there",
  -- WoW: Forever only (Core/PostQueue.lua's below_deposit): the tooltip's own verdict, in its
  -- own words, for the whole post.
  below_deposit = "The deposit outweighs the gain and is lost if unsold",
  -- The cancel queue's own reasons (GC.CancelQueue.Build): a cancel burns a deposit, so a
  -- held-back listing needs its why stated even more than a held-back post does.
  advised_hold = "relisting now would lock in a loss or a stall. Hold",
  -- Held by this tab, not by the queue module: the item's last post may still go up
  -- (GC.Sell._lateAnswers).
  awaiting_answer = "Last post may still go up. Wait a minute",
  no_advice = "cost basis incomplete. Set costs to get repost advice",
  below_rule_floor = "the market is under your group's floor. Type a price to post anyway",
  below_floor = "relisting would go under your group's floor. Hold",
  small_undercut = "undercut by less than your cancel setting. Hold",
  -- WoW: Forever only (Core/SellPositions.lua's deposit weighing). It says may, because a
  -- deposit the client cannot quote holds the lot too.
  deposit = "the deposit a cancel loses may be more than relisting wins back. Hold",
  -- WoW: Forever only (Core/PostQueue.lua's enough_listed): the sale pace is covered by what is
  -- already up.
  enough_listed = "Enough listed",
  -- WoW: Forever only (Core/PostQueue.lua's keeps_returning, low_profit).
  keeps_returning = "Keeps coming back",
  low_profit = "Earns under %s",
}

-- Why a queue held a position back (`skip`, a queue's skip record: its reason and positionKey), in
-- the words above; nil for a reason they do not name. The whole record, not the reason alone:
-- low_profit names the minimum of that position's own board.
function fmt.skipText(skip)
  local reason = skip and skip.reason
  local key = UI.SKIP_TEXT[reason]
  if key and reason == "low_profit" then
    return GC.L[key]:format(fmt.cell(GC.Sell.MinimumProfit(skip.positionKey)))
  end
  return key and GC.L[key] or nil
end

function GC.Sell.Show()
  if UI.container then UI.container:Show() end
  if UI.container then UI.Toolbar.PaintStrip() end
  -- The headings are otherwise only ever stamped when the DECK changes (List.RenderRows), and this
  -- tab spends most of its life hidden behind Deals or Sold: a one-line FontString that was on
  -- screen when its parent hid can come back with its text simply not drawn, and SetText is
  -- what the client needs to draw it again (UI/SniperFrame.lua's updateHeaderSortIndicators
  -- carries the full story). Unconditional, from the deck the header is currently showing.
  if UI.container and UI.container.header then
    UI.List.PaintHeaderText(UI.container.header, UI.container.headerDeck)
  end
  -- And the totals beside them, which hold the figures they held: cleared first, as setting the text a
  -- FontString already has draws nothing.
  for _, texts in ipairs({ UI.container and UI.container.summary or {}, UI.container and UI.container.summaryLabels or {} }) do
    for _, fs in pairs(texts) do
      local text = fs:GetText() or ""
      fs:SetText(""); fs:SetText(text)
    end
  end
  -- This is what flushes a render List.RenderRows() deferred while the container was hidden: Show()
  -- has always called Refresh() unconditionally, and Refresh()'s own Compose.Positions()+
  -- List.RenderRows() pass now runs for real the instant Walk.Shown() is true. An explicit
  -- flushDeferredRender() call here would render this same pass a second time.
  GC.Sell.Refresh(nil, true)
  -- Mid-post the render is held, so coming back to the tab re-sets the dock's line and the
  -- busy labels with the text they already hold -- a no-op the client does not redraw on a
  -- one-line FontString that was hidden and shown (the engineering notes' "Text"): the row and
  -- the dock could sit on a bare spinner until the answer (review M4). Clear, set, hide, show,
  -- the cure UI/BuyFrame.lua's restampHeadings uses.
  if UI.container and (S.postingRow or GC.Sell._postNote) then
    local function restamp(fs)
      if not (fs and fs.IsShown and fs:IsShown()) then return end
      local text = fs:GetText() or ""
      fs:SetText(""); fs:SetText(text); fs:Hide(); fs:Show()
    end
    restamp(UI.container.dockStatus)
    restamp(UI.container.queueLabel)
    for _, button in ipairs({ UI.container.queueButton or false, S.postingRow and S.postingRow.action or false }) do
      if button and button.label and button.SetLabel then
        local label = button.label
        button:SetLabel(""); button:SetLabel(label)
        if type(button.text) == "table" then restamp(button.text) end
      end
    end
  end
end
function GC.Sell.Hide()
  UI.Dock.ClearKeyed()
  if UI.container then
    UI.container:Hide()
    UI.Toolbar.PaintStrip()
  end
end

-- What the tab leaves at the window's right edge: the list's scroll bar stands in it. The other tabs'
-- margin (geometry.panelRightInset) is twice that, for a bar with Blizzard's arrows.
local RIGHT_INSET = 17
function GC.Sell.Attach(f, geometry)
  UI.rowWidth, UI.rowHeight, UI.window = geometry.rowWidth + geometry.panelRightInset - RIGHT_INSET, geometry.rowHeight, f
  UI.container = CreateFrame("Frame", nil, f)
  local container = UI.container
  -- Row 1 stands in the window's title strip, where the window's name was: the decks name the screen,
  -- and the list keeps the room it had with one row of controls (owner, 2026-12-27). Not in the Classic
  -- skin, whose title plate hangs over the strip: there the whole tab stays under it.
  local skin = GC.Kit.Skins and GC.Kit.Skins.Current and GC.Kit.Skins.Current()
  container.lifted = not (skin and skin.frame == "classic")
  container:SetPoint("TOPLEFT", geometry.panelLeft, container.lifted and -9 or geometry.top); container:SetPoint("BOTTOMRIGHT", -RIGHT_INSET, geometry.bottom); container:Hide()
  --   row 1 (y   0): To post N | My lots N ······························ [WHEEL][REFRESH] X
  --   row 2 (y -37): YOU GET · PROFIT · [n held back] ············· [search | READY | NO COST]
  --   GROUPS (y -79, only with a followed group to post): [ALL N][MY GROUPS N][HERBS N]...
  --   headings (y -79, under GROUPS while it is up): the deck's columns, the first group's name
  --   list  (27 under the headings) .......................................... (to footer)
  --   footer (bottom): the item POST lists, or CANCEL n
  -- Each row still owns its whole width: the layout this replaced let two anchor chains grow
  -- toward each other on one shared row and collide at ordinary window widths (the queue's head
  -- label ran under the filter chips; the cancel cluster ran under EST. PROFIT).
  UI.Dock.BuildFill()
  UI.Toolbar.Build()
  UI.Dock.Build(f)
  UI.Look.Wear(UI.Look.Wanted())
  UI.List.Build()
  UI.Inspector.Build()
  UI.CostDialog.Build()
  -- OnSizeChanged fires once per pixel while the resize grip is being dragged -- as often as
  -- every frame -- and List.RenderRows is not free: it walks the filtered position list and
  -- rebuilds every visible row. Layout (the width-driven column drop) is cheap and stays
  -- immediate; the row rebuild is coalesced to a single pass once the size has settled,
  -- rather than rebuilding the model up to 60 times a second while the grip is dragged.
  local resizeRenderToken = 0
  f:HookScript("OnSizeChanged", function(_, width)
    UI.rowWidth = math.max(1, width - geometry.panelLeft - RIGHT_INSET)
    -- Through the same function a panel opening uses: the width a resize leaves decides
    -- whether the panel still has a column of its own.
    container.listDocked = UI.INSP.docked()
    UI.List.ApplyListGeometry()
    UI.Dock.LayoutLedger()
    UI.Toolbar.LayoutSearch()
    resizeRenderToken = resizeRenderToken + 1
    local token = resizeRenderToken
    if C_Timer and C_Timer.After then
      C_Timer.After(0, function()
        if token == resizeRenderToken then UI.List.RenderRows() end
      end)
    else
      UI.List.RenderRows()
    end
  end)
end

-- Live diagnosis for a wedged pricing walk, straight from the client: /goldcap sellstate
-- prints the machine's actual state instead of leaving "PRICING…" to be guessed about.
-- Registered here (not Core/Init.lua) because every field it reads is the Sell tab's own.
GC.slashHandlers = GC.slashHandlers or {}
-- The throttle flag as the CLIENT reports it, with no side effect.
--
-- Quotes.driver.isReady() is GC.Util.ThrottleReady(), which past its stuck window answers true on a
-- flag the client is still reporting false. That is the right answer for a sender and the
-- wrong one for a readout of what the CLIENT says, which is what these two printers want.
local function throttleReadyForDisplay()
  return C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady
    and C_AuctionHouse.IsThrottledMessageSystemReady() == true or false
end

GC.slashHandlers.sellstate = function()
  local pending = S.refresh.pending
  GC.Print((GC.L["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"]):format(
    tostring(S.refresh.phase), #S.refresh.queue, S.refresh.index or 0, S.refresh.skipped or 0,
    time() - (S.refresh.progressAt or 0),
    pending and (" · pending item %s for %ds"):format(tostring(pending.itemID), time() - pending.at) or ""))
  local blocking = GC.Sniper and (GC.Sniper.IsSearchCritical or GC.Sniper.IsBusy)
  local rested = 0
  for _, rest in pairs(S.emptyAnswers) do
    if type(rest) == "table" and type(rest.at) == "number"
        and time() - rest.at <= EMPTY_ANSWER_AGE then rested = rested + 1 end
  end
  GC.Print((GC.L["throttle ready=%s · sniper busy=%s · empty answers resting=%d"]):format(
    tostring(throttleReadyForDisplay()),
    tostring(blocking and blocking() or false), rested))
  -- Every row without a market price, and the EXACT reason the walk is not asking about it --
  -- mirrors Walk.Queue's own membership rules, so a "—" can always be explained.
  local shown = 0
  for _, position in ipairs(S.positions) do
    if position.displayMarketUnit == nil and position.itemID and shown < 12 then
      local inBags = type(position.bagQty) == "number" and position.bagQty > 0
      local listed = type(position.listedQty) == "number" and position.listedQty > 0
      local commodity = type(position.positionKey) == "string"
        and position.positionKey:find("commodity:", 1, true) == 1
      local restingAt = Walk.RestedAt(position.quoteKey or position.itemID)
      local resting = restingAt ~= nil and (time() - restingAt) <= EMPTY_ANSWER_AGE
      local why
      if position.unresolved and not commodity then
        why = GC.L["identity unresolved (variant item, not priced by design)"]
      elseif not (inBags or listed) then
        why = GC.L["no stock in bags or listed, nothing to price for"]
      elseif resting and Walk.RestedEmptyFresh(position.quoteKey or position.itemID, time()) then
        why = (GC.L["AH answered empty %ds ago"]):format(time() - restingAt)
      elseif resting then
        -- Rested but never ANSWERED. Printing the line above here is what made a wedged walk
        -- read as a quiet auction house.
        why = (GC.L["no answer %ds ago, resting"]):format(time() - restingAt)
      else
        why = GC.L["due, will be asked next pass"]
      end
      shown = shown + 1
      -- A variant by its exact key: two item levels of one piece read as one line by item ID.
      GC.Print(("  %s (%s): %s"):format(tostring(position.itemName or "?"),
        tostring(position.quoteKey or position.itemID), why))
    end
  end
end

-- `/gc sell`: the pricing walk's state and who holds the shared search slot, printed to
-- chat. For a live client that sits at "PRICING…" -- the walk yields to whatever owns the
-- slot and there is otherwise nothing on screen that says which gate it is waiting on.
function GC.Sell.DebugPrint()
  local sniper = GC.Sniper or {}
  -- What C_AuctionHouse.GetAuctionInfoByID said about the last auction created (GC.Sell.
  -- OnAuctionCreated): whether the client names a just-created auction at all.
  GC.Print(GC.Sell._createdSeen or "sell: created -- none this session")
  local function call(fn, ...) if type(fn) == "function" then return tostring(fn(...)) end return "n/a" end
  -- Why an item will not post, or a post was not booked (final review M7): the items a late
  -- answer holds and for how long, how long an answer a guess ended may still be owed, whether a
  -- post now would be certain, the stock waiting for the auction house, and the requests out.
  local held, now = {}, time()
  for _, late in ipairs(GC.Sell._LiveLate()) do
    held[#held + 1] = ("%s %ds"):format(itemName(late.pin.itemID) or tostring(late.pin.itemID),
      GC.Sell.LATE_ANSWER_SECONDS - (now - late.at))
  end
  GC.Print(("post: late=%d [%s] owed=%ds certain=%s waiting=%d requestOut=%s confirmOwed=%s"):format(
    #held, table.concat(held, ", "), math.max(0, (GC.Sell._owedUntil or 0) - now), tostring(GC.Sell._Certain()),
    #(GC.Sell._waitingStock or {}), call(sniper.RequestOut),
    GC.PurchaseSlot and call(GC.PurchaseSlot.ConfirmOwed) or "n/a"))
  GC.Print(("sell walk: phase=%s index=%d/%d pending=%s awaiting=%s gen=%d progress=%ds ago waitingNoted=%s"):format(
    tostring(S.refresh.phase), S.refresh.index or 0, #(S.refresh.queue or {}),
    tostring(S.refresh.pending and S.refresh.pending.itemID), tostring(S.refresh.awaiting),
    S.refresh.generation or 0, time() - (S.refresh.progressAt or time()), tostring(S.refresh.waitingNoted)))
  -- `apiReady` is the CLIENT's own flag, read with no side effect -- see throttleReadyForDisplay.
  GC.Print(("slot: ahOpen=%s apiReady=%s searchCritical=%s busy=%s paging=%s quietZone=%s quietSince=%s"):format(
    call(sniper.IsAHOpen),
    tostring(throttleReadyForDisplay()),
    call(sniper.IsSearchCritical), call(sniper.IsBusy),
    sniper._bookPass and call(function() return sniper._bookPass:IsPaging() end) or "n/a",
    call(sniper._QuietZoneOpen), tostring(sniper._quietSince)))
  -- The bulk fill's own state: whether a press is still owed one, whether it went, whether it
  -- landed, and every gate the arbiter would hold it at -- so "the prices did not come at once"
  -- can be answered from a paste instead of guessed at.
  GC.Print(("bulk: wanted=%s sent=%s landed=%s outstanding=%s targets=%d view=%s keysOwner=%s keysOut=%s pendingStart=%s playerBusy=%s"):format(
    tostring(S.refresh.bulkWanted), tostring(S.refresh.bulkSent), tostring(S.refresh.bulkLanded),
    tostring(GC.Sell.BulkOutstanding()), #GC.Sell.BulkTargets(), call(sniper.CurrentView),
    tostring(sniper._keysOwner), call(sniper._KeysOutstanding),
    sniper._bookPass and call(function() return sniper._bookPass:PendingStart() end) or "n/a",
    GC.AuctionHouseTab and call(GC.AuctionHouseTab.PlayerIsBusy) or "n/a"))
  -- A cancel's own state, so "I pressed Cancel lot and the tab went dead" can be answered from a
  -- paste: what is armed and how far it got, whether a render is being held behind it, and
  -- which lots were sent for cancelling and whether the server ever confirmed them.
  local sent, confirmed = 0, 0
  for _, lot in pairs(GC.Sell.cancelledLots or {}) do
    if lot.confirmed then confirmed = confirmed + 1 else sent = sent + 1 end
  end
  GC.Print(("cancel: armed=%s stage=%s ready=%s lot=%s renderHeld=%s posting=%s removing=%s sentUnconfirmed=%d confirmed=%d requery=%s"):format(
    tostring(S.repostingRow ~= nil), tostring(S.repostingRow and S.repostingRow.repostStage),
    tostring(S.repostingRow and S.repostingRow.repostReady), tostring(S.repostPin and S.repostPin.auctionID),
    tostring(S.deferredRender), tostring(S.postingRow ~= nil), tostring(S.removingRow ~= nil),
    sent, confirmed, tostring(S.refresh.ownedWanted)))
  local status = UI.window and UI.window.status and UI.window.status.GetText and UI.window.status:GetText()
  GC.Print("status: " .. tostring(status))
  local t = GC.Util.throttleStats
  GC.Print(("throttle events: queued=%d dropped=%d ready=%d forcedSends=%d"):format(t.queued, t.dropped, t.ready, t.forced))
end

-- What the Sell services (GoldCap/Services/Sell) ask of this screen. Each part fills its own slots
-- (List: render; Dock: status, paintQueue, paintCancel, notePost, endPostNote; Toolbar: paintDeck);
-- these two are the view's as a whole.
GC.SellView.attached = function() return UI.container ~= nil end
-- nil until the tab is built, then its own shown flag: the two questions the services ask of it
-- ("is it built", "is it up") stay as distinct as `container ~= nil` and `container:IsShown()` were.
GC.SellView.isShown = function()
  if UI.container and UI.container.IsShown then return UI.container:IsShown() end
end
