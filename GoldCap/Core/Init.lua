local ADDON_NAME, GC = ...

local getMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
-- A build straight from the repository still carries the packager's "@project-version@" token.
local metaVersion = getMeta and getMeta(ADDON_NAME, "Version")
GC.version = (type(metaVersion) == "string" and metaVersion ~= "" and not metaVersion:find("@", 1, true))
  and metaVersion or "dev"

GC.DEFAULTS = {
  dbVersion = 1,
  -- D: flip queue (Sniper v2 §D) -- see Core/Data.lua's RecordFlip/GetFlips. An empty default
  -- table is safe against GC.Util.ApplyDefaults: it only fills db.flips in when the persisted
  -- value isn't already a table, and recursing over an empty table's pairs() is a no-op, so a
  -- populated SavedVariables array is never touched or truncated on later logins.
  flips = {},
  acquisitions = {},
  acquisitionPending = {},
  acquisitionRealized = {},
  acquisitionActivity = {},
  acquisitionSeq = 0,
  acquisitionPendingSeq = 0,
  acquisitionVersion = 0,
  mailOccurrences = {},
  mailOccurrenceSeq = 0,
  mailOccurrenceGeneration = 0,
  -- One-shot marker for the 2026-08-28 region repair (see the ADDON_LOADED handler below).
  ledgerRegionRepairVersion = 0,
  -- The last few crafting sessions and what each one did -- see Core/CraftCapture.lua and
  -- `/gc craft`. SavedVariables-resident so the record survives the /reload that someone
  -- looking for it has usually just done. Capped by the module. Same empty-table
  -- ApplyDefaults contract as `flips` above.
  craftOutcomes = {},
  -- itemID -> true: items a crafting session that makes several unrelated things (prospecting,
  -- crushing, milling) produced. Only so `/gc craft` can say that such a reagent was never bought.
  craftConverted = {},
  -- itemID -> true/false, "does this item sell as a commodity". Learned from
  -- C_AuctionHouse.GetItemKeyInfo, which only answers while the auction house is
  -- open, and remembered because the Sell tab lists bag stock wherever the player
  -- is standing. Getting this wrong files one item under two position keys (see
  -- Services/Sell/Bags.lua's classifyBagItem), so an unknown item is left out rather
  -- than guessed at. Same empty-table ApplyDefaults contract as `flips` above.
  commodityByItem = {},
  -- itemID -> { unit, at } (copper, epoch seconds): the Sell tab's own last resolved market
  -- quote, so a /reload shows the last known price and its age instead of a dash for the
  -- minutes it takes the pricing walk to catch back up. `levels` is deliberately never
  -- persisted here -- only a fresh walk's levels are usable for anything beyond the headline
  -- unit, and keeping them would just bloat the save file for no reader. See
  -- GC.SellQuotes.Seed (Services/Sell/Quotes.lua) for the retention window that prunes this on
  -- the way back in. Same
  -- empty-table ApplyDefaults contract as `flips` above.
  sellQuotes = {},
  -- positionKey -> true/false: the player's selling list, what the Sell tab's POST and the
  -- post-next key list (Core/PostQueue.lua's Selling). Account-wide: an item sold on one character
  -- is sold on all of them. Same empty-table ApplyDefaults contract as `flips` above.
  sellMarks = {},
  -- itemID -> true: items the player chose "Never sell this" for on the Sell to vendor card.
  -- Account-wide; an entry for an item no longer owned is harmless. Same empty-table
  -- ApplyDefaults contract as `sellMarks` above.
  vendorKeep = {},
  -- Live observations: bounded facts about the book the client just saw, for the companion
  -- to upload -- see Core/Data.lua's RecordLiveObservation. Same empty-table ApplyDefaults
  -- contract as `flips` above.
  liveObservations = {},
  -- Owned lots: the roster the Sell tab's own GetOwnedAuctions read already produces, kept
  -- for the companion to upload -- see Core/Data.lua's RecordOwnedLots. Same empty-table
  -- ApplyDefaults contract as `flips` above.
  ownedLots = {},
  -- Names the client resolved for items the site cannot name (Core/ItemNames.lua), for the
  -- Companion to upload. Same empty-table ApplyDefaults contract as `flips` above.
  itemNames = {},
  -- P2 ledger + gold curve. Same ApplyDefaults contract as `flips` above: an
  -- empty table default only fills in when the persisted value isn't already a
  -- table, so a populated SavedVariables array is never truncated on login.
  ledger = {},
  gold = {},
  -- Buy runs (companion "Runs" plan, a pasted GCR1 string, or a list made in the game) --
  -- Core/AppRuns.lua. code -> { code, name, updatedAt, lines, origin = "app"|"paste"|"game" }; a
  -- list made in the game also carries `num` (its "List N") and `createdAt`. Same empty-table
  -- ApplyDefaults contract as `flips` above: a populated SavedVariables table is never touched or
  -- truncated.
  runs = {},
  -- The player's own say over every list (Core/AppRuns.lua): favourites by code, the order they
  -- moved the lists into (codes), and the last number a list made in the game took for its code.
  runFavourites = {},
  runOrder = {},
  listSeq = 0,
  -- The BUY item box's last searches and added items, newest first, for the whole account
  -- (Core/BuyRecents.lua). Same empty-table ApplyDefaults contract as `flips` above.
  buyRecents = {},
  -- Metadata for the companion-sourced half of `runs` above: when it was generated, so Adopt
  -- can tell a fresher file from a stale one already applied. generatedAt = 0 means "nothing
  -- adopted yet", which is always older than any real Unix timestamp the companion writes.
  runsMeta = { generatedAt = 0 },
  -- What each character has bought for each run, by run code: the BUY tab's "spent" and the
  -- bought count a partial fill continues from. Survives /reload; see UI/BuyFrame.lua's driver.
  buyProgress = {},
  -- A per-run price cap, whole percent of the run's own reference price, set from the BUY tab's
  -- run menu; absent means the global settings.sniper.buyCapPct. Same empty-table ApplyDefaults
  -- contract as `runs` above.
  runCaps = {},
  -- Runs the player has finished with, by code: they leave the BUY picker but stay in `runs`,
  -- because the companion re-adopts them on every sync anyway (Core/AppRuns.lua's Adopt).
  runsArchived = {},
  -- Lines the player has chosen to buy as a craft instead, by run code then item id:
  -- runSplits[code][itemID] = true. Core/BuyRun.lua turns each one into a craft line with its
  -- reagents under it. Beside the runs rather than on them, for the same reason runCaps is:
  -- Adopt replaces every app run wholesale on each sync.
  runSplits = {},
  -- What changed the last time the site recomputed a run's lines, by code:
  -- { at = <when it was noticed>, added = <lines>, removed = <lines> }. The BUY band says so
  -- for a day (UI/BuyFrame.lua), which is the only reader.
  runNotices = {},
  settings = {
    tooltip = true,
    -- "auto" follows GetLocale(); anything else is the player's own pick from Settings.
    -- That pick is the ONLY way to reach Ukrainian, which no WoW client reports (see
    -- Locale/Core.lua's LOCALE_CHOICES).
    locale = "auto",
    sniper = {
      autoOpen = true,
      auto = false,
      sound = true,
      -- Which sound a deal makes, and whether it plays at the master volume even with the game's
      -- sound effects off (UI/DealSound.lua, SETTINGS -> AUTOMATION & ALERTS). The master volume
      -- is how the deal sound always played; the map ping replaced the raid's ready check, which
      -- players found too loud (owner, 2026-11-23).
      dealSound = "ping",
      soundMaster = true,
      -- Sell tab: post at the highest occupied rung the item's floor still reaches within a
      -- day, when the queue under it fits the item's own turnover (Flips.RecommendPost's
      -- overcut mode; docs/superpowers/specs/2026-09-10-sell-reach-pricing-design.md). On by
      -- default because the measurement says so; off posts at the cheapest ask instead.
      -- ApplyDefaults fills it in on existing saves.
      overcut = true,
      -- The Sell to vendor card (UI/VendorSellCard.lua, retail only): sell unbound items a vendor
      -- pays as much for as the auction house would after its cut. On; the VENDOR card in
      -- Settings turns it off. Grey items are the game's own Sell All Junk button's.
      vendorWorth = true,
      -- Whether the deals list shows rows the background live check has refused. Off by
      -- default: the point of checking in the background is that the list stops offering
      -- flips a Check has already ruled out. Owned by the Deals toolbar's own toggle (see
      -- UI/SniperFrame.lua's verifyBtn), which is also where the count of hidden rows lives,
      -- so a shorter list always arrives with the number that explains it.
      showRefused = false,
      -- Which of the Deals view's two boards is up: "commodities" (the scan's own finds, the
      -- only rows a live check can approve for buying) or "items" (the key poll's gear, pets
      -- and recipes -- leads, never buyable). Commodities by default because that is where the
      -- money is made and because the Items board costs a throttled search slot while it is
      -- open. Owned by the two chips at the top of the deals board (UI/SniperFrame.lua's
      -- GC.Sniper._SetBoard), which validates whatever it reads back -- anything but "items"
      -- is Commodities, so no migration is owed to a save written before this existed.
      board = "commodities",
      -- The Items board's "Only what I lack" toggle (UI/SniperFrame.lua's
      -- GC.Sniper._ToggleOnlyLack): only rows whose item the account has not collected, or a
      -- recipe this character does not know. A preference like the board choice; off by default.
      onlyLack = false,
      -- Items the owner has asked the watch loop to poll closely, in their own order. A
      -- standing instruction, so unlike the loop's own churn observations it survives the
      -- session. Same empty-table ApplyDefaults contract as `flips`.
      watchPins = {},
      -- Tier profit floors, in copper, measured against the WHOLE lot -- deliberately per-lot
      -- and not per-unit, because SniperDecision's own gate (requiredProfitFor) is per-lot too,
      -- so the preview and the live check keep speaking in the same unit: total gold out of
      -- this trade. A per-unit floor would rank a one-unit 51g flip identically to a fifty-unit
      -- one, which rewards exactly the trivial rows this list should be burying.
      --
      -- Both were cut tenfold (500g/100g -> 50g/10g) when discovery stopped multiplying by a
      -- day's sold volume and started using SniperDecision.DemandCap, the same quantity Check
      -- approves -- typically single digits rather than 200. Against the old floors almost
      -- nothing would ever have reached HOT or GOOD again and the board would have gone
      -- uniformly WATCH: measured on a 5,600-row synthetic spread, HOT+GOOD fell from 49.5%
      -- to 27.9% and collapsed hardest on cheap staples (10g items: 50% -> 9.4%). The 5:1
      -- ratio between them is unchanged. See migrateSniperTierProfit below for existing saves.
      hotDiscount = 0.40, hotProfit = 500000,
      goodDiscount = 0.25, goodProfit = 100000,
      -- Stamped by ApplyDefaults for a fresh database; migrateSniperTierProfit stamps it for
      -- an existing one, so the tenfold cut is applied exactly once per save.
      tierProfitVersion = 1,
      watchDiscount = 0.10, suspectDiscount = 0.90,
      -- Liquidity floors, sold per day (from a realm import's soldPerDay); only enforced
      -- against import-sourced values, see DealMath.Evaluate.
      hotMinSold = 3, goodMinSold = 1,
      -- Anti-dump gate (Sniper v2): units are whole percent, matching the
      -- import string's signed trend field; a deal whose 24h market-value
      -- trend is <= -dumpTrendPct is capped below GOOD, see DealMath.Evaluate.
      dumpTrendPct = 30,
      -- Stamped here for a fresh database; migrateSniperDumpTrend stamps it for an existing one.
      dumpTrendVersion = 1,
      -- How long a posted auction runs: 1 = 12h, 2 = 24h, 3 = 48h, matching the `duration`
      -- argument C_AuctionHouse.PostCommodity/PostItem take. 2 preserves what the Sell tab
      -- had hardcoded, so an existing save keeps posting exactly as it did and needs no
      -- migration -- ApplyDefaults fills the field in on the next login.
      --
      -- Filed under `sniper` with every other setting rather than under a new `sell` branch:
      -- UI/SettingsFrame.lua's cfg() reads this one table, `settings.tooltip` is already the
      -- lone exception at the top level, and inventing a second branch for a single field
      -- would buy structure nobody reads at the cost of a second accessor.
      postDuration = 2,
      maxCapitalShare = 0.15,
      -- Stamped here for a fresh database; migrateSniperWalletShare stamps it for an existing one.
      walletShareVersion = 1,
      maxDailyDemandShare = 0.05,
      -- Stamped here for a fresh database; migrateSniperDemandShare stamps it for an existing one.
      demandShareVersion = 1,
      maxQuantity = 200,
      -- "Max gold per buy" (copper) and "Min discount %" (whole percent under the market value),
      -- SETTINGS -> WHAT COUNTS AS A DEAL: 0 is off. Read through GC.SniperDecision.PlayerFilters.
      maxBuyCopper = 0,
      minDiscountPct = 0,
      -- The lowest item quality DEALS finds under the market (GC.DealMath.QualityAdmits): 0 poor
      -- to 4 epic, Common by default, so grey junk stays off the boards. A vendor row, a cap, a
      -- followed group and a pin are kept whatever the quality. SETTINGS -> WHAT COUNTS AS A DEAL.
      lowestQuality = 1,
      minimumProfitCopper = 50000,
      -- foreverMinimumProfitCopper (ITEMS, per item) and foreverCommodityMinimumProfitCopper
      -- (COMMODITIES, per buy): undeclared here on purpose (Task S, UI/SettingsFrame.lua's own
      -- Forever min-profit rows, Core/ForeverDeals.lua's MinimumProfit). ApplyDefaults must never
      -- stamp either into an existing save: ABSENT is what makes the card's DEFAULTS button un-set
      -- the override, back to MinimumProfit's built-in 20c.
      profitFloorVersion = 1,
      -- Stamped here for a fresh database; migrateForeverMinimumSplit stamps it for an existing one.
      foreverMinimumSplitVersion = 1,
      -- Same reason as profitFloorVersion above: stamped here so ApplyDefaults versions a
      -- FRESH database immediately, before migrateSniperWindowWidth ever runs on it -- without
      -- this a brand-new save had no version at all, so the very first resize the player made
      -- looked identical to an untouched pre-rail save and got widened by the rail's 76px on
      -- its very next login.
      windowWidthVersion = 1,
      minimumRoi = 0.10,
      -- Velocity release for the stress exit (SniperDecision.Evaluate): a leftover cheap wall
      -- amounting to no more than this many hours of the item's measured daily sales is
      -- treated as turnover, not competition, and the exit prices at stressUnit instead of
      -- undercutting it. 0 disables the release (every partial wall is competition again);
      -- normalizeConfig caps it at 6. ApplyDefaults fills this in on existing saves.
      wallAbsorbHours = 2,
      -- Above this 24h market-value trend (whole percent) a stress exit counts as
      -- spike-contaminated and deflates to the pre-spike estimate, on both the buy side
      -- (SniperDecision.Evaluate, via its config) and the sell-side queue ceiling
      -- (Flips.RecommendPost, via SellPositions). SniperDecision.SPIKE_TREND_PCT documents
      -- the mechanism and stays as the fallback; normalizeConfig clamps this to 1-500.
      -- ApplyDefaults fills it in on existing saves.
      spikeTrendPct = 30,
      -- Sniper v3 T10: UI-only scale multiplier for Theme's fonts (0.9-1.3), persisted so a
      -- player's chosen text size survives relog. Read back once GC.db exists (see this file's
      -- ADDON_LOADED handler below) and re-written by UI/Theme.lua's SetScale itself on every
      -- change (the settings panel's font-scale slider), not by UI/SettingsFrame.lua directly.
      fontScale = 1.0,
      -- Window skin id (UI/Kit/Skins.lua). Applied once at load, before any frame is built; an id
      -- the addon does not know loads goldcap and is left as stored.
      skin = "goldcap",
      -- Check panel v2: the evidence grid defaults open where the drawer fits -- the F5 guard
      -- in UI/SniperFrame.lua's applyDetailsState still closes it on a short window, and the
      -- toggle itself keeps persisting whatever the player actually chooses from here on.
      dialogDetailsOpen = true,
      -- Same reason as windowWidthVersion above: stamped here so ApplyDefaults versions a
      -- FRESH database immediately, before migrateSniperDialogDetails ever runs on it --
      -- without this a brand-new save would carry no version at all, so its very first real
      -- toggle-off would look identical to an unversioned pre-open-by-default save and get
      -- silently reopened by the migration on its next login.
      dialogDetailsOpenVersion = 1,
      -- Buy runs (Core/AppRuns.lua): how far over the run's own recorded price a lot may cost
      -- and still count as "still cheap enough to buy", as a whole percent of that price (130
      -- = up to 30% over). Filed under `sniper` for the same reason postDuration is above --
      -- one settings table UI/SettingsFrame.lua already reads, not a second branch for one field.
      buyCapPct = 130,
      -- Live price caps, addon task 6: when a cap row (a listing at or under the player's own
      -- price, Core/Caps.lua) is announced for the first time, also stop the scan and open its
      -- buy window -- the same reaction a manual click on the row would trigger. Off by
      -- default: a cap firing while the player is away must not open a purchase dialog nobody
      -- asked for.
      capStopAndOpen = false,
      -- The mouse wheel over the buy window presses its main button (GC.Sniper.WheelStep), with no button
      -- to light first. Off by default: a wheel turned over the window by habit must not buy anything.
      -- Retail's switch; on WoW: Forever it holds only for a player who turned it on before 0.69.0.
      wheelStep = false,
      -- Whether DEALS (WoW: Forever) and SELL have their WHEEL button. On by default, for few players look
      -- in Settings (owner, 2026-12-28): the button is dark at every visit, and the wheel buys or posts
      -- nothing until the player lights it (GC.Sniper._wheelLit, GC.SellState.wheelLit).
      wheelBuy = true,
      wheelPost = true,
      sellRows = "dense", -- SELL's list: "dense", an item in one line, or "two" (UI/Sell/Look.lua)
      -- buyRun: undeclared here on purpose (a nil-valued table field is never actually stored,
      -- so ApplyDefaults' pairs() walk would just skip it either way). The run code last shown
      -- in the Buy Runs panel, so reopening it returns to where the player left off; written by
      -- whatever UI shows that panel, read back the same way `window` below is.
      -- window: undeclared here on purpose (a nil-valued table field is never actually
      -- stored, so ApplyDefaults' pairs() walk would just skip it either way). Populated by
      -- UI/SniperFrame.lua's persistWindowGeometry as { point, x, y, width, height } (Sniper
      -- v3: width joined height once the window became width-resizable, not just height) --
      -- called via hooksecurefunc(frame, "StopMovingOrSizing", ...) rather than an
      -- OnDragStop/OnMouseUp script, since that one native method covers both the title bar
      -- drag and the resize-grip drag regardless of which triggered it. Read back by
      -- createFrame to restore position/size, defaulting to CENTER / FRAME_WIDTH x
      -- FRAME_HEIGHT until then.
    },
  },
}

GC.slashHandlers = GC.slashHandlers or {}

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
frame:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")
frame:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED")
frame:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED")
frame:RegisterEvent("AUCTION_HOUSE_THROTTLED_MESSAGE_SENT")
frame:RegisterEvent("ITEM_KEY_ITEM_INFO_RECEIVED")
frame:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
frame:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
frame:RegisterEvent("AUCTION_HOUSE_PURCHASE_COMPLETED")
frame:RegisterEvent("COMMODITY_PRICE_UPDATED")
frame:RegisterEvent("COMMODITY_PRICE_UNAVAILABLE")
frame:RegisterEvent("COMMODITY_PURCHASE_SUCCEEDED")
frame:RegisterEvent("COMMODITY_PURCHASE_FAILED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
frame:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_ADDED")
frame:RegisterEvent("AUCTION_HOUSE_CLOSED")
-- The client's own error channel. Observed live 2026-09-11: the red "Internal auction error."
-- over the auction house columns arrived with NO commodity terminal event and NO search result
-- behind it, so every wait the Sniper had open at that moment waited for something that never
-- came. One payload argument, `error` (Enum.AuctionHouseError -- warcraft.wiki.gg's
-- AUCTION_HOUSE_SHOW_ERROR); see UI/SniperFrame.lua's GC.Sniper.OnAuctionHouseError.
frame:RegisterEvent("AUCTION_HOUSE_SHOW_ERROR")
-- D: Sell view posting signals (verified against Blizzard_AuctionHouseUI's
-- AuctionHouseFrameMixin:OnEvent, which reacts to both the same way: AUCTION_HOUSE_AUCTION_CREATED
-- fires with no addon-usable per-post identity, and AUCTION_HOUSE_POST_ERROR the same -- GC.Sell
-- correlates either to its own single in-flight post via a local pinned-row slot, not the event
-- payload).
frame:RegisterEvent("AUCTION_HOUSE_AUCTION_CREATED")
frame:RegisterEvent("AUCTION_HOUSE_POST_ERROR")
-- Task 9: fires after C_AuctionHouse.QueryOwnedAuctions({}) resolves (tab show or the Sell
-- tab's own ghost Refresh button -- see UI/Sell/Toolbar.lua) AND after any other change to the
-- player's own listed lots (a post going through, an in-flight repost's CancelAuction landing).
-- No payload -- the handler re-reads C_AuctionHouse.GetOwnedAuctions() itself.
frame:RegisterEvent("OWNED_AUCTIONS_UPDATED")
-- Task 9 fix round 1 (minor: deterministic post-cancel refresh): AUCTION_CANCELED is not a
-- documented/stable event on every client build -- RegisterEvent throws for an unknown event
-- name, which would abort the WHOLE frame's event registration (everything below this line)
-- mid-list. pcall-guarded so a bad event name only loses this one, optional, refresh signal
-- instead of the rest of the addon. Dispatched identically to OWNED_AUCTIONS_UPDATED below.
pcall(function() frame:RegisterEvent("AUCTION_CANCELED") end)
-- P2 ledger. MAIL_SHOW/MAIL_INBOX_UPDATE are the ONLY chance to read an
-- invoice: once the player collects a mail it is gone from the client
-- entirely, so a scan that waited for collection would record nothing.
-- PLAYER_MONEY drives the gold curve (debounced inside the module);
-- PLAYER_LOGOUT forces the session's last reading, because SavedVariables are
-- flushed to disk at exactly that moment.
frame:RegisterEvent("MAIL_SHOW")
frame:RegisterEvent("MAIL_INBOX_UPDATE")
-- Sniper v3 §3: MAIL_CLOSED has no ledger use (there's nothing left to scan once the mailbox
-- closes) -- registered so the Sniper's Auto mode can resume once the player's done with mail,
-- and so Core/MailStock.lua's visit ends. MAIL_SHOW is forwarded to the Sniper too, below,
-- alongside its existing ledger use.
frame:RegisterEvent("MAIL_CLOSED")
frame:RegisterEvent("PLAYER_MONEY")
-- BAG_UPDATE_DELAYED, not BAG_UPDATE: the delayed form fires once after a burst of container
-- changes, which is exactly the granularity a re-count of "what have I already got" wants.
frame:RegisterEvent("BAG_UPDATE_DELAYED")
-- BUY 2.0 week 2: at a vendor, the BUY list's vendor lines become buttons (UI/BuyVendorPanel.lua).
-- Each in its own pcall, like AUCTION_CANCELED above: an event a client does not know must not take
-- the rest of the registrations with it.
-- CURSOR_CHANGED tells Core/VendorBuys.lua that a picked-up merchant item was dropped or put back.
-- MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL stops the Sell to vendor card's run (UI/VendorSellCard.lua).
for _, merchantEvent in ipairs({ "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED", "CURSOR_CHANGED",
    "MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL" }) do
  pcall(frame.RegisterEvent, frame, merchantEvent)
end
-- At a bank: the GoldCap Hoard (UI/HoardFrame.lua) through UI/BankRoute.lua's handlers, retail only.
-- A move into or out of a Warband Bank tab is PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED; one in the bags,
-- BAG_UPDATE_DELAYED. Each in its own pcall, like the merchant events above.
for _, bankEvent in ipairs({ "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED" }) do
  pcall(frame.RegisterEvent, frame, bankEvent)
end
-- What each character holds, for goldcap.gg (Core/HoldingsRecord.lua), both games: the guild bank
-- while it is open, and the server's answer to a mail sent. Each in its own pcall, like the bank's.
for _, holdingsEvent in ipairs({ "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKBAGSLOTS_CHANGED",
    "GUILDBANK_UPDATE_TABS", "MAIL_SEND_SUCCESS", "MAIL_FAILED" }) do
  pcall(frame.RegisterEvent, frame, holdingsEvent)
end
frame:RegisterEvent("PLAYER_LOGOUT")
-- Task 2 (item names from the client): the wanted-list walk needs the world loaded (item
-- data is not reliably queryable at ADDON_LOADED) and needs to hear back when the client
-- resolves an id it did not have cached yet. Core/ItemNames.lua.
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
-- Seconds after the first loading screen of a load before the Companion's chat line (UI/WelcomeFrame.lua).
local LOGIN_LINE_DELAY = 5
-- Seconds after the first loading screen before Core/GoneStock.lua judges the purchases: by then the
-- client has brought the bags, and a reading cut short only makes it wait.
local GONE_STOCK_DELAY = 20
-- ...and after the mailbox's last word: long enough for the bags to say what came out of it, too
-- short for any of it to be listed again.
local GONE_STOCK_SETTLE = 2
frame:RegisterEvent("GET_ITEM_INFO_RECEIVED")
-- Craft capture (Core/CraftCapture.lua). UNIT_SPELLCAST_SENT, not _SUCCEEDED: the materials
-- leave the bags during the craft, so the snapshot this opens a session with has to be taken
-- before the spell goes out or the first craft's mats are already missing from it.
-- RegisterUnitEvent so every spell the player casts does not reach this frame's dispatcher
-- from every other unit too, and pcall-guarded like AUCTION_CANCELED above -- an event name
-- this client does not know must not abort the rest of the registration list.
pcall(function() frame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player") end)
pcall(function() frame:RegisterEvent("TRADE_SKILL_ITEM_CRAFTED_RESULT") end)

-- WoW: Forever's full scan (Core/ForeverScan.lua): the server's answer to ReplicateItems. Only
-- there -- retail registers exactly what it did before.
if GC.Game and GC.Game.IsForever(GC.Game.Passport()) then
  pcall(function() frame:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE") end)
  -- Plan 3e, Road to 40 (Core/ForeverRoad.lua): its pace clock reads level progress.
  pcall(function() frame:RegisterEvent("PLAYER_XP_UPDATE") end)
  pcall(function() frame:RegisterEvent("PLAYER_LEVEL_UP") end)
  -- The HERO tab (UI/HeroFrame.lua) weighs the AH against what the character wears: a piece put
  -- on or taken off repaints it while it is up.
  pcall(function() frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED") end)
  -- Plan 3e, the loot recorder (Core/ForeverLoot.lua): both loot events (one window counts once),
  -- LOOT_CLOSED to end that session (final review I3), and the player's own spells, which say a
  -- window was opened by skinning or gathering.
  pcall(function() frame:RegisterEvent("LOOT_READY") end)
  pcall(function() frame:RegisterEvent("LOOT_OPENED") end)
  pcall(function() frame:RegisterEvent("LOOT_CLOSED") end)
  pcall(function() frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player") end)
end

local function migrateSniperProfitFloor(db)
  local settings = type(db) == "table" and db.settings or nil
  local sniper = type(settings) == "table" and settings.sniper or nil
  if type(sniper) ~= "table" or sniper.profitFloorVersion ~= nil then return end
  -- The old 100g value was implicit and had no settings control. Move only that exact legacy
  -- default; preserve any manually edited value. ApplyDefaults stamps the version for new DBs.
  if sniper.minimumProfitCopper == 1000000 then sniper.minimumProfitCopper = 50000 end
  sniper.profitFloorVersion = 1
end

-- WoW: Forever's one minimum profit became one a board (0.43.0): the old key stays ITEMS', and
-- COMMODITIES gets its own, once. One minimum for both made 40s for gear empty COMMODITIES (two
-- players and the owner, 2026-12-01), so COMMODITIES takes the old minimum up to the built-in 20c
-- and no higher: a player who lowered it keeps that for both. Written here once, never worked out
-- from ITEMS' on reading, which would move one field whenever the other was edited. A save with
-- no old minimum keeps both unset (the built-in 20c). ApplyDefaults stamps the version for a new
-- database, so this never runs on one.
-- Core/ForeverDeals.lua loads before this file in both TOCs: its reading of a minimum, its 20c.
local function migrateForeverMinimumSplit(db)
  local settings = type(db) == "table" and db.settings or nil
  local sniper = type(settings) == "table" and settings.sniper or nil
  local D = GC.ForeverDeals
  if not D or type(sniper) ~= "table" or sniper.foreverMinimumSplitVersion ~= nil then return end
  local old = D.ValidMinimum(sniper.foreverMinimumProfitCopper)
  if old and sniper.foreverCommodityMinimumProfitCopper == nil then
    sniper.foreverCommodityMinimumProfitCopper = math.min(old, D.C.MIN_PROFIT_COPPER)
  end
  sniper.foreverMinimumSplitVersion = 1
end

-- The tier floors below were sized for a lot of up to 200 units, because that is what discovery
-- used to propose. Discovery now proposes what SniperDecision.DemandCap would approve, which is
-- usually single digits, so a floor of 500g per lot became unreachable for everything but
-- high-ticket items -- see GC.DEFAULTS above. Cut both tenfold, once.
--
-- Same contract as migrateSniperProfitFloor: move ONLY the exact legacy defaults, so a value a
-- player edited by hand survives untouched (neither field has ever had a settings control, so
-- any non-default value here is deliberate), and stamp the version so this never runs twice.
-- ApplyDefaults stamps it for a database that has no sniper settings at all yet.
local function migrateSniperTierProfit(db)
  local settings = type(db) == "table" and db.settings or nil
  local sniper = type(settings) == "table" and settings.sniper or nil
  if type(sniper) ~= "table" or sniper.tierProfitVersion ~= nil then return end
  if sniper.hotProfit == 5000000 then sniper.hotProfit = 500000 end
  if sniper.goodProfit == 1000000 then sniper.goodProfit = 100000 end
  sniper.tierProfitVersion = 1
end

-- "Dump-trend cap %" shipped as 10 and is 30 now (GC.SniperDecision.DUMP_TREND_PCT has the
-- measurement). Same contract as the two above: only the exact old default moves, a value the
-- player typed stays, and the stamp keeps it to once.
local function migrateSniperDumpTrend(db)
  local settings = type(db) == "table" and db.settings or nil
  local sniper = type(settings) == "table" and settings.sniper or nil
  if type(sniper) ~= "table" or sniper.dumpTrendVersion ~= nil then return end
  if sniper.dumpTrendPct == 10 then sniper.dumpTrendPct = 30 end
  sniper.dumpTrendVersion = 1
end

-- The share of a day's sales one buy may take went from 2% to 5% (Core/SniperDecision.lua's
-- MAX_DAILY_DEMAND_SHARE). It has no settings control, so a saved 0.02 is the old default and
-- moves once; anything else was set by hand and stays.
local function migrateSniperDemandShare(db)
  local settings = type(db) == "table" and db.settings or nil
  local sniper = type(settings) == "table" and settings.sniper or nil
  if type(sniper) ~= "table" or sniper.demandShareVersion ~= nil then return end
  if sniper.maxDailyDemandShare == 0.02 then sniper.maxDailyDemandShare = 0.05 end
  sniper.demandShareVersion = 1
end

-- "Max wallet per buy %" shipped as 5 and is 15 now (owner, 2026-12-28). Same contract as the ones
-- above: a saved 5% is the old default and moves once, any other share the player typed stays.
local function migrateSniperWalletShare(db)
  local settings = type(db) == "table" and db.settings or nil
  local sniper = type(settings) == "table" and settings.sniper or nil
  if type(sniper) ~= "table" or sniper.walletShareVersion ~= nil then return end
  if sniper.maxCapitalShare == 0.05 then sniper.maxCapitalShare = 0.15 end
  sniper.walletShareVersion = 1
end

-- Batch-1's rail consumed 76px of every window's content area, so a width a
-- player chose before the rail shows 76px less list than they chose it for.
-- One-time: hand those 76px back. 1100 mirrors WIN.RESIZE_MAX_WIDTH.
local function migrateSniperWindowWidth(sniper)
  if sniper.windowWidthVersion ~= nil then return end
  sniper.windowWidthVersion = 1
  local window = sniper.window
  if type(window) == "table" and type(window.width) == "number" then
    window.width = math.min(window.width + 76, 1100)
  end
end

-- Earlier builds seeded dialogDetailsOpen = false from the dialog's own construction (UI/
-- SniperFrame.lua's createDialog, before the toggle or a saved preference ever ran), not from
-- a player choice -- so every save written before the evidence grid became open-by-default
-- carries a plain, unversioned false that ApplyDefaults will never touch (it only fills in
-- nil fields). This one-time reset gives every such profile the open default once; the
-- toggle's own writes (UI/SniperFrame.lua's applyDetailsState) stick afterwards, same contract
-- as migrateSniperProfitFloor/migrateSniperTierProfit above.
local function migrateSniperDialogDetails(db)
  local s = db.settings and db.settings.sniper
  if not s then return end
  if (s.dialogDetailsOpenVersion or 0) < 1 then
    s.dialogDetailsOpen = true
    s.dialogDetailsOpenVersion = 1
  end
end

-- A crafting session settles once it has gone quiet, and the bag events alone cannot deliver
-- that: the last one fires while the run is still inside its quiet window. So a one-second
-- ticker runs for as long as a session is open, and stops itself the moment one is not --
-- there is nothing to poll between crafts.
local craftTicker
local function pumpCraftCapture()
  if not GC.CraftCapture then return end
  GC.CraftCapture.Tick(time())
  if craftTicker and not GC.CraftCapture.HasOpenSession() then
    craftTicker:Cancel()
    craftTicker = nil
  end
end

local function ensureCraftTicker()
  if craftTicker or not GC.CraftCapture or not GC.CraftCapture.HasOpenSession() then return end
  if C_Timer and C_Timer.NewTicker then craftTicker = C_Timer.NewTicker(1, pumpCraftCapture) end
end

-- The client's one commodity purchase is somebody else's: Core/PurchaseCapture.lua saw a Start
-- that was not ours (Blizzard's own buy window, or another addon). Its quote names no attempt, and
-- both windows would read it as the answer to a Start of their own: the Deals window, still
-- draining a Start it had cancelled, sent Cancel on it, so a purchase in Blizzard's window only
-- refreshed until that drain ran out, 20 seconds on (owner, 2026-10-23). So neither window is
-- offered it; each drops, without a Cancel, what it still waited on there. True when it was so.
local function foreignQuote()
  local capture = GC.PurchaseCapture
  if not (capture and capture.SessionIsForeign and capture.SessionIsForeign()) then return false end
  if GC.Buy and GC.Buy._OnForeignPurchase then GC.Buy._OnForeignPurchase() end
  if GC.Sniper._OnForeignPurchase then GC.Sniper._OnForeignPurchase() end
  return true
end

-- WoW: Forever keys the character "Name Surname-<server>" (Core/Game.lua CharacterKey). Its earlier
-- keys move there (GC.Game.MoveCharacter) before any event can write or read under the key: once
-- per key, so a surname that arrives later in the session gets its own pass before the next mail
-- is read. Then its sales are offered back under it, as the realm repair below does on retail.
-- It runs ahead of every event this frame takes, scan events among them: once the key with the
-- surname has moved it is one test.
local FOREVER = GC.Game and GC.Game.IsForever(GC.Game.Passport()) or false
local movedFull = false
local function moveCharacter()
  if movedFull or not FOREVER or not GC.db or not GC.Ledger then return end
  local key = GC.Game.CharacterKey()
  if not key or key == GC.Game._moved then return end
  local region = GC.Ledger.Context().region
  if not region then return end
  GC.Game._moved = key
  movedFull = key:match("^[^%-]+"):find(" ", 1, true) ~= nil
  local server = key:match("%-(%d+)$")
  local known = server and type(GC.db.realmByServer) == "table" and GC.db.realmByServer[server] or nil
  local guid = GC.Util.Ask(_G.UnitGUID, "player")
  pcall(GC.Game.MoveCharacter, GC.db, key, known or GC.Game.RealmName(), region, guid)
  pcall(GC.Game.ReconcileRealmlessSales, GC.db, key)
end

-- The cost of what one of the player's characters mails another follows the items
-- (Core/Acquisitions.lua Park and Claim). SELL, once it is built, composes its rows again, so a cost
-- that moved shows the next time it paints. From an event only, never inside Compose: Compose runs
-- inside the repost click.
local function sellRecompose()
  if GC.SellView and GC.SellView.attached and GC.SellView.attached() and GC.SellCompose
      and GC.SellCompose.Positions then
    GC.SellCompose.Positions()
    GC.SellView.render()
  end
end

-- Park: at MAIL_SEND_SUCCESS, with the mail as the SendMail hook read it (GC.HoldingsRecord.SendSucceeded).
-- `sendSeq` tells this session's sends apart when two go in one second.
local sendSeq = 0
local function parkSent(sent)
  if not (GC.Acquisitions and GC.Acquisitions.Park) or type(sent) ~= "table"
      or type(sent.attachments) ~= "table" or #sent.attachments == 0 then return end
  sendSeq = sendSeq + 1
  pcall(GC.Acquisitions.Park, { from = sent.from, to = sent.to, region = sent.region, at = sent.at, seq = sendSeq,
    forever = FOREVER, attachments = sent.attachments })
end

-- Whether the character's key is whole: the realm on retail, the surname on WoW: Forever, which can
-- arrive after ADDON_LOADED.
local function wholeKey(context)
  local name = type(context.char) == "string" and context.char:match("^([^%-]+)%-.+$") or nil
  return name ~= nil and not (FOREVER and not name:find(GC.Game.SURNAME_SEPARATOR, 1, true))
end

-- A session the client never saved (GC.Ledger.MissedSession), said once: the gold the character came into
-- the world with, held against what the save left it with. From then on the gold is kept as it moves.
local cameWith, reloaded
local missedAsked = false
local function watchMoney(entering, isReload)
  local copper = GC.Util.Ask(_G.GetMoney)
  if not (GC.Ledger and GC.db) or type(copper) ~= "number" then return end
  if entering and not cameWith then cameWith, reloaded = copper, isReload == true end
  local context = GC.Ledger.Context()
  if not cameWith or not wholeKey(context) then return end
  local now = time()
  if not missedAsked then
    missedAsked = true
    local since = GC.Ledger.MissedSession(cameWith, context, now, reloaded)
    if since and C_Timer and C_Timer.After then
      C_Timer.After(LOGIN_LINE_DELAY, function()
        GC.Print(GC.L["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."]
          :format(GC.Util.FormatElapsedWords(math.max(0, now - since))))
      end)
    end
  end
  GC.Ledger.KeepMoney(copper, context, now)
end

-- Claim: once a session, the lots mailed to this character, from this save and from the player's
-- other WoW accounts, which the Companion carries in GoldCap_AppData.transfers (read, never written).
-- It waits for the whole key: no mail reaches one without it. It runs at the top of every event, after
-- moveCharacter, so the first event after ADDON_LOADED (PLAYER_ENTERING_WORLD at the latest) claims,
-- before SELL can compose a row.
local claimedThisSession = false
local function claimMailed()
  if claimedThisSession or not GC.db or not (GC.Acquisitions and GC.Acquisitions.Claim) or not GC.Ledger then
    return
  end
  local context = GC.Ledger.Context()
  if not context.region or not wholeKey(context) then return end
  claimedThisSession = true
  local appData = _G.GoldCap_AppData
  local shared = type(appData) == "table" and type(appData.transfers) == "table" and appData.transfers or nil
  local ok, result = pcall(GC.Acquisitions.Claim, { char = context.char, region = context.region, forever = FOREVER },
    shared, time())
  if ok and type(result) == "table" and type(result.claimed) == "table" and #result.claimed > 0 then
    sellRecompose()
  end
end

frame:SetScript("OnEvent", function(_, event, ...)
  moveCharacter()
  claimMailed()
  if event == "ADDON_LOADED" then
    local name = ...
    if name ~= ADDON_NAME then return end
    -- No save at all is a player who has just installed GoldCap: the welcome window greets them
    -- on their first auction house visit (GC.Welcome.OnLoad, below).
    local freshInstall = GoldCapDB == nil
    GoldCapDB = GoldCapDB or {}
    -- Damaged purchase records used to stop the load dead here: this returned with GC.db
    -- never published and the event unregistered, so nothing else in the addon existed --
    -- no window, no slash commands, no tooltips -- and not one word said why. It now says
    -- so and carries on without that one feature. Init(nil) leaves the acquisitions module
    -- with no database at all, so each of its entry points refuses (every one of them opens
    -- with `if not db`) rather than writing into the damaged table.
    local acquisitionsInitialized = not GC.Acquisitions or GC.Acquisitions.Init(GoldCapDB)
    local damagedAcquisitions
    if not acquisitionsInitialized then
      GC.Acquisitions.Init(nil)
      -- Held across the defaults pass below, which would otherwise replace a store that is not
      -- a table at all with an empty one -- quietly destroying whatever a human might still
      -- have recovered from it. Damaged is not the same as worthless.
      damagedAcquisitions = GoldCapDB.acquisitions
    end
    migrateSniperProfitFloor(GoldCapDB)
    migrateForeverMinimumSplit(GoldCapDB)
    migrateSniperTierProfit(GoldCapDB)
    migrateSniperDumpTrend(GoldCapDB)
    migrateSniperDemandShare(GoldCapDB)
    migrateSniperWalletShare(GoldCapDB)
    local sniper = GoldCapDB.settings and GoldCapDB.settings.sniper or nil
    if type(sniper) == "table" then migrateSniperWindowWidth(sniper) end
    migrateSniperDialogDetails(GoldCapDB)
    if GC.Util then GC.Util.ApplyDefaults(GoldCapDB, GC.DEFAULTS) end
    if damagedAcquisitions ~= nil then GoldCapDB.acquisitions = damagedAcquisitions end
    GC.db = GoldCapDB
    if GC.Welcome then GC.Welcome.OnLoad(GoldCapDB, freshInstall) end
    -- Rewritten on every load, never merged: the file belongs to whichever client wrote it
    -- last, and that is the one the companion must be told about.
    if GC.Game then GoldCapDB.client = GC.Game.Passport() end
    -- WoW: Forever's own scan: decides once whether this client is Forever, and holds the save
    -- GC.Data.GetItemValue reads the scan from. Off (and writing nothing) everywhere else.
    if GC.ForeverScan then GC.ForeverScan.Init(GC.db) end
    -- Before the language and before any frame: the skin writes the palette every widget reads
    -- at construction, and the locale's font refresh must run on the skin's faces. Never written
    -- back, so a broken stored id stays as it was. A skin that fails to apply gives way to goldcap
    -- (itself guarded), so the language, the data and the windows still load; the line saying so
    -- waits for the language.
    local skinFailed = false
    if GC.Kit and GC.Kit.Skins then
      local Skins = GC.Kit.Skins
      if not pcall(Skins.Apply, GC.db.settings.sniper.skin) then
        skinFailed = true
        pcall(Skins.Apply, "goldcap")
      end
    end
    -- Before any frame is built: every widget reads its label through GC.L at construction,
    -- so the active language has to be settled first. After ApplyDefaults, because it reads
    -- settings.locale.
    if GC.ApplyLocale then GC.ApplyLocale() end
    if skinFailed and GC.Print then
      GC.Print(GC.L["the chosen skin could not be applied, so this session uses the GoldCap skin"])
    end
    -- Said AFTER the language is settled, so the one line explaining a lost feature is not
    -- the only English sentence in an otherwise translated addon.
    if not acquisitionsInitialized and GC.Print then
      GC.Print(GC.L["your saved purchase records are damaged. Cost tracking is off, the rest of GoldCap is running"])
    end
    -- Anything resolved through GC.L at FILE scope would have captured the English
    -- fallback, since every file loads before the line above picks a language. The
    -- keybinding label is the one such value that cannot wait to be read lazily.
    if GC.SellUI_RefreshBindingName then GC.SellUI_RefreshBindingName() end
    if GC.Sniper and GC.Sniper.RefreshBindingName then GC.Sniper.RefreshBindingName() end
    if GC.Data then
      GC.Data.Init(GC.db)
      -- Companion sync (Task A): adopts `GoldCap_AppData` (see the .toc's OptionalDeps)
      -- over any existing import when it's present and strictly newer -- see
      -- Core/Data.lua's AdoptAppData for the full contract. Runs after Init above so
      -- db.imported already reflects the prior session's state to compare against.
      GC.Data.AdoptAppData()
      -- A snapshot adopted in an earlier session is just as wrong as one pasted now, and
      -- nothing else revisits it -- SetImported only fires when an import actually lands.
      if GC.Data.WarnRegionMismatch then GC.Data.WarnRegionMismatch() end
    end
    -- What this character bought on another computer, as goldcap.gg's FIFO holds it open: read
    -- once, into memory, for SELL and MY LOTS to cost with (Core/SiteLots.lua). Both games.
    if GC.SiteLots then GC.SiteLots.Adopt(_G.GoldCap_AppData) end
    if GC.AppLedger then
      -- Sold tab: adopt the companion-written ledger summary the same way
      -- AdoptAppData above adopts prices -- once, at load, memory only.
      GC.AppLedger.Adopt()
    end
    if GC.AppRuns then
      -- Buy runs: adopt `GoldCap_AppRuns` the same way AppLedger.Adopt above adopts the ledger
      -- summary. The companion writes its file at Interface/AddOns/GoldCap_AppData/Runs.lua,
      -- and the client only reads that file (into the `_G.GoldCap_AppRuns` this call reads)
      -- when the addon's files load -- at login or on a full /reload -- so a run the companion
      -- wrote mid-session is invisible until one of those happens. This call catches the
      -- login/reload case; the AUCTION_HOUSE_SHOW handler below calls Adopt again so a
      -- /reload the player did mid-session (for any unrelated reason) is picked up the next
      -- time the Auction House opens, rather than waiting for the next full login.
      GC.AppRuns.Adopt()
      -- A 0.17 quick list becomes the player's first list made in the game, in place.
      GC.AppRuns.Migrate()
    end
    -- Live price caps: adopt alongside AppRuns above (same GoldCap_AppRuns file, see
    -- Core/Caps.lua). Guarded on the Sniper frame existing because it is built lazily
    -- (first Toggle()/AH visit) -- at ADDON_LOADED there may be nothing to rebuild yet.
    if GC.Caps and GC.Caps.Adopt() and GC.Sniper and GC.Sniper._RebuildKeyTargets then
      GC.Sniper._RebuildKeyTargets()
    end
    -- The followed groups' selling rules ride in the same file (Core/GroupRules.lua, both games).
    if GC.GroupRules then GC.GroupRules.Adopt() end
    if GC.Ledger then GC.Ledger.Init(GC.db) end
    -- SELL's unsold rounds for followed groups (Core/SellRounds.lua) and the returns log they
    -- count (Core/MailReturns.lua), both games.
    if GC.SellRounds then GC.SellRounds.Init(GC.db) end
    if GC.MailReturns then GC.MailReturns.Init(GC.db) end
    -- Craft capture's view of the client. Installed here because everything it reads -- the
    -- acquisition store, the remembered commodity answers, the ledger's own scope -- is only
    -- ready once the database is.
    if GC.VendorBuys then GC.VendorBuys.Install() end
    -- WoW: Forever's merchant sales (Core/VendorSales.lua, loaded by GoldCap_Camelot.toc only).
    if GC.VendorSales then GC.VendorSales.Install() end
    if GC.CraftCapture then
      -- Every player cast reaches recipeFor, so the answer for a spell is remembered: a
      -- recipe's reagent slots do not change, and a fireball should cost one lookup ever
      -- rather than one per cast.
      local schematics = {}
      local function recipeFor(spellID)
        if type(spellID) ~= "number" then return nil end
        local remembered = schematics[spellID]
        if remembered ~= nil then return remembered or nil end
        schematics[spellID] = false
        if not C_TradeSkillUI or type(C_TradeSkillUI.GetRecipeSchematic) ~= "function" then
          return nil
        end
        local ok, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, spellID, false)
        if not ok or type(schematic) ~= "table"
            or type(schematic.reagentSlotSchematics) ~= "table" then
          return nil
        end
        -- Every reagent the recipe can take, fixed slots and modified slots alike: since
        -- Dragonflight the modified slots hold required quality-tiered mats, not just optional
        -- finishers. A candidate this craft did not use simply shows no change.
        local candidates, any = {}, false
        for _, slot in ipairs(schematic.reagentSlotSchematics) do
          for _, reagent in ipairs(type(slot) == "table" and slot.reagents or {}) do
            if type(reagent) == "table" and type(reagent.itemID) == "number" then
              candidates[reagent.itemID], any = true, true
            end
          end
        end
        if not any then return nil end
        -- Every item id this recipe can produce: the declared output plus one per quality,
        -- because a quality variant is its own item. Without them CraftCapture counts only the
        -- declared id and refuses a run that came out at another quality -- safe, but it would
        -- refuse most crafts that have qualities at all.
        local outputs = GC.CraftCapture.OutputIDs(C_TradeSkillUI, schematic.recipeID or spellID,
          schematic.outputItemID)

        local recipe = { recipeID = schematic.recipeID or spellID,
          outputItemID = schematic.outputItemID, isRecraft = schematic.isRecraft == true,
          candidates = candidates, outputs = outputs }
        schematics[spellID] = recipe
        return recipe
      end

      GC.CraftCapture.SetDriver({
        recipeFor = recipeFor,
        -- Bags, bank, reagent bank and warband bank together -- crafting pulls from all of
        -- them, and the same flags the BUY tab's HAVE line settled on. A count the client
        -- cannot give is left nil, which makes CraftCapture refuse the session rather than
        -- read a missing reagent as a free one.
        --
        -- Known limit, inherited from the client: a bank it has not opened on this character
        -- reports nothing. Opening one mid-run would move a count for reasons that are not the
        -- craft; the FIFO cover check is the backstop, since a jump like that is not something
        -- the player's recorded batches can pay for.
        -- Whether the player is casting right now: a craft still on its cast bar has made
        -- nothing yet (CraftCapture.Tick).
        casting = function()
          if type(UnitCastingInfo) ~= "function" then return false end
          local ok, spellName = pcall(UnitCastingInfo, "player")
          return ok and spellName ~= nil
        end,
        countsFor = function(candidates)
          local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
          local counts = {}
          if type(fn) ~= "function" then return counts end
          for itemID in pairs(candidates) do
            local ok, count = pcall(fn, itemID, true, false, true, true)
            if ok and type(count) == "number" then counts[itemID] = count end
          end
          return counts
        end,
        batchesFor = function(itemID)
          local out = {}
          if not GC.Acquisitions then return out end
          local scope = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
          for _, batch in ipairs(GC.Acquisitions.GetActive(scope)) do
            if batch.itemID == itemID then out[#out + 1] = batch end
          end
          return out
        end,
        -- The account's other characters' lots of an item, in this region: a craft draws on them
        -- only for what this character's own purchases do not cover.
        othersFor = function(itemID)
          local out = {}
          if not GC.Acquisitions then return out end
          local scope = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
          if not scope then return out end
          for _, batch in ipairs(GC.Acquisitions.GetActiveAccount(scope)) do
            if batch.itemID == itemID and batch.character ~= scope.char then out[#out + 1] = batch end
          end
          return out
        end,
        vendorUnit = function(itemID)
          return GC.AppRuns and GC.AppRuns.VendorUnitFor and GC.AppRuns.VendorUnitFor(itemID) or nil
        end,
        -- What the item sells for now, at the figure its tooltip prints, for a reagent no
        -- purchase and no vendor price covers (gathered, a quest reward, bought before install).
        marketUnit = function(itemID)
          if not (GC.Data and GC.Data.CraftUnit) then return nil end
          -- Only a figure the deal maths trusts: a realm item's listed median is not a cost basis,
          -- and an item sold per piece costs what its cheapest proven version sold for.
          local ok, unit = pcall(function() return GC.Data.CraftUnit(itemID) end)
          return ok and type(unit) == "number" and math.floor(unit) or nil
        end,
        isConverted = function(itemID)
          return type(GC.db.craftConverted) == "table" and GC.db.craftConverted[itemID] == true
        end,
        noteConverted = function(itemID)
          GC.db.craftConverted = type(GC.db.craftConverted) == "table" and GC.db.craftConverted or {}
          GC.db.craftConverted[itemID] = true
        end,
        commodityKinds = function() return GC.db and GC.db.commodityByItem or {} end,
        outcomes = type(GC.db.craftOutcomes) == "table" and GC.db.craftOutcomes or nil,
        -- The site ledger's copy of the craft. `craft` and `consume` are words the API
        -- learned before this addon version ships them -- the same order goldcap_buy went in,
        -- and for the same reason: an upload carrying a word the server has not heard of is
        -- refused outright, and the player never finds out why.
        recordLedger = function(rows)
          if not (GC.Ledger and GC.Ledger.Append) or type(rows) ~= "table" then return end
          local scope = GC.Ledger.Context and GC.Ledger.Context() or nil
          for _, row in ipairs(rows) do
            GC.Ledger.Append({
              key = row.key, kind = row.kind, source = row.source,
              itemID = row.itemID, itemName = row.itemName,
              qty = row.qty, total = row.total,
              cut = 0, deposit = 0, pending = false, at = row.at,
              char = row.char or (scope and scope.char) or nil,
              region = scope and scope.region or nil,
            })
          end
        end,
        context = function()
          return GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or nil
        end,
      })
    end
    if GC.Acquisitions and acquisitionsInitialized then
      GC.Acquisitions.MigrateLegacy(GoldCapDB.flips, GC.Ledger and GC.Ledger.GetEntries() or {})
      -- One-shot cleanup of phantom mail-buy duplicates (2026-08-17 incident); says what it
      -- deleted, because silently editing the cost base is exactly what phantoms did.
      local repaired = GC.Acquisitions.RepairDuplicateMailBuys
        and GC.Acquisitions.RepairDuplicateMailBuys() or 0
      -- Two whole sentences, not one with an "s" posted into it: that trick is English
      -- grammar wearing a format specifier, and every translation of it came back with the
      -- English suffix glued into the middle of a German or Russian word.
      if repaired > 0 and GC.Print then
        GC.Print((repaired == 1
          and GC.L["removed %d duplicate purchase record left by a mail-scan bug"]
          or GC.L["removed %d duplicate purchase records left by a mail-scan bug"]):format(repaired))
      end
      -- Same announcement rule for the 2026-08-19 double-scan sale duplicates.
      local rescanned = GC.Acquisitions.RepairRescannedMailSales
        and GC.Acquisitions.RepairRescannedMailSales() or 0
      if rescanned > 0 and GC.Print then
        GC.Print((rescanned == 1
          and GC.L["removed %d duplicate sale record left by a mail-scan bug"]
          or GC.L["removed %d duplicate sale records left by a mail-scan bug"]):format(rescanned))
      end
      -- And for the 2026-11-16 purchases filed under another item's id.
      local foreign = GC.Acquisitions.RepairForeignMailAttachments
        and GC.Acquisitions.RepairForeignMailAttachments() or 0
      if foreign > 0 and GC.Print then
        GC.Print(GC.L["took out purchases a mail-scan bug had filed under the wrong item"])
      end
    end
    -- One-shot repair of the 2026-08-28 region defect: rows stamped with the region of the
    -- last IMPORT instead of the region the character plays in (see GC.Ledger.Context and
    -- GC.Data.ClientRegion). Runs after Acquisitions is up, because a repaired SALE has to
    -- be offered back to reconciliation -- its position was left open when the sale first
    -- arrived under a region no purchase of it could share, and nothing else would ever
    -- retry it: mail reconciliation only fires for rows a fresh inbox scan produces.
    if GC.Ledger and GC.Ledger.RepairCharacterRegions
        and GoldCapDB.ledgerRegionRepairVersion ~= 1 then
      local context = GC.Ledger.Context and GC.Ledger.Context() or {}
      local repairedRows = GC.Ledger.RepairCharacterRegions(context.char, context.region)
      GoldCapDB.ledgerRegionRepairVersion = 1
      local reconciled = 0
      if GC.Acquisitions and GC.Acquisitions.ReconcileSale then
        for _, entry in ipairs(repairedRows) do
          if entry.kind == "sale" then
            local result = GC.Acquisitions.ReconcileSale(entry)
            if type(result) == "table" and result.status == "applied" then reconciled = reconciled + 1 end
          end
        end
      end
      -- Two plain counts, no "record%s" plural trick: this string has to survive eleven
      -- translations, and the trick only ever worked in English anyway.
      if #repairedRows > 0 and GC.Print then
        GC.Print((GC.L["region corrected on %d ledger rows; %d sales matched back to their stock"])
          :format(#repairedRows, reconciled))
      end
    end
    -- One-shot naming of the item on the sales the mailbox recorded without one (Core/Acquisitions.lua's
    -- RepairSaleItemIDs), each offered back to reconciliation. After the region repair: a sale is
    -- named from rows of its own region.
    if GC.Acquisitions and acquisitionsInitialized and GC.Acquisitions.RepairSaleItemIDs then
      local named, matched = GC.Acquisitions.RepairSaleItemIDs()
      if named > 0 and GC.Print then
        GC.Print((GC.L["named the item of %d sales recorded without it; %d matched back to their stock"])
          :format(named, matched))
      end
    end
    -- Housekeeping, once every repair above has read what it needs: the mail occurrences no mail
    -- answers to any more, then the purchase records nothing can ask about (GC.Ledger.PruneOccurrences,
    -- GC.Acquisitions.Prune). Without it a thousand purchases a night stayed in the save for good.
    if GC.Ledger and GC.Ledger.PruneOccurrences then pcall(GC.Ledger.PruneOccurrences, time()) end
    if GC.Acquisitions and acquisitionsInitialized and GC.Acquisitions.Prune then
      pcall(GC.Acquisitions.Prune, GC.Ledger and GC.Ledger.GetEntries() or {}, time())
    end
    if GC.PurchaseCapture and GC.PurchaseCapture.Init and hooksecurefunc and C_AuctionHouse then
      GC.PurchaseCapture.Init({
        hooksecurefunc = hooksecurefunc,
        getNumItemSearchResults = function(itemKey) return C_AuctionHouse.GetNumItemSearchResults(itemKey) end,
        getItemSearchResultInfo = function(itemKey, index)
          return C_AuctionHouse.GetItemSearchResultInfo(itemKey, index)
        end,
        time = time,
        after = function(seconds, callback)
          if C_Timer and C_Timer.After then C_Timer.After(seconds, callback) end
        end,
      }, GC.Ledger and GC.Ledger.Context or nil)
    end
    -- Sniper v3 T10: apply the persisted font-scale multiplier as soon as GC.db exists, NOT
    -- gated on the Sniper window ever being built -- UI/SniperFrame.lua's window frame is
    -- created lazily (first Toggle()/AH visit), so a player who never opens the Sniper this
    -- session would otherwise never get their saved scale applied. GC.Theme itself is never
    -- lazy: UI/Theme.lua loads unconditionally, earlier in the .toc, so GC.Theme.SetScale
    -- already exists here regardless of whether any UI frame has been constructed yet -- this
    -- only updates Theme's own module-local scale (there are no live widgets to re-font yet),
    -- so later widget construction (Theme.Label/Num/Chip/etc. all read the current scale at
    -- creation time) picks up the right size from the very first frame, with no dependency on
    -- UI file load order beyond Theme.lua itself already having run.
    if GC.Theme and GC.db.settings and GC.db.settings.sniper then
      GC.Theme.SetScale(GC.db.settings.sniper.fontScale)
    end
    -- The mails sent with items, for goldcap.gg's holdings (Core/HoldingsRecord.lua): a post-hook on
    -- SendMail, put on once.
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.HookSendMail) end
    frame:UnregisterEvent("ADDON_LOADED")
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
    local interactionType = ...
    if interactionType == Enum.PlayerInteractionType.Auctioneer then
      GC.Util.Trace("ah: show")
      -- A visit's first queries wait for the flag like any others: the stuck clock had run on from
      -- the last visit and sent them forced, into the queue (GC.Util.RestartThrottleClock).
      GC.Util.RestartThrottleClock("show")
      -- Buy runs: re-adopt `GoldCap_AppRuns` here (see the ADDON_LOADED handler above for the
      -- full contract) so a /reload the player did mid-session picks up a run the companion
      -- wrote in between, by the next time the board that shows it actually matters.
      if GC.AppRuns then GC.AppRuns.Adopt() end
      -- Live price caps: re-adopt here too, same reasoning as AppRuns.Adopt above.
      if GC.Caps and GC.Caps.Adopt() and GC.Sniper and GC.Sniper._RebuildKeyTargets then
        GC.Sniper._RebuildKeyTargets()
      end
      if GC.GroupRules then GC.GroupRules.Adopt() end
      -- The BUY tab too: a new session cannot answer for the last one, so what the last one left
      -- half-finished is cleared here rather than carried into a book that has since moved.
      if GC.Buy and GC.Buy.OnAuctionHouseShow then GC.Buy.OnAuctionHouseShow() end
      GC.Sniper.OnAuctionHouseShow()
      -- WoW: Forever: scan on open when the server's throttle allows (Core/ForeverScan.lua).
      if GC.ForeverScan then GC.ForeverScan.OnAuctionHouseShow() end
      -- WoW: Forever's Deals board: items a build away from the auction house left unsure are
      -- asked again now that the client can ask the server (Core/ForeverDeals.lua).
      if GC.ForeverDeals and GC.ForeverDeals.OnAuctionHouseShow then GC.ForeverDeals.OnAuctionHouseShow() end
      -- The welcome window, when Core/Welcome.lua says this visit should open it. Last, and
      -- guarded: a fault in a window of words must never cost the auction house its scan.
      if GC.WelcomeUI and GC.WelcomeUI.MaybeShow then pcall(GC.WelcomeUI.MaybeShow) end
    elseif interactionType == Enum.PlayerInteractionType.Merchant then
      -- The note beside the vendor window: what in the bags fetches more on the auction house.
      if GC.MerchantNote then GC.MerchantNote.OnMerchantShow() end
    elseif Enum.PlayerInteractionType.GuildBanker ~= nil
        and interactionType == Enum.PlayerInteractionType.GuildBanker then
      -- The guild bank opens through the interaction manager on the mainline UI of both games, so
      -- the holdings record does not wait for GUILDBANKFRAME_OPENED alone (whichever comes first).
      if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnGuildBankOpened, time()) end
    end
  elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
    local interactionType = ...
    if interactionType == Enum.PlayerInteractionType.Auctioneer then
      GC.Util.Trace("ah: closed")
      GC.Sniper.OnAuctionHouseClosed()
      if GC.ForeverScan then GC.ForeverScan.OnAuctionHouseClosed() end
      -- The BUY tab too: no terminal commodity event can arrive once the session is gone, so an
      -- attempt left standing holds the shared purchase slot and keeps the passive capture stood
      -- down for that item until /reload.
      if GC.Buy and GC.Buy.OnAuctionHouseClosed then GC.Buy.OnAuctionHouseClosed() end
      -- The BUY search after BUY: the list it put aside comes back once no purchase is in flight.
      if GC.BuySearch then GC.BuySearch.OnAuctionHouseClosed() end
      if GC.PurchaseCapture then GC.PurchaseCapture.Reset() end
    elseif interactionType == Enum.PlayerInteractionType.Merchant then
      if GC.MerchantNote then GC.MerchantNote.OnMerchantClosed() end
    elseif Enum.PlayerInteractionType.GuildBanker ~= nil
        and interactionType == Enum.PlayerInteractionType.GuildBanker then
      if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnGuildBankClosed) end
    end
  elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" or event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" then
    GC.Util.NoteThrottleEvent(event)
    -- Into the Sell tab's journal while it is on screen: what a press there waits behind.
    if GC.SellJournal and GC.Sniper.CurrentView and GC.Sniper.CurrentView() == "sell" then
      GC.SellJournal.Note(event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" and "throttle-dropped" or "throttle-queued")
    end
    -- A DROPPED message is the client saying it threw our request away, so the reply it was
    -- going to answer with is never coming. Counting it and doing nothing else meant whatever
    -- was waiting on that reply sat there until its own timeout -- eight seconds of a dead
    -- search slot, and a fence behind it -- when the answer was already known.
    if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" and GC.Sniper.OnThrottledMessageDropped then
      GC.Sniper.OnThrottledMessageDropped()
    end
    -- ...and the BUY search's browse request out may be the one thrown away.
    if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" and GC.BuySearch then GC.BuySearch.OnDropped() end
    -- ...and the Sell tab's price check, held back behind a post and thrown out by the next press.
    -- A cancel held back there is asked first (Services/Sell/Cancel.lua).
    local cancels = GC.SellPost
    if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" and GC.Sell.OnThrottleDropped
        and not (cancels and cancels.CancelDropped and cancels.CancelDropped()) then
      GC.Sell.OnThrottleDropped()
    end
    -- A post the client holds back until the throttle frees a slot: the Sell tab says it is
    -- waiting for the auction house instead of a bare "Posting…" (GC.Sell.OnThrottleQueued).
    if event == "AUCTION_HOUSE_THROTTLED_MESSAGE_QUEUED" and GC.Sell.OnThrottleQueued
        and not (cancels and cancels.CancelQueued and cancels.CancelQueued()) then
      GC.Sell.OnThrottleQueued()
    end
  elseif event == "AUCTION_HOUSE_THROTTLED_MESSAGE_SENT" then
    -- The message the client held back went out: a post of ours held there is on the wire now,
    -- and a drop after this is not its (GC.Sell.OnThrottleSent).
    local cancels = GC.SellPost
    if GC.Sell.OnThrottleSent and not (cancels and cancels.CancelLeftQueue and cancels.CancelLeftQueue()) then
      GC.Sell.OnThrottleSent()
    end
  elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
    GC.Util.NoteThrottleEvent(event)
    -- The scanner is NOT woken here any more. It is one of two background consumers of a
    -- single search slot, and calling it first meant it took every slot ahead of the browse
    -- scan -- see UI/SniperFrame.lua's OnThrottleReady, which now owns that decision. Result
    -- routing (OnKeyInfo/OnItemResults/OnCommodityResults below) stays here: that is delivery,
    -- not allocation. With the Sell tab on screen the arbiter's tail offers the tab its turn
    -- (UI/SniperFrame.lua); a turn it took there leaves this call its search on the wire, and a
    -- message anybody sent leaves it the flag shut, so no second message goes in one event.
    if GC.Sniper.OnThrottleReady then GC.Sniper.OnThrottleReady() end
    if GC.Sell.OnThrottleReady then GC.Sell.OnThrottleReady() end
  elseif event == "ITEM_KEY_ITEM_INFO_RECEIVED" then
    local itemID = ...
    -- WoW: Forever's board waits for an item key a build left unsure (Core/ForeverDeals.lua).
    if GC.ForeverDeals and GC.ForeverDeals.OnItemInfo then GC.ForeverDeals.OnItemInfo(itemID) end
    if GC.Sniper.scanner then
      GC.Sniper.scanner:OnKeyInfo(itemID)
    end
    if GC.Sniper.OnItemKeyInfo then
      GC.Sniper.OnItemKeyInfo(itemID)
    end
    if GC.Sell.OnItemKeyInfo then
      GC.Sell.OnItemKeyInfo(itemID)
    end
    -- A BUY search result waiting for its name (UI/BuySearch.lua).
    if GC.BuySearch then GC.BuySearch.OnItemKeyInfo(itemID) end
    -- A BUY quote held back until the client holds the item's details (UI/BuyFrame.lua).
    if GC.Buy and GC.Buy.OnItemKeyInfo then GC.Buy.OnItemKeyInfo(itemID) end
  elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
    local itemKey = ...
    -- The payload is documented as an itemKey, and every line below reads a field off it.
    -- A client that fires this event with nothing attached would take the whole event frame
    -- down with an index-a-nil error -- taking mail scanning, the ledger and the auction
    -- house tab with it, because they all share this one handler.
    if type(itemKey) ~= "table" or not itemKey.itemID then return end
    -- The whole key goes on to the Sniper's waiters, not only its item: a drill of one item-level
    -- variant is answered for that variant's key alone, and an answer to another key of the same
    -- item (the Sell tab's bare key, BUY's search) is not the drill's (caps fixes 5b).
    if GC.Sniper.scanner then
      GC.Sniper.scanner:OnItemResults(itemKey.itemID, itemKey)
    end
    if GC.Sniper.OnItemSearchResults then
      GC.Sniper.OnItemSearchResults(itemKey.itemID, itemKey)
    end
    -- D: GC.Sell's own handler only reacts when itemKey.itemID matches its own pending quote
    -- slot -- see GC.Sell.OnItemSearchResults in Services/Sell/Walk.lua -- so this adds zero
    -- crosstalk with the
    -- scanner's or the buy-requery's unrelated in-flight searches.
    if GC.Sell.OnItemSearchResults then
      -- With the key: an item-level variant the Sell tab priced by its own key reads its answer
      -- from that key (GC.Sell._QuoteItemKey).
      GC.Sell.OnItemSearchResults(itemKey.itemID, itemKey)
    end
    -- BUY 2.0 week 2: a gear line's read, matched by the tab against the key it sent.
    if GC.Buy and GC.Buy.OnItemResults then GC.Buy.OnItemResults(itemKey) end
    if GC.PurchaseCapture then GC.PurchaseCapture.OnItemSearchResults(itemKey) end
    -- WoW: Forever: where a bid's lot is looked up, and the record of the lots refused as gone
    -- (UI/SniperFrame_Camelot.lua; nothing on retail).
    if GC.Sniper._LotsAnswered then GC.Sniper._LotsAnswered(itemKey) end
  elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
    local itemID = ...
    if GC.Sniper.scanner then
      GC.Sniper.scanner:OnCommodityResults(itemID)
    end
    if GC.Sniper.OnCommoditySearchResults then
      GC.Sniper.OnCommoditySearchResults(itemID)
    end
    if GC.Sell.OnCommoditySearchResults then
      GC.Sell.OnCommoditySearchResults(itemID)
    end
    if GC.Buy and GC.Buy.OnCommodityResults then
      GC.Buy.OnCommodityResults(itemID)
    end
  elseif event == "AUCTION_HOUSE_PURCHASE_COMPLETED" then
    local auctionID = ...
    -- The BUY tab's own bid (a gear line) or the Deals window's: each answers only its own auctionID.
    if GC.Buy and GC.Buy.OnPurchaseCompleted then GC.Buy.OnPurchaseCompleted(auctionID) end
    if GC.Sniper.OnPurchaseCompleted then
      GC.Sniper.OnPurchaseCompleted(auctionID)
    end
    if GC.PurchaseCapture then GC.PurchaseCapture.OnPurchaseCompleted(...) end
  elseif event == "COMMODITY_PRICE_UPDATED" then
    -- Terminal commodity events carry no attempt id, so nothing in the payload can say whose they
    -- are. They are OFFERED to the BUY tab first and only passed on when it says it did not take
    -- them -- GC.Buy's handlers answer true when they consumed the event.
    --
    -- Not gated on GC.PurchaseSlot.Owner() == "buy" here any more, deliberately: the branch that
    -- books the late success of a confirm BUY had given up on runs precisely when BUY no longer
    -- holds the slot (it released it on the way out), so an ownership gate made that whole path
    -- unreachable and handed those successes to the Sniper. GC.Buy.mayOwnTerminal is where the
    -- "can this be ours" question now lives, slot included.
    --
    -- A quote that answers somebody else's Start goes to neither window (foreignQuote).
    local unitPrice, totalPrice = ...
    if not foreignQuote() and not (GC.Buy and GC.Buy.OnCommodityPriceUpdated
        and GC.Buy.OnCommodityPriceUpdated(unitPrice, totalPrice)) then
      if GC.Sniper.OnCommodityPriceUpdated then GC.Sniper.OnCommodityPriceUpdated(unitPrice, totalPrice) end
    end
    if GC.PurchaseCapture then GC.PurchaseCapture.OnCommodityPriceUpdated(...) end
  elseif event == "COMMODITY_PRICE_UNAVAILABLE" then
    if not foreignQuote() and not (GC.Buy and GC.Buy.OnCommodityPriceUnavailable
        and GC.Buy.OnCommodityPriceUnavailable()) then
      if GC.Sniper.OnCommodityPriceUnavailable then GC.Sniper.OnCommodityPriceUnavailable() end
    end
    if GC.PurchaseCapture then GC.PurchaseCapture.OnCommodityPriceUnavailable() end
  elseif event == "COMMODITY_PURCHASE_SUCCEEDED" then
    if not (GC.Buy and GC.Buy.OnCommodityPurchaseSucceeded and GC.Buy.OnCommodityPurchaseSucceeded()) then
      if GC.Sniper.OnCommodityPurchaseSucceeded then GC.Sniper.OnCommodityPurchaseSucceeded() end
    end
    if GC.PurchaseCapture then GC.PurchaseCapture.OnCommodityPurchaseSucceeded() end
  elseif event == "COMMODITY_PURCHASE_FAILED" then
    if not (GC.Buy and GC.Buy.OnCommodityPurchaseFailed and GC.Buy.OnCommodityPurchaseFailed()) then
      if GC.Sniper.OnCommodityPurchaseFailed then GC.Sniper.OnCommodityPurchaseFailed() end
    end
    if GC.PurchaseCapture then GC.PurchaseCapture.OnCommodityPurchaseFailed() end
  elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" then
    -- First: while another addon's search holds the list, the answer to its query (UI/AuctionHouseTab.lua).
    if GC.AuctionHouseTab and GC.AuctionHouseTab.OnBrowseAnswer then GC.AuctionHouseTab.OnBrowseAnswer(false) end
    if GC.Sniper.OnBrowseResults then
      GC.Sniper.OnBrowseResults()
    end
  elseif event == "AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
    -- The answer to a page it asked for.
    if GC.AuctionHouseTab and GC.AuctionHouseTab.OnBrowseAnswer then GC.AuctionHouseTab.OnBrowseAnswer(true) end
    if GC.Sniper.OnBrowseResultsAdded then
      GC.Sniper.OnBrowseResultsAdded(...)
    end
  elseif event == "REPLICATE_ITEM_LIST_UPDATE" then
    if GC.ForeverScan then GC.ForeverScan.OnReplicateUpdate() end
  elseif event == "AUCTION_HOUSE_SHOW_ERROR" then
    local errorCode = ...
    -- The Sell tab first: a post it has on the wire is what a refused post answers with, and its
    -- handler is the smaller of the two -- nothing the Sniper's does can then keep it from running.
    if GC.SellPost and GC.SellPost.CancelRefused then GC.SellPost.CancelRefused(errorCode) end
    if GC.Sell.OnAuctionHouseError then
      GC.Sell.OnAuctionHouseError(errorCode)
    end
    -- WoW: Forever: "The item was not found." just after a bid, from either window, marks that bid's
    -- lot gone before either window hears the error (GC.Sniper._LotRefused, UI/SniperFrame_Camelot.lua;
    -- nothing on retail): the Deals window's answer to it asks the mark.
    if GC.Sniper._LotRefused then GC.Sniper._LotRefused(errorCode) end
    -- A BUY bid out (a gear line) takes the error as its answer; the two windows never have a bid
    -- out at once (GC.Buy.BidOut, GC.Sniper.BidOut), so the Deals window's waits are not its.
    if not (GC.Buy and GC.Buy.OnAuctionHouseError and GC.Buy.OnAuctionHouseError(errorCode)) then
      if GC.Sniper.OnAuctionHouseError then
        GC.Sniper.OnAuctionHouseError(errorCode)
      end
    end
  elseif event == "AUCTION_HOUSE_CLOSED" then
    if GC.Sniper.OnAuctionHouseClosed then
      GC.Sniper.OnAuctionHouseClosed()
    end
    if GC.ForeverScan then GC.ForeverScan.OnAuctionHouseClosed() end
    if GC.Buy and GC.Buy.OnAuctionHouseClosed then GC.Buy.OnAuctionHouseClosed() end
    if GC.BuySearch then GC.BuySearch.OnAuctionHouseClosed() end
    if GC.PurchaseCapture then GC.PurchaseCapture.Reset() end
  elseif event == "AUCTION_HOUSE_AUCTION_CREATED" then
    -- The auction house answering: the throttle's stuck clock starts over before the Sell tab's walk
    -- reads it (GC.Util.RestartThrottleClock).
    GC.Util.RestartThrottleClock("created")
    -- The new auction's id: the Sell tab asks the client which item it is, so a post that went
    -- up late is not credited to the one on the wire (GC.Sell.OnAuctionCreated).
    if GC.Sell.OnAuctionCreated then
      GC.Sell.OnAuctionCreated((...))
    end
  elseif event == "AUCTION_HOUSE_POST_ERROR" then
    if GC.Sell.OnPostError then
      GC.Sell.OnPostError()
    end
  elseif event == "OWNED_AUCTIONS_UPDATED" then
    if GC.Sell.OnOwnedAuctions then
      GC.Sell.OnOwnedAuctions(true)
    end
  elseif event == "AUCTION_CANCELED" then
    GC.Util.RestartThrottleClock("cancelled") -- a run of cancels is not a stuck flag either
    -- The lot the event names goes to the Sell tab FIRST: the owned-auctions list it re-reads
    -- next is a cache that still holds that lot (see GC.Sell.OnAuctionCanceled). A cancel GoldCap
    -- sent is booked now (its deposit on WoW: Forever, the stamp on the saved owned list); one it
    -- did not send waits for a read that no longer lists the lot, since WoW: Forever also sends this
    -- event for a lot that stays up (GC.Sell.claimedCancels).
    local cancelledID
    if GC.Sell.OnAuctionCanceled then
      cancelledID = GC.Sell.OnAuctionCanceled((...))
    end
    if cancelledID and GC.Sell.SettleCancel then
      GC.Sell.SettleCancel(cancelledID)
    end
    if GC.Sell.OnOwnedAuctions then
      GC.Sell.OnOwnedAuctions()
    end
  elseif event == "MAIL_SHOW" or event == "MAIL_INBOX_UPDATE" then
    local inbox = {
      GetInboxNumItems = GetInboxNumItems,
      GetInboxHeaderInfo = GetInboxHeaderInfo,
      GetInboxInvoiceInfo = GetInboxInvoiceInfo,
      GetInboxItem = GetInboxItem,
      HasInboxItem = HasInboxItem,
      -- The client's own subjects for the auction mails that never carry an invoice; a
      -- global this client lacks is simply absent, and its mails stay "not loaded yet". Keyed,
      -- so the scan can tell a lot that came back (expired, cancelled) for the returns log.
      noInvoiceSubjects = { expired = AUCTION_EXPIRED_MAIL_SUBJECT, cancelled = AUCTION_REMOVED_MAIL_SUBJECT,
        outbid = AUCTION_OUTBID_MAIL_SUBJECT },
    }
    if GC.Ledger then
      GC.Ledger.ScanInbox(inbox, GC.Ledger.Context(), nil, event == "MAIL_SHOW")
    end
    -- Sniper v3 §3: forwarded alongside the ledger's own use of this event, not in place of
    -- it. Only MAIL_SHOW (not the repeated MAIL_INBOX_UPDATE) -- Auto only needs to know mail
    -- is open, once, the same way OnAuctionHouseShow's ahOpened fires once per AH visit.
    if event == "MAIL_SHOW" and GC.Sniper.OnMailShow then
      GC.Sniper.OnMailShow()
    end
    -- What the mailbox holds, for goldcap.gg's holdings (Core/HoldingsRecord.lua), from the same
    -- rows the scan just read. Both games.
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnInbox, inbox, event == "MAIL_SHOW", time()) end
    -- The mailbox has been read: once it has said nothing new for a moment, what no place holds any
    -- more stops counting as stock. Not at MAIL_CLOSED: walking straight to an auctioneer shuts the
    -- mailbox without it (GC.Util.MailboxOpen), and what the player took out to list again stayed
    -- judged as gone (in game 2026-12-21).
    if GC.GoneStock and C_Timer and C_Timer.After then
      local pass = (GC._goneStockPass or 0) + 1
      GC._goneStockPass = pass
      C_Timer.After(GONE_STOCK_SETTLE, function()
        if GC._goneStockPass == pass then pcall(GC.GoneStock.Run, time()) end
      end)
    end
  elseif event == "MAIL_CLOSED" then
    if GC.Sniper.OnMailClosed then
      GC.Sniper.OnMailClosed()
    end
    -- The visit Core/MailStock.lua counts the mailbox over ends here (retail only).
    if GC.MailStock then GC.MailStock.Closed() end
    -- A mail still waiting for the server's answer can no longer be told from one that failed.
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.SendDropped) end
  elseif event == "MAIL_SEND_SUCCESS" then
    -- The mail SendMail's hook kept went: its recipient now holds what it carried (both games), and
    -- the cost of what it carried leaves this character's books for the one it was addressed to.
    if GC.HoldingsRecord then
      local ok, _, sent = pcall(GC.HoldingsRecord.SendSucceeded, time())
      if ok and sent then parkSent(sent) end
    end
  elseif event == "MAIL_FAILED" then
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.SendDropped) end
  elseif event == "PLAYER_MONEY" then
    if GC.Ledger then GC.Ledger.RecordGold(GetMoney(), GC.Ledger.Context()) end
    watchMoney(false)
    -- The Deals board's "not enough gold" line reads the wallet (UI/SniperFrame.lua).
    if GC.Sniper and GC.Sniper.OnPlayerMoney then GC.Sniper.OnPlayerMoney() end
    -- WoW: Forever's Road to 40 (a no-op anywhere else).
    if GC.ForeverRoad then GC.ForeverRoad.OnMoney() end
    -- WoW: Forever's HERO tab weighs the upgrades against the gold carried (nothing while it is not up).
    if GC.Hero then GC.Hero.OnChange() end
  elseif event == "PLAYER_EQUIPMENT_CHANGED" then
    -- Registered in Forever only (the gate above).
    if GC.Hero then GC.Hero.OnChange() end
  elseif event == "PLAYER_XP_UPDATE" or event == "PLAYER_LEVEL_UP" then
    -- Registered in Forever only (the gate above). PLAYER_LEVEL_UP fires a moment before the
    -- client settles the new level and XP (final review M3) -- read them next frame instead of a
    -- stale value landing in a pace sample.
    if GC.ForeverRoad then
      if _G.C_Timer and _G.C_Timer.After then
        C_Timer.After(0, GC.ForeverRoad.OnTick)
      else
        GC.ForeverRoad.OnTick()
      end
    end
  elseif event == "LOOT_READY" or event == "LOOT_OPENED" then
    -- Registered in Forever only.
    if GC.ForeverLoot then GC.ForeverLoot.OnLootReady() end
  elseif event == "LOOT_CLOSED" then
    -- Registered in Forever only. Ends the loot session (final review I3): the next LOOT_READY
    -- decides its own spell fresh instead of inheriting this one's.
    if GC.ForeverLoot then GC.ForeverLoot.OnLootClosed() end
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    local _, castGUID, spellID = ...
    if GC.ForeverLoot then GC.ForeverLoot.OnSpellSucceeded(spellID) end
    if GC.ForeverLootNames then GC.ForeverLootNames.OnCastSucceeded(castGUID) end
  elseif event == "BAG_UPDATE_DELAYED" then
    -- The Sell tab's Post reads a bag location cached at paint time; re-pin it to where the stack
    -- sits now, while that tab is on screen (GC.Sell.OnBagsChanged, Services/Sell/Bags.lua). First in
    -- this event's execution, ahead of the BUY tab and craft capture, so nothing they read runs
    -- before the cache a Post click reads is written.
    if GC.Sell and GC.Sell.OnBagsChanged then GC.Sell.OnBagsChanged() end
    -- Guarded: the BUY tab is optional in the same sense every other UI file is -- a load that
    -- stopped short of it must not take the event handler down with it.
    if GC.Buy and GC.Buy.OnBagsChanged then GC.Buy.OnBagsChanged() end
    -- What a vendor press bought arriving in the bags is that purchase's answer.
    if GC.BuyVendorPanel then GC.BuyVendorPanel.OnBagsChanged() end
    if GC.VendorBuys then GC.VendorBuys.OnBagsChanged(time()) end
    -- A craft changes the bags, so this is the cheapest settle signal there is; the ticker
    -- above covers the case where nothing else touches a bag afterwards.
    if GC.CraftCapture then GC.CraftCapture.Tick(time()) end
    -- A sale or a buyback at a vendor changes what the vendor note counts.
    if GC.MerchantNote then GC.MerchantNote.OnBagsChanged() end
    -- ... and what the Sell to vendor card would sell.
    if GC.VendorSellCard then GC.VendorSellCard.OnBagsChanged() end
    -- An item put into or taken out of a bank, by a press or by hand.
    if GC.BankRoute then GC.BankRoute.OnBagsChanged() end
    -- A sale or a buyback at a merchant moves the buyback page (WoW: Forever only).
    if GC.VendorSales then GC.VendorSales.OnChanged(time()) end
    -- What the bags hold, and the bank while it is open, for goldcap.gg's holdings. Both games.
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnBags, time()) end
  elseif event == "CURSOR_CHANGED" then
    if GC.VendorBuys then GC.VendorBuys.OnCursorChanged(time()) end
  elseif event == "MERCHANT_SHOW" then
    if GC.BuyVendorPanel then GC.BuyVendorPanel.OnMerchantShow() end
    if GC.VendorSellCard then GC.VendorSellCard.OnMerchantShow() end
    if GC.VendorSales then GC.VendorSales.OnShow(time()) end
  elseif event == "MERCHANT_UPDATE" then
    if GC.BuyVendorPanel then GC.BuyVendorPanel.OnMerchantUpdate() end
    if GC.VendorSellCard then GC.VendorSellCard.OnMerchantUpdate() end
    if GC.VendorSales then GC.VendorSales.OnChanged(time()) end
  elseif event == "MERCHANT_CLOSED" then
    if GC.BuyVendorPanel then GC.BuyVendorPanel.OnMerchantClosed() end
    if GC.VendorSellCard then GC.VendorSellCard.OnMerchantClosed() end
    if GC.VendorSales then GC.VendorSales.OnClosed(time()) end
  elseif event == "MERCHANT_CONFIRM_TRADE_TIMER_REMOVAL" then
    if GC.VendorSellCard then GC.VendorSellCard.OnTradeTimerConfirm() end
  elseif event == "BANKFRAME_OPENED" then
    if GC.BankRoute then GC.BankRoute.OnBankOpened() end
    -- The bank's containers answer only while it is open (Core/HoldingsRecord.lua). Both games.
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnBankOpened, time()) end
  elseif event == "BANKFRAME_CLOSED" then
    if GC.BankRoute then GC.BankRoute.OnBankClosed() end
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnBankClosed) end
  elseif event == "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED" then
    if GC.BankRoute then GC.BankRoute.OnTabSlotsChanged() end
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnBankSlots) end
  elseif event == "GUILDBANKFRAME_OPENED" then
    -- The guild bank, for goldcap.gg's holdings (Core/HoldingsRecord.lua), both games.
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnGuildBankOpened, time()) end
  elseif event == "GUILDBANKFRAME_CLOSED" then
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnGuildBankClosed) end
  elseif event == "GUILDBANKBAGSLOTS_CHANGED" then
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnGuildBankSlots, time()) end
  elseif event == "GUILDBANK_UPDATE_TABS" then
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnGuildBankTabs, time()) end
  elseif event == "PLAYER_ENTERING_WORLD" then
    -- Rows written while the client named no realm ("Name-", Core/Game.lua) go back under the
    -- character's realm as soon as it is known. Once a session; the GUID is there by now. Retail:
    -- on WoW: Forever the realm is no longer part of the key (moveCharacter, above).
    if GC.Game and GC.db and not FOREVER and not GC.Game._repaired then
      local realm = GC.Game.RealmName()
      if realm then
        GC.Game._repaired = true
        local context = GC.Ledger and GC.Ledger.Context and GC.Ledger.Context() or {}
        pcall(GC.Game.RepairRealmless, GC.db, UnitName("player"), realm, context.region)
        -- A sale that arrived while the realm was unnamed found no stock to consume (its
        -- character matched no batch), and nothing retries it: mail reconciliation only runs for
        -- rows a fresh inbox scan makes. Offered back once, the way the region repair above does.
        if GC.Game.ReconcileRealmlessSales then
          pcall(GC.Game.ReconcileRealmlessSales, GC.db, context.char)
        end
      end
    end
    watchMoney(true, (select(2, ...)))
    -- Item data is not reliably queryable at ADDON_LOADED; the wanted list is walked from
    -- here. Fires again on every loading screen, which Pending() makes harmless.
    if GC.ItemNames and GC.db then GC.ItemNames.OnEnteringWorld(GC.db, GC.db.imported) end
    -- The quest reward mark hooks the quest frame at load; this catches a quest frame the client
    -- had not loaded by then. Once only, guarded there.
    if GC.QuestRewardMark then GC.QuestRewardMark.Install() end
    -- WoW: Forever's first-run lines (Core/ForeverScan.lua): once per account, guarded there.
    if GC.ForeverScan then
      GC.ForeverScan.MaybeIntro()
      -- What the last scan changed, once per upload (Companion 1.16.0+); after the intro.
      GC.ForeverScan.SayImpact()
    end
    if GC.ForeverRoad then GC.ForeverRoad.OnEnteringWorld() end
    local lootIntro = GC.ForeverLoot and GC.ForeverLoot.MaybeIntro()
    if GC.FarmClient then GC.FarmClient.MaybeShareIntro(lootIntro) end
    -- The Companion's line in chat (UI/WelcomeFrame.lua), once a load, a few seconds after the
    -- loading screen so the client's own login lines do not bury it.
    if not GC._saidAtLogin and GC.WelcomeUI and GC.WelcomeUI.SayAtLogin then
      GC._saidAtLogin = true
      C_Timer.After(LOGIN_LINE_DELAY, function() pcall(GC.WelcomeUI.SayAtLogin) end)
    end
    -- What the bags hold, for goldcap.gg's holdings: not full at login while the client has no
    -- bags yet, and read again on the BAG_UPDATE_DELAYED that brings them. Both games.
    if GC.HoldingsRecord then pcall(GC.HoldingsRecord.OnBags, time()) end
    -- Once a load, after the bags have come in: what no place holds any more stops counting as stock.
    if not GC._goneStockRun and GC.GoneStock and C_Timer and C_Timer.After then
      GC._goneStockRun = true
      C_Timer.After(GONE_STOCK_DELAY, function() pcall(GC.GoneStock.Run, time()) end)
    end
  elseif event == "GET_ITEM_INFO_RECEIVED" then
    local itemID, success = ...
    -- ...and for an item whose vendor price, quality or deposit a build could not read.
    if GC.ForeverDeals and GC.ForeverDeals.OnItemInfo then GC.ForeverDeals.OnItemInfo(itemID) end
    if GC.ItemNames and GC.db then GC.ItemNames.OnEngineItemInfo(GC.db, itemID, success) end
    -- BUY shows an item it has no name for yet by its id, and repaints once the name is in.
    if GC.Buy and GC.Buy.OnItemInfo then GC.Buy.OnItemInfo(itemID, success) end
    -- The HERO tab repaints once the items it counted as loading arrive (Forever only: the tab
    -- never exists elsewhere). itemID lets it ignore an answer it was not waiting for (M1).
    if GC.Hero then GC.Hero.OnItemInfo(itemID) end
  elseif event == "UNIT_SPELLCAST_SENT" then
    local _, target, castGUID, spellID = ...
    if GC.ForeverLootNames then GC.ForeverLootNames.OnCastSent(target, castGUID) end
    if GC.CraftCapture then
      GC.CraftCapture.OnCastSent(spellID, time())
      ensureCraftTicker()
    end
  elseif event == "TRADE_SKILL_ITEM_CRAFTED_RESULT" then
    local result = ...
    if GC.CraftCapture then GC.CraftCapture.OnCraftResult(result, time()) end
  elseif event == "PLAYER_LOGOUT" then
    if GC.Ledger then GC.Ledger.RecordGold(GetMoney(), GC.Ledger.Context(), nil, true) end
    watchMoney(false)
    if GC.ForeverRoad then GC.ForeverRoad.OnLogout() end
    -- A Forever scan still saving, a slice a frame, is finished before the save is written.
    if GC.ForeverScan and GC.ForeverScan.OnLogout then GC.ForeverScan.OnLogout() end
    -- What a merchant visit still open sold is booked before the save is written.
    if GC.VendorSales then GC.VendorSales.OnClosed(time()) end
  end
end)

-- The chat frame draws in the client's face (ARIALN), so what GoldCap says there goes through
-- GC.Util.ClientText like every other client-font text: here, once, for every caller.
function GC.Print(msg)
  print(GC.Util.ClientText("|cffffd100GoldCap|r: " .. tostring(msg)))
end

function GC.OnSlash(msg)
  -- Plan 3e: the rest of the line goes to the handler (`/gc mount 12g 50s`). Every older handler
  -- takes no argument and ignores it.
  local cmd, rest = GC.Util.SlashArgs(msg)
  local handler = GC.slashHandlers[cmd:lower()]
  if handler then
    handler(rest)
  else
    GC.PrintHelp()
  end
end

-- `/gc` alone, or a word GoldCap does not know: the version, then every command this game has,
-- a line each with what it does. One line of bare names (owner, 2026-11-06) broke mid-command in
-- chat and named only seven of them: none of Forever's, none of retail's disenchant, route or
-- minimap. A command whose file this game does not load has no handler, so no line. Diagnostics
-- (forever, sell, board, purchase, taint, buy, buywait, craft, sellstate) answer in English for
-- support and stay off it.
function GC.PrintHelp()
  local commands = {
    { "sniper", GC.L["open or close the GoldCap window"] },
    { "scan", GC.L["scan the auction house now"] },
    { "upgrades", GC.L["find gear upgrades on the auction house"] },
    { "weights", GC.L["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] },
    { "bags", GC.L["what your bags fetch at a vendor and on the auction house"] },
    { "mount", GC.L["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] },
    { "loot", GC.L["count what you loot: on, off or clear"] },
    { "farm", GC.L["your farming: the FARM tab, mini for the window over the game, reset to start anew"] },
    { "disenchant", GC.L["disenchant your gear one press at a time"] },
    { "route", GC.L["what to put in and take out of the Warband Bank"] },
    { "sales", GC.L["your recent auction house sales"] },
    { "ledger", GC.L["sales and buys over the last 24 hours"] },
    { "companion", GC.L["keep prices fresh with GoldCap Companion"] },
    { "import", GC.L["paste prices copied from goldcap.gg"] },
    { "status", GC.L["which prices GoldCap has and how old they are"] },
    { "welcome", GC.L["what GoldCap does, and how fresh your prices are"] },
    { "minimap", GC.L["show or hide the GoldCap button by the minimap"] },
    { "reset", GC.L["move the window back to the middle of the screen"] },
  }
  GC.Print(GC.L["%s · commands (/goldcap works too):"]:format(GC.version == "dev" and "dev" or "v" .. GC.version))
  for _, command in ipairs(commands) do
    if GC.slashHandlers[command[1]] then
      print(GC.Util.ClientText("   |cffffd100/gc " .. command[1] .. "|r: " .. command[2]))
    end
  end
end

GC.slashHandlers.sniper = function() GC.Sniper.Toggle() end
-- Diagnostic: what this client offers GoldCap, plus a full-scan row-count probe at an open
-- auction house; see Core/ForeverCheck.lua. English on purpose, so not in the help line.
GC.slashHandlers.forever = function() GC.ForeverCheck.Run() end
-- WoW: Forever only: scan now (the same as SCAN on the Deals tab), and the bag totals the scan
-- itself already prints (Core/ForeverValue.lua's PrintBags). Neither is in the help line.
if GC.Game and GC.Game.IsForever(GC.Game.Passport()) then
  -- Through the tab's own press (UI/SniperFrame.lua): the Buy list goes back to GoldCap first.
  GC.slashHandlers.scan = function()
    if GC.Sniper._ForeverScanPress() then GC.Print(GC.L["full scan already in progress"]) end
  end
  GC.slashHandlers.bags = function() GC.ForeverValue.PrintBags() end
  -- Plan 3e: Road to 40 -- set, clear or share the riding cost, or print the road.
  GC.slashHandlers.mount = function(rest) GC.ForeverRoad.Slash(rest) end
  -- Plan 3e: the upgrade finder's stat weights.
  GC.slashHandlers.weights = function(rest) GC.ForeverUpgrades.SlashWeights(rest) end
  -- The GoldCap window on its HERO tab (UI/HeroFrame.lua), away from the auction house too.
  GC.slashHandlers.upgrades = function() GC.Hero.Open() end
  -- Plan 3e: the loot recorder, on or off.
  GC.slashHandlers.loot = function(rest) GC.ForeverLoot.Slash(rest) end
end

-- The way back to a window you cannot reach. Settings' own RESET WINDOW button does the same
-- thing, but it lives INSIDE the window -- no use at all when the window itself has ended up
-- off-screen (a resolution change, another addon moving it, a UI scale that no longer matches
-- the one it was saved on). Same path either way, so there is one behaviour to remember.
GC.slashHandlers.reset = function()
  if GC.SettingsUI and GC.SettingsUI.ResetWindow then GC.SettingsUI.ResetWindow() end
  GC.Print(GC.L["window moved back to the middle of the screen at its default size"])
end
-- Diagnostics for the Sell tab's pricing walk; see GC.Sell.DebugPrint.
GC.slashHandlers.sell = function() if GC.Sell and GC.Sell.DebugPrint then GC.Sell.DebugPrint() end end
GC.slashHandlers.board = function() if GC.Sniper and GC.Sniper.DebugBoard then GC.Sniper.DebugBoard() end end
-- Diagnostics for the commodity purchase path (why a Buy is refused); see GC.Sniper.DebugPurchase.
GC.slashHandlers.purchase = function() if GC.Sniper and GC.Sniper.DebugPurchase then GC.Sniper.DebugPurchase() end end
-- Which fields a purchase click reads, or the auction house ticker writes, count as tainted; see
-- GC.Sniper.DebugTaint. Off the help line like the other diagnostics.
GC.slashHandlers.taint = function() if GC.Sniper and GC.Sniper.DebugTaint then GC.Sniper.DebugTaint() end end
-- Diagnostics for the BUY tab's run/attempt state; see GC.Buy.DebugPrint.
GC.slashHandlers.buy = function() if GC.Buy and GC.Buy.DebugPrint then GC.Buy.DebugPrint() end end
-- The BUY tab's waits, timed: `/gc buywait on|off|show|clear`; see Core/BuyWaitDiag.lua.
GC.slashHandlers.buywait = function(rest) if GC.BuyWaitDiag then GC.BuyWaitDiag.Slash(rest) end end

-- What the last few crafting sessions did, and why the ones that recorded nothing did not.
-- A settled craft is otherwise silent -- it shows up as a cost on the Sell tab and nowhere
-- else -- so without this there is no way to tell "GoldCap did not see that" apart from
-- "GoldCap saw it and could not price it".
GC.slashHandlers.craft = function()
  if not GC.CraftCapture then return end
  local outcomes = GC.CraftCapture.RecentOutcomes()
  if #outcomes == 0 then
    GC.Print("no crafting sessions seen yet this session")
    return
  end
  local function nameOf(itemID)
    if C_Item and C_Item.GetItemNameByID then
      local ok, name = pcall(C_Item.GetItemNameByID, itemID)
      if ok and type(name) == "string" and name ~= "" then return name end
    end
    return "#" .. tostring(itemID)
  end
  for _, outcome in ipairs(outcomes) do
    if outcome.reason then
      GC.Print(("recipe %s: nothing recorded (%s)"):format(
        tostring(outcome.recipeID), outcome.reason))
      for _, made in ipairs(outcome.made or {}) do
        GC.Print(("  made item %s x%s, not among this recipe's outputs"):format(
          tostring(made.itemID), tostring(made.quantity)))
      end
    else
      local units = 0
      for _, output in ipairs(outcome.outputs or {}) do units = units + output.quantity end
      GC.Print(("recipe %s: %d unit%s, %s total, %s each"):format(
        tostring(outcome.recipeID), units, units == 1 and "" or "s",
        GC.Util.CoinText(outcome.total),
        GC.Util.CoinText(outcome.unitCost)))
      -- Whether the Sell tab can attach that cost to a position yet. A craft is recorded
      -- keyless away from the auction house and is keyed on the next Sell refresh there, so
      -- "no key yet" before an auction house visit is expected, and after one is a defect.
      for _, batchID in ipairs(outcome.batchIDs or {}) do
        for _, batch in ipairs(GC.Acquisitions and GC.Acquisitions.GetAll() or {}) do
          if batch.id == batchID then
            GC.Print(("  item %s x%s: %s"):format(tostring(batch.itemID),
              tostring(batch.remainingQty), batch.positionKey or "no key yet"))
          end
        end
      end
    end
    -- Which reagent had no price and why, or which price was not a purchase of this character's.
    for _, line in ipairs(GC.CraftCapture.Describe(outcome, nameOf)) do
      GC.Print("  " .. line)
    end
  end
end

-- A printed recap rather than a frame: the numbers are the deliverable here,
-- and an untested UI window isn't worth carrying until the web dashboard makes
-- the same data properly visible.
GC.slashHandlers.ledger = function()
  local entries = GC.Ledger and GC.Ledger.GetEntries() or {}
  local since = time() - 86400
  local sales, gross, cut, buys, spent = 0, 0, 0, 0, 0
  for i = 1, #entries do
    local e = entries[i]
    if (e.at or 0) >= since then
      if e.kind == "sale" then
        sales = sales + 1
        gross = gross + (e.total or 0)
        cut = cut + (e.cut or 0)
      elseif e.kind == "buy" then
        buys = buys + 1
        spent = spent + (e.total or 0)
      end
    end
  end
  GC.Print((GC.L["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"])
    :format(sales, GC.Util.CoinText(gross), GC.Util.CoinText(cut),
      buys, GC.Util.CoinText(spent)))
end

-- "What did that actually sell for?" had no answer anywhere in the addon. The
-- ledger recorded every sale invoice and only ever reported them as a 24h total,
-- which cannot tell you the price of one item -- and the mail carrying the
-- invoice is gone from the client the moment it is collected, so afterwards
-- this store is the only record that exists.
--
-- `total` is what the buyer paid; `cut` is the auction house's consignment,
-- already deducted from what arrived. Per-unit is what a seller compares against
-- a market price, so it leads.
GC.slashHandlers.sales = function()
  local entries = GC.Ledger and GC.Ledger.GetEntries() or {}
  local sales = {}
  for i = 1, #entries do
    local e = entries[i]
    if e.kind == "sale" and (e.itemName or "") ~= "" then sales[#sales + 1] = e end
  end
  table.sort(sales, function(left, right) return (left.at or 0) > (right.at or 0) end)
  if #sales == 0 then
    GC.Print(GC.L["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"])
    return
  end
  GC.Print(GC.L["recent sales (newest first):"])
  for i = 1, math.min(#sales, 15) do
    local sale = sales[i]
    local qty = (type(sale.qty) == "number" and sale.qty > 0) and sale.qty or 1
    local total = sale.total or 0
    local when = "?"
    if type(sale.at) == "number" and _G.date then
      local ok, formatted = pcall(_G.date, "%d %b %H:%M", sale.at)
      if ok then when = formatted end
    end
    GC.Print((GC.L[" %s  %s  x%d at %s each  (%s total, %s cut)%s"]):format(
      when, sale.itemName, qty, GC.Util.CoinText(math.floor(total / qty)),
      GC.Util.CoinText(total), GC.Util.CoinText(sale.cut or 0),
      sale.pending and "  [not yet paid out]" or ""))
  end
end

-- The minimap's addon compartment (TOC directives, Patch 10.1.0) is the engine's own
-- answer to "give the addon a button"; UI/MinimapButton.lua's, on the minimap itself, is apart from it.
-- Patch 11.0.0 dropped the third menuButtonFrame argument from automatic registrations:
-- the click handler receives (addonName, buttonName) and needs neither.
function GoldCap_OnAddonCompartmentClick()
  GC.Sniper.Toggle()
end

function GoldCap_OnAddonCompartmentEnter(_, button)
  if not GameTooltip or not button then return end
  GameTooltip:SetOwner(button, "ANCHOR_LEFT")
  GameTooltip:AddLine("GoldCap")
  GameTooltip:AddLine(GC.Util.ClientText(GC.L["Open the deals board. /gc for commands."]), 1, 1, 1)
  GameTooltip:Show()
end

function GoldCap_OnAddonCompartmentLeave()
  if GameTooltip then GameTooltip:Hide() end
end

SLASH_GOLDCAP1 = "/goldcap"
-- Item 6 (addon polish batch): a second, shorter alias -- both strings share the same command
-- table entry, no handler change needed.
SLASH_GOLDCAP2 = "/gc"
SlashCmdList.GOLDCAP = GC.OnSlash
