local helper = require("spec.spec_helper")

describe("locale layer", function()
  local GC

  before_each(function()
    GC = helper.loadModule("Core/Util.lua")
    helper.loadModule("Locale/Core.lua", GC)
  end)

  it("returns the key itself when nothing is translated", function()
    assert.equal("Post", GC.L["Post"])
    assert.equal("No deals yet.", GC.L["No deals yet."])
  end)

  it("returns the active language's string once activated", function()
    GC.Locales.deDE = { ["Post"] = "Einstellen" }
    GC.ActivateLocale("deDE")
    assert.equal("Einstellen", GC.L["Post"])
    assert.equal("Cancel", GC.L["Cancel"]) -- untranslated key still degrades to English
  end)

  it("falls back to English for an unknown code", function()
    GC.Locales.deDE = { ["Post"] = "Einstellen" }
    GC.ActivateLocale("deDE")
    GC.ActivateLocale("xxXX")
    assert.equal("Post", GC.L["Post"])
  end)

  it("refuses writes so a string can never be set at runtime", function()
    assert.has_error(function() GC.L["Post"] = "nope" end)
  end)

  it("applies the saved setting over the client locale", function()
    _G.GetLocale = function() return "deDE" end
    GC.Locales.deDE = { ["Post"] = "Einstellen" }
    GC.Locales.ukUA = { ["Post"] = "Виставити" }
    GC.db = { settings = { locale = "auto" } }
    GC.ApplyLocale()
    assert.equal("Einstellen", GC.L["Post"])
    GC.db.settings.locale = "ukUA"
    GC.ApplyLocale()
    assert.equal("Виставити", GC.L["Post"])
    _G.GetLocale = nil
  end)

  it("offers every language as a choice, in its own language, auto first", function()
    local choices = GC.LOCALE_CHOICES
    assert.equal("auto", choices[1].code)
    local seen = {}
    for _, choice in ipairs(choices) do
      assert.is_string(choice.label)
      assert.is_nil(seen[choice.code], "duplicate choice " .. tostring(choice.code))
      seen[choice.code] = true
    end
    -- Ukrainian is the reason this picker exists: GetLocale() never returns it.
    assert.is_true(seen.ukUA)
    assert.is_true(seen.koKR)
    assert.equal(13, #choices) -- auto + 11 client locales + ukUA
  end)

  -- The Sell tab speaks to a French player as tu, as THE BOOK settled: one line of the dock said
  -- "attends une minute" and the next "réessayez" (final review M8).
  it("keeps the French Sell tab's post lines in one register", function()
    local fr = helper.loadModule("Locale/Core.lua")
    helper.loadModule("Locale/frFR.lua", fr)
    local translations = fr.Locales.frFR
    for _, key in ipairs({ "The auction house did not answer. Try again",
        "Last post may still go up. Wait a minute", "No answer yet, listening for a minute",
        "%d ahead of you", "Click Confirm to post" }) do
      local text = assert(translations[key], "frFR is missing " .. key)
      assert.is_nil(text:find("vous", 1, true), text)
      assert.is_nil(text:find("ez%f[%A]"), text)
    end
  end)

  -- ...and every French string the Sell tab shows, not only the new ones: its older lines said
  -- vous ("Terminez", "cliquez", "vos sacs") beside THE BOOK's tu (final review M8).
  it("speaks tu in every French string the Sell tab shows", function()
    local fr = helper.loadModule("Locale/Core.lua")
    helper.loadModule("Locale/frFR.lua", fr)
    local translations = fr.Locales.frFR
    local keys = {}
    local sellPaths = { "GoldCap/UI/SellViewModel.lua", "GoldCap/Core/SellPositions.lua",
      "GoldCap/Core/PostQueue.lua", "GoldCap/Core/CancelQueue.lua", "GoldCap/UI/SellPace_Camelot.lua" }
    for _, path in ipairs(helper.SELL_FILES) do sellPaths[#sellPaths + 1] = "GoldCap/" .. path end
    for _, path in ipairs(helper.SELL_UI_FILES) do sellPaths[#sellPaths + 1] = "GoldCap/" .. path end
    for _, path in ipairs(sellPaths) do
      local file = assert(io.open(path, "r"))
      local source = file:read("*a")
      file:close()
      for key in source:gmatch('GC%.L%["(.-)"%]') do keys[key] = true end
      -- The queue's reasons, looked up by value (UI/Sell/Row.lua's ROW_TAG_TEXT).
      for key in source:gmatch('= "([^"\n]-)",\n') do keys[key] = true end
    end
    local checked = 0
    for key in pairs(keys) do
      local text = translations[key]
      if text then
        checked = checked + 1
        for _, word in ipairs({ "%f[%w]vous%f[%W]", "%f[%w]votre%f[%W]", "%f[%w]vos%f[%W]", "%f[%w]%a+ez%f[%W]" }) do
          assert.is_nil(text:find(word), ("frFR %q: %q"):format(key, text))
        end
      end
    end
    assert.is_true(checked > 100)
  end)

  -- The tooltip's live line (UI/Tooltip.lua): "En la casa de subastas ahora" ran 15-20 glyphs wider
  -- than any other GoldCap line, and a label with its own "now" said it twice beside "ahora mismo".
  -- The detail already says when (final review M2).
  it("keeps the live line's label short in Spanish, Portuguese and German, with no 'now' of its own", function()
    -- German said "gerade" twice in the just-now case: "Gerade im AH: … · gerade eben".
    local expected = { esES = "En subasta", esMX = "En subasta", ptBR = "No leilão", deDE = "Im AH" }
    for code, label in pairs(expected) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      assert.equal(label, loc.Locales[code]["On the AH now"], code)
    end
  end)

  -- /goldcap status's two "sync again" reasons (UI/ImportDialog.lua): the addon reads the Companion's
  -- file only at load, so the line does not change after a sync until the player reloads -- in every
  -- language, or the player concludes the Companion is broken (final re-review N1).
  it("tells a player whose Companion must sync again to /reload after it, in every language", function()
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      for _, key in ipairs({ "the Companion wrote an empty copy. Let it sync, then /reload",
          "the Companion wrote it with no prices. Let it sync, then /reload" }) do
        local text = assert(loc.Locales[code][key], code .. " is missing " .. key)
        assert.is_truthy(text:find("/reload", 1, true), code .. ": " .. text)
      end
    end
  end)

  -- The check pane's "Confidence" was renamed to what it measures (Core/CheckVerdict.lua's
  -- FACT_LABEL.confidence). Every language says it in its own words, and none keeps the old key
  -- behind: a stale translation of a word nothing asks for any more is a trap for the next edit.
  it("names the sales evidence fact and its readings in every language, and drops the old words", function()
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      for _, key in ipairs({ "Sales evidence", "weak", "fair", "strong" }) do
        assert.is_string(loc.Locales[code][key], code .. " is missing " .. key)
      end
      for _, key in ipairs({ "Confidence", "Sales certainty", "low", "high" }) do
        assert.is_nil(loc.Locales[code][key], code .. " still carries " .. key)
      end
    end
  end)

  -- The scan's filtered count takes rows under the player's Min profit per buy as well as the
  -- ones that are hard to resell (Core/FullScan.lua). The empty board says so in every language;
  -- the pass's readout counts them under the same word. The old keys, which named only the second
  -- reason, are gone, and so are the readout's old sentences.
  it("says what the scan's filtered count counts, in every language", function()
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      for _, key in ipairs({ "deals %s · items %s · filtered %s",
          "%d filtered out: hard to resell, or under your Min profit per buy" }) do
        assert.is_string(loc.Locales[code][key], code .. " is missing " .. key)
      end
      assert.is_nil(loc.Locales[code][", %d hidden as unsellable"], code .. " keeps the old status key")
      assert.is_nil(loc.Locales[code]["%d filtered out as hard to resell"], code .. " keeps the old empty-state key")
      assert.is_nil(loc.Locales[code][", %d hidden: hard to resell or under your min profit"],
        code .. " keeps the old readout's hidden note")
    end
  end)

  -- The needs-gold cell names gold the character must HOLD, not a price being asked: es, mx and pt
  -- say "exige", not the "pide"/"pede" a seller's asking price takes.
  it("words the needs-gold cell as gold to hold in Spanish and Portuguese", function()
    local expected = { esES = "exige %s", esMX = "exige %s", ptBR = "exige %s" }
    for code, label in pairs(expected) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      assert.equal(label, loc.Locales[code]["needs %s"], code)
    end
  end)

  it("resolves the client locale on auto and the chosen one otherwise", function()
    assert.equal("deDE", GC.ResolveLocale("auto", "deDE"))
    assert.equal("enUS", GC.ResolveLocale("auto", nil))
    assert.equal("ukUA", GC.ResolveLocale("ukUA", "deDE"))
    -- enGB never reaches us (the client reports enUS), but a stray value must not blank out.
    assert.equal("enUS", GC.ResolveLocale("auto", "enGB"))
    assert.equal("enUS", GC.ResolveLocale("auto", "xxXX"))
  end)

  -- Owner rule: i18n in all twelve. The contract spec lets a key fall back to English; these may
  -- not. The 3b follow-up key and every key plan 3c added.
  it("carries the Forever keys in all twelve languages", function()
    local keys = {
      "What this buy would make is under your minimum profit.",
      "Below vendor", "Under market", "deals %s · items %s",
      "the server cut the full scan short: deals from lowest prices only",
      "Buy at or under %s: a vendor pays %s each. This buy makes %s.",
      "Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit.",
      "No deals in your last scan.",
      "GoldCap looks for items listed cheaper than they are worth. SCAN looks again.",
      "No scan of this auction house yet.",
      "GoldCap scans when you open the auction house; SCAN on this board scans again.",
      "under the vendor price. Click Buy to purchase",
      "far under the market, resale speed unknown. Click Buy to purchase",
      "AH value",
      "no live price", "NO LIVE PRICE YET", "Checking prices: waiting for the Auction House…",
      "last live price %s ago",
      "Press Buy again to buy this quantity",
      "%ds", "%dm", "%dh", "%dd",
      -- Final review m5: four of 3c's keys the list had missed.
      "This lot holds more units than your Max units per buy.",
      "sure profit: a vendor pays %s each",
      "resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown",
      "Checked against the live auction house a moment ago.",
      -- Task S: the settings panel's own Forever min-profit rows (one a board since 0.43.0) and its
      -- vendor-wallet note.
      "%s: min profit per buy",
      "%s: min profit per item",
      "At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger.",
    }
    for _, code in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU",
        "ukUA", "zhCN", "zhTW" }) do
      local f = assert(io.open("GoldCap/Locale/" .. code .. ".lua"))
      local text = f:read("*a")
      f:close()
      for _, key in ipairs(keys) do
        assert.is_truthy(text:find('["' .. key .. '"]', 1, true), code .. " lacks: " .. key)
      end
    end
  end)

  -- goldcap.gg's gear flips on WoW: Forever (Core/ForeverGearFlips.lua): every key they added.
  it("carries the gear flips keys in all twelve languages", function()
    local keys = {
      "under its usual price, SELL posts it at %s. Click Buy to purchase",
      "buy at %s or less, usual price %s",
      "Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit.",
      "posted at %s on SELL for 24 hours, after the 5%% cut and the deposit",
      "held %d of %d days", "held %d days: sell it at market",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      for _, key in ipairs(keys) do
        local text = loc.Locales[code][key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_nil(text:find("\226\128[\147\148\166]"), code .. " has a long dash or an ellipsis: " .. text)
      end
    end
  end)

  -- Plan 3e (Road to 40, AH Upgrade Finder, loot recorder): every key it added, in every file.
  it("carries the plan 3e keys in all twelve languages", function()
    local keys = {
      "ROAD TO 40",
      "Road to 40: %s of %s (gold %s, bags %s).",
      "Road to 40: you have %s (gold %s, bags %s).",
      "Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect.",
      "At your pace you reach it at level %d.",
      "At your pace you will be %s short at level 40.",
      "You can pay for it now.",
      "Play a little longer for an estimate of your pace.",
      "Your gold has not grown lately, so there is no pace to estimate.",
      "Items in your bags that fetch more on the auction house than at a vendor: %d (%s more).",
      "Mount cost set to %s.",
      "Mount cost cleared.",
      "Could not read that amount. Type it like 12g 50s.",
      "Road to 40 with GoldCap: %s of %s for my mount (%d%%).",
      "No scan with gear in it yet. Open the auction house and let GoldCap scan it.",
      "Nothing on the auction house beats what you wear at your level.",
      "Items still loading: %d. Open this again in a moment.",
      "This client does not report item stats, so GoldCap cannot compare gear.",
      "No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5",
      "Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them.",
      "Stat weights: %s",
      "Unknown stat %s. Use one of: %s",
      "GoldCap now counts what drops from what you loot, with no names, for drop rates on goldcap.gg. The Companion shares it once that part is released. Type /gc loot off to stop.",
      "Loot counting is on.",
      -- Final review fix dispatch, M7: the off message also points at the new /gc loot clear.
      "Loot counting is off. Type /gc loot clear to remove what was recorded.",
      "Loot record cleared.",
    }
    for _, code in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ruRU",
        "ukUA", "zhCN", "zhTW" }) do
      local f = assert(io.open("GoldCap/Locale/" .. code .. ".lua"))
      local text = f:read("*a")
      f:close()
      for _, key in ipairs(keys) do
        assert.is_truthy(text:find('["' .. key .. '"]', 1, true), code .. " lacks: " .. key)
      end
    end
  end)

  -- BUY 2.0 (week 1): every string the BUY tab and its cap box can show, in all twelve. Read off
  -- the two files' own source -- their GC.L["..."] literals and their @localised-keys tables -- so
  -- a string added to the tab later is held to the same rule without anybody listing it here. The
  -- tab was English in every language before BUY 2.0; the owner plays in Russian.
  it("carries every BUY tab key in all twelve languages", function()
    local asked = {}
    for _, path in ipairs({ "GoldCap/UI/BuyFrame.lua", "GoldCap/UI/BuyCapEditor.lua", "GoldCap/UI/BuyLists.lua",
      "GoldCap/UI/BuyAddBox.lua", "GoldCap/UI/BuySearch.lua", "GoldCap/Core/AppRuns.lua" }) do
      local f = assert(io.open(path))
      local text = f:read("*a")
      f:close()
      for body in text:gmatch("@localised%-keys.-\n(.-)\n}") do
        for literal in body:gmatch('"(.-)"') do asked[literal] = true end
      end
      for raw in text:gmatch('GC%.L%["(.-)"%]') do asked[(raw:gsub('\\"', '"'))] = true end
    end
    local count = 0
    for _ in pairs(asked) do count = count + 1 end
    assert.is_true(count > 100)
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      for key in pairs(asked) do
        assert.is_truthy(loc.Locales[code][key], code .. " lacks: " .. key)
      end
    end
  end)

  -- BUY 2.0 week 2: a gear line's lots, the vendor panel and the quick list, by name -- the panel's
  -- strings live in UI/BuyVendorPanel.lua, which the rule above does not read.
  it("carries the BUY 2.0 week 2 keys in all twelve languages", function()
    local keys = {
      "BUY ONE · %s", "set a cap first", "not enough gold", "%s · %d lots", "%s · 1 lot",
      "%s · over your cap", "no cap for this item. Right-click the line to set one",
      "BUY · %s", "BUY %d · %s",
      "Make a list once, buy it here at or under your price.", "Item to add",
      "or plan a whole profession on goldcap.gg",
      "Could not find that item. Shift-click it, or type its item id.", "Remove from the list",
      -- Lists made in the game: "+ New", Import, Export, Rename, favourites, order and Delete.
      "List %d", "in game", "+ New", "New list", "Import a list…", "Rename…", "Add to favourites",
      "Remove from favourites", "Move up", "Move down", "Export", "Copy for Auctionator",
      "Copy as a TSM item list", "Delete this list…", "Delete %s? This cannot be undone.",
      "Added %d× %s to %s.", "Added %d× %s to a new list, %s.",
      "Lists come from goldcap.gg through the companion, or make one here with + New.",
      "GoldCap: Import a list", "Paste a list from goldcap.gg, TSM or Auctionator and press Import.",
      "Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s.",
      "Vendor list", "The run's vendor reagents. Press Ctrl+C to copy the list.",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      for _, key in ipairs(keys) do
        assert.is_truthy(loc.Locales[code][key], code .. " lacks: " .. key)
      end
    end
  end)

  -- ...and the week 1 keys by name, so a key renamed in the source cannot quietly drop out of the
  -- rule above along with its translations.
  it("carries the BUY 2.0 week 1 keys in all twelve languages", function()
    local keys = {
      "▲%d%% over your cap",
      "Blizzard's price: %s · %d s left", "Blizzard's price: %s", "%s · %s under market",
      "%s · at market price", "%d of %d at or under your cap", "Everything here is bought",
      "The rest is skipped for now", "still on the list: %d at a vendor · %d to craft",
      "skipped for this session, it stays on the list", "a vendor sells it for %s each",
      "a vendor sells it for %s each · the auction house asks %s", "a vendor sells it",
      "craft it for %s each", "craft it for %s each · %s here", "craft it yourself",
      "already in your bags and bank", "the cheapest is %s, your cap is %s",
      "nothing at or under your cap of %s", "RAISE CAP TO %s", "Skip",
      "PRICE EACH", "%s under your cap", "at a vendor · %s each", "at a vendor", "craft it · %s each",
      "bought", "skipped for now",
      "%d of %d done", "no cap", "cap %s",
      "buy %d of %d", "buy %d of %d, have %d in bags and bank", "%d at %s", "you take %d",
      "over your cap", "seen %s ago", "cheapest seen %s", "Market", "%s each", "Your cap",
      "Alert target", "right-click to skip or change the cap",
      "Skip for now", "Don't skip", "Raise cap to %s", "Change the cap…", "Use the default cap",
      "Cap for %s", "Set cap",
      "All", "To buy", "Over cap", "At a vendor", "To craft", "Bought", "Skipped",
      "Nothing on this list matches.",
      "YOUR LISTS", "%d of %d", "%d hits",
      "BUY %d", "buying...", "confirming...",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local f = assert(io.open("GoldCap/Locale/" .. code .. ".lua"))
      local text = f:read("*a")
      f:close()
      for _, key in ipairs(keys) do
        assert.is_truthy(text:find('["' .. key .. '"]', 1, true), code .. " lacks: " .. key)
      end
    end
  end)

  -- The Items board's look at its set (owner, retail 2026-10-11): the empty board, the status line.
  it("carries the Items board's checking words in all twelve languages", function()
    local keys = {
      "Checking %d gear, pets and recipes…",
      "Deals appear here as the auction house answers.",
      "checking items %d of %d",
      "deals %s · watching %d items",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local f = assert(io.open("GoldCap/Locale/" .. code .. ".lua"))
      local text = f:read("*a")
      f:close()
      for _, key in ipairs(keys) do
        assert.is_truthy(text:find('["' .. key .. '"]', 1, true), code .. " lacks: " .. key)
      end
    end
  end)

  -- The Items board in two sections, its collection marks and its filter (owner, 2026-10-12).
  it("carries the Flips and Rare finds keys in all twelve languages, Russian as the owner reads it", function()
    local keys = {
      "Flips", "Rare finds", "No flips on this realm right now", "No rare finds on this realm right now",
      "Nothing here you lack", "Only what I lack",
      "Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know.",
      "Not collected", "Not known by this character", "Appearance known",
      "Cheapest of %d realms", "Among the cheapest 10%% of %d realms", "Cheaper than 3 in 4 of %d realms",
      "Sold %d times in 30 days", "Sold once in 30 days", "last for %s %s",
      "%d days ago", "1 day ago", "%d hours ago", "1 hour ago", "less than an hour ago",
      "No sale seen in 30 days", "Sold %d times in 7 days on %d realms",
      "Rare find: seldom sold, so GoldCap puts no price on it",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        -- Read whole in every language: never cut short, and no long dash anywhere.
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
    local ru = helper.loadModule("Locale/Core.lua")
    helper.loadModule("Locale/ruRU.lua", ru)
    assert.equal("Перепродажа", ru.Locales.ruRU["Flips"])
    assert.equal("Редкости", ru.Locales.ruRU["Rare finds"])
    assert.equal("Только то, чего нет", ru.Locales.ruRU["Only what I lack"])
  end)

  -- The owner plays in Russian: the words the dock and the rows say most, pinned as they read.
  it("says the BUY dock's words naturally in Russian and Ukrainian", function()
    local expected = {
      ruRU = { ["BUY %d"] = "КУПИТЬ %d", ["RAISE CAP TO %s"] = "ПОДНЯТЬ ДО %s", ["Skip"] = "Пропустить",
               ["Your cap"] = "Ваш потолок", ["no cap"] = "без потолка" },
      ukUA = { ["BUY %d"] = "КУПИТИ %d", ["RAISE CAP TO %s"] = "ПІДНЯТИ ДО %s", ["Skip"] = "Пропустити",
               ["Your cap"] = "Ваша стеля", ["no cap"] = "без стелі" },
    }
    for code, strings in pairs(expected) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      for key, text in pairs(strings) do assert.equal(text, loc.Locales[code][key], code .. " " .. key) end
    end
  end)
  -- Followed groups (plan 2026-10-22): every key the groups' DEALS chip, SELL's rules and the
  -- cancel run added, in all twelve files, read whole and with no long dash.
  it("carries the group rules keys in all twelve languages", function()
    local keys = {
      -- DEALS (task 7)
      "GROUP", "Listed at or under the deal price of a group you follow (%s)",
      -- the rule in words (task 8)
      "1 at a time", "all you have", "%d h", "not under %d%% of usual", "not under the cost to craft",
      "%d%% cheaper each time it comes back",
      -- SELL's row, mark and dock (task 11)
      "Group you follow: %s", "Marked for you: it is in a group you follow.", "under group floor",
      "the market is under your group's floor. Type a price to post anyway",
      -- cancel by the group's floor and the threshold (task 12)
      "Min. undercut to cancel (%)",
      "Cancel only when someone undercuts you by more than this percent. At 0 any undercut counts. Lots far below their value are always queued.",
      "small undercut", "relisting would go under your group's floor. Hold",
      "undercut by less than your cancel setting. Hold",
      -- the cancel run (task 13)
      "Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first.",
      "Cancel %d lots? One press per lot, CONFIRM first.", "Cancel 1 lot? You lose its %s deposit. Press CONFIRM.",
      "Cancel 1 lot? Press CONFIRM.", "CANCEL NEXT (%d)",
      "Press again to cancel the next lot", "Stopped: 20 seconds without a press",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
      -- The DEALS chip is a fixed width: eleven characters at most in every language.
      local chars = 0
      for _ in strings["GROUP"]:gmatch("[^\128-\191]") do chars = chars + 1 end
      assert.is_true(chars <= 11, code .. " GROUP is too long for the chip")
      -- The run's arm names the button the way the button says it.
      for _, key in ipairs({ "Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first.",
          "Cancel %d lots? One press per lot, CONFIRM first.", "Cancel 1 lot? You lose its %s deposit. Press CONFIRM.",
          "Cancel 1 lot? Press CONFIRM." }) do
        assert.is_truthy(strings[key]:find(strings["CONFIRM"], 1, true), code .. " names CONFIRM its own way: " .. key)
      end
    end
  end)

  -- The Sell tab's GROUPS row and the default price (owner, 2026-10-25).
  it("carries the Sell groups and default price keys in all twelve languages", function()
    local keys = {
      "GROUPS", "ALL %d", "MY GROUPS %d", "MY GROUPS", "Post goes through your groups only",
      "Post goes through %s only", "Nothing left in this group",
      "Everything from this group in your bags is posted. Pick ALL to see the rest of your bags.",
      "Posting your groups: %d of %d done", "Posting %s: %d of %d done", "your default from Settings",
      "%s never posts under %s", "Default price",
      "Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red.",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
      -- The empty group names the ALL chip, and the heading the POST button, the way they read.
      local all = strings["ALL %d"]:gsub("%s*%%d", "")
      assert.is_truthy(strings["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."]
        :find(all, 1, true), code .. " names ALL its own way")
      assert.equal(strings["MY GROUPS"], (strings["MY GROUPS %d"]:gsub("%s*%%d", "")), code .. " MY GROUPS")
      for _, key in ipairs({ "Post goes through your groups only", "Post goes through %s only" }) do
        assert.is_truthy(strings[key]:lower():find(strings["POST"]:lower(), 1, true), code .. " names POST its own way: " .. key)
      end
    end
  end)

  -- 0.51.0: MY LOTS' profit on a SOLD OUT row and in its banner (UI/Sell/Sold.lua). string.format
  -- takes its values in order, so every language keeps English's order of them.
  it("carries the MY LOTS profit keys in all twelve languages, in English's order, none cut short and none with a dash", function()
    local keys = { "all %d sold for %s · paid %s · money in your mailbox", "%s profit on %d of %d sales", "%s profit" }
    local f = assert(io.open("GoldCap/UI/Sell/Sold.lua"))
    local source = f:read("*a")
    f:close()
    for _, key in ipairs(keys) do
      assert.is_truthy(source:find('GC.L["' .. key .. '"]', 1, true), "UI/Sell/Sold.lua no longer asks: " .. key)
    end
    local function order(text)
      local found = {}
      for spec in text:gmatch("%%([sd])") do found[#found + 1] = spec end
      return table.concat(found)
    end
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        if code ~= "enUS" then assert.are_not.equal(key, text, code .. " is English: " .. key) end
        assert.equal(order(key), order(text), code .. " moves a value: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("...", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- The Items board's line under a flip's name (owner, 2026-10-25: two lines a row at most).
  it("carries the Items board row keys in all twelve languages", function()
    local keys = {
      "Sells here within a day", "Sells here in about 1 day", "Sells here in about %d days",
      "Sells on %s within a day", "Sells on %s in about 1 day", "Sells on %s in about %d days",
      "Sold once in 7 days", "Sold %d times in 7 days",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- The Check on an Items lot and on a followed group's deal (owner, 2026-10-25).
  it("carries the Check panel's realm and group keys in all twelve languages", function()
    local keys = {
      "after the 5% cut, if it sells at the region's price",
      "a unit, at or under the group's price of %s",
      "From a group you follow on goldcap.gg. Whether it resells is yours to judge.",
      "Region price", "Group's price",
      "at or under the group's price. Click Buy to purchase",
      "price checked a moment ago. Whether it sells is your call",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- WoW: Forever's HERO tab (UI/HeroFrame.lua) and the upgrade line in an item's tooltip
  -- (Core/ForeverUpgrades.lua's TooltipVerdict), owner 2026-11-13.
  it("carries the HERO tab's keys in all twelve languages", function()
    local keys = {
      "Upgrade: %s over your %s",
      "Upgrade: %s, nothing worn there",
      "%s DPS",
      "%s (%s)",
      "Speed %s to %s",
      "You can wear it in %d levels",
      "You can wear it next level",
      "Not an upgrade for your %s: nothing here you use",
      "Attack power",
      "Attack power, crit and dodge",
      "Health while you level",
      "Mana and spell crit",
      "Health and mana back between fights",
      "Less damage from hits",
      "From Equip lines",
      "Spell damage and healing",
      "The weapon's damage per second",
      "Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only",
      "Main hand, about 14 attack power",
      "The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count",
      "The wand's damage per second. A staff or dagger counts for its stats only",
      "Cat and bear forms do not use it, so it counts for nothing",
      "%s · level %d",
      "Scan %s ago",
      "Scan again to read each version's own stats.",
      "Mount at 40",
      "GoldCap's pick: part of the strongest mix your gold pays for",
      "Open BUY",
      -- The guide, "?" and the rail's tooltip.
      "How HERO works",
      "Open BUY and buy the list there, at the auction house. Stat weights sets what counts for your class.",
      "HERO: gear upgrades for your character from the auction house",
      "Got it",
      "Nothing on the auction house fits the gold you carry yet.",
      "What counts for a %s",
      "The list changes as you type",
      "Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset.",
      "Sword, mace, fist",
      "Dagger",
      "From the weapon in your main hand. Backstab needs a dagger.",
      "Reset to %s",
      "Gold for your mount",
      "Riding at level 40",
      "Gold you carry",
      "Your bags",
      "Each stack at the better of a vendor and the AH",
      "%d items fetch more on the AH",
      "%s more than a vendor pays",
      "The upgrade on your list leaves %s toward it.",
      "The %d upgrades on your list leave %s toward it.",
      "Riding cost",
      "%s at the trainer. Type your own after a discount.",
      "Share in chat",
      "Upgrades",
      -- The tab as the character sheet: the doll, the slot panel and the bar.
      "Stat weights",
      "Bought",
      -- HERO's window, variant 2 (06.12): the header, the plate, the strip, the list and the guide.
      "up to %s of %s",
      "Best set for your gold",
      "Your set",
      "Your DPS %s → %s (+%d%%)",
      "%d upgrades for %s",
      "One upgrade for %s",
      "%s left of the budget",
      "%s over the budget",
      "%s points",
      "Add %d to BUY list",
      "On your BUY list",
      "Weighing the auction house",
      "%d of %d slots",
      "Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it.",
      "lvl %d",
      "Slot",
      "You wear → best buy",
      "DPS",
      "Points",
      "Score",
      "In your bags:",
      "Over budget",
      "On your BUY list, not a pick now",
      "Nothing on the auction house beats what you wear at your level.",
      "Better ones need level %d: one level to go.",
      "Better ones need level %d: %d levels to go.",
      "GoldCap does not weigh trinket, shirt and tabard effects.",
      "Your main hand's pick is a two-hander.",
      "You wear a two-hander, so the off hand stays empty.",
      "Every upgrade here costs more than your budget: the cheapest is %s.",
      "Still weighing this slot.",
      "Already yours: equip it, it costs nothing.",
      "In the best set for your gold.",
      "Fits your budget, but the set spends it on stronger buys.",
      "Costs more than your budget.",
      "The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none.",
      "Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick.",
      "Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend.",
      -- The hover's card.
      "Replaces %s",
      "Empty slot",
      "Best set",
      "Click the row for other choices",
      "Shift: full tooltips",
      "%d more",
      -- A slot's other choices under its row.
      "Done",
      "Your pick",
      "Level %d",
      "One piece per slot goes on your BUY list. Click the filled one to take %s off.",
      "All of them on your BUY list",
      "One of them on your BUY list for %s",
      "%d of them on your BUY list for %s",
      "Your choice for this slot.",
      "For later: the set buys only what you can wear at your level.",
      "Another choice for this slot.",
      -- Equip on a bag row.
      "Equip",
      "You cannot change gear in combat.",
      -- The weights panel: its trees and its source switch.
      "Weights from",
      "1 point",
      "%d points",
      -- The label over what you wear, beside a hovered piece.
      "You wear",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- 0.42.0: the stack's price on Shift, DEALS' NEW and newest first, HERO's share of the gold.
  it("carries the 0.42.0 keys in all twelve languages, none cut short and none with a dash", function()
    local keys = {
      "%s x%d",
      "NEW",
      "Click: the newest rows first, by when each came onto the board. Click again: the usual order.",
      "NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute.",
      "Nothing on the auction house fits %d%% of your gold yet.",
      -- DEALS' Buy anyway.
      "Buy anyway",
      "%d past your limit, the dearest at %s.",
      "This buy spends %s of your gold. Your %s is %s.",
      "Only your %s stops this buy. Raise the amount to buy past it.",
      "Past your limit. Click %s to buy.",
      "Set the amount to every unit up to %s: %s.",
      "After this buy the next listing is %s. Posted a copper under it, the %d make %s.",
      -- WoW: Forever's buy window (its receipt: THE PRICE, HOW IT SELLS) and SELLS.
      "SELLS",
      "under 1 a day",
      "~%s a day",
      "%d%% of lots sell",
      "%s up",
      "item level %d",
      "requires %d",
      "THE PRICE",
      "HOW IT SELLS",
      "This version sells for",
      "Sells for",
      "each",
      "half of its %s sales this week went higher",
      "its one sale this week",
      "%s (any)",
      "every version, middle of the week",
      "A vendor pays",
      "if it does not sell",
      "Sold this week",
      "Sold in %d days",
      "Listings that sell",
      "Listed now",
      "this is the only one",
      "this one is the cheapest",
      "%s listed across all versions",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- WoW: Forever: goldcap.gg's stop list on the check panel (Core/StopList.lua) and its suggested
  -- settings card (UI/SettingsFrame.lua).
  it("carries the stop list and suggested settings keys in all twelve languages, none with a dash", function()
    local keys = {
      "goldcap.gg: you lost %s on %d lots of this item", "%d lots unsold for 14 days",
      "Suggested by goldcap.gg", "%s now, %s suggested", "Settings are shared by all your characters.",
      "APPLY", "NOT NOW",
      "Raised: buys under this profit lost gold on your market.",
      "Lowered: your market sells fast enough for smaller profits.",
      "Fitted to the gold you usually carry.",
      "24-hour listings sell better on your market.",
      "8-hour listings sell better on your market.",
      "Capped at what your market can sell of one item.",
      -- A trap on the stop list, and what goldcap.gg learned of the market (Core/MarketNotes.lua).
      "%d GoldCap players' lots at %s or more came back; at %s they sell",
      "%d GoldCap players are already selling this here", "sells out fast", "about %s to sell at this price",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- 0.50.0: WoW: Forever's FARM tab (UI/FarmFrame.lua, Core/FarmView.lua).
  it("carries the FARM tab's keys in all twelve languages, none cut short and none with a dash", function()
    local keys = {
      "NOW", "Just now", "%s ago", "shows after %d min", "in %d min", "under %d min",
      "A loot card pops up for an item worth %s or more, or of rare quality or better.",
      "Loot cards are off.", "farming for %s", "New session", "looted", "if you sell it all there",
      "Items on the AH", "after the AH's %d%% cut", "Best loot", "Where", "No items with a price yet.",
      "Sells better on the AH", "Sells better at a vendor",
      "Gold an hour, best loot and where you farm show here while you farm.",
      "When", "Time", "Earned", "Last sessions",
      "A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept.",
      "No finished sessions yet.", "Nothing farmed yet",
      "Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions.",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
      -- The foot names the button by the language's own word for it.
      local foot = strings["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."]
      assert.truthy(foot:find(strings["New session"], 1, true), code .. ": the foot does not name New session")
    end
  end)

  -- 0.43.0: WoW: Forever's minimum profit, one a DEALS board, and how many items it keeps off.
  it("carries the 0.43.0 minimum profit keys in all twelve languages, none cut short and none with a dash", function()
    local keys = {
      "%s: min profit per buy",
      "%s: min profit per item",
      "On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum.",
      "On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum.",
      "%d found under your %s minimum profit.",
      "Lower it in Settings to see them.",
      "%d hidden: under your %s minimum profit",
      "Type it with a unit: 50c, 5s or 1g",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        if code ~= "enUS" then assert.are_not.equal(key, text, code .. " is English: " .. key) end
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
      -- The one-row field it replaced is gone from every language.
      assert.is_nil(strings["Min profit per buy"], code)
    end
  end)

  -- 0.42.0: HERO weighed by Forever Leveling BiS, its name the same in every language.
  it("carries the Forever Leveling BiS keys in all twelve languages, none cut short and none with a dash", function()
    local keys = {
      "Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis",
      "%s Forever Leveling BiS score",
      "Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does.",
    }
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_true(#text > 0, code .. " is empty: " .. key)
        assert.is_truthy(text:find("Forever Leveling BiS", 1, true), code .. " renames: " .. key)
        assert.equal(select(2, key:gsub("%%s", "")), select(2, text:gsub("%%s", "")), code .. " %s: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- 0.51.0: on WoW: Forever a BUY line that buys several random suffixes of one item is the item's
  -- name and how many (UI/BuyFrame_Camelot.lua, which the BUY tab rule above does not read). French
  -- writes it as English does, so it is held to the count and the name, not to differ.
  it("carries the 0.51.0 BUY versions key in all twelve languages, none cut short and none with a dash", function()
    local keys = { "%s (%d versions)" }
    local f = assert(io.open("GoldCap/UI/BuyFrame_Camelot.lua"))
    local source = f:read("*a")
    f:close()
    for _, key in ipairs(keys) do
      assert.is_truthy(source:find('GC.L["' .. key .. '"]', 1, true), "UI/BuyFrame_Camelot.lua no longer asks: " .. key)
    end
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_truthy(text:find("%s", 1, true) and text:find("%d", 1, true), code .. " drops the name or the count: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("...", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- 0.51.1: on WoW: Forever the buy window's line when the auction house answers a bid "The item
  -- was not found." (UI/SniperFrame.lua's GC.Sniper.OnAuctionHouseError).
  it("carries the 0.51.1 gone lot key in all twelve languages, none cut short and none with a dash", function()
    local keys = { "Already gone: someone bought it first, or the auction house no longer has it" }
    local f = assert(io.open("GoldCap/UI/SniperFrame.lua"))
    local source = f:read("*a")
    f:close()
    for _, key in ipairs(keys) do
      assert.is_truthy(source:find('GC.L["' .. key .. '"]', 1, true), "UI/SniperFrame.lua no longer asks: " .. key)
    end
    for _, code in ipairs(helper.localeCodes()) do
      local loc = helper.loadModule("Locale/Core.lua")
      helper.loadModule("Locale/" .. code .. ".lua", loc)
      local strings = loc.Locales[code]
      for _, key in ipairs(keys) do
        local text = strings[key]
        assert.is_string(text, code .. " lacks: " .. key)
        assert.is_nil(text:find("\226\128\166", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("...", 1, true), code .. " cuts short: " .. key)
        assert.is_nil(text:find("\226\128\148", 1, true), code .. " em dash: " .. key)
        assert.is_nil(text:find("\226\128\147", 1, true), code .. " en dash: " .. key)
      end
    end
  end)

  -- The HERO tab speaks to a French player as tu, as the Sell tab does: its first strings said vous
  -- ("Vous pourrez le porter", "votre classe") while the doll's said tu.
  it("speaks tu in every French string the HERO tab shows", function()
    local fr = helper.loadModule("Locale/Core.lua")
    helper.loadModule("Locale/frFR.lua", fr)
    local translations = fr.Locales.frFR
    local keys = {}
    for _, path in ipairs({ "GoldCap/UI/HeroFrame.lua", "GoldCap/Core/ForeverUpgrades.lua" }) do
      local file = assert(io.open(path, "r"))
      local source = file:read("*a")
      file:close()
      for key in source:gmatch('GC%.L%["(.-)"%]') do keys[key] = true end
    end
    local checked = 0
    for key in pairs(keys) do
      local text = translations[key]
      if text then
        checked = checked + 1
        -- "chez" is a preposition, not a vous imperative.
        local plain = text:gsub("%f[%w]chez%f[%W]", "")
        for _, word in ipairs({ "%f[%w]vous%f[%W]", "%f[%w]votre%f[%W]", "%f[%w]vos%f[%W]", "%f[%w]%a+ez%f[%W]" }) do
          assert.is_nil(plain:find(word), ("frFR %q: %q"):format(key, text))
        end
      end
    end
    assert.is_true(checked > 40)
  end)

  -- The buy drawer's hints name the button by what that button reads in the player's language:
  -- «Нажмите Confirm» under a button that says ПОДТВЕРДИТЬ sent a Russian player hunting.
  it("names the quote buttons by the language's own label in the quote hints", function()
    local hints = {
      { "quote %s. Click Confirm to buy", "Confirm" },
      { "quote expired. Refresh to re-check the price", "Refresh" },
      { "quote expires in %d s. Click Confirm to buy", "Confirm" },
    }
    for _, code in ipairs(helper.localeCodes()) do
      if code ~= "enUS" then
        local loc = helper.loadModule("Locale/Core.lua")
        helper.loadModule("Locale/" .. code .. ".lua", loc)
        local strings = loc.Locales[code]
        for _, hint in ipairs(hints) do
          local text, word = strings[hint[1]], hint[2]
          assert.is_string(text, code .. " lacks: " .. hint[1])
          assert.is_string(strings[word], code .. " lacks the label: " .. word)
          assert.is_truthy(text:find(strings[word], 1, true), code .. " hint does not carry its " .. word .. " label")
          assert.is_nil(text:find("%f[%a]" .. word .. "%f[%A]"), code .. " hint still says " .. word)
        end
      end
    end
  end)

  it("gives the buy drawer's primary button a localized label at every call", function()
    local f = assert(io.open("GoldCap/UI/SniperFrame.lua"))
    local text = f:read("*a")
    f:close()
    assert.is_nil(text:find('setPrimaryLabel%("'), "setPrimaryLabel is passed a bare string literal")
  end)
end)
