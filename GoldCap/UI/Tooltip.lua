local _, GC = ...
local B = GC.Kit.Tokens.blizzard

GC.Tooltip = {}

-- The same two boundaries the Sniper's own staleness banner uses (UI/SniperFrame.lua's
-- LIM.STALE_YELLOW_SECONDS / LIM.STALE_RED_SECONDS) and the Sold tab's red. The tooltip
-- used to keep a 48h threshold of its own, so data the rest of the addon was calling stale
-- in red still read as current here -- and a player who only ever mouses over items saw
-- nothing at all until the data was two days old.
local STALE_YELLOW_SECONDS = 6 * 3600
local STALE_RED_SECONDS = 24 * 3600

-- The verdict's colours: green to the auction house, grey to a vendor, amber for the deposit.
local VERDICT_COLOR = { good = "tipGood", dim = "tipGrey", warn = "tipWarn" } -- keys of Tokens.blizzard
-- The loot card (UI/LootCard_Camelot.lua) colours the same verdicts the same way.
GC.Tooltip.VERDICT_COLOR = VERDICT_COLOR

-- A count as a whole number grouped in thousands: "98,470", not "98470". The client's own
-- BreakUpLargeNumbers groups with the player's locale's separator (a German client writes
-- 98.470), so it is used wherever it exists; the plain comma grouping below is for a runtime
-- without it, which is the spec suite. The client hands a whole number under a thousand back
-- as a number, hence the tostring.
local function wholeCount(n)
  n = math.floor(n + 0.5)
  if BreakUpLargeNumbers then return tostring(BreakUpLargeNumbers(n)) end
  local text, found = tostring(n), 1
  while found > 0 do text, found = text:gsub("^(-?%d+)(%d%d%d)", "%1,%2") end
  return text
end

-- opts.live (optional): { floor, qty, age } -- what this session's own auction house browsing last
-- saw of the item (GC.Sniper.LiveFloor), inside LIM.LIVE_TOOLTIP_SECONDS. Its own line kind: the
-- floor is drawn as coins by onTooltip, which owns GC.Util.CoinText, and the rest is text.
-- The age is clamped at zero: a clock that stepped back says "just now", never a negative minute.
-- `forever`: on WoW: Forever the line is the tooltip's first, "Cheapest", the words goldcap.gg's item
-- page uses for the same figure; retail's keeps "On the AH now" under the GoldCap value.
local function liveLine(live, forever)
  if type(live) ~= "table" or type(live.floor) ~= "number" or live.floor <= 0 then return nil end
  local qty = wholeCount(type(live.qty) == "number" and live.qty or 0)
  local minutes = math.floor(math.max(0, tonumber(live.age) or 0) / 60)
  local detail = minutes < 1 and (GC.L["%s listed · just now"]):format(qty)
    or (GC.L["%s listed · %d min ago"]):format(qty, minutes)
  return { kind = "live", left = forever and GC.L["Cheapest"] or GC.L["On the AH now"], copper = live.floor,
    detail = detail }
end

-- WoW: Forever: the AH value is printed under the cheapest lot only when the two are at least this
-- share of the cheapest apart, either way. Within it they say the same thing, and a second figure
-- only asks the player which to read. Apart, it is printed under it even when lower: an AH value
-- from an earlier scan than the lot the auction house shows now is still the figure the verdict
-- below weighs, and a "Sell it to a vendor" under a cheapest lot that would pay more must show
-- what it rests on.
local AH_VALUE_APART = 0.05

-- The price the tooltip's first line prints for `v` (a GC.Data.GetItemValue answer), and which of
-- its three lines that is: "region" (an imported realm item's region reference), "median" (an
-- imported realm item with no reference: its realm median, labelled unverified) or "value"
-- (everything else; for a WoW: Forever gear scan, the cheapest version's price). nil when the
-- tooltip prints no price. Whatever else tells the player what an item fetches on the auction
-- house -- the quest reward mark, the vendor note, a craft reagent the player never bought -- takes
-- its number from here, so it never says
-- something the item's own tooltip does not. The realm-item rule is explained in BuildLines below.
-- On WoW: Forever the tooltip leads with the cheapest lot and prints this figure, the AH value, under
-- it only when the two are 5% or more apart (BuildLines): within that they say the same thing.
function GC.Tooltip.Headline(v)
  if type(v) ~= "table" then return nil end
  if v.kind == "realm_item" and v.source == "import" then
    local ref = GC.Trigger and GC.Trigger.RealmReference and GC.Trigger.RealmReference(v) or nil
    if ref then return ref, "region" end
    if v.mv then return v.mv, "median" end
    return nil
  end
  if v.mv then return v.mv, "value" end
  return nil
end

-- Headline, for a number that becomes a cost or a craft's price: only the two kinds
-- Core/DealMath.lua and Core/Trigger.lua trust. A realm item's listed median, whichever table
-- answered (the import's "median", the bundled table's or the region payload's M), is a figure the
-- tooltip may print under its own label, never a cost or a price: gear lists at every version under
-- one id, and its median is none of them. Its region reference ("region") is.
function GC.Tooltip.TrustedHeadline(v)
  local copper, kind = GC.Tooltip.Headline(v)
  if kind == "region" or (kind == "value" and v.kind ~= "realm_item") then return copper, kind end
  return nil
end

-- The cheapest lot a WoW: Forever scan saw of `v` (a GC.Data.GetItemValue answer), which the
-- tooltip prints as "Cheapest" when the auction house showed nothing newer this session. nil for
-- anything but a scan, and for gear: its headline is already the cheapest version's.
function GC.Tooltip.ScanCheapest(v)
  if type(v) ~= "table" or v.source ~= "scan" or v.gear then return nil end
  return type(v.min) == "number" and v.min > 0 and v.min or nil
end

-- WoW: Forever: whether the item is an upgrade for the character looking (opts.forever.upgrade,
-- GC.ForeverUpgrades.TooltipVerdict's lines), after the verdict lines. Gear the auction house has
-- never priced (a quest reward, a bound drop) has no lines for it to follow, and still gets it.
-- Before it, for gear: what it disenchants into and what that is worth (opts.forever.disenchant,
-- GC.ForeverDisenchant.Lines' lines).
local function withUpgrade(lines, opts)
  local fv = type(opts.forever) == "table" and opts.forever or nil
  for _, more in ipairs({ fv and fv.disenchant or false, fv and fv.upgrade or false }) do
    if type(more) == "table" and #more > 0 then
      lines = lines or {}
      for _, ln in ipairs(more) do lines[#lines + 1] = ln end
    end
  end
  return lines
end

-- WoW: Forever: under "Sell it on the AH", whether to sell now (GC.ForeverValue.SellTiming), only
-- from figures as fresh as the ones it was measured on (the book and the sales of the same hour):
-- the cheapest lot from the live look (opts.live, at most LIVE_TOOLTIP_SECONDS old) or else the
-- scan's, at most an hour old; the sales (opts.forever.usual, .usualAt) from a payload whose newest
-- hour is at most 6 hours old. Anything older says nothing.
local TIMING_SCAN_SECONDS = 3600
local TIMING_SALES_SECONDS = 6 * 3600

local function sellTimingLine(v, fv, live, now)
  if type(fv.usualAt) ~= "number" or now - fv.usualAt > TIMING_SALES_SECONDS then return nil end
  local cheapest
  if type(live) == "table" and type(live.floor) == "number" and live.floor > 0 then
    cheapest = live.floor
  elseif type(v.min) == "number" and type(v.ts) == "number" and now - v.ts <= TIMING_SCAN_SECONDS then
    cheapest = v.min
  end
  local timing = GC.ForeverValue and GC.ForeverValue.SellTiming
    and GC.ForeverValue.SellTiming(cheapest, fv.usual, fv.perDay, v.gear == true) or nil
  if not timing then return nil end
  if timing.kind == "now" then
    return { kind = "verdict", tone = "good", text = GC.L["Sell now: the price is not below recent sales"] }
  end
  return { kind = "verdict", tone = "dim", text = (GC.L["The price is %d%% below recent sales"]):format(timing.pct) }
end

-- Whether any version X names has an item level, so a level the link gives can be looked for.
local function hasLevels(versions)
  for _, e in pairs(versions) do
    if type(e) == "table" and type(e.ilvl) == "number" and e.ilvl > 0 then return true end
  end
  return false
end

-- What the version under the cursor sold for this week (opts.crafted, for an item the region
-- payload's X names): its sales and median when they prove a price, how few sold when they do not,
-- that it did not sell when no version X names has its item level. Nothing without a level to look
-- for: an auction house row stands for every version, and an item without ranks has no level in X.
local function craftedLines(c)
  if type(c) ~= "table" or type(c.versions) ~= "table" then return nil end
  local out, e = {}, c.entry
  local V = GC.CraftVersion
  if type(e) == "table" and V and V.Proven(e) then
    out[1] = { kind = "money", label = GC.L["Sold for"], copper = e.median }
    out[2] = { kind = "text", left = GC.L["%d sales this week, item level %d"]:format(e.sales, e.ilvl), right = "" }
  elseif type(e) == "table" and (tonumber(e.sales) or 0) > 0 then
    out[1] = { kind = "text", left = GC.L["Sold %d times this week, about %s"]:format(e.sales, GC.Util.Money(e.median)),
      right = "" }
  elseif type(c.ilvl) == "number" and c.ilvl > 0 and hasLevels(c.versions) then
    out[1] = { kind = "text", left = GC.L["This version (%d) did not sell this week"]:format(c.ilvl), right = "" }
  end
  return out
end

-- WoW: Forever: what the item sold for in this auction house over the site's last days of sales, and
-- how many a day (opts.forever.week, weekSales' answer): the middle price, then units a day under the
-- words retail's line has. An item listed here that nobody bought all week says that. Marked `week`: a
-- DEALS row's card leaves them out (GC.DealCard.Facts), its Check says the week in rows of its own.
-- `priced`: the item has a price here; without one, a week with no sales says nothing.
local function weekLines(week, priced)
  if type(week) ~= "table" then return {} end
  local days = math.max(1, math.floor((tonumber(week.hours) or 0) / 24 + 0.5))
  if (tonumber(week.sales) or 0) < 1 or type(week.median) ~= "number" or week.median <= 0 then
    if not priced or days < 7 then return {} end
    return { { kind = "text", left = GC.L["No sales this week"], right = "", week = true } }
  end
  local lines = { { kind = "money", label = GC.L["%d-day median price"]:format(days), copper = week.median,
    week = true } }
  if type(week.perDay) == "number" then
    lines[2] = { kind = "text", left = GC.L["Sold per day"], right = GC.Util.PerDay(week.perDay), week = true }
  end
  return lines
end

-- opts (optional): { unitCost = <copper per unit still held>, region = <"eu"|"kr"|...>,
-- origin = <GC.Data.OriginState()>, live = <see liveLine>, crafted = <see craftedLines> }. They come
-- from the caller rather than from `v` because none belongs to the market value: the player's own
-- ledger, which bundled table answered, where the save's prices came from, what the auction house
-- showed this session, and what the version under the cursor sold for.
function GC.Tooltip.BuildLines(v, now, opts)
  opts = opts or {}
  -- A realm item sold per piece (the payload's X names it): its version's sales come first, and the
  -- region's listed median, every version's, is named as that. Commodities are never in X.
  local crafted = (v == nil or v.kind == "realm_item") and craftedLines(opts.crafted) or nil
  local scan = v ~= nil and v.source == "scan"
  local live = liveLine(opts.live, scan or type(opts.forever) == "table")
  -- How often one listing sells (opts.sellChance), beside the sale speed: its own measurement, so
  -- it is shown on every path, a realm item's and an unpriced item's too. Nothing without a figure.
  local chance = GC.Util.SellChanceText(opts.sellChance)
  local chanceLine = chance and { kind = "text", left = chance, right = "" } or nil
  local week = weekLines(type(opts.forever) == "table" and opts.forever.week or nil, v ~= nil)
  -- What an item GoldCap has no price for still gets: what its version sold for, the live floor, the
  -- week's sales and the sell chance, or nil.
  local function unpriced()
    local out = {}
    for _, ln in ipairs(crafted or {}) do out[#out + 1] = ln end
    out[#out + 1] = live
    for _, ln in ipairs(week) do out[#out + 1] = ln end
    out[#out + 1] = chanceLine
    return withUpgrade(#out > 0 and out or nil, opts)
  end
  if not v then return unpriced() end
  local lines = {}
  local headline, headlineKind = GC.Tooltip.Headline(v)
  -- An IMPORTED realm item's `mv` is this one realm's own median, and that is not a price:
  -- a realm item can sit at two listings for days, so a median of two is whatever the odd
  -- one out happens to be. Core/DealMath.lua and Core/Trigger.lua both refuse it for exactly
  -- that reason (their comments carry the measurement: two Leather Gauntlets of the Sun at
  -- 90,000 and 5.4 million made a "median" of 2.7 million), while this tooltip printed it as
  -- "GoldCap value" on the most-seen surface in the addon. The region reference from the
  -- import's T section is the figure everything else measures against, so it is the figure
  -- shown here -- labelled as the region's, with the item level it was measured on, because
  -- a reference for ilvl 623 says little about the ilvl 606 in front of the cursor. Where the
  -- region named no reference at all, the median is still shown, under a label that says
  -- exactly what it is and nothing beside it (see the branch below).
  --
  -- Bundled realm items are NOT affected: their `m` comes from item_region_snapshots, a
  -- region-wide median already (see apps/api/src/lib/addonMarketData.ts).
  local realmImport = v.kind == "realm_item" and v.source == "import"
  if not headline then return unpriced() end
  for _, ln in ipairs(crafted or {}) do lines[#lines + 1] = ln end
  if headlineKind == "region" then
    local ilvl = type(v.refIlvl) == "number" and v.refIlvl > 0 and v.refIlvl or nil
    lines[#lines + 1] = {
      kind = "money",
      label = ilvl and (GC.L["GoldCap region price (ilvl %d)"]):format(ilvl)
        or GC.L["GoldCap region price"],
      copper = headline,
    }
  elseif headlineKind == "median" then
    -- No region reference: the realm median is all there is. It is still shown -- a player
    -- looking at an item wants a figure -- but under its own name, so it is never read as
    -- the price the rest of the addon would trade on. Nothing else about the item is
    -- printed below: a median of two listings has no sale speed or depth to report, and a
    -- second number beside it would lend the first one authority it has not got.
    lines[#lines + 1] = { kind = "money", label = GC.L["GoldCap realm median (unverified)"], copper = headline }
  elseif crafted then
    lines[#lines + 1] = { kind = "money", label = GC.L["Listed across the region, every version"], copper = headline }
  else
    local label = GC.L["GoldCap value"]
    -- WoW: Forever's own scan (Core/ForeverScan.lua): the auction house's price for it, and for
    -- gear the cheapest version's -- several random suffixes share one item id.
    -- The figure is the price level a tenth of the listed units reach (GC.ForeverFold.VALUE_SHARE),
    -- not the item's usual price or the single cheapest lot -- see ForeverFold.lua's header
    -- comment.
    if scan then label = v.gear and GC.L["AH, cheapest version"] or GC.L["AH value"] end
    -- ...and so it does not come first. The cheapest lot does: what the auction house showed this
    -- session, else the scan's own cheapest, which the Source line below dates. goldcap.gg's item
    -- page leads with that figure, and a tooltip that led with the AH value read 72c for an item
    -- the auction house had at 60c and the site at 59c (owner, 2026-11-12). The AH value follows
    -- only when it is noticeably apart (AH_VALUE_APART); the verdict below still weighs it, as the
    -- deals do.
    -- Gear keeps its one line: its figure is already the cheapest version's.
    local cheapest = nil
    if scan and not v.gear then
      cheapest = live and live.copper or GC.Tooltip.ScanCheapest(v)
    end
    if cheapest then
      lines[1] = live or { kind = "money", label = GC.L["Cheapest"], copper = cheapest }
      if math.abs(headline - cheapest) >= cheapest * AH_VALUE_APART then
        lines[2] = { kind = "money", label = label, copper = headline }
      end
    else
      lines[1] = { kind = "money", label = label, copper = headline }
    end
  end
  local liveShown = lines[1] == live
  -- Trend, sale speed and depth belong to a REGION-wide measurement: the trend and sold
  -- fields ride commodity tokens (a realm item's I token carries neither -- see itemToken in
  -- packages/tsm), and the depth pair rides the verification token, which the server writes
  -- for commodities only. Skipped outright on the realm-item path so nothing there can imply
  -- a sale rate that was never measured.
  if not realmImport then
    -- Import-path only: MarketData.lua's bundled entries never carry a trend (see
    -- ImportString.Parse and generateAddonData.ts). A flat 0% is not worth a line.
    if type(v.trend) == "number" and v.trend ~= 0 then
      lines[#lines + 1] = { kind = "text", left = GC.L["24h trend"], right = string.format("%+d%%", v.trend) }
    end
    -- Sold per day as DEALS sizes a buy from it (GC.SniperDecision.CapPerDay): the typical day of the
    -- last week where the site sends one (GCM1/GCS1's D), with the last 24 hours under it, which jump
    -- tenfold on one busy day; else the last 24 hours alone, as before.
    local typicalDay = type(v.typical) == "number" and v.typical >= 0 and v.typical or nil
    if typicalDay or v.sold then
      lines[#lines + 1] = { kind = "text", left = GC.L["Sold per day"], right = GC.Util.PerDay(typicalDay or v.sold) }
      if typicalDay and v.sold then
        lines[#lines + 1] = { kind = "text", left = GC.L["Sold in the last 24h"], right = GC.Util.PerDay(v.sold) }
      end
    end
    for _, ln in ipairs(week) do lines[#lines + 1] = ln end
    lines[#lines + 1] = chanceLine
    -- Depth. `currentQty` (units on the region's shelf) and `listings` (auctions holding them)
    -- ride the import string's verification token -- so this is an imported-commodity line by
    -- construction: the bundled snapshot carries no verification at all. The shelf count is
    -- the better answer to the same question the auction count was answering, so it takes
    -- that slot rather than adding a fourth number.
    -- In Forever the live line below already says how many are listed right now; a second,
    -- older count beside it would read as a contradiction rather than as two different things.
    if v.currentQty and v.currentQty > 0 and not (scan and live) then
      local right = wholeCount(v.currentQty)
      local supply = GC.Util.FormatSupplyDays(v.currentQty, v.sold)
      if supply then right = right .. " · " .. supply end
      -- Gear's count holds every version of it, as its value line does; the week above is one version's.
      lines[#lines + 1] = { kind = "text", right = right,
        left = scan and v.gear and GC.L["Listed, all versions"] or GC.L["Listed"] }
    elseif v.listings and not v.sold and not (scan and live) then
      -- `not v.sold` keeps the exclusivity these two lines had when they were one if/elseif:
      -- no item has ever shown a sales rate and an auction count together.
      lines[#lines + 1] = { kind = "text", left = GC.L["Listings"], right = wholeCount(v.listings) }
    end
  else
    lines[#lines + 1] = chanceLine
  end
  if live and not liveShown then lines[#lines + 1] = live end
  if opts.unitCost then
    lines[#lines + 1] = { kind = "money", label = GC.L["You paid"], copper = opts.unitCost }
  end
  -- WoW: Forever (opts.forever, from onTooltip only there): where the item should go. Absent
  -- everywhere else, so retail's lines are unchanged. The vendor price itself is not printed
  -- here -- the game's own tooltip already prints "Sell Price" for the same figure -- but the
  -- verdict below still weighs it.
  local fv = opts.forever
  if type(fv) == "table" then
    local verdict = GC.ForeverValue and GC.ForeverValue.Verdict
      and GC.ForeverValue.Verdict(v.mv, fv.vendorUnit, fv.depositUnit, v.gear == true, fv.perDay) or nil
    if verdict == "ah" then
      lines[#lines + 1] = { kind = "verdict", tone = "good", text = GC.L["Sell it on the AH"] }
    elseif verdict == "ah_nodeposit" then
      lines[#lines + 1] = { kind = "verdict", tone = "good", text = GC.L["Sell it on the AH (deposit not counted)"] }
    elseif verdict == "vendor" then
      lines[#lines + 1] = { kind = "verdict", tone = "dim", text = GC.L["Sell it to a vendor"] }
    elseif verdict == "deposit" then
      lines[#lines + 1] = { kind = "verdict", tone = "warn", text = GC.L["The deposit outweighs the gain and is lost if unsold"] }
    end
    if verdict == "ah" or verdict == "ah_nodeposit" then
      local timing = sellTimingLine(v, fv, opts.live, now)
      if timing then lines[#lines + 1] = timing end
    end
    withUpgrade(lines, opts)
  end
  -- Clamped like the live line's: data stamped ahead of this client's clock is new, not
  -- negatively old.
  local age = math.max(0, now - (v.ts or 0))
  if v.source == "bundled" then
    -- Bundled data is stale by construction -- it was baked into the release -- and it is
    -- region-wide, not this realm's. Saying so is not optional.
    -- A format, not concatenation: word order around the region code is the translator's
    -- to choose, and "Bundled %s data" is the only shape that lets them choose it.
    local label = opts.region and (GC.L["Bundled %s data"]):format(string.upper(opts.region))
      or GC.L["Bundled data"]
    lines[#lines + 1] = { kind = "text", left = label, right = GC.Util.FormatAge(age) }
  elseif scan then
    -- A scan always says whose it is and how old: the player's own is one look at one auction
    -- house; a crowd price says how many players' looks agreed (Core/Data.lua ForeverValueFor).
    local ago = GC.Util.FormatElapsedWords(age) or GC.Util.FormatElapsedWords(0)
    local right
    if v.kind == "crowd" then
      right = v.scanners == 1 and (GC.L["1 scanner, %s ago"]):format(ago)
        or (GC.L["%d scanners, %s ago"]):format(v.scanners or 0, ago)
    else
      right = (GC.L["your scan, %s ago"]):format(ago)
    end
    lines[#lines + 1] = { kind = "text", left = GC.L["Source"], right = right }
  elseif age >= STALE_YELLOW_SECONDS then
    lines[#lines + 1] = { kind = "text", left = GC.L["GoldCap data age"], right = GC.Util.FormatAge(age) }
  end
  -- The nudge: prices that did not come from the Companion say so, once, in a muted trailing
  -- line -- the tooltip is the only GoldCap surface a player sees without ever opening the AH
  -- tab, so this is where the largest audience learns the Companion exists. `origin` is
  -- GC.Data.OriginState()'s word for the save as a whole (an "app" player never sees this,
  -- whatever table answered for this one item), passed by the caller like `region` is, and
  -- allowlisted so a caller that does not know the origin nudges nobody.
  if not scan and (opts.origin == "none" or opts.origin == "manual")
      and (v.source == "bundled" or age >= STALE_RED_SECONDS) then
    lines[#lines + 1] = { kind = "hint", text = GC.L["Companion keeps prices fresh: /goldcap companion"] }
  end
  return lines
end

-- WoW: Forever: the disenchant lines of an item (Core/ForeverDisenchant.lua), from what the client
-- has loaded of it; nil until it has, for anything that is not gear, and where the module is not
-- loaded (retail). The materials are priced as every item is (GC.Data.GetItemValue).
-- What the client said of an item is kept for the session, by item ID (one quality, level and slot each
-- there), and a material's name by GC.Util.ItemName: a bag slot draws its tooltip again every 0.2 s,
-- and during a scan the client lets go of items and loads them again, so the lines came and went under
-- the cursor and the tooltip jumped (owner, 2026-12-15).
local gearSeen = {}
function GC.Tooltip._ForeverDisenchant(item, itemID)
  local D = GC.ForeverDisenchant
  if not (D and D.Lines and C_Item and C_Item.GetItemInfo) then return nil end
  local gear = gearSeen[itemID]
  if not gear then
    local ok, _, _, quality, itemLevel, _, _, _, _, equipLoc, _, _, classID = pcall(C_Item.GetItemInfo, item)
    if not ok or type(quality) ~= "number" or type(itemLevel) ~= "number" then return nil end
    gear = { itemID = itemID, quality = quality, itemLevel = itemLevel, classID = classID, equipLoc = equipLoc }
    gearSeen[itemID] = gear
  end
  -- The materials' names, asked of the client once a session at the first gear tooltip: an unloaded
  -- one was drawn as its id until the next look (owner, 2026-12-01).
  if not GC.Tooltip._matsAsked and D.Materials and C_Item.RequestLoadItemDataByID then
    GC.Tooltip._matsAsked = true
    for _, id in ipairs(D.Materials()) do pcall(C_Item.RequestLoadItemDataByID, id) end
  end
  -- Settings > Tooltips: each on until the player turns it off.
  local prefs = GC.db and GC.db.settings and GC.db.settings.sniper or {}
  return D.Lines(gear, {
    priceOf = function(id)
      local copper = GC.Tooltip.Headline(GC.Data.GetItemValue(id))
      return copper
    end,
    nameOf = GC.Util.ItemName,
    iconOf = function(id)
      local got, icon = pcall(C_Item.GetItemIconByID, id)
      return got and icon or nil
    end,
    coin = GC.Util.CoinText,
  }, { value = prefs.tipDisenchant, mats = prefs.tipDisenchantMats })
end

-- WoW: Forever: the sales the tooltip's week lines read (GC.Data.ForeverSales, the site's S). A piece
-- whose versions the site tells apart: its own version's, found by the link's bonus IDs as SELL finds
-- it (Services/Sell/Compose.lua), and nothing without a link or for a version that did not sell, never
-- every version's together. nil for sales over a day old: the line would call an older week this one.
local function weekSales(itemID, link, now)
  local D = GC.Data
  if not D.ForeverSales then return nil end
  local sales
  if D.ForeverHasVersions and D.ForeverHasVersions(itemID) then
    local version = link and GC.ForeverGear and GC.ForeverGear.BonusKey(link) or nil
    sales = version and D.ForeverVersionSales(itemID, version) or nil
    if not sales or (sales.sales or 0) < 1 then return nil end
  else
    sales = D.ForeverSales(itemID)
  end
  if type(sales) ~= "table" or type(sales.at) ~= "number" or now - sales.at > STALE_RED_SECONDS then return nil end
  return sales
end

-- Enum.ItemClass.Recipe, the same on both games; a literal, as in Core/ForeverScan.lua's class checks.
local CLASS_RECIPE = 9

-- GoldCap's lines for one item (GC.Tooltip.BuildLines), with what the caller would otherwise
-- gather itself: the Forever verdict's vendor price, deposit, sales, upgrade and disenchant lines.
-- nil when GoldCap has no figure for the item. A DEALS row's card reads them too (UI/DealCard.lua).
function GC.Tooltip.ItemLines(itemID, now, link)
  -- WoW: Forever: the vendor price and a commodity's deposit, for the verdict line.
  local forever = GC.ForeverScan and GC.ForeverScan.Enabled and GC.ForeverScan.Enabled()
    and GC.ForeverValue and { vendorUnit = GC.ForeverValue.VendorUnit(itemID),
      depositUnit = GC.ForeverValue.DepositUnit(itemID) } or nil
  -- ...and how fast the house sells the item, which decides how many deposits the gain must cover.
  if forever then
    local sales = GC.Data.ForeverSales and GC.Data.ForeverSales(itemID) or nil
    forever.perDay = type(sales) == "table" and sales.perDay or nil
    -- ...and what it sold for lately, and when, for whether to sell now.
    forever.usual = type(sales) == "table" and sales.median or nil
    forever.usualAt = type(sales) == "table" and sales.at or nil
    -- ...and, for gear, whether it beats what the character looking wears: on until the player turns
    -- it off (Settings > Tooltips), and then not worked out at all.
    local prefs = GC.db and GC.db.settings and GC.db.settings.sniper or {}
    local upgrades = prefs.tipUpgrade ~= false and GC.ForeverUpgrades or nil
    -- ...and what it sold for over the week and how many a day, on until the player turns it off too.
    forever.week = prefs.tipSales ~= false and weekSales(itemID, link, now) or nil
    forever.upgrade = link and upgrades and upgrades.TooltipVerdict and upgrades.TooltipVerdict(link) or nil
    forever.disenchant = GC.Tooltip._ForeverDisenchant(link or itemID, itemID)
  end
  -- Retail: what each version of an item sold per piece sold for (the region payload's X), and the
  -- one the link names by its item level. Never in BuildLines, which stays pure.
  local versions = GC.Data.CraftedVersions and GC.Data.CraftedVersions(itemID) or nil
  local crafted
  if versions then
    local ok, level = false, nil
    if link then ok, level = pcall(function() return C_Item.GetDetailedItemLevelInfo(link) end) end
    local ilvl = ok and type(level) == "number" and level > 0 and level or nil
    local version, entry = GC.CraftVersion.ByLevel(versions, ilvl)
    crafted = { versions = versions, version = version, entry = entry, ilvl = ilvl }
  end
  return GC.Tooltip.BuildLines(GC.Data.GetItemValue(itemID), now, {
    unitCost = GC.Acquisitions and GC.Acquisitions.UnitCostFor
      and GC.Acquisitions.UnitCostFor(itemID) or nil,
    region = GC.Data.Region and GC.Data.Region() or nil,
    origin = GC.Data.OriginState and GC.Data.OriginState() or nil,
    live = GC.Sniper and GC.Sniper.LiveFloor and GC.Sniper.LiveFloor(itemID, now) or nil,
    forever = forever,
    sellChance = GC.Data.SellChance and GC.Data.SellChance(itemID) or nil,
    crafted = crafted,
  })
end

-- Shift held over a stack in the bags, the bank or the mailbox: GoldCap's price lines for the whole
-- stack, as TSM showed them (Discord, 2026-11-30). Without Shift every line is the one-unit line it
-- always was.
-- `lines` (BuildLines') for a stack of `count`: each price line ("money", and the cheapest lot's
-- "live") at count times its figure, its label followed by the count ("AH value x20"); every other
-- line as it is. `lines` itself when there is no stack to price. The game's own "Sell Price" line is
-- the vendor's figure, and GoldCap prints none of its own (BuildLines).
function GC.Tooltip.ForStack(lines, count)
  if type(lines) ~= "table" or type(count) ~= "number" or count < 2 then return lines end
  local out = {}
  for i, ln in ipairs(lines) do
    if (ln.kind == "money" or ln.kind == "live") and type(ln.copper) == "number" then
      local whole = {}
      for k, v in pairs(ln) do whole[k] = v end
      whole.copper = ln.copper * count
      if ln.kind == "money" then
        whole.label = GC.L["%s x%d"]:format(ln.label, count)
      else
        whole.left = GC.L["%s x%d"]:format(ln.left, count)
      end
      out[i] = whole
    else
      out[i] = ln
    end
  end
  return out
end

-- Where the stack a tooltip shows is, for StackCount: { guid } for a bag or bank slot (its data's
-- `guid`: both games' bag and bank buttons draw their item with GameTooltip:SetBagItem,
-- ContainerFrame.lua and BankFrame(Templates).lua), { mail, attachment } for an item in the mailbox.
-- A mail's item has no guid: the tooltip keeps how it was drawn, the getter and its arguments
-- (TooltipDataHandler.lua's GetProcessingTooltipInfo, both games), and an inbox row's
-- SetInboxItem(mail) and an open mail's SetInboxItem(mail, attachment) are "GetInboxItem"
-- (MailFrame.lua, both games). nil for anything else: a link in chat, an auction house row.
function GC.Tooltip.StackSource(tooltip, data)
  if type(data) == "table" and type(data.guid) == "string" then return { guid = data.guid } end
  if type(tooltip) ~= "table" or type(tooltip.GetProcessingTooltipInfo) ~= "function" then return nil end
  local ok, info = pcall(tooltip.GetProcessingTooltipInfo, tooltip)
  if not ok or type(info) ~= "table" or info.getterName ~= "GetInboxItem" or type(info.getterArgs) ~= "table" then
    return nil
  end
  local mail, attachment = info.getterArgs[1], info.getterArgs[2]
  if type(mail) ~= "number" then return nil end
  return { mail = mail, attachment = type(attachment) == "number" and attachment or nil }
end

-- How many the stack at `source` (StackSource's) holds, from the client. A bag or bank slot: its
-- location (C_Item.GetItemLocation) and the stack there (C_Item.GetStackCount). An open mail's
-- attachment: GetInboxItem(mail, attachment)'s count. An inbox row: GetInboxHeaderInfo's
-- firstItemQuantity, the number the row draws on its icon (InboxFrame_Update's
-- SetItemButtonCount). All of it in live and Forever. nil for one item, for an equipped piece or
-- anything else not in a bag, a bank tab or the mailbox, and when the client does not answer.
function GC.Tooltip.StackCount(source)
  if type(source) ~= "table" then return nil end
  local n
  if type(source.guid) == "string" then
    local item = _G.C_Item
    if not (item and item.GetItemLocation and item.GetStackCount) then return nil end
    local ok, loc = pcall(item.GetItemLocation, source.guid)
    if not ok or type(loc) ~= "table" or type(loc.IsBagAndSlot) ~= "function" then return nil end
    local inBag, isBag = pcall(loc.IsBagAndSlot, loc)
    if not (inBag and isBag) then return nil end
    local got, count = pcall(item.GetStackCount, loc)
    n = got and tonumber(count) or nil
  elseif type(source.mail) == "number" then
    local ok, count
    if source.attachment and type(_G.GetInboxItem) == "function" then
      ok, count = pcall(function() return select(4, _G.GetInboxItem(source.mail, source.attachment)) end)
    elseif not source.attachment and type(_G.GetInboxHeaderInfo) == "function" then
      ok, count = pcall(function() return select(14, _G.GetInboxHeaderInfo(source.mail)) end)
    end
    n = ok and tonumber(count) or nil
  end
  return n and n > 1 and math.floor(n) or nil
end

-- Whether Shift is down now (IsShiftKeyDown, both games).
local function shiftHeld()
  local down = _G.IsShiftKeyDown
  return type(down) == "function" and down() and true or false
end

-- A price line's two columns as addBlock draws them: a "money" line, or the cheapest lot's "live".
local function columns(ln)
  local tip = GC.Util.ClientText
  if ln.kind == "money" then return tip(ln.label), GC.Util.CoinText(ln.copper) end
  return tip(ln.left), tip(GC.Util.CoinText(ln.copper) .. " · " .. ln.detail)
end

-- Draws GoldCap's lines for one item, under `heading` when there is one. Returns nothing; draws
-- nothing when GoldCap has no figure for the item. `shown` is per tooltip: the Companion nudge,
-- which is about the prices as a whole, is drawn once however many blocks there are. `link`: the
-- item's own link, for WoW: Forever's upgrade line; nil for a recipe's block and for an auction
-- house row that stands for every version of an item. `stack`: onTooltip's record for a bag, bank
-- or mailbox stack, nil anywhere else. With its count read (Shift held) the price lines are the whole stack's;
-- either way each price line drawn is noted on it, so a Shift pressed or let go later writes them
-- again (GC.Tooltip.OnModifier).
local function addBlock(tooltip, itemID, now, heading, shown, link, stack)
  local lines = GC.Tooltip.ItemLines(itemID, now, link)
  if not lines then return end
  local drawn = stack and stack.held and GC.Tooltip.ForStack(lines, stack.count) or lines
  local tip = GC.Util.ClientText
  if heading then tooltip:AddLine(tip(heading), B.tipLabel[1], B.tipLabel[2], B.tipLabel[3]) end
  for i, ln in ipairs(drawn) do
    if ln.kind == "money" then
      tooltip:AddDoubleLine(tip(ln.label), GC.Util.CoinText(ln.copper), B.tipLabel[1], B.tipLabel[2], B.tipLabel[3], B.tipWhite[1], B.tipWhite[2], B.tipWhite[3])
    elseif ln.kind == "live" then
      tooltip:AddDoubleLine(tip(ln.left), tip(GC.Util.CoinText(ln.copper) .. " · " .. ln.detail), B.tipLabel[1], B.tipLabel[2], B.tipLabel[3], B.tipWhite[1], B.tipWhite[2], B.tipWhite[3])
    elseif ln.kind == "hint" then
      if not shown.hint then tooltip:AddLine(GC.Util.WrapText(tip(ln.text)), B.tipHint[1], B.tipHint[2], B.tipHint[3], true) end
      shown.hint = true
    elseif ln.kind == "verdict" then
      local c = B[VERDICT_COLOR[ln.tone] or VERDICT_COLOR.dim]
      -- Broken here: one long line (an upgrade with every stat it changes) drew the whole tooltip
      -- as wide as itself, and the client's own wrap flag does not hold on WoW: Forever.
      tooltip:AddLine(GC.Util.WrapText(tip(ln.text)), c[1], c[2], c[3])
    else
      tooltip:AddDoubleLine(tip(ln.left), tip(ln.right), B.tipLabel[1], B.tipLabel[2], B.tipLabel[3], B.tipWhite[1], B.tipWhite[2], B.tipWhite[3])
    end
    if stack and (ln.kind == "money" or ln.kind == "live") and tooltip.NumLines then
      stack.rows[#stack.rows + 1] = { n = tooltip:NumLines(), line = lines[i], left = (columns(ln)) }
    end
  end
end

-- What a kind's mats fetch, roughly: whole gold from a gold up, whole silver under it, "~" for an
-- estimate (the window's Mats column reads so too).
local function roughMats(copper)
  if copper >= 10000 then
    copper = math.floor(copper / 10000) * 10000
  elseif copper >= 100 then
    copper = math.floor(copper / 100) * 100
  end
  return "~" .. GC.Util.Money(copper)
end

-- A bag item's place in the Disenchant window (GC.DisenchantFrame.Standing's answer: { state, mats,
-- n }) as one line in GoldCap's two columns: "Disenchant", and what its kind gives with where it
-- stands ("~10g, next"; "kept"; "cannot be disenchanted"; "not learned yet", "no price yet" before
-- there is a figure). Nothing for no standing. No auction house figure: the lines above are the
-- tooltip's own; where Mats comes from, the window's footer says.
function GC.Tooltip.DisenchantLines(standing)
  local state = type(standing) == "table" and standing.state or nil
  local value
  if state == "kept" then
    value = GC.L["kept"]
  elseif state == "cant" then
    value = GC.L["cannot be disenchanted"]
  elseif state == "next" or state == "listed" or state == "left" or state == "leftVendor" then
    if type(standing.mats) == "number" then
      value = roughMats(standing.mats)
    else
      value = (standing.n or 0) > 0 and GC.L["no price yet"] or GC.L["not learned yet"]
    end
    -- What follows for where the item stands in the window: next, or why it is left out.
    local why = state == "next" and GC.L["%s, next"] or state == "left" and GC.L["%s, AH pays more"]
      or state == "leftVendor" and GC.L["%s, vendor pays more"] or nil
    if why then value = why:format(value) end
  else
    return nil
  end
  return { { left = GC.L["Disenchant"], right = value } }
end

local function addDisenchant(tooltip, owner, itemID)
  local frame = GC.DisenchantFrame
  if type(owner) ~= "table" or not (frame and frame.Standing) then return end
  local lines = GC.Tooltip.DisenchantLines(frame.Standing(owner, itemID))
  if not lines then return end
  local tip = GC.Util.ClientText
  for _, ln in ipairs(lines) do
    tooltip:AddDoubleLine(tip(ln.left), tip(ln.right), B.tipLabel[1], B.tipLabel[2], B.tipLabel[3], B.tipWhite[1], B.tipWhite[2], B.tipWhite[3])
  end
end

-- Tooltips of GoldCap's own windows that carry its lines as GameTooltip does, their owner read
-- the same way (UI/DisenchantFrame.lua's item tooltip, which never compares on its own).
GC.Tooltip.Carriers = {}

-- The last bag, bank or mailbox stack a tooltip drew GoldCap's lines for: { tooltip, owner, source
-- (GC.Tooltip.StackSource's), held (Shift was down at the draw), count (the stack, read once Shift
-- is down; false for a single item), rows (each price line drawn: its line number, its one-unit
-- line, the left text written) }. One at a time, as one tooltip is under the cursor; a new draw of
-- the same tooltip replaces it.
GC.Tooltip._stack = nil

local function onTooltip(tooltip, data)
  local carrier = GC.Tooltip.Carriers[tooltip] == true
  if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip and not carrier then return end
  if GC.Tooltip._stack and GC.Tooltip._stack.tooltip == tooltip then GC.Tooltip._stack = nil end
  if not (GC.db and GC.db.settings and GC.db.settings.tooltip) then return end
  -- Three ways a tooltip names its item, tried in that order. A hyperlink (or a bag item's
  -- guid) is the usual one -- but an AUCTION HOUSE item-group row, the browse list's single
  -- "Star Belt" standing for every listing of it, has neither: it is an item KEY, and this
  -- returned empty-handed on the one screen GoldCap exists for. The payload carries `id`
  -- there, which is the itemID and the right answer, since a group row is priced per item --
  -- exactly what GetItemValue is keyed on. GetItem() is the last resort, for a frame whose
  -- payload carries none of it.
  local link = data and (data.hyperlink or (data.guid and C_Item.GetItemLinkByGUID(data.guid)))
  local itemID = link and C_Item.GetItemInfoInstant(link) or nil
  if not itemID and data and type(data.id) == "number" then itemID = data.id end
  if not itemID and tooltip.GetItem then
    local _, shownLink = tooltip:GetItem()
    if shownLink then itemID, link = C_Item.GetItemInfoInstant(shownLink), shownLink end
  end
  if type(itemID) ~= "number" then return end
  -- The tooltip of a Sell row standing for one item level or one pet (UI/Sell/Row.lua): the
  -- figure GetItemValue has is every item level's, or every pet's, and the row's panel says there
  -- is none for this one -- so this says the same, rather than print the merged one under it.
  -- Read off the tooltip's own owner, the row, and nothing else: a flag the Sell tab kept
  -- outlived a row hidden under the cursor, and every item tooltip after it lost its value.
  local owner = (tooltip == GameTooltip or carrier) and tooltip.GetOwner and tooltip:GetOwner() or nil
  -- A BUY line's row draws GoldCap's lines for its item itself (UI/BuyFrame.lua's showLineTooltip):
  -- the market figure that line is priced and capped against, and whose it is. This block's figure
  -- is not always that one, and its Source line would say the same thing twice. Read off the owner
  -- for the same reason as the variant below.
  if type(owner) == "table" and owner.goldcapOwnLines then return end
  local variant = type(owner) == "table" and owner.goldcapVariant or nil
  if variant then
    tooltip:AddLine(GC.Util.WrapText(GC.Util.ClientText(variant == "pet" and GC.L["no market figure for caged pets"]
      or GC.L["no market figure for this item level"])), B.tipHint[1], B.tipHint[2], B.tipHint[3], true)
    return
  end
  local now = time()
  -- A recipe's tooltip (a schematic, a pattern, a formula) is the recipe's payload with the item it
  -- makes as its hyperlink, and the game draws that item's own lines inside it: a probe on the
  -- live client (2026-10-19) read id 278333, Schematic: R0CKY-To-Go, with the hyperlink
  -- [R0CKY-To-Go]. The lookup above takes the hyperlink first, so GoldCap's lines under a recipe
  -- were the crafted item's, unlabelled, beside the game's own price for the recipe. Now the
  -- recipe's own figure comes first, if GoldCap has one, and the crafted item's block says whose
  -- it is.
  local recipeID = data and type(data.id) == "number" and data.id ~= itemID and data.id or nil
  if recipeID and select(6, C_Item.GetItemInfoInstant(recipeID)) ~= CLASS_RECIPE then recipeID = nil end
  -- An item in a bag, a bank tab or the mailbox (GC.Tooltip.StackSource): the stack is read only
  -- while Shift is down, and a draw without it reads nothing more than it always did. A stack of
  -- recipes prices the recipes, not what they make.
  local stack = nil
  local source = GC.Tooltip.StackSource(tooltip, data)
  if source then
    local held = shiftHeld()
    local count = held and GC.Tooltip.StackCount(source) or nil
    if not (held and count == nil) then
      stack = { tooltip = tooltip, owner = tooltip.GetOwner and tooltip:GetOwner() or nil, source = source,
        held = held, count = count, rows = {} }
    end
  end
  local shown = {}
  if recipeID then
    addBlock(tooltip, recipeID, now, nil, shown, nil, stack)
    local name = link and link:match("|h%[(.-)%]|h") or GC.Util.ItemName(itemID)
    addBlock(tooltip, itemID, now, (GC.L["Makes %s"]):format(name or ("item " .. itemID)), shown, link)
  else
    addBlock(tooltip, itemID, now, nil, shown, link, stack)
  end
  if stack and #stack.rows > 0 then GC.Tooltip._stack = stack end
  addDisenchant(tooltip, owner, itemID)
end

-- Shift pressed or let go (MODIFIER_STATE_CHANGED) while a bag, bank or mailbox stack's tooltip is
-- up: its price lines are written again in place, for the whole stack or for one, and the tooltip
-- sized to them. In place, because drawing the tooltip again from here would run the game's item comparison
-- inside GoldCap's code, and C_TooltipComparison.CompareItem is protected in both games: with Shift
-- held that is a blocked action. A bag slot draws itself again every 0.2 s anyway (its UpdateTooltip,
-- ContainerFrame.lua); a bank slot has no UpdateTooltip in either game (BankFrame.lua,
-- BankFrameTemplates.lua) and keeps what it drew until the cursor leaves. Nothing is written over
-- a tooltip that has moved on: another owner, hidden, or a line that no longer holds what GoldCap
-- wrote (the game drew it again, and that draw already followed the key).
local STACK_KEYS = { LSHIFT = true, RSHIFT = true }

function GC.Tooltip.OnModifier(key)
  local s = GC.Tooltip._stack
  if not (s and STACK_KEYS[key]) then return end
  local tooltip = s.tooltip
  if not (tooltip.IsShown and tooltip:IsShown()) or (tooltip.GetOwner and tooltip:GetOwner() ~= s.owner) then
    GC.Tooltip._stack = nil
    return
  end
  local held = shiftHeld()
  if held == s.held then return end
  if s.count == nil then s.count = GC.Tooltip.StackCount(s.source) or false end
  if not s.count then
    s.held = held
    return
  end
  if not (tooltip.GetLeftLine and tooltip.GetRightLine and tooltip.NumLines) then return end
  local ok, plan = pcall(function()
    local out = {}
    for i, r in ipairs(s.rows) do
      if r.n > tooltip:NumLines() then return nil end
      local left, right = tooltip:GetLeftLine(r.n), tooltip:GetRightLine(r.n)
      if not (left and right and left:GetText() == r.left) then return nil end
      local ln = held and GC.Tooltip.ForStack({ r.line }, s.count)[1] or r.line
      local l, rt = columns(ln)
      out[i] = { left = left, right = right, l = l, r = rt }
    end
    return out
  end)
  if not (ok and plan) then
    GC.Tooltip._stack = nil
    return
  end
  for i, p in ipairs(plan) do
    p.left:SetText(p.l)
    p.right:SetText(p.r)
    s.rows[i].left = p.l
  end
  s.held = held
  tooltip:Show()
end

-- Guarded so the file also loads under busted (no WoW globals there)
if TooltipDataProcessor and Enum and Enum.TooltipDataType then
  TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, onTooltip)
  -- The event is in both games' API (KeyBindingsDocumentation.lua); registered through pcall all the
  -- same, as an unknown event would stop the file.
  if type(CreateFrame) == "function" then
    local keys = CreateFrame("Frame")
    if pcall(keys.RegisterEvent, keys, "MODIFIER_STATE_CHANGED") then
      keys:SetScript("OnEvent", function(_, _, key) GC.Tooltip.OnModifier(key) end)
    end
  end
end
