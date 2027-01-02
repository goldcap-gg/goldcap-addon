local _, GC = ...

-- Traditional Chinese (Taiwan). Deliberately NOT a copy of zhCN: the site has no zhTW
-- counterpart (apps/web/messages/zh.json is Simplified), and the vocabulary differs beyond the
-- script -- 拍賣場 rather than 拍卖行, 道具 rather than 物品.
-- On this locale the kit draws in one of Blizzard's own faces for the script, taken from the
-- client's data rather than from the client's active font (Theme.RefreshFonts / CJK_FACES):
-- the bundled monospace face has no CJK coverage at all.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.zhTW = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · 需要 %d · 已有 %d · 購買 %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d 件，每件 %s（共 %s，手續費 %s）%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion 會自動更新：/goldcap companion。",
  [" · %d keys"] = " · %d 個物品鍵",
  [" · below cost"] = " · 低於成本",
  [" · identity unresolved"] = " · 歸屬未確定",
  [" · stale %ds"] = " · 已過 %d 秒",
  [". Check again"] = "。請重新檢查",
  ["%s · commands (/goldcap works too):"] =
    "%s · 指令（也可以用 /goldcap）：",
  ["open or close the GoldCap window"] =
    "開啟或關閉 GoldCap 視窗",
  ["scan the auction house now"] =
    "立即掃描拍賣場",
  ["find gear upgrades on the auction house"] =
    "在拍賣場尋找裝備提升",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "用於裝備提升的屬性權重，例如 /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "背包物品賣給商人和在拍賣場各值多少",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "存坐騎的金幣：設定價格，例如 /gc mount 100g，或 clear、share",
  ["count what you loot: on, off or clear"] =
    "統計掉落：on、off 或 clear",
  ["disenchant your gear one press at a time"] =
    "一鍵一件地分解裝備",
  ["what to put in and take out of the Warband Bank"] =
    "該放進和取出戰隊銀行的物品",
  ["your recent auction house sales"] =
    "你最近在拍賣場的售出紀錄",
  ["sales and buys over the last 24 hours"] =
    "最近 24 小時的售出和購買",
  ["keep prices fresh with GoldCap Companion"] =
    "用 GoldCap Companion 保持價格最新",
  ["paste prices copied from goldcap.gg"] =
    "貼上從 goldcap.gg 複製的價格",
  ["which prices GoldCap has and how old they are"] =
    "GoldCap 有哪些價格，以及它們有多舊",
  ["what GoldCap does, and how fresh your prices are"] =
    "GoldCap 能做什麼，以及你的價格有多新",
  ["show or hide the GoldCap button by the minimap"] =
    "顯示或隱藏小地圖旁的 GoldCap 按鈕",
  ["move the window back to the middle of the screen"] =
    "把視窗移回螢幕中央",
  ["%d (whole lot)"] = "%d（整批）",
  ["%d ahead of you"] = "你前面有 %d 件",
  ["%d at %s"] = "%d 個 %s",
  ["%d caps · %s"] = "%d 個價格上限 · %s",
  ["%d days"] = "%d 天",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "上次掃描的 %d 筆交易。按掃描更新",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d 筆因難以轉售或低於單次購買最低利潤而濾除",
  ["%d held back"] = "%d 筆保留",
  ["%d hidden: the live check refused them"] = "已隱藏 %d 項：即時核對已拒絕",
  ["%d hits"] = "%d 筆命中",
  ["%d lines"] = "%d 行",
  ["%d lots, %s asked"] = "%d 批，要價 %s",
  ["%d of %d"] = "%d/%d",
  ["%d of %d at or under your cap"] = "%d/%d 個不高於你的上限",
  ["%d of %d done"] = "已完成 %d/%d",
  ["%d prices in one request · books still loading"] = "一次請求取得 %d 個價格 · 掛單簿仍在載入",
  ["%d refused by live checks. Press %s above to review them"] =
    "即時檢查拒絕了 %d 筆。按上方的%s查看",
  ["%d units"] = "%d 件",
  ["1 unit"] = "1 件",
  ["%d units · %d prices"] = "%d 件 · %d 個價位",
  ["%d · %d/%d covered"] = "%d · %d/%d 已涵蓋",
  ["%d/%d covered"] = "%d/%d 已涵蓋",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · 每個 %s · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s 每件    合計 %s -> %s",
  ["%s ahead"] = "前面有 %s",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s 需要一個數字，例如 /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s 件 · %d 個價位",
  ["%s · %s under market"] = "%s · 比市場價低 %s",
  ["%s · at market price"] = "%s · 與市場價持平",
  ["%s: %d unit%s without a cost"] = "%s：%d 件%s沒有成本",
  ["%s+ ahead"] = "前面有 %s+",
  ["%s+, %d prices read"] = "%s+，已讀 %d 個價位",
  ["..."] = "...",
  ["1 lot, %s asked"] = "1 批，要價 %s",
  ["24h trend"] = "24小時走勢",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "破折號表示還不知道每一件的成本。它絕不會拿市場價去猜。",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "這是線索而非承諾：以匯入市價的 95% 轉售，數量以檢查本身會核可的為準。",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "若多筆購買被合併成一行，會一併全部刪除。",
  ["AH answered empty %ds ago"] = "%d 秒前拍賣場回應為空",
  ["AH value"] = "拍賣場估價",
  ["AH, cheapest version"] = "拍賣場，最便宜版本",
  ["AUTO"] = "自動",
  ["AUTO · SCANNING"] = "自動 · 掃描中",
  ["AUTO · FULL SCAN"] = "自動 · 完整掃描",
  ["AVOID"] = "避開",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "24 小時漲幅超過這個數值時，市場價會被視為暴漲並被壓低。",
  ["Above your price: quoted %s, your price %s"] = "高於你的價格：報價 %s，你的價格 %s",
  ["Alert target"] = "提醒目標價",
  ["Alerts"] = "提醒",
  ["All"] = "全部",
  ["Archive this run"] = "封存此清單",
  ["Archived"] = "已封存",
  ["Asks for a second click to confirm."] = "需要再點一次確認。",
  ["At a vendor"] = "商人出售",
  ["At your pace you reach it at level %d."] = "照你的速度，你會在 %d 級存夠。",
  ["At your pace you will be %s short at level 40."] = "照你的速度，到 40 級時還差 %s。",
  ["At your price"] = "達到你的價格",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "拍賣場沒有回應。GoldCap 會自動再次詢問。",
  ["Auction House is not open"] = "拍賣場未開啟",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "自動：持續執行完整掃描，你購買時會立即讓出，自行在拍賣場搜尋，或查看信箱。點擊可切換。",
  ["Avoid"] = "避開",
  ["BUY %d"] = "購買 %d",
  ["BUY (unverified)"] = "買入（未驗證）",
  ["Background check"] = "背景檢查",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "暴雪尚未公布騎術費用。輸入 /gc mount 加上你預計的費用。",
  ["Blizzard's price: %s"] = "暴雪報價：%s",
  ["Blizzard's price: %s · %d s left"] = "暴雪報價：%s · 剩 %d 秒",
  ["Bought"] = "已購買",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "保本價是扣掉拍賣場抽成後仍能收回成本的最低價。低於它就是虧錢。",
  ["Bundled %s data"] = "內建 %s 資料",
  ["Bundled data"] = "內建資料",
  ["Buy"] = "購買",
  ["Buy it whole instead"] = "改為整件購買",
  ["Buy less"] = "少買一些",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "購買：%s · %d 行 · 待購 %d · 商人 %d · 已花 %s · 剩餘 ~%s",
  ["Buy: no run selected."] = "購買：未選擇清單。",
  ["CANCEL %d"] = "取消 %d",
  ["CANCEL LOT?"] = "取消這批？",
  ["CANCELLING…"] = "取消中…",
  ["CONFIRM"] = "確認",
  ["COST"] = "成本",
  ["Can't price this"] = "無法給出價格",
  ["Cancel"] = "取消",
  ["Cancel lot"] = "取消這批",
  ["Cancel lot?"] = "取消這批？",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "取消這批並損失押金。再按一次確認",
  ["Cancel timed out"] = "取消逾時",
  ["Cancelling lot…"] = "正在取消…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "取消這筆在售拍賣。它不會自動重新上架。手續費不退，物品透過信件寄回；到了之後在這一行裡重新上架。",
  ["Cannot post this position"] = "無法上架這個項目",
  ["Cannot remove this entry"] = "無法刪除這筆紀錄",
  ["Cannot repost this lot"] = "無法重新上架這批",
  ["Cap for %s"] = "%s 的上限",
  ["Cap: %d%%"] = "上限：%d%%",
  ["Capped by how fast this actually sells, not by your wallet."] = "上限來自它實際的成交速度，而不是你的錢袋。",
  ["Change the cap…"] = "修改上限…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "還有更便宜的掛單，但按這個物品的速度，幾小時內就會被吃光。",
  ["Check"] = "檢查",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "檢查會在金幣動用前依即時掛單重新計算；若市場在你上次匯入後變動，結果可能更低，甚至直接拒絕。",
  ["Checked against the live order book a moment ago."] = "剛剛與即時掛單簿核對過。",
  ["Checked: %d of the top %d on screen"] = "已檢查：%d 筆（畫面前 %d 筆中）",
  ["Checking prices…"] = "正在檢查價格…",
  ["Checking prices: waiting for the Auction House…"] = "正在檢查價格：等待拍賣場…",
  ["Checking this item's price…"] = "正在檢查這個道具的價格…",
  ["Checking..."] = "正在核對...",
  ["Clear to buy"] = "可以買入",
  ["Click Confirm to post"] = "按確認上架",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "再點一次將取消這筆在售拍賣。它不會自動重新上架：手續費不退，物品透過信件寄回而不是直接進包。",
  ["Clicking again deletes this hand-entered cost for good."] = "再點一次將永久刪除這筆手動填寫的成本。",
  ["Close"] = "關閉",
  ["Companion keeps prices fresh: /goldcap companion"] = "Companion 會自動更新價格：/goldcap companion",
  ["Companion sync rejected:"] = "Companion 同步遭拒：",
  ["Confirm"] = "確認",
  ["Confirm the cancel"] = "確認取消",
  ["Confirm the removal"] = "確認刪除",
  ["Copy vendor list"] = "複製商人清單",
  ["Cost per unit"] = "每件成本",
  ["Cost unknown for %d of %d"] = "成本未知：%d 筆 / 共 %d 筆",
  ["Costs more than your per-buy wallet limit allows."] = "花費超過你設定的單次購買上限。",
  ["Could not read that amount. Type it like 12g 50s."] = "無法辨識這個金額。請這樣輸入：12g 50s。",
  ["Don't skip"] = "不再略過",
  ["Everything here is bought"] = "這裡的都買齊了",
  ["From goldcap.gg: manage it there"] = "來自 goldcap.gg：請在那裡管理",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap 現在會統計你拾取時掉落的物品，用於 goldcap.gg 的掉落率。它會保存生物、物體和地點的名稱，絕不保存玩家的名字。該功能發布後由 Companion 分享。輸入 /gc loot off 可停止。",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "配對 Companion 後，你的刷金記錄會傳送到 goldcap.gg。在「去哪裡刷 > 我的刷金」中可以看到這些記錄和每個地點的每小時金幣，它們也會計入所有人看到的每個地點的每小時金幣。傳送的內容：時間、區域和地城、你在地圖上拾取的位置、戰利品、等級、職業、採礦和草藥學技能以及隊伍人數，絕不包含你的角色名稱。已保存的記錄也會傳送。",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "配對 Companion 後，你的刷金記錄會顯示在 goldcap.gg 的「去哪裡刷 > 我的刷金」中，並附上每個地點的每小時金幣。它們也會計入所有人看到的每個地點的每小時金幣，絕不包含你的角色名稱。",
  ["Turn it off in %s."] =
    "可在 %s 中關閉。",
  ["Share farm sessions"] =
    "分享刷金記錄",
  ["Sharing off"] =
    "分享已關閉",
  ["Farm sessions are no longer shared."] =
    "刷金記錄不再分享。",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "背包中在拍賣場比賣給商人更值錢的物品：%d 件（多 %s）。",
  ["Items still loading: %d. Open this again in a moment."] = "仍在載入的物品：%d 件。請稍後再打開。",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "掉落統計已關閉。輸入 /gc loot clear 可刪除已記錄的內容。",
  ["Loot counting is on."] = "掉落統計已開啟。",
  ["Loot record cleared."] = "掉落記錄已清除。",
  ["Market"] = "市場價",
  ["Mount cost cleared."] = "坐騎費用已清除。",
  ["Mount cost set to %s."] = "坐騎費用已設為 %s。",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "還沒有包含裝備的掃描。打開拍賣場，讓 GoldCap 掃描。",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "你的職業還沒有屬性權重。這樣設定：/gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] = "在你的等級，拍賣場上沒有比你身上更好的裝備。",
  ["Nothing on this list matches."] = "此清單中沒有符合的項目。",
  ["Over cap"] = "超出上限",
  ["PRICE EACH"] = "單價",
  ["Play a little longer for an estimate of your pace."] = "再玩一會兒，才能估算你的速度。",
  ["RAISE CAP TO %s"] = "上限提高到 %s",
  ["SET CAP TO %s"] = "上限設為 %s",
  ["ROAD TO 40"] = "40級之路",
  ["Raise cap to %s"] = "將上限提高到 %s",
  ["Restore %s"] = "還原 %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] = "用 GoldCap 邁向 40 級：我的坐騎 %s / %s（%d%%）。",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "40級之路：%s / %s（金幣 %s，背包 %s）。",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "40級之路：你有 %s（金幣 %s，背包 %s）。",
  ["Runs"] = "清單",
  ["Set cap"] = "設定上限",
  ["Skip"] = "略過",
  ["Skip for now"] = "暫時略過",
  ["Skipped"] = "已略過",
  ["Split into reagents (craft %d×)"] = "拆成材料（製作 %d×）",
  ["Stat weights: %s"] = "屬性權重：%s",
  ["The rest is skipped for now"] = "其餘暫時略過",
  ["This client does not report item stats, so GoldCap cannot compare gear."] = "此用戶端不提供物品屬性，GoldCap 無法比較裝備。",
  ["This lot holds more units than your Max units per buy."] =
    "此拍賣的數量超過了你的「單次購買最大數量」。",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "找不到佇列中下一批要取消的物品。請再試一次",
  ["DISC"] = "折扣",
  ["DONE"] = "完成",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "只刪除你在「填寫成本」裡手動輸入的值，絕不會刪掉 GoldCap 自己捕獲或與信件匹配上的買入紀錄。",
  ["Discount"] = "折扣",
  ["Discount vs market value from your GoldCap import"] = "相對於你匯入的 GoldCap 市場價的折扣",
  ["Duration"] = "時長",
  ["Enlarge the window to see details"] = "放大視窗以顯示細節",
  ["Enter a whole quantity"] = "請輸入整數數量",
  ["Enter an exact positive cost"] = "請輸入精確的正數成本",
  ["Entry price (avg fill)"] = "進場價（平均成交）",
  ["Entry total"] = "進場總額",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "其他條件都符合。這個角色金幣再多一些，就可以買入。",
  ["FIFO allocations"] = "先進先出分配",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "正在取得這個道具的最新價格。稍後再按上架",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "正在取得這批的最新價格。稍後再按「取消這批」",
  ["Finish the pending post first"] = "請先完成進行中的上架",
  ["Finish the pending post or repost first"] = "請先完成進行中的上架或重新上架",
  ["Full pass over them: %.1fs"] = "完整巡過一輪：%.1f 秒",
  ["Full pass over them: measuring..."] = "完整巡過一輪：測量中...",
  ["Gold tied up"] = "占用金幣",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] = "GoldCap 無法確定這是背包中的哪一疊",
  ["GoldCap data age"] = "GoldCap 資料時效",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap 會重新檢查前 %d 列與即時拍賣場核對，週期約 %d 秒。被拒絕的列會隱藏。購買永遠是你自己按下的動作。",
  ["GoldCap value"] = "GoldCap 估價",
  ["GoldCap: Import realm prices"] = "GoldCap：匯入伺服器價格",
  ["GoldCap's"] = "GoldCap 的",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "GoldCap 對這件物品的建議，以及它會用的價格。",
  ["Gone"] = "已消失",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "灰色表示報價已過期；上架與 Repost 會在動作前先更新。",
  ["HIDDEN 0"] = "隱藏 0",
  ["HOLDING %d"] = "持有 %d",
  ["Held back from cancelling"] = "已從取消中保留",
  ["Held back from the queue"] = "已從佇列中保留",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "你的出場價下方的賣牆，按正常銷量能撐多少小時，超過這個時長交易就會被拒絕。",
  ["ITEM"] = "道具",
  ["If it clears"] = "若能賣出",
  ["Import"] = "匯入",
  ["Import failed:"] = "匯入失敗：",
  ["Import from goldcap.gg to arm the sniper"] = "從 goldcap.gg 匯入資料以啟用狙擊",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "安裝免費的 GoldCap Companion 讓價格自動更新（/goldcap companion），",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "這是你要打敗才能快速賣出的價格，而不是道具的價值。一個急著出手的賣家可能開得遠低於價值，GoldCap 不會跟著往下追：實際上架價請看 WHAT TO DO。",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "它不會拿市場價當成本，所以在你填寫之前利潤始終顯示為未知。",
  ["Item"] = "道具",
  ["Item %d"] = "道具 %d",
  ["Item level %d, below the %d your price is for"] = "物品等級 %d，低於你的價格所要求的 %d",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "道具：裝備、寵物和配方依你匯入的區域參考價定價。售出速度從未被測量，因此它們永遠無法判定為安全。是否購買由你決定，GoldCap 只在此面板開啟時才會檢查它們。",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "倒賣：裝備、寵物和配方依你匯入的區域參考價定價。售出速度從未被測量，因此它們永遠無法判定為安全。是否購買由你決定，GoldCap 只在此面板開啟時才會檢查它們。",
  ["LISTED"] = "已上架",
  ["Language"] = "語言",
  ["Language changed. Type /reload to apply it everywhere."] =
    "語言已變更。輸入 /reload 讓它套用到所有地方。",
  ["Skin"] = "外觀",
  ["Reload now"] = "立即重新載入",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "無法套用所選外觀，本次工作階段使用 GoldCap 外觀",
  ["Last post may still go up. Wait a minute"] = "上次上架可能仍會成功。請等一分鐘",
  ["Level 40 reached: %s to go."] = "已達到 40 級：還差 %s。",
  ["Last result: %ds ago"] = "上次結果：%d 秒前",
  ["Last result: none yet this visit"] = "上次結果：這次還沒有",
  ["Listed"] = "在售數量",
  ["Listed, all versions"] = "在售數量，所有版本",
  ["Listed at %s, far below market. Repost."] = "以 %s 上架，遠低於市價。請重新上架。",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "掛單價不高於你在 goldcap.gg 設定的價格。能否轉手賣出，要你自己判斷。",
  ["Listings"] = "上架數",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "按這一行的價格上架此物品：商品上架包裡的全部數量，普通物品上架一組，或按「數量」裡填寫的數目。",
  ["Live ask"] = "即時要價",
  ["Lot cancelled; wait for it to return to bags"] = "已取消；請等它回到背包",
  ["MARKET"] = "市價",
  ["MARKET / UNIT"] = "市價 / 件",
  ["MATCH"] = "持平",
  ["Market per unit"] = "每件市價",
  ["Market reference"] = "市價參考",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "在 %s，扣除拍賣場手續費後整次購買的利潤低於此金額就跳過。像 20c、5s 或 1g 這樣輸入。0 表示不設最低。",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "在 %s，扣除拍賣場手續費後單件利潤低於此金額就跳過該物品。像 45s、1g 或 1g 50s 這樣輸入。0 表示不設最低。",
  ["%d found under your %s minimum profit."] = "有 %d 項低於你的最低利潤 %s。",
  ["Lower it in Settings to see them."] = "在設定中調低它即可看到。",
  ["%d hidden: under your %s minimum profit"] = "已隱藏 %d 項：低於你的最低利潤 %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "請帶單位輸入：50c、5s 或 1g",
  ["To buy"] = "待購買",
  ["To craft"] = "待製作",
  ["Total: %s"] = "合計：%s",
  ["Unknown stat %s. Use one of: %s"] = "未知屬性 %s。請使用以下之一：%s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "拍賣場上的裝備升級：%d 件。輸入 /gc upgrades 查看。",
  ["Use the default cap"] = "使用預設上限",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "在 5% 及以上時，低於商人價格的線索最多可用錢包的一半，低於市價的最多四分之一；此比例更大時以此比例為準。",
  ["Missing cost"] = "缺少成本",
  ["NO LIVE PRICE YET"] = "尚無即時價格",
  ["YOUR LISTS"] = "你的清單",
  ["NOTHING TO CANCEL"] = "沒有可取消的",
  ["Needs a live price check before it can be bought."] = "需要先做一次即時價格檢查才能購買。",
  ["Needs gold"] = "需要金幣",
  ["Never spend more than this share of your gold on one purchase."] = "單次購買花費的金幣，永遠不超過你金幣總量的這個比例。",
  ["No answer yet, listening for a minute"] = "拍賣場尚未回應，再等待一分鐘",
  ["No deals passed the safety checks right now."] = "目前沒有交易通過安全檢查。",
  ["No deals to show, and no realm prices yet."] = "沒有交易可顯示，也還沒有伺服器價格。",
  ["No deals yet."] = "目前沒有交易。",
  ["No exact auction key"] = "沒有精確的拍賣鍵值",
  ["No exact bag stack"] = "沒有精確的背包堆疊",
  ["No exact bag variant"] = "沒有精確的背包變體",
  ["No live listings came back for this item."] = "沒有返回該物品的任何即時掛單。",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "該物品暫無區域參考價。等 goldcap.gg 發布後再匯入一次。",
  ["No safe resale price could be worked out."] = "算不出一個安全的轉售價。",
  ["No sales data for this item."] = "該物品沒有成交資料。",
  ["Not enough gold on this character to buy what GoldCap finds"] = "此角色金幣不足，買不起 GoldCap 找到的交易",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "金幣不足，買不起這些交易。背包物品在拍賣場可賣 %s，請在 SELL 上架。",
  ["Not enough units on the Auction House to fill that quantity."] = "拍賣場上的數量不足以湊齊這個量。",
  ["The deposit outweighs the gain and is lost if unsold"] = "押金高於收益，未售出則押金不退",
  ["Nothing is being held back."] = "沒有任何項目被保留。",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "買完之後沒有可對手的掛單，也就沒有出貨價。",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "沒有掛單達到參考價格所對應的物品等級。",
  ["Nothing listed on the AH right now"] = "目前拍賣場上沒有上架",
  ["Nothing to sell"] = "沒有可賣的物品",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "背包裡沒有可上架的物品。到 Deals 頁購買，或者收取郵件：所有可出售的物品都會帶著現成的價格顯示在這裡。",
  ["No auctions up"] = "沒有在售的拍賣",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "這個角色沒有在售的拍賣。你上架的物品會顯示在這裡，並告訴你哪些該取消、哪些該保留。",
  ["No match"] = "沒有符合項目",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "此頁沒有符合該搜尋的內容。清空搜尋框即可查看全部。",
  ["Still pricing"] = "正在查價",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "拍賣場仍在回應。物品會隨著價格到達陸續顯示在這裡。",
  ["Every cost is known"] = "成本皆已知",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "背包裡的每件物品都已記錄你支付的價格。關閉 NO COST 即可查看全部。",
  ["Nothing queued to cancel"] = "取消佇列是空的",
  ["Nothing queued to post"] = "上架佇列是空的",
  ["Nothing to remove"] = "沒有可刪除的",
  ["ON THE AUCTION HOUSE"] = "拍賣場上的",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "以分頁瀏覽查詢對整個拍賣場做一次掃描。約需 繁忙伺服器約 15-60 秒。沒有冷卻：隨時可再掃描。",
  ["Open the Auction House first."] = "請先開啟拍賣場。",
  ["Open the Auction House to begin scanning."] = "開啟拍賣場以開始掃描。",
  ["Open the deals board. /gc for commands."] = "開啟交易面板。指令請用 /gc。",
  ["POSTING…"] = "上架中…",
  ["PRICE"] = "價格",
  ["PRICE ROSE %.1fx"] = "價格上漲 %.1f 倍",
  ["PRICED TOO LOW %d"] = "定價過低 %d",
  ["PRICING…"] = "定價中…",
  ["PROFIT"] = "利潤",
  ["PROFIT / UNIT"] = "利潤 / 件",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "配對或更新 GoldCap Companion 以查看 goldcap.gg 的利潤",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "貼上你在 goldcap.gg 取得的伺服器字串，然後按 Import。",
  ["Per-unit price of this auction"] = "該拍賣的每件價格",
  ["Coins"] =
    "金幣",
  ["Whisper"] =
    "密語",
  ["Map ping"] =
    "地圖信號",
  ["Ready check"] =
    "準備確認",
  ["Position scope changed"] = "項目範圍已變更",
  ["Post"] = "上架",
  ["Post above the cheapest"] = "高於最低價上架",
  ["Post confirmation expired"] = "上架確認已逾期",
  ["SELL: post next"] = "SELL：上架下一個",
  ["SELL: next item"] = "SELL：下一個物品",
  ["SELL: previous item"] = "SELL：上一個物品",
  ["SELL: skip item"] = "SELL：跳過此物品",
  ["Posted"] = "已上架",
  ["Posting failed"] = "上架失敗",
  ["Posting unavailable"] = "目前無法上架",
  ["Posting…"] = "上架中…",
  ["Press Full Scan to find deals."] = "按掃描尋找交易。",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "按掃描對整個拍賣場掃描一次，或按自動持續掃描。",
  ["Previous removal selection cleared"] = "已清除先前的刪除選擇",
  ["Previous repost selection cleared"] = "已清除先前的重新上架選擇",
  ["Price"] = "價格",
  ["Priced from bundled sample data, not from your realm."] = "價格來自隨附的範例資料，而不是你所在的伺服器。",
  ["Prices up to date"] = "價格已是最新",
  ["Prices up to date · %d did not answer"] = "價格已是最新 · %d 筆沒有回應",
  ["Pricing %d/%d…"] = "查價 %d/%d…",
  ["Pricing paused while you use the Auction House"] = "你在使用拍賣場，查價已暫停",
  ["Pricing…"] = "查價中…",
  ["Profit"] = "利潤",
  ["Profit per unit"] = "每件利潤",
  ["No profit figure for this sale."] = "此筆銷售沒有利潤資料。",
  ["Purchases are turned off in this build."] = "該版本中已關閉購買功能。",
  ["Press Buy again to buy this quantity"] = "再次點擊購買以購買此數量",
  ["QTY"] = "數量",
  ["Quantity exceeds missing units"] = "數量超過缺少的件數",
  ["Quantity is capped by how fast this item actually sells."] = "數量受限於該物品實際的出貨速度。",
  ["REFRESH"] = "重新整理",
  ["Reason"] = "原因",
  ["Refresh"] = "重新整理",
  ["Refresh waiting for prior result"] = "重新整理正在等待前一個結果",
  ["Refreshing listings…"] = "正在更新上架清單…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "過去 24 小時內價格跌幅超過這個數值就拒絕購買：它可能還會繼續下跌。",
  ["Refused so far: %d"] = "目前已拒絕：%d 筆",
  ["Removal confirmation expired"] = "刪除確認已逾期",
  ["Remove"] = "刪除",
  ["Remove this cost"] = "刪除該成本",
  ["Remove?"] = "要刪除嗎？",
  ["Removed"] = "已刪除",
  ["Removed %d entries"] = "已刪除 %d 筆記錄",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "刪除這一組中所有手動輸入的購買。再按一次確認",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "刪除這筆手動輸入的購買。再按一次確認",
  ["Repost confirmation expired"] = "重新上架確認已逾期",
  ["SAFE +%s"] = "安全 +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] = "安全 = 即時檢查已核准這筆買入，利潤如所示",
  ["SCAN"] = "掃描",
  ["SCANNING…"] = "掃描中…",
  ["Sales are costed from your oldest units first"] = "販售成本自最舊的存貨先扣",
  ["Search"] = "搜尋",
  ["Sales evidence"] = "銷售可信度",
  ["Sell it on the AH"] = "在拍賣場出售",
  ["Sell it on the AH (deposit not counted)"] = "在拍賣場出售（未計手續費）",
  ["Sell it to a vendor"] = "賣給商人",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "現在就賣：價格不低於近期成交價",
  ["The price is %d%% below recent sales"] = "價格比近期成交價低 %d%%",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "升級：%s（對比你的%s）",
  ["Upgrade: %s, nothing worn there"] = "升級：%s，該部位未裝備物品",
  ["%s DPS"] = "每秒傷害 %s",
  ["%s (%s)"] = "%s（%s）",
  ["Speed %s to %s"] = "速度從 %s 變為 %s",
  ["You can wear it in %d levels"] = "%d 級後可裝備",
  ["You can wear it next level"] = "下一級可裝備",
  ["Not an upgrade for your %s: nothing here you use"] = "對你的%s不是升級：沒有你用得上的屬性",
  ["Sell-through"] = "售罄率",
  ["Sellers"] = "賣家",
  ["Sells too rarely: you would be holding it for a long time."] = "成交太少：你會長期壓在手裡。",
  ["Set cost"] = "設定成本",
  ["Settings"] = "設定",
  ["Skip a buy unless it clears at least this much after the AH cut."] = "扣除拍賣場手續費後，若達不到這個金額就跳過這筆購買。",
  ["Skip a buy unless the profit is at least this share of what you pay."] = "若利潤達不到你支付金額的這個比例，就跳過這筆購買。",
  ["Snapshot value"] = "快照價值",
  ["Sold per day"] = "日銷量",
  ["Sold in the last 24h"] = "24小時銷量",
  ["Sold/day"] = "每日成交",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "用它排序決定先檢查什麼，而不是決定買什麼。",
  ["Source"] = "來源",
  ["Source age"] = "資料年齡",
  ["Game language"] = "遊戲語言",
  ["Status"] = "狀態",
  ["DEALS: next step"] = "DEALS：下一步",
  ["DEALS: next deal"] = "DEALS：下一個",
  ["DEALS: previous deal"] = "DEALS：上一個",
  ["DEALS: hide deal"] = "DEALS：隱藏此項",
  ["Buy with the mouse wheel"] = "用滑鼠滾輪購買",
  ["To post"] = "待上架",
  ["My lots"] = "我的拍賣",
  ["READY"] = "就緒",
  ["NO COST"] = "無成本",
  ["WHEEL"] = "滾輪",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "亮起：在此標籤頁任意位置轉動滑鼠滾輪，都會購買金框中的交易，閃電標記需已顯示半秒。未亮：滾輪捲動列表。每次開啟拍賣場時，按鈕都會恢復為未亮。",
  ["The wheel buys. Press the button to scroll again"] = "滾輪正在購買。再按一次按鈕恢復捲動",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "開啟後，DEALS 清單中的購買按鈕帶有閃電標記時會立即購買。滑鼠指標移到該列片刻後，標記就會出現。如果提前點擊，按鈕會顯示「...」，直到標記出現：再點一次即可購買。只有情況發生變化時才會開啟購買視窗。關閉時，購買按鈕總是開啟購買視窗。",
  ["Buying"] = "購買中",
  ["Post with the mouse wheel"] = "用滑鼠滾輪上架",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "亮起：在此標籤頁任意位置轉動滑鼠滾輪，都會上架金框中的物品，物品需已顯示半秒。將游標停在另一件物品上，滾輪就會上架那一件。會讓你虧錢的物品，或遊戲要求確認的物品，會被跳過。未亮：滾輪捲動列表。每次開啟拍賣場時，按鈕都會恢復為未亮。",
  ["The wheel posts. Press the button to scroll again"] = "滾輪正在上架。再按一次按鈕恢復捲動",
  ["Passed over %s: %s"] = "已跳過 %s：%s",
  ["the game asks you to confirm it"] = "遊戲要求你確認",
  ["Stress exit unit"] = "壓力出場單價",
  ["Stress profit"] = "壓力利潤",
  ["THE BOOK"] = "掛單簿",
  ["TREND"] = "走勢",
  ["Tell GoldCap what you actually paid for these units."] = "告訴 GoldCap 你實際為這些物品付了多少。",
  ["The Auction House would not quote a deposit, so the cost is unknown."] = "拍賣場沒有給出手續費，因此成本未知。",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Companion 正在同步，但這個插件讀不懂它寫入的內容：",
  ["The auction house did not answer. Try again"] = "拍賣場沒有回應。請再試一次",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "榜單是依匯入的快照分級的，即時掛單簿並不支持這個結論。",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "按鈕會先等待片刻才可按下，因此誤雙擊不會觸發。",
  ["The cancel did not go through: the lot is still listed"] = "取消未成功：這批仍在上架中",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "最便宜的掛單已不再明顯低於參考價格。",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "已有同一件物品以更低價格上架。再壓低價格出售，利潤太少，不值得冒險。",
  ["Waiting for a fresh look at this piece's market."] =
    "正在等待重新查看這件裝備的行情。",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "這是即時查詢拍賣場後，別人目前開出的最低價。你自己的上架已排除，所以這個數字不會自己追著自己往下掉。",
  ["The data for this item is malformed, so GoldCap refuses to guess."] = "該物品的資料有誤，GoldCap 拒絕靠猜。",
  ["The liquidity data is not reliable enough to act on."] = "流動性資料的可靠度不足以據此下手。",
  ["The market value is an estimate, not a measurement."] = "該市場價是估算，不是實測。",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "單次購買最多可買的數量。物品的銷售速度仍可能讓實際數量更少。",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "價格資料已超過三小時。同步 Companion 後執行 /reload。插件只在介面載入時讀取資料。",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "價格已核對。售出速度無處可測，這一筆要你自己判斷。",
  ["The price is falling; buying into it is how you get stuck."] = "價格正在下跌，此時接手正是被套的方式。",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "價格是最後一次取得的報價，最多兩分鐘前。若在確認前發生變化，會放棄本次上架，而不是按舊價發出。",
  ["The price moved: part of this quote may be above your price"] = "價格變了：這次報價可能有一部分高於你的價格",
  ["The price moved and the trade is no longer safe."] = "價格變動了，這筆交易不再安全。",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "扣掉 5% 手續費和上架費後，利潤達不到你設定的下限。",
  ["What this buy would make is under your minimum profit."] =
    "這筆購買帶來的利潤低於你設定的最低利潤。",
  ["There is no undo. Clicking asks for a second click to confirm."] = "無法復原。點擊後需再點一次確認。",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "這是伺服器物品，而 GoldCap 只校驗商品類價格。",
  ["Too few sellers to read a real price."] = "賣家太少，讀不出真實價格。",
  ["Too little of what is listed actually sells."] = "掛出來的貨裡真正賣掉的太少。",
  ["Too little price history to trust the value."] = "價格歷史太少，無法信任這個估值。",
  ["Total cost to buy this auction"] = "買下該拍賣的總花費",
  ["Type a price in gold, or clear the box to use GoldCap's"] = "按金幣輸入價格，或清空輸入框以使用 GoldCap 的價格",
  ["UNDERCUT"] = "壓一檔",
  ["UNDERCUT %d"] = "被壓價 %d",
  ["UNIT"] = "單價",
  ["Unit price"] = "單價",
  ["Unknown"] = "未知",
  ["Unknown item"] = "未知道具",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "顯示為未知說明成本側不完整。用「填寫成本」補上。",
  ["VERDICT"] = "判定",
  ["Verdict"] = "判定",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "等待拍賣場 %d",
  ["WATCH"] = "觀察",
  ["WATCH (computed SAFE)"] = "WATCH（計算結果為安全）",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "觀察 = 即時檢查拒絕了它。將滑鼠移到該列可看原因",
  ["WHAT TO DO"] = "該怎麼做",
  ["WHAT YOU PAID"] = "你的成本",
  ["Waiting for Auction House…"] = "等待拍賣場…",
  ["Waiting for a live price"] = "等待即時價格",
  ["Waiting for the Auction House…"] = "等待拍賣場…",
  ["Waiting for the purchase to finish…"] = "等待購買完成…",
  ["Watching closely: %d item%s"] = "密切關注：%d 個道具%s",
  ["Watching: pinned, but not a deal right now"] = "關注中：已釘選，但目前不算交易",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "按仍在手的買入紀錄平均，一件實際花了你多少。",
  ["What to do"] = "該做什麼",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "若按市場價賣出，一件能淨落多少：售價減去 5% 拍賣場抽成，再減去你的成本。",
  ["Won't buy"] = "不買",
  ["Worst case back"] = "最壞情況回款",
  ["YOUR LOTS"] = "你的上架",
  ["YOUR PRICE"] = "你的價格",
  ["You can pay for it now."] = "你現在就付得起。",
  ["You get"] = "到手",
  ["You paid"] = "你的成本",
  ["You pay"] = "你支付",
  ["You would get"] = "你會拿回",
  ["You would pay"] = "你會支付",
  ["Your call"] = "由你決定",
  ["Your cap"] = "你的上限",
  ["Your gold has not grown lately, so there is no pace to estimate."] = "你的金幣最近沒有增加，所以無法估算速度。",
  ["Your minimum"] = "你的最低要求",
  ["Your price"] = "你的價格",
  ["a purchase landed that GoldCap could not attribute"] = "到帳了一筆 GoldCap 無法歸屬的購買",
  ["a purchase landed that GoldCap could not price"] = "到帳了一筆 GoldCap 不知道價格的購買",
  ["a unit, at or under your price of %s"] = "單價，不高於你的價格 %s",
  ["a vendor sells it"] = "商人出售",
  ["a vendor sells it for %s each"] = "商人出售，每個 %s",
  ["a vendor sells it for %s each · the auction house asks %s"] = "商人出售，每個 %s · 拍賣場要價 %s",
  ["alert group · %d hits"] = "提醒群組 · %d 筆命中",
  ["already in your bags and bank"] = "背包和銀行裡已經有了",
  ["another purchase is in flight"] = "另一筆購買仍在進行中",
  ["at a vendor"] = "商人出售",
  ["at a vendor · %s each"] = "商人出售 · 每個 %s",
  ["bought"] = "已購買",
  ["buy %d of %d"] = "購買 %d/%d 個",
  ["buy %d of %d, have %d in bags and bank"] = "購買 %d/%d 個，背包和銀行裡有 %d 個",
  ["buying..."] = "購買中...",
  ["cap: alert target"] = "上限：提醒目標價",
  ["cheapest seen %s"] = "見過的最低價 %s",
  ["confirming..."] = "確認中...",
  ["craft"] = "製作",
  ["craft it for %s each"] = "製作成本每個 %s",
  ["craft it for %s each · %s here"] = "製作成本每個 %s · 這裡 %s",
  ["craft it yourself"] = "請自己製作",
  ["craft it · %s each"] = "製作 · 每個 %s",
  ["craft it: %s = %s each"] = "製作：%s = 每個 %s",
  ["deals %s · items %s · filtered %s"] = "交易 %s · 物品 %s · 已濾除 %s",
  ["done"] = "完成",
  ["from %s"] = "來自 %s",
  ["deals %s · items %s"] = "交易 %s · 物品 %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "伺服器截斷了完整掃描：僅按最低價找出的交易",
  ["in bags %d · in bank %d"] = "背包 %d · 銀行 %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "背包 %d · 銀行 %d · 信箱 %d",
  ["includes %d for crafting %s"] = "其中 %d 個用於製作 %s",
  ["no answer. Check your mail"] = "沒有回應。請查看信箱",
  ["nothing at or under your cap of %s"] = "沒有不高於你上限 %s 的",
  ["nothing on offer"] = "無人出售",
  ["on %s"] = "在 %s",
  ["over your cap"] = "超出上限",
  ["plan updated on goldcap.gg"] = "計畫已在 goldcap.gg 更新",
  ["price moved to %s"] = "價格變為 %s",
  ["purchase failed. Try again"] = "購買失敗。請重試",
  ["right-click to skip or change the cap"] = "右鍵可略過或修改上限",
  ["seen %s ago"] = "%s 前看到",
  ["skipped for now"] = "暫時略過",
  ["skipped for this session, it stays on the list"] = "本次登入已略過，仍留在清單中",
  ["still on the list: %d at a vendor · %d to craft"] = "清單中還有：商人出售 %d 個 · 待製作 %d 個",
  ["sure profit: a vendor pays %s each"] =
    "穩賺：商人每件收購 %s",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "按你掃描的拍賣場估價每件 %s 轉售，扣除 5%% 手續費和押金；速度未知",
  ["Checked against the live auction house a moment ago."] =
    "剛剛已對照即時拍賣場核對。",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "高於最低價，處於低價四分位內 · 前面有 %s 件",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "高於最低價，處於當日可達價內 · 前面有 %s 件",
  ["age %ss"] = "%s 秒前",
  ["another purchase took over: nothing was confirmed"] = "另一筆購買已接手：沒有確認任何購買",
  ["any figure here would be invented out of the very number being refused"] =
    "這裡的任何數字都只能憑那個被否決的數值編出來",
  ["at or under your price. Click Buy to purchase"] = "不高於你的價格。按購買",
  ["auto off"] = "自動已關閉",
  ["auto-synced %dh ago"] = "%d 小時前自動同步",
  ["auto-synced data for %s loaded (%s old)"] = "已載入 %s 的自動同步資料（已過 %s）",
  ["auto-synced data stale: /goldcap import"] = "自動同步的資料已過期：/goldcap import",
  ["auto: paused"] = "自動：已暫停",
  ["auto: browsing gear"] = "自動：裝備輪巡中",
  ["below the %s breakeven"] = "低於保本價 %s",
  ["below cost"] = "低於成本",
  ["below the %s you paid"] = "低於你付出的 %s",
  ["big buy"] = "大額購買",
  ["bought %d"] = "已購買 %d 件",
  ["bought %d x %s"] = "已購買 %d 件 · %s",
  ["bought %d after AH close"] = "拍賣場關閉後購買 %d 件",
  ["buying commodity..."] = "正在購買商品...",
  ["cheapest not yours %s"] = "非你的最低價 %s",
  ["checking live price..."] = "正在檢查即時價格...",
  ["checking live safety..."] = "正在即時檢查安全性...",
  ["clears in ~%dd"] = "約 %d 天售罄",
  ["clears in ~%dh"] = "約 %d 小時售罄",
  ["commodity purchase failed"] = "商品購買失敗",
  ["confirmed commodity purchase failed after AH close"] = "拍賣場關閉後已確認的商品購買失敗",
  ["confirming purchase..."] = "正在確認購買...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "成本資料不完整。設定成本才能取得重新上架建議",
  ["crafted %s"] = "製造 %s",
  ["due, will be asked next pass"] = "已到期，下一輪會查詢",
  ["fair"] = "普通",
  ["far below market"] = "遠低於市價",
  ["finish the pending buy first"] = "請先完成進行中的購買",
  ["first in line"] = "排在第一位",
  ["tied with %s"] = "與 %s 同價",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "花費 %s。按你 %d%% 的單次購買上限，這個角色需要持有 %s。",
  ["fresh"] = "最新",
  ["full scan already in progress"] = "完整掃描已在進行中",
  ["full scan interrupted. Confirm your purchase"] = "完整掃描被中斷。請確認你的購買",
  ["full scan stalled. Press Full Scan to retry"] = "完整掃描停住了。按掃描重試",
  ["full scan stalled, retrying shortly"] = "完整掃描停住了，稍後重試",
  ["full scan stopped. Press %s to run it again"] = "完整掃描已停止。按 %s 重新執行",
  ["gone / price changed"] = "已消失 / 價格已變",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "在 WoW: Forever 中，goldcap.gg 的價格透過 GoldCap Companion 取得，而不是貼上字串。",
  ["strong"] = "高",
  ["hold"] = "持有",
  ["identity unresolved (variant item, not priced by design)"] =
    "無法辨識（變體道具，設計上不計價）",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "如果買下全部 %d 件，再按現在掛著的價格賣回去",
  ["ilvl %d"] = "物品等級 %d",
  ["import %dh old"] = "匯入資料已過 %d 小時",
  ["import stale: /goldcap import or /goldcap companion"] =
    "匯入資料已過期：/goldcap import 或 /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "已匯入 %d 個道具 · %s（%s）。價格已生效。",
  ["in the mail"] = "在信箱",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "是這個市場能消化的量。再多就是壓在手裡的庫存",
  ["item %d"] = "道具 %d",
  ["%s: %s"] = "%s：%s",
  ["item level %d+"] = "物品等級 %d+",
  ["item variant unresolved"] = "物品變體未確定",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "最近 24 小時：%d 筆販售、總額 %s、手續費 %s、%d 筆購買、支出 %s",
  ["last live price %s ago"] = "最近即時價格，%s前",
  ["leave these alone"] = "這些不用動",
  ["level %d"] = "等級 %d",
  ["listing gone: already bought out or price changed"] = "上架已消失：已被買走或價格已變",
  ["listing gone: bought out or repriced"] = "該拍賣已消失：被買走或改價",
  ["live safety confirmed. Click Buy to purchase"] = "已即時確認安全。按購買",
  ["live verification required"] = "需要即時驗證",
  ["the cheapest is %s, your cap is %s"] = "最低價 %s，你的上限 %s",
  ["the run changed. Start again"] = "清單已變更。請重新開始",
  ["took too long. Try again"] = "耗時過長。請重試",
  ["usually cheapest around %s · %d%%"] = "通常在 %s 左右最便宜 · %d%%",
  ["vendor"] = "商人",
  ["vs %s at the auction house · right-click to buy it whole"] = "對比拍賣場 %s · 右鍵改為整件購買",
  ["vs %s at the auction house · right-click to split"] = "對比拍賣場 %s · 右鍵拆成材料",
  ["weak"] = "低",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "手動匯入。Companion 會自動更新：/goldcap companion",
  ["market %s"] = "市場 %s",
  ["needs %s"] = "需要 %s",
  ["needs a fresh price. Press REFRESH"] =
    "需要最新價格。請點擊重新整理",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "伺服器沒有回覆確認。購買仍可能已完成，請檢查信箱。關閉此視窗不會取消它。",
  ["no cost"] = "無成本",
  ["no cost for %d"] = "%d 件無成本",
  ["no live price yet"] = "還沒有即時價格",
  ["no live price"] = "無即時價格",
  ["no live quote yet, pricing…"] = "尚無即時報價，正在定價…",
  ["no market figure for caged pets"] = "籠中寵物沒有市場資料",
  ["no market figure for this item level"] = "此物品等級沒有市場資料",
  ["Makes %s"] = "製作：%s",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "還沒有價格：/goldcap companion 或 /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] = "沒有收到購買確認。按取消後重試",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "尚未記錄任何販售。在載入 GoldCap 的情況下打開信箱，系統會從帳單讀取",
  ["no stock in bags or listed, nothing to price for"] = "背包沒有存貨也未上架，沒有可查價的對象",
  ["none"] = "無",
  ["not enough gold: total %s, you have %s"] = "金幣不足：共需 %s，你有 %s",
  ["not enough gold for this quote. Cancel"] = "這個報價的金幣不足。取消",
  ["not enough gold on this character: you need %s"] = "此角色金幣不足：需要 %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "剩餘數量不足以買這麼多，正在重新檢查還剩多少...",
  ["not ready to cancel"] = "尚未可取消",
  ["not ready to post"] = "尚未可上架",
  ["nothing listed"] = "沒有上架",
  ["nothing listed: posts at your price"] = "沒有上架：按你的價格上架",
  ["of %d"] = "/ %d",
  ["off"] = "關",
  ["oldest units sell first"] = "最早的貨先賣出",
  ["on"] = "開",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "打開一次拍賣場，GoldCap 才能知道這些物品的出售方式",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "或用 /goldcap import 貼上 goldcap.gg 的字串。",
  ["paid sale unresolved"] = "已入帳的銷售未匹配",
  ["placing bid..."] = "正在出價...",
  ["previous commodity purchase settled. %s to re-check the price"] = "前一筆商品購買已結算。按 %s 重新檢查價格",
  ["price changed after you closed the buy window: nothing was bought"] =
    "關閉購買視窗後價格變了：沒有買到任何東西",
  ["price confirmed. Click Buy to purchase"] = "價格已確認。按購買",
  ["price rose %.1fx, still safe. Confirm"] = "價格上漲 %.1f 倍。仍然安全，請確認",
  ["price stands %d of %d"] = "價格排第 %d / %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "已載入的價格來自 %s（%s），但你所在的地區是 %s，所有折扣與利潤都是按另一個市場計算的",
  ["purchase canceled"] = "購買已取消",
  ["purchase complete"] = "購買完成",
  ["purchase identity unresolved"] = "購買歸屬未確定",
  ["purchase pending exact cost"] = "購買等待精確成本",
  ["purchase total unavailable. Check your mail"] = "無法取得購買總額。請查看信箱",
  ["quote %s. Click Confirm to buy"] = "報價 %s。按確認購買",
  ["quote %ss ago"] = "報價 %s 秒前",
  ["quote expired. Refresh to re-check the price"] = "報價已過期。按重新整理重新檢查價格",
  ["quote expires in %d s. Click Confirm to buy"] = "報價將在 %d 秒後過期。按確認購買",
  ["re-checking what remains at a safe price..."] = "正在重新檢查安全價位還剩多少...",
  ["recent sales (newest first):"] = "最近的販售（新到舊）：",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "地區 %s · 內建：%d 個道具（%s），匯入：%s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "已修正 %d 筆帳目的地區；%d 筆銷售重新對上了庫存",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "已為 %d 筆未記錄物品的銷售補上物品；%d 筆重新對上了庫存",
  ["relisting now would lock in a loss or a stall. Hold"] = "現在重新上架會鎖住虧損或滯銷。先保留",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "已刪除信件掃描錯誤留下的 %d 筆重複購買紀錄",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "不再把 %d 件計為庫存：你的角色都已不再持有它們",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "已刪除信件掃描錯誤留下的 %d 筆重複販售紀錄",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "已移除信件掃描錯誤記到錯誤物品下的購買紀錄",
  ["sale name ambiguous"] = "銷售名稱有歧義",
  ["sale proceeds pending"] = "販售款項待入帳",
  ["scanning auction house..."] = "正在掃描拍賣場...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "每日售出 %s",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "本次：%d 次狙擊，支出 %s，預估利潤約 %s",
  ["sniped (listing changed on rescan)"] = "已被搶先（重新掃描時上架已變）",
  ["sniped for "] = "搶到，花費 ",
  ["stack not identified"] = "未識別的堆疊",
  ["starting full scan..."] = "開始完整掃描...",
  ["stopped watching %s"] = "已停止關注 %s",
  ["the Companion wrote prices this addon could not read:"] =
    "Companion 寫入的價格，這個插件讀不懂：",
  ["the auction house has not sent details for these yet"] = "拍賣場尚未傳送這些物品的資訊",
  ["the import failed (%s)"] = "匯入失敗（%s）",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "要賣完 %d 件，按每天 %s 件的速度，期間 %s 一直占用著",
  ["unavailable"] = "不可用",
  ["under GoldCap's own floor of %s"] = "低於 GoldCap 自己的下限 %s",
  ["unknown evidence"] = "未知的依據",
  ["waiting for previous commodity purchase to settle"] = "等待前一筆商品購買結算",
  ["waiting for previous search result to settle"] = "等待前一次搜尋結果",
  ["waiting..."] = "等待中...",
  ["wall"] = "牆",
  ["wall %s at %s: match its price to sell first"] =
    "%s 件的牆在 %s：定價與它相同即可先賣出",
  ["wall %s at %s behind you"] = "%s 件的牆在 %s，排在你後面",
  ["watching %s closely, re-checked every few seconds"] = "密切關注 %s，每幾秒重新檢查一次",
  ["worst case, selling all %d back into the price standing there now"] =
    "最壞情況下，把全部 %d 件按現在掛著的價格賣回去",
  ["worth cancelling"] = "值得取消",
  ["would sell at a loss"] = "賣出會虧損",
  ["you have enough gold for this now. Check again"] = "現在金幣已足夠。按檢查重新檢查",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "你還沒有匯入伺服器價格。請安裝 GoldCap Companion（/goldcap companion）或貼上 goldcap.gg 的字串（/goldcap import）。",
  ["you take %d"] = "買入 %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "你的遊戲客戶端沒有這種語言的字型，文字會顯示為空白方塊",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "你的匯入資料已過 %d 小時。價格可能有偏差。請從 goldcap.gg 貼上新的字串（/goldcap import）。",
  ["your price is above every level shown"] = "你的價格高於所有顯示的價位",
  ["your scan, %s ago"] = "你的掃描，%s前",
  ["yours"] = "你的",
  ["yours ×%s"] = "你的 ×%s",
  ["~%dd to reach you"] = "約 %d 天輪到你",
  ["~%dh to reach you"] = "約 %d 小時輪到你",
  ["×%d in bags"] = "背包 ×%d",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "背包 ×%d · 按上架會上架其中最大的一疊 %d 件",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "背包 ×%d · 沒有 GoldCap 能精確辨識的堆疊",
  ["×%d in your bags, ready to list"] = "背包 ×%d，可以上架",
  ["×%d listed"] = "×%d 已上架",
  ["×%d listed at %s each"] = "×%d 已上架，每件 %s",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · 購買 %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · 製作 %s · %s",
  ["- = nothing is checking this row right now"] = "- = 目前沒有在檢查該列",
  ["… = a live check is queued for this row"] = "… = 該列的即時檢查已排隊",
  ["no answer %ds ago, resting"] = "%d 秒前無回應，暫歇",
  ["the last attempt is still settling, checking the price again..."] =
    "上一次嘗試仍在結算，正在重新核對價格...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "掛單價不高於你在 goldcap.gg 設定的價格（分組：%s）",
  ["AUTO · PAUSED: BUY WINDOW"] = "自動 · 已暫停：購買視窗",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "購買視窗開啟時暫停。完成購買或關閉視窗後，自動會繼續。",
  ["AUTO · PAUSED: YOUR SEARCH"] = "自動 · 已暫停：你的搜尋",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "你在拍賣場搜尋框輸入時暫停。離開搜尋框幾秒後繼續。",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "自動 · 已暫停：郵箱已開啟",
  ["AUTO · PAUSED: OTHER TAB"] = "自動 · 已暫停：其他分頁",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "拍賣場的其他分頁開啟時暫停：出售、拍賣，或其他插件的分頁，例如 Auctionator 的 Selling。掃描會替換那個分頁顯示的內容。點擊拍賣場底部的購買或 GoldCap 分頁，自動會繼續。",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] = "離開那個分頁後掃描開始：點擊購買或 GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] = "郵箱開啟時暫停。關閉郵箱後，自動會繼續。",
  ["AUTO · PAUSED: SELL TAB"] = "自動 · 已暫停：出售分頁",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "出售分頁開啟時暫停：它用同一個搜尋為你的背包定價。回到交易頁，自動會繼續。",
  ["AUTO · PAUSED: BUY TAB"] = "自動 · 已暫停：BUY 分頁",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "BUY 分頁開啟時暫停：它用同一個搜尋查詢價格。回到交易頁，自動會繼續。",
  ["AUTO · WAITING FOR YOU"] = "自動 · 等你操作完",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "你在拍賣場內建面板上架、購買或瀏覽時會等待。你一停下就開始。",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "自動 · 等待：你在拍賣場的搜尋",
  ["AUTO · WAITING: ANOTHER ADDON"] = "自動 · 等待：其他插件",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "等待，以免掃描替換掉拍賣場購買列表裡你自己的搜尋結果。點擊自動或掃描即可繼續。",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "正在等待其他插件搜尋拍賣場（例如 Auctionator 的掃描），以免打斷它的搜尋。它結束幾秒後，自動會自行繼續。",
  ["Market %s · unverified until a live Check"] = "市場 %s · 即時核對前未經驗證",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "全市場資料：%d 種商品，%d 種有銷售資料，%d 件伺服器物品（%s 前，%d KB）",
  ["whole-market data not in use: %s"] = "未使用全市場資料：%s",
  ["it is %s old, and the prices you imported are newer"] = "它是 %s 前的資料，你匯入的價格更新",
  ["it is for another region than the prices loaded"] = "它屬於與已載入價格不同的地區",
  ["its date cannot be right. Check this computer's clock"] = "其日期不可能正確。請檢查這台電腦的時鐘",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "本次載入其他價格時已被擱置。輸入 /reload 可重新使用",
  ["On the AH now"] = "拍賣場目前",
  ["Cheapest"] = "最便宜",
  ["%s listed · %d min ago"] = "在售 %s · %d 分鐘前",
  ["%s listed · just now"] = "在售 %s · 剛剛",
  ["it could not be read (%s)"] = "無法讀取（%s）",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "它來自這個版本的 GoldCap 不支援的地區。請更新插件",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "這個版本的 GoldCap 無法讀取它的格式。請更新插件",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "它超出了這個版本的 GoldCap 能讀取的大小。請更新插件",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "Companion 寫入的是空資料。請等它再次同步後執行 /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "Companion 寫入的資料不含任何價格。請等它再次同步後執行 /reload",
  ["Scanning the auction house…"] = "正在掃描拍賣場…",
  ["do not close the auction house"] = "請勿關閉拍賣場",
  ["%s lots scanned and saved"] = "已掃描並儲存 %s 個拍賣項",
  ["%s items scanned and saved"] = "已掃描並儲存 %s 件物品",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "完整掃描仍在冷卻中(還剩 %d 分鐘)。期間改用瀏覽方式掃描",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "拍賣場未回應完整掃描。改用瀏覽方式掃描",
  ["reading the auction house: %s of %s lots"] = "正在讀取拍賣場:%s / %s 個拍賣項",
  ["receiving the auction house list: %s lots so far"] = "正在接收拍賣場列表:目前 %s 個拍賣項",
  ["The scan found nothing to save"] = "掃描沒有找到可儲存的內容",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "掃描整個拍賣場以取得價格:完整清單最多每 15 分鐘一次,期間透過瀏覽進行掃描。開啟拍賣場時 GoldCap 也會自動掃描。",
  ["Next full list in %d min."] =
    "%d 分鐘後可取得下一份完整清單。",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "下一份完整清單已可取得：按「掃描」，或由「自動」自行請求。",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "你的背包:%s 賣給商人,%s 在拍賣場(已扣除手續費)",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "出售標籤的上架按鈕會列出所有價值高於商人收購價的物品,每次點擊上架一件。",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "你的背包:%s 賣給商人。掃描拍賣場以查看在那裡能賣多少。",
  ["a vendor pays more: sell it there"] =
    "商人出價更高：賣給他",
  ["vendor pays more"] =
    "商人出價更高",
  ["Below vendor"] =
    "低於商人價",
  ["Under market"] =
    "低於市場價",
  ["stress exit, %s each"] = "緊急出售，每個 %s",
  ["sold at the AH value, %s"] = "按拍賣場價值出售，%s",
  ["Sold at the AH value of %s, the %d make %s."] = "按拍賣場價值 %s 出售，這 %d 個可賺 %s。",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "如果必須立即出售，比下一個掛單便宜 1 銅，按 %s：%s。",
  ["STRESS EXIT"] = "緊急出售",
  ["This visit"] = "本次造訪",
  ["Bought: %d, spent: %s"] = "已購買：%d，花費：%s",
  ["What they should make once sold: %s"] = "售出後預計利潤：%s",
  ["1 buy"] = "1 次購買",
  ["%d buys"] = "%d 次購買",
  ["profit once all of it sells"] = "全部售出後的利潤",
  ["deals sniped"] = "買到的交易",
  ["spent"] = "花費",
  ["return"] = "回報率",
  ["Best finds"] = "最佳收穫",
  ["bought for %s"] = "以 %s 購入",
  ["bought %d for %s"] = "購入 %d 個，花費 %s",
  ["Click for your best finds."] = "點擊查看你的最佳收穫。",
  ["Not looking for deals"] = "未在尋找交易",
  ["Press AUTO to start"] = "點擊「自動」開始",
  ["Waiting for you to buy, %s s"] = "等待你購買，%s 秒",
  ["Waiting for you, %s s"] = "等待你，%s 秒",
  ["Waiting, %s s"] = "等待中，%s 秒",
  ["Scanning the auction house"] = "正在掃描拍賣場",
  ["Looking for new listings"] = "正在尋找新上架",
  ["Looking through pets"] = "正在瀏覽寵物",
  ["Looking through armor"] = "正在瀏覽護甲",
  ["Looking through weapons"] = "正在瀏覽武器",
  ["Next check in %s s"] = "%s 秒後再次檢查",
  ["Checking %s items"] = "正在檢查 %s 件物品",
  ["Looking through the auction house"] = "正在瀏覽拍賣場",
  ["Looking for deals"] = "正在尋找交易",
  ["No deals"] = "沒有交易",
  ["1 deal"] = "1 筆交易",
  ["%s in the last 5 min"] = "最近 5 分鐘 %s",
  ["%s in 5 min"] = "5 分鐘內 %s",
  ["AUTO in the last 5 minutes"] = "最近 5 分鐘的自動",
  ["Looked cheap"] = "看起來便宜",
  ["Checked at the auctioneer"] = "已在拍賣師處核對",
  ["Worth buying"] = "值得購買",
  ["A full scan is running."] = "正在進行完整掃描。",
  ["The next full scan is in %s min."] = "下次完整掃描在 %s 分鐘後。",
  ["A full scan can start now."] = "現在可以開始完整掃描。",
  ["Searching"] = "尋找中",
  ["Scanning"] = "掃描中",
  ["ALL ON GOLDCAP.GG"] = "全部記錄：GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "%s 或更低時買入，商人收購價 %s",
  ["buy at %s or less, AH value %s"] = "%s 或更低時買入，拍賣場價值 %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "以 %s 或更低購買：商人每件收購價 %s。這次購買可賺 %s。",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "以 %s 或更低購買：拍賣場估價（上架數量中最便宜的十分之一的要價）為 %s。轉售速度未知，因此比商人交易更冒險。扣除 5%% 手續費和押金後，這次購買可賺約 %s。",
  ["under the vendor price. Click Buy to purchase"] =
    "低於商人收購價。按購買",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "遠低於市場價，轉售速度未知。按購買",
  ["No deals in your last scan."] =
    "上次掃描沒有交易。",
  ["Full scan of the auction house…"] = "正在完整掃描拍賣場…",
  ["Deals appear as soon as the scan finds them."] =
    "掃描一找到交易就會顯示。",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap 會尋找定價低於價值的物品。點擊掃描可再次掃描。",
  ["No scan of this auction house yet."] =
    "這個拍賣場還沒有掃描過。",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "開啟拍賣場時 GoldCap 會掃描；點擊此看板上的掃描可再次掃描。",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "在 WoW: Forever 中，GoldCap 的價格來自你自己對拍賣場的掃描。",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "開啟拍賣場，GoldCap 會為你掃描；在交易分頁點擊掃描可以再次掃描。",
  ["%ds"] = "%d秒",
  ["%dm"] = "%d分鐘",
  ["%dh"] = "%d小時",
  ["%dd"] = "%d天",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 位掃描者，%s前",
  ["%d scanners, %s ago"] = "%d 位掃描者，%s前",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "按玩家掃描的拍賣場估價每件 %s 轉售，扣除 5%% 手續費和押金；速度未知",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "按近期成交價每件 %s 轉售，扣除 5%% 手續費和押金；每天約賣出 %s 件",
  ["Shared with goldcap.gg on your next /reload"] = "將在你下次 /reload 時分享到 goldcap.gg",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "你的掃描結果保存在這台電腦上。GoldCap Companion 會把它們分享到 goldcap.gg，並帶回所有人的價格。",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "GoldCap Companion 會在每次 /reload 後把你的掃描分享到 goldcap.gg，並帶回所有人的價格。",
  ["You opened %s: its first %s prices are yours."] =
    "你開啟了 %s：這裡最先的 %s 個價格來自你。",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "你的掃描更新了 %s 個價格(%s)。其中 %s 個在過去 24 小時內沒有其他人掃描過。",
  ["Your scan updated %s prices on %s."] =
    "你的掃描更新了 %s 個價格(%s)。",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d / %d 筆有成本",
  ["%d sales, after the cut"] = "%d 筆銷售，已扣手續費",
  ["1 sale, after the cut"] = "1 筆銷售，已扣手續費",
  ["set cost"] = "設定成本",
  ["RECEIPT"] = "收據",
  ["AGAINST TODAY'S MARKET"] = "對比今日市價",
  ["FINISH THIS SALE"] = "完成這筆銷售",
  ["%d sold at %s"] = "%d 件，單價 %s",
  ["Auction house"] = "拍賣場",
  ["Auction house, 5%"] = "拍賣場 5%",
  ["%d%% above"] = "高出 %d%%",
  ["%d%% under"] = "低了 %d%%",
  ["at the market"] = "按市價",
  ["you %s"] = "你 %s",
  ["Paid each"] = "單件成本",
  ["SAVE"] = "儲存",
  ["%d MORE IN BAGS · SELL"] = "背包裡還有 %d · SELL",
  ["1 MORE IN BAGS · SELL"] = "背包裡還有 1 · SELL",
  ["sold today at %s"] = "今天 %s 售出",
  ["sold %s at %s"] = "%s %s 售出",
  ["sold, the money is in your mail"] = "已售出，款項在郵件中",
  ["This sale could not be matched to its stock."] = "無法將這筆銷售與庫存對應。",
  ["%d DAYS"] = "%d天",
  ["TODAY"] = "今天",
  ["YESTERDAY"] = "昨天",
  ["SUN"] = "週日",
  ["MON"] = "週一",
  ["TUE"] = "週二",
  ["WED"] = "週三",
  ["THU"] = "週四",
  ["FRI"] = "週五",
  ["SAT"] = "週六",
  ["YOU GOT"] = "到手",
  ["%d here · all on goldcap.gg"] = "此處 %d 筆 · 全部見 goldcap.gg",
  ["cost known for %d of %d"] = "已知成本 %d / %d",
  ["%s of %s"] = "%s / %s",
  ["%s · gold %s, bags %s"] = "%s · 金幣 %s，背包 %s",
  ["set the riding cost: %s"] = "設定坐騎費用：%s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d天",
  ["profit · synced %s ago"] = "利潤 · %s 前同步",
  ["after the AH cut · synced %s ago"] = "已扣手續費 · %s 前同步",
  ["BEST SALE"] = "最佳銷售",
  ["%s profit"] = "利潤 %s",
  ["no sale with a known profit yet"] = "還沒有已知利潤的銷售",
  ["OPEN SELL"] = "打開 SELL",
  ["Find an item"] = "尋找物品",
  ["JUST SOLD"] = "剛剛售出",
  ["reaches goldcap.gg on /reload or logout"] = "/reload 或登出後同步到 goldcap.gg",
  ["ON GOLDCAP.GG"] = "GOLDCAP.GG 上",
  ["latest %d of %d · the rest on goldcap.gg"] = "最近 %d 筆 / 共 %d 筆 · 其餘在 goldcap.gg",
  ["last %d days"] = "最近 %d 天",
  ["%d sales · %s"] = "%d 筆銷售 · %s",
  ["1 sale · %s"] = "1 筆銷售 · %s",
  ["You got"] = "到手",
  ["You paid (%s)"] = "你的成本 (%s)",
  ["%s each"] = "每個 %s",
  ["Sniper"] = "狙擊",
  ["BUY list"] = "BUY 清單",
  ["set by you"] = "你填寫的",
  ["the auction house"] = "拍賣場",
  ["crafted"] = "製作",
  ["The profit is worked out once the money arrives."] = "利潤將在款項到帳後計算。",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap 沒有看到這次購買，因此無法顯示利潤。請在 SELL 中填寫它的成本。",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] = "載入 GoldCap 後打開郵箱，你的銷售就會顯示在這裡。",
  ["List something in SELL first."] = "請先在 SELL 中上架一些物品。",
  ["No sales match “%s” today."] = "「%s」：今天沒有符合的銷售。",
  ["No sales match “%s” in these %d days."] = "「%s」：這 %d 天內沒有符合的銷售。",
  ["No sales today."] = "今天沒有銷售。",
  ["No sales in these %d days."] = "這 %d 天內沒有銷售。",
  ["▲%d%% over the alert target"] = "▲高於提醒目標價 %d%%",
  ["▲%d%% over usual"] = "▲高於平時 %d%%",
  ["▲%d%% over your cap"] = "▲高於你的上限 %d%%",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap：金色邊框中的獎勵在拍賣場最值錢（%s）。",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "背包中有 1 件物品在拍賣場更值錢（+%s）。留著去拍賣場賣吧。",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "背包中有 %d 件物品在拍賣場更值錢（+%s）。留著去拍賣場賣吧。",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "購買一件 · %s",
  ["not enough gold"] = "金幣不足",
  ["set a cap first"] = "請先設定上限",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d 件",
  ["%s · 1 lot"] = "%s · 1 件",
  ["%s · over your cap"] = "%s · 超出上限",
  ["no cap for this item. Right-click the line to set one"] = "此物品沒有上限。右鍵點擊該行即可設定",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "購買 %d · %s",
  ["BUY · %s"] = "購買 · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "找不到該物品。請 Shift+點擊它，或輸入其物品 ID。",
  ["Item to add"] = "要加入的物品",
  ["Make a list once, buy it here at or under your price."] = "只需建一次清單，在這裡以你的價格或更低價買入。",
  ["Remove from the list"] = "從清單中移除",
  ["or plan a whole profession on goldcap.gg"] = "或在 goldcap.gg 上規劃整個專業",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "隱藏細節 ▲",
  ["SHOW DETAILS ▼"] = "顯示細節 ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] = "計畫已在 goldcap.gg 更新 · +%d -%d 行",
  ["~ goldcap.gg market value, no live quote yet"] = "~ goldcap.gg 市價，尚無即時報價",
  ["→ needs price"] = "→ 需要價格",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "遊戲還沒有載入 %d 件物品，已略過。請稍後再匯出一次。",
  ["%s and %d more"] = "%s，以及另外 %d 個",
  ["+ New"] = "+ 新增",
  ["Add to favourites"] = "加入收藏",
  ["Added %d items to %s."] = "已將 %d 件物品加入「%s」。",
  ["%s (%d versions)"] = "%s（%d 個版本）",
  ["Added %d× %s to %s."] = "已將 %d× %s 加入「%s」。",
  ["Added %d× %s to a new list, %s."] = "已將 %d× %s 加入新清單「%s」。",
  ["Copy as a TSM item list"] = "複製為 TSM 物品清單",
  ["Copy for Auctionator"] = "複製給 Auctionator 用",
  ["Delete"] = "刪除",
  ["Delete %s? This cannot be undone."] = "刪除「%s」？此操作無法復原。",
  ["Delete this list…"] = "刪除此清單…",
  ["Export"] = "匯出",
  ["From goldcap.gg: rename or remove it there"] = "來自 goldcap.gg：請在那裡重新命名或移除",
  ["GoldCap: Import a list"] = "GoldCap：匯入清單",
  ["Import a list…"] = "匯入清單…",
  ["One list per subgroup"] = "每個子群組一個清單",
  ["Import into this list…"] = "匯入到此清單…",
  ["Imported %s with %d items."] = "已匯入「%s」，共 %d 件物品。",
  ["List %d"] = "清單 %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "清單由 Companion 從 goldcap.gg 同步而來，也可以在這裡用「+ 新增」建立。",
  ["Lists: click to switch, make, import or export one"] = "清單：點擊以切換、新增、匯入或匯出清單",
  ["Move down"] = "下移",
  ["Move up"] = "上移",
  ["Name this list"] = "清單名稱",
  ["New list"] = "新增清單",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "貼上來自 goldcap.gg、TSM 或 Auctionator 的清單，然後點「匯入」。",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "貼上來自 goldcap.gg、TSM 或 Auctionator 的清單，然後點「匯入」。其中的物品會加入「%s」。",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "按 Ctrl+C 複製，然後在 Auctionator 的「購買」分頁中匯入。",
  ["Press Ctrl+C to copy, then import it into a TSM group."] = "按 Ctrl+C 複製，然後匯入到 TSM 群組中。",
  ["Remove from favourites"] = "取消收藏",
  ["Rename…"] = "重新命名…",
  ["Save"] = "儲存",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "遊戲無法確定這些是哪件物品：%s。請改為按住 Shift 點擊，把它們放進物品框。",
  ["There are no items in this list."] = "這個清單裡沒有物品。",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "這是 TSM 的壓縮群組匯出，只有 TSM 能解開。請把它貼到 goldcap.gg/list，在那裡點「複製為 TSM 分組」，再把結果貼到這裡。",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "GoldCap 讀不懂這個清單。請貼上來自 goldcap.gg、TSM 或 Auctionator 的清單。",
  ["in game"] = "遊戲內",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] = "清單中向商人購買的材料。按 Ctrl+C 複製清單。",
  ["Vendor list"] = "商人清單",
  ["run imported: %s (%d lines)"] = "已匯入清單：%s（%d 行）",
  ["the run string is not valid"] = "清單字串無效",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "下次購買：%s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "加入",
  ["Added %d items to a new list, %s."] = "已將 %d 件物品加入新清單「%s」。",
  ["Clear"] = "清除",
  ["Could not read: %s."] = "無法識別：%s。",
  ["Items to add: %d (%s)"] = "待加入：%d 件（%s）",
  ["Recent:"] = "最近：",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Shift+點擊物品，輸入名稱，或輸入物品 ID 加 x 和數量：2589 x20。",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "數量",
  ["Back to %s"] = "返回「%s」",
  ["Click to buy it here. Right-click to add it to a list."] = "點擊即可在此購買。右鍵點擊可加入清單。",
  ["Close search"] = "關閉搜尋",
  ["How many"] = "數量",
  ["Loading more results…"] = "正在載入更多結果…",
  ["More results"] = "更多結果",
  ["Nothing on sale for “%s”."] = "沒有「%s」的在售物品。",
  ["On sale for “%s”: %d"] = "「%s」的在售結果：%d",
  ["Open the auction house to search what's on sale."] = "打開拍賣場即可搜尋在售物品。",
  ["PRICE FROM"] = "最低價",
  ["Search again"] = "重新搜尋",
  ["Searching the auction house for “%s”…"] = "正在拍賣場搜尋「%s」…",
  ["The auction house did not answer. Search again."] = "拍賣場沒有回應。請重新搜尋。",
  ["Waiting for the auction house…"] = "等待拍賣場…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "這個配方把一種材料變成幾種不同的物品（選礦、粉碎、研磨），所以不計算成本",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d：找不到購買記錄，本角色和你的其他角色都沒有",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d：只買過其中的 %d 個，其餘的沒有價格",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d：透過選礦、粉碎或研磨取得，不是購買的",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d：買的是不同的版本，所以不清楚用了哪一個",
  ["%s: %d at the vendor price, %s each"] =
    "%s：%d 個按商人價格計算，每個 %s",
  ["%s: priced from another character's purchases"] =
    "%s：按其他角色的購買記錄計價",
  ["%s: %d at the market price, %s each"] =
    "%s：%d 個按市場價計算，每個 %s",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "此成本的一部分是估算值：你沒有購買的材料按其目前拍賣場價格計算",
  ["Vendor"] =
    "商人",
  ["SELLING %d"] = "出售 %d",
  ["NOT SELLING %d"] = "不出售 %d",
  ["POST lists these"] = "上架按鈕會上架這些",
  ["Tick one to have POST list it."] = "勾選後上架按鈕會上架它。",
  ["Selling"] = "出售",
  ["Not selling"] = "不出售",
  ["POST lists it, and so does the key for posting the next item."] = "上架按鈕和上架下一個道具的按鍵都會上架它。",
  ["POST passes it by. Click the item to post it from the bar below."] = "上架會跳過它。點擊該道具，即可在下方欄中上架。",
  ["Marked for you: you bought it on DEALS."] = "已自動標記：你在 DEALS 買入了它。",
  ["Click to change."] = "點擊以變更。",
  ["Done for this visit"] = "本次已處理",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "關閉拍賣場之前，上架會跳過它。點擊後，上架會重新上架它。",
  ["Mark what to sell with the circle"] = "用圓圈標記要出售的道具",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "上架按鈕要上架的全部道具按這些價格售出後，扣除拍賣場 5% 手續費你能拿到的金額。",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "你的拍賣全部售出後，扣除拍賣場 5% 手續費你能拿到的金額。",
  ["HOW MANY"] = "數量",
  ["MAX"] = "最大",
  ["skipped"] = "已跳過",
  ["posted"] = "已上架",
  ["POST"] = "上架",
  ["SKIP"] = "跳過",
  ["then %s"] = "然後 %s",
  ["need %d"] = "需要 %d",
  ["need %d · have %d"] = "需要 %d · 已有 %d",
  ["cap %s"] = "上限 %s",
  ["no cap"] = "無上限",
  ["%s under your cap"] = "比上限低 %s",
  ["at your cap"] = "正好是上限",
  ["for %d"] = "共 %d 個",
  ["goes into %s"] = "用於 %s",
  ["market price"] = "市場價",
  ["craft %d× (%d per craft)"] = "製作 %d× （每次 %d 個）",
  ["%s spent"] = "花費 %s",
  ["No list yet"] = "還沒有清單",
  ["Add to %s"] = "加入「%s」",
  ["Add to a new list"] = "加入新清單",
  ["Add %d to a list"] = "將 %d 個加入清單",
  ["Checking %d gear, pets and recipes…"] = "正在檢查裝備、寵物和配方（%d）…",
  ["Deals appear here as the auction house answers."] = "拍賣場一有回應，交易就會顯示在這裡。",
  ["checking items %d of %d"] = "正在檢查物品 %d / %d",
  ["deals %s · watching %d items"] = "交易 %s · 正在關注 %d 件物品",
  ["Flips"] = "倒賣",
  ["Rare finds"] = "稀有發現",
  ["No flips on this realm right now"] = "此伺服器目前沒有可倒賣的物品",
  ["No rare finds on this realm right now"] = "此伺服器目前沒有稀有發現",
  ["Nothing here you lack"] = "這裡沒有你缺的",
  ["Only what I lack"] = "只看未收集",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "只顯示你的帳號尚未收集的物品：外觀、寵物、玩具和坐騎，以及此角色尚未學會的配方。",
  ["Not collected"] = "未收集",
  ["Not known by this character"] = "此角色未學會",
  ["Appearance known"] = "外觀已收集",
  ["Cheapest of %d realms"] = "%d 個伺服器中最便宜",
  ["Among the cheapest 10%% of %d realms"] = "在 %d 個伺服器中最便宜的 10%% 之內",
  ["Cheaper than 3 in 4 of %d realms"] = "比 %d 個伺服器中的四分之三更便宜",
  ["Sold %d times in 30 days"] = "30 天內售出 %d 次",
  ["Sold once in 30 days"] = "30 天內售出 1 次",
  ["last for %s %s"] = "最近一次 %s，%s",
  ["%d days ago"] = "%d 天前",
  ["1 day ago"] = "1 天前",
  ["%d hours ago"] = "%d 小時前",
  ["1 hour ago"] = "1 小時前",
  ["less than an hour ago"] = "不到 1 小時前",
  ["No sale seen in 30 days"] = "30 天內未見售出",
  ["Sold %d times in 7 days on %d realms"] = "7 天內售出 %d 次，%d 個伺服器",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] = "稀有發現：很少售出，所以 GoldCap 不為它定價",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "歡迎使用 GoldCap",
  ["Your GoldCap prices"] = "你的 GoldCap 價格",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap 會在物品的滑鼠提示中顯示價格。在拍賣場裡，GoldCap 分頁提供：",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "找出標價低於通常成交價的物品，並在你購買前逐一核對。",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "找出標價低於商人收購價、或遠低於通常價格的物品。",
  ["Prices everything in your bags. POST lists it, one item per click."] = "為背包裡的所有物品定價。按 上架 即可上架，每次點擊一件物品。",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] = "你賣出了什麼，以及 GoldCap 知道買入價的每筆交易的利潤。",
  ["Shopping lists for crafting: buys each item up to the price you set."] = "製作用的購物清單：每件物品買到你設定的價格為止。",
  ["No prices for your region yet"] = "還沒有你所在區域的價格",
  ["Only the prices GoldCap came with, from %s ago"] = "只有 GoldCap 內建的價格，來自 %s前",
  ["Fresh prices from the Companion, %s ago"] = "來自 Companion 的最新價格，%s前",
  ["The Companion last sent prices %s ago"] = "Companion 上次傳送價格是在 %s前",
  ["You pasted these prices %s ago"] = "你在 %s前貼上了這些價格",
  ["The Companion's prices could not be read"] = "無法讀取 Companion 的價格",
  ["Everyone's prices are in, from %s ago"] = "所有人的價格已到，來自 %s前",
  ["The GoldCap Companion brought another auction house's prices."] =
    "GoldCap Companion 帶來的是另一個拍賣場的價格。",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "要得到這裡的價格：先讓這裡的掃描完成，輸入 /reload，等大約十秒，再輸入一次 /reload。",
  ["No prices from other players for this auction house yet"] = "這個拍賣場還沒有其他玩家的價格",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "沒有你所在伺服器的最新價格，所以 DEALS 找不到撿漏。GoldCap Companion 會帶來價格並自動保持最新：%s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "你貼上的價格已經是 %s 前的了。GoldCap Companion 每 30 分鐘取得一次最新價格，還會帶來你在 goldcap.gg 的群組：%s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion 已經 %s 沒有傳送價格了。請檢查它是否正在執行，它的圖示在時鐘旁邊：%s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "無法讀取 Companion 寫入的內容。請更新 GoldCap 和 GoldCap Companion：%s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion 會把所有 GoldCap 玩家對這個拍賣場的掃描加到你的掃描裡，有價格的物品更多，價格也更新：%s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "這個拍賣場還沒有其他玩家的價格。如果 GoldCap Companion 沒有在執行，請啟動它：%s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "已有 %s沒有人分享這個拍賣場的掃描了",
  ["Prices from your own scans only"] = "價格僅來自你自己的掃描",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "這些價格隨 GoldCap 一起提供，只有 GoldCap 本身更新時才會改變。DEALS 需要你所在伺服器的最新價格才能找到東西，在此之前它找不到任何優惠。",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "GoldCap 沒有附帶你所在地區的價格，因此在 GoldCap Companion 帶來價格之前，DEALS 找不到任何優惠。",
  ["New prices reach GoldCap every time you log in or type /reload."] = "每次你登入或輸入 /reload，新價格就會送達 GoldCap。",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS 和所有價格都以它上次傳送的內容為準。請檢查 GoldCap Companion 是否正在執行（它的圖示在時鐘旁邊），然後輸入 /reload。",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "貼上的字串一天內就會過時。GoldCap Companion 每 30 分鐘為你取得一次最新價格。",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "價格這麼舊時，DEALS 可能顯示已經不存在的優惠。GoldCap Companion 每 30 分鐘為你取得一次最新價格。",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap 無法讀取 Companion 寫入的內容（%s）。請更新 GoldCap 和 GoldCap Companion，然後輸入 /reload。",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "你自己的掃描和其他所有 GoldCap 玩家的掃描會合併：每件物品以較新的價格為準。",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "你自己的掃描仍然有效。請檢查 GoldCap Companion 是否正在執行（它的圖示在時鐘旁邊），然後輸入 /reload。",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "這段時間你自己的掃描仍然有效。如果 GoldCap Companion 沒有執行，請啟動它並輸入 /reload。",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion 正在執行，會帶來 GoldCap 玩家分享的這個拍賣場的每一次掃描，但最近沒有新的掃描。你自己的掃描仍然有效。",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap 只知道你自己掃描這個拍賣場時找到的內容。有了 GoldCap Companion，你還能取得這裡所有 GoldCap 玩家的掃描：有價格的物品更多，價格也更新。",
  ["Get GoldCap Companion"] = "取得 GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "一個適用於 Windows、macOS 和 Linux 的免費小程式。它每 30 分鐘取得一次你所在伺服器的價格，無需帳號。它的程式碼在 GitHub 上公開。",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "一個適用於 Windows、macOS 和 Linux 的免費小程式。它每 30 分鐘帶來所有 GoldCap 玩家在你的拍賣場掃描到的價格，無需帳號。它的程式碼在 GitHub 上公開。",
  ["1. Copy this link (%s) and open it in your browser:"] = "1. 複製這個連結（%s），在瀏覽器中開啟：",
  ["2. Install GoldCap Companion and start it."] = "2. 安裝 GoldCap Companion 並啟動它。",
  ["3. Back in the game, type /reload."] = "3. 回到遊戲後，輸入 /reload。",
  ["Not installed on this computer? It is here:"] = "這台電腦上沒有安裝？在這裡：",
  ["The latest version is here:"] = "最新版本在這裡：",
  ["/gc companion opens this window again."] = "/gc companion 會再次開啟這個視窗。",
  ["Got it"] = "知道了",
  ["Don't remind me"] = "不再提醒",
  ["sells within a day"] = "一天內售出",
  ["sells in about 1 day"] = "約 1 天售出",
  ["sells in about %d days"] = "約 %d 天售出",
  ["Sell here for %s, %s"] = "在本伺服器以 %s 出售，%s",
  ["Sell on %s for %s, %s"] = "在 %s 以 %s 出售，%s",
  ["Pays more on %s, where you have no character: %s, %s"] = "在你沒有角色的 %s 賣得更貴：%s，%s",
  ["Among the 5 cheapest of %d realms"] = "%d 個伺服器中最便宜的 5 個之一",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "價格已與全地區的實際成交價核對。最好賣在哪裡見下方。",
  ["Sell on"] = "出售伺服器",
  ["Cheapest realms"] = "最便宜伺服器",
  ["Better on"] = "更貴伺服器",
  ["under a day"] = "不到一天",
  ["about 1 day"] = "約 1 天",
  ["about %d days"] = "約 %d 天",
  ["top 5 of %d"] = "%d 個中前 5",
  ["this realm"] = "本伺服器",
  ["Put in the Warband Bank"] = "存入戰隊銀行",
  ["Take out to sell here"] = "取出在本伺服器出售",
  ["Can't be sold"] = "無法出售",
  ["Warbound until equipped: the auction house refuses it"] = "裝備前戰隊綁定：拍賣場不收",
  ["here: %s, %s"] = "本伺服器：%s，%s",
  ["for %s: %s, %s"] = "去 %s：%s，%s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "然後用那個伺服器的角色登入並打開銀行：GoldCap 會列出要取出的物品。",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "然後在拍賣場用 GoldCap 的出售頁上架。",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "在銀行：哪些轉賣物品要存入戰隊銀行帶去你的其他伺服器，哪些要取出在本伺服器出售。/gc route 隨時列出。",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "每件轉賣物品在哪賣隨 Companion 的地區資料而來：暫時還沒有。",
  ["Nothing in your bags sells notably better on another of your realms."] = "背包裡沒有在你其他伺服器明顯賣得更好的東西。",
  ["What to take out of the Warband Bank shows at a bank."] = "要從戰隊銀行取出什麼，在銀行裡顯示。",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "分組",
  ["Listed at or under the deal price of a group you follow (%s)"] = "掛單價不高於你關注的分組的撿漏價（%s）",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "每次 1 個",
  ["all you have"] = "全部",
  ["%d h"] = "%d 小時",
  ["not under %d%% of usual"] = "不低於常規價的 %d%%",
  ["not under the cost to craft"] = "不低於製作成本",
  ["%d%% cheaper each time it comes back"] = "每次退回便宜 %d%%",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "你關注的分組：%s",
  ["Marked for you: it is in a group you follow."] = "已自動標記：它在你關注的分組裡。",
  ["under group floor"] = "低於分組底價",
  ["the market is under your group's floor. Type a price to post anyway"] = "市價低於你分組的底價。輸入價格仍可上架",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "壓價很小",
  ["relisting would go under your group's floor. Hold"] = "重新上架會低於你分組的底價。先保留",
  ["undercut by less than your cancel setting. Hold"] = "壓價低於你的取消設定。先保留",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "取消 %d 批？將損失押金 %s。每批按一次，第一次按確認。",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "取消 %d 批？每批按一次，第一次按確認。",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "取消 1 批？將損失押金 %s。按確認。",
  ["Cancel 1 lot? Press CONFIRM."] = "取消 1 批？按確認。",
  ["CANCEL NEXT (%d)"] = "取消下一批 (%d)",
  ["Press again to cancel the next lot"] = "再按一次，取消下一批",
  ["Stopped: 20 seconds without a press"] = "已停止：20 秒內沒有按下",
  ["Stop"] = "停止",
  ["Forget kept items"] = "清除保留的物品",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "賣給商人會列出商人出價不低於拍賣行扣除手續費後所得的未綁定物品。只依最近24小時內的拍賣行價格判斷，從不使用插件內建的價格。灰色物品留給商人視窗自帶的出售垃圾按鈕。",
  ["Sell to vendor"] = "賣給商人",
  ["Sell %d for %s"] = "出售%d件，獲得%s",
  ["%d more after this"] = "此後還有%d件",
  ["Right click a line to keep that item."] = "右鍵點擊一行以保留該物品。",
  ["Never sell this"] = "永不出售",
  ["The game sells one stack per press here."] = "遊戲在這裡每次點擊只賣出一組。",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "已出售%d組，獲得%s。買回保留最近賣出的12組。",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "已出售1組，獲得%s。買回保留最近賣出的12組。",
  ["Reagents cost %s"] = "材料成本 %s",
  ["One craft sells for %s after the auction house cut"] = "製作一次可賣 %s（已扣拍賣場手續費）",
  ["Profit %s"] = "利潤 %s",
  ["No GoldCap price for %s"] = "GoldCap 沒有價格：%s",
  ["Worth crafting"] = "值得製作",
  ["Sells about %s a day"] = "每天約售出 %s 次",
  ["Slow seller"] = "賣得慢",
  ["Reagents for one craft"] = "一次製作所需材料",
  ["Sold a day on your auction house"] = "你的拍賣場每日售出",
  ["under one"] = "不足一個",
  ["Profit a day if you sold them all"] = "全部售出時的每日利潤",
  ["up to %s"] = "最多 %s",
  ["Deposit to post one"] = "上架一個的保證金",
  ["%s, back when it sells"] = "%s，售出後返還",
  ["Click to open the recipe. Right-click to queue it."] = "點擊開啟配方。右鍵加入佇列。",
  ["Not learned yet. Click to see the recipe."] = "尚未學會。點擊查看配方。",
  ["Unlearned recipes too"] = "也顯示未學會的配方",
  ["Not learned"] = "未學會",
  ["The profession window's own filter hides recipes you have not learned."] = "專業視窗本身的篩選隱藏了你未學會的配方。",
  ["Best profit a craft"] = "單次製作最高利潤",
  ["reagents at their cheapest quality"] = "材料按最便宜的品質計算",
  ["Costs %s, sells for %s"] = "成本 %s，售價 %s",
  ["%d a craft. Costs %s, sells for %s"] = "每次製作 %d 個。成本 %s，售價 %s",
  ["about %s a day"] = "每天約售出 %s 個",
  ["Add one craft to the queue"] = "向佇列加入一次製作",
  ["Hide this panel"] = "隱藏此面板",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "視窗邊緣的 GoldCap 按鈕可將其重新顯示。在「設定」的「顯示」中可將兩者都關閉。",
  ["Note at vendors"] = "商人視窗提示",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "顯示 GoldCap 面板：值得製作與製作佇列。",
  ["1 more recipe makes no profit now."] = "還有 1 個配方現在沒有利潤。",
  ["%d more recipes make no profit now."] = "還有 %d 個配方現在沒有利潤。",
  ["1 has no GoldCap price for a reagent or what it makes."] = "有 1 個配方的某個材料或產物沒有 GoldCap 價格。",
  ["%d have no GoldCap price for a reagent or what they make."] = "有 %d 個配方的某個材料或產物沒有 GoldCap 價格。",
  ["No recipe here has a GoldCap price yet"] = "這裡還沒有帶 GoldCap 價格的配方",
  ["No recipe here makes a profit now"] = "這裡現在沒有能賺到利潤的配方",
  ["This recipe"] = "目前配方",
  ["In queue: %d"] = "佇列中：%d",
  ["Restock to %d"] = "補貨至 %d",
  ["Reagents"] = "材料",
  ["Sells for, after cut"] = "扣除手續費後售價",
  ["Profit a craft"] = "單次製作利潤",
  ["Add to queue"] = "加入佇列",
  ["Restock to"] = "補貨至",
  ["How many crafts of %s?"] = "%s 要製作幾次？",
  ["Restock %s to how many? 0 takes it off the queue."] = "%s 補貨到多少個？填 0 則移出佇列。",
  ["Type a whole number"] = "請輸入整數",
  ["Queue"] = "佇列",
  ["%d to craft"] = "待製作 %d",
  ["%d to craft. Reagents for %d now"] = "待製作 %d。現有材料夠製造 %d 次",
  ["Restock to %d: you hold %d, %d crafts"] = "補貨至 %d：已有 %d，需製造 %d 次",
  ["Restock to %d: you hold %d, 1 craft"] = "補貨至 %d：已有 %d，需製造 1 次",
  ["%d crafted, %d to go"] = "已製造 %d，還剩 %d",
  ["Crafting %d one after another. Moving stops it."] = "正在依次製造 %d 次。移動會打斷。",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "尚未計入拍賣中的物品：請在拍賣場打開 GoldCap 的出售頁",
  ["Remove from queue"] = "移出佇列",
  ["The queue is empty. Add a recipe from This recipe."] = "佇列為空。請在「目前配方」中加入配方。",
  ["Missing"] = "缺少",
  ["about %s to buy"] = "購買約需 %s",
  ["%d have no price yet"] = "%d 種尚無價格",
  ["1 has no price yet"] = "1 種尚無價格",
  ["%d in your mailbox"] = "信箱中有 %d 個",
  ["about %s"] = "約 %s",
  ["%s is not sold on the auction house"] = "%s 不在拍賣場出售",
  ["Nothing is missing for the queue"] = "佇列所需材料齊全",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "無需購買。製造前先取出信箱中的物品。",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "部分材料在信箱中。製造前先取出來。",
  ["Make a BUY list"] = "建立 BUY 清單",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "拍賣場的 BUY 分頁會購買缺少的東西，清單隨佇列更新。",
  ["Craft queue"] = "製作佇列",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "BUY 清單 %s 已在拍賣場的 BUY 分頁中準備好",
  ["Currency %d"] = "貨幣 %d",
  ["%d in bags, %d in the Warband Bank"] = "背包 %d，戰隊銀行 %d",
  ["Keep in bags: %d of each"] = "背包保留：每種 %d 個",
  ["How many of each item in %s to keep in your bags?"] = "%s 的每種物品要在背包保留多少？",
  ["Stays in bags: %s ×%d, can still be refunded"] = "留在背包：%s ×%d，還可以退款",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "留在背包：%s ×%d，戰隊銀行不接受",
  ["%d in bags, %d in your bank"] = "背包 %d，角色銀行 %d",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "留在背包：%s ×%d，角色銀行不接受",
  ["None of your groups' items are in your bags or this bank."] = "你的群組物品不在背包或這個銀行裡。",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "你的群組物品不在背包或這個銀行裡。%s裡有一些：在上方選擇它。",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "你還沒有關注任何群組。在 goldcap.gg 的「分組」裡關注一些，GoldCap Companion 會把它們帶到這裡：每個群組在背包和這個銀行裡有什麼，一鍵存入或取出。",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "寶庫",
  ["Bags %d free"] = "背包空位 %d",
  ["Bank %d free"] = "銀行空位 %d",
  ["Your groups"] = "你的群組",
  ["bags"] = "背包",
  ["bank"] = "銀行",
  ["Store all"] = "全部存入",
  ["Take all out"] = "全部取出",
  ["Store"] = "存入",
  ["Take out"] = "取出",
  ["%s ×%d (%d left)"] = "%s ×%d（還剩 %d）",
  ["Nothing to move"] = "沒有可移動的",
  ["Gather"] = "採集",
  ["Craft"] = "製造",
  ["Flip"] = "倒賣",
  ["Stock"] = "囤貨",
  ["%d groups"] = "%d 個群組",
  ["%d more groups have nothing to move at this bank"] = "另有 %d 個群組在這個銀行沒有可移動的物品",
  ["1 more group has nothing to move at this bank"] = "另有 1 個群組在這個銀行沒有可移動的物品",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "可移動 %d",
  ["All %d"] = "全部 %d",
  ["By value"] = "按價值",
  ["By name"] = "按名稱",
  ["No group or item matches your search."] = "沒有符合搜尋的群組或物品。",
  ["%d groups selected"] = "已選 %d 個群組",
  ["1 group selected"] = "已選 1 個群組",
  ["Clear the selection"] = "清除選擇",
  ["Moving to %s"] = "正在移至%s",
  ["Moving to your bags"] = "正在移至背包",
  ["Tick groups to move several at once"] = "勾選群組，一次移動多個",
  ["Worth about %s"] = "約值 %s",
  ["Stop moving"] = "停止移動",
  ["%d stacks into %s"] = "%d 組存入%s",
  ["1 stack into %s"] = "1 組存入%s",
  ["%d stacks into your bags"] = "%d 組取到背包",
  ["1 stack into your bags"] = "1 組取到背包",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = "，%d 個未顯示",
  ["Ready now"] = "現在可做",
  ["Prices are up"] = "價格上漲",
  ["For your crafts"] = "用於製作",
  ["Put away"] = "收起來",
  ["%d items sell above your usual price"] = "%d 種物品售價高於你的常規價",
  ["1 item sells above your usual price"] = "1 種物品售價高於你的常規價",
  ["Nothing sells above your usual price now"] = "目前沒有物品售價高於你的常規價",
  ["Reagents for the %d crafts in your queue"] = "製作佇列中 %d 次製作所需的材料",
  ["Reagents for the craft in your queue"] = "製作佇列中那次製作所需的材料",
  ["Your craft queue is empty"] = "製作佇列是空的",
  ["What you are not selling now, keeping what each group keeps"] = "現在不賣的東西，各群組保留的數量留在背包",
  ["Take out %s"] = "取出 %s",
  ["Take out %d stacks"] = "取出 %d 組",
  ["Take out 1 stack"] = "取出 1 組",
  ["Store %d stacks"] = "存入 %d 組",
  ["Store 1 stack"] = "存入 1 組",
  ["%d stacks"] = "%d 組",
  ["1 stack"] = "1 組",
  ["and %d more"] = "還有 %d 個",
  ["These sell above the usual price you set for their group."] = "這些物品的售價高於你為其群組設定的常規價。",
  ["Price per unit: now / usual"] = "單價：現價 / 常規價",
  ["Takes them out to your bags, ready for the Sell tab."] = "取到背包，可直接在出售頁上架。",
  ["What your craft queue needs that your bags lack, from this bank."] = "製作佇列需要而背包裡缺少的，從這個銀行取。",
  ["Per reagent: need / in bags / taken"] = "每種材料：需要 / 背包中 / 取出",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "不含售價高於常規價的物品和製作佇列需要的材料。",
  ["Carry to another realm"] = "帶到另一個伺服器",
  ["Put in"] = "存入",
  ["Make room"] = "騰出空間",
  ["Put back"] = "放回",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "把背包裡%s能收的每組物品都存進去（爐石除外），並記住它們，供放回使用。",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "從%s取回騰出空間放進去的物品。它們會放到背包裡有空位的地方，而不是原來的格子。",
  ["What Make room put away is in %s: switch to it to put it back."] = "騰出空間收起的物品在%s：切換到那裡才能放回。",
  ["Make room has put nothing away to bring back."] = "騰出空間還沒有收起任何物品，沒有可放回的。",
  ["Prices from the Companion, %s ago"] = "來自 Companion 的價格，%s前",
  ["What Make room put away is still in %s: put it back first."] = "騰出空間收起的物品仍在%s：請先放回。",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "較新版本的 GoldCap 儲存了騰出空間的記錄：請更新 GoldCap 後使用。",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap 還不知道這個角色的名字和伺服器，騰出空間無法記住收起了什麼。",
  ["GROUPS"] = "分組",
  ["ALL %d"] = "全部 %d",
  ["MY GROUPS %d"] = "我的分組 %d",
  ["MY GROUPS"] = "我的分組",
  ["Post goes through your groups only"] = "上架只依次處理你的分組",
  ["Post goes through %s only"] = "上架只依次處理 %s",
  ["Nothing left in this group"] = "這個分組已沒有剩餘道具",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "背包裡這個分組的道具都已上架。選擇全部可查看背包裡的其餘道具。",
  ["Nothing of this group is listed"] = "這個分組沒有在售的道具",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "這個分組的道具都沒有在拍賣。選擇全部可查看所有拍賣。",
  ["Posting your groups: %d of %d done"] = "正在上架你的分組：已完成 %d/%d",
  ["Posting %s: %d of %d done"] = "正在上架 %s：已完成 %d/%d",
  ["your default from Settings"] = "你在設定中的預設價",
  ["%s never posts under %s"] = "%s 從不低於 %s 上架",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "每件道具都以這個價格開始。分組底價照樣有效，低於你買入價的價格照樣顯示為紅色。",
  ["Sells here within a day"] = "本伺服器一天內售出",
  ["Sells here in about 1 day"] = "本伺服器約 1 天售出",
  ["Sells here in about %d days"] = "本伺服器約 %d 天售出",
  ["Sells on %s within a day"] = "%s 一天內售出",
  ["Sells on %s in about 1 day"] = "%s 約 1 天售出",
  ["Sells on %s in about %d days"] = "%s 約 %d 天售出",
  ["Sold once in 7 days"] = "7 天內售出 1 次",
  ["Sold %d times in 7 days"] = "7 天內售出 %d 次",
  ["after the 5% cut, if it sells at the region's price"] = "扣除 5% 手續費後，前提是按區域價格賣掉",
  ["a unit, at or under the group's price of %s"] = "單價，不高於分組價格 %s",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "來自你在 goldcap.gg 關注的分組。能否轉賣由你判斷。",
  ["Region price"] = "區域價格",
  ["Group's price"] = "分組價格",
  ["at or under the group's price. Click Buy to purchase"] = "不高於分組價格。按購買",
  ["price checked a moment ago. Whether it sells is your call"] = "價格剛剛核對過。能否賣掉由你決定",
  ["GoldCap is checking prices here"] = "GoldCap 正在這裡查價",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "拍賣場會把 GoldCap 的搜尋結果顯示在這個列表裡，所以它會自己變動。想自己使用這個列表，就搜尋、選擇一個分類或點擊星號。之後在你點擊自動或掃描之前，GoldCap 都不會再動它。",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "在這個面板上，自動會一輪又一輪地檢查它關注的物品。切換到商品，它會重新掃描商品市場。",
  ["Craft %d"] = "製造 %d",
  ["Crafting"] = "製造中",
  ["Crafting %s now. Wait for it to finish."] = "正在製造 %s。請等它完成。",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "現在依次製造 %d 次，使用專業視窗會選用的材料。移動會打斷。",
  ["Open %s to craft it here."] = "打開%s即可在這裡製造。",
  ["Open this recipe's profession to craft it here."] = "打開這個配方所屬的專業即可在這裡製造。",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "材料不夠製造一次。下方「缺少」列出了要準備的東西。",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "寄給分身",
  ["Postage"] = "郵資",
  ["Send all"] = "全部寄出",
  ["1 mail to 1 of your characters"] = "1 封郵件，寄給你的 1 個角色",
  ["%d mails to 1 of your characters"] = "%d 封郵件，寄給你的 1 個角色",
  ["%d mails to %d of your characters"] = "%d 封郵件，寄給你的 %d 個角色",
  ["%s to %s"] = "%s 寄給 %s",
  ["%s to %s in one mail"] = "%s 用一封郵件寄給 %s",
  ["%s, %s"] = "%s，%s",
  ["%s and %s"] = "%s和%s",
  ["%s. %d stacks."] = "%s。%d 組。",
  ["%s. 1 stack."] = "%s。1 組。",
  ["Sending 1 mail"] = "正在寄出 1 封郵件",
  ["Sending %d mails"] = "正在寄出 %d 封郵件",
  ["%s went to %s."] = "%s 已寄給 %s。",
  ["%s went to %s in one mail."] = "%s 已用一封郵件寄給 %s。",
  ["Sending %s to %s now."] = "正在把 %s 寄給 %s。",
  ["Mail %d of %d: %s to %s"] = "第 %d/%d 封：%s 寄給 %s",
  ["%d sent"] = "已寄出 %d",
  ["Nothing to send now"] = "現在沒有要寄的東西",
  ["Follow groups on goldcap.gg to send them to your alts here."] = "在 goldcap.gg 關注分組，就能在這裡把它們寄給分身。",
  ["Your groups have nothing in your bags beyond what they keep."] = "你的分組在背包裡沒有超出保留數量的東西。",
  ["Your groups in your bags"] = "背包裡的分組",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "金幣從不寄出，分組保留的數量留在背包裡。靈魂綁定的物品也會留下。每封郵件最多裝 12 組，所以大的分組會分成幾封寄出。",
  ["Keep %d"] = "保留 %d",
  ["Who sells it?"] = "誰來賣？",
  ["This character"] = "目前角色",
  ["Send"] = "寄出",
  ["Send to %s? Press again"] = "寄給 %s？再按一次",
  ["Sent"] = "已寄出",
  ["Sending"] = "寄送中",
  ["Next"] = "下一個",
  ["Choose who it goes to, once. GoldCap remembers."] = "選一次寄給誰，GoldCap 會記住。",
  ["This character sells them, so they stay."] = "目前角色負責賣，所以留著。",
  ["Nothing to send beyond what it keeps."] = "除了保留的數量，沒有要寄的。",
  ["Bound to you: a mail cannot take it."] = "已綁定：無法用郵件寄出。",
  ["Can still be refunded: a mail would end that, so it stays."] = "仍可退款：寄出會失去退款，所以留著。",
  ["Who sells %s?"] = "誰來賣 %s？",
  ["Your characters on this realm"] = "你在本伺服器的角色",
  ["Type a name"] = "輸入名字",
  ["Nobody yet"] = "暫不指定",
  ["gets %s"] = "收 %s",
  ["seen today"] = "今天上線",
  ["seen yesterday"] = "昨天上線",
  ["seen %d days ago"] = "%d 天前上線",
  ["Name or Name-Realm"] = "名字或名字-伺服器",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "如果名字不是你的角色，寄出第一封郵件前會確認一次。",
  ["Type a character name"] = "請輸入角色名",
  ["Mail goes only to a character on this realm or a connected one."] = "郵件只能寄給本伺服器或連結伺服器的角色。",
  ["Mail goes only to a character of your faction."] = "郵件只能寄給同陣營的角色。",
  ["Don't send this group"] = "不寄出此分組",
  ["Send this group again"] = "重新寄出此分組",
  ["Not sent"] = "不寄出",
  ["Not sent from this realm."] = "此伺服器不寄出。",
  ["Show 1 group not sent"] = "顯示 1 個不寄出的分組",
  ["Show %d groups not sent"] = "顯示 %d 個不寄出的分組",
  ["Hide the groups not sent"] = "隱藏不寄出的分組",
  ["Every group here is set not to be sent."] = "這裡的所有分組都已設為不寄出。",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] = "信箱沒有回應。請檢查背包和寄送郵件分頁。",
  ["Stopped: something is on your cursor."] = "已停止：游標上有東西。",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "背包沒有空位可拆分%s，所以留下的數量會多於保留數。",
  ["The split did not show up in your bags in time and was put back."] = "拆分出的部分沒有及時出現在背包裡，已放回原處。",
  ["Stopped: the Send Mail tab already holds items."] = "已停止：寄送郵件分頁裡已有物品。",
  ["Stopped: %s would not go into the mail."] = "已停止：%s 放不進郵件。",
  ["Stopped."] = "已停止。",
  ["The Send Mail tab was closed."] = "寄送郵件分頁已關閉。",
  ["Sent 1 mail."] = "已寄出 1 封郵件。",
  ["Sent %d mails."] = "已寄出 %d 封郵件。",
  ["The mail to %s did not go."] = "寄給 %s 的郵件沒有寄出。",
  ["Postage is %s and this character has %s."] = "郵資為 %s，這個角色有 %s。",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "你的其他角色各自啟用 GoldCap 登入一次後，就會顯示在這裡。",
  ["Disenchant"] = "分解",
  ["Disenchant next"] = "分解下一件",
  ["Now"] = "目前",
  ["Mats pay more: about %s against %s from a vendor."] = "材料更值錢：約 %s，賣給商人 %s。",
  ["A vendor pays more: %s against about %s in mats."] = "賣給商人更值錢：%s，材料約 %s。",
  ["GoldCap learns what this gives the first time."] = "GoldCap 會在第一次分解時記下它給什麼。",
  ["GoldCap has no price yet for what this gives."] = "GoldCap 還沒有它所給材料的價格。",
  ["The auction house pays more: %s after its cut."] = "拍賣場更值錢：扣除手續費後 %s。",
  ["Disenchanting"] = "分解中",
  ["One press, one item. A key works too: %s, GoldCap, %s."] = "按一次，分解一件。也可以用按鍵：%s，GoldCap，%s。",
  ["You get about"] = "預計獲得",
  ["Got so far"] = "目前已獲得",
  ["GoldCap learns what these give as you disenchant."] = "你分解時，GoldCap 會記下它們給什麼。",
  ["In this order"] = "按此順序",
  ["Mats"] = "材料",
  ["Never disenchant this"] = "永不分解",
  ["Left out: the auction house pays more"] = "未列入：拍賣場更值錢",
  ["Left out: a vendor pays more"] = "未列入：賣給商人更值錢",
  ["Mats: about %s"] = "材料：約 %s",
  ["Vendor %s, mats about %s"] = "商人 %s，材料約 %s",
  ["Disenchant anyway"] = "仍然分解",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "材料是你親自分解這類物品所得，按今天的價格計算。永遠不會列入：裝備設定中的物品、還能退還或交易的物品、你關注的分組裡的物品，以及你保留的物品。點擊一行即可把該物品排到下一個分解。右鍵點擊一行即可保留該物品。",
  ["Nothing in your bags to disenchant."] = "背包裡沒有可分解的物品。",
  ["Worth disenchanting: %d"] = "值得分解：%d",
  ["Not learned yet: %d"] = "尚未學到：%d",
  ["The auction house pays more: %d"] = "拍賣場更值錢：%d",
  ["A vendor pays more: %d"] = "賣給商人更值錢：%d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "交易面板",
  ["Disenchant (%d)"] = "分解 (%d)",
  ["Hide this button"] = "隱藏此按鈕",
  ["Click for GoldCap. Drag to move it."] = "點擊開啟 GoldCap。拖曳可移動它。",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "小地圖旁的 GoldCap 按鈕已隱藏。輸入 /gc minimap 可重新顯示。",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] = "現在沒有值得分解的：下面的都是賣給商人更值錢。",
  ["Nothing worth disenchanting now: everything below sells for more."] = "現在沒有值得分解的：下面的都是賣掉更值錢。",
  ["This character does not know Disenchant."] = "這個角色不會分解。",
  ["item level %d"] = "物品等級 %d",
  ["%s, next"] = "%s，下一個",
  ["%s, AH pays more"] = "%s，拍賣場更值錢",
  ["%s, vendor pays more"] = "%s，賣給商人更值錢",
  ["kept"] = "已保留",
  ["cannot be disenchanted"] = "無法分解",
  ["not learned yet"] = "尚未學到",
  ["no price yet"] = "尚無價格",
  ["Kept: 1 item"] = "已保留：1 件物品",
  ["Kept: %d items"] = "已保留：%d 件物品",
  ["Show"] = "顯示",
  ["Never disenchanted"] = "永不分解",
  ["Disenchant it again"] = "重新分解",
  ["GoldCap could not disenchant these"] = "GoldCap 無法分解這些物品",
  ["Try again"] = "重試",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] = "取消這批並損失押金 %s。再按一次確認",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] = "取消損失的押金可能多於重新上架賺回的。先保留",
  ["deposit"] = "押金",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "押金 %s",
  ["deposit outweighs the gain"] = "押金高於收益",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "該物品只能以整銀上架。請設定不含銅的價格",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "價格來自你%s前的掃描和 Companion %s前的資料",
  ["Prices from your scan %s ago"] = "價格來自你%s前的掃描",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "商人出售的材料，在你打開該商人後就會有價格。",
  ["An auction house price needs at least %d listed."] =
    "拍賣場價格需要至少 %d 件在售。",
  ["Sell for at least %s each to break even."] =
    "每件至少賣 %s 才能保本。",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "已上架足夠",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "反覆退回",
  ["Earns under %s"] = "收益低於 %s",
  ["Raise: next price is %d%% higher"] = "提價：下一個價格高 %d%%",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "已上架的 %d 件約夠 %d 小時的銷量。點擊上架會再上架 %d 件。",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "已上架的夠多了。再按一次上架，仍可上架你的物品",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] = "此處約 %d 件會在 %d 小時內售出。",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "過去 %d 天內這裡無人購買。先上架 1 件試探價格。",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] = "過去一天內這裡無人購買。先上架 1 件試探價格。",
  ["Sells about %s a day here"] = "此處每天約售出 %s 件",
  ["No sales here in %d days"] = "此處 %d 天無銷售",
  ["No sales here in the last day"] = "此處過去一天無銷售",
  ["24 h: about %s sell a day here."] = "24 小時：此處每天約售出 %s 件。",
  ["24 h: came back unsold %d times at %d h."] = "24 小時：已 %d 次未售出退回（上架 %d 小時）。",
  ["Deposit %s instead of %s, returned when it sells."] = "押金 %s（原為 %s），售出後退還。",
  ["Post slow sellers for 24 h"] = "滯銷物品上架 24 小時",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "未選擇時長且沒有分組規則時，每次上架賣不出一件、或已兩次未售出退回的物品將上架 24 小時。",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "帶有後綴（如「巨熊」）的武器和護甲一律如此。",
  ["Came back unsold %d times since its last sale."] = "自上次售出後已 %d 次未售出退回。",
  ["Came back unsold once since its last sale."] = "自上次售出後已 1 次未售出退回。",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "攻擊強度",
  ["Attack power, crit and dodge"] = "攻擊強度、致命一擊和閃躲",
  ["Health while you level"] = "升級期間的生命力",
  ["Mana and spell crit"] = "法力和法術致命一擊",
  ["Health and mana back between fights"] = "戰鬥之間恢復生命力和法力",
  ["Less damage from hits"] = "減少受到的攻擊傷害",
  ["From Equip lines"] = "來自「裝備：」效果",
  ["Spell damage and healing"] = "法術傷害和法術治療",
  ["The weapon's damage per second"] = "武器的每秒傷害",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "主手：約等於 14 點攻擊強度。副手減半。槍械、弓和投擲武器只計算屬性",
  ["Main hand, about 14 attack power"] = "主手：約等於 14 點攻擊強度",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "弓、槍械或弩：約等於 14 點攻擊強度。近戰武器幾乎不計",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "魔杖的每秒傷害。法杖或匕首只計算屬性",
  ["Cat and bear forms do not use it, so it counts for nothing"] = "獵豹形態和熊形態不使用它，所以不計",
  ["%s · level %d"] = "%s · %d 級",
  ["Scan %s ago"] = "%s 前掃描",
  ["Scan again to read each version's own stats."] = "重新掃描以讀取每個版本各自的屬性。",
  ["Mount at 40"] = "40 級坐騎",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] = "GoldCap 推薦：你的金幣買得起的最強組合中的一件",
  ["How HERO works"] = "HERO 使用說明",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "打開 BUY，在拍賣場裡買下清單。「選擇屬性」決定 HERO 尋找什麼。",
  ["HERO: gear upgrades for your character from the auction house"] = "HERO：在拍賣場為你的角色找裝備升級",
  ["Open BUY"] = "打開 BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "拍賣場上暫時沒有你身上的金幣買得起的裝備。",
  ["What counts for a %s"] = "%s看重的屬性",
  ["The list changes as you type"] = "清單隨輸入即時變化",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "力量、敏捷、攻擊強度和每秒傷害來自你的角色，會隨著升級和換裝變化。改動任一數字後，你的數值會一直保留，直到重置。",
  ["Sword, mace, fist"] = "劍、錘、拳套",
  ["Dagger"] = "匕首",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "取決於主手武器。背刺需要匕首。",
  ["Reset to %s"] = "恢復%s預設值",
  ["Gold for your mount"] = "為坐騎存金幣",
  ["Riding at level 40"] = "40 級起可學騎術",
  ["Gold you carry"] = "身上的金幣",
  ["Your bags"] = "你的背包",
  ["Each stack at the better of a vendor and the AH"] = "每組按商人價與拍賣場價中較高者計算",
  ["%d items fetch more on the AH"] = "在拍賣場更值錢的物品：%d 件",
  ["%s more than a vendor pays"] = "比賣給商人多 %s",
  ["The upgrade on your list leaves %s toward it."] = "買下清單中的這件升級後，還剩 %s 用於坐騎。",
  ["The %d upgrades on your list leave %s toward it."] = "買下清單中的 %d 件升級後，還剩 %s 用於坐騎。",
  ["Riding cost"] = "坐騎費用",
  ["%s at the trainer. Type your own after a discount."] = "訓練師處為 %s。有折扣時請填寫你自己的價格。",
  ["Share in chat"] = "分享到聊天",
  ["Upgrades"] = "裝備升級",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "選擇屬性",
  ["%d-day median price"] = "%d天中位價",
  ["%d min ago"] = "%d 分鐘前",
  ["%d h ago"] = "%d 小時前",
  ["%d of %d sold · %d left"] = "已售 %d / %d · 剩餘 %d",
  ["%d listed · none sold yet"] = "在售 %d · 尚未售出",
  ["SOLD SO FAR"] = "已售出",
  ["nothing yet"] = "暫無",
  ["one sale"] = "1 筆售出",
  ["%d sales"] = "%d 筆售出",
  ["SOLD OUT %d"] = "已售罄 %d",
  ["all %d sold · money in your mailbox"] = "%d 個全部售出 · 金幣在郵箱裡",
  ["all %d sold · money arrives in %d min"] = "%d 個全部售出 · 金幣 %d 分鐘後到郵箱",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "%d 個全部售出，得 %s · 成本 %s · 金幣在郵箱裡",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "%d 個全部售出，得 %s · 成本 %s · 金幣 %d 分鐘後到郵箱",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "自上次查看 · 售出 1 筆",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "自上次查看 · 售出 %d 筆",
  ["%s waiting in your mailbox"] = "%s 在郵箱裡等你",
  ["%s on its way to your mailbox"] = "%s 正在送往郵箱",
  ["Waiting in your mailbox"] = "在郵箱裡等你",
  ["On its way to your mailbox"] = "正在送往郵箱",
  ["%s profit on %d of %d sales"] = "利潤 %s（%d / %d 筆有成本）",
  ["+%d more"] = "另 +%d 項",
  ["STILL ON THE AH %s after the 5%% cut"] = "仍在拍賣場 %s（扣除 5%% 手續費後）",
  ["Sold-out lots leave once you open the mail"] = "打開郵件後，已售罄的拍賣會消失",
  ["%s listed"] = "%s 件在售",
  ["%s too pricey"] = "貴了 %s",
  ["%s · CHECKED %s AGO"] = "%s · %s前檢查",
  ["%s · CHECKED LIVE %s AGO"] = "%s · %s前即時檢查",
  ["AH %s"] = "拍賣場 %s",
  ["AH VALUE"] = "拍賣場價值",
  ["BUY LESS"] = "少買一些",
  ["CLICK"] = "點擊",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "此角色需要 %s",
  ["NEEDS GOLD"] = "金幣不足",
  ["NOT CHECKED YET"] = "尚未檢查",
  ["Over your limit by"] = "超出你的上限",
  ["RARE FIND"] = "稀有發現",
  ["RETURN"] = "報酬率",
  ["RMB"] = "右鍵",
  ["SAFE"] = "安全",
  ["SAFE · LIVE %s AGO"] = "安全 · %s前即時",
  ["SELLS PER DAY"] = "每日售出",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "最便宜的售價 %s。只有低於 %s 才划算，即拍賣場價值的 %d%%（%s）。",
  ["The cheapest costs %s. It's a deal only under %s."] = "最便宜的售價 %s。只有低於 %s 才划算。",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] = "最便宜的售價 %s。只有低於 %s 才划算；商人收購價 %s。",
  ["VENDOR PAYS"] = "商人收購",
  ["WATCHING"] = "關注中",
  ["WON'T BUY"] = "不買",
  ["YOU PAY"] = "你支付",
  ["YOUR CALL"] = "由你決定",
  ["You make"] = "你能賺",
  ["You make about"] = "你大約能賺",
  ["cheapest %s"] = "最低 %s",
  ["limit %s"] = "上限 %s",
  ["open details"] = "開啟詳情",
  ["resale speed unknown"] = "轉售速度未知",
  ["stop watching"] = "取消關注",
  ["try it on"] = "試穿",
  ["unknown"] = "未知",
  ["vendor %s"] = "商人 %s",
  ["watch it"] = "關注",
  ["your limit %s"] = "你的上限 %s",
  ["your limit %s · nothing under it"] = "你的上限 %s · 無更低",
  ["ALL"] = "全部",
  ["ALL %s"] = "全部 %s",
  ["CHEAPEST LISTINGS"] = "最便宜的掛單",
  ["COMMODITY"] = "商品",
  ["COMMODITY · %s LISTED"] = "商品 · %s 件在售",
  ["HIDE ITEM"] = "隱藏",
  ["HIDE THIS ITEM"] = "隱藏此物品",
  ["ITEM · %s LISTED"] = "物品 · %s 件在售",
  ["SHOW THIS ITEM AGAIN"] = "重新顯示",
  ["STOP WATCHING"] = "取消關注",
  ["WATCH FOR UNDER %s"] = "關注低於 %s",
  ["WATCH THIS ITEM"] = "關注此物品",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "全選",
  ["Untick all"] = "全部取消",
  ["Tick the flips to buy"] = "勾選要買的物品",
  ["ADD %d TO BUY"] =
    "將 %d 樣加入 BUY",
  ["herbs, ore, potions"] = "草藥、礦石、藥水",
  ["gear, pets, recipes"] = "裝備、寵物、配方",
  ["buy there, sell here"] = "那邊買，這邊賣",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "黑水灣拍賣場 · 藏寶海灣、加基森、永望鎮",
  ["Blackwater flips"] =
    "黑水灣倒賣",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "黑水灣：藏寶海灣、加基森和永望鎮的中立拍賣場比你陣營的拍賣場賣得便宜的東西。在那裡買，回本陣營上架。",
  ["BLACKWATER"] =
    "黑水灣",
  ["SELLS FOR"] =
    "成交價",
  ["now from %s"] =
    "現價 %s 起",
  ["none listed now"] =
    "目前無人上架",
  ["home buys about %s a day"] =
    "本陣營每天約賣 %s 件",
  ["%d ticked"] =
    "已勾選 %d 樣",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "扣除 5%% 手續費後，按本陣營實際成交價計算",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "黑水灣價格更新於 %s。輸入 /reload 載入最新價格。",
  ["Your scan of Blackwater, %s ago."] =
    "你在 %s前掃描了黑水灣。",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "黑水灣的掃描中斷了，沒有儲存。需保持 GoldCap 視窗開啟約 20 秒。",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "你在 %s前掃描了黑水灣：新增 %d 樣，賣光 %d 樣（自 %s 起）。",
  ["Home prices up to %s old"] =
    "本陣營價格最早為 %s前",
  ["for %d, after the 5%% cut"] =
    "共 %d 件，扣除 5%% 手續費後",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "只買 %d 件：本陣營每天約賣 %s 件，而且還有別的賣家。",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "只買 %d 件：同一物品 GoldCap 最多占 %d 個背包格。",
  ["AT BLACKWATER"] =
    "在黑水灣",
  ["Pay at most"] =
    "買價不超過",
  ["You spend"] =
    "你花費",
  ["AT HOME"] =
    "在本陣營",
  ["Cheapest now"] =
    "目前最低價",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "這個面板需要物品在本陣營的成交價。goldcap.gg 會透過 GoldCap Companion 送來。",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "還沒有黑水灣的價格。Companion 會從 goldcap.gg 帶來：等它下次同步後輸入 /reload。",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "目前黑水灣沒有值得帶回本陣營的東西。",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "這裡是中立的黑水灣拍賣場。GoldCap 會為「黑水灣」面板讀取這裡，並與你陣營的價格分開保存。",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "這些價格已過去 %s。Companion 會從 goldcap.gg 帶來新價格。",
  ["to buy it all: %s"] =
    "全部買下：%s",
  ["They go to BUY as the list %s"] =
    "以清單 %s 加入 BUY",
  ["YOU MAKE"] =
    "你能賺",
  ["YOU SPEND"] =
    "你花費",
  ["Sells from %d%% of listings"] =
    "%d%% 的上架成交",
  ["%d%% of listings sell"] =
    "%d%% 上架成交",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "僅僅便宜的低於此品質的物品不會出現在 DEALS 中。低於商人收購價的、你的價格、你關注的分組和已置頂的物品仍會顯示。",
  ["Poor"] = "粗糙",
  ["Common"] = "普通",
  ["Uncommon"] = "優秀",
  ["Rare"] = "精良",
  ["Epic"] = "史詩",
  ["You already hold %d"] = "你已持有 %d 個",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "交易 %s",
  ["%s items"] = "%s 件物品",
  ["Your prices: %s"] = "你的價格：%s",
  ["batch %s of %s"] = "批次 %s/%s",
  ["next round in %s s"] = "%s 秒後下一輪",
  ["Without a proven price too"] =
    "也顯示無可靠價格的",
  ["Estimated from other markets"] =
    "依其他市場估算",
  ["No estimate"] =
    "無估價",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "約 %s，來自 %d 筆成交：本服 %d，%d %s，其他伺服器 %d",
  ["About %s from %d sales: %d here, %d %s"] =
    "約 %s，來自 %d 筆成交：本服 %d，%d %s",
  ["About %s from %d sales on other servers"] =
    "約 %s，來自其他伺服器 %d 筆成交",
  ["About %s from %s's sales"] =
    "約 %s，依據%s的成交",
  ["about +%s"] =
    "約 +%s",
  ["%d here at %s"] =
    "本服 %d 筆，%s",
  ["%d listed here, none sold this week"] =
    "本服上架 %d，本週無成交",
  ["Not seen on your auction house"] =
    "你的拍賣場未見此物",
  ["At today's cheapest lot %s: %s"] =
    "依今日最低價 %s：%s",
  ["Sold %d times: %s"] =
    "成交 %d 次：%s",
  ["Sells for %s in %s"] =
    "售價 %s（%s）",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "賣不掉時：分解約 %s，賣店 %s",
  ["If it does not sell: vendor %s"] =
    "賣不掉時：賣店 %s",
  ["Alliance"] =
    "聯盟",
  ["Horde"] =
    "部落",
  ["Your version (%d) sold %d times this week, about %s"] =
    "你的版本（%d）本週成交 %d 次，約 %s",
  ["Your version sold %d times this week, about %s"] =
    "你的版本本週成交 %d 次，約 %s",
  ["Your version (%d) did not sell this week"] =
    "你的版本（%d）本週無成交",
  ["Your version did not sell this week"] =
    "你的版本本週無成交",
  ["The game did not say which version you make"] =
    "遊戲沒有告知你製作的版本",
  ["No sales this week"] =
    "本週無成交",
  ["Sale prices by version come with the Companion"] =
    "依版本的成交價隨 Companion 提供",
  ["Quality %d (%d) sells for %s"] =
    "品質 %d（%d）售價 %s",
  ["Quality %d sells for %s"] =
    "品質 %d 售價 %s",
  ["Sold %d times this week, item level %d"] =
    "本週成交 %d 次，物品等級 %d",
  ["Sold %d times this week"] =
    "本週成交 %d 次",
  ["Sold for"] =
    "成交價",
  ["%d sales this week, item level %d"] =
    "本週成交 %d 次，物品等級 %d",
  ["Sold %d times this week, about %s"] =
    "本週成交 %d 次，約 %s",
  ["This version (%d) did not sell this week"] =
    "此版本（%d）本週無成交",
  ["Listed across the region, every version"] =
    "全區域上架，所有版本",
  ["Version %s"] =
    "版本 %s",
  ["Auction house deals, selling and your gold in one window."] =
    "拍賣場優惠、出售和你的金幣，盡在一個視窗。",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "它的設定在它自己的視窗裡，下方的按鈕可以開啟這個視窗。輸入 /gc sniper 也能開啟或關閉它。",
  ["Open GoldCap"] =
    "開啟 GoldCap",
  ["Not bound"] =
    "未綁定",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "可在遊戲的按鍵設定中，GoldCap 分類下變更。",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] = "低於常規價格，SELL 將以 %s 上架。按購買",
  ["buy at %s or less, usual price %s"] = "%s 或更低時買入，常規價格 %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "以 %s 或更低買入：goldcap.gg 的策略「藍色和紫色裝備」以低於常規價格 %s 買入這件裝備，一次一件，SELL 會將其上架 24 小時。扣除 5%% 手續費和押金後，這筆購買約賺 %s。",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "在 SELL 以 %s 上架 24 小時，扣除 5%% 手續費和押金",
  ["held %d of %d days"] = "已持有 %d/%d 天",
  ["held %d days: sell it at market"] = "已持有 %d 天：按市價賣出",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "新",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "點擊：依進入面板的時間，最新的列排在最前。再點一次：恢復平常的順序。",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "「新」標記本次打開拍賣場後、在面板最初那批列之後進入面板的列，在你的螢幕上顯示滿一分鐘後消失。",
  ["Nothing on the auction house fits %d%% of your gold yet."] = "拍賣場上暫時沒有你身上 %d%% 的金幣買得起的裝備。",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Forever Leveling BiS 依你的專精（%s）和等級設定屬性權重。專精和權重請在它裡面修改：/bis",
  ["%s Forever Leveling BiS score"] = "Forever Leveling BiS 評分 %s",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS 這次沒有給出你裝備的評分，在它給出之前使用 GoldCap 的權重。",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "仍然購買",
  ["%d past your limit, the dearest at %s."] = "超出你的上限 %d 個，最貴的單價 %s。",
  ["Past your limit. Click %s to buy."] = "已超出你的上限。點擊「%s」購買。",
  ["Set the amount to every unit up to %s: %s."] = "數量設為 %s 及以下的全部：%s。",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "買完後下一個掛單是 %s。比它便宜 1 銅掛出，這 %d 個可賺 %s。",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "銷量",
  ["under 1 a day"] = "每天不到 1 個",
  ["~%s a day"] = "每天約 %s 個",
  ["%d%% of lots sell"] = "%d%% 的掛單賣出",
  ["%s up"] = "在售 %s",
  ["THE PRICE"] = "價格",
  ["HOW IT SELLS"] = "銷售情況",
  ["LAST 7 DAYS"] = "最近7天",
  ["your price: above every day"] = "你的價格：高於每一天",
  ["your price: below every day"] = "你的價格：低於每一天",
  ["your price: at or below every day"] = "你的價格：不高於任何一天",
  ["your price: above %d of %d days"] = "你的價格：高於%d天（共%d天）",
  ["Green: that day it sold for your price or more."] = "綠色：當天以你的價格或更高價格售出。",
  ["off the scale"] = "超出範圍",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "遠高於其他每一天：很可能是到期下架的拍賣品，而不是成交。不計入折線。",
  ["steady"] = "大致持平",
  ["up %d%%"] = "上漲%d%%",
  ["down %d%%"] = "下跌%d%%",
  ["sold for %s"] = "售價%s",
  ["no sales"] = "無成交",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "綠色：當天的價格足以支付這件拍賣品和拍賣場5%的手續費。",
  ["This version sells for"] = "此版本售價",
  ["Sells for"] = "售價",
  ["each"] = "每個",
  ["half of its %s sales this week went higher"] = "本週 %s 筆成交中一半價格更高",
  ["its one sale this week"] = "本週唯一一筆成交",
  ["%s (any)"] = "%s（全部）",
  ["every version, middle of the week"] = "所有版本，本週中位",
  ["A vendor pays"] = "商人收購價",
  ["if it does not sell"] = "賣不出去時",
  ["Sold this week"] = "本週售出",
  ["Sold in %d days"] = "%d 天內售出",
  ["Listings that sell"] = "成交的掛單",
  ["Listed now"] = "目前在售",
  ["this is the only one"] = "僅此一件",
  ["this one is the cheapest"] = "這件最便宜",
  ["%s listed across all versions"] = "所有版本共 %s 件",
  ["requires %d"] = "需要等級 %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "每小時金幣按商人價格計算金錢和物品。",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "每小時金幣按拍賣場扣除手續費後的價格計算金錢和物品。",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "每小時金幣按商人和拍賣場中較高的價格計算金錢和每件物品。",
  ["Farming now: %s, %s an hour."] =
    "正在刷：%s，每小時 %s。",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "正在刷：%s。刷滿 5 分鐘後顯示每小時金幣。",
  ["Last farm: %s, %s an hour."] =
    "上次刷：%s，每小時 %s。",
  ["Last farm: %s, too short for gold an hour."] =
    "上次刷：%s，時間太短，無法算出每小時金幣。",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "金錢 %s。物品：商人 %s，拍賣場扣除手續費後 %s。",
  ["%d items have no AH price yet: scan the auction house."] =
    "%d 件物品還沒有拍賣場價格：請掃描拍賣場。",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "最佳拾取：%s。",
  ["Where: %s."] =
    "地點：%s。",
  ["Type /gc farm reset to start a new session."] =
    "輸入 /gc farm reset 開始新的紀錄。",
  ["The next loot starts a new farm session."] =
    "下一次拾取將開始新的刷金紀錄。",
  ["No farm session yet: your next loot starts one."] =
    "還沒有刷金紀錄：你的下一次拾取會開始一次。",
  ["LOOT"] =
    "拾取",
  ["On the AH after its cut"] =
    "拍賣場扣除手續費後",
  ["FARMING NOW"] =
    "正在刷",
  ["LAST FARM"] =
    "上次刷",
  ["%s an hour"] =
    "每小時 %s",
  ["%s in %s"] =
    "%s，用時 %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "目前 %s：5 分鐘後顯示每小時金幣",
  ["Time farmed"] =
    "刷金時間",
  ["Coin"] =
    "金錢",
  ["Items at a vendor"] =
    "物品（商人價）",
  ["Items on the AH after its cut"] =
    "物品（拍賣場扣除手續費後）",
  ["Gold an hour"] =
    "每小時金幣",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "顯示卡片所需的單件最低價值，按商人或扣除手續費後的拍賣場價格計算。可輸入 50s 或 1g。",
  ["AH"] =
    "拍賣場",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "每件物品按商人和扣除手續費後的拍賣場中較高的價格、按商人價格，或按扣除手續費後的拍賣場價格計算。金錢始終計入。",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "你的刷金：FARM 分頁，mini 開啟遊戲內小視窗，reset 重新開始",
  ["Farm window"] =
    "刷金視窗",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "刷金時顯示每小時金幣的遊戲內小視窗。可拖到任意位置；點視窗上的 + 顯示更多。也可用 /gc farm mini 開關。",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "刷金視窗已隱藏。用 /gc farm mini 或小地圖按鈕可以重新開啟。",
  ["%s earned"] =
    "已賺 %s",
  ["Paused"] =
    "已暫停",
  ["Bags"] =
    "背包",
  ["%d free"] =
    "空 %d 格",
  ["Bags full"] =
    "背包已滿",
  ["Open FARM"] =
    "打開 FARM",
  ["Show more"] =
    "顯示更多",
  ["Show less"] =
    "顯示更少",
  ["Hide"] =
    "隱藏",
  ["About your usual %s"] =
    "與平時相當（%s）",
  ["%d%% over your usual %s"] =
    "比平時多 %d%%（%s）",
  ["%d%% under your usual %s"] =
    "比平時少 %d%%（%s）",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "從 TSM 遷移",
  ["TSM profile: %s"] =
    "TSM 設定檔：%s",
  ["Change profile"] =
    "換一個設定檔",
  ["Groups"] =
    "群組",
  ["Items"] =
    "物品",
  ["Operations"] =
    "作業",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "每個群組都會變成一個 BUY 清單。每件物品都帶上它在「購買」中的補貨數量，以及「購買」或「狙擊」中的最高價格，作為 GoldCap 為一件物品支付的上限。",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "上次遷移的清單：%d。它們會被更新，不會再建立一次。",
  ["Can't be moved: %d"] =
    "無法遷移：%d",
  ["Battle pets: %d"] =
    "戰鬥寵物：%d",
  ["Items GoldCap cannot read: %d"] =
    "GoldCap 讀不懂的物品：%d",
  ["Crafting operations: %d"] =
    "「製造」作業：%d",
  ["Mailing operations: %d"] =
    "「郵務」作業：%d",
  ["Vendoring operations: %d"] =
    "「供應」作業：%d",
  ["Warehousing operations: %d"] =
    "「倉儲」作業：%d",
  ["Other TSM operations: %d"] =
    "其他 TSM 作業：%d",
  ["Auctioning operations after the first in a group: %d"] =
    "群組中第一個之後的「拍賣」作業：%d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "以公式寫成的「拍賣」最低價格：%d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap 也會為 goldcap.gg 保留一份你的群組及其「拍賣」設定的副本，在你下次 /reload 時儲存。",
  ["Make BUY lists"] =
    "建立 BUY 清單",
  ["Asking TSM for prices: %d of %d"] =
    "正在向 TSM 詢價：%d / %d",
  ["BUY lists made: %d"] =
    "已建立的 BUY 清單：%d",
  ["BUY lists updated: %d"] =
    "已更新的 BUY 清單：%d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "TSM 沒有價格的物品：%d。BUY 對它們使用自己的價格上限。",
  ["TSM is not loaded."] =
    "TSM 未載入。",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM 尚未載入完畢，請稍後再試。",
  ["This TSM profile has no groups with items."] =
    "此 TSM 設定檔中沒有含物品的群組。",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "法術治療量",
  ["Ranged attack power from Equip lines"] = "來自「裝備：」效果的遠程攻擊強度",
  ["Attack power in cat and bear forms"] = "獵豹和熊形態下的攻擊強度",
  ["Chance to crit with melee and ranged attacks"] = "近戰和遠程攻擊的致命一擊機率",
  ["Chance to hit with melee and ranged attacks"] = "近戰和遠程攻擊的命中機率",
  ["Chance to crit with spells"] = "法術致命一擊機率",
  ["Chance to hit with spells"] = "法術命中機率",
  ["Mana every 5 seconds, even while casting"] = "每5秒恢復法力，施法時也有效",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] = "受到的命中和致命一擊更少，閃躲、招架和格擋更多",
  ["Chance to dodge an attack"] = "閃躲攻擊的機率",
  ["Chance to parry an attack"] = "招架攻擊的機率",
  ["Chance to block with a shield"] = "用盾牌格擋的機率",
  ["Damage a shield block stops"] = "盾牌格擋擋下的傷害",
  ["Damage of spells of this school only"] = "僅限該系法術的傷害",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "近戰",
  ["ranged"] = "遠程",
  ["caster"] = "法系",
  ["healer"] = "治療",
  ["tank"] = "坦克",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "這些權重來自你的角色及其專精%s，按%s計算。角色升級、更換裝備或分配天賦點時會改變。修改某個數字後，你的數值會一直保留，直到重設。",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "這些權重來自你的角色，按%s計算。角色升級、更換裝備或分配天賦點時會改變。修改某個數字後，你的數值會一直保留，直到重設。",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "按專精%s、%s評估裝備，這是你的選擇。",
  ["Weighing gear for %s, as %s: no talent points spent yet."] = "按專精%s、%s評估裝備：還沒有分配天賦點。",
  ["Weighing gear for %s, as %s, from your talents."] = "根據你的天賦，按專精%s、%s評估裝備。",
  ["Unknown spec %s. Use one of: %s"] = "未知的專精%s。請使用以下之一：%s",
  ["Unknown role %s. Use one of: %s"] = "未知的職責%s。請使用以下之一：%s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "還沒有儲存的權重。用 /gc weights save <名稱> 儲存目前權重",
  ["Saved weights: %s"] = "已儲存的權重：%s",
  ["Saved these weights as %s."] = "已將這些權重儲存為%s。",
  ["No saved weights named %s."] = "沒有名為%s的已儲存權重。",
  ["Using your weights %s."] = "正在使用你的權重%s。",
  ["%d of %d slots"] = "已評估 %d / %d 個部位",
  ["%d upgrades for %s"] = "%d 件升級，共 %s",
  ["%s left of the budget"] = "預算剩餘 %s",
  ["%s over the budget"] = "超出預算 %s",
  ["%s points"] = "%s 分",
  ["Add %d to BUY list"] = "將 %d 件加入 BUY 清單",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "加入 BUY 清單會把你的預算能買到的最強組合放進清單。頂部的百分比決定它可以花掉你多少金幣。",
  ["Already yours: equip it, it costs nothing."] = "已經是你的：裝備它，不花錢。",
  ["Best set for your gold"] = "你的金幣能買的最佳套裝",
  ["Your set"] = "你的套裝",
  ["Better ones need level %d: %d levels to go."] = "更好的裝備需要 %d 級：還差 %d 級。",
  ["Better ones need level %d: one level to go."] = "更好的裝備需要 %d 級：還差 1 級。",
  ["Costs more than your budget."] = "超出你的預算。",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "每個部位在其組別評估完成後填入，每幀只佔幾毫秒。繼續遊戲：不會卡頓，關閉 HERO 即停止。",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "這裡所有升級都超出你的預算：最便宜的是 %s。",
  ["Fits your budget, but the set spends it on stronger buys."] = "在預算之內，但套裝把預算花在了更強的購買上。",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap 不評估飾品、襯衣和外袍的效果。",
  ["In the best set for your gold."] = "屬於你的金幣能買的最佳套裝。",
  ["In your bags:"] = "在你的背包中：",
  ["On your BUY list"] = "已在你的 BUY 清單上",
  ["On your BUY list, not a pick now"] = "在你的 BUY 清單上，但現在不是推薦",
  ["One upgrade for %s"] = "1 件升級，共 %s",
  ["Over budget"] = "超出預算",
  ["Points"] = "分數",
  ["Score"] = "評分",
  ["Slot"] = "部位",
  ["Still weighing this slot."] = "這個部位仍在評估中。",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "這一排顯示你每個部位穿著的裝備。部位下方的數字：拍賣場有更好的。把滑鼠移到部位上可以看到沒有推薦的原因。",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "勾選一列把它加入裝備升級清單，取消勾選即移除。星號是 GoldCap 的推薦。",
  ["Weighing the auction house"] = "正在評估拍賣場",
  ["You wear a two-hander, so the off hand stays empty."] = "你裝備著雙手武器，所以副手留空。",
  ["You wear → best buy"] = "目前裝備 → 最佳購買",
  ["Your DPS %s → %s (+%d%%)"] = "你的 DPS %s → %s（+%d%%）",
  ["Your main hand's pick is a two-hander."] = "主手推薦的是雙手武器。",
  ["lvl %d"] = "%d 級",
  ["up to %s of %s"] = "最多 %s（共 %s）",
  ["Equip"] = "裝備",
  ["You cannot change gear in combat."] = "戰鬥中無法更換裝備。",
  ["%d points"] = "%d 點",
  ["1 point"] = "1 點",
  ["HERO looks for"] = "HERO 尋找",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "目前裝備",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "替換%s",
  ["Empty slot"] = "空欄位",
  ["Best set"] = "最佳套裝",
  ["Click the row for other choices"] = "點擊該行查看其他選擇",
  ["Shift: full tooltips"] = "Shift：完整提示",
  ["%d more"] = "還有 %d 件",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "你的全部裝備",
  ["Each stat now and with the set on"] = "每項屬性：現在與換上套裝後",
  ["What the gear itself gives, without talents and buffs."] = "只計算裝備本身的屬性，不含天賦和增益效果。",
  ["%d more stats"] = "還有 %d 項屬性",
  ["1 more stat"] = "還有 1 項屬性",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "完成",
  ["Your pick"] = "你的選擇",
  ["Level %d"] = "%d級",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "每個部位只有一件進入 BUY 清單。點擊已選中的一項即可移除%s。",
  ["All of them on your BUY list"] = "全部已在 BUY 清單中",
  ["One of them on your BUY list for %s"] = "其中 1 件已在 BUY 清單中，共 %s",
  ["%d of them on your BUY list for %s"] = "其中 %d 件已在 BUY 清單中，共 %s",
  ["Your choice for this slot."] = "你為這個部位選的裝備。",
  ["For later: the set buys only what you can wear at your level."] = "以後再用：套裝只買你目前等級能穿的裝備。",
  ["Another choice for this slot."] = "這個部位的另一個選擇。",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "剛剛",
  ["%s ago"] =
    "%s前",
  ["shows after %d min"] =
    "%d分鐘後顯示",
  ["in %d min"] =
    "%d分鐘後",
  ["under %d min"] =
    "不足%d分鐘",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "拾取價值%s或以上、或精良以上品質的物品時會彈出拾取卡片。",
  ["Loot cards are off."] =
    "拾取卡片已關閉。",
  ["farming for %s"] =
    "已刷%s",
  ["NOW"] =
    "現在",
  ["New session"] =
    "新紀錄",
  ["looted"] =
    "已拾取",
  ["if you sell it all there"] =
    "全部賣給商人時",
  ["Items on the AH"] =
    "物品（拍賣場）",
  ["after the AH's %d%% cut"] =
    "扣除拍賣場%d%%手續費後",
  ["Best loot"] =
    "最佳拾取",
  ["Where"] =
    "地點",
  ["No items with a price yet."] =
    "還沒有有價格的物品。",
  ["Sells better on the AH"] =
    "在拍賣場賣得更好",
  ["Sells better at a vendor"] =
    "賣給商人更好",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "刷金時，這裡會顯示每小時金幣、最佳拾取和刷金地點。",
  ["When"] =
    "時間",
  ["Time"] =
    "時長",
  ["Earned"] =
    "收入",
  ["Last sessions"] =
    "最近紀錄",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "十分鐘內沒有拾取、登出或點擊新紀錄時，紀錄結束。保留最近十次。",
  ["No finished sessions yet."] =
    "還沒有已結束的紀錄。",
  ["Nothing farmed yet"] =
    "還沒有刷過",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "拾取任何東西都會自動開始紀錄。這裡會顯示每小時金幣、你的最佳拾取、刷金地點和最近十次紀錄。",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "已經沒了：有人先買走了，或拍賣場已沒有這件物品",
  ["Weapons"] =
    "武器",
  ["Cloth"] =
    "布甲",
  ["Leather"] =
    "皮甲",
  ["Mail"] =
    "鎖甲",
  ["Plate and other armor"] =
    "鎧甲及其他護甲",
  ["Recipes"] =
    "配方",
  ["Pets"] =
    "寵物",
  ["Other items"] =
    "其他物品",
  ["All items"] =
    "全部物品",
  ["%d kinds"] =
    "%d 類",
  ["Show on ITEMS"] =
    "在 ITEMS 顯示",
  ["Show everything"] =
    "全部顯示",
  ["Min profit per item"] =
    "每件最低利潤",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "每件物品的最低利潤也在這裡選擇。目前：%s。",
  ["Show deals from %s"] =
    "顯示 %s 起的交易",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "將此面板的最低利潤設為 %s。你可以隨時在設定中更改。",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "選擇 ITEMS 面板顯示哪些物品。兩次掃描之間，狙擊只讀取你勾選的武器和護甲，因此它們的交易出現得更快。配方、寵物和其他物品仍來自每 15 分鐘一次的完整掃描：取消勾選只會隱藏它們。置頂的物品永遠顯示。",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "只顯示並購買低於市場至少這麼多的交易。低於商人收購價的、你的價格、你關注的群組和已固定的物品仍會顯示。0 表示任何折扣都可以。",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "單次購買花費的金幣永遠不超過這個數。DEALS 按鍵永遠不會超過它購買。0 表示不限。",
  ["%d sold"] = "售出 %d",
  ["%d unsold"] = "未售出 %d",
  ["%d up now"] = "上架中 %d",
  ["Listed once: %s."] = "上架 1 次：%s。",
  ["Listed %d times: %s."] = "上架 %d 次：%s。",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "高風險：一次購買最多會用掉你 %d%% 的金幣。如果賣不出去，這筆金幣就會被套住。",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "你的屬性：%s",
  ["Your DPS %s → %s (-%d%%)"] = "你的 DPS %s → %s（-%d%%）",
  ["What my spec wants"] = "我的專精需要的",
  ["Stats I pick"] = "我自己選的屬性",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO 會用你的金幣盡量多地換取你選的屬性，其他一概不計。",
  ["More stats"] = "更多屬性",
  ["Fewer stats"] = "更少屬性",
  ["Pick at least one. Until then HERO looks for what your spec wants."] = "至少選一項。在此之前，HERO 按你的專精需要來找。",
  ["Your weapon gives way only to one that hits about as hard."] = "只有威力相近的武器才會替換你的武器。",
  ["What matters more"] = "哪項更重要",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "×1 時所選屬性同等重要；×2 時 HERO 把該屬性按兩倍計算。",
  ["The list changes as you click"] = "清單隨點擊即時變化",
  ["Not an upgrade: none of the stats you picked"] = "不是升級：沒有你選的屬性",
  ["Your DPS"] = "你的 DPS",
  ["HERO now looks for: %s"] = "HERO 現在尋找：%s",
  ["Name the stats you want, for example /gc weights only STA SPI"] = "請寫出你想要的屬性，例如 /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "價格已下調",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "已連續退回 %d 次。本週玩家為它付的價格約為 %s，因此上架價為 %s，而不是 %s。",
  ["Type your own price to change it."] = "輸入你自己的價格即可更改。",
  ["Lower the price of gear that keeps coming back"] = "降低反覆退回的裝備的價格",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "當帶有後綴（如「巨熊」）的裝備反覆未售出退回，且價格遠高於本週玩家為它付過的價格時，上架會降低價格，但不會低於你的成本。需要 GoldCap Companion。",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "買入價",
  ["TIME LEFT"] = "剩餘時間",
  ["CHEAPEST"] = "最低價",
  ["HELD BACK %d"] = "已保留 %d",
  ["POST passes these by. Click one to post it yourself."] = "上架按鈕會跳過這些。點擊即可自己上架。",
  ["How often it sells"] = "多久能賣出",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "此物品最近結束的掛單中有多少成交，資料來自 goldcap.gg。橫線表示結束的掛單太少，無法判斷。",
  ["Time left"] = "剩餘時間",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "你的此物品中最早到期的一批還剩多久。未售出的會透過郵件退回，保證金不退。",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "到手金額減去你買這些貨花的錢。只有 GoldCap 知道全部貨物的買入價時才顯示。",
  ["%d min"] = "%d分鐘",
  ["YOU GET"] = "到手金額",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] = "為 0 時顯示所有交易，無論折扣多小。",
  ["A whole stack earns at least"] = "整組至少賺",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "購買按鈕一出現閃電標記就能一鍵買下。關閉時，會先開啟確認視窗。",
  ["At 0 any undercut counts. Lots far below their value are always queued."] = "為 0 時任何壓價都算。遠低於價值的拍賣總會進入佇列。",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] = "在商人處列出商人出價不低於拍賣場的物品。",
  ["Auction"] = "拍賣場",
  ["BUY buys in one click"] = "購買按鈕一鍵買下",
  ["Beside the game's own windows"] = "遊戲內建視窗旁",
  ["Best"] = "最佳",
  ["Best takes the vendor or the auction house, whichever pays more."] = "最佳：商人和拍賣場哪邊出價高就按哪邊算。",
  ["By the stats that matter for you on the HERO tab."] = "依 HERO 分頁中對你重要的屬性判斷。",
  ["Cancel when undercut by more than"] = "被壓價超過此值時取消",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "比你的價格更便宜的掛單，按正常銷量要幾小時賣完。超過就拒絕這筆交易。",
  ["Count what you loot at"] = "拾取物品計價",
  ["Deals"] = "交易",
  ["Drag it anywhere on the screen."] = "可拖到螢幕上任意位置。",
  ["Each item takes"] = "每件物品佔",
  ["Each material with its price and its chance."] = "每種材料的價格和機率。",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "在購買視窗上每轉一格滾輪，就按一次它的主按鈕：檢查、購買或確認。",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] = "用於成組出售的商品。賣得慢時，GoldCap 會少買一些。",
  ["For items that have no time of their own."] = "用於沒有單獨設定時長的物品。",
  ["For one item. Rare and better items always show."] = "按單件計算。精良及以上品質的物品一律顯示。",
  ["From 90 to 130."] = "可設 90 到 130。",
  ["From this price"] = "價值至少",
  ["Gold"] = "金幣",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap 選一個賣得出的價格。跟價取最低價，壓價略低於最低價。",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "為 goldcap.gg 的「去哪裡刷」提供資料。絕不傳送你的角色名稱。",
  ["Herbs, ore, cloth, potions and other goods."] = "草藥、礦石、布料、藥水等商品。",
  ["Highest price to pay"] = "最高支付價",
  ["Hours a wall may take to sell"] = "賣牆最多幾小時賣完",
  ["How GoldCap looks"] = "GoldCap 外觀",
  ["How long"] = "時長",
  ["How many items in your bags fetch more on the auction house."] = "背包裡有多少物品在拍賣場更值錢。",
  ["In 24 hours. The price to sell at is then lowered."] = "按 24 小時內的漲幅。超過時會調低賣出價。",
  ["In a narrow window it is always two lines."] = "視窗較窄時一律雙行。",
  ["In gold, after the auction house takes its cut."] = "以金幣計，扣除拍賣場手續費後。",
  ["In one buy, take at most"] = "單次購買最多",
  ["In the last 24 hours. A falling price may keep falling."] = "按過去 24 小時內的跌幅。正在跌的價格可能還會跌。",
  ["It earns at least"] = "至少賺",
  ["It is cheaper than usual by"] = "比平時便宜至少",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "彈出時顯示價格並播放你的交易提示音。點擊即可關閉。",
  ["It then follows the game's master volume."] = "此時跟隨遊戲主音量。",
  ["Items you chose to keep"] = "你選擇保留的物品",
  ["Its profit is at least"] = "利潤至少為",
  ["Its quality is at least"] = "品質至少為",
  ["Leave it empty for no limit."] = "留空即不限。",
  ["Loot and farm"] = "拾取與刷金",
  ["Match"] = "跟價",
  ["Never under what you paid for it. Needs the GoldCap Companion."] = "絕不低於你的買入價。需要 GoldCap Companion。",
  ["Nine to choose from. Changes after a reload."] = "共九種可選。重新載入後生效。",
  ["Of the gold on you."] = "佔你身上金幣的比例。",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "相對常規價格。設為 130% 時，每項最多可貴出 30%，其餘的先等著。",
  ["Of what you pay for it."] = "佔你支付金額的比例。",
  ["On average, at today's prices."] = "按今天的價格計算的平均值。",
  ["On the BUY tab"] = "BUY 分頁",
  ["On the DEALS list"] = "DEALS 清單",
  ["One item earns at least"] = "單件至少賺",
  ["One line"] = "單行",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "單行可顯示兩倍的物品。雙行會把詳情放在名稱下方。",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "當拍賣場顯示賣得一樣快時，掛在最低價上方一級。",
  ["Open GoldCap too"] = "同時開啟 GoldCap",
  ["Panel at professions"] = "專業視窗面板",
  ["Part of your gold"] = "金幣佔比",
  ["Pick one to hear it."] = "選一個即可試聽。",
  ["Play a sound"] = "播放提示音",
  ["Play it even when sound effects are off"] = "關閉音效時也播放",
  ["Posting"] = "上架",
  ["Purchases"] = "購買",
  ["Put it back"] = "還原",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "在重新整理旁放一個滾輪按鈕。點亮後，每轉一格滾輪就上架下一件物品。每次開啟拍賣場都會恢復關閉。",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "在掃描旁放一個滾輪按鈕。點亮後，每轉一格滾輪就購買下一筆交易。每次開啟拍賣場都會恢復關閉。",
  ["Puts it back in the middle, at its first size."] = "放回螢幕中央，恢復初始大小。",
  ["Risk checks"] = "風險檢查",
  ["Saved as you change them"] = "變更即自動儲存",
  ["Sell to vendor card"] = "賣給商人卡片",
  ["Show a card"] = "顯示卡片",
  ["Show a deal only if"] = "僅在以下情況顯示交易",
  ["Show under an item"] = "在物品提示中顯示",
  ["Size and place of the window"] = "視窗大小和位置",
  ["Skip it if the price fell by more than"] = "價格跌幅超過此值則跳過",
  ["Small window with your gold an hour"] = "每小時金幣小視窗",
  ["So you can look away while AUTO works."] = "這樣自動執行時你不用一直盯著。",
  ["Start and sound"] = "啟動與聲音",
  ["Start looking for deals"] = "開始尋找交易",
  ["Starting price"] = "起始價格",
  ["Stop at your own price"] = "達到你的價格時停下",
  ["Text size"] = "文字大小",
  ["The Sell to vendor card leaves them out."] = "賣給商人卡片不會列出它們。",
  ["The list on SELL"] = "SELL 中的清單",
  ["The same as the game, or one of your own."] = "跟隨遊戲，或自選一種。",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "7 天內的常規價格，以及每天賣出多少。需要 GoldCap Companion。",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "想改用按鍵，請在按鍵設定的 GoldCap 下設定「DEALS：下一步」。",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "想改用按鍵，請在按鍵設定的 GoldCap 下設定「SELL：上架下一個」。",
  ["Tooltips"] = "滑鼠提示",
  ["Treat a rise as a spike above"] = "漲幅超過此值視為暴漲",
  ["Turns AUTO on for you."] = "替你開啟自動。",
  ["Two lines"] = "雙行",
  ["Undercut"] = "壓價",
  ["Units"] = "數量",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "武器、護甲、戒指、配方和寵物。扣除拍賣場手續費後計算。",
  ["What disenchanting it gives"] = "分解所得材料",
  ["What disenchanting it is worth"] = "分解價值",
  ["What is worth crafting, and your craft queue."] = "值得製作的物品和你的製作佇列。",
  ["What it sold for this week"] = "本週成交價",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "每次上架賣不出一件或已退回兩次的物品，以及帶「巨熊」等後綴的裝備。",
  ["When a deal is found"] = "找到交易時",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "有掛單達到你在 goldcap.gg 設定的價格時，停止掃描並開啟它的購買視窗。",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "關閉後，可點選拍賣場底部的 GoldCap 標籤或輸入 /gc sniper 開啟。",
  ["When you loot something valuable"] = "拾取到值錢物品時",
  ["When you open the auction house"] = "開啟拍賣場時",
  ["When you post"] = "上架時",
  ["Whether it is better than what you wear"] = "是否優於身上裝備",
  ["Which sound"] = "哪種提示音",
  ["While you farm"] = "刷金時",
  ["Window"] = "視窗",
  ["With %s on you, one buy costs up to %s."] = "你身上有 %s，單次購買最多花 %s。",
  ["Worse items still show when a vendor pays more than they cost."] = "低於此品質的物品，若商人收購價高於掛單價，仍會顯示。",
  ["no limit"] = "不限",
  ["Set back to %s"] = "恢復為 %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "有 %d 筆被你的設定隱藏：交易所需的折扣，或單次購買可花的金幣。",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "只有單次購買可花的金幣比例攔下了這筆購買。提高數量即可超出購買。",
  ["This buy spends %s of your gold. One buy may take %s of it."] = "這筆購買花掉你 %s 的金幣。單次購買最多可花 %s。",
  ["This buy costs %s. One buy may take %s."] = "這筆購買花費 %s。單次購買最多可花 %s。",
  ["Costs more than the gold one buy may take."] = "超過了單次購買可花的金幣。",
  ["price went up"] = "價格已上漲",
  ["bought or repriced"] = "被買走或改價",
  ["under your minimum profit"] = "低於你的最低利潤",
  ["you have enough of it"] = "你的存貨已足夠",
  ["cheaper copies are up"] = "有更便宜的在賣",
  ["reading its market"] = "正在讀取行情",
  ["over your gold for one buy"] = "超出單次購買上限",
  ["You already have as many of these as should sell soon. Sell those first."] = "你手上的數量已夠近期售出。先把這些賣掉。",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "被核對拒絕的交易也在列表中，並註明原因。點擊可再次隱藏。",
  ["Click to see the deals the check refused, each with the reason."] = "點擊查看被核對拒絕的交易及其原因。",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "只要上方的%s亮著，被拒絕的交易就會留在列表中。點擊它即可隱藏。",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "此角色最近 %s 沒有紀錄：遊戲在儲存前就關閉了，或者你是在另一台電腦上或沒有 GoldCap 的情況下玩的。那段時間買的東西在 SELL 裡沒有成本。遊戲只在登出或輸入 /reload 時儲存，所以買完一輪後請輸入 /reload。",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "GoldCap 沒有此角色最近某次遊戲的紀錄。如果是那時買的，它不知道你花了多少。點擊該物品，再點「%s」。",
}
