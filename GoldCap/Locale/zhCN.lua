local _, GC = ...

-- Simplified Chinese. Terminology follows apps/web/messages/zh.json -- 拍卖行 for the auction
-- house, 挂单 for listings, 过期 for stale -- so the addon and the site say the same words.
-- On this locale the kit draws in one of Blizzard's own faces for the script, taken from the
-- client's data rather than from the client's active font (Theme.RefreshFonts / CJK_FACES):
-- the bundled monospace face has no CJK coverage at all.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.zhCN = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · 需要 %d · 已有 %d · 购买 %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d 件，每件 %s（共 %s，手续费 %s）%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion 会自动更新：/goldcap companion。",
  [" · %d keys"] = " · %d 个物品键",
  [" · below cost"] = " · 低于成本",
  [" · identity unresolved"] = " · 归属未确定",
  [" · stale %ds"] = " · 已过 %d 秒",
  [". Check again"] = "。请重新检查",
  ["%s · commands (/goldcap works too):"] =
    "%s · 命令（也可以用 /goldcap）：",
  ["open or close the GoldCap window"] =
    "打开或关闭 GoldCap 窗口",
  ["scan the auction house now"] =
    "立即扫描拍卖行",
  ["find gear upgrades on the auction house"] =
    "在拍卖行寻找装备提升",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "用于装备提升的属性权重，例如 /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "背包物品卖给商人和在拍卖行各值多少",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "攒坐骑的金币：设置价格，例如 /gc mount 100g，或 clear、share",
  ["count what you loot: on, off or clear"] =
    "统计掉落：on、off 或 clear",
  ["disenchant your gear one press at a time"] =
    "一键一件地分解装备",
  ["what to put in and take out of the Warband Bank"] =
    "该放进和取出战团银行的物品",
  ["your recent auction house sales"] =
    "你最近在拍卖行的售出记录",
  ["sales and buys over the last 24 hours"] =
    "最近 24 小时的售出和购买",
  ["keep prices fresh with GoldCap Companion"] =
    "用 GoldCap Companion 保持价格最新",
  ["paste prices copied from goldcap.gg"] =
    "粘贴从 goldcap.gg 复制的价格",
  ["which prices GoldCap has and how old they are"] =
    "GoldCap 有哪些价格，以及它们有多旧",
  ["what GoldCap does, and how fresh your prices are"] =
    "GoldCap 能做什么，以及你的价格有多新",
  ["show or hide the GoldCap button by the minimap"] =
    "显示或隐藏小地图旁的 GoldCap 按钮",
  ["move the window back to the middle of the screen"] =
    "把窗口移回屏幕中央",
  ["%d (whole lot)"] = "%d（整批）",
  ["%d ahead of you"] = "你前面有 %d 件",
  ["%d at %s"] = "%d 个 %s",
  ["%d caps · %s"] = "%d 个价格上限 · %s",
  ["%d days"] = "%d 天",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "上次扫描的 %d 笔交易。按扫描刷新",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d 笔因难以转卖或低于单次购买最低利润被过滤",
  ["%d held back"] = "%d 笔已保留",
  ["%d hidden: the live check refused them"] = "已隐藏 %d 项：实时核对已拒绝",
  ["%d hits"] = "%d 条命中",
  ["%d lines"] = "%d 行",
  ["%d lots, %s asked"] = "%d 批，要价 %s",
  ["%d of %d"] = "%d/%d",
  ["%d of %d at or under your cap"] = "%d/%d 个不高于你的上限",
  ["%d of %d done"] = "已完成 %d/%d",
  ["%d prices in one request · books still loading"] = "一次请求获取 %d 个价格 · 挂单簿仍在加载",
  ["%d refused by live checks. Press %s above to review them"] =
    "实时检查拒绝了 %d 笔。按上方的%s查看",
  ["%d units"] = "%d 件",
  ["1 unit"] = "1 件",
  ["%d units · %d prices"] = "%d 件 · %d 个价位",
  ["%d · %d/%d covered"] = "%d · %d/%d 已覆盖",
  ["%d/%d covered"] = "%d/%d 已覆盖",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · 每个 %s · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s 每件    合计 %s -> %s",
  ["%s ahead"] = "前面有 %s",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s 需要一个数字，例如 /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s 件 · %d 个价位",
  ["%s · %s under market"] = "%s · 比市场价低 %s",
  ["%s · at market price"] = "%s · 与市场价持平",
  ["%s: %d unit%s without a cost"] = "%s：%d 件%s没有成本",
  ["%s+ ahead"] = "前面有 %s+",
  ["%s+, %d prices read"] = "%s+，已读 %d 个价位",
  ["..."] = "...",
  ["1 lot, %s asked"] = "1 批，要价 %s",
  ["24h trend"] = "24小时走势",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "破折号表示还不知道每一件的成本。它绝不会拿市场价去猜。",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "这是线索而非承诺：按导入市场价的 95% 转卖，数量以检查本身会批准的为准。",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "若多笔购买被合并成一行，会一并全部删除。",
  ["AH answered empty %ds ago"] = "%d 秒前拍卖行返回为空",
  ["AH value"] = "拍卖行估价",
  ["AH, cheapest version"] = "拍卖行，最便宜版本",
  ["AUTO"] = "自动",
  ["AUTO · SCANNING"] = "自动 · 扫描中",
  ["AUTO · FULL SCAN"] = "自动 · 完整扫描",
  ["AVOID"] = "避开",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "24 小时涨幅超过这个数值时，市场价会被视为暴涨并被压低。",
  ["Above your price: quoted %s, your price %s"] = "高于你的价格：报价 %s，你的价格 %s",
  ["Alert target"] = "提醒目标价",
  ["Alerts"] = "提醒",
  ["All"] = "全部",
  ["Archive this run"] = "归档此清单",
  ["Archived"] = "已归档",
  ["Asks for a second click to confirm."] = "需要再点一次确认。",
  ["At a vendor"] = "商人出售",
  ["At your pace you reach it at level %d."] = "按你的速度，你会在 %d 级攒够。",
  ["At your pace you will be %s short at level 40."] = "按你的速度，到 40 级时还差 %s。",
  ["At your price"] = "达到你的价格",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "拍卖行没有回应。GoldCap 会自动再次询问。",
  ["Auction House is not open"] = "拍卖行未打开",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "自动：持续运行完整扫描，你购买时立即让出，自己在拍卖行搜索，或查看邮件。点击可切换。",
  ["Avoid"] = "避开",
  ["BUY %d"] = "购买 %d",
  ["BUY (unverified)"] = "买入（未验证）",
  ["Background check"] = "后台检查",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "暴雪尚未公布骑术费用。输入 /gc mount 加上你预计的费用。",
  ["Blizzard's price: %s"] = "暴雪报价：%s",
  ["Blizzard's price: %s · %d s left"] = "暴雪报价：%s · 剩 %d 秒",
  ["Bought"] = "已购买",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "保本价是扣掉拍卖行抽成后仍能收回成本的最低价。低于它就是亏钱。",
  ["Bundled %s data"] = "内置 %s 数据",
  ["Bundled data"] = "内置数据",
  ["Buy"] = "购买",
  ["Buy it whole instead"] = "改为整件购买",
  ["Buy less"] = "少买一些",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "购买：%s · %d 行 · 待购 %d · 商人 %d · 已花 %s · 剩余 ~%s",
  ["Buy: no run selected."] = "购买：未选择清单。",
  ["CANCEL %d"] = "取消 %d",
  ["CANCEL LOT?"] = "取消该批？",
  ["CANCELLING…"] = "取消中…",
  ["CONFIRM"] = "确认",
  ["COST"] = "成本",
  ["Can't price this"] = "无法给出价格",
  ["Cancel"] = "取消",
  ["Cancel lot"] = "取消该批",
  ["Cancel lot?"] = "取消该批？",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "取消该批并损失押金。再点一次确认",
  ["Cancel timed out"] = "取消超时",
  ["Cancelling lot…"] = "正在取消…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "取消这条在售拍卖。它不会自动重新上架。手续费不退，物品通过邮件寄回；到了之后在这一行里重新上架。",
  ["Cannot post this position"] = "无法上架该条目",
  ["Cannot remove this entry"] = "无法删除该记录",
  ["Cannot repost this lot"] = "无法重新上架该批",
  ["Cap for %s"] = "%s 的上限",
  ["Cap: %d%%"] = "上限：%d%%",
  ["Capped by how fast this actually sells, not by your wallet."] = "上限来自它实际的成交速度，而不是你的钱袋。",
  ["Change the cap…"] = "修改上限…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "还有更便宜的挂单，但按这个物品的速度，几小时内就会被吃光。",
  ["Check"] = "检查",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "检查会在金币动用前按实时挂单重新计算；若市场在你上次导入后发生变化，结果可能更低，甚至直接拒绝。",
  ["Checked against the live order book a moment ago."] = "刚刚与实时挂单簿核对过。",
  ["Checked: %d of the top %d on screen"] = "已检查：%d 笔（屏幕前 %d 笔中）",
  ["Checking prices…"] = "正在检查价格…",
  ["Checking prices: waiting for the Auction House…"] = "正在检查价格：等待拍卖行…",
  ["Checking this item's price…"] = "正在检查该物品的价格…",
  ["Checking..."] = "正在核对...",
  ["Clear to buy"] = "可以买入",
  ["Click Confirm to post"] = "点击确认上架",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "再点一次将取消这条在售拍卖。它不会自动重新上架：手续费不退，物品通过邮件寄回而不是直接进包。",
  ["Clicking again deletes this hand-entered cost for good."] = "再点一次将永久删除这条手动填写的成本。",
  ["Close"] = "关闭",
  ["Companion keeps prices fresh: /goldcap companion"] = "Companion 会自动更新价格：/goldcap companion",
  ["Companion sync rejected:"] = "Companion 同步被拒绝：",
  ["Confirm"] = "确认",
  ["Confirm the cancel"] = "确认取消",
  ["Confirm the removal"] = "确认删除",
  ["Copy vendor list"] = "复制商人清单",
  ["Cost per unit"] = "每件成本",
  ["Cost unknown for %d of %d"] = "成本未知：%d 笔 / 共 %d 笔",
  ["Costs more than your per-buy wallet limit allows."] = "花费超过你设定的单次购买上限。",
  ["Could not read that amount. Type it like 12g 50s."] = "无法识别这个金额。请这样输入：12g 50s。",
  ["Don't skip"] = "不再跳过",
  ["Everything here is bought"] = "这里的都买齐了",
  ["From goldcap.gg: manage it there"] = "来自 goldcap.gg：请在那里管理",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap 现在会统计你拾取时掉落的物品，用于 goldcap.gg 的掉落率。它会保存生物、物体和地点的名称，绝不保存玩家的名字。该功能发布后由 Companion 分享。输入 /gc loot off 可停止。",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "配对 Companion 后，你的刷金记录会发送到 goldcap.gg。在“去哪里刷 > 我的刷金”中可以看到这些记录和每个地点的每小时金币，它们也会计入所有人看到的每个地点的每小时金币。发送的内容：时间、区域和地下城、你在地图上拾取的位置、战利品、等级、职业、采矿和草药学技能以及队伍人数，绝不包含你的角色名。已保存的记录也会发送。",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "配对 Companion 后，你的刷金记录会显示在 goldcap.gg 的“去哪里刷 > 我的刷金”中，并附上每个地点的每小时金币。它们也会计入所有人看到的每个地点的每小时金币，绝不包含你的角色名。",
  ["Turn it off in %s."] =
    "可在 %s 中关闭。",
  ["Share farm sessions"] =
    "分享刷金记录",
  ["Sharing off"] =
    "分享已关闭",
  ["Farm sessions are no longer shared."] =
    "刷金记录不再分享。",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "背包中在拍卖行比卖给商人更值钱的物品：%d 件（多 %s）。",
  ["Items still loading: %d. Open this again in a moment."] = "仍在加载的物品：%d 件。请稍后再打开。",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "掉落统计已关闭。输入 /gc loot clear 可删除已记录的内容。",
  ["Loot counting is on."] = "掉落统计已开启。",
  ["Loot record cleared."] = "掉落记录已清除。",
  ["Market"] = "市场价",
  ["Mount cost cleared."] = "坐骑费用已清除。",
  ["Mount cost set to %s."] = "坐骑费用已设为 %s。",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "还没有包含装备的扫描。打开拍卖行，让 GoldCap 扫描。",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "你的职业还没有属性权重。这样设置：/gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] = "在你的等级，拍卖行上没有比你身上更好的装备。",
  ["Nothing on this list matches."] = "此清单中没有匹配项。",
  ["Over cap"] = "超出上限",
  ["PRICE EACH"] = "单价",
  ["Play a little longer for an estimate of your pace."] = "再玩一会儿，才能估算你的速度。",
  ["RAISE CAP TO %s"] = "上限提高到 %s",
  ["SET CAP TO %s"] = "上限设为 %s",
  ["ROAD TO 40"] = "40级之路",
  ["Raise cap to %s"] = "将上限提高到 %s",
  ["Restore %s"] = "恢复 %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] = "用 GoldCap 走向 40 级：我的坐骑 %s / %s（%d%%）。",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "40级之路：%s / %s（金币 %s，背包 %s）。",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "40级之路：你有 %s（金币 %s，背包 %s）。",
  ["Runs"] = "清单",
  ["Set cap"] = "设定上限",
  ["Skip"] = "跳过",
  ["Skip for now"] = "暂时跳过",
  ["Skipped"] = "已跳过",
  ["Split into reagents (craft %d×)"] = "拆成材料（制作 %d×）",
  ["Stat weights: %s"] = "属性权重：%s",
  ["The rest is skipped for now"] = "其余暂时跳过",
  ["This client does not report item stats, so GoldCap cannot compare gear."] = "此客户端不提供物品属性，GoldCap 无法比较装备。",
  ["This lot holds more units than your Max units per buy."] =
    "此拍卖的数量超过了你的“单次购买最大数量”。",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "找不到队列中下一批要取消的物品。请重试",
  ["DISC"] = "折扣",
  ["DONE"] = "完成",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "只删除你在“填写成本”里手动输入的值，绝不会删掉 GoldCap 自己捕获或与邮件匹配上的买入记录。",
  ["Discount"] = "折扣",
  ["Discount vs market value from your GoldCap import"] = "相对于你导入的 GoldCap 市场价的折扣",
  ["Duration"] = "时长",
  ["Enlarge the window to see details"] = "放大窗口以查看详情",
  ["Enter a whole quantity"] = "请输入整数数量",
  ["Enter an exact positive cost"] = "请输入精确的正数成本",
  ["Entry price (avg fill)"] = "入场价（平均成交）",
  ["Entry total"] = "入场总额",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "其他条件都满足。这个角色金币再多些，就可以买入。",
  ["FIFO allocations"] = "先进先出分配",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "正在获取该物品的最新价格。稍后再按上架",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "正在获取该批的最新价格。稍后再按“取消该批”",
  ["Finish the pending post first"] = "请先完成进行中的上架",
  ["Finish the pending post or repost first"] = "请先完成进行中的上架或重新上架",
  ["Full pass over them: %.1fs"] = "完整走一轮：%.1f 秒",
  ["Full pass over them: measuring..."] = "完整走一轮：测量中...",
  ["Gold tied up"] = "占用金币",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] = "GoldCap 无法确定这是背包中的哪一堆",
  ["GoldCap data age"] = "GoldCap 数据时效",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap 会重新检查前 %d 行与实时拍卖行核对，周期约 %d 秒。被拒绝的行会隐藏。购买始终是你自己点下的动作。",
  ["GoldCap value"] = "GoldCap 估价",
  ["GoldCap: Import realm prices"] = "GoldCap：导入服务器价格",
  ["GoldCap's"] = "GoldCap 的",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "GoldCap 对这件物品的建议，以及它会用的价格。",
  ["Gone"] = "已消失",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "灰色表示报价已过期；上架和 Repost 会在操作前先刷新。",
  ["HIDDEN 0"] = "隐藏 0",
  ["HOLDING %d"] = "持有 %d",
  ["Held back from cancelling"] = "已从取消中保留",
  ["Held back from the queue"] = "已从队列中保留",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "你的退出价下方的卖墙，按正常销量能撑多少小时，超过这个时长交易就会被拒绝。",
  ["ITEM"] = "物品",
  ["If it clears"] = "若能卖出",
  ["Import"] = "导入",
  ["Import failed:"] = "导入失败：",
  ["Import from goldcap.gg to arm the sniper"] = "从 goldcap.gg 导入数据以启用狙击",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "安装免费的 GoldCap Companion，让价格自动保持最新（/goldcap companion），",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "这是你要压过才能快速卖出的价格，而不是物品的价值。一个急于出手的卖家可能挂得远低于价值，GoldCap 不会跟着往下走：实际上架价请看 WHAT TO DO。",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "它不会拿市场价当成本，所以在你填写之前利润始终显示为未知。",
  ["Item"] = "物品",
  ["Item %d"] = "物品 %d",
  ["Item level %d, below the %d your price is for"] = "物品等级 %d，低于你的价格所要求的 %d",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "物品：装备、宠物和配方按你导入的区域参考价定价。售出速度从未被测量，因此它们永远无法判定为安全。是否购买由你决定，GoldCap 只在此面板打开时才会检查它们。",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "倒卖：装备、宠物和配方按你导入的区域参考价定价。售出速度从未被测量，因此它们永远无法判定为安全。是否购买由你决定，GoldCap 只在此面板打开时才会检查它们。",
  ["LISTED"] = "已上架",
  ["Language"] = "语言",
  ["Language changed. Type /reload to apply it everywhere."] =
    "语言已更改。输入 /reload 使其在所有界面生效。",
  ["Skin"] = "外观",
  ["Reload now"] = "立即重新加载",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "无法应用所选外观，本次会话使用 GoldCap 外观",
  ["Last post may still go up. Wait a minute"] = "上次上架可能仍会成功。请等一分钟",
  ["Level 40 reached: %s to go."] = "已达到 40 级：还差 %s。",
  ["Last result: %ds ago"] = "上次结果：%d 秒前",
  ["Last result: none yet this visit"] = "上次结果：本次还没有",
  ["Listed"] = "在售数量",
  ["Listed, all versions"] = "在售数量，所有版本",
  ["Listed at %s, far below market. Repost."] = "以 %s 上架，远低于市场价。请重新上架。",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "挂单价不高于你在 goldcap.gg 设定的价格。能否转手卖出，要你自己判断。",
  ["Listings"] = "挂单数",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "按这一行的价格上架此物品：商品上架包里的全部数量，普通物品上架一组，或按“数量”里填写的数目。",
  ["Live ask"] = "实时要价",
  ["Lot cancelled; wait for it to return to bags"] = "已取消；请等待它回到背包",
  ["MARKET"] = "市价",
  ["MARKET / UNIT"] = "市场价 / 件",
  ["MATCH"] = "持平",
  ["Market per unit"] = "每件市场价",
  ["Market reference"] = "市场参考",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "在 %s，扣除拍卖行手续费后整次购买的利润低于此金额就跳过。像 20c、5s 或 1g 这样输入。0 表示不设最低。",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "在 %s，扣除拍卖行手续费后单件利润低于此金额就跳过该物品。像 45s、1g 或 1g 50s 这样输入。0 表示不设最低。",
  ["%d found under your %s minimum profit."] = "有 %d 项低于你的最低利润 %s。",
  ["Lower it in Settings to see them."] = "在设置中调低它即可看到。",
  ["%d hidden: under your %s minimum profit"] = "已隐藏 %d 项：低于你的最低利润 %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "请带单位输入：50c、5s 或 1g",
  ["To buy"] = "待购买",
  ["To craft"] = "待制作",
  ["Total: %s"] = "合计：%s",
  ["Unknown stat %s. Use one of: %s"] = "未知属性 %s。请使用以下之一：%s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "拍卖行上的装备升级：%d 件。输入 /gc upgrades 查看。",
  ["Use the default cap"] = "使用默认上限",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "在 5% 及以上时，低于商人价格的线索最多可用钱包的一半，低于市价的最多四分之一；此比例更大时以此比例为准。",
  ["Missing cost"] = "缺少成本",
  ["NO LIVE PRICE YET"] = "尚无实时价格",
  ["YOUR LISTS"] = "你的清单",
  ["NOTHING TO CANCEL"] = "没有可取消的",
  ["Needs a live price check before it can be bought."] = "需要先做一次实时价格检查才能购买。",
  ["Needs gold"] = "需要金币",
  ["Never spend more than this share of your gold on one purchase."] = "单次购买花费的金币，永远不超过你金币总量的这个比例。",
  ["No answer yet, listening for a minute"] = "拍卖行尚未回应，再等待一分钟",
  ["No deals passed the safety checks right now."] = "目前没有交易通过安全检查。",
  ["No deals to show, and no realm prices yet."] = "没有可显示的交易，也还没有服务器价格。",
  ["No deals yet."] = "暂时没有交易。",
  ["No exact auction key"] = "没有精确的拍卖键值",
  ["No exact bag stack"] = "没有精确的背包堆叠",
  ["No exact bag variant"] = "没有精确的背包变体",
  ["No live listings came back for this item."] = "没有返回该物品的任何实时挂单。",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "该物品暂无区域参考价。等 goldcap.gg 发布后再导入一次。",
  ["No safe resale price could be worked out."] = "算不出一个安全的转售价。",
  ["No sales data for this item."] = "该物品没有成交数据。",
  ["Not enough gold on this character to buy what GoldCap finds"] = "此角色金币不足，买不起 GoldCap 找到的交易",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "金币不足，买不起这些交易。背包物品在拍卖行可卖 %s，请在 SELL 上架。",
  ["Not enough units on the Auction House to fill that quantity."] = "拍卖行上的数量不足以凑齐这个量。",
  ["The deposit outweighs the gain and is lost if unsold"] = "押金高于收益，未售出则押金不退",
  ["Nothing is being held back."] = "没有任何条目被保留。",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "买完之后没有可对手的挂单，也就没有出货价。",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "没有挂单达到参考价格所对应的物品等级。",
  ["Nothing listed on the AH right now"] = "目前拍卖行上没有挂单",
  ["Nothing to sell"] = "没有可卖的物品",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "背包里没有可上架的物品。去 Deals 页购买，或者收取邮件：所有可出售的物品都会带着现成的价格显示在这里。",
  ["No auctions up"] = "没有在售的拍卖",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "这个角色没有在售的拍卖。你上架的物品会显示在这里，并告诉你哪些该取消、哪些该保留。",
  ["No match"] = "没有匹配项",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "此页没有符合该搜索的内容。清空搜索框即可查看全部。",
  ["Still pricing"] = "正在查价",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "拍卖行仍在响应。物品会随着价格到达陆续显示在这里。",
  ["Every cost is known"] = "成本均已知",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "背包里的每件物品都已记录你支付的价格。关闭 NO COST 即可查看全部。",
  ["Nothing queued to cancel"] = "取消队列为空",
  ["Nothing queued to post"] = "上架队列为空",
  ["Nothing to remove"] = "没有可删除的",
  ["ON THE AUCTION HOUSE"] = "拍卖行上的",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "通过分页浏览查询对整个拍卖行做一次扫描。大约需要 繁忙服务器约 15-60 秒。没有冷却：随时可重新扫描。",
  ["Open the Auction House first."] = "请先打开拍卖行。",
  ["Open the Auction House to begin scanning."] = "打开拍卖行以开始扫描。",
  ["Open the deals board. /gc for commands."] = "打开交易面板。命令请用 /gc。",
  ["POSTING…"] = "上架中…",
  ["PRICE"] = "价格",
  ["PRICE ROSE %.1fx"] = "价格上涨 %.1f 倍",
  ["PRICED TOO LOW %d"] = "定价过低 %d",
  ["PRICING…"] = "定价中…",
  ["PROFIT"] = "利润",
  ["PROFIT / UNIT"] = "利润 / 件",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "配对或更新 GoldCap Companion 以查看 goldcap.gg 的利润",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "粘贴你在 goldcap.gg 获取的服务器字符串，然后按 Import。",
  ["Per-unit price of this auction"] = "该拍卖的每件价格",
  ["Coins"] =
    "金币",
  ["Whisper"] =
    "密语",
  ["Map ping"] =
    "地图信号",
  ["Ready check"] =
    "就位确认",
  ["Position scope changed"] = "条目范围已更改",
  ["Post"] = "上架",
  ["Post above the cheapest"] = "高于最低价上架",
  ["Post confirmation expired"] = "上架确认已过期",
  ["SELL: post next"] = "SELL：上架下一个",
  ["SELL: next item"] = "SELL：下一个物品",
  ["SELL: previous item"] = "SELL：上一个物品",
  ["SELL: skip item"] = "SELL：跳过此物品",
  ["Posted"] = "已上架",
  ["Posting failed"] = "上架失败",
  ["Posting unavailable"] = "当前无法上架",
  ["Posting…"] = "上架中…",
  ["Press Full Scan to find deals."] = "按扫描查找交易。",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "按扫描对整个拍卖行扫描一次，或按自动持续扫描。",
  ["Previous removal selection cleared"] = "已清除先前的删除选择",
  ["Previous repost selection cleared"] = "已清除先前的重新上架选择",
  ["Price"] = "价格",
  ["Priced from bundled sample data, not from your realm."] = "价格来自随附的样例数据，而不是你所在的服务器。",
  ["Prices up to date"] = "价格已是最新",
  ["Prices up to date · %d did not answer"] = "价格已是最新 · %d 笔没有响应",
  ["Pricing %d/%d…"] = "查价 %d/%d…",
  ["Pricing paused while you use the Auction House"] = "你在使用拍卖行，查价已暂停",
  ["Pricing…"] = "查价中…",
  ["Profit"] = "利润",
  ["Profit per unit"] = "每件利润",
  ["No profit figure for this sale."] = "此笔销售没有利润数据。",
  ["Purchases are turned off in this build."] = "该版本中已关闭购买功能。",
  ["Press Buy again to buy this quantity"] = "再次点击购买以购买此数量",
  ["QTY"] = "数量",
  ["Quantity exceeds missing units"] = "数量超过缺少的件数",
  ["Quantity is capped by how fast this item actually sells."] = "数量受限于该物品实际的出货速度。",
  ["REFRESH"] = "刷新",
  ["Reason"] = "原因",
  ["Refresh"] = "刷新",
  ["Refresh waiting for prior result"] = "刷新正在等待上一个结果",
  ["Refreshing listings…"] = "正在刷新挂单…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "过去 24 小时内价格跌幅超过这个数值就拒绝购买：它可能还会继续下跌。",
  ["Refused so far: %d"] = "目前已拒绝：%d 笔",
  ["Removal confirmation expired"] = "删除确认已过期",
  ["Remove"] = "删除",
  ["Remove this cost"] = "删除该成本",
  ["Remove?"] = "要删除吗？",
  ["Removed"] = "已删除",
  ["Removed %d entries"] = "已删除 %d 条记录",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "删除这一组中所有手动录入的购买。再点一次确认",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "删除这笔手动录入的购买。再点一次确认",
  ["Repost confirmation expired"] = "重新上架确认已过期",
  ["SAFE +%s"] = "安全 +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] = "安全 = 实时检查已批准这笔买入，利润如所示",
  ["SCAN"] = "扫描",
  ["SCANNING…"] = "扫描中…",
  ["Sales are costed from your oldest units first"] = "销售成本从最旧的库存开始扣减",
  ["Search"] = "搜索",
  ["Sales evidence"] = "销售可信度",
  ["Sell it on the AH"] = "在拍卖行出售",
  ["Sell it on the AH (deposit not counted)"] = "在拍卖行出售（未计手续费）",
  ["Sell it to a vendor"] = "卖给商人",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "现在就卖：价格不低于近期成交价",
  ["The price is %d%% below recent sales"] = "价格比近期成交价低 %d%%",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "升级：%s（对比你的%s）",
  ["Upgrade: %s, nothing worn there"] = "升级：%s，该部位未装备物品",
  ["%s DPS"] = "每秒伤害 %s",
  ["%s (%s)"] = "%s（%s）",
  ["Speed %s to %s"] = "速度从 %s 变为 %s",
  ["You can wear it in %d levels"] = "%d 级后可装备",
  ["You can wear it next level"] = "下一级可装备",
  ["Not an upgrade for your %s: nothing here you use"] = "对你的%s不是升级：没有你用得上的属性",
  ["Sell-through"] = "售罄率",
  ["Sellers"] = "卖家",
  ["Sells too rarely: you would be holding it for a long time."] = "成交太少：你会长期压在手里。",
  ["Set cost"] = "设置成本",
  ["Settings"] = "设置",
  ["Skip a buy unless it clears at least this much after the AH cut."] = "扣除拍卖行手续费后，若达不到这个金额就跳过这笔购买。",
  ["Skip a buy unless the profit is at least this share of what you pay."] = "若利润达不到你支付金额的这个比例，就跳过这笔购买。",
  ["Snapshot value"] = "快照价值",
  ["Sold per day"] = "日销量",
  ["Sold in the last 24h"] = "24小时销量",
  ["Sold/day"] = "每日成交",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "用它排序来决定先检查什么，而不是决定买什么。",
  ["Source"] = "来源",
  ["Source age"] = "数据年龄",
  ["Game language"] = "游戏语言",
  ["Status"] = "状态",
  ["DEALS: next step"] = "DEALS：下一步",
  ["DEALS: next deal"] = "DEALS：下一个",
  ["DEALS: previous deal"] = "DEALS：上一个",
  ["DEALS: hide deal"] = "DEALS：隐藏此项",
  ["Buy with the mouse wheel"] = "用鼠标滚轮购买",
  ["To post"] = "待上架",
  ["My lots"] = "我的拍卖",
  ["READY"] = "就绪",
  ["NO COST"] = "无成本",
  ["WHEEL"] = "滚轮",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "亮起：在此标签页任意位置转动鼠标滚轮，都会购买金框中的交易，闪电标记需已显示半秒。未亮：滚轮滚动列表。每次打开拍卖行时，按钮都会恢复为未亮。",
  ["The wheel buys. Press the button to scroll again"] = "滚轮正在购买。再按一次按钮恢复滚动",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "开启后，DEALS 列表中的购买按钮带有闪电标记时会立即购买。鼠标指针移到该行片刻后，标记就会出现。如果提前点击，按钮会显示“...”，直到标记出现：再点一次即可购买。只有情况发生变化时才会打开购买窗口。关闭时，购买按钮总是打开购买窗口。",
  ["Buying"] = "购买中",
  ["Post with the mouse wheel"] = "用鼠标滚轮上架",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "亮起：在此标签页任意位置转动鼠标滚轮，都会上架金框中的物品，物品需已显示半秒。将光标停在另一件物品上，滚轮就会上架那一件。会让你亏钱的物品，或游戏要求确认的物品，会被跳过。未亮：滚轮滚动列表。每次打开拍卖行时，按钮都会恢复为未亮。",
  ["The wheel posts. Press the button to scroll again"] = "滚轮正在上架。再按一次按钮恢复滚动",
  ["Passed over %s: %s"] = "已跳过 %s：%s",
  ["the game asks you to confirm it"] = "游戏要求你确认",
  ["Stress exit unit"] = "压力退出单价",
  ["Stress profit"] = "压力利润",
  ["THE BOOK"] = "挂单簿",
  ["TREND"] = "走势",
  ["Tell GoldCap what you actually paid for these units."] = "告诉 GoldCap 你实际为这些物品付了多少。",
  ["The Auction House would not quote a deposit, so the cost is unknown."] = "拍卖行没有给出手续费，因此成本未知。",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Companion 正在同步，但该插件读不懂它写入的内容：",
  ["The auction house did not answer. Try again"] = "拍卖行没有响应。请重试",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "榜单是按导入的快照分级的，实时挂单簿并不支持这个结论。",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "按钮会先等待片刻才可按下，因此误双击不会触发。",
  ["The cancel did not go through: the lot is still listed"] = "取消未成功：该批仍在上架中",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "最便宜的挂单已不再明显低于参考价格。",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "已有同一件物品以更低价格上架。再压低价格出售，利润太少，不值得冒险。",
  ["Waiting for a fresh look at this piece's market."] =
    "正在等待重新查看这件装备的行情。",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "这是实时查询拍卖行后，别人当前挂出的最低价。你自己的挂单已排除，因此这个数字不会自己追着自己往下走。",
  ["The data for this item is malformed, so GoldCap refuses to guess."] = "该物品的数据有误，GoldCap 拒绝靠猜。",
  ["The liquidity data is not reliable enough to act on."] = "流动性数据的可靠度不足以据此下手。",
  ["The market value is an estimate, not a measurement."] = "该市场价是估算，不是实测。",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "单次购买最多可买的数量。物品的销售速度仍可能让实际数量更少。",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "价格数据已超过三小时。同步 Companion 后执行 /reload。插件只在界面加载时读取数据。",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "价格已核对。售出速度无处可测，这一笔要你自己判断。",
  ["The price is falling; buying into it is how you get stuck."] = "价格正在下跌，此时接手正是被套的方式。",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "价格是最后一次取得的报价，最多两分钟前。若在确认前发生变化，会放弃本次上架，而不是按旧价发出。",
  ["The price moved: part of this quote may be above your price"] = "价格变了：这次报价可能有一部分高于你的价格",
  ["The price moved and the trade is no longer safe."] = "价格变动了，这笔交易不再安全。",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "扣掉 5% 手续费和上架费后，利润达不到你设定的下限。",
  ["What this buy would make is under your minimum profit."] =
    "这笔购买带来的利润低于你设定的最低利润。",
  ["There is no undo. Clicking asks for a second click to confirm."] = "无法撤销。点击后需再点一次确认。",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "这是服务器物品，而 GoldCap 只校验商品类价格。",
  ["Too few sellers to read a real price."] = "卖家太少，读不出真实价格。",
  ["Too little of what is listed actually sells."] = "挂出来的货里真正卖掉的太少。",
  ["Too little price history to trust the value."] = "价格历史太少，无法信任这个估值。",
  ["Total cost to buy this auction"] = "买下该拍卖的总花费",
  ["Type a price in gold, or clear the box to use GoldCap's"] = "按金币输入价格，或清空输入框以使用 GoldCap 的价格",
  ["UNDERCUT"] = "压一档",
  ["UNDERCUT %d"] = "被压价 %d",
  ["UNIT"] = "单价",
  ["Unit price"] = "单价",
  ["Unknown"] = "未知",
  ["Unknown item"] = "未知物品",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "显示为未知说明成本侧不完整。用“填写成本”补上。",
  ["VERDICT"] = "判定",
  ["Verdict"] = "判定",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "等待拍卖行 %d",
  ["WATCH"] = "观察",
  ["WATCH (computed SAFE)"] = "WATCH（计算结果为安全）",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "观察 = 实时检查拒绝了它。将鼠标移到该行可看原因",
  ["WHAT TO DO"] = "该怎么做",
  ["WHAT YOU PAID"] = "你的成本",
  ["Waiting for Auction House…"] = "等待拍卖行…",
  ["Waiting for a live price"] = "等待实时价格",
  ["Waiting for the Auction House…"] = "等待拍卖行…",
  ["Waiting for the purchase to finish…"] = "等待购买完成…",
  ["Watching closely: %d item%s"] = "密切关注：%d 个物品%s",
  ["Watching: pinned, but not a deal right now"] = "关注中：已置顶，但当前不算交易",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "按仍在手的买入记录平均，一件实际花了你多少。",
  ["What to do"] = "该做什么",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "若按市场价卖出，一件能净落多少：售价减去 5% 拍卖行抽成，再减去你的成本。",
  ["Won't buy"] = "不买",
  ["Worst case back"] = "最坏情况回款",
  ["YOUR LOTS"] = "你的上架",
  ["YOUR PRICE"] = "你的价格",
  ["You can pay for it now."] = "你现在就付得起。",
  ["You get"] = "到手",
  ["You paid"] = "你的成本",
  ["You pay"] = "你支付",
  ["You would get"] = "你会拿回",
  ["You would pay"] = "你会支付",
  ["Your call"] = "由你决定",
  ["Your cap"] = "你的上限",
  ["Your gold has not grown lately, so there is no pace to estimate."] = "你的金币最近没有增长，所以无法估算速度。",
  ["Your minimum"] = "你的最低要求",
  ["Your price"] = "你的价格",
  ["a purchase landed that GoldCap could not attribute"] = "到账了一笔 GoldCap 无法归属的购买",
  ["a purchase landed that GoldCap could not price"] = "到账了一笔 GoldCap 不知道价格的购买",
  ["a unit, at or under your price of %s"] = "单价，不高于你的价格 %s",
  ["a vendor sells it"] = "商人出售",
  ["a vendor sells it for %s each"] = "商人出售，每个 %s",
  ["a vendor sells it for %s each · the auction house asks %s"] = "商人出售，每个 %s · 拍卖行要价 %s",
  ["alert group · %d hits"] = "提醒组 · %d 条命中",
  ["already in your bags and bank"] = "背包和银行里已经有了",
  ["another purchase is in flight"] = "另一笔购买仍在进行中",
  ["at a vendor"] = "商人出售",
  ["at a vendor · %s each"] = "商人出售 · 每个 %s",
  ["bought"] = "已购买",
  ["buy %d of %d"] = "购买 %d/%d 个",
  ["buy %d of %d, have %d in bags and bank"] = "购买 %d/%d 个，背包和银行里有 %d 个",
  ["buying..."] = "购买中...",
  ["cap: alert target"] = "上限：提醒目标价",
  ["cheapest seen %s"] = "见过的最低价 %s",
  ["confirming..."] = "确认中...",
  ["craft"] = "制作",
  ["craft it for %s each"] = "制作成本每个 %s",
  ["craft it for %s each · %s here"] = "制作成本每个 %s · 这里 %s",
  ["craft it yourself"] = "请自己制作",
  ["craft it · %s each"] = "制作 · 每个 %s",
  ["craft it: %s = %s each"] = "制作：%s = 每个 %s",
  ["deals %s · items %s · filtered %s"] = "交易 %s · 物品 %s · 已过滤 %s",
  ["done"] = "完成",
  ["from %s"] = "来自 %s",
  ["deals %s · items %s"] = "交易 %s · 物品 %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "服务器截断了完整扫描：仅按最低价找出的交易",
  ["in bags %d · in bank %d"] = "背包 %d · 银行 %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "背包 %d · 银行 %d · 邮箱 %d",
  ["includes %d for crafting %s"] = "其中 %d 个用于制作 %s",
  ["no answer. Check your mail"] = "没有回应。请查看邮箱",
  ["nothing at or under your cap of %s"] = "没有不高于你上限 %s 的",
  ["nothing on offer"] = "无人出售",
  ["on %s"] = "在 %s",
  ["over your cap"] = "超出上限",
  ["plan updated on goldcap.gg"] = "计划已在 goldcap.gg 更新",
  ["price moved to %s"] = "价格变为 %s",
  ["purchase failed. Try again"] = "购买失败。请重试",
  ["right-click to skip or change the cap"] = "右键可跳过或修改上限",
  ["seen %s ago"] = "%s 前看到",
  ["skipped for now"] = "暂时跳过",
  ["skipped for this session, it stays on the list"] = "本次登录已跳过，仍留在清单中",
  ["still on the list: %d at a vendor · %d to craft"] = "清单中还有：商人出售 %d 个 · 待制作 %d 个",
  ["sure profit: a vendor pays %s each"] =
    "稳赚：商人每件收购 %s",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "按你扫描的拍卖行估价每件 %s 转售，扣除 5%% 手续费和押金；速度未知",
  ["Checked against the live auction house a moment ago."] =
    "刚刚已对照实时拍卖行核对。",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "高于最低价，处于低价四分位内 · 前面有 %s 件",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "高于最低价，处于当日可达价内 · 前面有 %s 件",
  ["age %ss"] = "%s 秒前",
  ["another purchase took over: nothing was confirmed"] = "另一笔购买已接手：没有确认任何购买",
  ["any figure here would be invented out of the very number being refused"] =
    "这里的任何数字都只能凭那个被否决的数值编出来",
  ["at or under your price. Click Buy to purchase"] = "不高于你的价格。点击购买",
  ["auto off"] = "自动已关闭",
  ["auto-synced %dh ago"] = "%d 小时前自动同步",
  ["auto-synced data for %s loaded (%s old)"] = "已加载 %s 的自动同步数据（已过 %s）",
  ["auto-synced data stale: /goldcap import"] = "自动同步的数据已过期：/goldcap import",
  ["auto: paused"] = "自动：已暂停",
  ["auto: browsing gear"] = "自动：装备轮巡中",
  ["below the %s breakeven"] = "低于保本价 %s",
  ["below cost"] = "低于成本",
  ["below the %s you paid"] = "低于你付出的 %s",
  ["big buy"] = "大额购买",
  ["bought %d"] = "已购买 %d 件",
  ["bought %d x %s"] = "已购买 %d 件 · %s",
  ["bought %d after AH close"] = "拍卖行关闭后购买 %d 件",
  ["buying commodity..."] = "正在购买商品...",
  ["cheapest not yours %s"] = "非你的最低价 %s",
  ["checking live price..."] = "正在检查实时价格...",
  ["checking live safety..."] = "正在实时检查安全性...",
  ["clears in ~%dd"] = "约 %d 天售罄",
  ["clears in ~%dh"] = "约 %d 小时售罄",
  ["commodity purchase failed"] = "商品购买失败",
  ["confirmed commodity purchase failed after AH close"] = "拍卖行关闭后已确认的商品购买失败",
  ["confirming purchase..."] = "正在确认购买...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "成本数据不完整。设置成本后才能获得重新上架建议",
  ["crafted %s"] = "制造 %s",
  ["due, will be asked next pass"] = "到期，下一轮会查询",
  ["fair"] = "一般",
  ["far below market"] = "远低于市场价",
  ["finish the pending buy first"] = "请先完成进行中的购买",
  ["first in line"] = "排在第一位",
  ["tied with %s"] = "与 %s 同价",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "花费 %s。按你 %d%% 的单次购买上限，这个角色需要持有 %s。",
  ["fresh"] = "最新",
  ["full scan already in progress"] = "完整扫描已在进行中",
  ["full scan interrupted. Confirm your purchase"] = "完整扫描被中断。请确认你的购买",
  ["full scan stalled. Press Full Scan to retry"] = "完整扫描卡住了。按扫描重试",
  ["full scan stalled, retrying shortly"] = "完整扫描卡住了，稍后重试",
  ["full scan stopped. Press %s to run it again"] = "完整扫描已停止。按 %s 重新运行",
  ["gone / price changed"] = "已消失 / 价格已变",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "在 WoW: Forever 中，goldcap.gg 的价格通过 GoldCap Companion 获取，而不是粘贴字符串。",
  ["strong"] = "高",
  ["hold"] = "持有",
  ["identity unresolved (variant item, not priced by design)"] =
    "无法识别（变体物品，按设计不计价）",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "如果买下全部 %d 件，再按现在挂着的价格卖回去",
  ["ilvl %d"] = "物品等级 %d",
  ["import %dh old"] = "导入数据已过 %d 小时",
  ["import stale: /goldcap import or /goldcap companion"] =
    "导入数据已过期：/goldcap import 或 /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "已导入 %d 个物品 · %s（%s）。价格现已生效。",
  ["in the mail"] = "在邮件中",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "是这个市场能消化的量。再多就是压在手里的库存",
  ["item %d"] = "物品 %d",
  ["%s: %s"] = "%s：%s",
  ["item level %d+"] = "物品等级 %d+",
  ["item variant unresolved"] = "物品变体未确定",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "最近 24 小时：%d 笔销售、总额 %s、手续费 %s、%d 笔购买、支出 %s",
  ["last live price %s ago"] = "最近实时价格，%s前",
  ["leave these alone"] = "这些不用动",
  ["level %d"] = "等级 %d",
  ["listing gone: already bought out or price changed"] = "挂单已消失：已被买走或价格已变",
  ["listing gone: bought out or repriced"] = "该拍卖已消失：被买走或改价",
  ["live safety confirmed. Click Buy to purchase"] = "已实时确认安全。点击购买",
  ["live verification required"] = "需要实时验证",
  ["the cheapest is %s, your cap is %s"] = "最低价 %s，你的上限 %s",
  ["the run changed. Start again"] = "清单已变化。请重新开始",
  ["took too long. Try again"] = "耗时过长。请重试",
  ["usually cheapest around %s · %d%%"] = "通常在 %s 左右最便宜 · %d%%",
  ["vendor"] = "商人",
  ["vs %s at the auction house · right-click to buy it whole"] = "对比拍卖行 %s · 右键改为整件购买",
  ["vs %s at the auction house · right-click to split"] = "对比拍卖行 %s · 右键拆成材料",
  ["weak"] = "低",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "手动导入。Companion 会自动更新：/goldcap companion",
  ["market %s"] = "市场 %s",
  ["needs %s"] = "需要 %s",
  ["needs a fresh price. Press REFRESH"] =
    "需要最新价格。请点击刷新",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "服务器没有返回确认。购买仍可能已完成，请检查邮件。关闭此窗口不会撤销它。",
  ["no cost"] = "无成本",
  ["no cost for %d"] = "%d 件无成本",
  ["no live price yet"] = "还没有实时价格",
  ["no live price"] = "无实时价格",
  ["no live quote yet, pricing…"] = "尚无实时报价，正在定价…",
  ["no market figure for caged pets"] = "笼中宠物没有市场数据",
  ["no market figure for this item level"] = "此物品等级没有市场数据",
  ["Makes %s"] = "制作：%s",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "还没有价格：/goldcap companion 或 /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] = "未收到购买确认。点取消后重试",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "尚未记录任何销售。在加载 GoldCap 的情况下打开邮箱，系统会从账单中读取",
  ["no stock in bags or listed, nothing to price for"] = "背包没有库存也未上架，没有可查价的对象",
  ["none"] = "无",
  ["not enough gold: total %s, you have %s"] = "金币不足：共需 %s，你有 %s",
  ["not enough gold for this quote. Cancel"] = "该报价所需金币不足。取消",
  ["not enough gold on this character: you need %s"] = "此角色金币不足：需要 %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "剩余数量不足以买这么多，正在重新检查还剩多少...",
  ["not ready to cancel"] = "尚未可取消",
  ["not ready to post"] = "尚未可上架",
  ["nothing listed"] = "没有挂单",
  ["nothing listed: posts at your price"] = "没有挂单：按你的价格上架",
  ["of %d"] = "/ %d",
  ["off"] = "关",
  ["oldest units sell first"] = "最早的货先卖出",
  ["on"] = "开",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "打开一次拍卖行，GoldCap 才能知道这些物品的出售方式",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "或用 /goldcap import 粘贴 goldcap.gg 的字符串。",
  ["paid sale unresolved"] = "已到账的销售未匹配",
  ["placing bid..."] = "正在出价...",
  ["previous commodity purchase settled. %s to re-check the price"] = "上一笔商品购买已结算。按 %s 重新检查价格",
  ["price changed after you closed the buy window: nothing was bought"] =
    "关闭购买窗口后价格变了：没有买到任何东西",
  ["price confirmed. Click Buy to purchase"] = "价格已确认。点击购买",
  ["price rose %.1fx, still safe. Confirm"] = "价格上涨 %.1f 倍。仍然安全，请确认",
  ["price stands %d of %d"] = "价格排第 %d / %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "已载入的价格来自 %s（%s），但你所在的区域是 %s，所有折扣与利润都是按另一个市场计算的",
  ["purchase canceled"] = "购买已取消",
  ["purchase complete"] = "购买完成",
  ["purchase identity unresolved"] = "购买归属未确定",
  ["purchase pending exact cost"] = "购买等待精确成本",
  ["purchase total unavailable. Check your mail"] = "无法获取购买总额。请查看邮箱",
  ["quote %s. Click Confirm to buy"] = "报价 %s。点击确认购买",
  ["quote %ss ago"] = "报价 %s 秒前",
  ["quote expired. Refresh to re-check the price"] = "报价已过期。按刷新重新检查价格",
  ["quote expires in %d s. Click Confirm to buy"] = "报价将在 %d 秒后过期。按确认购买",
  ["re-checking what remains at a safe price..."] = "正在重新检查安全价位还剩多少...",
  ["recent sales (newest first):"] = "最近的销售（从新到旧）：",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "地区 %s · 内置：%d 个物品（%s），导入：%s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "已修正 %d 条账目的区域；%d 笔销售重新对上了库存",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "已为 %d 笔未记录物品的销售补上物品；%d 笔重新对上了库存",
  ["relisting now would lock in a loss or a stall. Hold"] = "现在重新上架会锁定亏损或滞销。先保留",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "已删除邮件扫描错误留下的 %d 条重复购买记录",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "不再把 %d 件计为库存：你的角色都已不再持有它们",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "已删除邮件扫描错误留下的 %d 条重复销售记录",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "已移除邮件扫描错误记到错误物品下的购买记录",
  ["sale name ambiguous"] = "销售名称有歧义",
  ["sale proceeds pending"] = "销售款项待入账",
  ["scanning auction house..."] = "正在扫描拍卖行...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "每日售出 %s",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "本次：%d 次狙击，支出 %s，预计利润约 %s",
  ["sniped (listing changed on rescan)"] = "被抢先（重新扫描时挂单已变）",
  ["sniped for "] = "抢到，花费 ",
  ["stack not identified"] = "未识别的堆叠",
  ["starting full scan..."] = "开始完整扫描...",
  ["stopped watching %s"] = "已停止关注 %s",
  ["the Companion wrote prices this addon could not read:"] =
    "Companion 写入的价格，该插件读不懂：",
  ["the auction house has not sent details for these yet"] = "拍卖行尚未发送这些物品的信息",
  ["the import failed (%s)"] = "导入失败（%s）",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "要卖完 %d 件，按每天 %s 件的速度，期间 %s 一直占用着",
  ["unavailable"] = "不可用",
  ["under GoldCap's own floor of %s"] = "低于 GoldCap 自己的下限 %s",
  ["unknown evidence"] = "未知的依据",
  ["waiting for previous commodity purchase to settle"] = "等待上一笔商品购买结算",
  ["waiting for previous search result to settle"] = "等待上一次搜索结果",
  ["waiting..."] = "等待中...",
  ["wall"] = "墙",
  ["wall %s at %s: match its price to sell first"] =
    "%s 件的墙在 %s：定价与它相同即可先卖出",
  ["wall %s at %s behind you"] = "%s 件的墙在 %s，排在你后面",
  ["watching %s closely, re-checked every few seconds"] = "密切关注 %s，每几秒重新检查一次",
  ["worst case, selling all %d back into the price standing there now"] =
    "最坏情况下，把全部 %d 件按现在挂着的价格卖回去",
  ["worth cancelling"] = "值得取消",
  ["would sell at a loss"] = "卖出会亏损",
  ["you have enough gold for this now. Check again"] = "现在金币已足够。点击检查重新检查",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "你还没有导入服务器价格。请安装 GoldCap Companion（/goldcap companion）或粘贴 goldcap.gg 的字符串（/goldcap import）。",
  ["you take %d"] = "买入 %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "你的游戏客户端没有这种语言的字体，文字会显示为空白方块",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "你的导入数据已过 %d 小时。价格可能有偏差。请从 goldcap.gg 粘贴新的字符串（/goldcap import）。",
  ["your price is above every level shown"] = "你的价格高于所有显示的价位",
  ["your scan, %s ago"] = "你的扫描，%s前",
  ["yours"] = "你的",
  ["yours ×%s"] = "你的 ×%s",
  ["~%dd to reach you"] = "约 %d 天轮到你",
  ["~%dh to reach you"] = "约 %d 小时轮到你",
  ["×%d in bags"] = "背包 ×%d",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "背包 ×%d · 按上架会上架其中最大的一堆 %d 件",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "背包 ×%d · 没有 GoldCap 能精确识别的堆叠",
  ["×%d in your bags, ready to list"] = "背包 ×%d，可以上架",
  ["×%d listed"] = "×%d 已上架",
  ["×%d listed at %s each"] = "×%d 已上架，每件 %s",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · 购买 %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · 制作 %s · %s",
  ["- = nothing is checking this row right now"] = "- = 目前没有在检查该行",
  ["… = a live check is queued for this row"] = "… = 该行的实时检查已排队",
  ["no answer %ds ago, resting"] = "%d 秒前无应答，暂歇",
  ["the last attempt is still settling, checking the price again..."] =
    "上一次尝试仍在结算，正在重新核对价格...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "挂单价不高于你在 goldcap.gg 设定的价格（分组：%s）",
  ["AUTO · PAUSED: BUY WINDOW"] = "自动 · 已暂停：购买窗口",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "购买窗口打开时暂停。完成购买或关闭窗口后，自动会继续。",
  ["AUTO · PAUSED: YOUR SEARCH"] = "自动 · 已暂停：你的搜索",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "你在拍卖行搜索框里输入时暂停。离开搜索框几秒后继续。",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "自动 · 已暂停：邮箱已打开",
  ["AUTO · PAUSED: OTHER TAB"] = "自动 · 已暂停：其他标签页",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "拍卖行的其他标签页打开时暂停：出售、拍卖，或其他插件的标签页，例如 Auctionator 的 Selling。扫描会替换那个标签页显示的内容。点击拍卖行底部的购买或 GoldCap 标签页，自动会继续。",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] = "离开那个标签页后扫描开始：点击购买或 GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] = "邮箱打开时暂停。关闭邮箱后，自动会继续。",
  ["AUTO · PAUSED: SELL TAB"] = "自动 · 已暂停：出售标签页",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "出售标签页打开时暂停：它用同一个搜索为你的背包定价。回到交易页，自动会继续。",
  ["AUTO · PAUSED: BUY TAB"] = "自动 · 已暂停：BUY 标签页",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "BUY 标签页打开时暂停：它用同一个搜索查询价格。回到交易页，自动会继续。",
  ["AUTO · WAITING FOR YOU"] = "自动 · 等你操作完",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "你在拍卖行自带的面板里上架、购买或浏览时会等待。你一停下就开始。",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "自动 · 等待：你在拍卖行的搜索",
  ["AUTO · WAITING: ANOTHER ADDON"] = "自动 · 等待：其他插件",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "等待，以免扫描替换掉拍卖行购买列表里你自己的搜索结果。点击自动或扫描即可继续。",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "正在等待其他插件搜索拍卖行（例如 Auctionator 的扫描），以免打断它的搜索。它结束几秒后，自动会自行继续。",
  ["Market %s · unverified until a live Check"] = "市场 %s · 实时核对前未经验证",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "全市场数据：%d 种商品，%d 种有销售数据，%d 件服务器物品（%s 前，%d KB）",
  ["whole-market data not in use: %s"] = "未使用全市场数据：%s",
  ["it is %s old, and the prices you imported are newer"] = "它是 %s 前的数据，你导入的价格更新",
  ["it is for another region than the prices loaded"] = "它属于与已载入价格不同的地区",
  ["its date cannot be right. Check this computer's clock"] = "其日期不可能正确。请检查这台电脑的时钟",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "本次载入其他价格时已被搁置。输入 /reload 可重新使用",
  ["On the AH now"] = "拍卖行当前",
  ["Cheapest"] = "最便宜",
  ["%s listed · %d min ago"] = "在售 %s · %d 分钟前",
  ["%s listed · just now"] = "在售 %s · 刚刚",
  ["it could not be read (%s)"] = "无法读取（%s）",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "它来自这个版本的 GoldCap 不支持的地区。请更新插件",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "这个版本的 GoldCap 无法读取它的格式。请更新插件",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "它超出了这个版本的 GoldCap 能读取的大小。请更新插件",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "Companion 写入的是空数据。请等它再次同步后执行 /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "Companion 写入的数据不含任何价格。请等它再次同步后执行 /reload",
  ["Scanning the auction house…"] = "正在扫描拍卖行…",
  ["do not close the auction house"] = "请勿关闭拍卖行",
  ["%s lots scanned and saved"] = "已扫描并保存 %s 个拍卖项",
  ["%s items scanned and saved"] = "已扫描并保存 %s 件物品",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "完整扫描仍在冷却中(还剩 %d 分钟)。期间改用浏览方式扫描",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "拍卖行未响应完整扫描。改用浏览方式扫描",
  ["reading the auction house: %s of %s lots"] = "正在读取拍卖行:%s / %s 个拍卖项",
  ["receiving the auction house list: %s lots so far"] = "正在接收拍卖行列表:目前 %s 个拍卖项",
  ["The scan found nothing to save"] = "扫描没有找到可保存的内容",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "扫描整个拍卖行以获取价格:完整列表最多每 15 分钟一次,期间通过浏览进行扫描。打开拍卖行时 GoldCap 也会自动扫描。",
  ["Next full list in %d min."] =
    "%d 分钟后可获取下一份完整列表。",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "下一份完整列表已可获取：按“扫描”，或由“自动”自行请求。",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "你的背包:%s 卖给商人,%s 在拍卖行(已扣除手续费)",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "出售标签的上架按钮会列出所有价值高于商人收购价的物品,每次点击上架一件。",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "你的背包:%s 卖给商人。扫描拍卖行以查看在那里能卖多少。",
  ["a vendor pays more: sell it there"] =
    "商人出价更高：卖给他",
  ["vendor pays more"] =
    "商人出价更高",
  ["Below vendor"] =
    "低于商人价",
  ["Under market"] =
    "低于市场价",
  ["stress exit, %s each"] = "紧急出售，每个 %s",
  ["sold at the AH value, %s"] = "按拍卖行价值出售，%s",
  ["Sold at the AH value of %s, the %d make %s."] = "按拍卖行价值 %s 出售，这 %d 个可赚 %s。",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "如果必须立即出售，比下一个挂单便宜 1 铜，按 %s：%s。",
  ["STRESS EXIT"] = "紧急出售",
  ["This visit"] = "本次访问",
  ["Bought: %d, spent: %s"] = "已购买：%d，花费：%s",
  ["What they should make once sold: %s"] = "售出后预计利润：%s",
  ["1 buy"] = "1 次购买",
  ["%d buys"] = "%d 次购买",
  ["profit once all of it sells"] = "全部售出后的利润",
  ["deals sniped"] = "买到的交易",
  ["spent"] = "花费",
  ["return"] = "回报率",
  ["Best finds"] = "最佳收获",
  ["bought for %s"] = "以 %s 购入",
  ["bought %d for %s"] = "购入 %d 个，花费 %s",
  ["Click for your best finds."] = "点击查看你的最佳收获。",
  ["Not looking for deals"] = "未在寻找交易",
  ["Press AUTO to start"] = "点击“自动”开始",
  ["Waiting for you to buy, %s s"] = "等待你购买，%s 秒",
  ["Waiting for you, %s s"] = "等待你，%s 秒",
  ["Waiting, %s s"] = "等待中，%s 秒",
  ["Scanning the auction house"] = "正在扫描拍卖行",
  ["Looking for new listings"] = "正在寻找新上架",
  ["Looking through pets"] = "正在浏览宠物",
  ["Looking through armor"] = "正在浏览护甲",
  ["Looking through weapons"] = "正在浏览武器",
  ["Next check in %s s"] = "%s 秒后再次检查",
  ["Checking %s items"] = "正在检查 %s 件物品",
  ["Looking through the auction house"] = "正在浏览拍卖行",
  ["Looking for deals"] = "正在寻找交易",
  ["No deals"] = "没有交易",
  ["1 deal"] = "1 笔交易",
  ["%s in the last 5 min"] = "最近 5 分钟 %s",
  ["%s in 5 min"] = "5 分钟内 %s",
  ["AUTO in the last 5 minutes"] = "最近 5 分钟的自动",
  ["Looked cheap"] = "看起来便宜",
  ["Checked at the auctioneer"] = "已在拍卖师处核对",
  ["Worth buying"] = "值得购买",
  ["A full scan is running."] = "正在进行完整扫描。",
  ["The next full scan is in %s min."] = "下次完整扫描在 %s 分钟后。",
  ["A full scan can start now."] = "现在可以开始完整扫描。",
  ["Searching"] = "寻找中",
  ["Scanning"] = "扫描中",
  ["ALL ON GOLDCAP.GG"] = "全部记录：GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "%s 或更低时买入，商人收购价 %s",
  ["buy at %s or less, AH value %s"] = "%s 或更低时买入，拍卖行价值 %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "以 %s 或更低购买：商人每件收购价 %s。此次购买可赚 %s。",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "以 %s 或更低购买：拍卖行估价（上架数量中最便宜的十分之一的要价）为 %s。转售速度未知，因此比商人交易更冒险。扣除 5%% 手续费和押金后，此次购买可赚约 %s。",
  ["under the vendor price. Click Buy to purchase"] =
    "低于商人收购价。点击购买",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "远低于市场价，转售速度未知。点击购买",
  ["No deals in your last scan."] =
    "上次扫描没有交易。",
  ["Full scan of the auction house…"] = "正在完整扫描拍卖行…",
  ["Deals appear as soon as the scan finds them."] =
    "扫描一找到交易就会显示。",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap 会寻找定价低于价值的物品。点击扫描可再次扫描。",
  ["No scan of this auction house yet."] =
    "这个拍卖行还没有扫描过。",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "打开拍卖行时 GoldCap 会扫描；点击此板上的扫描可再次扫描。",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "在 WoW: Forever 中，GoldCap 的价格来自你自己对拍卖行的扫描。",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "打开拍卖行，GoldCap 会为你扫描；在交易标签页点击扫描可以再次扫描。",
  ["%ds"] = "%d秒",
  ["%dm"] = "%d分钟",
  ["%dh"] = "%d小时",
  ["%dd"] = "%d天",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 位扫描者，%s前",
  ["%d scanners, %s ago"] = "%d 位扫描者，%s前",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "按玩家扫描的拍卖行估价每件 %s 转售，扣除 5%% 手续费和押金；速度未知",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "按近期成交价每件 %s 转售，扣除 5%% 手续费和押金；每天约卖出 %s 件",
  ["Shared with goldcap.gg on your next /reload"] = "将在你下次 /reload 时分享到 goldcap.gg",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "你的扫描结果保存在这台电脑上。GoldCap Companion 会把它们分享到 goldcap.gg，并带回所有人的价格。",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "GoldCap Companion 会在每次 /reload 后把你的扫描分享到 goldcap.gg，并带回所有人的价格。",
  ["You opened %s: its first %s prices are yours."] =
    "你开启了 %s：这里最先的 %s 个价格来自你。",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "你的扫描更新了 %s 个价格(%s)。其中 %s 个在过去 24 小时内没有其他人扫描过。",
  ["Your scan updated %s prices on %s."] =
    "你的扫描更新了 %s 个价格(%s)。",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d / %d 笔有成本",
  ["%d sales, after the cut"] = "%d 笔销售，已扣手续费",
  ["1 sale, after the cut"] = "1 笔销售，已扣手续费",
  ["set cost"] = "设置成本",
  ["RECEIPT"] = "收据",
  ["AGAINST TODAY'S MARKET"] = "对比今日市价",
  ["FINISH THIS SALE"] = "完成这笔销售",
  ["%d sold at %s"] = "%d 件，单价 %s",
  ["Auction house"] = "拍卖行",
  ["Auction house, 5%"] = "拍卖行 5%",
  ["%d%% above"] = "高出 %d%%",
  ["%d%% under"] = "低了 %d%%",
  ["at the market"] = "按市价",
  ["you %s"] = "你 %s",
  ["Paid each"] = "单件成本",
  ["SAVE"] = "保存",
  ["%d MORE IN BAGS · SELL"] = "背包里还有 %d · SELL",
  ["1 MORE IN BAGS · SELL"] = "背包里还有 1 · SELL",
  ["sold today at %s"] = "今天 %s 售出",
  ["sold %s at %s"] = "%s %s 售出",
  ["sold, the money is in your mail"] = "已售出，款项在邮件中",
  ["This sale could not be matched to its stock."] = "无法将这笔销售与库存对应。",
  ["%d DAYS"] = "%d天",
  ["TODAY"] = "今天",
  ["YESTERDAY"] = "昨天",
  ["SUN"] = "周日",
  ["MON"] = "周一",
  ["TUE"] = "周二",
  ["WED"] = "周三",
  ["THU"] = "周四",
  ["FRI"] = "周五",
  ["SAT"] = "周六",
  ["YOU GOT"] = "到手",
  ["%d here · all on goldcap.gg"] = "此处 %d 笔 · 全部见 goldcap.gg",
  ["cost known for %d of %d"] = "已知成本 %d / %d",
  ["%s of %s"] = "%s / %s",
  ["%s · gold %s, bags %s"] = "%s · 金币 %s，背包 %s",
  ["set the riding cost: %s"] = "设置坐骑费用：%s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d天",
  ["profit · synced %s ago"] = "利润 · %s 前同步",
  ["after the AH cut · synced %s ago"] = "已扣手续费 · %s 前同步",
  ["BEST SALE"] = "最佳销售",
  ["%s profit"] = "利润 %s",
  ["no sale with a known profit yet"] = "还没有已知利润的销售",
  ["OPEN SELL"] = "打开 SELL",
  ["Find an item"] = "查找物品",
  ["JUST SOLD"] = "刚刚售出",
  ["reaches goldcap.gg on /reload or logout"] = "/reload 或登出后同步到 goldcap.gg",
  ["ON GOLDCAP.GG"] = "GOLDCAP.GG 上",
  ["latest %d of %d · the rest on goldcap.gg"] = "最近 %d 笔 / 共 %d 笔 · 其余在 goldcap.gg",
  ["last %d days"] = "最近 %d 天",
  ["%d sales · %s"] = "%d 笔销售 · %s",
  ["1 sale · %s"] = "1 笔销售 · %s",
  ["You got"] = "到手",
  ["You paid (%s)"] = "你的成本 (%s)",
  ["%s each"] = "每个 %s",
  ["Sniper"] = "狙击",
  ["BUY list"] = "BUY 清单",
  ["set by you"] = "你填写的",
  ["the auction house"] = "拍卖行",
  ["crafted"] = "制作",
  ["The profit is worked out once the money arrives."] = "利润将在款项到账后计算。",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap 没有看到这次购买，因此无法显示利润。请在 SELL 中填写它的成本。",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] = "加载 GoldCap 后打开邮箱，你的销售就会显示在这里。",
  ["List something in SELL first."] = "请先在 SELL 中上架一些物品。",
  ["No sales match “%s” today."] = "“%s”：今天没有匹配的销售。",
  ["No sales match “%s” in these %d days."] = "“%s”：这 %d 天内没有匹配的销售。",
  ["No sales today."] = "今天没有销售。",
  ["No sales in these %d days."] = "这 %d 天内没有销售。",
  ["▲%d%% over the alert target"] = "▲高于提醒目标价 %d%%",
  ["▲%d%% over usual"] = "▲高于平时 %d%%",
  ["▲%d%% over your cap"] = "▲高于你的上限 %d%%",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap：金色边框中的奖励在拍卖行最值钱（%s）。",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "背包中有 1 件物品在拍卖行更值钱（+%s）。留着去拍卖行卖吧。",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "背包中有 %d 件物品在拍卖行更值钱（+%s）。留着去拍卖行卖吧。",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "购买一件 · %s",
  ["not enough gold"] = "金币不足",
  ["set a cap first"] = "请先设置上限",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d 件",
  ["%s · 1 lot"] = "%s · 1 件",
  ["%s · over your cap"] = "%s · 超出上限",
  ["no cap for this item. Right-click the line to set one"] = "此物品没有上限。右键点击该行即可设置",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "购买 %d · %s",
  ["BUY · %s"] = "购买 · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "找不到该物品。请 Shift+点击它，或输入其物品 ID。",
  ["Item to add"] = "要添加的物品",
  ["Make a list once, buy it here at or under your price."] = "只需建一次清单，在这里以你的价格或更低价买入。",
  ["Remove from the list"] = "从清单中移除",
  ["or plan a whole profession on goldcap.gg"] = "或在 goldcap.gg 上规划整个专业",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "隐藏详情 ▲",
  ["SHOW DETAILS ▼"] = "显示详情 ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] = "计划已在 goldcap.gg 更新 · +%d -%d 行",
  ["~ goldcap.gg market value, no live quote yet"] = "~ goldcap.gg 市场价，尚无实时报价",
  ["→ needs price"] = "→ 需要价格",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "游戏还没有加载 %d 件物品，已略过。请稍后再导出一次。",
  ["%s and %d more"] = "%s，以及另外 %d 个",
  ["+ New"] = "+ 新建",
  ["Add to favourites"] = "加入收藏",
  ["Added %d items to %s."] = "已将 %d 件物品加入“%s”。",
  ["%s (%d versions)"] = "%s（%d 个版本）",
  ["Added %d× %s to %s."] = "已将 %d× %s 加入“%s”。",
  ["Added %d× %s to a new list, %s."] = "已将 %d× %s 加入新清单“%s”。",
  ["Copy as a TSM item list"] = "复制为 TSM 物品列表",
  ["Copy for Auctionator"] = "复制给 Auctionator 用",
  ["Delete"] = "删除",
  ["Delete %s? This cannot be undone."] = "删除“%s”？此操作无法撤销。",
  ["Delete this list…"] = "删除此清单…",
  ["Export"] = "导出",
  ["From goldcap.gg: rename or remove it there"] = "来自 goldcap.gg：请在那里重命名或移除",
  ["GoldCap: Import a list"] = "GoldCap：导入清单",
  ["Import a list…"] = "导入清单…",
  ["One list per subgroup"] = "每个子组一个列表",
  ["Import into this list…"] = "导入到此清单…",
  ["Imported %s with %d items."] = "已导入“%s”，共 %d 件物品。",
  ["List %d"] = "清单 %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "清单由 Companion 从 goldcap.gg 同步而来，也可以在这里用“+ 新建”创建。",
  ["Lists: click to switch, make, import or export one"] = "清单：点击以切换、新建、导入或导出清单",
  ["Move down"] = "下移",
  ["Move up"] = "上移",
  ["Name this list"] = "清单名称",
  ["New list"] = "新建清单",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "粘贴来自 goldcap.gg、TSM 或 Auctionator 的清单，然后点“导入”。",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "粘贴来自 goldcap.gg、TSM 或 Auctionator 的清单，然后点“导入”。其中的物品会加入“%s”。",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "按 Ctrl+C 复制，然后在 Auctionator 的“购物”标签页中导入。",
  ["Press Ctrl+C to copy, then import it into a TSM group."] = "按 Ctrl+C 复制，然后导入到 TSM 分组中。",
  ["Remove from favourites"] = "取消收藏",
  ["Rename…"] = "重命名…",
  ["Save"] = "保存",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "游戏无法确定这些是哪件物品：%s。请改为按住 Shift 点击，把它们放进物品框。",
  ["There are no items in this list."] = "这个清单里没有物品。",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "这是 TSM 的压缩分组导出，只有 TSM 能解开。请把它粘贴到 goldcap.gg/list，在那里点“复制为 TSM 分组”，再把结果粘贴到这里。",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "GoldCap 读不懂这个清单。请粘贴来自 goldcap.gg、TSM 或 Auctionator 的清单。",
  ["in game"] = "游戏内",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] = "清单中向商人购买的材料。按 Ctrl+C 复制清单。",
  ["Vendor list"] = "商人清单",
  ["run imported: %s (%d lines)"] = "已导入清单：%s（%d 行）",
  ["the run string is not valid"] = "清单字符串无效",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "下次购买：%s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "添加",
  ["Added %d items to a new list, %s."] = "已将 %d 件物品加入新清单“%s”。",
  ["Clear"] = "清除",
  ["Could not read: %s."] = "无法识别：%s。",
  ["Items to add: %d (%s)"] = "待添加：%d 件（%s）",
  ["Recent:"] = "最近：",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Shift+点击物品，输入名称，或输入物品 ID 加 x 和数量：2589 x20。",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "数量",
  ["Back to %s"] = "返回“%s”",
  ["Click to buy it here. Right-click to add it to a list."] = "点击即可在此购买。右键点击可加入清单。",
  ["Close search"] = "关闭搜索",
  ["How many"] = "数量",
  ["Loading more results…"] = "正在加载更多结果…",
  ["More results"] = "更多结果",
  ["Nothing on sale for “%s”."] = "没有“%s”的在售物品。",
  ["On sale for “%s”: %d"] = "“%s”的在售结果：%d",
  ["Open the auction house to search what's on sale."] = "打开拍卖行即可搜索在售物品。",
  ["PRICE FROM"] = "最低价",
  ["Search again"] = "重新搜索",
  ["Searching the auction house for “%s”…"] = "正在拍卖行搜索“%s”…",
  ["The auction house did not answer. Search again."] = "拍卖行没有回应。请重新搜索。",
  ["Waiting for the auction house…"] = "等待拍卖行…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "这个配方把一种材料变成几种不同的物品（选矿、粉碎、研磨），所以不计算成本",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d：没有找到购买记录，本角色和你的其他角色都没有",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d：只买过其中的 %d 个，其余的没有价格",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d：通过选矿、粉碎或研磨得到，不是购买的",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d：买的是不同的版本，所以不清楚用了哪一个",
  ["%s: %d at the vendor price, %s each"] =
    "%s：%d 个按商人价格计算，每个 %s",
  ["%s: priced from another character's purchases"] =
    "%s：按其他角色的购买记录计价",
  ["%s: %d at the market price, %s each"] =
    "%s：%d 个按市场价计算，每个 %s",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "此成本的一部分是估算值：你没有购买的材料按其当前拍卖行价格计算",
  ["Vendor"] =
    "商人",
  ["SELLING %d"] = "出售 %d",
  ["NOT SELLING %d"] = "不出售 %d",
  ["POST lists these"] = "上架按钮会上架这些",
  ["Tick one to have POST list it."] = "勾选后上架按钮会上架它。",
  ["Selling"] = "出售",
  ["Not selling"] = "不出售",
  ["POST lists it, and so does the key for posting the next item."] = "上架按钮和上架下一个物品的按键都会上架它。",
  ["POST passes it by. Click the item to post it from the bar below."] = "上架会跳过它。点击该物品，即可在下方栏中上架。",
  ["Marked for you: you bought it on DEALS."] = "已自动标记：你在 DEALS 买入了它。",
  ["Click to change."] = "点击更改。",
  ["Done for this visit"] = "本次已处理",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "关闭拍卖行之前，上架会跳过它。点击后，上架会重新上架它。",
  ["Mark what to sell with the circle"] = "用圆圈标记要出售的物品",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "上架按钮要上架的全部物品按这些价格售出后，扣除拍卖行 5% 手续费你能拿到的金额。",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "你的拍卖全部售出后，扣除拍卖行 5% 手续费你能拿到的金额。",
  ["HOW MANY"] = "数量",
  ["MAX"] = "最大",
  ["skipped"] = "已跳过",
  ["posted"] = "已上架",
  ["POST"] = "上架",
  ["SKIP"] = "跳过",
  ["then %s"] = "然后 %s",
  ["need %d"] = "需要 %d",
  ["need %d · have %d"] = "需要 %d · 已有 %d",
  ["cap %s"] = "上限 %s",
  ["no cap"] = "无上限",
  ["%s under your cap"] = "比上限低 %s",
  ["at your cap"] = "正好是上限",
  ["for %d"] = "共 %d 个",
  ["goes into %s"] = "用于 %s",
  ["market price"] = "市场价",
  ["craft %d× (%d per craft)"] = "制作 %d× （每次 %d 个）",
  ["%s spent"] = "花费 %s",
  ["No list yet"] = "还没有清单",
  ["Add to %s"] = "加入“%s”",
  ["Add to a new list"] = "加入新清单",
  ["Add %d to a list"] = "将 %d 个加入清单",
  ["Checking %d gear, pets and recipes…"] = "正在检查装备、宠物和配方（%d）…",
  ["Deals appear here as the auction house answers."] = "拍卖行一有回应，交易就会显示在这里。",
  ["checking items %d of %d"] = "正在检查物品 %d / %d",
  ["deals %s · watching %d items"] = "交易 %s · 正在关注 %d 件物品",
  ["Flips"] = "倒卖",
  ["Rare finds"] = "稀有发现",
  ["No flips on this realm right now"] = "此服务器目前没有可倒卖的物品",
  ["No rare finds on this realm right now"] = "此服务器目前没有稀有发现",
  ["Nothing here you lack"] = "这里没有你缺的",
  ["Only what I lack"] = "只看未收集",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "只显示你的账号尚未收集的物品：外观、宠物、玩具和坐骑，以及此角色尚未学会的配方。",
  ["Not collected"] = "未收集",
  ["Not known by this character"] = "此角色未学会",
  ["Appearance known"] = "外观已收集",
  ["Cheapest of %d realms"] = "%d 个服务器中最便宜",
  ["Among the cheapest 10%% of %d realms"] = "在 %d 个服务器中最便宜的 10%% 之内",
  ["Cheaper than 3 in 4 of %d realms"] = "比 %d 个服务器中的四分之三更便宜",
  ["Sold %d times in 30 days"] = "30 天内售出 %d 次",
  ["Sold once in 30 days"] = "30 天内售出 1 次",
  ["last for %s %s"] = "最近一次 %s，%s",
  ["%d days ago"] = "%d 天前",
  ["1 day ago"] = "1 天前",
  ["%d hours ago"] = "%d 小时前",
  ["1 hour ago"] = "1 小时前",
  ["less than an hour ago"] = "不到 1 小时前",
  ["No sale seen in 30 days"] = "30 天内未见售出",
  ["Sold %d times in 7 days on %d realms"] = "7 天内售出 %d 次，%d 个服务器",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] = "稀有发现：很少售出，所以 GoldCap 不为它定价",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "欢迎使用 GoldCap",
  ["Your GoldCap prices"] = "你的 GoldCap 价格",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap 会在物品的鼠标提示中显示价格。在拍卖行里，GoldCap 标签页提供：",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "找出挂价低于通常成交价的物品，并在你购买前逐一核对。",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "找出挂价低于商人收购价、或远低于通常价格的物品。",
  ["Prices everything in your bags. POST lists it, one item per click."] = "为背包里的所有物品定价。点击 上架 即可上架，每次点击一件物品。",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] = "你卖出了什么，以及 GoldCap 知道买入价的每笔交易的利润。",
  ["Shopping lists for crafting: buys each item up to the price you set."] = "制作用的购物清单：每件物品买到你设定的价格为止。",
  ["No prices for your region yet"] = "还没有你所在区域的价格",
  ["Only the prices GoldCap came with, from %s ago"] = "只有 GoldCap 自带的价格，来自 %s前",
  ["Fresh prices from the Companion, %s ago"] = "来自 Companion 的最新价格，%s前",
  ["The Companion last sent prices %s ago"] = "Companion 上次发送价格是在 %s前",
  ["You pasted these prices %s ago"] = "你在 %s前粘贴了这些价格",
  ["The Companion's prices could not be read"] = "无法读取 Companion 的价格",
  ["Everyone's prices are in, from %s ago"] = "所有人的价格已到，来自 %s前",
  ["The GoldCap Companion brought another auction house's prices."] =
    "GoldCap Companion 带来的是另一个拍卖行的价格。",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "要得到这里的价格：先让这里的扫描完成，输入 /reload，等大约十秒，再输入一次 /reload。",
  ["No prices from other players for this auction house yet"] = "这个拍卖行还没有其他玩家的价格",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "没有你所在服务器的最新价格，所以 DEALS 找不到捡漏。GoldCap Companion 会带来价格并自动保持最新：%s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "你粘贴的价格已经是 %s 前的了。GoldCap Companion 每 30 分钟获取一次最新价格，还会带来你在 goldcap.gg 的分组：%s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion 已经 %s 没有发送价格了。请检查它是否在运行，它的图标在时钟旁边：%s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "无法读取 Companion 写入的内容。请更新 GoldCap 和 GoldCap Companion：%s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion 会把所有 GoldCap 玩家对这个拍卖行的扫描加到你的扫描里，有价格的物品更多，价格也更新：%s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "这个拍卖行还没有其他玩家的价格。如果 GoldCap Companion 没有在运行，请启动它：%s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "已有 %s没有人分享这个拍卖行的扫描了",
  ["Prices from your own scans only"] = "价格仅来自你自己的扫描",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "这些价格随 GoldCap 一起提供，只有 GoldCap 本身更新时才会改变。DEALS 需要你所在服务器的最新价格才能找到东西，在此之前它找不到任何优惠。",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "GoldCap 没有附带你所在地区的价格，因此在 GoldCap Companion 带来价格之前，DEALS 找不到任何优惠。",
  ["New prices reach GoldCap every time you log in or type /reload."] = "每次你登录或输入 /reload，新价格就会送达 GoldCap。",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS 和所有价格都以它上次发送的内容为准。请检查 GoldCap Companion 是否在运行（它的图标在时钟旁边），然后输入 /reload。",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "粘贴的字符串一天内就会过时。GoldCap Companion 每 30 分钟为你获取一次最新价格。",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "价格这么旧时，DEALS 可能显示已经不存在的优惠。GoldCap Companion 每 30 分钟为你获取一次最新价格。",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap 无法读取 Companion 写入的内容（%s）。请更新 GoldCap 和 GoldCap Companion，然后输入 /reload。",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "你自己的扫描和其他所有 GoldCap 玩家的扫描会合并：每件物品以较新的价格为准。",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "你自己的扫描仍然有效。请检查 GoldCap Companion 是否在运行（它的图标在时钟旁边），然后输入 /reload。",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "这段时间你自己的扫描仍然有效。如果 GoldCap Companion 没有运行，请启动它并输入 /reload。",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion 正在运行，会带来 GoldCap 玩家分享的这个拍卖行的每一次扫描，但最近没有新的扫描。你自己的扫描仍然有效。",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap 只知道你自己扫描这个拍卖行时找到的内容。有了 GoldCap Companion，你还能获得这里所有 GoldCap 玩家的扫描：有价格的物品更多，价格也更新。",
  ["Get GoldCap Companion"] = "获取 GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "一个适用于 Windows、macOS 和 Linux 的免费小应用。它每 30 分钟获取一次你所在服务器的价格，无需账号。它的代码在 GitHub 上公开。",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "一个适用于 Windows、macOS 和 Linux 的免费小应用。它每 30 分钟带来所有 GoldCap 玩家在你的拍卖行扫描到的价格，无需账号。它的代码在 GitHub 上公开。",
  ["1. Copy this link (%s) and open it in your browser:"] = "1. 复制这个链接（%s），在浏览器中打开：",
  ["2. Install GoldCap Companion and start it."] = "2. 安装 GoldCap Companion 并启动它。",
  ["3. Back in the game, type /reload."] = "3. 回到游戏后，输入 /reload。",
  ["Not installed on this computer? It is here:"] = "这台电脑上没有安装？在这里：",
  ["The latest version is here:"] = "最新版本在这里：",
  ["/gc companion opens this window again."] = "/gc companion 会再次打开这个窗口。",
  ["Got it"] = "知道了",
  ["Don't remind me"] = "不再提醒",
  ["sells within a day"] = "一天内售出",
  ["sells in about 1 day"] = "约 1 天售出",
  ["sells in about %d days"] = "约 %d 天售出",
  ["Sell here for %s, %s"] = "在本服以 %s 出售，%s",
  ["Sell on %s for %s, %s"] = "在 %s 以 %s 出售，%s",
  ["Pays more on %s, where you have no character: %s, %s"] = "在你没有角色的 %s 卖得更贵：%s，%s",
  ["Among the 5 cheapest of %d realms"] = "%d 个服务器中最便宜的 5 个之一",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "价格已与全地区的实际成交价核对。最好卖在哪里见下方。",
  ["Sell on"] = "出售服务器",
  ["Cheapest realms"] = "最便宜服务器",
  ["Better on"] = "更贵服务器",
  ["under a day"] = "不到一天",
  ["about 1 day"] = "约 1 天",
  ["about %d days"] = "约 %d 天",
  ["top 5 of %d"] = "%d 个中前 5",
  ["this realm"] = "本服务器",
  ["Put in the Warband Bank"] = "存入战团银行",
  ["Take out to sell here"] = "取出在本服出售",
  ["Can't be sold"] = "无法出售",
  ["Warbound until equipped: the auction house refuses it"] = "装备前战团绑定：拍卖行不收",
  ["here: %s, %s"] = "本服：%s，%s",
  ["for %s: %s, %s"] = "去 %s：%s，%s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "然后用那个服务器的角色登录并打开银行：GoldCap 会列出要取出的物品。",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "然后在拍卖行用 GoldCap 的出售页上架。",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "在银行：哪些倒卖物品要存入战团银行带去你的其他服务器，哪些要取出在本服出售。/gc route 随时列出。",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "每件倒卖物品在哪卖随 Companion 的地区数据而来：暂时还没有。",
  ["Nothing in your bags sells notably better on another of your realms."] = "背包里没有在你其他服务器明显卖得更好的东西。",
  ["What to take out of the Warband Bank shows at a bank."] = "要从战团银行取出什么，在银行里显示。",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "分组",
  ["Listed at or under the deal price of a group you follow (%s)"] = "挂单价不高于你关注的分组的捡漏价（%s）",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "每次 1 个",
  ["all you have"] = "全部",
  ["%d h"] = "%d 小时",
  ["not under %d%% of usual"] = "不低于常规价的 %d%%",
  ["not under the cost to craft"] = "不低于制作成本",
  ["%d%% cheaper each time it comes back"] = "每次退回便宜 %d%%",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "你关注的分组：%s",
  ["Marked for you: it is in a group you follow."] = "已自动标记：它在你关注的分组里。",
  ["under group floor"] = "低于分组底价",
  ["the market is under your group's floor. Type a price to post anyway"] = "市价低于你分组的底价。输入价格仍可上架",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "压价很小",
  ["relisting would go under your group's floor. Hold"] = "重新上架会低于你分组的底价。先保留",
  ["undercut by less than your cancel setting. Hold"] = "压价低于你的取消设置。先保留",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "取消 %d 批？将损失押金 %s。每批点一次，第一次点确认。",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "取消 %d 批？每批点一次，第一次点确认。",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "取消 1 批？将损失押金 %s。点确认。",
  ["Cancel 1 lot? Press CONFIRM."] = "取消 1 批？点确认。",
  ["CANCEL NEXT (%d)"] = "取消下一批 (%d)",
  ["Press again to cancel the next lot"] = "再点一次，取消下一批",
  ["Stopped: 20 seconds without a press"] = "已停止：20 秒内没有点击",
  ["Stop"] = "停止",
  ["Forget kept items"] = "清除保留的物品",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "出售给商人会列出商人出价不低于拍卖行扣除手续费后所得的未绑定物品。只按最近24小时内的拍卖行价格判断，从不使用插件自带的价格。灰色物品留给商人窗口自带的出售垃圾按钮。",
  ["Sell to vendor"] = "出售给商人",
  ["Sell %d for %s"] = "出售%d件，获得%s",
  ["%d more after this"] = "此后还有%d件",
  ["Right click a line to keep that item."] = "右键点击一行以保留该物品。",
  ["Never sell this"] = "永不出售",
  ["The game sells one stack per press here."] = "游戏在这里每次点击只卖出一组。",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "已出售%d组，获得%s。回购保留最近卖出的12组。",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "已出售1组，获得%s。回购保留最近卖出的12组。",
  ["Reagents cost %s"] = "材料成本 %s",
  ["One craft sells for %s after the auction house cut"] = "制作一次可卖 %s（已扣拍卖行手续费）",
  ["Profit %s"] = "利润 %s",
  ["No GoldCap price for %s"] = "GoldCap 没有价格：%s",
  ["Worth crafting"] = "值得制作",
  ["Sells about %s a day"] = "每天约售出 %s 次",
  ["Slow seller"] = "卖得慢",
  ["Reagents for one craft"] = "一次制作所需材料",
  ["Sold a day on your auction house"] = "你的拍卖行每日售出",
  ["under one"] = "不足一个",
  ["Profit a day if you sold them all"] = "全部售出时的每日利润",
  ["up to %s"] = "最多 %s",
  ["Deposit to post one"] = "上架一个的保证金",
  ["%s, back when it sells"] = "%s，售出后返还",
  ["Click to open the recipe. Right-click to queue it."] = "点击打开配方。右键加入队列。",
  ["Not learned yet. Click to see the recipe."] = "尚未学会。点击查看配方。",
  ["Unlearned recipes too"] = "也显示未学会的配方",
  ["Not learned"] = "未学会",
  ["The profession window's own filter hides recipes you have not learned."] = "专业窗口自身的筛选隐藏了你未学会的配方。",
  ["Best profit a craft"] = "单次制作最高利润",
  ["reagents at their cheapest quality"] = "材料按最便宜的品质计算",
  ["Costs %s, sells for %s"] = "成本 %s，售价 %s",
  ["%d a craft. Costs %s, sells for %s"] = "每次制作 %d 个。成本 %s，售价 %s",
  ["about %s a day"] = "每天约售出 %s 个",
  ["Add one craft to the queue"] = "向队列加入一次制作",
  ["Hide this panel"] = "隐藏此面板",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "窗口边缘的 GoldCap 按钮可将其重新显示。在“设置”的“显示”中可将两者都关闭。",
  ["Note at vendors"] = "商人窗口提示",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "显示 GoldCap 面板：值得制作与制作队列。",
  ["1 more recipe makes no profit now."] = "还有 1 个配方现在没有利润。",
  ["%d more recipes make no profit now."] = "还有 %d 个配方现在没有利润。",
  ["1 has no GoldCap price for a reagent or what it makes."] = "有 1 个配方的某个材料或产物没有 GoldCap 价格。",
  ["%d have no GoldCap price for a reagent or what they make."] = "有 %d 个配方的某个材料或产物没有 GoldCap 价格。",
  ["No recipe here has a GoldCap price yet"] = "这里还没有带 GoldCap 价格的配方",
  ["No recipe here makes a profit now"] = "这里现在没有能赚到利润的配方",
  ["This recipe"] = "当前配方",
  ["In queue: %d"] = "队列中：%d",
  ["Restock to %d"] = "补货至 %d",
  ["Reagents"] = "材料",
  ["Sells for, after cut"] = "扣除手续费后售价",
  ["Profit a craft"] = "单次制作利润",
  ["Add to queue"] = "加入队列",
  ["Restock to"] = "补货至",
  ["How many crafts of %s?"] = "%s 要制作几次？",
  ["Restock %s to how many? 0 takes it off the queue."] = "%s 补货到多少个？填 0 则移出队列。",
  ["Type a whole number"] = "请输入整数",
  ["Queue"] = "队列",
  ["%d to craft"] = "待制作 %d",
  ["%d to craft. Reagents for %d now"] = "待制作 %d。现有材料够制造 %d 次",
  ["Restock to %d: you hold %d, %d crafts"] = "补货至 %d：已有 %d，需制造 %d 次",
  ["Restock to %d: you hold %d, 1 craft"] = "补货至 %d：已有 %d，需制造 1 次",
  ["%d crafted, %d to go"] = "已制造 %d，还剩 %d",
  ["Crafting %d one after another. Moving stops it."] = "正在依次制造 %d 次。移动会打断。",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "尚未计入拍卖中的物品：请在拍卖行打开 GoldCap 的出售页",
  ["Remove from queue"] = "移出队列",
  ["The queue is empty. Add a recipe from This recipe."] = "队列为空。请在“当前配方”中添加配方。",
  ["Missing"] = "缺少",
  ["about %s to buy"] = "购买约需 %s",
  ["%d have no price yet"] = "%d 种尚无价格",
  ["1 has no price yet"] = "1 种尚无价格",
  ["%d in your mailbox"] = "邮箱中有 %d 个",
  ["about %s"] = "约 %s",
  ["%s is not sold on the auction house"] = "%s 不在拍卖行出售",
  ["Nothing is missing for the queue"] = "队列所需材料齐全",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "无需购买。制造前先取出邮箱中的物品。",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "部分材料在邮箱中。制造前先取出来。",
  ["Make a BUY list"] = "生成 BUY 清单",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "拍卖行的 BUY 标签页会购买缺少的东西，清单随队列更新。",
  ["Craft queue"] = "制作队列",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "BUY 清单 %s 已在拍卖行的 BUY 标签页中准备好",
  ["Currency %d"] = "货币 %d",
  ["%d in bags, %d in the Warband Bank"] = "背包 %d，战团银行 %d",
  ["Keep in bags: %d of each"] = "背包保留：每种 %d 个",
  ["How many of each item in %s to keep in your bags?"] = "%s 的每种物品要在背包里保留多少？",
  ["Stays in bags: %s ×%d, can still be refunded"] = "留在背包：%s ×%d，还可以退款",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "留在背包：%s ×%d，战团银行不接受",
  ["%d in bags, %d in your bank"] = "背包 %d，角色银行 %d",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "留在背包：%s ×%d，角色银行不接受",
  ["None of your groups' items are in your bags or this bank."] = "你的分组物品不在背包或这个银行里。",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "你的分组物品不在背包或这个银行里。%s里有一些：在上方选择它。",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "你还没有关注任何分组。在 goldcap.gg 的“分组”里关注一些，GoldCap Companion 会把它们带到这里：每个分组在背包和这个银行里有什么，一键存入或取出。",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "宝库",
  ["Bags %d free"] = "背包空位 %d",
  ["Bank %d free"] = "银行空位 %d",
  ["Your groups"] = "你的分组",
  ["bags"] = "背包",
  ["bank"] = "银行",
  ["Store all"] = "全部存入",
  ["Take all out"] = "全部取出",
  ["Store"] = "存入",
  ["Take out"] = "取出",
  ["%s ×%d (%d left)"] = "%s ×%d（还剩 %d）",
  ["Nothing to move"] = "没有可移动的",
  ["Gather"] = "采集",
  ["Craft"] = "制造",
  ["Flip"] = "倒卖",
  ["Stock"] = "囤货",
  ["%d groups"] = "%d 个分组",
  ["%d more groups have nothing to move at this bank"] = "另有 %d 个分组在这个银行没有可移动的物品",
  ["1 more group has nothing to move at this bank"] = "另有 1 个分组在这个银行没有可移动的物品",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "可移动 %d",
  ["All %d"] = "全部 %d",
  ["By value"] = "按价值",
  ["By name"] = "按名称",
  ["No group or item matches your search."] = "没有符合搜索的分组或物品。",
  ["%d groups selected"] = "已选 %d 个分组",
  ["1 group selected"] = "已选 1 个分组",
  ["Clear the selection"] = "清除选择",
  ["Moving to %s"] = "正在移至%s",
  ["Moving to your bags"] = "正在移至背包",
  ["Tick groups to move several at once"] = "勾选分组，一次移动多个",
  ["Worth about %s"] = "约值 %s",
  ["Stop moving"] = "停止移动",
  ["%d stacks into %s"] = "%d 组存入%s",
  ["1 stack into %s"] = "1 组存入%s",
  ["%d stacks into your bags"] = "%d 组取到背包",
  ["1 stack into your bags"] = "1 组取到背包",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = "，%d 个未显示",
  ["Ready now"] = "现在可做",
  ["Prices are up"] = "价格上涨",
  ["For your crafts"] = "用于制作",
  ["Put away"] = "收起来",
  ["%d items sell above your usual price"] = "%d 种物品售价高于你的常规价",
  ["1 item sells above your usual price"] = "1 种物品售价高于你的常规价",
  ["Nothing sells above your usual price now"] = "目前没有物品售价高于你的常规价",
  ["Reagents for the %d crafts in your queue"] = "制作队列中 %d 次制作所需的材料",
  ["Reagents for the craft in your queue"] = "制作队列中那次制作所需的材料",
  ["Your craft queue is empty"] = "制作队列为空",
  ["What you are not selling now, keeping what each group keeps"] = "现在不卖的东西，各分组保留的数量留在背包",
  ["Take out %s"] = "取出 %s",
  ["Take out %d stacks"] = "取出 %d 组",
  ["Take out 1 stack"] = "取出 1 组",
  ["Store %d stacks"] = "存入 %d 组",
  ["Store 1 stack"] = "存入 1 组",
  ["%d stacks"] = "%d 组",
  ["1 stack"] = "1 组",
  ["and %d more"] = "还有 %d 个",
  ["These sell above the usual price you set for their group."] = "这些物品的售价高于你为其分组设定的常规价。",
  ["Price per unit: now / usual"] = "单价：现价 / 常规价",
  ["Takes them out to your bags, ready for the Sell tab."] = "取到背包，可直接在出售页上架。",
  ["What your craft queue needs that your bags lack, from this bank."] = "制作队列需要而背包里缺少的，从这个银行取。",
  ["Per reagent: need / in bags / taken"] = "每种材料：需要 / 背包中 / 取出",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "不含售价高于常规价的物品和制作队列需要的材料。",
  ["Carry to another realm"] = "带到另一个服务器",
  ["Put in"] = "存入",
  ["Make room"] = "腾出空间",
  ["Put back"] = "放回",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "把背包里%s能收的每组物品都存进去（炉石除外），并记住它们，供放回使用。",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "从%s取回腾出空间放进去的物品。它们会放到背包里有空位的地方，而不是原来的格子。",
  ["What Make room put away is in %s: switch to it to put it back."] = "腾出空间收起的物品在%s：切换到那里才能放回。",
  ["Make room has put nothing away to bring back."] = "腾出空间还没有收起任何物品，没有可放回的。",
  ["Prices from the Companion, %s ago"] = "来自 Companion 的价格，%s前",
  ["What Make room put away is still in %s: put it back first."] = "腾出空间收起的物品仍在%s：请先放回。",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "更新版本的 GoldCap 保存了腾出空间的记录：请更新 GoldCap 后使用。",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap 还不知道这个角色的名字和服务器，腾出空间无法记住收起了什么。",
  ["GROUPS"] = "分组",
  ["ALL %d"] = "全部 %d",
  ["MY GROUPS %d"] = "我的分组 %d",
  ["MY GROUPS"] = "我的分组",
  ["Post goes through your groups only"] = "上架只依次处理你的分组",
  ["Post goes through %s only"] = "上架只依次处理 %s",
  ["Nothing left in this group"] = "这个分组已没有剩余物品",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "背包里这个分组的物品都已上架。选择全部可查看背包里的其余物品。",
  ["Nothing of this group is listed"] = "这个分组没有在售的物品",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "这个分组的物品都没有在拍卖。选择全部可查看所有拍卖。",
  ["Posting your groups: %d of %d done"] = "正在上架你的分组：已完成 %d/%d",
  ["Posting %s: %d of %d done"] = "正在上架 %s：已完成 %d/%d",
  ["your default from Settings"] = "你在设置中的默认价",
  ["%s never posts under %s"] = "%s 从不低于 %s 上架",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "每件物品都以这个价格开始。分组底价照样有效，低于你买入价的价格照样显示为红色。",
  ["Sells here within a day"] = "本服一天内售出",
  ["Sells here in about 1 day"] = "本服约 1 天售出",
  ["Sells here in about %d days"] = "本服约 %d 天售出",
  ["Sells on %s within a day"] = "%s 一天内售出",
  ["Sells on %s in about 1 day"] = "%s 约 1 天售出",
  ["Sells on %s in about %d days"] = "%s 约 %d 天售出",
  ["Sold once in 7 days"] = "7 天内售出 1 次",
  ["Sold %d times in 7 days"] = "7 天内售出 %d 次",
  ["after the 5% cut, if it sells at the region's price"] = "扣除 5% 手续费后，前提是按区域价格卖掉",
  ["a unit, at or under the group's price of %s"] = "单价，不高于分组价格 %s",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "来自你在 goldcap.gg 关注的分组。能否转卖由你判断。",
  ["Region price"] = "区域价格",
  ["Group's price"] = "分组价格",
  ["at or under the group's price. Click Buy to purchase"] = "不高于分组价格。点击购买",
  ["price checked a moment ago. Whether it sells is your call"] = "价格刚刚核对过。能否卖掉由你决定",
  ["GoldCap is checking prices here"] = "GoldCap 正在这里查价",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "拍卖行会把 GoldCap 的搜索结果显示在这个列表里，所以它会自己变化。想自己使用这个列表，就搜索、选择一个分类或点击星标。之后在你点击自动或扫描之前，GoldCap 都不会再动它。",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "在这个面板上，自动会一轮又一轮地检查它关注的物品。切换到商品，它会重新扫描商品市场。",
  ["Craft %d"] = "制造 %d",
  ["Crafting"] = "制造中",
  ["Crafting %s now. Wait for it to finish."] = "正在制造 %s。请等它完成。",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "现在依次制造 %d 次，使用专业窗口会选用的材料。移动会打断。",
  ["Open %s to craft it here."] = "打开%s即可在这里制造。",
  ["Open this recipe's profession to craft it here."] = "打开这个配方所属的专业即可在这里制造。",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "材料不够制造一次。下方“缺少”列出了要准备的东西。",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "寄给小号",
  ["Postage"] = "邮资",
  ["Send all"] = "全部寄出",
  ["1 mail to 1 of your characters"] = "1 封邮件，寄给你的 1 个角色",
  ["%d mails to 1 of your characters"] = "%d 封邮件，寄给你的 1 个角色",
  ["%d mails to %d of your characters"] = "%d 封邮件，寄给你的 %d 个角色",
  ["%s to %s"] = "%s 寄给 %s",
  ["%s to %s in one mail"] = "%s 用一封邮件寄给 %s",
  ["%s, %s"] = "%s，%s",
  ["%s and %s"] = "%s和%s",
  ["%s. %d stacks."] = "%s。%d 组。",
  ["%s. 1 stack."] = "%s。1 组。",
  ["Sending 1 mail"] = "正在寄出 1 封邮件",
  ["Sending %d mails"] = "正在寄出 %d 封邮件",
  ["%s went to %s."] = "%s 已寄给 %s。",
  ["%s went to %s in one mail."] = "%s 已用一封邮件寄给 %s。",
  ["Sending %s to %s now."] = "正在把 %s 寄给 %s。",
  ["Mail %d of %d: %s to %s"] = "第 %d/%d 封：%s 寄给 %s",
  ["%d sent"] = "已寄出 %d",
  ["Nothing to send now"] = "现在没有要寄的东西",
  ["Follow groups on goldcap.gg to send them to your alts here."] = "在 goldcap.gg 关注分组，就能在这里把它们寄给小号。",
  ["Your groups have nothing in your bags beyond what they keep."] = "你的分组在背包里没有超出保留数量的东西。",
  ["Your groups in your bags"] = "背包里的分组",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "金币从不寄出，分组保留的数量留在背包里。灵魂绑定的物品也会留下。每封邮件最多装 12 组，所以大的分组会分成几封寄出。",
  ["Keep %d"] = "保留 %d",
  ["Who sells it?"] = "谁来卖？",
  ["This character"] = "当前角色",
  ["Send"] = "寄出",
  ["Send to %s? Press again"] = "寄给 %s？再点一次",
  ["Sent"] = "已寄出",
  ["Sending"] = "寄送中",
  ["Next"] = "下一个",
  ["Choose who it goes to, once. GoldCap remembers."] = "选一次寄给谁，GoldCap 会记住。",
  ["This character sells them, so they stay."] = "当前角色负责卖，所以留着。",
  ["Nothing to send beyond what it keeps."] = "除了保留的数量，没有要寄的。",
  ["Bound to you: a mail cannot take it."] = "已绑定：无法用邮件寄出。",
  ["Can still be refunded: a mail would end that, so it stays."] = "仍可退款：寄出会失去退款，所以留着。",
  ["Who sells %s?"] = "谁来卖 %s？",
  ["Your characters on this realm"] = "你在本服务器的角色",
  ["Type a name"] = "输入名字",
  ["Nobody yet"] = "暂不指定",
  ["gets %s"] = "收 %s",
  ["seen today"] = "今天上线",
  ["seen yesterday"] = "昨天上线",
  ["seen %d days ago"] = "%d 天前上线",
  ["Name or Name-Realm"] = "名字或名字-服务器",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "如果名字不是你的角色，寄出第一封邮件前会确认一次。",
  ["Type a character name"] = "请输入角色名",
  ["Mail goes only to a character on this realm or a connected one."] = "邮件只能寄给本服务器或互通服务器的角色。",
  ["Mail goes only to a character of your faction."] = "邮件只能寄给同阵营的角色。",
  ["Don't send this group"] = "不寄出此分组",
  ["Send this group again"] = "重新寄出此分组",
  ["Not sent"] = "不寄出",
  ["Not sent from this realm."] = "此服务器不寄出。",
  ["Show 1 group not sent"] = "显示 1 个不寄出的分组",
  ["Show %d groups not sent"] = "显示 %d 个不寄出的分组",
  ["Hide the groups not sent"] = "隐藏不寄出的分组",
  ["Every group here is set not to be sent."] = "这里的所有分组都已设为不寄出。",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] = "邮箱没有响应。请检查背包和发送邮件标签。",
  ["Stopped: something is on your cursor."] = "已停止：光标上有东西。",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "背包没有空位来拆分%s，所以留下的数量会多于保留数。",
  ["The split did not show up in your bags in time and was put back."] = "拆分出的部分没有及时出现在背包里，已放回原处。",
  ["Stopped: the Send Mail tab already holds items."] = "已停止：发送邮件标签里已有物品。",
  ["Stopped: %s would not go into the mail."] = "已停止：%s 放不进邮件。",
  ["Stopped."] = "已停止。",
  ["The Send Mail tab was closed."] = "发送邮件标签已关闭。",
  ["Sent 1 mail."] = "已寄出 1 封邮件。",
  ["Sent %d mails."] = "已寄出 %d 封邮件。",
  ["The mail to %s did not go."] = "寄给 %s 的邮件没有寄出。",
  ["Postage is %s and this character has %s."] = "邮资为 %s，这个角色有 %s。",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "你的其他角色各自启用 GoldCap 登录一次后，就会显示在这里。",
  ["Disenchant"] = "分解",
  ["Disenchant next"] = "分解下一件",
  ["Now"] = "当前",
  ["Mats pay more: about %s against %s from a vendor."] = "材料更值钱：约 %s，卖给商人 %s。",
  ["A vendor pays more: %s against about %s in mats."] = "卖给商人更值钱：%s，材料约 %s。",
  ["GoldCap learns what this gives the first time."] = "GoldCap 会在第一次分解时记下它给什么。",
  ["GoldCap has no price yet for what this gives."] = "GoldCap 还没有它所给材料的价格。",
  ["The auction house pays more: %s after its cut."] = "拍卖行更值钱：扣除手续费后 %s。",
  ["Disenchanting"] = "分解中",
  ["One press, one item. A key works too: %s, GoldCap, %s."] = "按一次，分解一件。也可以用按键：%s，GoldCap，%s。",
  ["You get about"] = "预计获得",
  ["Got so far"] = "目前已获得",
  ["GoldCap learns what these give as you disenchant."] = "你分解时，GoldCap 会记下它们给什么。",
  ["In this order"] = "按此顺序",
  ["Mats"] = "材料",
  ["Never disenchant this"] = "永不分解",
  ["Left out: the auction house pays more"] = "未列入：拍卖行更值钱",
  ["Left out: a vendor pays more"] = "未列入：卖给商人更值钱",
  ["Mats: about %s"] = "材料：约 %s",
  ["Vendor %s, mats about %s"] = "商人 %s，材料约 %s",
  ["Disenchant anyway"] = "仍然分解",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "材料是你亲自分解这类物品所得，按今天的价格计算。永远不会列入：装备方案中的物品、还能退还或交易的物品、你关注的分组里的物品，以及你保留的物品。点击一行即可把该物品排到下一个分解。右键点击一行即可保留该物品。",
  ["Nothing in your bags to disenchant."] = "背包里没有可分解的物品。",
  ["Worth disenchanting: %d"] = "值得分解：%d",
  ["Not learned yet: %d"] = "尚未学到：%d",
  ["The auction house pays more: %d"] = "拍卖行更值钱：%d",
  ["A vendor pays more: %d"] = "卖给商人更值钱：%d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "交易面板",
  ["Disenchant (%d)"] = "分解 (%d)",
  ["Hide this button"] = "隐藏此按钮",
  ["Click for GoldCap. Drag to move it."] = "点击打开 GoldCap。拖动可移动它。",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "小地图旁的 GoldCap 按钮已隐藏。输入 /gc minimap 可重新显示。",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] = "现在没有值得分解的：下面的都是卖给商人更值钱。",
  ["Nothing worth disenchanting now: everything below sells for more."] = "现在没有值得分解的：下面的都是卖掉更值钱。",
  ["This character does not know Disenchant."] = "这个角色不会分解。",
  ["item level %d"] = "物品等级 %d",
  ["%s, next"] = "%s，下一个",
  ["%s, AH pays more"] = "%s，拍卖行更值钱",
  ["%s, vendor pays more"] = "%s，卖给商人更值钱",
  ["kept"] = "已保留",
  ["cannot be disenchanted"] = "无法分解",
  ["not learned yet"] = "尚未学到",
  ["no price yet"] = "尚无价格",
  ["Kept: 1 item"] = "已保留：1 件物品",
  ["Kept: %d items"] = "已保留：%d 件物品",
  ["Show"] = "显示",
  ["Never disenchanted"] = "永不分解",
  ["Disenchant it again"] = "重新分解",
  ["GoldCap could not disenchant these"] = "GoldCap 无法分解这些物品",
  ["Try again"] = "重试",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] = "取消该批并损失押金 %s。再点一次确认",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] = "取消损失的押金可能多于重新上架挣回的。先保留",
  ["deposit"] = "押金",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "押金 %s",
  ["deposit outweighs the gain"] = "押金高于收益",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "该物品只能以整银上架。请设置不含铜的价格",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "价格来自你%s前的扫描和 Companion %s前的数据",
  ["Prices from your scan %s ago"] = "价格来自你%s前的扫描",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "商人出售的材料，在你打开该商人后就会有价格。",
  ["An auction house price needs at least %d listed."] =
    "拍卖行价格需要至少 %d 件在售。",
  ["Sell for at least %s each to break even."] =
    "每件至少卖 %s 才能保本。",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "已上架足够",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "反复退回",
  ["Earns under %s"] = "收益低于 %s",
  ["Raise: next price is %d%% higher"] = "提价：下一个价格高 %d%%",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "已上架的 %d 件约够 %d 小时的销量。点击上架会再上架 %d 件。",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "已上架的够多了。再按一次上架，仍可上架你的物品",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] = "此处约 %d 件会在 %d 小时内售出。",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "过去 %d 天内这里无人购买。先上架 1 件试探价格。",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] = "过去一天内这里无人购买。先上架 1 件试探价格。",
  ["Sells about %s a day here"] = "此处每天约售出 %s 件",
  ["No sales here in %d days"] = "此处 %d 天无销售",
  ["No sales here in the last day"] = "此处过去一天无销售",
  ["24 h: about %s sell a day here."] = "24 小时：此处每天约售出 %s 件。",
  ["24 h: came back unsold %d times at %d h."] = "24 小时：已 %d 次未售出退回（上架 %d 小时）。",
  ["Deposit %s instead of %s, returned when it sells."] = "押金 %s（原为 %s），售出后退还。",
  ["Post slow sellers for 24 h"] = "滞销物品上架 24 小时",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "未选择时长且没有分组规则时，每次上架卖不出一件、或已两次未售出退回的物品将上架 24 小时。",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "带有后缀（如“巨熊”）的武器和护甲始终如此。",
  ["Came back unsold %d times since its last sale."] = "自上次售出后已 %d 次未售出退回。",
  ["Came back unsold once since its last sale."] = "自上次售出后已 1 次未售出退回。",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "攻击强度",
  ["Attack power, crit and dodge"] = "攻击强度、爆击和躲闪",
  ["Health while you level"] = "升级期间的生命值",
  ["Mana and spell crit"] = "法力值和法术爆击",
  ["Health and mana back between fights"] = "战斗间隙恢复生命值和法力值",
  ["Less damage from hits"] = "减少受到的攻击伤害",
  ["From Equip lines"] = "来自“装备：”效果",
  ["Spell damage and healing"] = "法术伤害和法术治疗",
  ["The weapon's damage per second"] = "武器的每秒伤害",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "主手：约等于 14 点攻击强度。副手减半。枪械、弓和投掷武器只计算属性",
  ["Main hand, about 14 attack power"] = "主手：约等于 14 点攻击强度",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "弓、枪械或弩：约等于 14 点攻击强度。近战武器几乎不计",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "魔杖的每秒伤害。法杖或匕首只计算属性",
  ["Cat and bear forms do not use it, so it counts for nothing"] = "猎豹形态和熊形态不使用它，所以不计",
  ["%s · level %d"] = "%s · %d 级",
  ["Scan %s ago"] = "%s 前扫描",
  ["Scan again to read each version's own stats."] = "重新扫描以读取每个版本各自的属性。",
  ["Mount at 40"] = "40 级坐骑",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] = "GoldCap 推荐：你的金币买得起的最强组合中的一件",
  ["How HERO works"] = "HERO 使用说明",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "打开 BUY，在拍卖行里买下清单。“选择属性”决定 HERO 寻找什么。",
  ["HERO: gear upgrades for your character from the auction house"] = "HERO：在拍卖行为你的角色找装备升级",
  ["Open BUY"] = "打开 BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "拍卖行上暂时没有你身上的金币买得起的装备。",
  ["What counts for a %s"] = "%s看重的属性",
  ["The list changes as you type"] = "列表随输入即时变化",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "力量、敏捷、攻击强度和每秒伤害来自你的角色，会随着升级和换装变化。改动任一数字后，你的数值会一直保留，直到重置。",
  ["Sword, mace, fist"] = "剑、锤、拳套",
  ["Dagger"] = "匕首",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "取决于主手武器。背刺需要匕首。",
  ["Reset to %s"] = "恢复%s默认值",
  ["Gold for your mount"] = "为坐骑攒金币",
  ["Riding at level 40"] = "40 级起可学骑术",
  ["Gold you carry"] = "身上的金币",
  ["Your bags"] = "你的背包",
  ["Each stack at the better of a vendor and the AH"] = "每组按商人价与拍卖行价中较高者计算",
  ["%d items fetch more on the AH"] = "在拍卖行更值钱的物品：%d 件",
  ["%s more than a vendor pays"] = "比卖给商人多 %s",
  ["The upgrade on your list leaves %s toward it."] = "买下清单中的这件升级后，还剩 %s 用于坐骑。",
  ["The %d upgrades on your list leave %s toward it."] = "买下清单中的 %d 件升级后，还剩 %s 用于坐骑。",
  ["Riding cost"] = "坐骑费用",
  ["%s at the trainer. Type your own after a discount."] = "训练师处为 %s。有折扣时请填写你自己的价格。",
  ["Share in chat"] = "分享到聊天",
  ["Upgrades"] = "装备升级",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "选择属性",
  ["%d-day median price"] = "%d天中位价",
  ["%d min ago"] = "%d 分钟前",
  ["%d h ago"] = "%d 小时前",
  ["%d of %d sold · %d left"] = "已售 %d / %d · 剩余 %d",
  ["%d listed · none sold yet"] = "在售 %d · 尚未售出",
  ["SOLD SO FAR"] = "已售出",
  ["nothing yet"] = "暂无",
  ["one sale"] = "1 笔售出",
  ["%d sales"] = "%d 笔售出",
  ["SOLD OUT %d"] = "已售罄 %d",
  ["all %d sold · money in your mailbox"] = "%d 个全部售出 · 金币在邮箱里",
  ["all %d sold · money arrives in %d min"] = "%d 个全部售出 · 金币 %d 分钟后到邮箱",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "%d 个全部售出，得 %s · 成本 %s · 金币在邮箱里",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "%d 个全部售出，得 %s · 成本 %s · 金币 %d 分钟后到邮箱",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "自上次查看 · 售出 1 笔",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "自上次查看 · 售出 %d 笔",
  ["%s waiting in your mailbox"] = "%s 在邮箱里等你",
  ["%s on its way to your mailbox"] = "%s 正在送往邮箱",
  ["Waiting in your mailbox"] = "在邮箱里等你",
  ["On its way to your mailbox"] = "正在送往邮箱",
  ["%s profit on %d of %d sales"] = "利润 %s（%d / %d 笔有成本）",
  ["+%d more"] = "另 +%d 项",
  ["STILL ON THE AH %s after the 5%% cut"] = "仍在拍卖行 %s（扣除 5%% 手续费后）",
  ["Sold-out lots leave once you open the mail"] = "打开邮件后，已售罄的拍卖会消失",
  ["%s listed"] = "%s 件在售",
  ["%s too pricey"] = "贵了 %s",
  ["%s · CHECKED %s AGO"] = "%s · %s前检查",
  ["%s · CHECKED LIVE %s AGO"] = "%s · %s前实时检查",
  ["AH %s"] = "拍卖行 %s",
  ["AH VALUE"] = "拍卖行价值",
  ["BUY LESS"] = "少买一些",
  ["CLICK"] = "单击",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "此角色需要 %s",
  ["NEEDS GOLD"] = "金币不足",
  ["NOT CHECKED YET"] = "尚未检查",
  ["Over your limit by"] = "超出你的上限",
  ["RARE FIND"] = "稀有发现",
  ["RETURN"] = "回报率",
  ["RMB"] = "右键",
  ["SAFE"] = "安全",
  ["SAFE · LIVE %s AGO"] = "安全 · %s前实时",
  ["SELLS PER DAY"] = "每日售出",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "最便宜的售价 %s。只有低于 %s 才划算，即拍卖行价值的 %d%%（%s）。",
  ["The cheapest costs %s. It's a deal only under %s."] = "最便宜的售价 %s。只有低于 %s 才划算。",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] = "最便宜的售价 %s。只有低于 %s 才划算；商人收购价 %s。",
  ["VENDOR PAYS"] = "商人收购",
  ["WATCHING"] = "关注中",
  ["WON'T BUY"] = "不买",
  ["YOU PAY"] = "你支付",
  ["YOUR CALL"] = "由你决定",
  ["You make"] = "你能赚",
  ["You make about"] = "你大约能赚",
  ["cheapest %s"] = "最低 %s",
  ["limit %s"] = "上限 %s",
  ["open details"] = "打开详情",
  ["resale speed unknown"] = "转售速度未知",
  ["stop watching"] = "取消关注",
  ["try it on"] = "试穿",
  ["unknown"] = "未知",
  ["vendor %s"] = "商人 %s",
  ["watch it"] = "关注",
  ["your limit %s"] = "你的上限 %s",
  ["your limit %s · nothing under it"] = "你的上限 %s · 无更低",
  ["ALL"] = "全部",
  ["ALL %s"] = "全部 %s",
  ["CHEAPEST LISTINGS"] = "最便宜的挂单",
  ["COMMODITY"] = "商品",
  ["COMMODITY · %s LISTED"] = "商品 · %s 件在售",
  ["HIDE ITEM"] = "隐藏",
  ["HIDE THIS ITEM"] = "隐藏此物品",
  ["ITEM · %s LISTED"] = "物品 · %s 件在售",
  ["SHOW THIS ITEM AGAIN"] = "重新显示",
  ["STOP WATCHING"] = "取消关注",
  ["WATCH FOR UNDER %s"] = "关注低于 %s",
  ["WATCH THIS ITEM"] = "关注此物品",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "全选",
  ["Untick all"] = "全部取消",
  ["Tick the flips to buy"] = "勾选要买的物品",
  ["ADD %d TO BUY"] =
    "将 %d 样加入 BUY",
  ["herbs, ore, potions"] = "草药、矿石、药水",
  ["gear, pets, recipes"] = "装备、宠物、配方",
  ["buy there, sell here"] = "那边买，这边卖",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "黑水拍卖行 · 藏宝海湾、加基森、永望镇",
  ["Blackwater flips"] =
    "黑水倒卖",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "黑水：藏宝海湾、加基森和永望镇的中立拍卖行比你阵营的拍卖行卖得便宜的东西。在那里买，回本阵营上架。",
  ["BLACKWATER"] =
    "黑水",
  ["SELLS FOR"] =
    "成交价",
  ["now from %s"] =
    "现价 %s 起",
  ["none listed now"] =
    "目前无人上架",
  ["home buys about %s a day"] =
    "本阵营每天约卖 %s 件",
  ["%d ticked"] =
    "已勾选 %d 样",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "扣除 5%% 手续费后，按本阵营实际成交价计算",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "黑水价格更新于 %s。输入 /reload 载入最新价格。",
  ["Your scan of Blackwater, %s ago."] =
    "你在 %s前扫描了黑水。",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "黑水的扫描中断了，没有保存。需保持 GoldCap 窗口打开约 20 秒。",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "你在 %s前扫描了黑水：新增 %d 样，卖光 %d 样（自 %s 起）。",
  ["Home prices up to %s old"] =
    "本阵营价格最早为 %s前",
  ["for %d, after the 5%% cut"] =
    "共 %d 件，扣除 5%% 手续费后",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "只买 %d 件：本阵营每天约卖 %s 件，而且还有别的卖家。",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "只买 %d 件：同一物品 GoldCap 最多占 %d 个背包格。",
  ["AT BLACKWATER"] =
    "在黑水",
  ["Pay at most"] =
    "买价不超过",
  ["You spend"] =
    "你花费",
  ["AT HOME"] =
    "在本阵营",
  ["Cheapest now"] =
    "目前最低价",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "这个面板需要物品在本阵营的成交价。goldcap.gg 会通过 GoldCap Companion 发来。",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "还没有黑水的价格。Companion 会从 goldcap.gg 带来：等它下次同步后输入 /reload。",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "目前黑水没有值得带回本阵营的东西。",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "这里是中立的黑水拍卖行。GoldCap 会为“黑水”面板读取这里，并与你阵营的价格分开保存。",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "这些价格已过去 %s。Companion 会从 goldcap.gg 带来新价格。",
  ["to buy it all: %s"] =
    "全部买下：%s",
  ["They go to BUY as the list %s"] =
    "以清单 %s 加入 BUY",
  ["YOU MAKE"] =
    "你能赚",
  ["YOU SPEND"] =
    "你花费",
  ["Sells from %d%% of listings"] =
    "%d%% 的挂单成交",
  ["%d%% of listings sell"] =
    "%d%% 挂单成交",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "仅仅便宜的低于此品质的物品不会出现在 DEALS 中。低于商人收购价的、你的价格、你关注的分组和已置顶的物品仍会显示。",
  ["Poor"] = "粗糙",
  ["Common"] = "普通",
  ["Uncommon"] = "优秀",
  ["Rare"] = "精良",
  ["Epic"] = "史诗",
  ["You already hold %d"] = "你已持有 %d 个",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "交易 %s",
  ["%s items"] = "%s 件物品",
  ["Your prices: %s"] = "你的价格：%s",
  ["batch %s of %s"] = "批次 %s/%s",
  ["next round in %s s"] = "%s 秒后下一轮",
  ["Without a proven price too"] =
    "也显示无可靠价格的",
  ["Estimated from other markets"] =
    "据其他市场估算",
  ["No estimate"] =
    "无估价",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "约 %s，来自 %d 笔成交：本服 %d，%d %s，其他服务器 %d",
  ["About %s from %d sales: %d here, %d %s"] =
    "约 %s，来自 %d 笔成交：本服 %d，%d %s",
  ["About %s from %d sales on other servers"] =
    "约 %s，来自其他服务器 %d 笔成交",
  ["About %s from %s's sales"] =
    "约 %s，依据%s的成交",
  ["about +%s"] =
    "约 +%s",
  ["%d here at %s"] =
    "本服 %d 笔，%s",
  ["%d listed here, none sold this week"] =
    "本服在售 %d，本周无成交",
  ["Not seen on your auction house"] =
    "你的拍卖行未见此物",
  ["At today's cheapest lot %s: %s"] =
    "按今日最低价 %s：%s",
  ["Sold %d times: %s"] =
    "成交 %d 次：%s",
  ["Sells for %s in %s"] =
    "售价 %s（%s）",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "卖不掉时：分解约 %s，卖店 %s",
  ["If it does not sell: vendor %s"] =
    "卖不掉时：卖店 %s",
  ["Alliance"] =
    "联盟",
  ["Horde"] =
    "部落",
  ["Your version (%d) sold %d times this week, about %s"] =
    "你的版本（%d）本周成交 %d 次，约 %s",
  ["Your version sold %d times this week, about %s"] =
    "你的版本本周成交 %d 次，约 %s",
  ["Your version (%d) did not sell this week"] =
    "你的版本（%d）本周无成交",
  ["Your version did not sell this week"] =
    "你的版本本周无成交",
  ["The game did not say which version you make"] =
    "游戏没有告知你制作的版本",
  ["No sales this week"] =
    "本周无成交",
  ["Sale prices by version come with the Companion"] =
    "按版本的成交价随 Companion 提供",
  ["Quality %d (%d) sells for %s"] =
    "品质 %d（%d）售价 %s",
  ["Quality %d sells for %s"] =
    "品质 %d 售价 %s",
  ["Sold %d times this week, item level %d"] =
    "本周成交 %d 次，物品等级 %d",
  ["Sold %d times this week"] =
    "本周成交 %d 次",
  ["Sold for"] =
    "成交价",
  ["%d sales this week, item level %d"] =
    "本周成交 %d 次，物品等级 %d",
  ["Sold %d times this week, about %s"] =
    "本周成交 %d 次，约 %s",
  ["This version (%d) did not sell this week"] =
    "此版本（%d）本周无成交",
  ["Listed across the region, every version"] =
    "全区域在售，所有版本",
  ["Version %s"] =
    "版本 %s",
  ["Auction house deals, selling and your gold in one window."] =
    "拍卖行优惠、出售和你的金币，尽在一个窗口。",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "它的设置在它自己的窗口里，下方的按钮可以打开这个窗口。输入 /gc sniper 也能打开或关闭它。",
  ["Open GoldCap"] =
    "打开 GoldCap",
  ["Not bound"] =
    "未绑定",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "可在游戏的按键设置中，GoldCap 分类下更改。",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] = "低于常规价格，SELL 将以 %s 上架。点击购买",
  ["buy at %s or less, usual price %s"] = "%s 或更低时买入，常规价格 %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "以 %s 或更低买入：goldcap.gg 的策略“蓝色和紫色装备”以低于常规价格 %s 买入这件装备，一次一件，SELL 会将其上架 24 小时。扣除 5%% 手续费和押金后，这笔购买约赚 %s。",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "在 SELL 以 %s 上架 24 小时，扣除 5%% 手续费和押金",
  ["held %d of %d days"] = "已持有 %d/%d 天",
  ["held %d days: sell it at market"] = "已持有 %d 天：按市价卖出",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "新",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "点击：按进入面板的时间，最新的行排在最前。再点一次：恢复平常的顺序。",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "“新”标记本次打开拍卖行后、在面板最初那批行之后进入面板的行，在你的屏幕上显示满一分钟后消失。",
  ["Nothing on the auction house fits %d%% of your gold yet."] = "拍卖行上暂时没有你身上 %d%% 的金币买得起的装备。",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Forever Leveling BiS 按你的专精（%s）和等级设定属性权重。专精和权重请在它里面修改：/bis",
  ["%s Forever Leveling BiS score"] = "Forever Leveling BiS 评分 %s",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS 这次没有给出你装备的评分，在它给出之前使用 GoldCap 的权重。",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "仍然购买",
  ["%d past your limit, the dearest at %s."] = "超出你的上限 %d 个，最贵的单价 %s。",
  ["Past your limit. Click %s to buy."] = "已超出你的上限。点击“%s”购买。",
  ["Set the amount to every unit up to %s: %s."] = "数量设为 %s 及以下的全部：%s。",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "买完后下一个挂单是 %s。比它便宜 1 铜挂出，这 %d 个可赚 %s。",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "销量",
  ["under 1 a day"] = "每天不到 1 个",
  ["~%s a day"] = "每天约 %s 个",
  ["%d%% of lots sell"] = "%d%% 的挂单卖出",
  ["%s up"] = "在售 %s",
  ["THE PRICE"] = "价格",
  ["HOW IT SELLS"] = "销售情况",
  ["LAST 7 DAYS"] = "最近7天",
  ["your price: above every day"] = "你的价格：高于每一天",
  ["your price: below every day"] = "你的价格：低于每一天",
  ["your price: at or below every day"] = "你的价格：不高于任何一天",
  ["your price: above %d of %d days"] = "你的价格：高于%d天（共%d天）",
  ["Green: that day it sold for your price or more."] = "绿色：当天以你的价格或更高价格售出。",
  ["off the scale"] = "超出范围",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "远高于其他每一天：很可能是到期下架的拍卖品，而不是成交。不计入折线。",
  ["steady"] = "基本持平",
  ["up %d%%"] = "上涨%d%%",
  ["down %d%%"] = "下跌%d%%",
  ["sold for %s"] = "售价%s",
  ["no sales"] = "无成交",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "绿色：当天的价格足以覆盖这件拍卖品和拍卖行5%的手续费。",
  ["This version sells for"] = "此版本售价",
  ["Sells for"] = "售价",
  ["each"] = "每个",
  ["half of its %s sales this week went higher"] = "本周 %s 笔成交中一半价格更高",
  ["its one sale this week"] = "本周唯一一笔成交",
  ["%s (any)"] = "%s（全部）",
  ["every version, middle of the week"] = "所有版本，本周中位",
  ["A vendor pays"] = "商人收购价",
  ["if it does not sell"] = "卖不出去时",
  ["Sold this week"] = "本周售出",
  ["Sold in %d days"] = "%d 天内售出",
  ["Listings that sell"] = "成交的挂单",
  ["Listed now"] = "当前在售",
  ["this is the only one"] = "仅此一件",
  ["this one is the cheapest"] = "这件最便宜",
  ["%s listed across all versions"] = "所有版本共 %s 件",
  ["requires %d"] = "需要等级 %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "每小时金币按商人价格计算金钱和物品。",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "每小时金币按拍卖行扣除手续费后的价格计算金钱和物品。",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "每小时金币按商人和拍卖行中较高的价格计算金钱和每件物品。",
  ["Farming now: %s, %s an hour."] =
    "正在刷：%s，每小时 %s。",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "正在刷：%s。刷满 5 分钟后显示每小时金币。",
  ["Last farm: %s, %s an hour."] =
    "上次刷：%s，每小时 %s。",
  ["Last farm: %s, too short for gold an hour."] =
    "上次刷：%s，时间太短，无法算出每小时金币。",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "金钱 %s。物品：商人 %s，拍卖行扣除手续费后 %s。",
  ["%d items have no AH price yet: scan the auction house."] =
    "%d 件物品还没有拍卖行价格：请扫描拍卖行。",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "最佳拾取：%s。",
  ["Where: %s."] =
    "地点：%s。",
  ["Type /gc farm reset to start a new session."] =
    "输入 /gc farm reset 开始新的记录。",
  ["The next loot starts a new farm session."] =
    "下一次拾取将开始新的刷金记录。",
  ["No farm session yet: your next loot starts one."] =
    "还没有刷金记录：你的下一次拾取会开始一次。",
  ["LOOT"] =
    "拾取",
  ["On the AH after its cut"] =
    "拍卖行扣除手续费后",
  ["FARMING NOW"] =
    "正在刷",
  ["LAST FARM"] =
    "上次刷",
  ["%s an hour"] =
    "每小时 %s",
  ["%s in %s"] =
    "%s，用时 %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "目前 %s：5 分钟后显示每小时金币",
  ["Time farmed"] =
    "刷金时间",
  ["Coin"] =
    "金钱",
  ["Items at a vendor"] =
    "物品（商人价）",
  ["Items on the AH after its cut"] =
    "物品（拍卖行扣除手续费后）",
  ["Gold an hour"] =
    "每小时金币",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "显示卡片所需的单件最低价值，按商人或扣除手续费后的拍卖行价格计算。可输入 50s 或 1g。",
  ["AH"] =
    "拍卖行",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "每件物品按商人和扣除手续费后的拍卖行中较高的价格、按商人价格，或按扣除手续费后的拍卖行价格计算。金钱始终计入。",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "你的刷金：FARM 标签页，mini 打开游戏内小窗口，reset 重新开始",
  ["Farm window"] =
    "刷金窗口",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "刷金时显示每小时金币的游戏内小窗口。可拖到任意位置；点窗口上的 + 显示更多。也可用 /gc farm mini 开关。",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "刷金窗口已隐藏。用 /gc farm mini 或小地图按钮可以重新打开。",
  ["%s earned"] =
    "已赚 %s",
  ["Paused"] =
    "已暂停",
  ["Bags"] =
    "背包",
  ["%d free"] =
    "空 %d 格",
  ["Bags full"] =
    "背包已满",
  ["Open FARM"] =
    "打开 FARM",
  ["Show more"] =
    "显示更多",
  ["Show less"] =
    "显示更少",
  ["Hide"] =
    "隐藏",
  ["About your usual %s"] =
    "与平时相当（%s）",
  ["%d%% over your usual %s"] =
    "比平时多 %d%%（%s）",
  ["%d%% under your usual %s"] =
    "比平时少 %d%%（%s）",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "从 TSM 迁移",
  ["TSM profile: %s"] =
    "TSM 配置文件：%s",
  ["Change profile"] =
    "换一个配置文件",
  ["Groups"] =
    "分组",
  ["Items"] =
    "物品",
  ["Operations"] =
    "操作",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "每个分组都会变成一个 BUY 清单。每件物品都带上它在“购买”中的补货数量，以及“购买”或“狙击”中的最高价，作为 GoldCap 为一件物品支付的上限。",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "上次迁移的清单：%d。它们会被更新，不会再建一次。",
  ["Can't be moved: %d"] =
    "无法迁移：%d",
  ["Battle pets: %d"] =
    "战斗宠物：%d",
  ["Items GoldCap cannot read: %d"] =
    "GoldCap 读不懂的物品：%d",
  ["Crafting operations: %d"] =
    "“制造”操作：%d",
  ["Mailing operations: %d"] =
    "“邮寄”操作：%d",
  ["Vendoring operations: %d"] =
    "“NPC供应商”操作：%d",
  ["Warehousing operations: %d"] =
    "“仓库”操作：%d",
  ["Other TSM operations: %d"] =
    "其他 TSM 操作：%d",
  ["Auctioning operations after the first in a group: %d"] =
    "分组中第一个之后的“拍卖”操作：%d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "以公式写成的“拍卖”最低价：%d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap 还会为 goldcap.gg 保留一份你的分组及其“拍卖”设置的副本，在你下次 /reload 时保存。",
  ["Make BUY lists"] =
    "建立 BUY 清单",
  ["Asking TSM for prices: %d of %d"] =
    "正在向 TSM 询价：%d / %d",
  ["BUY lists made: %d"] =
    "已建立的 BUY 清单：%d",
  ["BUY lists updated: %d"] =
    "已更新的 BUY 清单：%d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "TSM 没有价格的物品：%d。BUY 对它们使用自己的价格上限。",
  ["TSM is not loaded."] =
    "TSM 未加载。",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM 尚未加载完毕，请稍后再试。",
  ["This TSM profile has no groups with items."] =
    "此 TSM 配置文件中没有含物品的分组。",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "法术治疗量",
  ["Ranged attack power from Equip lines"] = "来自“装备：”效果的远程攻击强度",
  ["Attack power in cat and bear forms"] = "猎豹和熊形态下的攻击强度",
  ["Chance to crit with melee and ranged attacks"] = "近战和远程攻击的爆击几率",
  ["Chance to hit with melee and ranged attacks"] = "近战和远程攻击的命中几率",
  ["Chance to crit with spells"] = "法术爆击几率",
  ["Chance to hit with spells"] = "法术命中几率",
  ["Mana every 5 seconds, even while casting"] = "每5秒恢复法力值，施法时也有效",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] = "受到的命中和爆击更少，躲闪、招架和格挡更多",
  ["Chance to dodge an attack"] = "躲闪攻击的几率",
  ["Chance to parry an attack"] = "招架攻击的几率",
  ["Chance to block with a shield"] = "用盾牌格挡的几率",
  ["Damage a shield block stops"] = "盾牌格挡挡下的伤害",
  ["Damage of spells of this school only"] = "仅限该系法术的伤害",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "近战",
  ["ranged"] = "远程",
  ["caster"] = "法系",
  ["healer"] = "治疗",
  ["tank"] = "坦克",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "这些权重来自你的角色及其专精%s，按%s计算。角色升级、更换装备或分配天赋点时会改变。修改某个数字后，你的数值会一直保留，直到重置。",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "这些权重来自你的角色，按%s计算。角色升级、更换装备或分配天赋点时会改变。修改某个数字后，你的数值会一直保留，直到重置。",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "按专精%s、%s评估装备，这是你的选择。",
  ["Weighing gear for %s, as %s: no talent points spent yet."] = "按专精%s、%s评估装备：还没有分配天赋点。",
  ["Weighing gear for %s, as %s, from your talents."] = "根据你的天赋，按专精%s、%s评估装备。",
  ["Unknown spec %s. Use one of: %s"] = "未知的专精%s。请使用以下之一：%s",
  ["Unknown role %s. Use one of: %s"] = "未知的职责%s。请使用以下之一：%s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "还没有保存的权重。用 /gc weights save <名称> 保存当前权重",
  ["Saved weights: %s"] = "已保存的权重：%s",
  ["Saved these weights as %s."] = "已将这些权重保存为%s。",
  ["No saved weights named %s."] = "没有名为%s的已保存权重。",
  ["Using your weights %s."] = "正在使用你的权重%s。",
  ["%d of %d slots"] = "已评估 %d / %d 个部位",
  ["%d upgrades for %s"] = "%d 件升级，共 %s",
  ["%s left of the budget"] = "预算剩余 %s",
  ["%s over the budget"] = "超出预算 %s",
  ["%s points"] = "%s 分",
  ["Add %d to BUY list"] = "将 %d 件加入 BUY 清单",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "加入 BUY 清单会把你的预算能买到的最强组合放进清单。顶部的百分比决定它可以花掉你多少金币。",
  ["Already yours: equip it, it costs nothing."] = "已经是你的：装备它，不花钱。",
  ["Best set for your gold"] = "你的金币能买的最佳套装",
  ["Your set"] = "你的套装",
  ["Better ones need level %d: %d levels to go."] = "更好的装备需要 %d 级：还差 %d 级。",
  ["Better ones need level %d: one level to go."] = "更好的装备需要 %d 级：还差 1 级。",
  ["Costs more than your budget."] = "超出你的预算。",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "每个部位在其组别评估完成后填入，每帧只占几毫秒。继续游戏：不会卡顿，关闭 HERO 即停止。",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "这里所有升级都超出你的预算：最便宜的是 %s。",
  ["Fits your budget, but the set spends it on stronger buys."] = "在预算之内，但套装把预算花在了更强的购买上。",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap 不评估饰品、衬衣和战袍的效果。",
  ["In the best set for your gold."] = "属于你的金币能买的最佳套装。",
  ["In your bags:"] = "在你的背包中：",
  ["On your BUY list"] = "已在你的 BUY 清单上",
  ["On your BUY list, not a pick now"] = "在你的 BUY 清单上，但现在不是推荐",
  ["One upgrade for %s"] = "1 件升级，共 %s",
  ["Over budget"] = "超出预算",
  ["Points"] = "分数",
  ["Score"] = "评分",
  ["Slot"] = "部位",
  ["Still weighing this slot."] = "这个部位仍在评估中。",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "这一排显示你每个部位穿着的装备。部位下方的数字：拍卖行有更好的。把鼠标移到部位上可以看到没有推荐的原因。",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "勾选一行把它加入装备升级清单，取消勾选即移除。星标是 GoldCap 的推荐。",
  ["Weighing the auction house"] = "正在评估拍卖行",
  ["You wear a two-hander, so the off hand stays empty."] = "你装备着双手武器，所以副手留空。",
  ["You wear → best buy"] = "当前装备 → 最佳购买",
  ["Your DPS %s → %s (+%d%%)"] = "你的 DPS %s → %s（+%d%%）",
  ["Your main hand's pick is a two-hander."] = "主手推荐的是双手武器。",
  ["lvl %d"] = "%d 级",
  ["up to %s of %s"] = "最多 %s（共 %s）",
  ["Equip"] = "装备",
  ["You cannot change gear in combat."] = "战斗中无法更换装备。",
  ["%d points"] = "%d 点",
  ["1 point"] = "1 点",
  ["HERO looks for"] = "HERO 寻找",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "当前装备",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "替换%s",
  ["Empty slot"] = "空栏位",
  ["Best set"] = "最佳套装",
  ["Click the row for other choices"] = "点击该行查看其他选择",
  ["Shift: full tooltips"] = "Shift：完整提示",
  ["%d more"] = "还有 %d 件",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "你的全部装备",
  ["Each stat now and with the set on"] = "每项属性：现在与换上套装后",
  ["What the gear itself gives, without talents and buffs."] = "只计算装备本身的属性，不含天赋和增益效果。",
  ["%d more stats"] = "还有 %d 项属性",
  ["1 more stat"] = "还有 1 项属性",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "完成",
  ["Your pick"] = "你的选择",
  ["Level %d"] = "%d级",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "每个部位只有一件进入 BUY 清单。点击已选中的一项即可移除%s。",
  ["All of them on your BUY list"] = "全部已在 BUY 清单中",
  ["One of them on your BUY list for %s"] = "其中 1 件已在 BUY 清单中，共 %s",
  ["%d of them on your BUY list for %s"] = "其中 %d 件已在 BUY 清单中，共 %s",
  ["Your choice for this slot."] = "你为这个部位选的装备。",
  ["For later: the set buys only what you can wear at your level."] = "以后再用：套装只买你当前等级能穿的装备。",
  ["Another choice for this slot."] = "这个部位的另一个选择。",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "刚刚",
  ["%s ago"] =
    "%s前",
  ["shows after %d min"] =
    "%d分钟后显示",
  ["in %d min"] =
    "%d分钟后",
  ["under %d min"] =
    "不足%d分钟",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "拾取价值%s或以上、或精良以上品质的物品时会弹出拾取卡片。",
  ["Loot cards are off."] =
    "拾取卡片已关闭。",
  ["farming for %s"] =
    "已刷%s",
  ["NOW"] =
    "现在",
  ["New session"] =
    "新记录",
  ["looted"] =
    "已拾取",
  ["if you sell it all there"] =
    "全部卖给商人时",
  ["Items on the AH"] =
    "物品（拍卖行）",
  ["after the AH's %d%% cut"] =
    "扣除拍卖行%d%%手续费后",
  ["Best loot"] =
    "最佳拾取",
  ["Where"] =
    "地点",
  ["No items with a price yet."] =
    "还没有有价格的物品。",
  ["Sells better on the AH"] =
    "在拍卖行卖得更好",
  ["Sells better at a vendor"] =
    "卖给商人更好",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "刷金时，这里会显示每小时金币、最佳拾取和刷金地点。",
  ["When"] =
    "时间",
  ["Time"] =
    "时长",
  ["Earned"] =
    "收入",
  ["Last sessions"] =
    "最近记录",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "十分钟内没有拾取、登出或点击新记录时，记录结束。保留最近十次。",
  ["No finished sessions yet."] =
    "还没有已结束的记录。",
  ["Nothing farmed yet"] =
    "还没有刷过",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "拾取任何东西都会自动开始记录。这里会显示每小时金币、你的最佳拾取、刷金地点和最近十次记录。",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "已经没了：有人先买走了，或拍卖行已没有这件物品",
  ["Weapons"] =
    "武器",
  ["Cloth"] =
    "布甲",
  ["Leather"] =
    "皮甲",
  ["Mail"] =
    "锁甲",
  ["Plate and other armor"] =
    "板甲及其他护甲",
  ["Recipes"] =
    "配方",
  ["Pets"] =
    "宠物",
  ["Other items"] =
    "其他物品",
  ["All items"] =
    "全部物品",
  ["%d kinds"] =
    "%d 类",
  ["Show on ITEMS"] =
    "在 ITEMS 显示",
  ["Show everything"] =
    "全部显示",
  ["Min profit per item"] =
    "每件最低利润",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "每件物品的最低利润也在这里选择。当前：%s。",
  ["Show deals from %s"] =
    "显示 %s 起的交易",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "将此面板的最低利润设为 %s。你可以随时在设置中更改。",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "选择 ITEMS 面板显示哪些物品。两次扫描之间，狙击只读取你勾选的武器和护甲，因此它们的交易出现得更快。配方、宠物和其他物品仍来自每 15 分钟一次的完整扫描：取消勾选只会隐藏它们。置顶的物品始终显示。",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "只显示并购买低于市场至少这么多的交易。低于商人收购价的、你的价格、你关注的分组和已固定的物品仍会显示。0 表示任何折扣都可以。",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "单次购买花费的金币永远不超过这个数。DEALS 按键永远不会超过它购买。0 表示不限。",
  ["%d sold"] = "售出 %d",
  ["%d unsold"] = "未售出 %d",
  ["%d up now"] = "在售 %d",
  ["Listed once: %s."] = "上架 1 次：%s。",
  ["Listed %d times: %s."] = "上架 %d 次：%s。",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "高风险：一次购买最多会用掉你 %d%% 的金币。如果卖不出去，这笔金币就会被套住。",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "你的属性：%s",
  ["Your DPS %s → %s (-%d%%)"] = "你的 DPS %s → %s（-%d%%）",
  ["What my spec wants"] = "我的专精需要的",
  ["Stats I pick"] = "我自己选的属性",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO 会用你的金币尽量多地换取你选的属性，其他一概不计。",
  ["More stats"] = "更多属性",
  ["Fewer stats"] = "更少属性",
  ["Pick at least one. Until then HERO looks for what your spec wants."] = "至少选一项。在此之前，HERO 按你的专精需要来找。",
  ["Your weapon gives way only to one that hits about as hard."] = "只有威力相近的武器才会替换你的武器。",
  ["What matters more"] = "哪项更重要",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "×1 时所选属性同等重要；×2 时 HERO 把该属性按两倍计算。",
  ["The list changes as you click"] = "列表随点击即时变化",
  ["Not an upgrade: none of the stats you picked"] = "不是升级：没有你选的属性",
  ["Your DPS"] = "你的 DPS",
  ["HERO now looks for: %s"] = "HERO 现在寻找：%s",
  ["Name the stats you want, for example /gc weights only STA SPI"] = "请写出你想要的属性，例如 /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "价格已下调",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "已连续退回 %d 次。本周玩家为它付的价格约为 %s，因此上架价为 %s，而不是 %s。",
  ["Type your own price to change it."] = "输入你自己的价格即可更改。",
  ["Lower the price of gear that keeps coming back"] = "降低反复退回的装备的价格",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "当带有后缀（如“巨熊”）的装备反复未售出退回，且价格远高于本周玩家为它付过的价格时，上架会降低价格，但不会低于你的成本。需要 GoldCap Companion。",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "买入价",
  ["TIME LEFT"] = "剩余时间",
  ["CHEAPEST"] = "最低价",
  ["HELD BACK %d"] = "已保留 %d",
  ["POST passes these by. Click one to post it yourself."] = "上架按钮会跳过这些。点击即可自己上架。",
  ["How often it sells"] = "多久能卖出",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "此物品最近结束的挂单中有多少成交，数据来自 goldcap.gg。横线表示结束的挂单太少，无法判断。",
  ["Time left"] = "剩余时间",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "你的此物品中最早到期的一批还剩多久。未售出的会通过邮件退回，保证金不退。",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "到手金额减去你买这些货花的钱。只有 GoldCap 知道全部货物的买入价时才显示。",
  ["%d min"] = "%d分钟",
  ["YOU GET"] = "到手金额",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] = "为 0 时显示所有交易，无论折扣多小。",
  ["A whole stack earns at least"] = "整组至少赚",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "购买按钮一出现闪电标记就能一键买下。关闭时，会先打开确认窗口。",
  ["At 0 any undercut counts. Lots far below their value are always queued."] = "为 0 时任何压价都算。远低于价值的拍卖总会进入队列。",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] = "在商人处列出商人出价不低于拍卖行的物品。",
  ["Auction"] = "拍卖行",
  ["BUY buys in one click"] = "购买按钮一键买下",
  ["Beside the game's own windows"] = "游戏自带窗口旁",
  ["Best"] = "最佳",
  ["Best takes the vendor or the auction house, whichever pays more."] = "最佳：商人和拍卖行哪边出价高就按哪边算。",
  ["By the stats that matter for you on the HERO tab."] = "按 HERO 标签页中对你重要的属性判断。",
  ["Cancel when undercut by more than"] = "被压价超过此值时取消",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "比你的价格更便宜的挂单，按正常销量要几小时卖完。超过就拒绝这笔交易。",
  ["Count what you loot at"] = "拾取物品计价",
  ["Deals"] = "交易",
  ["Drag it anywhere on the screen."] = "可拖到屏幕上任意位置。",
  ["Each item takes"] = "每件物品占",
  ["Each material with its price and its chance."] = "每种材料的价格和几率。",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "在购买窗口上每转一格滚轮，就按一次它的主按钮：检查、购买或确认。",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] = "用于成组出售的商品。卖得慢时，GoldCap 会少买一些。",
  ["For items that have no time of their own."] = "用于没有单独设定时长的物品。",
  ["For one item. Rare and better items always show."] = "按单件计算。精良及以上品质的物品总会显示。",
  ["From 90 to 130."] = "可设 90 到 130。",
  ["From this price"] = "价值至少",
  ["Gold"] = "金币",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap 选一个卖得出的价格。跟价取最低价，压价略低于最低价。",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "为 goldcap.gg 的“去哪里刷”提供数据。绝不发送你的角色名。",
  ["Herbs, ore, cloth, potions and other goods."] = "草药、矿石、布料、药水等商品。",
  ["Highest price to pay"] = "最高支付价",
  ["Hours a wall may take to sell"] = "卖墙最多几小时卖完",
  ["How GoldCap looks"] = "GoldCap 外观",
  ["How long"] = "时长",
  ["How many items in your bags fetch more on the auction house."] = "背包里有多少物品在拍卖行更值钱。",
  ["In 24 hours. The price to sell at is then lowered."] = "按 24 小时内的涨幅。超过时会调低卖出价。",
  ["In a narrow window it is always two lines."] = "窗口较窄时总是双行。",
  ["In gold, after the auction house takes its cut."] = "以金币计，扣除拍卖行手续费后。",
  ["In one buy, take at most"] = "单次购买最多",
  ["In the last 24 hours. A falling price may keep falling."] = "按过去 24 小时内的跌幅。正在跌的价格可能还会跌。",
  ["It earns at least"] = "至少赚",
  ["It is cheaper than usual by"] = "比平时便宜至少",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "弹出时显示价格并播放你的交易提示音。点击即可关闭。",
  ["It then follows the game's master volume."] = "此时跟随游戏主音量。",
  ["Items you chose to keep"] = "你选择保留的物品",
  ["Its profit is at least"] = "利润至少为",
  ["Its quality is at least"] = "品质至少为",
  ["Leave it empty for no limit."] = "留空即不限。",
  ["Loot and farm"] = "拾取与刷金",
  ["Match"] = "跟价",
  ["Never under what you paid for it. Needs the GoldCap Companion."] = "绝不低于你的买入价。需要 GoldCap Companion。",
  ["Nine to choose from. Changes after a reload."] = "共九种可选。重新加载后生效。",
  ["Of the gold on you."] = "占你身上金币的比例。",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "相对常规价格。设为 130% 时，每项最多可贵出 30%，其余的先等着。",
  ["Of what you pay for it."] = "占你支付金额的比例。",
  ["On average, at today's prices."] = "按今天的价格计算的平均值。",
  ["On the BUY tab"] = "BUY 标签页",
  ["On the DEALS list"] = "DEALS 列表",
  ["One item earns at least"] = "单件至少赚",
  ["One line"] = "单行",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "单行可显示两倍的物品。双行会把详情放在名称下方。",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "当拍卖行显示卖得一样快时，挂在最低价上方一级。",
  ["Open GoldCap too"] = "同时打开 GoldCap",
  ["Panel at professions"] = "专业窗口面板",
  ["Part of your gold"] = "金币占比",
  ["Pick one to hear it."] = "选一个即可试听。",
  ["Play a sound"] = "播放提示音",
  ["Play it even when sound effects are off"] = "关闭音效时也播放",
  ["Posting"] = "上架",
  ["Purchases"] = "购买",
  ["Put it back"] = "还原",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "在刷新旁放一个滚轮按钮。点亮后，每转一格滚轮就上架下一件物品。每次打开拍卖行都会恢复关闭。",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "在扫描旁放一个滚轮按钮。点亮后，每转一格滚轮就购买下一笔交易。每次打开拍卖行都会恢复关闭。",
  ["Puts it back in the middle, at its first size."] = "放回屏幕中央，恢复初始大小。",
  ["Risk checks"] = "风险检查",
  ["Saved as you change them"] = "更改即自动保存",
  ["Sell to vendor card"] = "出售给商人卡片",
  ["Show a card"] = "显示卡片",
  ["Show a deal only if"] = "仅在以下情况显示交易",
  ["Show under an item"] = "在物品提示中显示",
  ["Size and place of the window"] = "窗口大小和位置",
  ["Skip it if the price fell by more than"] = "价格跌幅超过此值则跳过",
  ["Small window with your gold an hour"] = "每小时金币小窗口",
  ["So you can look away while AUTO works."] = "这样自动运行时你不用一直盯着。",
  ["Start and sound"] = "启动与声音",
  ["Start looking for deals"] = "开始寻找交易",
  ["Starting price"] = "起始价格",
  ["Stop at your own price"] = "达到你的价格时停下",
  ["Text size"] = "文字大小",
  ["The Sell to vendor card leaves them out."] = "出售给商人卡片不会列出它们。",
  ["The list on SELL"] = "SELL 中的列表",
  ["The same as the game, or one of your own."] = "跟随游戏，或自选一种。",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "7 天内的常规价格，以及每天卖出多少。需要 GoldCap Companion。",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "想改用按键，请在按键设置的 GoldCap 下设置“DEALS：下一步”。",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "想改用按键，请在按键设置的 GoldCap 下设置“SELL：上架下一个”。",
  ["Tooltips"] = "鼠标提示",
  ["Treat a rise as a spike above"] = "涨幅超过此值视为暴涨",
  ["Turns AUTO on for you."] = "替你开启自动。",
  ["Two lines"] = "双行",
  ["Undercut"] = "压价",
  ["Units"] = "数量",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "武器、护甲、戒指、配方和宠物。扣除拍卖行手续费后计算。",
  ["What disenchanting it gives"] = "分解所得材料",
  ["What disenchanting it is worth"] = "分解价值",
  ["What is worth crafting, and your craft queue."] = "值得制作的物品和你的制作队列。",
  ["What it sold for this week"] = "本周成交价",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "每次上架卖不出一件或已退回两次的物品，以及带“巨熊”等后缀的装备。",
  ["When a deal is found"] = "找到交易时",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "有挂单达到你在 goldcap.gg 设定的价格时，停止扫描并打开它的购买窗口。",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "关闭后，可点击拍卖行底部的 GoldCap 标签或输入 /gc sniper 打开。",
  ["When you loot something valuable"] = "拾取到值钱物品时",
  ["When you open the auction house"] = "打开拍卖行时",
  ["When you post"] = "上架时",
  ["Whether it is better than what you wear"] = "是否优于身上装备",
  ["Which sound"] = "哪种提示音",
  ["While you farm"] = "刷金时",
  ["Window"] = "窗口",
  ["With %s on you, one buy costs up to %s."] = "你身上有 %s，单次购买最多花 %s。",
  ["Worse items still show when a vendor pays more than they cost."] = "低于此品质的物品，若商人收购价高于挂单价，仍会显示。",
  ["no limit"] = "不限",
  ["Set back to %s"] = "恢复为 %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "有 %d 笔被你的设置隐藏：交易所需的折扣，或单次购买可花的金币。",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "只有单次购买可花的金币比例拦下了这笔购买。提高数量即可超出购买。",
  ["This buy spends %s of your gold. One buy may take %s of it."] = "这笔购买花掉你 %s 的金币。单次购买最多可花 %s。",
  ["This buy costs %s. One buy may take %s."] = "这笔购买花费 %s。单次购买最多可花 %s。",
  ["Costs more than the gold one buy may take."] = "超过了单次购买可花的金币。",
  ["price went up"] = "价格已上涨",
  ["bought or repriced"] = "被买走或改价",
  ["under your minimum profit"] = "低于你的最低利润",
  ["you have enough of it"] = "你的存货已足够",
  ["cheaper copies are up"] = "有更便宜的在卖",
  ["reading its market"] = "正在读取行情",
  ["over your gold for one buy"] = "超出单次购买上限",
  ["You already have as many of these as should sell soon. Sell those first."] = "你手上的数量已够近期售出。先把这些卖掉。",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "被核对拒绝的交易也在列表中，并注明原因。点击可再次隐藏。",
  ["Click to see the deals the check refused, each with the reason."] = "点击查看被核对拒绝的交易及其原因。",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "只要上方的%s亮着，被拒绝的交易就会留在列表中。点击它即可隐藏。",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "此角色最近 %s 没有记录：游戏在保存前就关闭了，或者你是在另一台电脑上或没有 GoldCap 的情况下玩的。那段时间买的东西在 SELL 里没有成本。游戏只在登出或输入 /reload 时保存，所以买完一轮后请输入 /reload。",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "GoldCap 没有此角色最近某次游戏的记录。如果是那时买的，它不知道你花了多少。点击该物品，再点“%s”。",
}
