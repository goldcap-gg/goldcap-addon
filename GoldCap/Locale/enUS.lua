local _, GC = ...

-- The English base: every key the addon looks up, mapped to itself. Lookups never need this
-- table -- an absent key already returns itself (Locale/Core.lua) -- it exists so the coverage
-- test has a canonical key list to measure every other language against, and so a translator
-- has one file to read instead of grepping the source.
--
-- Keys are the English sentence, byte for byte. Reword one and you orphan every translation of
-- it, silently, back to English: change the key here and in every locale file together.
GC.Locales.enUS = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · need %d · have %d · buy %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] = " %s  %s  x%d at %s each  (%s total, %s cut)%s",
  [" Companion keeps this fresh: /goldcap companion."] = " Companion keeps this fresh: /goldcap companion.",
  [" · %d keys"] = " · %d keys",
  [" · below cost"] = " · below cost",
  [" · identity unresolved"] = " · identity unresolved",
  [" · stale %ds"] = " · stale %ds",
  [" · watching"] = " · watching",
  [". Check again"] = ". Check again",
  ["%s · commands (/goldcap works too):"] =
    "%s · commands (/goldcap works too):",
  ["open or close the GoldCap window"] =
    "open or close the GoldCap window",
  ["scan the auction house now"] =
    "scan the auction house now",
  ["find gear upgrades on the auction house"] =
    "find gear upgrades on the auction house",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "your stat weights for upgrades, like /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "what your bags fetch at a vendor and on the auction house",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "gold for your mount: set the cost, like /gc mount 100g, or clear, share",
  ["count what you loot: on, off or clear"] =
    "count what you loot: on, off or clear",
  ["disenchant your gear one press at a time"] =
    "disenchant your gear one press at a time",
  ["what to put in and take out of the Warband Bank"] =
    "what to put in and take out of the Warband Bank",
  ["your recent auction house sales"] =
    "your recent auction house sales",
  ["sales and buys over the last 24 hours"] =
    "sales and buys over the last 24 hours",
  ["keep prices fresh with GoldCap Companion"] =
    "keep prices fresh with GoldCap Companion",
  ["paste prices copied from goldcap.gg"] =
    "paste prices copied from goldcap.gg",
  ["which prices GoldCap has and how old they are"] =
    "which prices GoldCap has and how old they are",
  ["what GoldCap does, and how fresh your prices are"] =
    "what GoldCap does, and how fresh your prices are",
  ["show or hide the GoldCap button by the minimap"] =
    "show or hide the GoldCap button by the minimap",
  ["move the window back to the middle of the screen"] =
    "move the window back to the middle of the screen",
  ["%d (whole lot)"] = "%d (whole lot)",
  ["%d ahead of you"] = "%d ahead of you",
  ["%d at %s"] = "%d at %s",
  ["%d caps · %s"] = "%d caps · %s",
  ["%d days"] = "%d days",
  ["%d deals from your last scan. Full Scan to refresh"] = "%d deals from your last scan. Full Scan to refresh",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d filtered out: hard to resell, or under your Min profit per buy",
  ["%d held back"] = "%d held back",
  ["%d hidden: the live check refused them"] = "%d hidden: the live check refused them",
  ["%d hits"] = "%d hits",
  ["%d items for %s (%s, %s)"] = "%d items for %s (%s, %s)",
  ["%d lots, %s asked"] = "%d lots, %s asked",
  ["%d of %d"] = "%d of %d",
  ["%d of %d at or under your cap"] = "%d of %d at or under your cap",
  ["%d of %d done"] = "%d of %d done",
  ["%d prices in one request · books still loading"] = "%d prices in one request · books still loading",
  ["%d refused by live checks. Press %s above to review them"] =
    "%d refused by live checks. Press %s above to review them",
  ["%d units"] = "%d units",
  ["1 unit"] = "1 unit",
  ["%d units · %d prices"] = "%d units · %d prices",
  ["%d · %d/%d covered"] = "%d · %d/%d covered",
  ["%d/%d covered"] = "%d/%d covered",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · %s each · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s per unit    total %s -> %s",
  ["%s ahead"] = "%s ahead",
  ["%s listed · %d min ago"] = "%s listed · %d min ago",
  ["%s listed · just now"] = "%s listed · just now",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s needs a number, for example /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s units in %d prices",
  ["%s · %s under market"] = "%s · %s under market",
  ["%s · at market price"] = "%s · at market price",
  ["%s: %d unit%s without a cost"] = "%s: %d unit%s without a cost",
  ["%s+ ahead"] = "%s+ ahead",
  ["%s+, %d prices read"] = "%s+, %d prices read",
  ["1 lot, %s asked"] = "1 lot, %s asked",
  ["24h trend"] = "24h trend",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "A run of several purchases collapsed onto one line removes every one of them.",
  ["AH answered empty %ds ago"] = "AH answered empty %ds ago",
  ["AH value"] = "AH value",
  ["AH, cheapest version"] = "AH, cheapest version",
  ["AUTO"] = "AUTO",
  ["AUTO · PAUSED: BUY TAB"] = "AUTO · PAUSED: BUY TAB",
  ["AUTO · PAUSED: BUY WINDOW"] = "AUTO · PAUSED: BUY WINDOW",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "AUTO · PAUSED: MAILBOX OPEN",
  ["AUTO · PAUSED: OTHER TAB"] = "AUTO · PAUSED: OTHER TAB",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "Scan starts when you leave that tab: click Buy or GoldCap",
  ["AUTO · PAUSED: SELL TAB"] = "AUTO · PAUSED: SELL TAB",
  ["AUTO · PAUSED: YOUR SEARCH"] = "AUTO · PAUSED: YOUR SEARCH",
  ["AUTO · SCANNING"] = "AUTO · SCANNING",
  ["AUTO · FULL SCAN"] = "AUTO · FULL SCAN",
  ["AUTO · WAITING FOR YOU"] = "AUTO · WAITING FOR YOU",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "AUTO · WAITING: YOUR AH SEARCH",
  ["AUTO · WAITING: ANOTHER ADDON"] = "AUTO · WAITING: ANOTHER ADDON",
  ["AVOID"] = "AVOID",
  ["Above this 24-hour rise the resale exit price is treated as spike-inflated and priced down."] =
    "Above this 24-hour rise the resale exit price is treated as spike-inflated and priced down.",
  ["Above your price: quoted %s, your price %s"] = "Above your price: quoted %s, your price %s",
  ["Alert target"] = "Alert target",
  ["Alerts"] = "Alerts",
  ["All"] = "All",
  ["Asks for a second click to confirm."] = "Asks for a second click to confirm.",
  ["At a vendor"] = "At a vendor",
  ["At your pace you reach it at level %d."] = "At your pace you reach it at level %d.",
  ["At your pace you will be %s short at level 40."] = "At your pace you will be %s short at level 40.",
  ["At your price"] = "At your price",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "The auction house did not answer. GoldCap asks again on its own.",
  ["Auction House is not open"] = "Auction House is not open",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle.",
  ["Avoid"] = "Avoid",
  ["BUY %d"] = "BUY %d",
  ["BUY (unverified)"] = "BUY (unverified)",
  ["Background check"] = "Background check",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect.",
  ["Blizzard's price: %s"] = "Blizzard's price: %s",
  ["Blizzard's price: %s · %d s left"] = "Blizzard's price: %s · %d s left",
  ["Bought"] = "Bought",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money.",
  ["Bundled %s data"] = "Bundled %s data",
  ["Bundled data"] = "Bundled data",
  ["Buy"] = "Buy",
  ["Buy it whole instead"] = "Buy it whole instead",
  ["Buy less"] = "Buy less",
  ["Buy run"] = "Buy run",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s",
  ["Buy: no run selected."] = "Buy: no run selected.",
  ["CANCEL %d"] = "CANCEL %d",
  ["CANCEL LOT?"] = "CANCEL LOT?",
  ["CANCELLING…"] = "CANCELLING…",
  ["COMMODITIES"] = "COMMODITIES",
  ["CONFIRM"] = "CONFIRM",
  ["Cancel lot"] = "Cancel lot",
  ["Cap for %s"] = "Cap for %s",
  ["Change the cap…"] = "Change the cap…",
  ["Could not read that amount. Type it like 12g 50s."] = "Could not read that amount. Type it like 12g 50s.",
  ["Don't skip"] = "Don't skip",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "Everything else checks out. With more gold on this character, this is a buy.",
  ["Everything here is bought"] = "Everything here is bought",
  ["GOLDCAP"] = "GOLDCAP",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name.",
  ["Turn it off in %s."] =
    "Turn it off in %s.",
  ["Share farm sessions"] =
    "Share farm sessions",
  ["Sharing off"] =
    "Sharing off",
  ["Farm sessions are no longer shared."] =
    "Farm sessions are no longer shared.",
  ["HOLDING %d"] = "HOLDING %d",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "Items in your bags that fetch more on the auction house than at a vendor: %d (%s more).",
  ["Items still loading: %d. Open this again in a moment."] =
    "Items still loading: %d. Open this again in a moment.",
  ["Last post may still go up. Wait a minute"] = "Last post may still go up. Wait a minute",
  ["Level 40 reached: %s to go."] = "Level 40 reached: %s to go.",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "Listed at or under the price you set on goldcap.gg (group: %s)",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "Loot counting is off. Type /gc loot clear to remove what was recorded.",
  ["Loot counting is on."] = "Loot counting is on.",
  ["Loot record cleared."] = "Loot record cleared.",
  ["Makes %s"] = "Makes %s",
  ["Market"] = "Market",
  ["Market %s · unverified until a live Check"] = "Market %s · unverified until a live Check",
  ["Mount cost cleared."] = "Mount cost cleared.",
  ["Mount cost set to %s."] = "Mount cost set to %s.",
  ["Needs gold"] = "Needs gold",
  ["No answer yet, listening for a minute"] = "No answer yet, listening for a minute",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "No scan with gear in it yet. Open the auction house and let GoldCap scan it.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5",
  ["Not enough gold on this character to buy what GoldCap finds"] = "Not enough gold on this character to buy what GoldCap finds",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL.",
  ["Nothing on the auction house beats what you wear at your level."] =
    "Nothing on the auction house beats what you wear at your level.",
  ["Nothing to sell"] = "Nothing to sell",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready.",
  ["No auctions up"] = "No auctions up",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "No live auctions on this character. What you post shows up here, with what to cancel and what to leave.",
  ["No match"] = "No match",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "Nothing on this deck matches that search. Clear the box to see everything.",
  ["Still pricing"] = "Still pricing",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "The auction house is still answering. Items show up here as their prices arrive.",
  ["Every cost is known"] = "Every cost is known",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "Every item in your bags already has what you paid on record. Turn off NO COST to see them all.",
  ["Nothing on this list matches."] = "Nothing on this list matches.",
  ["Over cap"] = "Over cap",
  ["PRICE EACH"] = "PRICE EACH",
  ["PRICED TOO LOW %d"] = "PRICED TOO LOW %d",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "Paused while a buy window is open. Buy or close it and Auto carries on.",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on.",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on.",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "Paused while the mailbox is open. Close it and Auto carries on.",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "Paused while you type in the auction house search box. It carries on a few seconds after you leave it.",
  ["Play a little longer for an estimate of your pace."] = "Play a little longer for an estimate of your pace.",
  ["RAISE CAP TO %s"] = "RAISE CAP TO %s",
  ["SET CAP TO %s"] = "SET CAP TO %s",
  ["ROAD TO 40"] = "ROAD TO 40",
  ["Raise cap to %s"] = "Raise cap to %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] =
    "Road to 40 with GoldCap: %s of %s for my mount (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "Road to 40: %s of %s (gold %s, bags %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "Road to 40: you have %s (gold %s, bags %s).",
  ["Runs"] = "Runs",
  ["Cap: %d%%"] = "Cap: %d%%",
  ["%d lines"] = "%d lines",
  ["Search"] = "Search",
  ["Set cap"] = "Set cap",
  ["Skip"] = "Skip",
  ["Skip for now"] = "Skip for now",
  ["Skipped"] = "Skipped",
  ["Stat weights: %s"] = "Stat weights: %s",
  ["The cancel did not go through: the lot is still listed"] = "The cancel did not go through: the lot is still listed",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "The most units one purchase may take. How fast the item sells can still make it fewer.",
  ["The rest is skipped for now"] = "The rest is skipped for now",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "This client does not report item stats, so GoldCap cannot compare gear.",
  ["To buy"] = "To buy",
  ["To craft"] = "To craft",
  ["UNDERCUT %d"] = "UNDERCUT %d",
  ["Unknown stat %s. Use one of: %s"] = "Unknown stat %s. Use one of: %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them.",
  ["Use the default cap"] = "Use the default cap",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "WAITING FOR THE AUCTION HOUSE %d",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop.",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends.",
  ["YOUR LISTS"] = "YOUR LISTS",
  ["YOUR LOTS"] = "YOUR LOTS",
  ["You can pay for it now."] = "You can pay for it now.",
  ["Your cap"] = "Your cap",
  ["Your gold has not grown lately, so there is no pace to estimate."] =
    "Your gold has not grown lately, so there is no pace to estimate.",
  ["a vendor sells it"] = "a vendor sells it",
  ["a vendor sells it for %s each"] = "a vendor sells it for %s each",
  ["a vendor sells it for %s each · the auction house asks %s"] = "a vendor sells it for %s each · the auction house asks %s",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "above the cheapest, inside the cheap quarter · %s units ahead of you",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "above the cheapest, within the day's reach · %s units ahead of you",
  ["age %ss"] = "age %ss",
  ["already in your bags and bank"] = "already in your bags and bank",
  ["at a vendor"] = "at a vendor",
  ["at a vendor · %s each"] = "at a vendor · %s each",
  ["bought"] = "bought",
  ["buy %d of %d"] = "buy %d of %d",
  ["buy %d of %d, have %d in bags and bank"] = "buy %d of %d, have %d in bags and bank",
  ["cheapest seen %s"] = "cheapest seen %s",
  ["clears in ~%dd"] = "clears in ~%dd",
  ["clears in ~%dh"] = "clears in ~%dh",
  ["craft it for %s each"] = "craft it for %s each",
  ["craft it for %s each · %s here"] = "craft it for %s each · %s here",
  ["craft it yourself"] = "craft it yourself",
  ["craft it · %s each"] = "craft it · %s each",
  ["crafted %s"] = "crafted %s",
  ["far below market"] = "far below market",
  ["first in line"] = "first in line",
  ["tied with %s"] = "tied with %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "Costs %s. With your %d%% per-buy limit you need %s on this character.",
  ["fresh"] = "fresh",
  ["hold"] = "hold",
  ["ilvl %d"] = "ilvl %d",
  ["leave these alone"] = "leave these alone",
  ["level %d"] = "level %d",
  ["market %s"] = "market %s",
  ["needs %s"] = "needs %s",
  ["no cost"] = "no cost",
  ["no cost for %d"] = "no cost for %d",
  ["no live price"] = "no live price",
  ["no live quote yet, pricing…"] = "no live quote yet, pricing…",
  ["no market figure for caged pets"] = "no market figure for caged pets",
  ["no market figure for this item level"] = "no market figure for this item level",
  ["not enough gold on this character: you need %s"] = "not enough gold on this character: you need %s",
  ["nothing at or under your cap of %s"] = "nothing at or under your cap of %s",
  ["oldest units sell first"] = "oldest units sell first",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "open the auction house once so GoldCap can tell how these sell",
  ["over your cap"] = "over your cap",
  ["Archive this run"] = "Archive this run",
  ["Archived"] = "Archived",
  ["Restore %s"] = "Restore %s",
  ["COST"] = "COST",
  ["Can't price this"] = "Can't price this",
  ["Cancel"] = "Cancel",
  ["Cancel lot?"] = "Cancel lot?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] = "Cancel this lot and lose its deposit. Click again to confirm",
  ["Cancel timed out"] = "Cancel timed out",
  ["Cancelling lot…"] = "Cancelling lot…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive.",
  ["Cannot post this position"] = "Cannot post this position",
  ["Cannot remove this entry"] = "Cannot remove this entry",
  ["Cannot repost this lot"] = "Cannot repost this lot",
  ["Capped by how fast this actually sells, not by your wallet."] =
    "Capped by how fast this actually sells, not by your wallet.",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "Cheaper listings remain, but at this item's pace they sell through within hours.",
  ["Check"] = "Check",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import.",
  ["Checked against the live order book a moment ago."] =
    "Checked against the live order book a moment ago.",
  ["Checked: %d of the top %d on screen"] = "Checked: %d of the top %d on screen",
  ["Checking prices…"] = "Checking prices…",
  ["Checking prices: waiting for the Auction House…"] = "Checking prices: waiting for the Auction House…",
  ["Checking this item's price…"] = "Checking this item's price…",
  ["Checking..."] = "Checking...",
  ["Clear to buy"] = "Clear to buy",
  ["Click Confirm to post"] = "Click Confirm to post",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "Clicking again deletes this hand-entered cost for good.",
  ["Close"] = "Close",
  ["Commodities: reagents, consumables, gems and enchants the scan found under their region price. These are the rows a live check can approve for buying."] =
    "Commodities: reagents, consumables, gems and enchants the scan found under their region price. These are the rows a live check can approve for buying.",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "Companion keeps prices fresh: /goldcap companion",
  ["Companion sync rejected:"] = "Companion sync rejected:",
  ["Confirm"] = "Confirm",
  ["Confirm the cancel"] = "Confirm the cancel",
  ["Confirm the removal"] = "Confirm the removal",
  ["Copy vendor list"] = "Copy vendor list",
  ["Cost per unit"] = "Cost per unit",
  ["Cost unknown for %d of %d"] = "Cost unknown for %d of %d",
  ["Costs more than your per-buy wallet limit allows."] =
    "Costs more than your per-buy wallet limit allows.",
  ["This lot holds more units than your Max units per buy."] =
    "This lot holds more units than your Max units per buy.",
  ["Could not find the queue's next lot to cancel. Try again"] = "Could not find the queue's next lot to cancel. Try again",
  ["DISC"] = "DISC",
  ["DONE"] = "DONE",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail.",
  ["Discount"] = "Discount",
  ["Discount vs market value from your GoldCap import"] =
    "Discount vs market value from your GoldCap import",
  ["Duration"] = "Duration",
  ["Enlarge the window to see details"] = "Enlarge the window to see details",
  ["Enter a whole quantity"] = "Enter a whole quantity",
  ["Enter an exact positive cost"] = "Enter an exact positive cost",
  ["Entry price (avg fill)"] = "Entry price (avg fill)",
  ["Entry total"] = "Entry total",
  ["FIFO allocations"] = "FIFO allocations",
  ["Fetching a fresh price for this item. Press Post again in a moment"] = "Fetching a fresh price for this item. Press Post again in a moment",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] = "Fetching a fresh price for this lot. Press Cancel lot again in a moment",
  ["Finish the pending post first"] = "Finish the pending post first",
  ["Finish the pending post or repost first"] = "Finish the pending post or repost first",
  ["From goldcap.gg: manage it there"] = "From goldcap.gg: manage it there",
  ["Full pass over them: %.1fs"] = "Full pass over them: %.1fs",
  ["Full pass over them: measuring..."] = "Full pass over them: measuring...",
  ["Gear, pets and recipes need an import that carries the region's prices for them. Paste a fresh string from goldcap.gg."] =
    "Gear, pets and recipes need an import that carries the region's prices for them. Paste a fresh string from goldcap.gg.",
  ["Gold tied up"] = "Gold tied up",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] = "GoldCap can't pin down which bag stack this is",
  ["GoldCap could not tell which region you are playing in, so it is showing bundled US prices. /goldcap import or /goldcap companion loads your own realm's"] =
    "GoldCap could not tell which region you are playing in, so it is showing bundled US prices. /goldcap import or /goldcap companion loads your own realm's",
  ["GoldCap data age"] = "GoldCap data age",
  ["GoldCap keeps checking them while this board is open."] = "GoldCap keeps checking them while this board is open.",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make.",
  ["GoldCap realm median (unverified)"] = "GoldCap realm median (unverified)",
  ["GoldCap region price"] = "GoldCap region price",
  ["GoldCap region price (ilvl %d)"] = "GoldCap region price (ilvl %d)",
  ["GoldCap value"] = "GoldCap value",
  ["GoldCap: Import realm prices"] = "GoldCap: Import realm prices",
  ["GoldCap's"] = "GoldCap's",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "GoldCap's suggestion for this item, and the price it would use.",
  ["Gone"] = "Gone",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "Greyed out means the quote has aged; Post and Repost refresh it before they act.",
  ["HIDDEN %d"] = "HIDDEN %d",
  ["HIDDEN 0"] = "HIDDEN 0",
  ["Held back from cancelling"] = "Held back from cancelling",
  ["Held back from the queue"] = "Held back from the queue",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "How many hours of normal sales a wall under your exit may hold before the deal is refused.",
  ["IN THE LOT"] = "IN THE LOT",
  ["ITEM"] = "ITEM",
  ["ITEMS"] = "ITEMS",
  ["FLIPS"] = "FLIPS",
  ["If it clears"] = "If it clears",
  ["Import"] = "Import",
  ["Import failed:"] = "Import failed:",
  ["Import from goldcap.gg to arm the sniper"] = "Import from goldcap.gg to arm the sniper",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "It will not invent a cost from the market price, so profit stays unknown until you enter one.",
  ["Item"] = "Item",
  ["Item %d"] = "Item %d",
  ["Item level %d, below the %d your price is for"] =
    "Item level %d, below the %d your price is for",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open.",
  ["LISTED"] = "LISTED",
  ["LISTED AS"] = "LISTED AS",
  ["Language"] = "Language",
  ["Language changed. Type /reload to apply it everywhere."] = "Language changed. Type /reload to apply it everywhere.",
  ["Skin"] = "Skin",
  ["Reload now"] = "Reload now",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "the chosen skin could not be applied, so this session uses the GoldCap skin",
  ["Last result: %ds ago"] = "Last result: %ds ago",
  ["Last result: none yet this visit"] = "Last result: none yet this visit",
  ["Listed"] = "Listed",
  ["Listed, all versions"] = "Listed, all versions",
  ["Listed at %s, far below market. Repost."] = "Listed at %s, far below market. Repost.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge.",
  ["Listings"] = "Listings",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY.",
  ["Live ask"] = "Live ask",
  ["Lot cancelled; wait for it to return to bags"] = "Lot cancelled; wait for it to return to bags",
  ["MARKET"] = "MARKET",
  ["MARKET / UNIT"] = "MARKET / UNIT",
  ["MATCH"] = "MATCH",
  ["Market per unit"] = "Market per unit",
  ["Market reference"] = "Market reference",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum.",
  ["%d found under your %s minimum profit."] = "%d found under your %s minimum profit.",
  ["Lower it in Settings to see them."] = "Lower it in Settings to see them.",
  ["%d hidden: under your %s minimum profit"] = "%d hidden: under your %s minimum profit",
  ["Type it with a unit: 50c, 5s or 1g"] = "Type it with a unit: 50c, 5s or 1g",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger.",
  ["Missing cost"] = "Missing cost",
  ["NO COST"] = "NO COST",
  ["NO LIVE PRICE YET"] = "NO LIVE PRICE YET",
  ["NOTHING TO CANCEL"] = "NOTHING TO CANCEL",
  ["Needs a live price check before it can be bought."] =
    "Needs a live price check before it can be bought.",
  ["Never spend more than this share of your gold on one purchase."] =
    "Never spend more than this share of your gold on one purchase.",
  ["No deals passed the safety checks right now."] = "No deals passed the safety checks right now.",
  ["No deals to show, and no realm prices yet."] = "No deals to show, and no realm prices yet.",
  ["No deals yet."] = "No deals yet.",
  ["No exact auction key"] = "No exact auction key",
  ["No exact bag stack"] = "No exact bag stack",
  ["No exact bag variant"] = "No exact bag variant",
  ["No gear, pets or recipes under their region price right now."] = "No gear, pets or recipes under their region price right now.",
  ["No live listings came back for this item."] = "No live listings came back for this item.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "No region reference for this item yet. Import again once goldcap.gg publishes one.",
  ["No safe resale price could be worked out."] = "No safe resale price could be worked out.",
  ["No sales data for this item."] = "No sales data for this item.",
  ["Not enough units on the Auction House to fill that quantity."] =
    "Not enough units on the Auction House to fill that quantity.",
  ["The deposit outweighs the gain and is lost if unsold"] = "The deposit outweighs the gain and is lost if unsold",
  ["Nothing is being held back."] = "Nothing is being held back.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "Nothing left to sell against after this buy, so there is no exit price.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "Nothing listed matches the item level the reference price was measured on.",
  ["Nothing listed on the AH right now"] = "Nothing listed on the AH right now",
  ["Nothing queued to cancel"] = "Nothing queued to cancel",
  ["Nothing queued to post"] = "Nothing queued to post",
  ["Nothing to remove"] = "Nothing to remove",
  ["Nothing to watch on this board yet."] = "Nothing to watch on this board yet.",
  ["ON THE AUCTION HOUSE"] = "ON THE AUCTION HOUSE",
  ["On the AH now"] = "On the AH now",
  ["Cheapest"] = "Cheapest",
  ["One list per subgroup"] = "One list per subgroup",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime.",
  ["Open the Auction House first."] = "Open the Auction House first.",
  ["Open the Auction House to begin scanning."] = "Open the Auction House to begin scanning.",
  ["Open the deals board. /gc for commands."] = "Open the deals board. /gc for commands.",
  ["POSTING…"] = "POSTING…",
  ["PRICE"] = "PRICE",
  ["PRICE ROSE %.1fx"] = "PRICE ROSE %.1fx",
  ["PRICING…"] = "PRICING…",
  ["PROFIT"] = "PROFIT",
  ["PROFIT / UNIT"] = "PROFIT / UNIT",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] = "Pair or update the GoldCap Companion to see profit from goldcap.gg",
  ["Paste your realm string from goldcap.gg and press Import."] = "Paste your realm string from goldcap.gg and press Import.",
  ["Per-unit price of this auction"] = "Per-unit price of this auction",
  ["Coins"] =
    "Coins",
  ["Whisper"] =
    "Whisper",
  ["Map ping"] =
    "Map ping",
  ["Ready check"] =
    "Ready check",
  ["Position scope changed"] = "Position scope changed",
  ["Post"] = "Post",
  ["Post above the cheapest"] = "Post above the cheapest",
  ["Post confirmation expired"] = "Post confirmation expired",
  ["SELL: post next"] = "SELL: post next",
  ["SELL: next item"] = "SELL: next item",
  ["SELL: previous item"] = "SELL: previous item",
  ["SELL: skip item"] = "SELL: skip item",
  ["Posted"] = "Posted",
  ["Posting failed"] = "Posting failed",
  ["Posting unavailable"] = "Posting unavailable",
  ["Posting…"] = "Posting…",
  ["Press Full Scan to find deals."] = "Press Full Scan to find deals.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "Press Scan to search the whole auction house once, or Auto to keep scanning.",
  ["Previous removal selection cleared"] = "Previous removal selection cleared",
  ["Previous repost selection cleared"] = "Previous repost selection cleared",
  ["Price"] = "Price",
  ["Priced from bundled sample data, not from your realm."] =
    "Priced from bundled sample data, not from your realm.",
  ["Prices up to date"] = "Prices up to date",
  ["Prices up to date · %d did not answer"] = "Prices up to date · %d did not answer",
  ["Pricing %d/%d…"] = "Pricing %d/%d…",
  ["Pricing paused while you use the Auction House"] = "Pricing paused while you use the Auction House",
  ["Pricing…"] = "Pricing…",
  ["Profit"] = "Profit",
  ["Profit per unit"] = "Profit per unit",
  ["No profit figure for this sale."] = "No profit figure for this sale.",
  ["Purchases are turned off in this build."] = "Purchases are turned off in this build.",
  ["Press Buy again to buy this quantity"] = "Press Buy again to buy this quantity",
  ["QTY"] = "QTY",
  ["Quantity exceeds missing units"] = "Quantity exceeds missing units",
  ["Quantity is capped by how fast this item actually sells."] =
    "Quantity is capped by how fast this item actually sells.",
  ["READY"] = "READY",
  ["REFRESH"] = "REFRESH",
  ["REFUSED %d"] = "REFUSED %d",
  ["Reason"] = "Reason",
  ["Refresh"] = "Refresh",
  ["Refresh waiting for prior result"] = "Refresh waiting for prior result",
  ["Refreshing listings…"] = "Refreshing listings…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling.",
  ["Refused so far: %d"] = "Refused so far: %d",
  ["Removal confirmation expired"] = "Removal confirmation expired",
  ["Remove"] = "Remove",
  ["Remove this cost"] = "Remove this cost",
  ["Remove?"] = "Remove?",
  ["Removed"] = "Removed",
  ["Removed %d entries"] = "Removed %d entries",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "Removes every entered-by-hand purchase in this run. Click again to confirm",
  ["Removes this entered-by-hand purchase. Click again to confirm"] = "Removes this entered-by-hand purchase. Click again to confirm",
  ["Repost confirmation expired"] = "Repost confirmation expired",
  ["SAFE +%s"] = "SAFE +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "SAFE = the live check approved this buy, at the profit shown",
  ["SCAN"] = "SCAN",
  ["SCANNING…"] = "SCANNING…",
  ["Sales are costed from your oldest units first"] = "Sales are costed from your oldest units first",
  ["Sales evidence"] = "Sales evidence",
  ["Sell it on the AH"] = "Sell it on the AH",
  ["Sell it on the AH (deposit not counted)"] = "Sell it on the AH (deposit not counted)",
  ["Sell it to a vendor"] = "Sell it to a vendor",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "Sell now: the price is not below recent sales",
  ["The price is %d%% below recent sales"] = "The price is %d%% below recent sales",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "Upgrade: %s over your %s",
  ["Upgrade: %s, nothing worn there"] = "Upgrade: %s, nothing worn there",
  ["%s DPS"] = "%s DPS",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "Speed %s to %s",
  ["You can wear it in %d levels"] = "You can wear it in %d levels",
  ["You can wear it next level"] = "You can wear it next level",
  ["Not an upgrade for your %s: nothing here you use"] = "Not an upgrade for your %s: nothing here you use",
  ["Sell-through"] = "Sell-through",
  ["Sellers"] = "Sellers",
  ["Sells too rarely: you would be holding it for a long time."] =
    "Sells too rarely: you would be holding it for a long time.",
  ["Set cost"] = "Set cost",
  ["Settings"] = "Settings",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "Skip a buy unless it clears at least this much after the AH cut.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "Skip a buy unless the profit is at least this share of what you pay.",
  ["Snapshot value"] = "Snapshot value",
  ["Sold per day"] = "Sold per day",
  ["Sold in the last 24h"] = "Sold in the last 24h",
  ["Sold/day"] = "Sold/day",
  ["Sort by it to decide what to Check first, not to decide what to buy."] = "Sort by it to decide what to Check first, not to decide what to buy.",
  ["Source"] = "Source",
  ["Source age"] = "Source age",
  ["Split into reagents (craft %d×)"] = "Split into reagents (craft %d×)",
  ["Game language"] = "Game language",
  ["Status"] = "Status",
  ["DEALS: next step"] = "DEALS: next step",
  ["DEALS: next deal"] = "DEALS: next deal",
  ["DEALS: previous deal"] = "DEALS: previous deal",
  ["DEALS: hide deal"] = "DEALS: hide deal",
  ["Buy with the mouse wheel"] = "Buy with the mouse wheel",
  ["To post"] = "To post",
  ["My lots"] = "My lots",
  ["WHEEL"] = "WHEEL",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house.",
  ["The wheel buys. Press the button to scroll again"] = "The wheel buys. Press the button to scroll again",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window.",
  ["Buying"] = "Buying",
  ["Post with the mouse wheel"] = "Post with the mouse wheel",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house.",
  ["The wheel posts. Press the button to scroll again"] = "The wheel posts. Press the button to scroll again",
  ["Passed over %s: %s"] = "Passed over %s: %s",
  ["the game asks you to confirm it"] = "the game asks you to confirm it",
  ["Stress exit unit"] = "Stress exit unit",
  ["Stress profit"] = "Stress profit",
  ["THE BOOK"] = "THE BOOK",
  ["TREND"] = "TREND",
  ["Tell GoldCap what you actually paid for these units."] =
    "Tell GoldCap what you actually paid for these units.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "The Auction House would not quote a deposit, so the cost is unknown.",
  ["The BUY tab never pays more than this share of the usual price for a line; it buys what fits and leaves the rest."] =
    "The BUY tab never pays more than this share of the usual price for a line; it buys what fits and leaves the rest.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] = "The Companion is syncing, but this addon could not read what it wrote:",
  ["The auction house did not answer. Try again"] =
    "The auction house did not answer. Try again",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "The board tiered this off the imported snapshot. The live book does not back it.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "The button waits a moment before it can be pressed, so this is never an accidental double-click.",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "The cheapest listing is no longer far enough under the reference price.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk.",
  ["Waiting for a fresh look at this piece's market."] =
    "Waiting for a fresh look at this piece's market.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "The data for this item is malformed, so GoldCap refuses to guess.",
  ["The liquidity data is not reliable enough to act on."] =
    "The liquidity data is not reliable enough to act on.",
  ["The market value is an estimate, not a measurement."] =
    "The market value is an estimate, not a measurement.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge.",
  ["The price is falling; buying into it is how you get stuck."] =
    "The price is falling; buying into it is how you get stuck.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price.",
  ["The price moved: part of this quote may be above your price"] =
    "The price moved: part of this quote may be above your price",
  ["The price moved and the trade is no longer safe."] =
    "The price moved and the trade is no longer safe.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "The profit does not clear your minimum once the 5% cut and deposit are paid.",
  ["What this buy would make is under your minimum profit."] =
    "What this buy would make is under your minimum profit.",
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "The run's vendor reagents. Press Ctrl+C to copy the list.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "There is no undo. Clicking asks for a second click to confirm.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "This is a realm item, and GoldCap only verifies commodity prices.",
  ["Too few sellers to read a real price."] = "Too few sellers to read a real price.",
  ["Too little of what is listed actually sells."] = "Too little of what is listed actually sells.",
  ["Too little price history to trust the value."] = "Too little price history to trust the value.",
  ["Total cost to buy this auction"] = "Total cost to buy this auction",
  ["Total: %s"] = "Total: %s",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "Type a price in gold, or clear the box to use GoldCap's",
  ["UNDERCUT"] = "UNDERCUT",
  ["UNIT"] = "UNIT",
  ["Unit price"] = "Unit price",
  ["Unknown"] = "Unknown",
  ["Unknown item"] = "Unknown item",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "Unknown means the cost side is incomplete. Fill it in with Set cost.",
  ["VERDICT"] = "VERDICT",
  ["Vendor list"] = "Vendor list",
  ["Verdict"] = "Verdict",
  ["WATCH"] = "WATCH",
  ["WATCH (computed SAFE)"] = "WATCH (computed SAFE)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "WATCH = the live check refused it. Hover the row for the reason",
  ["WHAT TO DO"] = "WHAT TO DO",
  ["WHAT YOU PAID"] = "WHAT YOU PAID",
  ["Waiting for Auction House…"] = "Waiting for Auction House…",
  ["Waiting for a live price"] = "Waiting for a live price",
  ["Waiting for the Auction House…"] = "Waiting for the Auction House…",
  ["Waiting for the purchase to finish…"] = "Waiting for the purchase to finish…",
  ["Watching closely: %d item%s"] = "Watching closely: %d item%s",
  ["Watching: pinned, but not a deal right now"] = "Watching: pinned, but not a deal right now",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "What one of these actually cost you, averaged over the purchases still on hand.",
  ["What to do"] = "What to do",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost.",
  ["Won't buy"] = "Won't buy",
  ["Worst case back"] = "Worst case back",
  ["YOU GET"] = "YOU GET",
  ["YOUR PRICE"] = "YOUR PRICE",
  ["You get"] = "You get",
  ["You paid"] = "You paid",
  ["You pay"] = "You pay",
  ["You would get"] = "You would get",
  ["You would pay"] = "You would pay",
  ["Your call"] = "Your call",
  ["Your minimum"] = "Your minimum",
  ["Your price"] = "Your price",
  ["a purchase landed that GoldCap could not attribute"] = "a purchase landed that GoldCap could not attribute",
  ["a purchase landed that GoldCap could not price"] = "a purchase landed that GoldCap could not price",
  ["a unit, at or under your price of %s"] = "a unit, at or under your price of %s",
  ["right-click to skip or change the cap"] = "right-click to skip or change the cap",
  ["seen %s ago"] = "seen %s ago",
  ["skipped for now"] = "skipped for now",
  ["skipped for this session, it stays on the list"] = "skipped for this session, it stays on the list",
  ["still on the list: %d at a vendor · %d to craft"] = "still on the list: %d at a vendor · %d to craft",
  ["sure profit: a vendor pays %s each"] =
    "sure profit: a vendor pays %s each",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown",
  ["Checked against the live auction house a moment ago."] =
    "Checked against the live auction house a moment ago.",
  ["alert group · %d hits"] = "alert group · %d hits",
  ["another purchase is in flight"] = "another purchase is in flight",
  ["another purchase took over: nothing was confirmed"] =
    "another purchase took over: nothing was confirmed",
  ["any figure here would be invented out of the very number being refused"] =
    "any figure here would be invented out of the very number being refused",
  ["at or under your price. Click Buy to purchase"] =
    "at or under your price. Click Buy to purchase",
  ["auction house error"] = "auction house error",
  ["auto off"] = "auto off",
  ["auto-synced"] = "auto-synced",
  ["auto-synced %dh ago"] = "auto-synced %dh ago",
  ["auto-synced data for %s loaded (%s old)"] = "auto-synced data for %s loaded (%s old)",
  ["auto-synced data stale: /goldcap import"] = "auto-synced data stale: /goldcap import",
  ["auto: paused"] = "auto: paused",
  ["auto: browsing gear"] = "auto: browsing gear",
  ["below the %s breakeven"] = "below the %s breakeven",
  ["below cost"] = "below cost",
  ["below the %s you paid"] = "below the %s you paid",
  ["big buy"] = "big buy",
  ["bought %d"] = "bought %d",
  ["bought %d x %s"] = "bought %d x %s",
  ["bought %d after AH close"] = "bought %d after AH close",
  ["buying commodity..."] = "buying commodity...",
  ["buying..."] = "buying...",
  ["cap: alert target"] = "cap: alert target",
  ["cheapest not yours %s"] = "cheapest not yours %s",
  ["checking live price..."] = "checking live price...",
  ["checking live safety..."] = "checking live safety...",
  ["commodity purchase failed"] = "commodity purchase failed",
  ["confirmed commodity purchase failed after AH close"] = "confirmed commodity purchase failed after AH close",
  ["confirming purchase..."] = "confirming purchase...",
  ["confirming..."] = "confirming...",
  ["cost basis incomplete. Set costs to get repost advice"] = "cost basis incomplete. Set costs to get repost advice",
  ["craft"] = "craft",
  ["craft it: %s = %s each"] = "craft it: %s = %s each",
  ["deals %s · items %s · filtered %s"] = "deals %s · items %s · filtered %s",
  ["done"] = "done",
  ["due, will be asked next pass"] = "due, will be asked next pass",
  ["fair"] = "fair",
  ["finish the pending buy first"] = "finish the pending buy first",
  ["from %s"] = "from %s",
  ["deals %s · items %s"] = "deals %s · items %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "the server cut the full scan short: deals from lowest prices only",
  ["full scan already in progress"] = "full scan already in progress",
  ["full scan interrupted. Confirm your purchase"] = "full scan interrupted. Confirm your purchase",
  ["full scan stalled. Press Full Scan to retry"] = "full scan stalled. Press Full Scan to retry",
  ["full scan stalled, retrying shortly"] = "full scan stalled, retrying shortly",
  ["full scan stopped. Press %s to run it again"] =
    "full scan stopped. Press %s to run it again",
  ["gone / price changed"] = "gone / price changed",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string.",
  ["strong"] = "strong",
  ["identity unresolved (variant item, not priced by design)"] = "identity unresolved (variant item, not priced by design)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "if you buy all %d and sell them back at the price standing there now",
  ["import %dh old"] = "import %dh old",
  ["import stale: /goldcap import or /goldcap companion"] = "import stale: /goldcap import or /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] = "imported %d items for %s (%s). Prices are live now.",
  ["in bags %d · in bank %d"] = "in bags %d · in bank %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "in bags %d · in bank %d · in the mailbox %d",
  ["in the mail"] = "in the mail",
  ["includes %d for crafting %s"] = "includes %d for crafting %s",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "is what this market absorbs. Past that you are buying stock you will sit on",
  ["it could not be read (%s)"] = "it could not be read (%s)",
  ["it is %s old, and the prices you imported are newer"] = "it is %s old, and the prices you imported are newer",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "it is for a region this build of GoldCap does not know. Update the addon",
  ["it is for another region than the prices loaded"] = "it is for another region than the prices loaded",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "it is in a format this build of GoldCap cannot read. Update the addon",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "it is larger than this build of GoldCap can read. Update the addon",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "it was set aside when other prices were loaded this session. /reload to use it again",
  ["item %d"] = "item %d",
  ["%s: %s"] = "%s: %s",
  ["item level %d+"] = "item level %d+",
  ["item variant unresolved"] = "item variant unresolved",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] = "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["its date cannot be right. Check this computer's clock"] =
    "its date cannot be right. Check this computer's clock",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] = "last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent",
  ["last live price %s ago"] = "last live price %s ago",
  ["listing gone: already bought out or price changed"] = "listing gone: already bought out or price changed",
  ["listing gone: bought out or repriced"] = "listing gone: bought out or repriced",
  ["live safety confirmed. Click Buy to purchase"] = "live safety confirmed. Click Buy to purchase",
  ["live verification required"] = "live verification required",
  ["the cheapest is %s, your cap is %s"] = "the cheapest is %s, your cap is %s",
  ["weak"] = "weak",
  ["manual import"] = "manual import",
  ["manual import. Companion keeps this fresh: /goldcap companion"] = "manual import. Companion keeps this fresh: /goldcap companion",
  ["needs a fresh price. Press REFRESH"] =
    "needs a fresh price. Press REFRESH",
  ["no answer %ds ago, resting"] = "no answer %ds ago, resting",
  ["no answer from the auction house"] = "no answer from the auction house",
  ["no answer. Check your mail"] = "no answer. Check your mail",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it.",
  ["no live price yet"] = "no live price yet",
  ["no prices yet: /goldcap companion or /goldcap import"] = "no prices yet: /goldcap companion or /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] = "no purchase confirmation received. Cancel and retry",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices",
  ["no stock in bags or listed, nothing to price for"] = "no stock in bags or listed, nothing to price for",
  ["none"] = "none",
  ["not enough gold: total %s, you have %s"] = "not enough gold: total %s, you have %s",
  ["not enough gold for this quote. Cancel"] = "not enough gold for this quote. Cancel",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "not enough units left for that quantity, re-checking what remains...",
  ["not ready to cancel"] = "not ready to cancel",
  ["not ready to post"] = "not ready to post",
  ["nothing in your bags to price"] = "nothing in your bags to price",
  ["nothing listed"] = "nothing listed",
  ["nothing listed: posts at your price"] = "nothing listed: posts at your price",
  ["nothing on offer"] = "nothing on offer",
  ["of %d"] = "of %d",
  ["off"] = "off",
  ["on"] = "on",
  ["on %s"] = "on %s",
  ["or paste a string from goldcap.gg with /goldcap import."] = "or paste a string from goldcap.gg with /goldcap import.",
  ["paid %s each"] = "paid %s each",
  ["paid sale unresolved"] = "paid sale unresolved",
  ["placing bid..."] = "placing bid...",
  ["plan updated on goldcap.gg"] = "plan updated on goldcap.gg",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "previous commodity purchase settled. %s to re-check the price",
  ["price changed after you closed the buy window: nothing was bought"] =
    "price changed after you closed the buy window: nothing was bought",
  ["price confirmed. Click Buy to purchase"] = "price confirmed. Click Buy to purchase",
  ["price moved to %s"] = "price moved to %s",
  ["price rose %.1fx, still safe. Confirm"] = "price rose %.1fx, still safe. Confirm",
  ["price stands %d of %d"] = "price stands %d of %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market",
  ["purchase canceled"] = "purchase canceled",
  ["purchase complete"] = "purchase complete",
  ["purchase failed. Try again"] = "purchase failed. Try again",
  ["purchase identity unresolved"] = "purchase identity unresolved",
  ["purchase pending exact cost"] = "purchase pending exact cost",
  ["purchase total unavailable. Check your mail"] = "purchase total unavailable. Check your mail",
  ["quote %s. Click Confirm to buy"] = "quote %s. Click Confirm to buy",
  ["quote %ss ago"] = "quote %ss ago",
  ["quote expired. Refresh to re-check the price"] = "quote expired. Refresh to re-check the price",
  ["quote expires in %d s. Click Confirm to buy"] =
    "quote expires in %d s. Click Confirm to buy",
  ["..."] = "...",
  ["re-checking what remains at a safe price..."] = "re-checking what remains at a safe price...",
  ["recent sales (newest first):"] = "recent sales (newest first):",
  ["region %s · bundled: %d items (%s), imported: %s"] = "region %s · bundled: %d items (%s), imported: %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "region corrected on %d ledger rows; %d sales matched back to their stock",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "named the item of %d sales recorded without it; %d matched back to their stock",
  ["relisting now would lock in a loss or a stall. Hold"] = "relisting now would lock in a loss or a stall. Hold",
  ["removed %d duplicate purchase record left by a mail-scan bug"] = "removed %d duplicate purchase record left by a mail-scan bug",
  ["removed %d duplicate purchase records left by a mail-scan bug"] = "removed %d duplicate purchase records left by a mail-scan bug",
  -- Core/GoneStock.lua: purchases no place holds any more, written off on their own.
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "stopped counting %d units as stock: no character of yours holds them any more",
  ["removed %d duplicate sale record left by a mail-scan bug"] = "removed %d duplicate sale record left by a mail-scan bug",
  ["removed %d duplicate sale records left by a mail-scan bug"] = "removed %d duplicate sale records left by a mail-scan bug",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "took out purchases a mail-scan bug had filed under the wrong item",
  ["run imported: %s (%d lines)"] = "run imported: %s (%d lines)",
  ["sale name ambiguous"] = "sale name ambiguous",
  ["sale proceeds pending"] = "sale proceeds pending",
  ["scanning auction house..."] = "scanning auction house...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] = "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "sells %s/day",
  ["session: %d snipes, spent %s, ~%s est. profit"] = "session: %d snipes, spent %s, ~%s est. profit",
  ["sniped (listing changed on rescan)"] = "sniped (listing changed on rescan)",
  ["sniped for "] = "sniped for ",
  ["stack not identified"] = "stack not identified",
  ["starting full scan..."] = "starting full scan...",
  ["stopped watching %s"] = "stopped watching %s",
  ["that does not look like a GoldCap import string"] = "that does not look like a GoldCap import string",
  ["that looks like two import strings pasted together. Paste just one"] =
    "that looks like two import strings pasted together. Paste just one",
  ["that string carried no prices"] = "that string carried no prices",
  ["that string does not name a realm"] = "that string does not name a realm",
  ["that string is too long to import"] = "that string is too long to import",
  ["the Auction House has not answered for this item yet"] = "the Auction House has not answered for this item yet",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "the Companion wrote an empty copy. Let it sync, then /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "the Companion wrote it with no prices. Let it sync, then /reload",
  ["the Companion wrote prices this addon could not read:"] = "the Companion wrote prices this addon could not read:",
  ["the auction house has not sent details for these yet"] =
    "the auction house has not sent details for these yet",
  ["the auction house reported an error"] = "the auction house reported an error",
  ["the import failed (%s)"] = "the import failed (%s)",
  ["the last attempt is still settling, checking the price again..."] =
    "the last attempt is still settling, checking the price again...",
  ["the run changed. Start again"] = "the run changed. Start again",
  ["the run string is not valid"] = "the run string is not valid",
  ["there was nothing to import"] = "there was nothing to import",
  ["this build of GoldCap does not know that region. Update the addon"] =
    "this build of GoldCap does not know that region. Update the addon",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] = "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "to clear %d units at %s sold a day, with %s tied up the whole time",
  ["took too long. Try again"] = "took too long. Try again",
  ["unavailable"] = "unavailable",
  ["under GoldCap's own floor of %s"] = "under GoldCap's own floor of %s",
  ["unknown evidence"] = "unknown evidence",
  ["usually cheapest around %s · %d%%"] = "usually cheapest around %s · %d%%",
  ["vendor"] = "vendor",
  ["vs %s at the auction house · right-click to buy it whole"] =
    "vs %s at the auction house · right-click to buy it whole",
  ["vs %s at the auction house · right-click to split"] =
    "vs %s at the auction house · right-click to split",
  ["waiting for previous commodity purchase to settle"] = "waiting for previous commodity purchase to settle",
  ["waiting for previous search result to settle"] = "waiting for previous search result to settle",
  ["waiting..."] = "waiting...",
  ["wall"] = "wall",
  ["wall %s at %s: match its price to sell first"] =
    "wall %s at %s: match its price to sell first",
  ["wall %s at %s behind you"] = "wall %s at %s behind you",
  ["watching %s closely, re-checked every few seconds"] = "watching %s closely, re-checked every few seconds",
  ["whole-market data not in use: %s"] = "whole-market data not in use: %s",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)",
  ["window moved back to the middle of the screen at its default size"] =
    "window moved back to the middle of the screen at its default size",
  ["worst case, selling all %d back into the price standing there now"] =
    "worst case, selling all %d back into the price standing there now",
  ["worth cancelling"] = "worth cancelling",
  ["would sell at a loss"] = "would sell at a loss",
  ["you have enough gold for this now. Check again"] = "you have enough gold for this now. Check again",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import).",
  ["you take %d"] = "you take %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "your game client has no font for this language, so the text will show as empty boxes",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import).",
  ["your price is above every level shown"] = "your price is above every level shown",
  ["your saved purchase records are damaged. Cost tracking is off, the rest of GoldCap is running"] =
    "your saved purchase records are damaged. Cost tracking is off, the rest of GoldCap is running",
  ["your scan, %s ago"] = "your scan, %s ago",
  ["yours"] = "yours",
  ["yours ×%s"] = "yours ×%s",
  ["~%dd to reach you"] = "~%dd to reach you",
  ["~%dh to reach you"] = "~%dh to reach you",
  ["×%d in bags"] = "×%d in bags",
  ["×%d in your bags · Post lists %d of them, the largest stack"] = "×%d in your bags · Post lists %d of them, the largest stack",
  ["×%d in your bags · no stack GoldCap can identify exactly"] = "×%d in your bags · no stack GoldCap can identify exactly",
  ["×%d in your bags, ready to list"] = "×%d in your bags, ready to list",
  ["×%d listed"] = "×%d listed",
  ["×%d listed at %s each"] = "×%d listed at %s each",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · bought %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · made %s · %s",
  ["- = nothing is checking this row right now"] = "- = nothing is checking this row right now",
  ["… = a live check is queued for this row"] = "… = a live check is queued for this row",
  ["▲%d%% over the alert target"] = "▲%d%% over the alert target",
  ["▲%d%% over usual"] = "▲%d%% over usual",
  ["▲%d%% over your cap"] = "▲%d%% over your cap",
  -- WoW: Forever's own scan (Core/ForeverScan.lua): auto on opening the auction house, and SCAN
  -- on the Deals tab.
  ["Scanning the auction house…"] = "Scanning the auction house…",
  ["do not close the auction house"] = "do not close the auction house",
  ["%s lots scanned and saved"] = "%s lots scanned and saved",
  ["%s items scanned and saved"] = "%s items scanned and saved",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "The full scan is cooling down (%d min left). Scanning by browsing instead",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "The auction house did not answer the full scan. Scanning by browsing instead",
  ["reading the auction house: %s of %s lots"] = "reading the auction house: %s of %s lots",
  ["receiving the auction house list: %s lots so far"] = "receiving the auction house list: %s lots so far",
  ["The scan found nothing to save"] = "The scan found nothing to save",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house.",
  ["Next full list in %d min."] = "Next full list in %d min.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "The next full list is ready: press SCAN, or Auto asks for it on its own.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "Your bags: %s at a vendor, %s on the AH after its cut",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "The Sell tab's POST button lists everything worth more than a vendor pays, one click each.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "Your bags: %s at a vendor. Scan the auction house to see what they would fetch there.",
  ["a vendor pays more: sell it there"] = "a vendor pays more: sell it there",
  ["vendor pays more"] = "vendor pays more",
  -- The Deals board in WoW: Forever (UI/SniperFrame.lua, task 4 of the 3c plan): the scan's own
  -- rows, the kind on the chip, the dim name suffix, the row tooltip's whole sentence, and the
  -- two empty states. No "≤": the bundled monospace font has no glyph for it.
  ["Below vendor"] = "Below vendor",
  ["Under market"] = "Under market",
  ["stress exit, %s each"] = "stress exit, %s each",
  ["sold at the AH value, %s"] = "sold at the AH value, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "Sold at the AH value of %s, the %d make %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "If it must sell now, a copper under the next listing at %s: %s.",
  ["STRESS EXIT"] = "STRESS EXIT",
  ["This visit"] = "This visit",
  ["Bought: %d, spent: %s"] = "Bought: %d, spent: %s",
  ["What they should make once sold: %s"] = "What they should make once sold: %s",
  ["1 buy"] = "1 buy",
  ["%d buys"] = "%d buys",
  ["profit once all of it sells"] = "profit once all of it sells",
  ["deals sniped"] = "deals sniped",
  ["spent"] = "spent",
  ["return"] = "return",
  ["Best finds"] = "Best finds",
  ["bought for %s"] = "bought for %s",
  ["bought %d for %s"] = "bought %d for %s",
  ["Click for your best finds."] = "Click for your best finds.",
  ["Not looking for deals"] = "Not looking for deals",
  ["Press AUTO to start"] = "Press AUTO to start",
  ["Waiting for you to buy, %s s"] = "Waiting for you to buy, %s s",
  ["Waiting for you, %s s"] = "Waiting for you, %s s",
  ["Waiting, %s s"] = "Waiting, %s s",
  ["Scanning the auction house"] = "Scanning the auction house",
  ["Looking for new listings"] = "Looking for new listings",
  ["Looking through pets"] = "Looking through pets",
  ["Looking through armor"] = "Looking through armor",
  ["Looking through weapons"] = "Looking through weapons",
  ["Next check in %s s"] = "Next check in %s s",
  ["Checking %s items"] = "Checking %s items",
  ["Looking through the auction house"] = "Looking through the auction house",
  ["Looking for deals"] = "Looking for deals",
  ["No deals"] = "No deals",
  ["1 deal"] = "1 deal",
  ["%s in the last 5 min"] = "%s in the last 5 min",
  ["%s in 5 min"] = "%s in 5 min",
  ["AUTO in the last 5 minutes"] = "AUTO in the last 5 minutes",
  ["Looked cheap"] = "Looked cheap",
  ["Checked at the auctioneer"] = "Checked at the auctioneer",
  ["Worth buying"] = "Worth buying",
  ["A full scan is running."] = "A full scan is running.",
  ["The next full scan is in %s min."] = "The next full scan is in %s min.",
  ["A full scan can start now."] = "A full scan can start now.",
  ["Searching"] = "Searching",
  ["Scanning"] = "Scanning",
  ["ALL ON GOLDCAP.GG"] = "ALL ON GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "buy at %s or less, vendor pays %s",
  ["buy at %s or less, AH value %s"] = "buy at %s or less, AH value %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "Buy at or under %s: a vendor pays %s each. This buy makes %s.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit.",
  ["under the vendor price. Click Buy to purchase"] =
    "under the vendor price. Click Buy to purchase",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "far under the market, resale speed unknown. Click Buy to purchase",
  ["No deals in your last scan."] = "No deals in your last scan.",
  ["Full scan of the auction house…"] = "Full scan of the auction house…",
  ["Deals appear as soon as the scan finds them."] = "Deals appear as soon as the scan finds them.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap looks for items listed cheaper than they are worth. SCAN looks again.",
  ["No scan of this auction house yet."] = "No scan of this auction house yet.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "GoldCap scans when you open the auction house; SCAN on this board scans again.",
  -- The three first-run lines (Core/ForeverScan.lua's MaybeIntro), shown once per account.
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "In WoW: Forever, GoldCap's prices come from your own auction house scans.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again.",
  -- GC.Util.FormatElapsedWords (final review m10): how long ago, inside a translated sentence.
  ["%ds"] = "%ds",
  ["%dm"] = "%dm",
  ["%dh"] = "%dh",
  ["%dd"] = "%dd",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 scanner, %s ago",
  ["%d scanners, %s ago"] = "%d scanners, %s ago",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day",
  ["Shared with goldcap.gg on your next /reload"] = "Shared with goldcap.gg on your next /reload",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back.",
  ["You opened %s: its first %s prices are yours."] =
    "You opened %s: its first %s prices are yours.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours.",
  ["Your scan updated %s prices on %s."] =
    "Your scan updated %s prices on %s.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d of %d have a cost",
  ["%d sales, after the cut"] = "%d sales, after the cut",
  ["1 sale, after the cut"] = "1 sale, after the cut",
  ["set cost"] = "set cost",
  ["RECEIPT"] = "RECEIPT",
  ["AGAINST TODAY'S MARKET"] = "AGAINST TODAY'S MARKET",
  ["FINISH THIS SALE"] = "FINISH THIS SALE",
  ["%d sold at %s"] = "%d sold at %s",
  ["Auction house"] = "Auction house",
  ["Auction house, 5%"] = "Auction house, 5%",
  ["%d%% above"] = "%d%% above",
  ["%d%% under"] = "%d%% under",
  ["at the market"] = "at the market",
  ["you %s"] = "you %s",
  ["Paid each"] = "Paid each",
  ["SAVE"] = "SAVE",
  ["%d MORE IN BAGS · SELL"] = "%d MORE IN BAGS · SELL",
  ["1 MORE IN BAGS · SELL"] = "1 MORE IN BAGS · SELL",
  ["sold today at %s"] = "sold today at %s",
  ["sold %s at %s"] = "sold %s at %s",
  ["sold, the money is in your mail"] = "sold, the money is in your mail",
  ["This sale could not be matched to its stock."] = "This sale could not be matched to its stock.",
  ["%d DAYS"] = "%d DAYS",
  ["TODAY"] = "TODAY",
  ["YESTERDAY"] = "YESTERDAY",
  ["SUN"] = "SUN",
  ["MON"] = "MON",
  ["TUE"] = "TUE",
  ["WED"] = "WED",
  ["THU"] = "THU",
  ["FRI"] = "FRI",
  ["SAT"] = "SAT",
  ["YOU GOT"] = "YOU GOT",
  ["%d here · all on goldcap.gg"] = "%d here · all on goldcap.gg",
  ["cost known for %d of %d"] = "cost known for %d of %d",
  ["%s of %s"] = "%s of %s",
  ["%s · gold %s, bags %s"] = "%s · gold %s, bags %s",
  ["set the riding cost: %s"] = "set the riding cost: %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d DAYS",
  ["profit · synced %s ago"] = "profit · synced %s ago",
  ["after the AH cut · synced %s ago"] = "after the AH cut · synced %s ago",
  ["BEST SALE"] = "BEST SALE",
  ["%s profit"] = "%s profit",
  ["no sale with a known profit yet"] = "no sale with a known profit yet",
  ["OPEN SELL"] = "OPEN SELL",
  ["Find an item"] = "Find an item",
  ["JUST SOLD"] = "JUST SOLD",
  ["reaches goldcap.gg on /reload or logout"] = "reaches goldcap.gg on /reload or logout",
  ["ON GOLDCAP.GG"] = "ON GOLDCAP.GG",
  ["latest %d of %d · the rest on goldcap.gg"] = "latest %d of %d · the rest on goldcap.gg",
  ["last %d days"] = "last %d days",
  ["%d sales · %s"] = "%d sales · %s",
  ["1 sale · %s"] = "1 sale · %s",
  ["You got"] = "You got",
  ["You paid (%s)"] = "You paid (%s)",
  ["%s each"] = "%s each",
  ["Sniper"] = "Sniper",
  ["BUY list"] = "BUY list",
  ["set by you"] = "set by you",
  ["the auction house"] = "the auction house",
  ["crafted"] = "crafted",
  ["The profit is worked out once the money arrives."] = "The profit is worked out once the money arrives.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "Your sales show up here once you open a mailbox with GoldCap loaded.",
  ["List something in SELL first."] = "List something in SELL first.",
  ["No sales match “%s” today."] = "No sales match “%s” today.",
  ["No sales match “%s” in these %d days."] = "No sales match “%s” in these %d days.",
  ["No sales today."] = "No sales today.",
  ["No sales in these %d days."] = "No sales in these %d days.",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap: the reward in the gold frame is worth the most on the auction house (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "1 item in your bags fetches more on the auction house (+%s). Keep it for the AH.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "%d items in your bags fetch more on the auction house (+%s). Keep them for the AH.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "BUY ONE · %s",
  ["not enough gold"] = "not enough gold",
  ["set a cap first"] = "set a cap first",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d lots",
  ["%s · 1 lot"] = "%s · 1 lot",
  ["%s · over your cap"] = "%s · over your cap",
  ["no cap for this item. Right-click the line to set one"] =
    "no cap for this item. Right-click the line to set one",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "BUY %d · %s",
  ["BUY · %s"] = "BUY · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "Could not find that item. Shift-click it, or type its item id.",
  ["Item to add"] = "Item to add",
  ["Make a list once, buy it here at or under your price."] =
    "Make a list once, buy it here at or under your price.",
  ["Remove from the list"] = "Remove from the list",
  ["or plan a whole profession on goldcap.gg"] = "or plan a whole profession on goldcap.gg",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "HIDE DETAILS ▲",
  ["SHOW DETAILS ▼"] = "SHOW DETAILS ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] = "plan updated on goldcap.gg · +%d -%d lines",
  ["~ goldcap.gg market value, no live quote yet"] =
    "~ goldcap.gg market value, no live quote yet",
  ["→ needs price"] = "→ needs price",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "Items the game has not loaded yet are left out: %d. Export again in a moment.",
  ["%s and %d more"] = "%s and %d more",
  ["+ New"] = "+ New",
  ["Add to favourites"] = "Add to favourites",
  ["Added %d items to %s."] = "Added %d items to %s.",
  ["%s (%d versions)"] = "%s (%d versions)",
  ["Added %d× %s to %s."] = "Added %d× %s to %s.",
  ["Added %d× %s to a new list, %s."] = "Added %d× %s to a new list, %s.",
  ["Copy as a TSM item list"] = "Copy as a TSM item list",
  ["Copy for Auctionator"] = "Copy for Auctionator",
  ["Delete"] = "Delete",
  ["Delete %s? This cannot be undone."] = "Delete %s? This cannot be undone.",
  ["Delete this list…"] = "Delete this list…",
  ["Export"] = "Export",
  ["From goldcap.gg: rename or remove it there"] = "From goldcap.gg: rename or remove it there",
  ["GoldCap: Import a list"] = "GoldCap: Import a list",
  ["Import a list…"] = "Import a list…",
  ["Import into this list…"] = "Import into this list…",
  ["Imported %s with %d items."] = "Imported %s with %d items.",
  ["List %d"] = "List %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "Lists come from goldcap.gg through the companion, or make one here with + New.",
  ["Lists: click to switch, make, import or export one"] =
    "Lists: click to switch, make, import or export one",
  ["Move down"] = "Move down",
  ["Move up"] = "Move up",
  ["Name this list"] = "Name this list",
  ["New list"] = "New list",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "Paste a list from goldcap.gg, TSM or Auctionator and press Import.",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s.",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Press Ctrl+C to copy, then import it in Auctionator's Shopping tab.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] =
    "Press Ctrl+C to copy, then import it into a TSM group.",
  ["Remove from favourites"] = "Remove from favourites",
  ["Rename…"] = "Rename…",
  ["Save"] = "Save",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "The game could not tell which items these are: %s. Shift-click them into the item box instead.",
  ["There are no items in this list."] = "There are no items in this list.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator.",
  ["in game"] = "in game",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "next to buy: %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "Add",
  ["Added %d items to a new list, %s."] = "Added %d items to a new list, %s.",
  ["Clear"] = "Clear",
  ["Could not read: %s."] = "Could not read: %s.",
  ["Items to add: %d (%s)"] = "Items to add: %d (%s)",
  ["Recent:"] = "Recent:",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Shift-click items, type a name, or an item id with x and a count: 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "AVAILABLE",
  ["Back to %s"] = "Back to %s",
  ["Click to buy it here. Right-click to add it to a list."] =
    "Click to buy it here. Right-click to add it to a list.",
  ["Close search"] = "Close search",
  ["How many"] = "How many",
  ["Loading more results…"] = "Loading more results…",
  ["More results"] = "More results",
  ["Nothing on sale for “%s”."] = "Nothing on sale for “%s”.",
  ["On sale for “%s”: %d"] = "On sale for “%s”: %d",
  ["Open the auction house to search what's on sale."] =
    "Open the auction house to search what's on sale.",
  ["PRICE FROM"] = "PRICE FROM",
  ["Search again"] = "Search again",
  ["Searching the auction house for “%s”…"] = "Searching the auction house for “%s”…",
  ["The auction house did not answer. Search again."] =
    "The auction house did not answer. Search again.",
  ["Waiting for the auction house…"] = "Waiting for the auction house…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d: no purchase of it found, here or on your other characters",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d: only %d of them were bought, the rest has no price",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d: made by prospecting, crushing or milling, not bought",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d: bought as different variants, so which one was used is unclear",
  ["%s: %d at the vendor price, %s each"] =
    "%s: %d at the vendor price, %s each",
  ["%s: priced from another character's purchases"] =
    "%s: priced from another character's purchases",
  ["%s: %d at the market price, %s each"] =
    "%s: %d at the market price, %s each",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price",
  ["Vendor"] =
    "Vendor",
  ["SELLING %d"] = "SELLING %d",
  ["NOT SELLING %d"] = "NOT SELLING %d",
  ["POST lists these"] = "POST lists these",
  ["Tick one to have POST list it."] = "Tick one to have POST list it.",
  ["Selling"] = "Selling",
  ["Not selling"] = "Not selling",
  ["POST lists it, and so does the key for posting the next item."] = "POST lists it, and so does the key for posting the next item.",
  ["POST passes it by. Click the item to post it from the bar below."] = "POST passes it by. Click the item to post it from the bar below.",
  ["Marked for you: you bought it on DEALS."] = "Marked for you: you bought it on DEALS.",
  ["Click to change."] = "Click to change.",
  ["Done for this visit"] = "Done for this visit",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "POST passes it by until you close the auction house. Click to have POST list it again.",
  ["Mark what to sell with the circle"] = "Mark what to sell with the circle",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "What your lots bring in if they all sell, after the auction house's 5% cut.",
  ["HOW MANY"] = "HOW MANY",
  ["MAX"] = "MAX",
  ["skipped"] = "skipped",
  ["posted"] = "posted",
  ["POST"] = "POST",
  ["SKIP"] = "SKIP",
  ["then %s"] = "then %s",
  ["need %d"] = "need %d",
  ["need %d · have %d"] = "need %d · have %d",
  ["cap %s"] = "cap %s",
  ["no cap"] = "no cap",
  ["%s under your cap"] = "%s under your cap",
  ["at your cap"] = "at your cap",
  ["for %d"] = "for %d",
  ["goes into %s"] = "goes into %s",
  ["market price"] = "market price",
  ["craft %d× (%d per craft)"] = "craft %d× (%d per craft)",
  ["%s spent"] = "%s spent",
  ["No list yet"] = "No list yet",
  ["Add to %s"] = "Add to %s",
  ["Add to a new list"] = "Add to a new list",
  ["Add %d to a list"] = "Add %d to a list",
  ["Checking %d gear, pets and recipes…"] = "Checking %d gear, pets and recipes…",
  ["Deals appear here as the auction house answers."] = "Deals appear here as the auction house answers.",
  ["checking items %d of %d"] = "checking items %d of %d",
  ["deals %s · watching %d items"] = "deals %s · watching %d items",
  ["Flips"] = "Flips",
  ["Rare finds"] = "Rare finds",
  ["No flips on this realm right now"] = "No flips on this realm right now",
  ["No rare finds on this realm right now"] = "No rare finds on this realm right now",
  ["Nothing here you lack"] = "Nothing here you lack",
  ["Only what I lack"] = "Only what I lack",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know.",
  ["Not collected"] = "Not collected",
  ["Not known by this character"] = "Not known by this character",
  ["Appearance known"] = "Appearance known",
  ["Cheapest of %d realms"] = "Cheapest of %d realms",
  ["Among the cheapest 10%% of %d realms"] = "Among the cheapest 10%% of %d realms",
  ["Cheaper than 3 in 4 of %d realms"] = "Cheaper than 3 in 4 of %d realms",
  ["Sold %d times in 30 days"] = "Sold %d times in 30 days",
  ["Sold once in 30 days"] = "Sold once in 30 days",
  ["last for %s %s"] = "last for %s %s",
  ["%d days ago"] = "%d days ago",
  ["1 day ago"] = "1 day ago",
  ["%d hours ago"] = "%d hours ago",
  ["1 hour ago"] = "1 hour ago",
  ["less than an hour ago"] = "less than an hour ago",
  ["No sale seen in 30 days"] = "No sale seen in 30 days",
  ["Sold %d times in 7 days on %d realms"] = "Sold %d times in 7 days on %d realms",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "Rare find: seldom sold, so GoldCap puts no price on it",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "Welcome to GoldCap",
  ["Your GoldCap prices"] = "Your GoldCap prices",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "Finds items listed below what they usually sell for, and checks each one before you buy.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "Finds items listed below what a vendor pays, or far below their usual price.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "Prices everything in your bags. POST lists it, one item per click.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "What you sold, and the profit on each sale where GoldCap knows what you paid.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "Shopping lists for crafting: buys each item up to the price you set.",
  ["No prices for your region yet"] = "No prices for your region yet",
  ["Only the prices GoldCap came with, from %s ago"] = "Only the prices GoldCap came with, from %s ago",
  ["Fresh prices from the Companion, %s ago"] = "Fresh prices from the Companion, %s ago",
  ["The Companion last sent prices %s ago"] = "The Companion last sent prices %s ago",
  ["You pasted these prices %s ago"] = "You pasted these prices %s ago",
  ["The Companion's prices could not be read"] = "The Companion's prices could not be read",
  ["Everyone's prices are in, from %s ago"] = "Everyone's prices are in, from %s ago",
  ["The GoldCap Companion brought another auction house's prices."] =
    "The GoldCap Companion brought another auction house's prices.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again.",
  ["No prices from other players for this auction house yet"] =
    "No prices from other players for this auction house yet",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "Nobody has shared a scan of this auction house for %s",
  ["Prices from your own scans only"] = "Prices from your own scans only",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "New prices reach GoldCap every time you log in or type /reload.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "Your own scans and every other GoldCap player's are combined: for each item, the newer price wins.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices.",
  ["Get GoldCap Companion"] = "Get GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub.",
  ["1. Copy this link (%s) and open it in your browser:"] =
    "1. Copy this link (%s) and open it in your browser:",
  ["2. Install GoldCap Companion and start it."] = "2. Install GoldCap Companion and start it.",
  ["3. Back in the game, type /reload."] = "3. Back in the game, type /reload.",
  ["Not installed on this computer? It is here:"] = "Not installed on this computer? It is here:",
  ["The latest version is here:"] = "The latest version is here:",
  ["/gc companion opens this window again."] = "/gc companion opens this window again.",
  ["Got it"] = "Got it",
  ["Don't remind me"] = "Don't remind me",
  ["sells within a day"] = "sells within a day",
  ["sells in about 1 day"] = "sells in about 1 day",
  ["sells in about %d days"] = "sells in about %d days",
  ["Sell here for %s, %s"] = "Sell here for %s, %s",
  ["Sell on %s for %s, %s"] = "Sell on %s for %s, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "Pays more on %s, where you have no character: %s, %s",
  ["Among the 5 cheapest of %d realms"] = "Among the 5 cheapest of %d realms",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "The price is checked against what this sold for across the region. Where it sells best is below.",
  ["Sell on"] = "Sell on",
  ["Cheapest realms"] = "Cheapest realms",
  ["Better on"] = "Better on",
  ["under a day"] = "under a day",
  ["about 1 day"] = "about 1 day",
  ["about %d days"] = "about %d days",
  ["top 5 of %d"] = "top 5 of %d",
  ["this realm"] = "this realm",
  ["Put in the Warband Bank"] = "Put in the Warband Bank",
  ["Take out to sell here"] = "Take out to sell here",
  ["Can't be sold"] = "Can't be sold",
  ["Warbound until equipped: the auction house refuses it"] = "Warbound until equipped: the auction house refuses it",
  ["here: %s, %s"] = "here: %s, %s",
  ["for %s: %s, %s"] = "for %s: %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "Then log in a character on that realm and open a bank: GoldCap lists what to take out.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "Then list it from GoldCap's Sell tab at the auction house.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "Where each flip sells comes with the Companion's region data: nothing to go on yet.",
  ["Nothing in your bags sells notably better on another of your realms."] = "Nothing in your bags sells notably better on another of your realms.",
  ["What to take out of the Warband Bank shows at a bank."] = "What to take out of the Warband Bank shows at a bank.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "GROUP",
  ["Listed at or under the deal price of a group you follow (%s)"] = "Listed at or under the deal price of a group you follow (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "1 at a time",
  ["all you have"] = "all you have",
  ["%d h"] = "%d h",
  ["not under %d%% of usual"] = "not under %d%% of usual",
  ["not under the cost to craft"] = "not under the cost to craft",
  ["%d%% cheaper each time it comes back"] = "%d%% cheaper each time it comes back",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "Group you follow: %s",
  ["Marked for you: it is in a group you follow."] = "Marked for you: it is in a group you follow.",
  ["under group floor"] = "under group floor",
  ["the market is under your group's floor. Type a price to post anyway"] = "the market is under your group's floor. Type a price to post anyway",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "small undercut",
  ["relisting would go under your group's floor. Hold"] = "relisting would go under your group's floor. Hold",
  ["undercut by less than your cancel setting. Hold"] = "undercut by less than your cancel setting. Hold",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "Cancel %d lots? One press per lot, CONFIRM first.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "Cancel 1 lot? You lose its %s deposit. Press CONFIRM.",
  ["Cancel 1 lot? Press CONFIRM."] = "Cancel 1 lot? Press CONFIRM.",
  ["CANCEL NEXT (%d)"] = "CANCEL NEXT (%d)",
  ["Press again to cancel the next lot"] = "Press again to cancel the next lot",
  ["Stopped: 20 seconds without a press"] = "Stopped: 20 seconds without a press",
  ["Stop"] = "Stop",
  ["Forget kept items"] = "Forget kept items",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button.",
  ["Sell to vendor"] = "Sell to vendor",
  ["Sell %d for %s"] = "Sell %d for %s",
  ["%d more after this"] = "%d more after this",
  ["Right click a line to keep that item."] = "Right click a line to keep that item.",
  ["Never sell this"] = "Never sell this",
  ["The game sells one stack per press here."] = "The game sells one stack per press here.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "Sold %d stacks for %s. Buyback keeps the last 12 you sold.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "Sold 1 stack for %s. Buyback keeps the last 12 you sold.",
  ["Reagents cost %s"] = "Reagents cost %s",
  ["One craft sells for %s after the auction house cut"] = "One craft sells for %s after the auction house cut",
  ["Profit %s"] = "Profit %s",
  ["No GoldCap price for %s"] = "No GoldCap price for %s",
  ["Worth crafting"] = "Worth crafting",
  ["Sells about %s a day"] = "Sells about %s a day",
  ["Slow seller"] = "Slow seller",
  ["Reagents for one craft"] = "Reagents for one craft",
  ["Sold a day on your auction house"] = "Sold a day on your auction house",
  ["under one"] = "under one",
  ["Profit a day if you sold them all"] = "Profit a day if you sold them all",
  ["up to %s"] = "up to %s",
  ["Deposit to post one"] = "Deposit to post one",
  ["%s, back when it sells"] = "%s, back when it sells",
  ["Click to open the recipe. Right-click to queue it."] = "Click to open the recipe. Right-click to queue it.",
  ["Not learned yet. Click to see the recipe."] = "Not learned yet. Click to see the recipe.",
  ["Unlearned recipes too"] = "Unlearned recipes too",
  ["Not learned"] = "Not learned",
  ["The profession window's own filter hides recipes you have not learned."] = "The profession window's own filter hides recipes you have not learned.",
  ["Best profit a craft"] = "Best profit a craft",
  ["reagents at their cheapest quality"] = "reagents at their cheapest quality",
  ["Costs %s, sells for %s"] = "Costs %s, sells for %s",
  ["%d a craft. Costs %s, sells for %s"] = "%d a craft. Costs %s, sells for %s",
  ["about %s a day"] = "about %s a day",
  ["Add one craft to the queue"] = "Add one craft to the queue",
  ["Hide this panel"] = "Hide this panel",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off.",
  ["Note at vendors"] = "Note at vendors",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "Show the GoldCap panel: Worth crafting and your craft queue.",
  ["1 more recipe makes no profit now."] = "1 more recipe makes no profit now.",
  ["%d more recipes make no profit now."] = "%d more recipes make no profit now.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "1 has no GoldCap price for a reagent or what it makes.",
  ["%d have no GoldCap price for a reagent or what they make."] = "%d have no GoldCap price for a reagent or what they make.",
  ["No recipe here has a GoldCap price yet"] = "No recipe here has a GoldCap price yet",
  ["No recipe here makes a profit now"] = "No recipe here makes a profit now",
  ["This recipe"] = "This recipe",
  ["In queue: %d"] = "In queue: %d",
  ["Restock to %d"] = "Restock to %d",
  ["Reagents"] = "Reagents",
  ["Sells for, after cut"] = "Sells for, after cut",
  ["Profit a craft"] = "Profit a craft",
  ["Add to queue"] = "Add to queue",
  ["Restock to"] = "Restock to",
  ["How many crafts of %s?"] = "How many crafts of %s?",
  ["Restock %s to how many? 0 takes it off the queue."] = "Restock %s to how many? 0 takes it off the queue.",
  ["Type a whole number"] = "Type a whole number",
  ["Queue"] = "Queue",
  ["%d to craft"] = "%d to craft",
  ["%d to craft. Reagents for %d now"] = "%d to craft. Reagents for %d now",
  ["Restock to %d: you hold %d, %d crafts"] = "Restock to %d: you hold %d, %d crafts",
  ["Restock to %d: you hold %d, 1 craft"] = "Restock to %d: you hold %d, 1 craft",
  ["%d crafted, %d to go"] = "%d crafted, %d to go",
  ["Crafting %d one after another. Moving stops it."] = "Crafting %d one after another. Moving stops it.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "Auctions not counted yet: open GoldCap's Sell tab at the auction house",
  ["Remove from queue"] = "Remove from queue",
  ["The queue is empty. Add a recipe from This recipe."] = "The queue is empty. Add a recipe from This recipe.",
  ["Missing"] = "Missing",
  ["about %s to buy"] = "about %s to buy",
  ["%d have no price yet"] = "%d have no price yet",
  ["1 has no price yet"] = "1 has no price yet",
  ["%d in your mailbox"] = "%d in your mailbox",
  ["about %s"] = "about %s",
  ["%s is not sold on the auction house"] = "%s is not sold on the auction house",
  ["Nothing is missing for the queue"] = "Nothing is missing for the queue",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "Nothing to buy. Take what waits in your mailbox before you craft.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "Some reagents wait in your mailbox. Take them out before you craft.",
  ["Make a BUY list"] = "Make a BUY list",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "The BUY tab at the auction house buys what is missing, and the list follows the queue.",
  ["Craft queue"] = "Craft queue",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "BUY list %s is ready in the BUY tab at the auction house",
  ["Currency %d"] = "Currency %d",
  ["%d in bags, %d in the Warband Bank"] = "%d in bags, %d in the Warband Bank",
  ["Keep in bags: %d of each"] = "Keep in bags: %d of each",
  ["How many of each item in %s to keep in your bags?"] = "How many of each item in %s to keep in your bags?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "Stays in bags: %s ×%d, can still be refunded",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "Stays in bags: %s ×%d, the Warband Bank does not take it",
  ["%d in bags, %d in your bank"] = "%d in bags, %d in your bank",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "Stays in bags: %s ×%d, your bank does not take it",
  ["None of your groups' items are in your bags or this bank."] = "None of your groups' items are in your bags or this bank.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "Hoard",
  ["Bags %d free"] = "Bags %d free",
  ["Bank %d free"] = "Bank %d free",
  ["Your groups"] = "Your groups",
  ["bags"] = "bags",
  ["bank"] = "bank",
  ["Store all"] = "Store all",
  ["Take all out"] = "Take all out",
  ["Store"] = "Store",
  ["Take out"] = "Take out",
  ["%s ×%d (%d left)"] = "%s ×%d (%d left)",
  ["Nothing to move"] = "Nothing to move",
  ["Gather"] = "Gather",
  ["Craft"] = "Craft",
  ["Flip"] = "Flip",
  ["Stock"] = "Stock",
  ["%d groups"] = "%d groups",
  ["%d more groups have nothing to move at this bank"] = "%d more groups have nothing to move at this bank",
  ["1 more group has nothing to move at this bank"] = "1 more group has nothing to move at this bank",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "To move here %d",
  ["All %d"] = "All %d",
  ["By value"] = "By value",
  ["By name"] = "By name",
  ["No group or item matches your search."] = "No group or item matches your search.",
  ["%d groups selected"] = "%d groups selected",
  ["1 group selected"] = "1 group selected",
  ["Clear the selection"] = "Clear the selection",
  ["Moving to %s"] = "Moving to %s",
  ["Moving to your bags"] = "Moving to your bags",
  ["Tick groups to move several at once"] = "Tick groups to move several at once",
  ["Worth about %s"] = "Worth about %s",
  ["Stop moving"] = "Stop moving",
  ["%d stacks into %s"] = "%d stacks into %s",
  ["1 stack into %s"] = "1 stack into %s",
  ["%d stacks into your bags"] = "%d stacks into your bags",
  ["1 stack into your bags"] = "1 stack into your bags",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", %d not shown",
  ["Ready now"] = "Ready now",
  ["Prices are up"] = "Prices are up",
  ["For your crafts"] = "For your crafts",
  ["Put away"] = "Put away",
  ["%d items sell above your usual price"] = "%d items sell above your usual price",
  ["1 item sells above your usual price"] = "1 item sells above your usual price",
  ["Nothing sells above your usual price now"] = "Nothing sells above your usual price now",
  ["Reagents for the %d crafts in your queue"] = "Reagents for the %d crafts in your queue",
  ["Reagents for the craft in your queue"] = "Reagents for the craft in your queue",
  ["Your craft queue is empty"] = "Your craft queue is empty",
  ["What you are not selling now, keeping what each group keeps"] = "What you are not selling now, keeping what each group keeps",
  ["Take out %s"] = "Take out %s",
  ["Take out %d stacks"] = "Take out %d stacks",
  ["Take out 1 stack"] = "Take out 1 stack",
  ["Store %d stacks"] = "Store %d stacks",
  ["Store 1 stack"] = "Store 1 stack",
  ["%d stacks"] = "%d stacks",
  ["1 stack"] = "1 stack",
  ["and %d more"] = "and %d more",
  ["These sell above the usual price you set for their group."] = "These sell above the usual price you set for their group.",
  ["Price per unit: now / usual"] = "Price per unit: now / usual",
  ["Takes them out to your bags, ready for the Sell tab."] = "Takes them out to your bags, ready for the Sell tab.",
  ["What your craft queue needs that your bags lack, from this bank."] = "What your craft queue needs that your bags lack, from this bank.",
  ["Per reagent: need / in bags / taken"] = "Per reagent: need / in bags / taken",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "Leaves out what sells above its usual price and what your craft queue needs.",
  ["Carry to another realm"] = "Carry to another realm",
  ["Put in"] = "Put in",
  ["Make room"] = "Make room",
  ["Put back"] = "Put back",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back.",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots.",
  ["What Make room put away is in %s: switch to it to put it back."] = "What Make room put away is in %s: switch to it to put it back.",
  ["Make room has put nothing away to bring back."] = "Make room has put nothing away to bring back.",
  ["Prices from the Companion, %s ago"] = "Prices from the Companion, %s ago",
  ["What Make room put away is still in %s: put it back first."] = "What Make room put away is still in %s: put it back first.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "A newer version of GoldCap saved what Make room remembers: update GoldCap to use it.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away.",
  ["GROUPS"] = "GROUPS",
  ["ALL %d"] = "ALL %d",
  ["MY GROUPS %d"] = "MY GROUPS %d",
  ["MY GROUPS"] = "MY GROUPS",
  ["Post goes through your groups only"] = "Post goes through your groups only",
  ["Post goes through %s only"] = "Post goes through %s only",
  ["Nothing left in this group"] = "Nothing left in this group",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "Everything from this group in your bags is posted. Pick ALL to see the rest of your bags.",
  ["Nothing of this group is listed"] = "Nothing of this group is listed",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "None of this group's items has a live lot. Pick ALL to see every lot.",
  ["Posting your groups: %d of %d done"] = "Posting your groups: %d of %d done",
  ["Posting %s: %d of %d done"] = "Posting %s: %d of %d done",
  ["your default from Settings"] = "your default from Settings",
  ["%s never posts under %s"] = "%s never posts under %s",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red.",
  ["Sells here within a day"] = "Sells here within a day",
  ["Sells here in about 1 day"] = "Sells here in about 1 day",
  ["Sells here in about %d days"] = "Sells here in about %d days",
  ["Sells on %s within a day"] = "Sells on %s within a day",
  ["Sells on %s in about 1 day"] = "Sells on %s in about 1 day",
  ["Sells on %s in about %d days"] = "Sells on %s in about %d days",
  ["Sold once in 7 days"] = "Sold once in 7 days",
  ["Sold %d times in 7 days"] = "Sold %d times in 7 days",
  ["after the 5% cut, if it sells at the region's price"] = "after the 5% cut, if it sells at the region's price",
  ["a unit, at or under the group's price of %s"] = "a unit, at or under the group's price of %s",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "From a group you follow on goldcap.gg. Whether it resells is yours to judge.",
  ["Region price"] = "Region price",
  ["Group's price"] = "Group's price",
  ["at or under the group's price. Click Buy to purchase"] = "at or under the group's price. Click Buy to purchase",
  ["price checked a moment ago. Whether it sells is your call"] = "price checked a moment ago. Whether it sells is your call",
  ["GoldCap is checking prices here"] = "GoldCap is checking prices here",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again.",
  ["Craft %d"] = "Craft %d",
  ["Crafting"] = "Crafting",
  ["Crafting %s now. Wait for it to finish."] = "Crafting %s now. Wait for it to finish.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it.",
  ["Open %s to craft it here."] = "Open %s to craft it here.",
  ["Open this recipe's profession to craft it here."] =
    "Open this recipe's profession to craft it here.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "Not enough reagents for one craft. Missing below says what to get.",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "Send to alts",
  ["Postage"] = "Postage",
  ["Send all"] = "Send all",
  ["1 mail to 1 of your characters"] = "1 mail to 1 of your characters",
  ["%d mails to 1 of your characters"] = "%d mails to 1 of your characters",
  ["%d mails to %d of your characters"] = "%d mails to %d of your characters",
  ["%s to %s"] = "%s to %s",
  ["%s to %s in one mail"] = "%s to %s in one mail",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s and %s",
  ["%s. %d stacks."] = "%s. %d stacks.",
  ["%s. 1 stack."] = "%s. 1 stack.",
  ["Sending 1 mail"] = "Sending 1 mail",
  ["Sending %d mails"] = "Sending %d mails",
  ["%s went to %s."] = "%s went to %s.",
  ["%s went to %s in one mail."] = "%s went to %s in one mail.",
  ["Sending %s to %s now."] = "Sending %s to %s now.",
  ["Mail %d of %d: %s to %s"] = "Mail %d of %d: %s to %s",
  ["%d sent"] = "%d sent",
  ["Nothing to send now"] = "Nothing to send now",
  ["Follow groups on goldcap.gg to send them to your alts here."] =
    "Follow groups on goldcap.gg to send them to your alts here.",
  ["Your groups have nothing in your bags beyond what they keep."] =
    "Your groups have nothing in your bags beyond what they keep.",
  ["Your groups in your bags"] = "Your groups in your bags",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails.",
  ["Keep %d"] = "Keep %d",
  ["Who sells it?"] = "Who sells it?",
  ["This character"] = "This character",
  ["Send"] = "Send",
  ["Send to %s? Press again"] = "Send to %s? Press again",
  ["Sent"] = "Sent",
  ["Sending"] = "Sending",
  ["Next"] = "Next",
  ["Choose who it goes to, once. GoldCap remembers."] = "Choose who it goes to, once. GoldCap remembers.",
  ["This character sells them, so they stay."] = "This character sells them, so they stay.",
  ["Nothing to send beyond what it keeps."] = "Nothing to send beyond what it keeps.",
  ["Bound to you: a mail cannot take it."] = "Bound to you: a mail cannot take it.",
  ["Can still be refunded: a mail would end that, so it stays."] =
    "Can still be refunded: a mail would end that, so it stays.",
  ["Who sells %s?"] = "Who sells %s?",
  ["Your characters on this realm"] = "Your characters on this realm",
  ["Type a name"] = "Type a name",
  ["Nobody yet"] = "Nobody yet",
  ["gets %s"] = "gets %s",
  ["seen today"] = "seen today",
  ["seen yesterday"] = "seen yesterday",
  ["seen %d days ago"] = "seen %d days ago",
  ["Name or Name-Realm"] = "Name or Name-Realm",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "A name that is not one of your characters is asked about once, before the first mail goes.",
  ["Type a character name"] = "Type a character name",
  ["Mail goes only to a character on this realm or a connected one."] =
    "Mail goes only to a character on this realm or a connected one.",
  ["Mail goes only to a character of your faction."] = "Mail goes only to a character of your faction.",
  ["Don't send this group"] = "Don't send this group",
  ["Send this group again"] = "Send this group again",
  ["Not sent"] = "Not sent",
  ["Not sent from this realm."] = "Not sent from this realm.",
  ["Show 1 group not sent"] = "Show 1 group not sent",
  ["Show %d groups not sent"] = "Show %d groups not sent",
  ["Hide the groups not sent"] = "Hide the groups not sent",
  ["Every group here is set not to be sent."] = "Every group here is set not to be sent.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] =
    "The mailbox did not answer. Check your bags and the Send Mail tab.",
  ["Stopped: something is on your cursor."] = "Stopped: something is on your cursor.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "No free bag slot to split %s, so more of it stays than its keep.",
  ["The split did not show up in your bags in time and was put back."] = "The split did not show up in your bags in time and was put back.",
  ["Stopped: the Send Mail tab already holds items."] = "Stopped: the Send Mail tab already holds items.",
  ["Stopped: %s would not go into the mail."] = "Stopped: %s would not go into the mail.",
  ["Stopped."] = "Stopped.",
  ["The Send Mail tab was closed."] = "The Send Mail tab was closed.",
  ["Sent 1 mail."] = "Sent 1 mail.",
  ["Sent %d mails."] = "Sent %d mails.",
  ["The mail to %s did not go."] = "The mail to %s did not go.",
  ["Postage is %s and this character has %s."] = "Postage is %s and this character has %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "Your other characters show here once each has logged in with GoldCap.",
  ["Disenchant"] = "Disenchant",
  ["Disenchant next"] = "Disenchant next",
  ["Now"] = "Now",
  ["Mats pay more: about %s against %s from a vendor."] = "Mats pay more: about %s against %s from a vendor.",
  ["A vendor pays more: %s against about %s in mats."] = "A vendor pays more: %s against about %s in mats.",
  ["GoldCap learns what this gives the first time."] = "GoldCap learns what this gives the first time.",
  ["GoldCap has no price yet for what this gives."] = "GoldCap has no price yet for what this gives.",
  ["The auction house pays more: %s after its cut."] = "The auction house pays more: %s after its cut.",
  ["Disenchanting"] = "Disenchanting",
  ["One press, one item. A key works too: %s, GoldCap, %s."] = "One press, one item. A key works too: %s, GoldCap, %s.",
  ["You get about"] = "You get about",
  ["Got so far"] = "Got so far",
  ["GoldCap learns what these give as you disenchant."] = "GoldCap learns what these give as you disenchant.",
  ["In this order"] = "In this order",
  ["Mats"] = "Mats",
  ["Never disenchant this"] = "Never disenchant this",
  ["Left out: the auction house pays more"] = "Left out: the auction house pays more",
  ["Left out: a vendor pays more"] = "Left out: a vendor pays more",
  ["Mats: about %s"] = "Mats: about %s",
  ["Vendor %s, mats about %s"] = "Vendor %s, mats about %s",
  ["Disenchant anyway"] = "Disenchant anyway",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item.",
  ["Nothing in your bags to disenchant."] = "Nothing in your bags to disenchant.",
  ["Worth disenchanting: %d"] = "Worth disenchanting: %d",
  ["Not learned yet: %d"] = "Not learned yet: %d",
  ["The auction house pays more: %d"] = "The auction house pays more: %d",
  ["A vendor pays more: %d"] = "A vendor pays more: %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "Deals board",
  ["Disenchant (%d)"] = "Disenchant (%d)",
  ["Hide this button"] = "Hide this button",
  ["Click for GoldCap. Drag to move it."] = "Click for GoldCap. Drag to move it.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "Nothing worth disenchanting now: a vendor pays more for everything below.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "Nothing worth disenchanting now: everything below sells for more.",
  ["This character does not know Disenchant."] = "This character does not know Disenchant.",
  ["item level %d"] = "item level %d",
  ["%s, next"] = "%s, next",
  ["%s, AH pays more"] = "%s, AH pays more",
  ["%s, vendor pays more"] = "%s, vendor pays more",
  ["kept"] = "kept",
  ["cannot be disenchanted"] = "cannot be disenchanted",
  ["not learned yet"] = "not learned yet",
  ["no price yet"] = "no price yet",
  ["Kept: 1 item"] = "Kept: 1 item",
  ["Kept: %d items"] = "Kept: %d items",
  ["Show"] = "Show",
  ["Never disenchanted"] = "Never disenchanted",
  ["Disenchant it again"] = "Disenchant it again",
  ["GoldCap could not disenchant these"] = "GoldCap could not disenchant these",
  ["Try again"] = "Try again",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] =
    "Cancel this lot and lose its %s deposit. Click again to confirm",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "the deposit a cancel loses may be more than relisting wins back. Hold",
  ["deposit"] = "deposit",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "deposit %s",
  ["deposit outweighs the gain"] = "deposit outweighs the gain",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "This item posts at whole silver only. Set a price without copper",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "Prices from your scan %s ago and the Companion %s ago",
  ["Prices from your scan %s ago"] = "Prices from your scan %s ago",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "A reagent a vendor sells gets its price once you open that vendor.",
  ["An auction house price needs at least %d listed."] =
    "An auction house price needs at least %d listed.",
  ["Sell for at least %s each to break even."] =
    "Sell for at least %s each to break even.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "Enough listed",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "Keeps coming back",
  ["Earns under %s"] = "Earns under %s",
  ["Raise: next price is %d%% higher"] = "Raise: next price is %d%% higher",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "What you already have up (%d) covers about %d h of sales. POST lists %d more.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "Enough of these are up already. Press POST again to list yours anyway",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] = "Sells about %d in %d h here.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "Nobody bought this here in the last %d days. Posting 1 to test the price.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "Nobody bought this here in the last day. Posting 1 to test the price.",
  ["Sells about %s a day here"] = "Sells about %s a day here",
  ["No sales here in %d days"] = "No sales here in %d days",
  ["No sales here in the last day"] = "No sales here in the last day",
  ["24 h: about %s sell a day here."] = "24 h: about %s sell a day here.",
  ["24 h: came back unsold %d times at %d h."] = "24 h: came back unsold %d times at %d h.",
  ["Deposit %s instead of %s, returned when it sells."] =
    "Deposit %s instead of %s, returned when it sells.",
  ["Post slow sellers for 24 h"] = "Post slow sellers for 24 h",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "Weapons and armor with a suffix, as in \"of the Bear\", always do.",
  ["Came back unsold %d times since its last sale."] = "Came back unsold %d times since its last sale.",
  ["Came back unsold once since its last sale."] = "Came back unsold once since its last sale.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "Attack power",
  ["Attack power, crit and dodge"] = "Attack power, crit and dodge",
  ["Health while you level"] = "Health while you level",
  ["Mana and spell crit"] = "Mana and spell crit",
  ["Health and mana back between fights"] = "Health and mana back between fights",
  ["Less damage from hits"] = "Less damage from hits",
  ["From Equip lines"] = "From Equip lines",
  ["Spell damage and healing"] = "Spell damage and healing",
  ["The weapon's damage per second"] = "The weapon's damage per second",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only",
  ["Main hand, about 14 attack power"] = "Main hand, about 14 attack power",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "The wand's damage per second. A staff or dagger counts for its stats only",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "Cat and bear forms do not use it, so it counts for nothing",
  ["%s · level %d"] = "%s · level %d",
  ["Scan %s ago"] = "Scan %s ago",
  ["Scan again to read each version's own stats."] = "Scan again to read each version's own stats.",
  ["Mount at 40"] = "Mount at 40",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] =
    "GoldCap's pick: part of the strongest mix your gold pays for",
  ["How HERO works"] = "How HERO works",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO: gear upgrades for your character from the auction house",
  ["Open BUY"] = "Open BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "Nothing on the auction house fits the gold you carry yet.",
  ["What counts for a %s"] = "What counts for a %s",
  ["The list changes as you type"] = "The list changes as you type",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset.",
  ["Sword, mace, fist"] = "Sword, mace, fist",
  ["Dagger"] = "Dagger",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "From the weapon in your main hand. Backstab needs a dagger.",
  ["Reset to %s"] = "Reset to %s",
  ["Gold for your mount"] = "Gold for your mount",
  ["Riding at level 40"] = "Riding at level 40",
  ["Gold you carry"] = "Gold you carry",
  ["Your bags"] = "Your bags",
  ["Each stack at the better of a vendor and the AH"] = "Each stack at the better of a vendor and the AH",
  ["%d items fetch more on the AH"] = "%d items fetch more on the AH",
  ["%s more than a vendor pays"] = "%s more than a vendor pays",
  ["The upgrade on your list leaves %s toward it."] = "The upgrade on your list leaves %s toward it.",
  ["The %d upgrades on your list leave %s toward it."] = "The %d upgrades on your list leave %s toward it.",
  ["Riding cost"] = "Riding cost",
  ["%s at the trainer. Type your own after a discount."] = "%s at the trainer. Type your own after a discount.",
  ["Share in chat"] = "Share in chat",
  ["Upgrades"] = "Upgrades",
  -- The HERO tab as the character sheet (Task 8b): the doll, the slot panel and the bar.
  ["Choose stats"] = "Choose stats",
  ["%d-day median price"] = "%d-day median price",
  ["%d min ago"] = "%d min ago",
  ["%d h ago"] = "%d h ago",
  ["%d of %d sold · %d left"] = "%d of %d sold · %d left",
  ["%d listed · none sold yet"] = "%d listed · none sold yet",
  ["SOLD SO FAR"] = "SOLD SO FAR",
  ["nothing yet"] = "nothing yet",
  ["one sale"] = "one sale",
  ["%d sales"] = "%d sales",
  ["SOLD OUT %d"] = "SOLD OUT %d",
  ["all %d sold · money in your mailbox"] = "all %d sold · money in your mailbox",
  ["all %d sold · money arrives in %d min"] = "all %d sold · money arrives in %d min",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "all %d sold for %s · paid %s · money in your mailbox",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "all %d sold for %s · paid %s · money arrives in %d min",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "SINCE YOU LAST LOOKED · 1 SALE",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "SINCE YOU LAST LOOKED · %d SALES",
  ["%s waiting in your mailbox"] = "%s waiting in your mailbox",
  ["%s on its way to your mailbox"] = "%s on its way to your mailbox",
  ["Waiting in your mailbox"] = "Waiting in your mailbox",
  ["On its way to your mailbox"] = "On its way to your mailbox",
  ["%s profit on %d of %d sales"] = "%s profit on %d of %d sales",
  ["+%d more"] = "+%d more",
  ["STILL ON THE AH %s after the 5%% cut"] = "STILL ON THE AH %s after the 5%% cut",
  ["Sold-out lots leave once you open the mail"] = "Sold-out lots leave once you open the mail",
  ["%s listed"] = "%s listed",
  ["%s too pricey"] = "%s too pricey",
  ["%s · CHECKED %s AGO"] = "%s · CHECKED %s AGO",
  ["%s · CHECKED LIVE %s AGO"] = "%s · CHECKED LIVE %s AGO",
  ["AH %s"] = "AH %s",
  ["AH VALUE"] = "AH VALUE",
  ["BUY LESS"] = "BUY LESS",
  ["CLICK"] = "CLICK",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "NEEDS %s ON THIS CHARACTER",
  ["NEEDS GOLD"] = "NEEDS GOLD",
  ["NOT CHECKED YET"] = "NOT CHECKED YET",
  ["Over your limit by"] = "Over your limit by",
  ["RARE FIND"] = "RARE FIND",
  ["RETURN"] = "RETURN",
  ["RMB"] = "RMB",
  ["SAFE"] = "SAFE",
  ["SAFE · LIVE %s AGO"] = "SAFE · LIVE %s AGO",
  ["SELLS PER DAY"] = "SELLS PER DAY",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s.",
  ["The cheapest costs %s. It's a deal only under %s."] = "The cheapest costs %s. It's a deal only under %s.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "The cheapest costs %s. It's a deal only under %s; a vendor pays %s.",
  ["VENDOR PAYS"] = "VENDOR PAYS",
  ["WATCHING"] = "WATCHING",
  ["WON'T BUY"] = "WON'T BUY",
  ["YOU PAY"] = "YOU PAY",
  ["YOUR CALL"] = "YOUR CALL",
  ["You make"] = "You make",
  ["You make about"] = "You make about",
  ["cheapest %s"] = "cheapest %s",
  ["limit %s"] = "limit %s",
  ["open details"] = "open details",
  ["resale speed unknown"] = "resale speed unknown",
  ["stop watching"] = "stop watching",
  ["try it on"] = "try it on",
  ["unknown"] = "unknown",
  ["vendor %s"] = "vendor %s",
  ["watch it"] = "watch it",
  ["your limit %s"] = "your limit %s",
  ["your limit %s · nothing under it"] = "your limit %s · nothing under it",
  ["ALL"] = "ALL",
  ["ALL %s"] = "ALL %s",
  ["CHEAPEST LISTINGS"] = "CHEAPEST LISTINGS",
  ["COMMODITY"] = "COMMODITY",
  ["COMMODITY · %s LISTED"] = "COMMODITY · %s LISTED",
  ["HIDE ITEM"] = "HIDE ITEM",
  ["HIDE THIS ITEM"] = "HIDE THIS ITEM",
  ["ITEM · %s LISTED"] = "ITEM · %s LISTED",
  ["SHOW THIS ITEM AGAIN"] = "SHOW THIS ITEM AGAIN",
  ["STOP WATCHING"] = "STOP WATCHING",
  ["WATCH FOR UNDER %s"] = "WATCH FOR UNDER %s",
  ["WATCH THIS ITEM"] = "WATCH THIS ITEM",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "Tick all",
  ["Untick all"] = "Untick all",
  ["Tick the flips to buy"] = "Tick the flips to buy",
  ["ADD %d TO BUY"] =
    "ADD %d TO BUY",
  ["herbs, ore, potions"] = "herbs, ore, potions",
  ["gear, pets, recipes"] = "gear, pets, recipes",
  ["buy there, sell here"] = "buy there, sell here",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK",
  ["Blackwater flips"] =
    "Blackwater flips",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home.",
  ["BLACKWATER"] =
    "BLACKWATER",
  ["SELLS FOR"] =
    "SELLS FOR",
  ["now from %s"] =
    "now from %s",
  ["none listed now"] =
    "none listed now",
  ["home buys about %s a day"] =
    "home buys about %s a day",
  ["%d ticked"] =
    "%d ticked",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "after the 5%% cut, at the price each item really sells for at home",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "Blackwater prices as of %s. /reload loads the newest.",
  ["Your scan of Blackwater, %s ago."] =
    "Your scan of Blackwater, %s ago.",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "Your scan of Blackwater, %s ago: %d new, %d bought out since %s.",
  ["Home prices up to %s old"] =
    "Home prices up to %s old",
  ["for %d, after the 5%% cut"] =
    "for %d, after the 5%% cut",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "Only %d: home buys about %s a day, and others sell there too.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "Only %d: GoldCap stops at %d bag slots of one item.",
  ["AT BLACKWATER"] =
    "AT BLACKWATER",
  ["Pay at most"] =
    "Pay at most",
  ["You spend"] =
    "You spend",
  ["AT HOME"] =
    "AT HOME",
  ["Cheapest now"] =
    "Cheapest now",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "Nothing at Blackwater is worth carrying home right now.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "These prices are %s old. The Companion brings new ones from goldcap.gg.",
  ["to buy it all: %s"] =
    "to buy it all: %s",
  ["They go to BUY as the list %s"] =
    "They go to BUY as the list %s",
  ["YOU MAKE"] =
    "YOU MAKE",
  ["YOU SPEND"] =
    "YOU SPEND",
  ["Sells from %d%% of listings"] =
    "Sells from %d%% of listings",
  ["%d%% of listings sell"] =
    "%d%% of listings sell",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show.",
  ["Poor"] = "Poor",
  ["Common"] = "Common",
  ["Uncommon"] = "Uncommon",
  ["Rare"] = "Rare",
  ["Epic"] = "Epic",
  ["You already hold %d"] = "You already hold %d",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "%s deals",
  ["%s items"] = "%s items",
  ["Your prices: %s"] = "Your prices: %s",
  ["batch %s of %s"] = "batch %s of %s",
  ["next round in %s s"] = "next round in %s s",
  ["Without a proven price too"] =
    "Without a proven price too",
  ["Estimated from other markets"] =
    "Estimated from other markets",
  ["No estimate"] =
    "No estimate",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "About %s from %d sales: %d here, %d %s, %d on other servers",
  ["About %s from %d sales: %d here, %d %s"] =
    "About %s from %d sales: %d here, %d %s",
  ["About %s from %d sales on other servers"] =
    "About %s from %d sales on other servers",
  ["About %s from %s's sales"] =
    "About %s from %s's sales",
  ["about +%s"] =
    "about +%s",
  ["%d here at %s"] =
    "%d here at %s",
  ["%d listed here, none sold this week"] =
    "%d listed here, none sold this week",
  ["Not seen on your auction house"] =
    "Not seen on your auction house",
  ["At today's cheapest lot %s: %s"] =
    "At today's cheapest lot %s: %s",
  ["Sold %d times: %s"] =
    "Sold %d times: %s",
  ["Sells for %s in %s"] =
    "Sells for %s in %s",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "If it does not sell: disenchant about %s, vendor %s",
  ["If it does not sell: vendor %s"] =
    "If it does not sell: vendor %s",
  ["Alliance"] =
    "Alliance",
  ["Horde"] =
    "Horde",
  ["Your version (%d) sold %d times this week, about %s"] =
    "Your version (%d) sold %d times this week, about %s",
  ["Your version sold %d times this week, about %s"] =
    "Your version sold %d times this week, about %s",
  ["Your version (%d) did not sell this week"] =
    "Your version (%d) did not sell this week",
  ["Your version did not sell this week"] =
    "Your version did not sell this week",
  ["The game did not say which version you make"] =
    "The game did not say which version you make",
  ["No sales this week"] =
    "No sales this week",
  ["Sale prices by version come with the Companion"] =
    "Sale prices by version come with the Companion",
  ["Quality %d (%d) sells for %s"] =
    "Quality %d (%d) sells for %s",
  ["Quality %d sells for %s"] =
    "Quality %d sells for %s",
  ["Sold %d times this week, item level %d"] =
    "Sold %d times this week, item level %d",
  ["Sold %d times this week"] =
    "Sold %d times this week",
  ["Sold for"] =
    "Sold for",
  ["%d sales this week, item level %d"] =
    "%d sales this week, item level %d",
  ["Sold %d times this week, about %s"] =
    "Sold %d times this week, about %s",
  ["This version (%d) did not sell this week"] =
    "This version (%d) did not sell this week",
  ["Listed across the region, every version"] =
    "Listed across the region, every version",
  ["Version %s"] =
    "Version %s",
  ["Auction house deals, selling and your gold in one window."] =
    "Auction house deals, selling and your gold in one window.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too.",
  ["Open GoldCap"] =
    "Open GoldCap",
  ["Not bound"] =
    "Not bound",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "Change them in the game's Key Bindings, in the GoldCap section.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "under its usual price, SELL posts it at %s. Click Buy to purchase",
  ["buy at %s or less, usual price %s"] = "buy at %s or less, usual price %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "posted at %s on SELL for 24 hours, after the 5%% cut and the deposit",
  ["held %d of %d days"] = "held %d of %d days",
  ["held %d days: sell it at market"] = "held %d days: sell it at market",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "NEW",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "Click: the newest rows first, by when each came onto the board. Click again: the usual order.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute.",
  ["Nothing on the auction house fits %d%% of your gold yet."] =
    "Nothing on the auction house fits %d%% of your gold yet.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis",
  ["%s Forever Leveling BiS score"] = "%s Forever Leveling BiS score",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "Buy anyway",
  ["%d past your limit, the dearest at %s."] = "%d past your limit, the dearest at %s.",
  ["Past your limit. Click %s to buy."] = "Past your limit. Click %s to buy.",
  ["Set the amount to every unit up to %s: %s."] = "Set the amount to every unit up to %s: %s.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "After this buy the next listing is %s. Posted a copper under it, the %d make %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "SELLS",
  ["under 1 a day"] = "under 1 a day",
  ["~%s a day"] = "~%s a day",
  ["%d%% of lots sell"] = "%d%% of lots sell",
  ["%s up"] = "%s up",
  ["THE PRICE"] = "THE PRICE",
  ["HOW IT SELLS"] = "HOW IT SELLS",
  ["LAST 7 DAYS"] = "LAST 7 DAYS",
  ["your price: above every day"] = "your price: above every day",
  ["your price: below every day"] = "your price: below every day",
  ["your price: at or below every day"] = "your price: at or below every day",
  ["your price: above %d of %d days"] = "your price: above %d of %d days",
  ["Green: that day it sold for your price or more."] = "Green: that day it sold for your price or more.",
  ["off the scale"] = "off the scale",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "Far above every other day: most likely lots that ran out their time, not sales. Left off the line.",
  ["steady"] = "steady",
  ["up %d%%"] = "up %d%%",
  ["down %d%%"] = "down %d%%",
  ["sold for %s"] = "sold for %s",
  ["no sales"] = "no sales",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "Green: that day's price covers this lot and the auction house's 5%.",
  ["This version sells for"] = "This version sells for",
  ["Sells for"] = "Sells for",
  ["each"] = "each",
  ["half of its %s sales this week went higher"] = "half of its %s sales this week went higher",
  ["its one sale this week"] = "its one sale this week",
  ["%s (any)"] = "%s (any)",
  ["every version, middle of the week"] = "every version, middle of the week",
  ["A vendor pays"] = "A vendor pays",
  ["if it does not sell"] = "if it does not sell",
  ["Sold this week"] = "Sold this week",
  ["Sold in %d days"] = "Sold in %d days",
  ["Listings that sell"] = "Listings that sell",
  ["Listed now"] = "Listed now",
  ["this is the only one"] = "this is the only one",
  ["this one is the cheapest"] = "this one is the cheapest",
  ["%s listed across all versions"] = "%s listed across all versions",
  ["requires %d"] = "requires %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "Gold an hour counts the coin and the items at a vendor.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "Gold an hour counts the coin and the items on the AH after its cut.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "Gold an hour counts the coin and each item at the better of a vendor and the AH.",
  ["Farming now: %s, %s an hour."] =
    "Farming now: %s, %s an hour.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "Farming now: %s. Gold an hour shows after 5 minutes of farming.",
  ["Last farm: %s, %s an hour."] =
    "Last farm: %s, %s an hour.",
  ["Last farm: %s, too short for gold an hour."] =
    "Last farm: %s, too short for gold an hour.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "Coin %s. Items: %s at a vendor, %s on the AH after its cut.",
  ["%d items have no AH price yet: scan the auction house."] =
    "%d items have no AH price yet: scan the auction house.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "Best loot: %s.",
  ["Where: %s."] =
    "Where: %s.",
  ["Type /gc farm reset to start a new session."] =
    "Type /gc farm reset to start a new session.",
  ["The next loot starts a new farm session."] =
    "The next loot starts a new farm session.",
  ["No farm session yet: your next loot starts one."] =
    "No farm session yet: your next loot starts one.",
  ["LOOT"] =
    "LOOT",
  ["On the AH after its cut"] =
    "On the AH after its cut",
  ["FARMING NOW"] =
    "FARMING NOW",
  ["LAST FARM"] =
    "LAST FARM",
  ["%s an hour"] =
    "%s an hour",
  ["%s in %s"] =
    "%s in %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "%s so far: gold an hour after 5 minutes",
  ["Time farmed"] =
    "Time farmed",
  ["Coin"] =
    "Coin",
  ["Items at a vendor"] =
    "Items at a vendor",
  ["Items on the AH after its cut"] =
    "Items on the AH after its cut",
  ["Gold an hour"] =
    "Gold an hour",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g.",
  ["AH"] =
    "AH",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "your farming: the FARM tab, mini for the window over the game, reset to start anew",
  ["Farm window"] =
    "Farm window",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "Farm window hidden. /gc farm mini or the minimap button brings it back.",
  ["%s earned"] =
    "%s earned",
  ["Paused"] =
    "Paused",
  ["Bags"] =
    "Bags",
  ["%d free"] =
    "%d free",
  ["Bags full"] =
    "Bags full",
  ["Open FARM"] =
    "Open FARM",
  ["Show more"] =
    "Show more",
  ["Show less"] =
    "Show less",
  ["Hide"] =
    "Hide",
  ["About your usual %s"] =
    "About your usual %s",
  ["%d%% over your usual %s"] =
    "%d%% over your usual %s",
  ["%d%% under your usual %s"] =
    "%d%% under your usual %s",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "Move from TSM",
  ["TSM profile: %s"] =
    "TSM profile: %s",
  ["Change profile"] =
    "Change profile",
  ["Groups"] =
    "Groups",
  ["Items"] =
    "Items",
  ["Operations"] =
    "Operations",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "Lists from your last move: %d. They are updated, not made again.",
  ["Can't be moved: %d"] =
    "Can't be moved: %d",
  ["Battle pets: %d"] =
    "Battle pets: %d",
  ["Items GoldCap cannot read: %d"] =
    "Items GoldCap cannot read: %d",
  ["Crafting operations: %d"] =
    "Crafting operations: %d",
  ["Mailing operations: %d"] =
    "Mailing operations: %d",
  ["Vendoring operations: %d"] =
    "Vendoring operations: %d",
  ["Warehousing operations: %d"] =
    "Warehousing operations: %d",
  ["Other TSM operations: %d"] =
    "Other TSM operations: %d",
  ["Auctioning operations after the first in a group: %d"] =
    "Auctioning operations after the first in a group: %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "Auctioning minimum prices that are formulas: %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload.",
  ["Make BUY lists"] =
    "Make BUY lists",
  ["Asking TSM for prices: %d of %d"] =
    "Asking TSM for prices: %d of %d",
  ["BUY lists made: %d"] =
    "BUY lists made: %d",
  ["BUY lists updated: %d"] =
    "BUY lists updated: %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "Items TSM has no price for: %d. BUY uses its own price limit for them.",
  ["TSM is not loaded."] =
    "TSM is not loaded.",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM has not finished loading. Try again in a moment.",
  ["This TSM profile has no groups with items."] =
    "This TSM profile has no groups with items.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "Healing done by your spells",
  ["Ranged attack power from Equip lines"] = "Ranged attack power from Equip lines",
  ["Attack power in cat and bear forms"] = "Attack power in cat and bear forms",
  ["Chance to crit with melee and ranged attacks"] = "Chance to crit with melee and ranged attacks",
  ["Chance to hit with melee and ranged attacks"] = "Chance to hit with melee and ranged attacks",
  ["Chance to crit with spells"] = "Chance to crit with spells",
  ["Chance to hit with spells"] = "Chance to hit with spells",
  ["Mana every 5 seconds, even while casting"] = "Mana every 5 seconds, even while casting",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] =
    "Fewer hits and crits taken, more dodges, parries and blocks",
  ["Chance to dodge an attack"] = "Chance to dodge an attack",
  ["Chance to parry an attack"] = "Chance to parry an attack",
  ["Chance to block with a shield"] = "Chance to block with a shield",
  ["Damage a shield block stops"] = "Damage a shield block stops",
  ["Damage of spells of this school only"] = "Damage of spells of this school only",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "melee",
  ["ranged"] = "ranged",
  ["caster"] = "caster",
  ["healer"] = "healer",
  ["tank"] = "tank",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "Weighing gear for %s, as %s, your choice.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "Weighing gear for %s, as %s: no talent points spent yet.",
  ["Weighing gear for %s, as %s, from your talents."] = "Weighing gear for %s, as %s, from your talents.",
  ["Unknown spec %s. Use one of: %s"] = "Unknown spec %s. Use one of: %s",
  ["Unknown role %s. Use one of: %s"] = "Unknown role %s. Use one of: %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "No saved weights yet. Save these with /gc weights save <name>",
  ["Saved weights: %s"] = "Saved weights: %s",
  ["Saved these weights as %s."] = "Saved these weights as %s.",
  ["No saved weights named %s."] = "No saved weights named %s.",
  ["Using your weights %s."] = "Using your weights %s.",
  ["%d of %d slots"] = "%d of %d slots",
  ["%d upgrades for %s"] = "%d upgrades for %s",
  ["%s left of the budget"] = "%s left of the budget",
  ["%s over the budget"] = "%s over the budget",
  ["%s points"] = "%s points",
  ["Add %d to BUY list"] = "Add %d to BUY list",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend.",
  ["Already yours: equip it, it costs nothing."] = "Already yours: equip it, it costs nothing.",
  ["Best set for your gold"] = "Best set for your gold",
  ["Your set"] = "Your set",
  ["Better ones need level %d: %d levels to go."] = "Better ones need level %d: %d levels to go.",
  ["Better ones need level %d: one level to go."] = "Better ones need level %d: one level to go.",
  ["Costs more than your budget."] = "Costs more than your budget.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "Every upgrade here costs more than your budget: the cheapest is %s.",
  ["Fits your budget, but the set spends it on stronger buys."] = "Fits your budget, but the set spends it on stronger buys.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap does not weigh trinket, shirt and tabard effects.",
  ["In the best set for your gold."] = "In the best set for your gold.",
  ["In your bags:"] = "In your bags:",
  ["On your BUY list"] = "On your BUY list",
  ["On your BUY list, not a pick now"] = "On your BUY list, not a pick now",
  ["One upgrade for %s"] = "One upgrade for %s",
  ["Over budget"] = "Over budget",
  ["Points"] = "Points",
  ["Score"] = "Score",
  ["Slot"] = "Slot",
  ["Still weighing this slot."] = "Still weighing this slot.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick.",
  ["Weighing the auction house"] = "Weighing the auction house",
  ["You wear a two-hander, so the off hand stays empty."] = "You wear a two-hander, so the off hand stays empty.",
  ["You wear → best buy"] = "You wear → best buy",
  ["Your DPS %s → %s (+%d%%)"] = "Your DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "Your main hand's pick is a two-hander.",
  ["lvl %d"] = "lvl %d",
  ["up to %s of %s"] = "up to %s of %s",
  ["Equip"] = "Equip",
  ["You cannot change gear in combat."] = "You cannot change gear in combat.",
  ["%d points"] = "%d points",
  ["1 point"] = "1 point",
  ["HERO looks for"] = "HERO looks for",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "You wear",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "Replaces %s",
  ["Empty slot"] = "Empty slot",
  ["Best set"] = "Best set",
  ["Click the row for other choices"] = "Click the row for other choices",
  ["Shift: full tooltips"] = "Shift: full tooltips",
  ["%d more"] = "%d more",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "All your gear",
  ["Each stat now and with the set on"] = "Each stat now and with the set on",
  ["What the gear itself gives, without talents and buffs."] = "What the gear itself gives, without talents and buffs.",
  ["%d more stats"] = "%d more stats",
  ["1 more stat"] = "1 more stat",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "Done",
  ["Your pick"] = "Your pick",
  ["Level %d"] = "Level %d",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "One piece per slot goes on your BUY list. Click the filled one to take %s off.",
  ["All of them on your BUY list"] = "All of them on your BUY list",
  ["One of them on your BUY list for %s"] = "One of them on your BUY list for %s",
  ["%d of them on your BUY list for %s"] = "%d of them on your BUY list for %s",
  ["Your choice for this slot."] = "Your choice for this slot.",
  ["For later: the set buys only what you can wear at your level."] = "For later: the set buys only what you can wear at your level.",
  ["Another choice for this slot."] = "Another choice for this slot.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "Just now",
  ["%s ago"] =
    "%s ago",
  ["shows after %d min"] =
    "shows after %d min",
  ["in %d min"] =
    "in %d min",
  ["under %d min"] =
    "under %d min",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "A loot card pops up for an item worth %s or more, or of rare quality or better.",
  ["Loot cards are off."] =
    "Loot cards are off.",
  ["farming for %s"] =
    "farming for %s",
  ["NOW"] =
    "NOW",
  ["New session"] =
    "New session",
  ["looted"] =
    "looted",
  ["if you sell it all there"] =
    "if you sell it all there",
  ["Items on the AH"] =
    "Items on the AH",
  ["after the AH's %d%% cut"] =
    "after the AH's %d%% cut",
  ["Best loot"] =
    "Best loot",
  ["Where"] =
    "Where",
  ["No items with a price yet."] =
    "No items with a price yet.",
  ["Sells better on the AH"] =
    "Sells better on the AH",
  ["Sells better at a vendor"] =
    "Sells better at a vendor",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "Gold an hour, best loot and where you farm show here while you farm.",
  ["When"] =
    "When",
  ["Time"] =
    "Time",
  ["Earned"] =
    "Earned",
  ["Last sessions"] =
    "Last sessions",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept.",
  ["No finished sessions yet."] =
    "No finished sessions yet.",
  ["Nothing farmed yet"] =
    "Nothing farmed yet",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "Already gone: someone bought it first, or the auction house no longer has it",
  ["Weapons"] =
    "Weapons",
  ["Cloth"] =
    "Cloth",
  ["Leather"] =
    "Leather",
  ["Mail"] =
    "Mail",
  ["Plate and other armor"] =
    "Plate and other armor",
  ["Recipes"] =
    "Recipes",
  ["Pets"] =
    "Pets",
  ["Other items"] =
    "Other items",
  ["All items"] =
    "All items",
  ["%d kinds"] =
    "%d kinds",
  ["Show on ITEMS"] =
    "Show on ITEMS",
  ["Show everything"] =
    "Show everything",
  ["Min profit per item"] =
    "Min profit per item",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "The least profit a piece has to make is picked here too. Now: %s.",
  ["Show deals from %s"] =
    "Show deals from %s",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "Sets this board's minimum profit to %s. You can change it in Settings at any time.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit.",
  ["%d sold"] = "%d sold",
  ["%d unsold"] = "%d unsold",
  ["%d up now"] = "%d up now",
  ["Listed once: %s."] = "Listed once: %s.",
  ["Listed %d times: %s."] = "Listed %d times: %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "Your stats: %s",
  ["Your DPS %s → %s (-%d%%)"] = "Your DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "What my spec wants",
  ["Stats I pick"] = "Stats I pick",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO spends your gold on the most of the stats you pick. Nothing else counts.",
  ["More stats"] = "More stats",
  ["Fewer stats"] = "Fewer stats",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "Pick at least one. Until then HERO looks for what your spec wants.",
  ["Your weapon gives way only to one that hits about as hard."] =
    "Your weapon gives way only to one that hits about as hard.",
  ["What matters more"] = "What matters more",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "At ×1 your picks count alike. At ×2 HERO counts a stat twice as much.",
  ["The list changes as you click"] = "The list changes as you click",
  ["Not an upgrade: none of the stats you picked"] = "Not an upgrade: none of the stats you picked",
  ["Your DPS"] = "Your DPS",
  ["HERO now looks for: %s"] = "HERO now looks for: %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] =
    "Name the stats you want, for example /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "Price lowered",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s.",
  ["Type your own price to change it."] = "Type your own price to change it.",
  ["Lower the price of gear that keeps coming back"] = "Lower the price of gear that keeps coming back",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "PAID",
  ["TIME LEFT"] = "TIME LEFT",
  ["CHEAPEST"] = "CHEAPEST",
  ["HELD BACK %d"] = "HELD BACK %d",
  ["POST passes these by. Click one to post it yourself."] = "POST passes these by. Click one to post it yourself.",
  ["How often it sells"] = "How often it sells",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say.",
  ["Time left"] = "Time left",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it.",
  ["%d min"] = "%d min",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] = "0 shows every deal, however small the discount.",
  ["A whole stack earns at least"] = "A whole stack earns at least",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "As soon as BUY shows a lightning mark. When off, it opens a window to confirm first.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "At 0 any undercut counts. Lots far below their value are always queued.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "At a vendor: the items a vendor pays as much for as the auction house would.",
  ["Auction"] = "Auction",
  ["BUY buys in one click"] = "BUY buys in one click",
  ["Beside the game's own windows"] = "Beside the game's own windows",
  ["Best"] = "Best",
  ["Best takes the vendor or the auction house, whichever pays more."] =
    "Best takes the vendor or the auction house, whichever pays more.",
  ["By the stats that matter for you on the HERO tab."] = "By the stats that matter for you on the HERO tab.",
  ["Cancel when undercut by more than"] = "Cancel when undercut by more than",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "Cheaper listings than your price, in hours of normal sales. Past it the deal is refused.",
  ["Count what you loot at"] = "Count what you loot at",
  ["Deals"] = "Deals",
  ["Drag it anywhere on the screen."] = "Drag it anywhere on the screen.",
  ["Each item takes"] = "Each item takes",
  ["Each material with its price and its chance."] = "Each material with its price and its chance.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "For goods sold in stacks. GoldCap buys fewer when they sell slowly.",
  ["For items that have no time of their own."] = "For items that have no time of their own.",
  ["For one item. Rare and better items always show."] = "For one item. Rare and better items always show.",
  ["From 90 to 130."] = "From 90 to 130.",
  ["From this price"] = "From this price",
  ["Gold"] = "Gold",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "Helps Where to farm on goldcap.gg. Your character's name is never sent.",
  ["Herbs, ore, cloth, potions and other goods."] = "Herbs, ore, cloth, potions and other goods.",
  ["Highest price to pay"] = "Highest price to pay",
  ["Hours a wall may take to sell"] = "Hours a wall may take to sell",
  ["How GoldCap looks"] = "How GoldCap looks",
  ["How long"] = "How long",
  ["How many items in your bags fetch more on the auction house."] =
    "How many items in your bags fetch more on the auction house.",
  ["In 24 hours. The price to sell at is then lowered."] =
    "In 24 hours. The price to sell at is then lowered.",
  ["In a narrow window it is always two lines."] = "In a narrow window it is always two lines.",
  ["In gold, after the auction house takes its cut."] = "In gold, after the auction house takes its cut.",
  ["In one buy, take at most"] = "In one buy, take at most",
  ["In the last 24 hours. A falling price may keep falling."] =
    "In the last 24 hours. A falling price may keep falling.",
  ["It earns at least"] = "It earns at least",
  ["It is cheaper than usual by"] = "It is cheaper than usual by",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "It pops up with the price and plays your deal sound. Click it to close it.",
  ["It then follows the game's master volume."] = "It then follows the game's master volume.",
  ["Items you chose to keep"] = "Items you chose to keep",
  ["Its profit is at least"] = "Its profit is at least",
  ["Its quality is at least"] = "Its quality is at least",
  ["Leave it empty for no limit."] = "Leave it empty for no limit.",
  ["Loot and farm"] = "Loot and farm",
  ["Match"] = "Match",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "Never under what you paid for it. Needs the GoldCap Companion.",
  ["Nine to choose from. Changes after a reload."] = "Nine to choose from. Changes after a reload.",
  ["Of the gold on you."] = "Of the gold on you.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "Of the usual price. At 130% a line may cost up to 30% more, and the rest waits.",
  ["Of what you pay for it."] = "Of what you pay for it.",
  ["On average, at today's prices."] = "On average, at today's prices.",
  ["On the BUY tab"] = "On the BUY tab",
  ["On the DEALS list"] = "On the DEALS list",
  ["One item earns at least"] = "One item earns at least",
  ["One line"] = "One line",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "One line shows twice as many items. Two lines put the details under the name.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "One step above the cheapest, when the auction house says it sells just as fast.",
  ["Open GoldCap too"] = "Open GoldCap too",
  ["Panel at professions"] = "Panel at professions",
  ["Part of your gold"] = "Part of your gold",
  ["Pick one to hear it."] = "Pick one to hear it.",
  ["Play a sound"] = "Play a sound",
  ["Play it even when sound effects are off"] = "Play it even when sound effects are off",
  ["Posting"] = "Posting",
  ["Purchases"] = "Purchases",
  ["Put it back"] = "Put it back",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit.",
  ["Puts it back in the middle, at its first size."] = "Puts it back in the middle, at its first size.",
  ["Risk checks"] = "Risk checks",
  ["Saved as you change them"] = "Saved as you change them",
  ["Sell to vendor card"] = "Sell to vendor card",
  ["Show a card"] = "Show a card",
  ["Show a deal only if"] = "Show a deal only if",
  ["Show under an item"] = "Show under an item",
  ["Size and place of the window"] = "Size and place of the window",
  ["Skip it if the price fell by more than"] = "Skip it if the price fell by more than",
  ["Small window with your gold an hour"] = "Small window with your gold an hour",
  ["So you can look away while AUTO works."] = "So you can look away while AUTO works.",
  ["Start and sound"] = "Start and sound",
  ["Start looking for deals"] = "Start looking for deals",
  ["Starting price"] = "Starting price",
  ["Stop at your own price"] = "Stop at your own price",
  ["Text size"] = "Text size",
  ["The Sell to vendor card leaves them out."] = "The Sell to vendor card leaves them out.",
  ["The list on SELL"] = "The list on SELL",
  ["The same as the game, or one of your own."] = "The same as the game, or one of your own.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "To use a key instead, set “SELL: post next” under GoldCap in Key Bindings.",
  ["Tooltips"] = "Tooltips",
  ["Treat a rise as a spike above"] = "Treat a rise as a spike above",
  ["Turns AUTO on for you."] = "Turns AUTO on for you.",
  ["Two lines"] = "Two lines",
  ["Undercut"] = "Undercut",
  ["Units"] = "Units",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "Weapons, armor, rings, recipes and pets. After the auction house takes its cut.",
  ["What disenchanting it gives"] = "What disenchanting it gives",
  ["What disenchanting it is worth"] = "What disenchanting it is worth",
  ["What is worth crafting, and your craft queue."] = "What is worth crafting, and your craft queue.",
  ["What it sold for this week"] = "What it sold for this week",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "What sells less than once per post or came back twice, and gear “of the Bear” and the like.",
  ["When a deal is found"] = "When a deal is found",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper.",
  ["When you loot something valuable"] = "When you loot something valuable",
  ["When you open the auction house"] = "When you open the auction house",
  ["When you post"] = "When you post",
  ["Whether it is better than what you wear"] = "Whether it is better than what you wear",
  ["Which sound"] = "Which sound",
  ["While you farm"] = "While you farm",
  ["Window"] = "Window",
  ["With %s on you, one buy costs up to %s."] = "With %s on you, one buy costs up to %s.",
  ["Worse items still show when a vendor pays more than they cost."] =
    "Worse items still show when a vendor pays more than they cost.",
  ["no limit"] = "no limit",
  ["Set back to %s"] = "Set back to %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "%d hidden by your Settings: the discount a deal needs, or the gold one buy may take.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "This buy spends %s of your gold. One buy may take %s of it.",
  ["This buy costs %s. One buy may take %s."] = "This buy costs %s. One buy may take %s.",
  ["Costs more than the gold one buy may take."] = "Costs more than the gold one buy may take.",
  ["price went up"] = "price went up",
  ["bought or repriced"] = "bought or repriced",
  ["under your minimum profit"] = "under your minimum profit",
  ["you have enough of it"] = "you have enough of it",
  ["cheaper copies are up"] = "cheaper copies are up",
  ["reading its market"] = "reading its market",
  ["over your gold for one buy"] = "over your gold for one buy",
  ["You already have as many of these as should sell soon. Sell those first."] =
    "You already have as many of these as should sell soon. Sell those first.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "The deals the check refused are on the list too, each with the reason. Click to hide them again.",
  ["Click to see the deals the check refused, each with the reason."] =
    "Click to see the deals the check refused, each with the reason.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "Refused deals stay on the list while %s at the top is lit. Click it to hide them.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s.",
}
