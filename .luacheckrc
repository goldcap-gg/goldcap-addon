std = "lua51"
max_line_length = false
self = false
-- Other people's libraries, shipped as their authors publish them (GoldCap/Libs/README.txt).
exclude_files = { "GoldCap/Libs" }

-- both keys so the busted std applies when luacheck runs from addon/ (local)
-- AND from the repo root (CI passes paths like addon/spec/...)
files["spec/"] = { std = "lua51+busted" }
files["addon/spec/"] = { std = "lua51+busted" }

-- The three GoldCap_OnAddonCompartment* globals are named by GoldCap.toc's
-- AddonCompartment* directives, which is the only way the client can reach them. `GoldCap` is the
-- public API other addons read prices through (Services/PublicAPI.lua).
globals = { "GoldCap", "GoldCapDB", "GoldCap_MarketData", "GoldCap_AppData", "GoldCap_AppLedger", "GoldCap_AppRuns", "SLASH_GOLDCAP1", "SLASH_GOLDCAP2", "SlashCmdList", "GoldCapSniperFrame",
  "GoldCap_OnAddonCompartmentClick", "GoldCap_OnAddonCompartmentEnter", "GoldCap_OnAddonCompartmentLeave" }

read_globals = {
  "CreateFrame", "UIParent", "CreateFontFamily", "GameFontNormal", "GameTooltip", "ItemRefTooltip",
  -- A board row's item tooltip without the comparison windows (UI/SniperFrame.lua's _ShowItemTooltip).
  "GameTooltip_SuppressAutomaticCompareItem",
  -- BUY 2.0 week 2: the merchant (UI/BuyVendorPanel.lua).
  "BuyMerchantItem", "GetMerchantNumItems", "GetMerchantItemID", "GetMerchantItemMaxStack",
  "C_MerchantFrame", "MerchantFrame",
  -- BUY 2.0's item box: a shift-click reaches it through a post-hook on InsertLink.
  "ChatFrameUtil",
  -- The keys GoldCap's bindings are on: the DEALS key's name on the buy window's main button
  -- (UI/SniperFrame.lua's _PaintKeyHint), and every key on GoldCap's Options page (UI/OptionsPage.lua).
  "GetBindingKey", "GetBindingText",
  -- A board row's item answers the client's modified clicks (ctrl tries it on, shift links it)
  -- and shows the magnifier while ctrl is held, as the auction house's own rows do.
  "IsModifiedClick", "HandleModifiedItemClick", "ShowInspectCursor", "ResetCursor",
  -- Final review M3: GetCoinTextureString is absent in WoW: Forever and must never be called
  -- bare outside GC.Util.CoinText (GoldCap/Core/Util.lua) -- removed here so luacheck flags any
  -- reintroduced call as an undefined global, the same contract coin_text_spec.lua's grep pins.
  "GetCVar", "GetRealmName", "GetLocale", "time",
  "C_Item", "C_AddOns", "GetAddOnMetadata", "Item",
  "Enum", "TooltipDataProcessor", "print", "ChatFontNormal",
  "C_AuctionHouse", "C_Timer", "PlaySound", "ReloadUI", "SOUNDKIT", "ITEM_QUALITY_COLORS",
  "CreateFromMixins", "CreateColor", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "UISpecialFrames",
  "hooksecurefunc",
  -- Sniper v3 §3 AutoScan wiring: the machine's own clock domain, and the native AH frame
  -- whose SearchBar/SetDisplayMode are hooked for player-search detection.
  "GetTime", "AuctionHouseFrame",
  -- GC.Util.CursorBusy (Core/Util.lua): the cursor carries an item, or a spell waits for an item
  -- target, so a container call (a sale, a bank move) would do something else.
  "GetCursorInfo", "SpellIsTargeting",
  -- HOT-deal alert for alt-tabbed players (pingNewHotDeals): flashes the OS taskbar/dock icon.
  "FlashClientIcon",
  -- Blizzard's tab helpers. UI/AuctionHouseTab.lua calls TabResize/SelectTab on
  -- SetNumTabs registration was re-examined against Blizzard's own source and approved for
  -- the embedded AH tab (see UI/AuctionHouseTab.lua's header): numTabs/selectedTab feed
  -- insecure UI code only, and the pattern is what Auctionator ships at scale.
  "PanelTemplates_TabResize", "PanelTemplates_SelectTab", "PanelTemplates_DeselectTab",
  "PanelTemplates_SetNumTabs", "PanelTemplates_UpdateTabs",
  "C_Container", "ItemLocation",
  -- The Warband Bank: whether it can be used and its tabs (UI/BankRoute.lua, retail only).
  "C_Bank",
  -- The banks have no container to walk until they are opened, so the BUY tab asks the
  -- client how many of an item the character owns in total (UI/BuyFrame.lua's itemCount).
  -- Modern clients carry it as C_Item.GetItemCount, older ones as this bare global.
  "GetItemCount",
  -- Reagent quality (Dragonflight+). The client is the authority on an item's
  -- tier; the goldcap.gg import is not -- see UI/Theme.lua's QualityMarkup.
  "C_TradeSkillUI", "C_TooltipInfo", "C_Texture",
  -- Combat lockdown: SetPropagateKeyboardInput is protected in combat, so the BUY tab's own
  -- keyboard handler has to ask before it touches it (UI/BuyFrame.lua).
  "InCombatLockdown",
  -- The cheap hour is measured in UTC and shown in realm time (UI/BuyFrame.lua): the client's
  -- calendar clock is realm time, `date("!*t", GetServerTime())` the same instant in UTC.
  "C_DateAndTime", "GetServerTime", "date", "FormatShortDate",
  -- P2 ledger: player identity, gold, and the mailbox invoice API.
  "UnitName", "UnitCastingInfo", "GetMoney",
  "GetInboxNumItems", "GetInboxHeaderInfo", "GetInboxInvoiceInfo", "GetInboxItem", "HasInboxItem",
  "AUCTION_EXPIRED_MAIL_SUBJECT", "AUCTION_REMOVED_MAIL_SUBJECT", "AUCTION_OUTBID_MAIL_SUBJECT",
  -- The Collect button (UI/MailCollect.lua): the take calls, the inbox refresh, the mailbox
  -- frame it sits beside, C_Mail, and the client's own two refusal messages.
  "TakeInboxMoney", "TakeInboxItem", "CheckInbox", "MailFrame", "C_Mail", "ERR_INV_FULL",
  "ERR_ITEM_MAX_COUNT",
  -- The tooltip's counts: grouped in thousands with the player's locale's separator.
  "BreakUpLargeNumbers",
  -- WoW: Forever scan passport (Core/ForeverScan.lua's realDriver): the faction the fold is
  -- keyed by, alongside region and realm.
  "UnitFactionGroup",
  -- The account's characters (Core/Alts.lua): who is logged in, read at login and a level up.
  "GetNormalizedRealmName", "UnitClass", "UnitLevel",
  -- A purchase click's plan runs fenced off from the call it answers (Core/PurchaseCall.lua),
  -- and /gc taint reports whether that click stayed secure.
  "securecallfunction", "issecure",
  -- Crafting in the profession window (retail): Blizzard's callback registry the profession window
  -- announces a selected recipe and a changed allocation through, the window itself, and a
  -- currency reagent's name.
  "EventRegistry", "ProfessionsFrame", "C_CurrencyInfo",
  -- Send to alts (UI/MailAltsFrame.lua): the Send Mail calls and frames, the cursor it empties,
  -- the connected realms the name box completes, and a character's class icon and colour.
  "ClickSendMailItemButton", "HasSendMailItem", "SetSendMailCOD", "SetSendMailMoney", "SendMail",
  "ClearCursor", "SendMailFrame", "SendMailNameEditBox", "MailFrameTab_OnClick",
  "GetAutoCompleteRealms", "C_AutoComplete", "GetClassAtlas", "GetClassColor",
  -- What each character holds (Core/HoldingsRecord.lua): the guild bank's tabs and their items, the
  -- character's guild, and the attachments of a mail being sent with their links (both games, probe
  -- 07.12).
  "GetGuildInfo", "GetNumGuildBankTabs", "GetGuildBankTabInfo", "QueryGuildBankTab", "GetGuildBankItemInfo",
  "GetGuildBankItemLink", "GetSendMailItem", "GetSendMailItemLink", "ATTACHMENTS_MAX_SEND",
  -- GoldCap's page in the game's Options window (UI/OptionsPage.lua): the Settings API it registers
  -- with. GetBindingKey and GetBindingText, for the keys it shows, are declared above.
  "Settings",
}
