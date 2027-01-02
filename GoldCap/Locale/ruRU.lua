local _, GC = ...

-- Russian. Terminology follows apps/web/messages/ru.json where the site has the same concept.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.ruRU = {
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d по %s за штуку  (%s всего, %s комиссия)%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion обновляет это сам: /goldcap companion.",
  [" · %d keys"] = " · ключей: %d",
  [" · below cost"] = " · ниже себестоимости",
  [" · identity unresolved"] = " · позиция не опознана",
  [" · stale %ds"] = " · устарело %dс",
  [". Check again"] = ". Проверьте ещё раз",
  ["%s · commands (/goldcap works too):"] =
    "%s · команды (можно и /goldcap):",
  ["open or close the GoldCap window"] =
    "открыть или закрыть окно GoldCap",
  ["scan the auction house now"] =
    "сканировать аукцион сейчас",
  ["find gear upgrades on the auction house"] =
    "найти улучшения снаряжения на аукционе",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "веса характеристик для улучшений, например /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "сколько дадут за сумки торговец и аукцион",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "золото на ездовое животное: задать цену, например /gc mount 100g, или clear, share",
  ["count what you loot: on, off or clear"] =
    "считать добычу: on, off или clear",
  ["disenchant your gear one press at a time"] =
    "распылять снаряжение по одному нажатию",
  ["what to put in and take out of the Warband Bank"] =
    "что положить в банк отряда и что забрать из него",
  ["your recent auction house sales"] =
    "ваши последние продажи на аукционе",
  ["sales and buys over the last 24 hours"] =
    "продажи и покупки за последние 24 часа",
  ["keep prices fresh with GoldCap Companion"] =
    "свежие цены через GoldCap Companion",
  ["paste prices copied from goldcap.gg"] =
    "вставить цены, скопированные с goldcap.gg",
  ["which prices GoldCap has and how old they are"] =
    "какие цены есть у GoldCap и какой они давности",
  ["what GoldCap does, and how fresh your prices are"] =
    "что умеет GoldCap и насколько свежи ваши цены",
  ["show or hide the GoldCap button by the minimap"] =
    "показать или скрыть кнопку GoldCap у миникарты",
  ["move the window back to the middle of the screen"] =
    "вернуть окно в середину экрана",
  ["%d (whole lot)"] = "%d (весь лот)",
  ["%d ahead of you"] = "%d впереди вас",
  ["%d at %s"] = "%d по %s",
  ["%d caps · %s"] = "%d потолков · %s",
  ["%d days"] = "%d дн.",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "%d сделок с последнего сканирования. Нажмите «Скан», чтобы обновить",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d отсеяно: трудно перепродать или ниже вашей минимальной прибыли с покупки",
  ["%d held back"] = "%d придержано",
  ["%d hidden: the live check refused them"] = "%d скрыто: живая проверка их отклонила",
  ["%d hits"] = "находок: %d",
  ["%d lots, %s asked"] = "%d лотов, просят %s",
  ["%d of %d"] = "%d из %d",
  ["%d of %d at or under your cap"] = "%d из %d по вашему потолку или дешевле",
  ["%d of %d done"] = "готово %d из %d",
  ["%d prices in one request · books still loading"] = "%d цен одним запросом · стаканы догружаются",
  ["%d refused by live checks. Press %s above to review them"] =
    "%d отклонено живой проверкой. Нажмите %s вверху, чтобы посмотреть",
  ["%d units"] = "%d шт.",
  ["1 unit"] = "1 шт.",
  ["%d units · %d prices"] = "%d шт. · %d цен",
  ["%d · %d/%d covered"] = "%d · %d/%d покрыто",
  ["%d/%d covered"] = "%d/%d покрыто",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s за штуку    всего %s -> %s",
  ["%s ahead"] = "%s впереди",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s: нужно число, например /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s шт. по %d ценам",
  ["%s · %s under market"] = "%s · на %s ниже рынка",
  ["%s · at market price"] = "%s · по рыночной цене",
  ["%s: %d unit%s without a cost"] = "%s: %d единиц%s без себестоимости",
  ["%s+ ahead"] = "%s+ впереди",
  ["%s+, %d prices read"] = "%s+, прочитано %d цен",
  ["1 lot, %s asked"] = "1 лот, просят %s",
  ["24h trend"] = "Тренд за 24ч",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "Прочерк значит, что себестоимость известна не по всем единицам. Из рыночной цены она никогда не выдумывается.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "Ориентир, а не обещание: перепродажа по 95% импортированной рыночной стоимости, на количество, которое одобрит сама проверка.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "Если несколько покупок свёрнуты в одну строку, удалятся они все.",
  ["AH answered empty %ds ago"] = "Аукцион ответил пусто %dс назад",
  ["AH value"] = "Оценка на аукционе",
  ["AH, cheapest version"] = "Аукцион, самая дешёвая версия",
  ["AUTO"] = "АВТО",
  ["AUTO · SCANNING"] = "АВТО · СКАН",
  ["AUTO · FULL SCAN"] = "АВТО · ПОЛНЫЙ СКАН",
  ["AVOID"] = "ИЗБЕГАТЬ",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "Выше этого роста за 24 часа рыночная стоимость считается всплеском и занижается.",
  ["Above your price: quoted %s, your price %s"] = "Выше вашей цены: котировка %s, ваша цена %s",
  ["Alert target"] = "Цель оповещения",
  ["All"] = "Все",
  ["Archive this run"] = "Убрать список в архив",
  ["Archived"] = "Архив",
  ["Asks for a second click to confirm."] = "Требует второй клик для подтверждения.",
  ["At a vendor"] = "У торговца",
  ["At your pace you reach it at level %d."] = "В вашем темпе вы накопите к %d уровню.",
  ["At your pace you will be %s short at level 40."] = "В вашем темпе на 40 уровне не хватит %s.",
  ["At your price"] = "По вашей цене",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "Аукцион не ответил. GoldCap сам спросит ещё раз.",
  ["Auction House is not open"] = "Аукцион не открыт",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "Авто: держит полное сканирование включённым постоянно и мгновенно уступает, когда вы покупаете, поищите на аукционе сами или проверьте почту. Клик переключает.",
  ["Avoid"] = "Избегать",
  ["BUY (unverified)"] = "КУПИТЬ (без проверки)",
  ["Background check"] = "Фоновая проверка",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "Blizzard ещё не опубликовала цену верховой езды. Введите /gc mount и ожидаемую цену.",
  ["Blizzard's price: %s"] = "Цена Blizzard: %s",
  ["Blizzard's price: %s · %d s left"] = "Цена Blizzard: %s · осталось %d с",
  ["Bought"] = "Куплено",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "Точка безубыточности: самая низкая цена, которая после комиссии всё ещё возвращает вашу себестоимость. Ниже неё убыток.",
  ["Bundled %s data"] = "Встроенные данные %s",
  ["Bundled data"] = "Встроенные данные",
  ["Buy"] = "Купить",
  ["Buy it whole instead"] = "Лучше купить целиком",
  ["Buy less"] = "Купить меньше",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "Покупки: %s · строк %d · купить %d · у торговца %d · потрачено %s · осталось ~%s",
  ["Buy: no run selected."] = "Покупки: список не выбран.",
  ["CANCEL %d"] = "ОТМЕНИТЬ %d",
  ["CANCEL LOT?"] = "ОТМЕНИТЬ ЛОТ?",
  ["CANCELLING…"] = "ОТМЕНА…",
  ["CONFIRM"] = "ПОДТВЕРДИТЬ",
  ["COST"] = "ЗАКУП",
  ["Can't price this"] = "Цену не оценить",
  ["Cancel"] = "Отмена",
  ["Cancel lot"] = "Отменить",
  ["Cancel lot?"] = "Отменить?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "Отменить лот и потерять залог. Нажмите ещё раз для подтверждения",
  ["Cancel timed out"] = "Время на отмену истекло",
  ["Cancelling lot…"] = "Отменяем лот…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "Отменяет этот активный лот, но заново он НЕ выставляется. Залог теряется, предметы приходят почтой; когда придут, выставьте их заново из этой же строки.",
  ["Cannot post this position"] = "Нельзя выставить эту позицию",
  ["Cannot remove this entry"] = "Нельзя удалить эту запись",
  ["Cannot repost this lot"] = "Нельзя перевыставить этот лот",
  ["Cap for %s"] = "Потолок для %s",
  ["Capped by how fast this actually sells, not by your wallet."] =
    "Ограничено скоростью продаж, а не вашим золотом.",
  ["Change the cap…"] = "Изменить потолок…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "Более дешёвые лоты ещё есть, но при этой скорости их разберут за часы.",
  ["Check"] = "Проверка",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "Проверка пересчитывает это по живой книге заявок, прежде чем тронется золото, и может дать меньше или вовсе отказать, если рынок сдвинулся после последнего импорта.",
  ["Checked against the live order book a moment ago."] =
    "Только что сверено с живым стаканом заявок.",
  ["Checked: %d of the top %d on screen"] = "Проверено: %d из %d верхних на экране",
  ["Checking prices…"] = "Проверяем цены…",
  ["Checking prices: waiting for the Auction House…"] = "Проверяем цены: ждём аукцион…",
  ["Checking this item's price…"] = "Проверяем цену этого предмета…",
  ["Checking..."] = "Проверяю...",
  ["Clear to buy"] = "Можно покупать",
  ["Click Confirm to post"] = "Нажмите «Подтвердить», чтобы выставить",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "Ещё один клик отменит активный лот. Заново он не выставляется: залог теряется, а предметы придут почтой, а не сразу в сумки.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "Ещё один клик удалит эту введённую вручную себестоимость навсегда.",
  ["Close"] = "Закрыть",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "Companion сам обновляет цены: /goldcap companion",
  ["Companion sync rejected:"] = "Синхронизация Companion отклонена:",
  ["Confirm"] = "Подтвердить",
  ["Confirm the cancel"] = "Подтвердить отмену",
  ["Confirm the removal"] = "Подтвердить удаление",
  ["Copy vendor list"] = "Скопировать список для торговца",
  ["Cost per unit"] = "Себестоимость за штуку",
  ["Cost unknown for %d of %d"] = "Себестоимость неизвестна для %d из %d",
  ["Costs more than your per-buy wallet limit allows."] =
    "Стоит больше, чем позволяет ваш лимит на одну покупку.",
  ["Could not read that amount. Type it like 12g 50s."] = "Не удалось прочитать сумму. Введите так: 12g 50s.",
  ["Don't skip"] = "Не пропускать",
  ["Everything here is bought"] = "Здесь всё куплено",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap теперь считает, что выпадает из вашей добычи, для шансов выпадения на goldcap.gg. Он хранит названия существ, объектов и мест, но никогда не имена игроков. Companion начнёт делиться этим, когда выйдет эта часть. Чтобы остановить, введите /gc loot off.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "Если Companion подключён, сессии фарма отправляются на goldcap.gg. В разделе Где фармить > Мой фарм они видны с золотом в час по местам, и они же учитываются в золоте в час по местам для всех. Отправляются время, зоны и подземелья, места на карте, где вы собрали добычу, сама добыча, уровень, класс, навык горного дела и травничества и размер группы, но никогда не имя персонажа. Уже сохранённые сессии тоже отправятся.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "Если Companion подключён, ваш фарм виден на goldcap.gg, в разделе Где фармить > Мой фарм, с золотом в час по местам. Он учитывается и в золоте в час по местам для всех, но всегда без имени персонажа.",
  ["Turn it off in %s."] =
    "Отключить можно в %s.",
  ["Share farm sessions"] =
    "Делиться сессиями фарма",
  ["Sharing off"] =
    "Отправка выключена",
  ["Farm sessions are no longer shared."] =
    "Сессии фарма больше не отправляются.",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "Предметов в сумках, которые на аукционе стоят больше, чем у торговца: %d (на %s больше).",
  ["Items still loading: %d. Open this again in a moment."] =
    "Ещё загружается предметов: %d. Откройте это снова через минуту.",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "Подсчёт добычи выключен. Введите /gc loot clear, чтобы удалить записанное.",
  ["Loot counting is on."] = "Подсчёт добычи включён.",
  ["Loot record cleared."] = "Запись добычи удалена.",
  ["Market"] = "Рынок",
  ["Mount cost cleared."] = "Цена верховой езды сброшена.",
  ["Mount cost set to %s."] = "Цена верховой езды: %s.",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "Пока нет скана с экипировкой. Откройте аукцион, и GoldCap его просканирует.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "Для вашего класса пока нет весов характеристик. Задайте их так: /gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] =
    "На аукционе нет ничего лучше вашей экипировки для вашего уровня.",
  ["Nothing on this list matches."] = "В этом списке ничего не подходит.",
  ["Over cap"] = "Выше потолка",
  ["PRICE EACH"] = "ЦЕНА ЗА ШТ.",
  ["Play a little longer for an estimate of your pace."] = "Поиграйте ещё немного, чтобы оценить ваш темп.",
  ["RAISE CAP TO %s"] = "ПОДНЯТЬ ДО %s",
  ["SET CAP TO %s"] = "ПОТОЛОК %s",
  ["ROAD TO 40"] = "ПУТЬ К 40 УРОВНЮ",
  ["Raise cap to %s"] = "Поднять потолок до %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] =
    "Путь к 40 уровню с GoldCap: %s из %s на ездовое животное (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "Путь к 40 уровню: %s из %s (золото %s, сумки %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "Путь к 40 уровню: у вас %s (золото %s, сумки %s).",
  ["Runs"] = "Списки",
  ["Set cap"] = "Задать потолок",
  ["Skip"] = "Пропустить",
  ["Skip for now"] = "Пока пропустить",
  ["Skipped"] = "Пропущено",
  ["Split into reagents (craft %d×)"] = "Разложить на реагенты (крафт %d×)",
  ["Stat weights: %s"] = "Веса характеристик: %s",
  ["The rest is skipped for now"] = "Остальное пока пропущено",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "Этот клиент не сообщает характеристики предметов, поэтому GoldCap не может сравнить экипировку.",
  ["This lot holds more units than your Max units per buy."] =
    "В этом лоте больше штук, чем ваш «Макс. штук за одну покупку».",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "Не нашли следующий лот в очереди на отмену. Попробуйте ещё раз",
  ["DISC"] = "СКИДКА",
  ["DONE"] = "ГОТОВО",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "Удаляет только себестоимость, введённую вручную в «Указать цену», но не покупку, которую GoldCap поймал сам или сопоставил с почтой.",
  ["Discount"] = "Скидка",
  ["Discount vs market value from your GoldCap import"] =
    "Скидка от рыночной стоимости из вашего импорта GoldCap",
  ["Duration"] = "Срок",
  ["Enlarge the window to see details"] = "Увеличьте окно, чтобы видеть детали",
  ["Enter a whole quantity"] = "Введите целое количество",
  ["Enter an exact positive cost"] = "Введите точную положительную себестоимость",
  ["Entry price (avg fill)"] = "Цена входа (среднее исполнение)",
  ["Entry total"] = "Всего на входе",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "Всё остальное в порядке. Будь на этом персонаже больше золота, это была бы покупка.",
  ["FIFO allocations"] = "Распределение FIFO",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "Получаем свежую цену для предмета. Нажмите «Выставить» ещё раз через мгновение",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "Получаем свежую цену для лота. Нажмите «Отменить» ещё раз через мгновение",
  ["Finish the pending post first"] = "Сначала завершите текущее выставление",
  ["Finish the pending post or repost first"] =
    "Сначала завершите текущее выставление или перевыставление",
  ["Full pass over them: %.1fs"] = "Полный проход по ним: %.1fс",
  ["Full pass over them: measuring..."] = "Полный проход по ним: измеряем...",
  ["GOLDCAP"] = "GOLDCAP",
  ["Gold tied up"] = "Заморожено золота",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] =
    "GoldCap не может точно определить, какой это стек в сумке",
  ["GoldCap data age"] = "Возраст данных GoldCap",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap перепроверяет верхние %d строк по живому аукциону примерно каждые %dс. Отклонённые строки скрыты. Покупка всегда остаётся вашим кликом.",
  ["GoldCap value"] = "Оценка GoldCap",
  ["GoldCap: Import realm prices"] = "GoldCap: импорт цен реалма",
  ["GoldCap's"] = "от GoldCap",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "Что GoldCap советует по этому предмету и по какой цене.",
  ["Gone"] = "Ушёл",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "Серый цвет означает, что котировка устарела; «Выставить» и перевыставление обновят её перед действием.",
  ["HIDDEN 0"] = "СКРЫТО 0",
  ["HOLDING %d"] = "ДЕРЖИМ %d",
  ["Held back from cancelling"] = "Придержано от отмены",
  ["Held back from the queue"] = "Придержано из очереди",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "Сколько часов обычных продаж может держаться стена под вашей ценой выхода, прежде чем сделка будет отклонена.",
  ["ITEM"] = "ПРЕДМЕТ",
  ["If it clears"] = "Если продастся",
  ["Import"] = "Импорт",
  ["Import failed:"] = "Импорт не удался:",
  ["Import from goldcap.gg to arm the sniper"] = "Импортируйте данные с goldcap.gg, чтобы включить снайпер",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "Установите бесплатный GoldCap Companion, чтобы цены обновлялись сами (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "Это то, что нужно перебить, чтобы продать быстро, а не то, сколько предмет стоит. Один спешащий продавец может опустить цену намного ниже стоимости, и GoldCap не пойдёт за ним вниз. Смотрите WHAT TO DO, чтобы увидеть цену, по которой он действительно выставит.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "Себестоимость не выдумывается из рыночной цены, поэтому пока вы её не введёте, прибыль останется неизвестной.",
  ["Item"] = "Предмет",
  ["Item %d"] = "Предмет %d",
  ["Item level %d, below the %d your price is for"] =
    "Ур. предмета %d, ниже %d, на который рассчитана ваша цена",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Предметы: снаряжение, питомцы и рецепты, оценённые по эталону региона из вашего импорта. Скорость продажи не измеряется, поэтому они никогда не получают статус БЕЗОПАСНО. Покупать или нет, решать вам, а GoldCap проверяет их только пока эта доска открыта.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Перепродажа: снаряжение, питомцы и рецепты, оценённые по эталону региона из вашего импорта. Скорость продажи не измеряется, поэтому они никогда не получают статус БЕЗОПАСНО. Покупать или нет, решать вам, а GoldCap проверяет их только пока эта доска открыта.",
  ["LISTED"] = "ВЫСТАВЛЕНО",
  ["Language"] = "Язык",
  ["Language changed. Type /reload to apply it everywhere."] =
    "Язык изменён. Введите /reload, чтобы применить его везде.",
  ["Skin"] = "Оформление",
  ["Reload now"] = "Перезагрузить сейчас",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "не удалось применить выбранное оформление, в этом сеансе используется оформление GoldCap",
  ["Last post may still go up. Wait a minute"] = "Ещё может выставиться. Подождите минуту",
  ["Level 40 reached: %s to go."] = "Уровень 40 достигнут: не хватает %s.",
  ["Last result: %ds ago"] = "Последний результат: %dс назад",
  ["Last result: none yet this visit"] = "Последний результат: пока не было в этот визит",
  ["Listed"] = "Выставлено",
  ["Listed, all versions"] = "Выставлено, все версии",
  ["Listed at %s, far below market. Repost."] =
    "Выставлено за %s, намного ниже рынка. Перевыставьте.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "Выставлено по цене, заданной вами на goldcap.gg, или дешевле. Перепродастся ли, судить вам.",
  ["Listings"] = "Лотов",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "Выставляет этот предмет по цене из его строки: товар всем объёмом, обычный предмет одним стеком, или столько, сколько указано в СКОЛЬКО.",
  ["Live ask"] = "Цена в стакане",
  ["Lot cancelled; wait for it to return to bags"] =
    "Лот отменён; дождитесь его возврата в сумки",
  ["MARKET"] = "РЫНОК",
  ["MARKET / UNIT"] = "РЫНОК / ШТ",
  ["MATCH"] = "СРАВНЯТЬ",
  ["Market per unit"] = "Рынок за штуку",
  ["Market reference"] = "Рыночный ориентир",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "На вкладке %s пропускать покупку, если вся покупка после комиссии аукциона приносит меньше этой суммы. Вводите так: 20c, 5s или 1g. 0 значит без минимума.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "На вкладке %s пропускать предмет, если одна штука после комиссии аукциона приносит меньше этой суммы. Вводите так: 45s, 1g или 1g 50s. 0 значит без минимума.",
  ["%d found under your %s minimum profit."] = "Находок: %d, все ниже вашего минимума прибыли %s.",
  ["Lower it in Settings to see them."] = "Понизьте его в настройках, чтобы их увидеть.",
  ["%d hidden: under your %s minimum profit"] = "%d скрыто: ниже вашего минимума прибыли %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "Введите с единицей: 50c, 5s или 1g",
  ["To buy"] = "К покупке",
  ["To craft"] = "Крафт",
  ["Unknown stat %s. Use one of: %s"] = "Неизвестная характеристика %s. Используйте одну из: %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "Улучшений экипировки на аукционе: %d. Введите /gc upgrades, чтобы их увидеть.",
  ["Use the default cap"] = "Потолок по умолчанию",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "При 5% и выше лот ниже цены торговца может тратить половину вашего золота, ниже рынка четверть, или эту долю, если она больше.",
  ["Missing cost"] = "Нет себестоимости",
  ["NO LIVE PRICE YET"] = "ПОКА НЕТ ЖИВОЙ ЦЕНЫ",
  ["YOUR LISTS"] = "ВАШИ СПИСКИ",
  ["NOTHING TO CANCEL"] = "НЕЧЕГО ОТМЕНЯТЬ",
  ["Needs a live price check before it can be bought."] =
    "Перед покупкой нужна живая проверка цены.",
  ["Needs gold"] = "Нужно золото",
  ["Never spend more than this share of your gold on one purchase."] =
    "Никогда не тратить на одну покупку больше этой доли вашего золота.",
  ["No answer yet, listening for a minute"] = "Аукцион пока не ответил, ждём ещё минуту",
  ["No deals passed the safety checks right now."] =
    "Сейчас ни одна сделка не прошла проверок безопасности.",
  ["No deals to show, and no realm prices yet."] = "Сделок нет, и цен реалма пока тоже.",
  ["No deals yet."] = "Сделок пока нет.",
  ["No exact auction key"] = "Нет точного ключа аукциона",
  ["No exact bag stack"] = "Нет точного стека в сумке",
  ["No exact bag variant"] = "Нет точного варианта в сумке",
  ["No live listings came back for this item."] =
    "По этому предмету не пришло ни одного живого лота.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "Для этого предмета ещё нет эталонной цены региона. Импортируйте снова, когда goldcap.gg её опубликует.",
  ["No safe resale price could be worked out."] =
    "Безопасную цену перепродажи вычислить не удалось.",
  ["No sales data for this item."] = "Нет данных о продажах этого предмета.",
  ["Not enough gold on this character to buy what GoldCap finds"] = "Не хватает золота на этом персонаже, чтобы купить находки",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "Не хватает золота на находки. Вещи в сумках стоят %s на аукционе: выставьте их в SELL.",
  ["Not enough units on the Auction House to fill that quantity."] =
    "На аукционе не хватает единиц, чтобы набрать это количество.",
  ["The deposit outweighs the gain and is lost if unsold"] = "Залог больше выгоды и пропадёт, если не купят",
  ["Nothing is being held back."] = "Ничего не придержано.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "После этой покупки не останется того, во что продавать, поэтому цены выхода нет.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "Ни один лот не дотягивает до уровня предмета, на котором измерена эталонная цена.",
  ["Nothing listed on the AH right now"] = "Сейчас на аукционе ничего не выставлено",
  ["Nothing to sell"] = "Нечего продавать",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "В сумках нечего выставить. Купите что-нибудь на вкладке DEALS или заберите почту: всё, что можно продать, появится здесь с готовой ценой.",
  ["No auctions up"] = "Лотов нет",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "У этого персонажа нет активных лотов. То, что вы выставите, появится здесь, с подсказкой, что снять, а что оставить.",
  ["No match"] = "Ничего не найдено",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "На этой вкладке ничего не подходит под поиск. Очистите поле, чтобы увидеть всё.",
  ["Still pricing"] = "Цены ещё идут",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "Аукцион ещё отвечает. Предметы появятся здесь по мере того, как придут их цены.",
  ["Every cost is known"] = "Себестоимость известна",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "Для всего в сумках уже записано, сколько вы заплатили. Выключите БЕЗ ЧЕКА, чтобы увидеть всё.",
  ["Nothing queued to cancel"] = "В очереди на отмену ничего нет",
  ["Nothing queued to post"] = "В очереди на выставление ничего нет",
  ["Nothing to remove"] = "Нечего удалять",
  ["ON THE AUCTION HOUSE"] = "НА АУКЦИОНЕ",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "Разовое сканирование всего аукциона постраничными запросами. Занимает примерно 15-60 секунд на загруженных реалмах. Без отката: сканируйте когда угодно.",
  ["Open the Auction House first."] = "Сначала откройте аукцион.",
  ["Open the Auction House to begin scanning."] = "Откройте аукцион, чтобы начать сканирование.",
  ["Open the deals board. /gc for commands."] = "Открыть доску сделок. /gc покажет команды.",
  ["POSTING…"] = "ВЫСТАВЛЯЕМ…",
  ["PRICE"] = "ЦЕНА",
  ["PRICE ROSE %.1fx"] = "ЦЕНА ВЫРОСЛА В %.1fx",
  ["PRICED TOO LOW %d"] = "СЛИШКОМ ДЁШЕВО %d",
  ["PRICING…"] = "ЦЕНЫ…",
  ["PROFIT"] = "ПРИБЫЛЬ",
  ["PROFIT / UNIT"] = "ПРИБЫЛЬ / ШТ",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "Привяжите или обновите GoldCap Companion, чтобы видеть прибыль с goldcap.gg",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "Вставьте строку своего реалма с goldcap.gg и нажмите Import.",
  ["Per-unit price of this auction"] = "Цена за одну штуку в этом лоте",
  ["Coins"] =
    "Монеты",
  ["Whisper"] =
    "Шепот",
  ["Map ping"] =
    "Сигнал на карте",
  ["Ready check"] =
    "Проверка готовности",
  ["Position scope changed"] = "Область позиции изменилась",
  ["Post"] = "Выставить",
  ["Post above the cheapest"] = "Выставлять выше самого дешёвого",
  ["Post confirmation expired"] = "Подтверждение выставления просрочено",
  ["SELL: post next"] = "SELL: выставить следующий",
  ["SELL: next item"] = "SELL: следующий предмет",
  ["SELL: previous item"] = "SELL: предыдущий предмет",
  ["SELL: skip item"] = "SELL: пропустить предмет",
  ["Posted"] = "Выставлено",
  ["Posting failed"] = "Выставление не удалось",
  ["Posting unavailable"] = "Выставление недоступно",
  ["Posting…"] = "Отправка…",
  ["Press Full Scan to find deals."] = "Нажмите «Скан», чтобы найти сделки.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "Нажмите «Скан», чтобы разово обойти весь аукцион, или «Авто», чтобы сканировать постоянно.",
  ["Previous removal selection cleared"] = "Прошлый выбор для удаления сброшен",
  ["Previous repost selection cleared"] = "Прошлый выбор для перевыставления сброшен",
  ["Price"] = "Цена",
  ["Priced from bundled sample data, not from your realm."] =
    "Цена из вложенного примера данных, а не с вашего реалма.",
  ["Prices up to date"] = "Цены актуальны",
  ["Prices up to date · %d did not answer"] = "Цены актуальны · %d не ответили",
  ["Pricing %d/%d…"] = "Оцениваем %d/%d…",
  ["Pricing paused while you use the Auction House"] = "Оценка на паузе, пока вы пользуетесь аукционом",
  ["Pricing…"] = "Оцениваем…",
  ["Profit"] = "Прибыль",
  ["Profit per unit"] = "Прибыль за штуку",
  ["No profit figure for this sale."] = "Для этой продажи нет данных о прибыли.",
  ["Purchases are turned off in this build."] = "В этой сборке покупки отключены.",
  ["Press Buy again to buy this quantity"] = "Нажмите Купить ещё раз, чтобы купить это количество",
  ["QTY"] = "КОЛ-ВО",
  ["Quantity exceeds missing units"] = "Количество превышает недостающие единицы",
  ["Quantity is capped by how fast this item actually sells."] =
    "Количество ограничено тем, как быстро предмет реально продаётся.",
  ["REFRESH"] = "ОБНОВИТЬ",
  ["Reason"] = "Причина",
  ["Refresh"] = "Обновить",
  ["Refresh waiting for prior result"] = "Обновление ждёт предыдущий результат",
  ["Refreshing listings…"] = "Обновляем лоты…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "Отказать в покупке, если цена упала больше этого значения за последние 24 часа: она может падать и дальше.",
  ["Refused so far: %d"] = "Отклонено на данный момент: %d",
  ["Removal confirmation expired"] = "Подтверждение удаления просрочено",
  ["Remove"] = "Удалить",
  ["Remove this cost"] = "Удалить эту себестоимость",
  ["Remove?"] = "Удалить?",
  ["Removed"] = "Удалено",
  ["Removed %d entries"] = "Удалено записей: %d",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "Удаляет все введённые вручную покупки в этой группе. Нажмите ещё раз для подтверждения",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "Удаляет эту введённую вручную покупку. Нажмите ещё раз для подтверждения",
  ["Repost confirmation expired"] = "Подтверждение перевыставления просрочено",
  ["SAFE +%s"] = "БЕЗОПАСНО +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "БЕЗОПАСНО = живая проверка одобрила эту покупку с показанной прибылью",
  ["SCAN"] = "СКАН",
  ["SCANNING…"] = "СКАНИРУЕМ…",
  ["Sales are costed from your oldest units first"] =
    "Продажи списываются сначала со старейших единиц",
  ["Search"] = "Поиск",
  ["Sales evidence"] = "Данные продаж",
  ["Sell it on the AH"] = "Продайте на аукционе",
  ["Sell it on the AH (deposit not counted)"] = "Продайте на аукционе (залог не учтён)",
  ["Sell it to a vendor"] = "Продайте торговцу",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "Продайте сейчас: цена не ниже недавних продаж",
  ["The price is %d%% below recent sales"] = "Цена на %d%% ниже недавних продаж",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "Улучшение: %s, сейчас надето: %s",
  ["Upgrade: %s, nothing worn there"] = "Улучшение: %s, в этом слоте ничего не надето",
  ["%s DPS"] = "%s урона в секунду",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "Скорость с %s до %s",
  ["You can wear it in %d levels"] = "Можно будет надеть через %d ур.",
  ["You can wear it next level"] = "Можно будет надеть на следующем уровне",
  ["Not an upgrade for your %s: nothing here you use"] = "Не улучшение для вашего класса (%s): здесь нет ничего, что вы используете",
  ["Sell-through"] = "Выкупаемость",
  ["Sellers"] = "Продавцов",
  ["Sells too rarely: you would be holding it for a long time."] =
    "Продаётся слишком редко: будете держать его долго.",
  ["Set cost"] = "Затраты",
  ["Settings"] = "Настройки",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "Пропустить покупку, если прибыль после комиссии аукциона меньше этой суммы.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "Пропустить покупку, если прибыль меньше этой доли от уплаченной суммы.",
  ["Snapshot value"] = "Значение из снимка",
  ["Sold per day"] = "Продаж в день",
  ["Sold in the last 24h"] = "Продаж за 24ч",
  ["Sold/day"] = "Продаж в день",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "Сортируйте по нему, чтобы решить, что проверить первым, а не что покупать.",
  ["Source"] = "Источник",
  ["Source age"] = "Возраст источника",
  ["Game language"] = "Язык игры",
  ["Status"] = "Статус",
  ["DEALS: next step"] = "DEALS: следующий шаг",
  ["DEALS: next deal"] = "DEALS: следующая сделка",
  ["DEALS: previous deal"] = "DEALS: предыдущая сделка",
  ["DEALS: hide deal"] = "DEALS: скрыть сделку",
  ["Buy with the mouse wheel"] = "Покупка колесом мыши",
  ["To post"] = "Выставить",
  ["My lots"] = "Мои лоты",
  ["WHEEL"] = "КОЛЕСО",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Горит: каждый поворот колеса мыши в любом месте этой вкладки покупает сделку в золотой рамке, когда её молния видна уже полсекунды. Не горит: колесо прокручивает список. При каждом открытии аукциона кнопка снова выключена.",
  ["The wheel buys. Press the button to scroll again"] = "Колесо покупает. Нажмите кнопку, чтобы листать список",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "Если включено, КУПИТЬ в списке DEALS покупает сразу, пока на кнопке значок молнии (он появляется через мгновение после того, как курсор встал на строку). Если нажать раньше, на кнопке стоит «...», пока молния не появится: нажмите ещё раз, чтобы купить. Окно покупки открывается, только если что-то изменилось. Если выключено, КУПИТЬ всегда открывает окно покупки.",
  ["Buying"] = "Покупаю",
  ["Post with the mouse wheel"] = "Выставление колесом мыши",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Горит: каждый поворот колеса мыши в любом месте этой вкладки выставляет предмет в золотой рамке, когда он стоит там уже полсекунды. Задержите курсор на другом предмете, и колесо выставит его. Предмет, на котором вы потеряете золото, или тот, который игра просит подтвердить, пропускается. Не горит: колесо прокручивает список. При каждом открытии аукциона кнопка снова выключена.",
  ["The wheel posts. Press the button to scroll again"] = "Колесо выставляет. Нажмите кнопку, чтобы листать список",
  ["Passed over %s: %s"] = "Пропущено, %s: %s",
  ["the game asks you to confirm it"] = "игра просит подтвердить",
  ["Stress exit unit"] = "Цена стресс-выхода",
  ["Stress profit"] = "Стресс-прибыль",
  ["THE BOOK"] = "СТАКАН ЗАЯВОК",
  ["TREND"] = "ТРЕНД",
  ["Tell GoldCap what you actually paid for these units."] =
    "Укажите, сколько вы на самом деле заплатили за эти единицы.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "Аукцион не назвал залог, поэтому стоимость неизвестна.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Companion синхронизируется, но аддон не смог прочитать то, что он записал:",
  ["The auction house did not answer. Try again"] = "Аукцион не ответил. Попробуйте ещё раз",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "Доска оценила лот по импортированному снимку. Живой стакан этого не подтверждает.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "Кнопка становится нажимаемой не сразу, поэтому случайный двойной клик её не сработает.",
  ["The cancel did not go through: the lot is still listed"] = "Отмена не прошла: лот всё ещё выставлен",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "Самый дешёвый лот уже недостаточно ниже эталонной цены.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "Такой же предмет уже выставлен дешевле. Если продавать ещё дешевле, прибыль слишком мала для такого риска.",
  ["Waiting for a fresh look at this piece's market."] =
    "Ждём свежего взгляда на рынок этой вещи.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "Самая дешёвая цена, которую сейчас просит КТО-ТО ДРУГОЙ, по живому запросу к аукциону. Ваши собственные лоты исключены, поэтому число никогда не гонится само за собой вниз.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "Данные по этому предмету битые, и GoldCap отказывается гадать.",
  ["The liquidity data is not reliable enough to act on."] =
    "Данные о ликвидности недостаточно надёжны, чтобы на них действовать.",
  ["The market value is an estimate, not a measurement."] =
    "Рыночная стоимость является оценкой, а не измерением.",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "Больше этого количества одна покупка не возьмёт. Скорость продаж товара может сделать его меньше.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "Данным о ценах больше трёх часов. Синхронизируйте Companion и сделайте /reload. Аддон читает свои данные только при загрузке интерфейса.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "Цена проверена. Скорость продажи нигде не измеряется, так что судить вам.",
  ["The price is falling; buying into it is how you get stuck."] =
    "Цена падает: купив сейчас, вы рискуете застрять с товаром.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "Цена взята из последней котировки, ей не больше двух минут. Если она изменится до подтверждения, выставление отменяется, а не уходит по старой цене.",
  ["The price moved: part of this quote may be above your price"] =
    "Цена сдвинулась: часть этого предложения может быть выше вашей цены",
  ["The price moved and the trade is no longer safe."] =
    "Цена сдвинулась, и сделка больше не безопасна.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "Прибыль не дотягивает до вашего минимума после 5% комиссии и залога.",
  ["What this buy would make is under your minimum profit."] =
    "Прибыль от этой покупки меньше вашего минимума.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "Отменить нельзя. Первый клик просит второй для подтверждения.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "Это предмет реалма, а GoldCap проверяет только цены товаров.",
  ["Too few sellers to read a real price."] =
    "Слишком мало продавцов, чтобы прочитать настоящую цену.",
  ["Too little of what is listed actually sells."] =
    "Из выставленного реально продаётся слишком мало.",
  ["Too little price history to trust the value."] =
    "Слишком мало истории цен, чтобы верить этой стоимости.",
  ["Total cost to buy this auction"] = "Полная стоимость покупки этого лота",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "Введите цену в золоте или очистите поле, чтобы взять цену GoldCap",
  ["UNDERCUT"] = "НИЖЕ",
  ["UNDERCUT %d"] = "ПЕРЕБИТЫ %d",
  ["UNIT"] = "ЗА ШТ",
  ["Unit price"] = "Цена за штуку",
  ["Unknown"] = "Неизвестно",
  ["Unknown item"] = "Неизвестный предмет",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "«Неизвестно» значит, что себестоимость заполнена не вся. Допишите её через «Указать цену».",
  ["VERDICT"] = "ВЕРДИКТ",
  ["Verdict"] = "Вердикт",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "ЖДЁМ АУКЦИОН %d",
  ["WATCH"] = "СЛЕДИТЬ",
  ["WATCH (computed SAFE)"] = "WATCH (расчёт БЕЗОПАСНО)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "СЛЕДИТЬ = живая проверка отказала. Наведите на строку, чтобы увидеть причину",
  ["WHAT TO DO"] = "ЧТО ДЕЛАТЬ",
  ["WHAT YOU PAID"] = "СКОЛЬКО ВЫ ЗАПЛАТИЛИ",
  ["Waiting for Auction House…"] = "Ждём аукцион…",
  ["Waiting for a live price"] = "Ждём живую цену",
  ["Waiting for the Auction House…"] = "Ждём аукцион…",
  ["Waiting for the purchase to finish…"] = "Ждём завершения покупки…",
  ["Watching closely: %d item%s"] = "Пристально следим: %d предмет%s",
  ["Watching: pinned, but not a deal right now"] =
    "Следим: закреплено, но сейчас это не сделка",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "Сколько на самом деле стоила одна штука, в среднем по ещё не проданным покупкам.",
  ["What to do"] = "Что делать",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "Сколько остаётся с одной штуки при продаже по рынку: цена продажи минус 5% комиссии аукциона минус ваша себестоимость.",
  ["Won't buy"] = "Не куплю",
  ["Worst case back"] = "Вернётся в худшем случае",
  ["YOUR LOTS"] = "ВАШИ ЛОТЫ",
  ["YOUR PRICE"] = "ВАША ЦЕНА",
  ["You can pay for it now."] = "Вы уже можете оплатить.",
  ["You get"] = "Получите",
  ["You paid"] = "Вы заплатили",
  ["You pay"] = "Вы платите",
  ["You would get"] = "Вы получите",
  ["You would pay"] = "Вы заплатите",
  ["Your call"] = "Решать вам",
  ["Your cap"] = "Ваш потолок",
  ["Your gold has not grown lately, so there is no pace to estimate."] =
    "Ваше золото в последнее время не растёт, поэтому темп оценить нельзя.",
  ["Your minimum"] = "Твой минимум",
  ["Your price"] = "Ваша цена",
  ["a purchase landed that GoldCap could not attribute"] = "прошла покупка, которую GoldCap не смог отнести к строке",
  ["a purchase landed that GoldCap could not price"] = "прошла покупка, цену которой GoldCap не знает",
  ["a unit, at or under your price of %s"] = "за штуку, по вашей цене %s или ниже",
  ["a vendor sells it"] = "продаёт торговец",
  ["a vendor sells it for %s each"] = "торговец продаёт по %s за шт.",
  ["a vendor sells it for %s each · the auction house asks %s"] = "торговец продаёт по %s за шт. · на аукционе %s",
  ["alert group · %d hits"] = "группа оповещений · находок: %d",
  ["already in your bags and bank"] = "уже есть в сумках и банке",
  ["another purchase is in flight"] = "другая покупка ещё не завершена",
  ["at a vendor"] = "у торговца",
  ["at a vendor · %s each"] = "у торговца · %s за шт.",
  ["bought"] = "куплено",
  ["buy %d of %d"] = "купить %d из %d",
  ["buy %d of %d, have %d in bags and bank"] = "купить %d из %d, в сумках и банке %d",
  ["cheapest seen %s"] = "самое дешёвое: %s",
  ["confirming..."] = "подтверждение...",
  ["craft it for %s each"] = "крафт: %s за шт.",
  ["craft it for %s each · %s here"] = "крафт: %s за шт. · здесь %s",
  ["craft it yourself"] = "скрафтите сами",
  ["craft it · %s each"] = "крафт · %s за шт.",
  ["craft it: %s = %s each"] = "крафт: %s = %s за шт.",
  ["includes %d for crafting %s"] = "из них %d на крафт: %s",
  ["no answer. Check your mail"] = "нет ответа. Проверьте почту",
  ["nothing at or under your cap of %s"] = "ничего по вашему потолку %s или дешевле",
  ["nothing on offer"] = "в продаже нет",
  ["over your cap"] = "выше потолка",
  ["purchase failed. Try again"] = "покупка не прошла. Попробуйте снова",
  ["right-click to skip or change the cap"] = "ПКМ: пропустить или изменить потолок",
  ["seen %s ago"] = "видели %s назад",
  ["skipped for now"] = "пока пропущено",
  ["skipped for this session, it stays on the list"] = "пропущено до конца сеанса, в списке остаётся",
  ["still on the list: %d at a vendor · %d to craft"] = "ещё в списке: у торговца %d · скрафтить %d",
  ["sure profit: a vendor pays %s each"] =
    "верная прибыль: торговец платит %s за штуку",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "перепродажа по оценке скана, %s/шт., за вычетом 5%% комиссии и залога; скорость неизвестна",
  ["Checked against the live auction house a moment ago."] =
    "Только что сверено с аукционом в реальном времени.",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "выше самого дешёвого, в дешёвой четверти · впереди %s шт.",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "выше самого дешёвого, в пределах дневного размаха · впереди %s шт.",
  ["age %ss"] = "%sс назад",
  ["another purchase took over: nothing was confirmed"] =
    "другая покупка заняла её место, ничего не подтверждено",
  ["any figure here would be invented out of the very number being refused"] =
    "любая цифра здесь была бы выдумана из того самого числа, которому не доверяют",
  ["at or under your price. Click Buy to purchase"] =
    "по вашей цене или дешевле. Нажмите «Купить»",
  ["auto off"] = "авто выключено",
  ["auto-synced %dh ago"] = "автосинхронизация %dч назад",
  ["auto-synced data for %s loaded (%s old)"] =
    "автосинхронизированные данные для %s загружены (возраст %s)",
  ["auto-synced data stale: /goldcap import"] =
    "автосинхронизированные данные устарели: /goldcap import",
  ["auto: paused"] = "авто: пауза",
  ["auto: browsing gear"] = "авто: идёт обход снаряжения",
  ["below the %s breakeven"] = "ниже точки безубыточности %s",
  ["below cost"] = "ниже закупа",
  ["below the %s you paid"] = "ниже %s, которые вы заплатили",
  ["big buy"] = "крупная покупка",
  ["bought %d"] = "куплено %d",
  ["bought %d x %s"] = "куплено %d x %s",
  ["bought %d after AH close"] = "куплено %d после закрытия аукциона",
  ["buying commodity..."] = "покупаем товар...",
  ["cheapest not yours %s"] = "дешевле всех не ваш %s",
  ["checking live price..."] = "проверяем живую цену...",
  ["checking live safety..."] = "проверяем безопасность вживую...",
  ["clears in ~%dd"] = "разойдётся за ~%d дн.",
  ["clears in ~%dh"] = "разойдётся за ~%d ч",
  ["commodity purchase failed"] = "покупка товара не удалась",
  ["confirmed commodity purchase failed after AH close"] =
    "подтверждённая покупка товара не удалась после закрытия аукциона",
  ["confirming purchase..."] = "подтверждаем покупку...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "себестоимость неполная. Задайте её, чтобы получить совет по перевыставлению",
  ["crafted %s"] = "скрафчено %s",
  ["due, will be asked next pass"] = "очередь: спросим следующим проходом",
  ["fair"] = "приемлемые",
  ["far below market"] = "сильно ниже рынка",
  ["finish the pending buy first"] = "сначала завершите текущую покупку",
  ["first in line"] = "первый в очереди",
  ["tied with %s"] = "наравне с %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "Стоит %s. При вашем лимите %d%% на одну покупку на этом персонаже нужно %s.",
  ["fresh"] = "свежая",
  ["full scan already in progress"] = "полное сканирование уже идёт",
  ["full scan interrupted. Confirm your purchase"] =
    "полное сканирование прервано. Подтвердите покупку",
  ["full scan stalled. Press Full Scan to retry"] =
    "полное сканирование застряло. Нажмите «Скан» ещё раз",
  ["full scan stalled, retrying shortly"] = "полное сканирование застряло, скоро повторим",
  ["full scan stopped. Press %s to run it again"] =
    "полное сканирование остановлено. Нажмите %s, чтобы запустить его снова",
  ["gone / price changed"] = "исчезло / цена изменилась",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "В WoW: Forever цены goldcap.gg приходят через GoldCap Companion, а не вставленной строкой.",
  ["strong"] = "надёжные",
  ["hold"] = "держать",
  ["identity unresolved (variant item, not priced by design)"] =
    "не удалось определить (вариативный предмет, цена не считается намеренно)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "если купить все %d и продать обратно по цене, которая стоит там сейчас",
  ["ilvl %d"] = "ур. %d",
  ["import %dh old"] = "импорту %dч",
  ["import stale: /goldcap import or /goldcap companion"] =
    "импорт устарел: /goldcap import или /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "импортировано %d предметов для %s (%s). Цены теперь живые.",
  ["in the mail"] = "в почте",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "столько этот рынок переваривает. Сверх того вы покупаете товар, который зависнет",
  ["item %d"] = "предмет %d",
  ["%s: %s"] = "%s: %s",
  ["item level %d+"] = "ур. предмета %d+",
  ["item variant unresolved"] = "вариант предмета не определён",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "за 24 ч: %d продаж, %s валовая, %s комиссия аукциона, %d покупок, %s потрачено",
  ["last live price %s ago"] = "последняя живая цена, %s назад",
  ["leave these alone"] = "эти не трогать",
  ["level %d"] = "уровень %d",
  ["listing gone: already bought out or price changed"] =
    "лот исчез: уже выкуплен или цена изменилась",
  ["listing gone: bought out or repriced"] = "лот пропал: выкуплен или переставлен по цене",
  ["live safety confirmed. Click Buy to purchase"] =
    "безопасность подтверждена вживую. Нажмите «Купить»",
  ["live verification required"] = "требуется живая проверка",
  ["the cheapest is %s, your cap is %s"] = "самое дешёвое: %s, ваш потолок: %s",
  ["the run changed. Start again"] = "список изменился. Начните заново",
  ["took too long. Try again"] = "слишком долго. Попробуйте снова",
  ["vs %s at the auction house · right-click to split"] = "против %s на аукционе · ПКМ: разложить на реагенты",
  ["weak"] = "слабые",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "ручной импорт. Companion обновляет это сам: /goldcap companion",
  ["market %s"] = "рынок %s",
  ["needs %s"] = "нужно %s",
  ["needs a fresh price. Press REFRESH"] =
    "нужна свежая цена. Нажмите ОБНОВИТЬ",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "сервер не подтвердил. Покупка всё равно могла пройти, проверьте почту. Закрытие этого окна её не отменит.",
  ["no cost"] = "нет закупа",
  ["no cost for %d"] = "нет себестоимости у %d",
  ["no live price yet"] = "живой цены пока нет",
  ["no live price"] = "нет живой цены",
  ["no live quote yet, pricing…"] = "живой котировки пока нет, оцениваем цену…",
  ["no market figure for caged pets"] = "нет рыночных данных для питомцев в клетке",
  ["no market figure for this item level"] = "нет рыночных данных для этого уровня предмета",
  ["Makes %s"] = "Создаёт %s",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "цен пока нет: /goldcap companion или /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] =
    "подтверждение покупки не получено. Нажмите «Отмена» и повторите",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "продаж ещё не записано. Откройте почту с включённым GoldCap, и они будут прочитаны из счетов",
  ["no stock in bags or listed, nothing to price for"] =
    "нет запаса в сумках и на аукционе, нечего оценивать",
  ["none"] = "нет",
  ["not enough gold: total %s, you have %s"] = "не хватает золота: всего %s, у вас %s",
  ["not enough gold for this quote. Cancel"] = "не хватает золота по этой цене. Нажмите «Отмена»",
  ["not enough gold on this character: you need %s"] = "не хватает золота на этом персонаже: нужно %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "для такого количества единиц уже не хватает, перепроверяем, что осталось...",
  ["not ready to cancel"] = "не готово к отмене",
  ["not ready to post"] = "не готово к выставлению",
  ["nothing listed"] = "ничего не выставлено",
  ["nothing listed: posts at your price"] = "ничего не выставлено: выставит по вашей цене",
  ["of %d"] = "из %d",
  ["off"] = "выкл",
  ["oldest units sell first"] = "сначала продаются старые",
  ["on"] = "вкл",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "откройте аукцион один раз, чтобы GoldCap узнал, как они продаются",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "или вставьте строку с goldcap.gg через /goldcap import.",
  ["paid sale unresolved"] = "оплаченная продажа не сопоставлена",
  ["placing bid..."] = "делаем ставку...",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "предыдущая покупка товара завершена. %s, чтобы перепроверить цену",
  ["price changed after you closed the buy window: nothing was bought"] =
    "цена изменилась после закрытия окна покупки: ничего не куплено",
  ["price confirmed. Click Buy to purchase"] = "цена подтверждена. Нажмите «Купить»",
  ["price rose %.1fx, still safe. Confirm"] =
    "цена выросла в %.1fx, всё ещё безопасно. Подтвердите",
  ["price stands %d of %d"] = "ваша цена: %d из %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "загружены цены %s (%s), а играете вы в %s, поэтому все скидки и прибыль считаются по чужому рынку",
  ["purchase canceled"] = "покупка отменена",
  ["purchase complete"] = "покупка совершена",
  ["purchase identity unresolved"] = "покупка не опознана",
  ["purchase pending exact cost"] = "покупка ждёт точной себестоимости",
  ["purchase total unavailable. Check your mail"] =
    "общая сумма покупки недоступна. Проверьте почту",
  ["quote %s. Click Confirm to buy"] = "котировка %s. Нажмите «Подтвердить», чтобы купить",
  ["quote %ss ago"] = "котировка %sс назад",
  ["quote expired. Refresh to re-check the price"] =
    "котировка просрочена. Нажмите «Обновить», чтобы перепроверить цену",
  ["quote expires in %d s. Click Confirm to buy"] =
    "котировка истекает через %d с. Нажмите «Подтвердить», чтобы купить",
  ["re-checking what remains at a safe price..."] =
    "перепроверяем, что осталось по безопасной цене...",
  ["recent sales (newest first):"] = "последние продажи (свежие сверху):",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "регион %s · встроено: %d предметов (%s), импортировано: %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "регион исправлен в %d записях; %d продаж сопоставлено со своим запасом",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "предмет указан в %d продажах, записанных без него; %d сопоставлено со своим запасом",
  ["relisting now would lock in a loss or a stall. Hold"] =
    "перевыставление сейчас зафиксирует убыток или застой. Придержите",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "удалено %d дублирующих записей покупки, оставленных ошибкой сканирования почты",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "%d шт. больше не считаются запасом: их нет ни у одного из ваших персонажей",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "удалено %d дублирующих записей продажи, оставленных ошибкой сканирования почты",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "убраны покупки, которые ошибка сканирования почты записала не на тот предмет",
  ["sale name ambiguous"] = "имя в продаже неоднозначно",
  ["sale proceeds pending"] = "выручка ожидается",
  ["scanning auction house..."] = "сканируем аукцион...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "продаётся %s/день",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "сессия: %d перехватов, потрачено %s, ~%s ориент. прибыли",
  ["sniped (listing changed on rescan)"] = "перехвачено (лот изменился при пересканировании)",
  ["sniped for "] = "снайпнуто за ",
  ["stack not identified"] = "стак не опознан",
  ["starting full scan..."] = "начинаем полное сканирование...",
  ["stopped watching %s"] = "перестали следить за %s",
  ["the Companion wrote prices this addon could not read:"] =
    "Companion записал цены, которые аддон не смог прочитать:",
  ["the auction house has not sent details for these yet"] =
    "аукцион ещё не прислал сведения об этих предметах",
  ["the import failed (%s)"] = "импорт не удался (%s)",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "чтобы распродать %d шт. при %s продажах в день, и всё это время %s заморожено",
  ["unavailable"] = "недоступна",
  ["under GoldCap's own floor of %s"] = "ниже собственного порога GoldCap: %s",
  ["unknown evidence"] = "неизвестное подтверждение",
  ["waiting for previous commodity purchase to settle"] =
    "ждём завершения предыдущей покупки товара",
  ["waiting for previous search result to settle"] = "ждём завершения предыдущего поиска",
  ["waiting..."] = "ожидание...",
  ["wall"] = "стена",
  ["wall %s at %s: match its price to sell first"] =
    "стена %s шт. по %s: поставьте ту же цену, чтобы продать раньше",
  ["wall %s at %s behind you"] = "стена %s шт. по %s позади вас",
  ["watching %s closely, re-checked every few seconds"] =
    "пристально следим за %s, перепроверка каждые несколько секунд",
  ["worst case, selling all %d back into the price standing there now"] =
    "в худшем случае, если продать все %d по цене, которая стоит там сейчас",
  ["worth cancelling"] = "стоит отменить",
  ["would sell at a loss"] = "продалось бы в убыток",
  ["you have enough gold for this now. Check again"] = "теперь золота хватает. Нажмите «Проверка» ещё раз",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "вы ещё не импортировали цены реалма. Установите GoldCap Companion (/goldcap companion) или вставьте строку с goldcap.gg (/goldcap import).",
  ["you take %d"] = "берёте %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "в вашем клиенте игры нет шрифта для этого языка, текст будет отображаться пустыми квадратами",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "вашему импорту %d часов, цены могут быть неверными. Вставьте свежую строку с goldcap.gg (/goldcap import).",
  ["your price is above every level shown"] = "твоя цена выше всех уровней",
  ["your scan, %s ago"] = "твоё сканирование, %s назад",
  ["yours"] = "ваша",
  ["yours ×%s"] = "ваши ×%s",
  ["~%dd to reach you"] = "~%d дн. до вас",
  ["~%dh to reach you"] = "~%d ч до вас",
  ["×%d in bags"] = "×%d в сумках",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "×%d в ваших сумках · по кнопке «Выставить» уйдёт %d из них, самый большой стек",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "×%d в ваших сумках · нет стека, который GoldCap может точно определить",
  ["×%d in your bags, ready to list"] = "×%d в ваших сумках, готовы к выставлению",
  ["×%d listed"] = "×%d выставлено",
  ["×%d listed at %s each"] = "×%d выставлено по %s за штуку",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · куплено %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · изготовлено %s · %s",
  ["- = nothing is checking this row right now"] = "- = сейчас эту строку никто не проверяет",
  ["… = a live check is queued for this row"] =
    "… = для этой строки живая проверка уже в очереди",
  ["no answer %ds ago, resting"] = "нет ответа %dс назад, пауза",
  ["the last attempt is still settling, checking the price again..."] =
    "предыдущая попытка ещё не завершилась, проверяем цену заново...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "Выставлено по цене, заданной вами на goldcap.gg, или дешевле (группа: %s)",
  ["AUTO · PAUSED: BUY WINDOW"] = "АВТО · ПАУЗА: ОКНО ПОКУПКИ",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "Пауза, пока открыто окно покупки. Купите или закройте его, и Авто продолжит.",
  ["AUTO · PAUSED: YOUR SEARCH"] = "АВТО · ПАУЗА: ВАШ ПОИСК",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "Пауза, пока вы печатаете в поиске аукциона. Продолжит через несколько секунд после того, как вы из него выйдете.",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "АВТО · ПАУЗА: ОТКРЫТА ПОЧТА",
  ["AUTO · PAUSED: OTHER TAB"] = "АВТО · ПАУЗА: ДРУГАЯ ВКЛАДКА",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "Пауза, пока открыта другая вкладка аукциона: Продать, Аукционы или вкладка другого аддона, например Selling у Auctionator. Скан заменил бы то, что она показывает. Нажмите Купить или вкладку GoldCap внизу аукциона, и Авто продолжит.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "Скан начнётся, когда уйдёте с вкладки: Купить или GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "Пауза, пока открыт почтовый ящик. Закройте его, и Авто продолжит.",
  ["AUTO · PAUSED: SELL TAB"] = "АВТО · ПАУЗА: ВКЛАДКА ПРОДАЖА",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "Пауза, пока открыта вкладка Продажа: она оценивает ваши сумки через тот же поиск. Вернитесь к сделкам, и Авто продолжит.",
  ["AUTO · PAUSED: BUY TAB"] = "АВТО · ПАУЗА: ВКЛАДКА BUY",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "Пауза, пока открыта вкладка BUY: она узнаёт цены через тот же поиск. Вернитесь к сделкам, и Авто продолжит.",
  ["AUTO · WAITING FOR YOU"] = "АВТО · ЖДЁТ ВАС",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "Ждёт, пока вы выставляете, покупаете или смотрите в окнах самого аукциона. Начнёт, как только вы закончите.",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "АВТО · ЖДЁТ: ВАШ ПОИСК НА АУКЦИОНЕ",
  ["AUTO · WAITING: ANOTHER ADDON"] = "АВТО · ЖДЁТ: ДРУГОЙ АДДОН",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "Ждёт, чтобы скан не заменил результаты вашего поиска в списке покупки аукциона. Нажмите АВТО или СКАН, и он продолжит.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Ждёт, пока другой аддон ищет на аукционе, например скан Auctionator, чтобы не сломать его поиск. Авто продолжит сам через несколько секунд после его окончания.",
  ["Market %s · unverified until a live Check"] = "Рынок %s · не проверено до живой проверки",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "данные всего рынка: товаров %d, с данными о продажах %d, предметов мира %d (возраст %s, %d КБ)",
  ["whole-market data not in use: %s"] = "данные всего рынка не используются: %s",
  ["it is %s old, and the prices you imported are newer"] = "их возраст %s, а импортированные вами цены новее",
  ["it is for another region than the prices loaded"] = "они для другого региона, чем загруженные цены",
  ["its date cannot be right. Check this computer's clock"] =
    "их дата не может быть верной. Проверьте часы этого компьютера",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "они были отложены, когда в этой сессии загрузили другие цены. /reload, чтобы снова их использовать",
  ["On the AH now"] = "На аукционе сейчас",
  ["Cheapest"] = "Дешевле всего",
  ["%s listed · %d min ago"] = "выставлено %s · %d мин назад",
  ["%s listed · just now"] = "выставлено %s · только что",
  ["it could not be read (%s)"] = "их не удалось прочитать (%s)",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "они для региона, которого эта версия GoldCap не знает. Обновите аддон",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "они в формате, который эта версия GoldCap не умеет читать. Обновите аддон",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "они больше, чем может прочитать эта версия GoldCap. Обновите аддон",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "Companion записал их пустыми. Дайте ему синхронизироваться и сделайте /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "Companion записал их без цен. Дайте ему синхронизироваться и сделайте /reload",
  ["Scanning the auction house…"] = "Сканируем аукцион…",
  ["do not close the auction house"] = "не закрывайте аукцион",
  ["%s lots scanned and saved"] = "%s лотов отсканировано и сохранено",
  ["%s items scanned and saved"] = "%s предметов отсканировано и сохранено",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "Полное сканирование ещё восстанавливается (осталось %d мин). Пока сканируем через обзор",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "Аукцион не ответил на полное сканирование. Вместо него сканируем через обзор",
  ["reading the auction house: %s of %s lots"] = "читаем аукцион: %s из %s лотов",
  ["receiving the auction house list: %s lots so far"] = "получаем список аукциона: пока %s лотов",
  ["The scan found nothing to save"] = "Сканирование не нашло, что сохранить",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "Сканирует весь аукцион в поисках цен: полный список не чаще раза в 15 минут, а между ними через обзор. GoldCap также сканирует при открытии аукциона.",
  ["Next full list in %d min."] =
    "Следующий полный список через %d мин.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "Следующий полный список уже можно взять: нажмите СКАН, или АВТО запросит его сам.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "Ваши сумки: %s у торговца, %s на аукционе после комиссии",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "Кнопка ВЫСТАВИТЬ на вкладке Продажа перечисляет всё, что стоит дороже, чем платит торговец, по одному клику за раз.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "Ваши сумки: %s у торговца. Отсканируйте аукцион, чтобы узнать, сколько бы за них дали там.",
  ["a vendor pays more: sell it there"] =
    "торговец платит больше: продайте ему",
  ["vendor pays more"] =
    "торговец платит больше",
  ["Below vendor"] =
    "Ниже НПС",
  ["Under market"] =
    "Ниже рынка",
  ["stress exit, %s each"] = "срочная продажа, %s за шт.",
  ["sold at the AH value, %s"] = "по цене аукциона, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "По цене аукциона %s эти %d принесут %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "Если продавать сразу, на медяк дешевле следующего лота, по %s: %s.",
  ["STRESS EXIT"] = "СРОЧНАЯ ПРОДАЖА",
  ["This visit"] = "За этот визит",
  ["Bought: %d, spent: %s"] = "Куплено: %d, потрачено: %s",
  ["What they should make once sold: %s"] = "Сколько должны принести после продажи: %s",
  ["1 buy"] = "1 покупка",
  ["%d buys"] = "покупок: %d",
  ["profit once all of it sells"] = "прибыль, когда всё продастся",
  ["deals sniped"] = "куплено",
  ["spent"] = "потрачено",
  ["return"] = "доходность",
  ["Best finds"] = "Лучшие находки",
  ["bought for %s"] = "куплено за %s",
  ["Click for your best finds."] = "Нажмите, чтобы увидеть лучшие находки.",
  ["Not looking for deals"] = "Не ищет сделки",
  ["Press AUTO to start"] = "Нажмите АВТО, чтобы начать",
  ["Waiting for you to buy, %s s"] = "Ждёт вашей покупки, %s с",
  ["Waiting for you, %s s"] = "Ждёт вас, %s с",
  ["Waiting, %s s"] = "Ждёт, %s с",
  ["Scanning the auction house"] = "Сканирует аукцион",
  ["Looking for new listings"] = "Ищет новые лоты",
  ["Looking through pets"] = "Смотрит питомцев",
  ["Looking through armor"] = "Смотрит броню",
  ["Looking through weapons"] = "Смотрит оружие",
  ["Next check in %s s"] = "Следующая проверка через %s с",
  ["Checking %s items"] = "Проверяет предметы: %s",
  ["Looking through the auction house"] = "Просматривает аукцион",
  ["Looking for deals"] = "Ищет сделки",
  ["No deals"] = "Сделок нет",
  ["1 deal"] = "1 сделка",
  ["%s in the last 5 min"] = "%s за последние 5 мин",
  ["%s in 5 min"] = "%s за 5 мин",
  ["AUTO in the last 5 minutes"] = "АВТО за последние 5 минут",
  ["Looked cheap"] = "Выглядело дёшево",
  ["Checked at the auctioneer"] = "Проверено у аукциониста",
  ["Worth buying"] = "Стоит купить",
  ["A full scan is running."] = "Идёт полный скан.",
  ["The next full scan is in %s min."] = "Следующий полный скан через %s мин.",
  ["A full scan can start now."] = "Полный скан можно начать сейчас.",
  ["Searching"] = "Ищет",
  ["Scanning"] = "Сканирует",
  ["ALL ON GOLDCAP.GG"] = "ВСЁ НА GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "покупать до %s, торговец платит %s",
  ["buy at %s or less, AH value %s"] = "покупать до %s, цена на аукционе %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "Купить за %s или меньше: торговец платит %s за штуку. Эта покупка приносит %s.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "Купить за %s или меньше: оценка на аукционе (цена, которую просит самая дешёвая десятая часть выставленных единиц) составляет %s. Скорость перепродажи неизвестна, поэтому это рискованнее сделки с торговцем. Эта покупка приносит примерно %s после комиссии 5%% и залога.",
  ["under the vendor price. Click Buy to purchase"] =
    "ниже цены торговца. Нажмите «Купить»",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "намного ниже рынка, скорость перепродажи неизвестна. Нажмите «Купить»",
  ["No deals in your last scan."] =
    "Нет сделок в последнем скане.",
  ["Full scan of the auction house…"] = "Полное сканирование аукциона…",
  ["Deals appear as soon as the scan finds them."] =
    "Сделки появятся, как только скан найдёт их.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap ищет предметы, выставленные дешевле, чем они стоят. СКАН сканирует снова.",
  ["No scan of this auction house yet."] =
    "Этот аукцион ещё не сканировался.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "GoldCap сканирует, когда вы открываете аукцион; СКАН на этой доске сканирует снова.",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "В WoW: Forever цены GoldCap берутся из ваших собственных сканирований аукциона.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "Откройте аукцион, и GoldCap отсканирует его за вас; СКАН на вкладке Сделки сканирует снова.",
  ["%ds"] = "%d с",
  ["%dm"] = "%d мин",
  ["%dh"] = "%d ч",
  ["%dd"] = "%d дн.",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 сканер, %s назад",
  ["%d scanners, %s ago"] = "сканеров: %d, %s назад",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "перепродажа по оценке на аукционе из сканов игроков, %s/шт., за вычетом 5%% комиссии и залога; скорость неизвестна",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "перепродажа по цене недавних продаж, %s/шт., за вычетом 5%% комиссии и залога; продаётся около %s в день",
  ["Shared with goldcap.gg on your next /reload"] = "Уйдёт на goldcap.gg при следующем /reload",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "Ваши сканирования остаются на этом компьютере. GoldCap Companion передаёт их на goldcap.gg и приносит цены всех игроков.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "GoldCap Companion передаёт ваши сканирования на goldcap.gg после каждого /reload и приносит цены всех игроков.",
  ["You opened %s: its first %s prices are yours."] =
    "Вы открыли %s. Первые цены здесь ваши: %s.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "Ваше сканирование обновило цен: %s на %s. Из них ни у кого больше не было за последние 24 часа: %s.",
  ["Your scan updated %s prices on %s."] =
    "Ваше сканирование обновило цен: %s на %s.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d из %d с закупкой",
  ["%d sales, after the cut"] = "продаж: %d, после комиссии",
  ["1 sale, after the cut"] = "1 продажа, после комиссии",
  ["set cost"] = "указать закупку",
  ["RECEIPT"] = "ЧЕК",
  ["AGAINST TODAY'S MARKET"] = "ПРОТИВ СЕГОДНЯШНЕГО РЫНКА",
  ["FINISH THIS SALE"] = "ЗАВЕРШИТЬ ПРОДАЖУ",
  ["%d sold at %s"] = "%d продано по %s",
  ["Auction house"] = "Аукцион",
  ["Auction house, 5%"] = "Аукцион, 5%",
  ["%d%% above"] = "на %d%% дороже",
  ["%d%% under"] = "на %d%% дешевле",
  ["at the market"] = "по рынку",
  ["you %s"] = "вы %s",
  ["Paid each"] = "Закупка за штуку",
  ["SAVE"] = "СОХРАНИТЬ",
  ["%d MORE IN BAGS · SELL"] = "ЕЩЁ %d В СУМКАХ · SELL",
  ["1 MORE IN BAGS · SELL"] = "ЕЩЁ 1 В СУМКАХ · SELL",
  ["sold today at %s"] = "продано сегодня в %s",
  ["sold %s at %s"] = "продано %s в %s",
  ["sold, the money is in your mail"] = "продано, деньги ждут в почте",
  ["This sale could not be matched to its stock."] = "Эту продажу не удалось связать с запасом.",
  ["%d DAYS"] = "%d ДНЕЙ",
  ["TODAY"] = "СЕГОДНЯ",
  ["YESTERDAY"] = "ВЧЕРА",
  ["SUN"] = "ВС",
  ["MON"] = "ПН",
  ["TUE"] = "ВТ",
  ["WED"] = "СР",
  ["THU"] = "ЧТ",
  ["FRI"] = "ПТ",
  ["SAT"] = "СБ",
  ["YOU GOT"] = "ПОЛУЧЕНО",
  ["%d here · all on goldcap.gg"] = "здесь %d · все на goldcap.gg",
  ["cost known for %d of %d"] = "закупка известна: %d из %d",
  ["%s of %s"] = "%s из %s",
  ["%s · gold %s, bags %s"] = "%s · золото %s, сумки %s",
  ["set the riding cost: %s"] = "укажите цену верховой езды: %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d ДН.",
  ["profit · synced %s ago"] = "прибыль · синхр. %s назад",
  ["after the AH cut · synced %s ago"] = "чистыми · синхр. %s назад",
  ["BEST SALE"] = "ЛУЧШАЯ ПРОДАЖА",
  ["%s profit"] = "%s прибыли",
  ["no sale with a known profit yet"] = "пока нет продаж с известной прибылью",
  ["OPEN SELL"] = "ОТКРЫТЬ SELL",
  ["Find an item"] = "Найти предмет",
  ["JUST SOLD"] = "ТОЛЬКО ЧТО ПРОДАНО",
  ["reaches goldcap.gg on /reload or logout"] = "попадёт на goldcap.gg после /reload или выхода",
  ["ON GOLDCAP.GG"] = "НА GOLDCAP.GG",
  ["latest %d of %d · the rest on goldcap.gg"] = "последние %d из %d · остальное на goldcap.gg",
  ["last %d days"] = "за %d дн.",
  ["%d sales · %s"] = "продаж: %d · %s",
  ["1 sale · %s"] = "1 продажа · %s",
  ["You got"] = "Вы получили",
  ["You paid (%s)"] = "Вы заплатили (%s)",
  ["%s each"] = "%s за шт.",
  ["Sniper"] = "снайпер",
  ["BUY list"] = "список BUY",
  ["set by you"] = "указано вами",
  ["the auction house"] = "аукцион",
  ["crafted"] = "крафт",
  ["The profit is worked out once the money arrives."] = "Прибыль посчитается, когда придут деньги.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap не видел этой покупки, поэтому прибыль показать нельзя. Укажите, во что она вам обошлась, во вкладке SELL.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "Ваши продажи появятся здесь, когда вы откроете почтовый ящик с включённым GoldCap.",
  ["List something in SELL first."] = "Сначала выставьте что-нибудь во вкладке SELL.",
  ["No sales match “%s” today."] = "Сегодня нет продаж по запросу «%s».",
  ["No sales match “%s” in these %d days."] = "Нет продаж по запросу «%s» за эти %d дней.",
  ["No sales today."] = "Сегодня продаж нет.",
  ["No sales in these %d days."] = "За эти %d дней продаж нет.",
  -- Strings that had stayed English here: the BUY tab, the Sell decks and chips, the Deals boards, imports and chat lines.
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · нужно %d · есть %d · купить %d · %s",
  [" · watching"] = " · отслеживается",
  ["%d items for %s (%s, %s)"] = "предметов: %d для %s (%s, %s)",
  ["%d lines"] = "строк: %d",
  ["%d lines · %d to buy · %d at the vendor"] = "строк: %d · купить: %d · у торговца: %d",
  ["%d lines · %d to buy · %d to craft · %d at the vendor"] =
    "строк: %d · купить: %d · скрафтить: %d · у торговца: %d",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · %s за шт. · %s",
  ["..."] = "...",
  ["ACTION"] = "ДЕЙСТВИЕ",
  ["Above this 24-hour rise the resale exit price is treated as spike-inflated and priced down."] =
    "Если цена за 24 часа выросла сильнее этого, цена перепродажи считается раздутой скачком и занижается.",
  ["Alerts"] = "Оповещения",
  ["BUY"] = "ВЗЯТЬ",
  ["BUY %d"] = "КУПИТЬ %d",
  ["Buy run"] = "закупка BUY",
  ["COMMODITIES"] = "ТОВАРЫ",
  ["Cap: %d%%"] = "Потолок: %d%%",
  ["Commodities: reagents, consumables, gems and enchants the scan found under their region price. These are the rows a live check can approve for buying."] =
    "Товары: реагенты, расходники, самоцветы и чары, которые скан нашёл дешевле цены по региону. Только такие строки живая проверка может одобрить к покупке.",
  ["From goldcap.gg: manage it there"] = "С goldcap.gg: управляйте там",
  ["Gear, pets and recipes need an import that carries the region's prices for them. Paste a fresh string from goldcap.gg."] =
    "Для снаряжения, питомцев и рецептов нужен импорт с ценами региона. Вставьте свежую строку с goldcap.gg.",
  ["GoldCap could not tell which region you are playing in, so it is showing bundled US prices. /goldcap import or /goldcap companion loads your own realm's"] =
    "GoldCap не смог определить ваш регион и показывает встроенные цены US. /goldcap import или /goldcap companion загрузят цены вашего реалма",
  ["GoldCap keeps checking them while this board is open."] =
    "GoldCap продолжает их проверять, пока открыта эта доска.",
  ["GoldCap realm median (unverified)"] = "Медиана реалма GoldCap (не проверена)",
  ["GoldCap region price"] = "Цена GoldCap по региону",
  ["GoldCap region price (ilvl %d)"] = "Цена GoldCap по региону (ур. %d)",
  ["HAVE"] = "ЕСТЬ",
  ["HIDDEN %d"] = "СКРЫТО %d",
  ["IN THE LOT"] = "В ЛОТЕ",
  ["ITEMS"] = "ПРЕДМЕТЫ",
  ["FLIPS"] = "ПЕРЕПРОДАЖА",
  ["LISTED AS"] = "ВЫСТАВЛЕНО",
  ["NEED"] = "НУЖНО",
  ["NO COST"] = "БЕЗ ЧЕКА",
  ["NOW"] = "СЕЙЧАС",
  ["No gear, pets or recipes under their region price right now."] =
    "Сейчас нет снаряжения, питомцев или рецептов дешевле цены по региону.",
  ["Nothing to watch on this board yet."] = "На этой доске пока нечего отслеживать.",
  ["READY"] = "ГОТОВО",
  ["REAGENT"] = "РЕАГЕНТ",
  ["REFUSED %d"] = "ОТКАЗЫ %d",
  ["Restore %s"] = "Вернуть %s",
  ["The BUY tab never pays more than this share of the usual price for a line; it buys what fits and leaves the rest."] =
    "Вкладка BUY никогда не платит за строку больше этой доли обычной цены: покупает то, что укладывается, а остальное оставляет.",
  ["Total: %s"] = "Итого: %s",
  ["USUAL"] = "ОБЫЧНО",
  ["YOU GET"] = "ПОЛУЧИТЕ",
  ["auction house error"] = "ошибка аукциона",
  ["auto-synced"] = "синхронизировано автоматически",
  ["bought %d for %s"] = "куплено %d за %s",
  ["buying..."] = "покупка...",
  ["cap: alert target"] = "потолок: цель оповещения",
  ["craft"] = "крафт",
  ["deals %s · items %s · filtered %s"] = "сделки %s · предметы %s · отсеяно %s",
  ["done"] = "готово",
  ["everything bought"] = "всё куплено",
  ["from %s"] = "от %s",
  ["deals %s · items %s"] = "сделки %s · предметы %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "сервер обрезал полный скан: сделки только по низшим ценам",
  ["in bags %d · in bank %d"] = "в сумках %d · в банке %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "в сумках %d · в банке %d · в почтовом ящике %d",
  ["in bags and bank · purchases arrive by mail"] = "в сумках и банке · покупки приходят почтой",
  ["manual import"] = "ручной импорт",
  ["no answer from the auction house"] = "аукцион не ответил",
  ["nothing in your bags to price"] = "в сумках нечего оценивать",
  ["on %s"] = "на %s",
  ["paid %s each"] = "закуп по %s",
  ["plan updated on goldcap.gg"] = "план обновлён на goldcap.gg",
  ["price moved to %s"] = "цена стала %s",
  ["removed %d duplicate purchase record left by a mail-scan bug"] =
    "удалена %d дублирующая запись покупки, оставленная ошибкой сканирования почты",
  ["removed %d duplicate sale record left by a mail-scan bug"] =
    "удалена %d дублирующая запись продажи, оставленная ошибкой сканирования почты",
  ["spent %s · left ~%s"] = "потрачено %s · осталось ~%s",
  ["that does not look like a GoldCap import string"] = "это не похоже на строку импорта GoldCap",
  ["that looks like two import strings pasted together. Paste just one"] =
    "похоже, вставлены две строки импорта подряд. Вставьте одну",
  ["that string carried no prices"] = "в этой строке нет цен",
  ["that string does not name a realm"] = "в этой строке не указан реалм",
  ["that string is too long to import"] = "эта строка слишком длинная для импорта",
  ["the Auction House has not answered for this item yet"] = "аукцион ещё не ответил по этому предмету",
  ["the auction house reported an error"] = "аукцион сообщил об ошибке",
  ["there was nothing to import"] = "импортировать нечего",
  ["this build of GoldCap does not know that region. Update the addon"] =
    "эта версия GoldCap не знает такой регион. Обновите аддон",
  ["usually cheapest around %s · %d%%"] = "обычно дешевле всего около %s · %d%%",
  ["vendor"] = "торговец",
  ["vs %s at the auction house · right-click to buy it whole"] = "против %s на аукционе · ПКМ: купить целиком",
  ["window moved back to the middle of the screen at its default size"] =
    "окно возвращено в центр экрана со стандартным размером",
  ["your saved purchase records are damaged. Cost tracking is off, the rest of GoldCap is running"] =
    "сохранённые записи о покупках повреждены: учёт себестоимости выключен, остальное в GoldCap работает",
  ["▲%d%% over the alert target"] = "▲на %d%% выше цели оповещения",
  ["▲%d%% over usual"] = "▲на %d%% выше обычного",
  ["▲%d%% over your cap"] = "▲на %d%% выше вашего потолка",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap: награда в золотой рамке дороже всех на аукционе (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "1 предмет в ваших сумках на аукционе стоит больше (+%s). Оставьте его для аукциона.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "Предметов в ваших сумках, которые на аукционе стоят больше: %d (+%s). Оставьте их для аукциона.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "КУПИТЬ ОДИН · %s",
  ["not enough gold"] = "недостаточно золота",
  ["set a cap first"] = "сначала задайте потолок",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · лотов: %d",
  ["%s · 1 lot"] = "%s · 1 лот",
  ["%s · over your cap"] = "%s · выше потолка",
  ["no cap for this item. Right-click the line to set one"] =
    "у этого предмета нет потолка. Задайте его правым кликом по строке",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "КУПИТЬ %d · %s",
  ["BUY · %s"] = "КУПИТЬ · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "Предмет не найден. Сделайте Shift+клик по нему или введите его ID.",
  ["Item to add"] = "Добавить предмет",
  ["Make a list once, buy it here at or under your price."] =
    "Составьте список один раз и покупайте здесь по своей цене или дешевле.",
  ["Remove from the list"] = "Убрать из списка",
  ["or plan a whole profession on goldcap.gg"] = "или спланируйте всю профессию на goldcap.gg",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "СКРЫТЬ ДЕТАЛИ ▲",
  ["SHOW DETAILS ▼"] = "ПОКАЗАТЬ ДЕТАЛИ ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] = "план обновлён на goldcap.gg · строк +%d -%d",
  ["~ goldcap.gg market value, no live quote yet"] =
    "~ рыночная стоимость goldcap.gg, живой котировки пока нет",
  ["→ needs price"] = "→ нужна цена",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "Игра ещё не загрузила предметов: %d, они не вошли в список. Экспортируйте снова чуть позже.",
  ["%s and %d more"] = "%s и ещё %d",
  ["+ New"] = "+ Новый",
  ["Add to favourites"] = "Добавить в избранное",
  ["Added %d items to %s."] = "Добавлено предметов: %d (список «%s»).",
  ["%s (%d versions)"] = "%s (версий: %d)",
  ["Added %d× %s to %s."] = "Добавлено: %d× %s (список «%s»).",
  ["Added %d× %s to a new list, %s."] = "Добавлено: %d× %s (новый список «%s»).",
  ["Copy as a TSM item list"] = "Скопировать как список предметов TSM",
  ["Copy for Auctionator"] = "Скопировать для Auctionator",
  ["Delete"] = "Удалить",
  ["Delete %s? This cannot be undone."] = "Удалить «%s»? Это нельзя отменить.",
  ["Delete this list…"] = "Удалить список…",
  ["Export"] = "Экспорт",
  ["From goldcap.gg: rename or remove it there"] =
    "С goldcap.gg: переименовывайте и удаляйте там",
  ["GoldCap: Import a list"] = "GoldCap: импорт списка",
  ["Import a list…"] = "Импортировать список…",
  ["One list per subgroup"] = "Список на каждую подгруппу",
  ["Import into this list…"] = "Импортировать в этот список…",
  ["Imported %s with %d items."] = "Список «%s» импортирован, предметов: %d.",
  ["List %d"] = "Список %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "Списки приходят с goldcap.gg через Companion, а свой можно создать здесь кнопкой «+ Новый».",
  ["Lists: click to switch, make, import or export one"] =
    "Списки: нажмите, чтобы сменить, создать, импортировать или экспортировать список",
  ["Move down"] = "Переместить ниже",
  ["Move up"] = "Переместить выше",
  ["Name this list"] = "Название списка",
  ["New list"] = "Новый список",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "Вставьте список с goldcap.gg, из TSM или Auctionator и нажмите «Импорт».",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "Вставьте список с goldcap.gg, из TSM или Auctionator и нажмите «Импорт». Предметы добавятся в «%s».",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Нажмите Ctrl+C, чтобы скопировать, затем импортируйте на вкладке «Покупка» в Auctionator.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] =
    "Нажмите Ctrl+C, чтобы скопировать, затем импортируйте в группу TSM.",
  ["Remove from favourites"] = "Убрать из избранного",
  ["Rename…"] = "Переименовать…",
  ["Save"] = "Сохранить",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "Игра не смогла определить, что это за предметы: %s. Добавьте их Shift+кликом в поле предмета.",
  ["There are no items in this list."] = "В этом списке нет предметов.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "Это сжатый экспорт группы TSM, который распаковать может только TSM. Вставьте его на goldcap.gg/list, нажмите там «Скопировать как группу TSM» и вставьте результат сюда.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "GoldCap не может прочитать такой список. Вставьте список с goldcap.gg, из TSM или Auctionator.",
  ["in game"] = "в игре",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "Реагенты из списка, которые продаёт торговец. Нажмите Ctrl+C, чтобы скопировать список.",
  ["Vendor list"] = "Список для торговца",
  ["run imported: %s (%d lines)"] = "список импортирован: %s (строк: %d)",
  ["the run string is not valid"] = "строка списка повреждена",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "следующая покупка: %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "Добавить",
  ["Added %d items to a new list, %s."] = "Добавлено предметов: %d (новый список «%s»).",
  ["Clear"] = "Очистить",
  ["Could not read: %s."] = "Не удалось прочитать: %s.",
  ["Items to add: %d (%s)"] = "К добавлению: %d (%s)",
  ["Recent:"] = "Недавние:",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Сделайте Shift+клик по предметам, введите название или ID предмета с x и количеством: 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "В НАЛИЧИИ",
  ["Back to %s"] = "К списку «%s»",
  ["Click to buy it here. Right-click to add it to a list."] =
    "Щелчок покупает здесь. Правый щелчок добавляет в список.",
  ["Close search"] = "Закрыть поиск",
  ["How many"] = "Сколько",
  ["Loading more results…"] = "Загружаем ещё результаты…",
  ["More results"] = "Ещё результаты",
  ["Nothing on sale for “%s”."] = "По запросу «%s» ничего не продаётся.",
  ["On sale for “%s”: %d"] = "Найдено по запросу «%s»: %d",
  ["Open the auction house to search what's on sale."] =
    "Откройте аукцион, чтобы искать среди того, что продаётся.",
  ["PRICE FROM"] = "ЦЕНА ОТ",
  ["Search again"] = "Искать снова",
  ["Searching the auction house for “%s”…"] = "Ищем «%s» на аукционе…",
  ["The auction house did not answer. Search again."] = "Аукцион не ответил. Повторите поиск.",
  ["Waiting for the auction house…"] = "Ждём аукцион…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "этот рецепт делает из одного материала несколько разных предметов (просеивание, дробление, помол), поэтому себестоимость не считается",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d: покупка не найдена ни у этого персонажа, ни у других твоих персонажей",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d: куплено только %d, у остального нет цены",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d: получено просеиванием, дроблением или помолом, не куплено",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d: куплено в разных вариантах, поэтому неясно, какой использован",
  ["%s: %d at the vendor price, %s each"] =
    "%s: %d по цене торговца, %s за штуку",
  ["%s: priced from another character's purchases"] =
    "%s: цена взята из покупок другого персонажа",
  ["%s: %d at the market price, %s each"] =
    "%s: %d по рыночной цене, по %s за штуку",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "Часть этой стоимости является оценкой: реагенты, которые вы не покупали, посчитаны по их текущей цене на аукционе",
  ["Vendor"] =
    "Торговец",
  ["SELLING %d"] = "ПРОДАЮ %d",
  ["NOT SELLING %d"] = "НЕ ПРОДАЮ %d",
  ["POST lists these"] = "их выставляет ВЫСТАВИТЬ",
  ["Tick one to have POST list it."] = "Отметьте предмет, и ВЫСТАВИТЬ его выставит.",
  ["Selling"] = "Продаю",
  ["Not selling"] = "Не продаю",
  ["POST lists it, and so does the key for posting the next item."] = "Выставляют ВЫСТАВИТЬ и клавиша для следующего предмета.",
  ["POST passes it by. Click the item to post it from the bar below."] = "ВЫСТАВИТЬ его пропускает. Щёлкните по предмету, чтобы выставить его из панели внизу.",
  ["Marked for you: you bought it on DEALS."] = "Отмечено само: вы купили это на вкладке DEALS.",
  ["Click to change."] = "Щёлкните, чтобы изменить.",
  ["Done for this visit"] = "На этот заход готово",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "ВЫСТАВИТЬ пропускает его, пока вы не закроете аукцион. Щёлкните, чтобы ВЫСТАВИТЬ снова его выставлял.",
  ["Mark what to sell with the circle"] = "Отметьте кружком, что продавать",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "Сколько принесёт всё, что выставит ВЫСТАВИТЬ, если продастся по этим ценам, за вычетом 5% комиссии аукциона.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "Сколько принесут ваши лоты, если продадутся все, за вычетом 5% комиссии аукциона.",
  ["HOW MANY"] = "СКОЛЬКО",
  ["MAX"] = "ВСЁ",
  ["skipped"] = "пропущено",
  ["posted"] = "выставлено",
  ["POST"] = "ВЫСТАВИТЬ",
  ["SKIP"] = "ПРОПУСТИТЬ",
  ["then %s"] = "дальше %s",
  ["need %d"] = "нужно %d",
  ["need %d · have %d"] = "нужно %d · есть %d",
  ["cap %s"] = "потолок %s",
  ["no cap"] = "без потолка",
  ["%s under your cap"] = "на %s ниже потолка",
  ["at your cap"] = "ровно потолок",
  ["for %d"] = "за %d шт.",
  ["goes into %s"] = "для %s",
  ["market price"] = "рыночная цена",
  ["craft %d× (%d per craft)"] = "крафт %d× (по %d за крафт)",
  ["%s spent"] = "потрачено %s",
  ["No list yet"] = "Списка пока нет",
  ["Add to %s"] = "В список «%s»",
  ["Add to a new list"] = "В новый список",
  ["Add %d to a list"] = "Добавить %d в список",
  ["Checking %d gear, pets and recipes…"] = "Проверяем снаряжение, питомцев и рецепты (%d)…",
  ["Deals appear here as the auction house answers."] = "Сделки появятся здесь по мере ответов аукциона.",
  ["checking items %d of %d"] = "проверка предметов: %d из %d",
  ["deals %s · watching %d items"] = "сделки %s · отслеживается предметов: %d",
  ["Flips"] = "Перепродажа",
  ["Rare finds"] = "Редкости",
  ["No flips on this realm right now"] = "Сейчас на этом реалме перепродавать нечего",
  ["No rare finds on this realm right now"] = "Сейчас на этом реалме редкостей нет",
  ["Nothing here you lack"] = "Здесь нет того, чего вам не хватает",
  ["Only what I lack"] = "Только то, чего нет",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "Показывает только то, чего ещё нет в коллекции вашей учётной записи: облики, питомцев, игрушки и транспорт, а также рецепты, которых не знает этот персонаж.",
  ["Not collected"] = "Нет в коллекции",
  ["Not known by this character"] = "Этот персонаж не знает",
  ["Appearance known"] = "Облик уже собран",
  ["Cheapest of %d realms"] = "Дешевле всех из %d реалмов",
  ["Among the cheapest 10%% of %d realms"] = "Среди 10%% самых дешёвых из %d реалмов",
  ["Cheaper than 3 in 4 of %d realms"] = "Дешевле, чем на 3 из 4 реалмов (всего %d)",
  ["Sold %d times in 30 days"] = "Продаж за 30 дн.: %d",
  ["Sold once in 30 days"] = "Одна продажа за 30 дн.",
  ["last for %s %s"] = "последняя за %s, %s",
  ["%d days ago"] = "%d дн. назад",
  ["1 day ago"] = "день назад",
  ["%d hours ago"] = "%d ч назад",
  ["1 hour ago"] = "час назад",
  ["less than an hour ago"] = "меньше часа назад",
  ["No sale seen in 30 days"] = "За 30 дн. продаж не замечено",
  ["Sold %d times in 7 days on %d realms"] = "Продаж за 7 дн.: %d, на реалмах: %d",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "Редкость: продаётся редко, поэтому GoldCap не называет ей цену",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "Добро пожаловать в GoldCap",
  ["Your GoldCap prices"] = "Ваши цены GoldCap",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap показывает свои цены в подсказках к предметам. На аукционе во вкладке GoldCap:",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "Находит лоты дешевле обычной цены продажи и проверяет каждый перед покупкой.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "Находит лоты дешевле, чем платит торговец, или намного дешевле обычной цены.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "Оценивает всё в ваших сумках. ВЫСТАВИТЬ выставляет по одному предмету за клик.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "Что вы продали, и прибыль с каждой продажи, где GoldCap знает, за сколько вы купили.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "Списки покупок для ремесла: покупает каждый предмет не дороже заданной вами цены.",
  ["No prices for your region yet"] = "Для вашего региона цен пока нет",
  ["Only the prices GoldCap came with, from %s ago"] = "Только встроенные в GoldCap цены, собраны %s назад",
  ["Fresh prices from the Companion, %s ago"] = "Свежие цены от Companion, %s назад",
  ["The Companion last sent prices %s ago"] = "Companion последний раз присылал цены %s назад",
  ["You pasted these prices %s ago"] = "Вы вставили эти цены %s назад",
  ["The Companion's prices could not be read"] = "Не удалось прочитать цены от Companion",
  ["Everyone's prices are in, from %s ago"] = "Цены других игроков получены %s назад",
  ["The GoldCap Companion brought another auction house's prices."] =
    "GoldCap Companion принёс цены другого аукциона.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "Чтобы получить цены этого, дождитесь конца сканирования здесь, введите /reload, подождите секунд десять и введите /reload ещё раз.",
  ["No prices from other players for this auction house yet"] =
    "Цен от других игроков для этого аукциона пока нет",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "Нет свежих цен для вашего мира, поэтому DEALS не находит выгодных лотов. GoldCap Companion принесёт их и будет сам держать свежими: %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "Вставленным ценам уже %s. GoldCap Companion сам загружает свежие каждые 30 минут и приносит ваши группы с goldcap.gg: %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion не присылал цен уже %s. Проверьте, что он запущен, его значок рядом с часами: %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Не удалось прочитать то, что записал Companion. Обновите GoldCap и GoldCap Companion: %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion добавляет к вашим сканам сканы этого аукциона от всех игроков GoldCap, так у большего числа предметов есть цена и цены свежее: %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "Цен от других игроков для этого аукциона пока нет. Если GoldCap Companion не запущен, запустите его: %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "Никто не делился сканированием этого аукциона уже %s",
  ["Prices from your own scans only"] = "Цены только из ваших сканирований",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "Эти цены пришли вместе с GoldCap и меняются, только когда обновляется сам GoldCap. Вкладке DEALS нужны свежие цены вашего мира, без них она не найдёт ни одной сделки.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "В GoldCap нет встроенных цен для вашего региона, поэтому DEALS не найдёт сделок, пока их не принесёт GoldCap Companion.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "Новые цены попадают в GoldCap при каждом входе в игру или после /reload.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS и все цены опираются на то, что он прислал последним. Проверьте, что GoldCap Companion запущен (его значок рядом с часами), и введите /reload.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Вставленная строка устаревает за день. GoldCap Companion сам загружает свежие цены каждые 30 минут.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "С такими старыми ценами DEALS может показывать сделки, которых уже нет. GoldCap Companion сам загружает свежие цены каждые 30 минут.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap не смог прочитать то, что записал Companion (%s). Обновите GoldCap и GoldCap Companion, затем введите /reload.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "Ваши сканирования объединяются со сканированиями других игроков GoldCap: для каждого предмета берётся более свежая цена.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "Ваши сканирования по-прежнему работают. Проверьте, что GoldCap Companion запущен (его значок рядом с часами), и введите /reload.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "Пока работают ваши сканирования. Если GoldCap Companion не запущен, запустите его и введите /reload.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion запущен и приносит каждое сканирование этого аукциона, которым делятся игроки GoldCap, но в последнее время новых не было. Ваши сканирования по-прежнему работают.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap знает только то, что нашли ваши сканирования этого аукциона. С GoldCap Companion вы получаете и сканирования всех игроков GoldCap здесь: больше предметов с ценой и более свежие цены.",
  ["Get GoldCap Companion"] = "Установите GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "Небольшая бесплатная программа для Windows, macOS и Linux. Загружает цены вашего мира каждые 30 минут, аккаунт не нужен. Её код открыт на GitHub.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "Небольшая бесплатная программа для Windows, macOS и Linux. Каждые 30 минут приносит цены, которые игроки GoldCap насканировали на вашем аукционе, аккаунт не нужен. Её код открыт на GitHub.",
  ["1. Copy this link (%s) and open it in your browser:"] =
    "1. Скопируйте ссылку (%s) и откройте её в браузере:",
  ["2. Install GoldCap Companion and start it."] = "2. Установите GoldCap Companion и запустите его.",
  ["3. Back in the game, type /reload."] = "3. Вернитесь в игру и введите /reload.",
  ["Not installed on this computer? It is here:"] = "Не установлен на этом компьютере? Он здесь:",
  ["The latest version is here:"] = "Последняя версия здесь:",
  ["/gc companion opens this window again."] = "/gc companion снова откроет это окно.",
  ["Got it"] = "Понятно",
  ["Don't remind me"] = "Не напоминать",
  ["sells within a day"] = "продаётся за день",
  ["sells in about 1 day"] = "продаётся примерно за 1 день",
  ["sells in about %d days"] = "продаётся примерно за %d дн.",
  ["Sell here for %s, %s"] = "Продавайте здесь за %s, %s",
  ["Sell on %s for %s, %s"] = "Продавайте на %s за %s, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "Дороже на %s, где у вас нет персонажа: %s, %s",
  ["Among the 5 cheapest of %d realms"] = "В пятёрке самых дешёвых (реалмов: %d)",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "Цена сверена с тем, за сколько это продавалось в регионе. Где продать выгоднее всего, ниже.",
  ["Sell on"] = "Продать на",
  ["Cheapest realms"] = "Дешёвые реалмы",
  ["Better on"] = "Дороже на",
  ["under a day"] = "меньше дня",
  ["about 1 day"] = "около 1 дня",
  ["about %d days"] = "около %d дн.",
  ["top 5 of %d"] = "топ-5 из %d",
  ["this realm"] = "этот реалм",
  ["Put in the Warband Bank"] = "Положить в банк отряда",
  ["Take out to sell here"] = "Забрать и продать здесь",
  ["Can't be sold"] = "Не продаётся",
  ["Warbound until equipped: the auction house refuses it"] = "Привязано к отряду до надевания: аукцион его не примет",
  ["here: %s, %s"] = "здесь: %s, %s",
  ["for %s: %s, %s"] = "для %s: %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "Потом зайдите персонажем на этот реалм и откройте банк: GoldCap покажет, что забрать.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "Потом выставьте его на аукционе через вкладку «Продажа» GoldCap.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "В банке: какие вещи на перепродажу положить в банк отряда для другого вашего реалма, а какие забрать и продать здесь. /gc route покажет список где угодно.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "Где что продаётся, приходит с данными региона от Companion: пока данных нет.",
  ["Nothing in your bags sells notably better on another of your realms."] = "В сумках нет ничего, что заметно дороже продаётся на другом вашем реалме.",
  ["What to take out of the Warband Bank shows at a bank."] = "Что забрать из банка отряда, видно в банке.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "ГРУППА",
  ["Listed at or under the deal price of a group you follow (%s)"] = "Выставлено по выгодной цене группы, на которую вы подписаны, или дешевле (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "по одному",
  ["all you have"] = "всё, что есть",
  ["%d h"] = "%d ч",
  ["not under %d%% of usual"] = "не ниже %d%% от обычной цены",
  ["not under the cost to craft"] = "не ниже себестоимости крафта",
  ["%d%% cheaper each time it comes back"] = "на %d%% дешевле после каждого возврата",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "Группа, на которую вы подписаны: %s",
  ["Marked for you: it is in a group you follow."] = "Отмечено само: это в группе, на которую вы подписаны.",
  ["under group floor"] = "ниже порога группы",
  ["the market is under your group's floor. Type a price to post anyway"] = "рынок ниже порога вашей группы. Введите цену, чтобы всё равно выставить",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "мелкий перебив",
  ["relisting would go under your group's floor. Hold"] = "перевыставление ушло бы ниже порога вашей группы. Придержите",
  ["undercut by less than your cancel setting. Hold"] = "перебили меньше, чем задано в настройке снятия. Придержите",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "Лотов к отмене: %d. Вы потеряете залог: %s. По нажатию на каждый лот, первое на ПОДТВЕРДИТЬ.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "Лотов к отмене: %d. По нажатию на каждый лот, первое на ПОДТВЕРДИТЬ.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "Отменить 1 лот? Вы потеряете залог: %s. Нажмите ПОДТВЕРДИТЬ.",
  ["Cancel 1 lot? Press CONFIRM."] = "Отменить 1 лот? Нажмите ПОДТВЕРДИТЬ.",
  ["CANCEL NEXT (%d)"] = "ОТМЕНИТЬ ЕЩЁ (%d)",
  ["Press again to cancel the next lot"] = "Нажмите ещё раз, чтобы отменить следующий лот",
  ["Stopped: 20 seconds without a press"] = "Остановлено: 20 секунд без нажатия",
  ["Stop"] = "Стоп",
  ["Forget kept items"] = "Забыть сохранённые предметы",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "Продать торговцу показывает непривязанные предметы, за которые торговец платит столько же, сколько аукцион после своей комиссии, только по цене аукциона за последние 24 часа, никогда по ценам, встроенным в аддон. Серые предметы остаются кнопке продажи хлама в окне торговца.",
  ["Sell to vendor"] = "Продать торговцу",
  ["Sell %d for %s"] = "Продать %d за %s",
  ["%d more after this"] = "Ещё %d после этой",
  ["Right click a line to keep that item."] = "Щёлкните строку правой кнопкой, чтобы оставить этот предмет.",
  ["Never sell this"] = "Никогда не продавать",
  ["The game sells one stack per press here."] = "Игра продаёт здесь по одной стопке за нажатие.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "Продано стопок: %d, за %s. Выкуп хранит 12 последних продаж.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "Продана 1 стопка за %s. Выкуп хранит 12 последних продаж.",
  ["Reagents cost %s"] = "Реагенты стоят %s",
  ["One craft sells for %s after the auction house cut"] = "Один крафт продаётся за %s за вычетом комиссии аукциона",
  ["Profit %s"] = "Прибыль %s",
  ["No GoldCap price for %s"] = "Нет цены GoldCap: %s",
  ["Worth crafting"] = "Выгодно крафтить",
  ["Sells about %s a day"] = "Продаётся примерно %s раз в день",
  ["Slow seller"] = "Продаётся медленно",
  ["Reagents for one craft"] = "Реагенты на одно изготовление",
  ["Sold a day on your auction house"] = "Продаётся в день на вашем аукционе",
  ["under one"] = "меньше одного",
  ["Profit a day if you sold them all"] = "Прибыль в день, если продать все",
  ["up to %s"] = "до %s",
  ["Deposit to post one"] = "Залог за выставление одного",
  ["%s, back when it sells"] = "%s, вернётся при продаже",
  ["Click to open the recipe. Right-click to queue it."] = "Клик открывает рецепт. Правый клик ставит в очередь.",
  ["Not learned yet. Click to see the recipe."] = "Ещё не выучен. Клик показывает рецепт.",
  ["Unlearned recipes too"] = "И невыученные рецепты",
  ["Not learned"] = "Не выучен",
  ["The profession window's own filter hides recipes you have not learned."] = "Фильтр окна профессии скрывает рецепты, которые вы не выучили.",
  ["Best profit a craft"] = "Лучшая прибыль за крафт",
  ["reagents at their cheapest quality"] = "реагенты в самом дешёвом качестве",
  ["Costs %s, sells for %s"] = "Стоит %s, продаётся за %s",
  ["%d a craft. Costs %s, sells for %s"] = "%d за крафт. Стоит %s, продаётся за %s",
  ["about %s a day"] = "около %s в день",
  ["Add one craft to the queue"] = "Добавить один крафт в очередь",
  ["Hide this panel"] = "Скрыть эту панель",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "Кнопка GoldCap у края окна вернёт её. В НАСТРОЙКАХ, ОТОБРАЖЕНИЕ, отключается и то и другое.",
  ["Note at vendors"] = "Заметка у торговца",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "Показать панель GoldCap: Выгодно крафтить и очередь крафта.",
  ["1 more recipe makes no profit now."] = "Ещё 1 рецепт сейчас не приносит прибыли.",
  ["%d more recipes make no profit now."] = "Ещё рецептов без прибыли сейчас: %d.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "У 1 рецепта нет цены GoldCap на реагент или на то, что он создаёт.",
  ["%d have no GoldCap price for a reagent or what they make."] = "Рецептов без цены GoldCap на реагент или результат: %d.",
  ["No recipe here has a GoldCap price yet"] = "Здесь пока нет рецептов с ценой GoldCap",
  ["No recipe here makes a profit now"] = "Здесь сейчас нет рецептов с прибылью",
  ["This recipe"] = "Этот рецепт",
  ["In queue: %d"] = "В очереди: %d",
  ["Restock to %d"] = "Пополнить до %d",
  ["Reagents"] = "Реагенты",
  ["Sells for, after cut"] = "Продажа за вычетом комиссии",
  ["Profit a craft"] = "Прибыль за крафт",
  ["Add to queue"] = "В очередь",
  ["Restock to"] = "Пополнить до",
  ["How many crafts of %s?"] = "Сколько раз скрафтить %s?",
  ["Restock %s to how many? 0 takes it off the queue."] = "Пополнить %s до скольких? 0 убирает из очереди.",
  ["Type a whole number"] = "Введите целое число",
  ["Queue"] = "Очередь",
  ["%d to craft"] = "Скрафтить: %d",
  ["%d to craft. Reagents for %d now"] = "Скрафтить: %d. Реагентов сейчас на %d",
  ["Restock to %d: you hold %d, %d crafts"] = "Пополнить до %d: есть %d, крафтов: %d",
  ["Restock to %d: you hold %d, 1 craft"] = "Пополнить до %d: есть %d, нужен 1 крафт",
  ["%d crafted, %d to go"] = "Готово: %d, осталось: %d",
  ["Crafting %d one after another. Moving stops it."] = "Крафтит %d, одно за другим. Движение прерывает крафт.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "Лоты на аукционе ещё не учтены: откройте на аукционе вкладку «Продажа» GoldCap",
  ["Remove from queue"] = "Убрать из очереди",
  ["The queue is empty. Add a recipe from This recipe."] = "Очередь пуста. Добавьте рецепт в блоке «Этот рецепт».",
  ["Missing"] = "Не хватает",
  ["about %s to buy"] = "докупить примерно на %s",
  ["%d have no price yet"] = "Без цены пока: %d",
  ["1 has no price yet"] = "1 пока без цены",
  ["%d in your mailbox"] = "В почте: %d",
  ["about %s"] = "около %s",
  ["%s is not sold on the auction house"] = "%s не продаётся на аукционе",
  ["Nothing is missing for the queue"] = "Для очереди всего хватает",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "Покупать нечего. Перед крафтом заберите то, что ждёт в почте.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "Часть реагентов ждёт в почте. Заберите их перед крафтом.",
  ["Make a BUY list"] = "Создать список BUY",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "Вкладка BUY на аукционе покупает то, чего не хватает, а список следует за очередью.",
  ["Craft queue"] = "Очередь крафта",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "Список BUY %s готов на вкладке BUY на аукционе",
  ["Currency %d"] = "Валюта %d",
  ["%d in bags, %d in the Warband Bank"] = "%d в сумках, %d в банке отряда",
  ["Keep in bags: %d of each"] = "Оставлять в сумках: по %d",
  ["How many of each item in %s to keep in your bags?"] = "Сколько каждого предмета из %s оставлять в сумках?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "Остаётся в сумках: %s ×%d, его ещё можно вернуть торговцу",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "Остаётся в сумках: %s ×%d, банк отряда его не принимает",
  ["%d in bags, %d in your bank"] = "%d в сумках, %d в вашем банке",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "Остаётся в сумках: %s ×%d, ваш банк его не принимает",
  ["None of your groups' items are in your bags or this bank."] = "Предметов ваших групп нет ни в сумках, ни в этом банке.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "Предметов ваших групп нет ни в сумках, ни в этом банке. Часть лежит в «%s»: выберите его вверху.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "Вы пока не подписаны ни на одну группу. Подпишитесь на goldcap.gg в разделе «Группы», и GoldCap Companion принесёт их сюда: что из каждой лежит в сумках и в этом банке, чтобы убрать или забрать одним нажатием.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "Клад",
  ["Bags %d free"] = "Сумки: свободно %d",
  ["Bank %d free"] = "Банк: свободно %d",
  ["Your groups"] = "Ваши группы",
  ["bags"] = "сумки",
  ["bank"] = "банк",
  ["Store all"] = "Положить всё",
  ["Take all out"] = "Забрать всё",
  ["Store"] = "Положить",
  ["Take out"] = "Забрать",
  ["%s ×%d (%d left)"] = "%s ×%d (осталось %d)",
  ["Nothing to move"] = "Нечего переносить",
  ["Gather"] = "Сбор",
  ["Craft"] = "Крафт",
  ["Flip"] = "Перепродажа",
  ["Stock"] = "Запас",
  ["%d groups"] = "Групп: %d",
  ["%d more groups have nothing to move at this bank"] = "Ещё групп, где в этом банке нечего переносить: %d",
  ["1 more group has nothing to move at this bank"] = "Ещё 1 группа: в этом банке нечего переносить",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "К переносу %d",
  ["All %d"] = "Все %d",
  ["By value"] = "По цене",
  ["By name"] = "По названию",
  ["No group or item matches your search."] = "Ни одна группа и ни один предмет не подходят под поиск.",
  ["%d groups selected"] = "Выбрано групп: %d",
  ["1 group selected"] = "Выбрана 1 группа",
  ["Clear the selection"] = "Снять выбор",
  ["Moving to %s"] = "Переносим в %s",
  ["Moving to your bags"] = "Переносим в сумки",
  ["Tick groups to move several at once"] = "Отметьте группы, чтобы перенести несколько сразу",
  ["Worth about %s"] = "Стоимость около %s",
  ["Stop moving"] = "Остановить перенос",
  ["%d stacks into %s"] = "Стопок: %d, в %s",
  ["1 stack into %s"] = "1 стопка в %s",
  ["%d stacks into your bags"] = "Стопок: %d, в сумки",
  ["1 stack into your bags"] = "1 стопка в сумки",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", скрыто: %d",
  ["Ready now"] = "Готово сейчас",
  ["Prices are up"] = "Цены выросли",
  ["For your crafts"] = "Для крафта",
  ["Put away"] = "Убрать",
  ["%d items sell above your usual price"] = "Продаются дороже обычной цены, предметов: %d",
  ["1 item sells above your usual price"] = "Продаётся дороже обычной цены: 1 предмет",
  ["Nothing sells above your usual price now"] = "Сейчас ничего не продаётся дороже обычной цены",
  ["Reagents for the %d crafts in your queue"] = "Реагенты для очереди крафта, крафтов: %d",
  ["Reagents for the craft in your queue"] = "Реагенты для крафта в очереди",
  ["Your craft queue is empty"] = "Очередь крафта пуста",
  ["What you are not selling now, keeping what each group keeps"] = "То, что вы сейчас не продаёте; сколько держит каждая группа, остаётся в сумках",
  ["Take out %s"] = "Забрать на %s",
  ["Take out %d stacks"] = "Забрать, стопок: %d",
  ["Take out 1 stack"] = "Забрать 1 стопку",
  ["Store %d stacks"] = "Положить, стопок: %d",
  ["Store 1 stack"] = "Положить 1 стопку",
  ["%d stacks"] = "Стопок: %d",
  ["1 stack"] = "1 стопка",
  ["and %d more"] = "и ещё: %d",
  ["These sell above the usual price you set for their group."] = "Они продаются дороже обычной цены, заданной для их группы.",
  ["Price per unit: now / usual"] = "Цена за штуку: сейчас / обычная",
  ["Takes them out to your bags, ready for the Sell tab."] = "Забирает их в сумки, к вкладке «Продажа».",
  ["What your craft queue needs that your bags lack, from this bank."] = "Чего не хватает в сумках для очереди крафта, из этого банка.",
  ["Per reagent: need / in bags / taken"] = "По реагентам: нужно / в сумках / заберём",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "Кроме того, что продаётся дороже обычной цены, и того, что нужно очереди крафта.",
  ["Carry to another realm"] = "Перевезти на другой реалм",
  ["Put in"] = "Положить",
  ["Make room"] = "Освободить место",
  ["Put back"] = "Вернуть",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "Переносит в «%s» каждую стопку из сумок, которую он принимает, кроме камня возвращения, и запоминает их для «Вернуть».",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "Забирает из «%s» то, что туда положило «Освободить место». Оно попадёт в свободные ячейки сумок, а не на прежние места.",
  ["What Make room put away is in %s: switch to it to put it back."] = "То, что убрало «Освободить место», лежит в «%s»: переключитесь туда, чтобы вернуть.",
  ["Make room has put nothing away to bring back."] = "«Освободить место» ничего не убирало, возвращать нечего.",
  ["Prices from the Companion, %s ago"] = "Цены от Companion, %s назад",
  ["What Make room put away is still in %s: put it back first."] = "То, что убрало «Освободить место», всё ещё лежит в «%s»: сначала верните это.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "Более новая версия GoldCap сохранила то, что помнит «Освободить место»: обновите GoldCap, чтобы пользоваться им.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap ещё не знает имя и игровой мир этого персонажа, поэтому «Освободить место» не может запомнить, что убирает.",
  ["GROUPS"] = "ГРУППЫ",
  ["ALL %d"] = "ВСЕ %d",
  ["MY GROUPS %d"] = "МОИ ГРУППЫ %d",
  ["MY GROUPS"] = "МОИ ГРУППЫ",
  ["Post goes through your groups only"] = "ВЫСТАВИТЬ идёт только по вашим группам",
  ["Post goes through %s only"] = "ВЫСТАВИТЬ идёт только по группе %s",
  ["Nothing left in this group"] = "В этой группе ничего не осталось",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "Всё из этой группы в ваших сумках выставлено. Выберите ВСЕ, чтобы увидеть остальное в сумках.",
  ["Nothing of this group is listed"] = "Из этой группы ничего не выставлено",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "Ни у одного предмета этой группы нет лота на аукционе. Выберите ВСЕ, чтобы увидеть все лоты.",
  ["Posting your groups: %d of %d done"] = "Выставляем ваши группы: готово %d из %d",
  ["Posting %s: %d of %d done"] = "Выставляем %s: готово %d из %d",
  ["your default from Settings"] = "ваша по умолчанию из настроек",
  ["%s never posts under %s"] = "%s никогда не выставляется ниже %s",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "Каждый предмет открывается с этой ценой. Порог группы по-прежнему действует, а цена ниже цены покупки по-прежнему горит красным.",
  ["Sells here within a day"] = "Здесь продаётся за день",
  ["Sells here in about 1 day"] = "Здесь продаётся примерно за 1 день",
  ["Sells here in about %d days"] = "Здесь продаётся примерно за %d дн.",
  ["Sells on %s within a day"] = "На %s продаётся за день",
  ["Sells on %s in about 1 day"] = "На %s продаётся примерно за 1 день",
  ["Sells on %s in about %d days"] = "На %s продаётся примерно за %d дн.",
  ["Sold once in 7 days"] = "Одна продажа за 7 дн.",
  ["Sold %d times in 7 days"] = "Продаж за 7 дн.: %d",
  ["after the 5% cut, if it sells at the region's price"] = "за вычетом 5%, если продастся по цене региона",
  ["a unit, at or under the group's price of %s"] = "за штуку, по цене группы %s или ниже",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "Из группы, на которую вы подписаны на goldcap.gg. Перепродастся ли, решать вам.",
  ["Region price"] = "Цена региона",
  ["Group's price"] = "Цена группы",
  ["at or under the group's price. Click Buy to purchase"] = "по цене группы или дешевле. Нажмите «Купить»",
  ["price checked a moment ago. Whether it sells is your call"] = "цена только что проверена. Продастся ли, решать вам",
  ["GoldCap is checking prices here"] = "GoldCap проверяет здесь цены",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "Аукцион показывает в этом списке поиски GoldCap, поэтому список меняется сам. Чтобы пользоваться им самому, введите поиск, выберите категорию или нажмите звёздочку. Тогда GoldCap не тронет список, пока вы не нажмёте АВТО или СКАН.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "На этой доске Авто раз за разом проверяет предметы, за которыми следит. Переключитесь на товары, и оно снова будет сканировать рынок товаров.",
  ["Craft %d"] = "Скрафтить %d",
  ["Crafting"] = "Идёт крафт",
  ["Crafting %s now. Wait for it to finish."] = "Идёт крафт: %s. Дождитесь, пока он закончится.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "Скрафтит %d сейчас, одно за другим, из тех реагентов, что взяло бы окно профессии. Движение прерывает крафт.",
  ["Open %s to craft it here."] = "Откройте %s, чтобы скрафтить здесь.",
  ["Open this recipe's profession to craft it here."] =
    "Откройте профессию этого рецепта, чтобы скрафтить здесь.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "Реагентов не хватает даже на один крафт. Что докупить, написано ниже, в «Не хватает».",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "Отправить твинкам",
  ["Postage"] = "Стоимость отправки",
  ["Send all"] = "Отправить всё",
  ["1 mail to 1 of your characters"] = "1 письмо одному из ваших персонажей",
  ["%d mails to 1 of your characters"] = "Писем: %d, одному из ваших персонажей",
  ["%d mails to %d of your characters"] = "Писем: %d, ваших персонажей: %d",
  ["%s to %s"] = "%s для %s",
  ["%s to %s in one mail"] = "%s для %s одним письмом",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s и %s",
  ["%s. %d stacks."] = "%s. Стопок: %d.",
  ["%s. 1 stack."] = "%s. 1 стопка.",
  ["Sending 1 mail"] = "Отправка 1 письма",
  ["Sending %d mails"] = "Отправка писем: %d",
  ["%s went to %s."] = "%s: отправлено персонажу %s.",
  ["%s went to %s in one mail."] = "%s: отправлено персонажу %s одним письмом.",
  ["Sending %s to %s now."] = "Сейчас отправляем %s персонажу %s.",
  ["Mail %d of %d: %s to %s"] = "Письмо %d из %d: %s для %s",
  ["%d sent"] = "Отправлено: %d",
  ["Nothing to send now"] = "Сейчас отправлять нечего",
  ["Follow groups on goldcap.gg to send them to your alts here."] =
    "Подпишитесь на группы на goldcap.gg, чтобы отправлять их здесь своим твинкам.",
  ["Your groups have nothing in your bags beyond what they keep."] =
    "В сумках у ваших групп нет ничего сверх того, что они оставляют.",
  ["Your groups in your bags"] = "Ваши группы в сумках",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "Золото не отправляется никогда, а то, что группа оставляет, остаётся в сумках. Персональные предметы тоже остаются. В письмо помещается до 12 стопок, поэтому большая группа уходит несколькими письмами.",
  ["Keep %d"] = "Оставлять: %d",
  ["Who sells it?"] = "Кто продаёт?",
  ["This character"] = "Этот персонаж",
  ["Send"] = "Отправить",
  ["Send to %s? Press again"] = "Отправить персонажу %s? Нажмите ещё раз",
  ["Sent"] = "Отправлено",
  ["Sending"] = "Отправка",
  ["Next"] = "Далее",
  ["Choose who it goes to, once. GoldCap remembers."] = "Выберите получателя один раз. GoldCap запомнит.",
  ["This character sells them, so they stay."] = "Их продаёт этот персонаж, поэтому они остаются.",
  ["Nothing to send beyond what it keeps."] = "Сверх того, что оставляется, отправлять нечего.",
  ["Bound to you: a mail cannot take it."] = "Привязано к вам: письмом это не отправить.",
  ["Can still be refunded: a mail would end that, so it stays."] =
    "Ещё можно вернуть за деньги: письмо это отменит, поэтому остаётся.",
  ["Who sells %s?"] = "Кто продаёт %s?",
  ["Your characters on this realm"] = "Ваши персонажи на этом реалме",
  ["Type a name"] = "Ввести имя",
  ["Nobody yet"] = "Пока никто",
  ["gets %s"] = "получает %s",
  ["seen today"] = "в игре сегодня",
  ["seen yesterday"] = "в игре вчера",
  ["seen %d days ago"] = "в игре %d дн. назад",
  ["Name or Name-Realm"] = "Имя или Имя-Реалм",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "Если имя не принадлежит вашему персонажу, GoldCap один раз переспросит перед первым письмом.",
  ["Type a character name"] = "Введите имя персонажа",
  ["Mail goes only to a character on this realm or a connected one."] =
    "Письмо можно отправить только персонажу этого реалма или связанного с ним.",
  ["Mail goes only to a character of your faction."] = "Письмо можно отправить только персонажу своей фракции.",
  ["Don't send this group"] = "Не отправлять эту группу",
  ["Send this group again"] = "Снова отправлять эту группу",
  ["Not sent"] = "Не отправляется",
  ["Not sent from this realm."] = "С этого реалма не отправляется.",
  ["Show 1 group not sent"] = "Показать 1 группу без отправки",
  ["Show %d groups not sent"] = "Показать группы без отправки: %d",
  ["Hide the groups not sent"] = "Скрыть группы без отправки",
  ["Every group here is set not to be sent."] = "Все группы здесь отмечены как не отправляемые.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] =
    "Почтовый ящик не ответил. Проверьте сумки и вкладку «Отправить письмо».",
  ["Stopped: something is on your cursor."] = "Остановлено: на курсоре что-то есть.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "Нет свободной ячейки в сумках, чтобы разделить %s, поэтому этого предмета остаётся больше, чем нужно оставить.",
  ["The split did not show up in your bags in time and was put back."] = "Отделённая часть не появилась в сумках вовремя и была возвращена на место.",
  ["Stopped: the Send Mail tab already holds items."] = "Остановлено: во вкладке «Отправить письмо» уже есть предметы.",
  ["Stopped: %s would not go into the mail."] = "Остановлено: %s не удалось вложить в письмо.",
  ["Stopped."] = "Остановлено.",
  ["The Send Mail tab was closed."] = "Вкладка «Отправить письмо» закрылась.",
  ["Sent 1 mail."] = "Отправлено 1 письмо.",
  ["Sent %d mails."] = "Отправлено писем: %d.",
  ["The mail to %s did not go."] = "Почта для %s не ушла.",
  ["Postage is %s and this character has %s."] = "Стоимость отправки: %s, а у этого персонажа %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "Другие ваши персонажи появятся здесь, когда каждый из них зайдёт в игру с GoldCap.",
  ["Disenchant"] = "Распыление",
  ["Disenchant next"] = "Распылить следующий",
  ["Now"] = "Сейчас",
  ["Mats pay more: about %s against %s from a vendor."] = "Материалы выгоднее: около %s против %s у торговца.",
  ["A vendor pays more: %s against about %s in mats."] = "Торговец платит больше: %s против примерно %s за материалы.",
  ["GoldCap learns what this gives the first time."] = "GoldCap узнает, что это даёт, с первого раза.",
  ["GoldCap has no price yet for what this gives."] = "У GoldCap пока нет цены на то, что это даёт.",
  ["The auction house pays more: %s after its cut."] = "Аукцион платит больше: %s после комиссии.",
  ["Disenchanting"] = "Распыляется",
  ["One press, one item. A key works too: %s, GoldCap, %s."] =
    "Одно нажатие, один предмет. Можно и клавишей: %s, GoldCap, %s.",
  ["You get about"] = "Вы получите примерно",
  ["Got so far"] = "Уже получено",
  ["GoldCap learns what these give as you disenchant."] = "GoldCap узнаёт, что они дают, по мере распыления.",
  ["In this order"] = "В таком порядке",
  ["Mats"] = "Материалы",
  ["Never disenchant this"] = "Никогда не распылять",
  ["Left out: the auction house pays more"] = "Пропущены: аукцион платит больше",
  ["Left out: a vendor pays more"] = "Пропущены: торговец платит больше",
  ["Mats: about %s"] = "Материалы: около %s",
  ["Vendor %s, mats about %s"] = "Торговец %s, материалы около %s",
  ["Disenchant anyway"] = "Всё равно распылить",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "Материалы: что дало вам распыление таких предметов, по сегодняшним ценам. Никогда не попадают в список: предметы из комплекта экипировки, предметы, которые ещё можно вернуть или передать, предметы из группы, на которую вы подписаны, и предметы, которые вы оставляете. Клик по строке поставит предмет следующим на распыление. Правый клик по строке оставит предмет.",
  ["Nothing in your bags to disenchant."] = "В сумках нечего распылять.",
  ["Worth disenchanting: %d"] = "Стоит распылить: %d",
  ["Not learned yet: %d"] = "Ещё не изучено: %d",
  ["The auction house pays more: %d"] = "Аукцион платит больше: %d",
  ["A vendor pays more: %d"] = "Торговец платит больше: %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "Доска сделок",
  ["Disenchant (%d)"] = "Распыление (%d)",
  ["Hide this button"] = "Скрыть эту кнопку",
  ["Click for GoldCap. Drag to move it."] = "Нажмите, чтобы открыть GoldCap. Перетащите, чтобы передвинуть.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "Кнопка GoldCap у миникарты скрыта. Чтобы вернуть её, введите /gc minimap.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "Сейчас нечего выгодно распылять: за всё ниже торговец платит больше.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "Сейчас нечего выгодно распылять: всё ниже выгоднее продать.",
  ["This character does not know Disenchant."] = "Этот персонаж не владеет Распылением.",
  ["item level %d"] = "уровень предмета %d",
  ["%s, next"] = "%s, следующий",
  ["%s, AH pays more"] = "%s, аукцион платит больше",
  ["%s, vendor pays more"] = "%s, торговец платит больше",
  ["kept"] = "оставлен",
  ["cannot be disenchanted"] = "нельзя распылить",
  ["not learned yet"] = "ещё не изучено",
  ["no price yet"] = "ещё нет цены",
  ["Kept: 1 item"] = "Оставлено предметов: 1",
  ["Kept: %d items"] = "Оставлено предметов: %d",
  ["Show"] = "Показать",
  ["Never disenchanted"] = "Никогда не распыляются",
  ["Disenchant it again"] = "Распылять снова",
  ["GoldCap could not disenchant these"] = "GoldCap не смог распылить эти предметы",
  ["Try again"] = "Попробовать снова",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] =
    "Отменить лот и потерять залог: %s. Нажмите ещё раз для подтверждения",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "залог, теряемый при отмене, может оказаться больше выигрыша от перевыставления. Придержите",
  ["deposit"] = "залог",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "залог %s",
  ["deposit outweighs the gain"] = "залог больше выгоды",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "Этот предмет выставляется только по целому серебру. Укажите цену без меди",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "Цены из твоего сканирования %s назад и от Companion %s назад",
  ["Prices from your scan %s ago"] = "Цены из твоего сканирования, %s назад",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "Реагент, который продаёт торговец, получит цену, как только ты откроешь этого торговца.",
  ["An auction house price needs at least %d listed."] =
    "Для цены аукциона нужно не меньше %d шт. в продаже.",
  ["Sell for at least %s each to break even."] =
    "Продавайте не дешевле %s за шт., чтобы выйти в ноль.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "Хватает выставленных",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "Постоянно возвращается",
  ["Earns under %s"] = "Доход меньше %s",
  ["Raise: next price is %d%% higher"] = "Поднять: следующая цена выше на %d%%",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "Уже выставленных %d шт. хватит примерно на %d ч продаж. ВЫСТАВИТЬ добавит ещё %d шт.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "Выставленных уже хватает. Нажмите «ВЫСТАВИТЬ» ещё раз, чтобы всё равно выставить",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] = "Здесь продаётся около %d шт. за %d ч.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "Здесь это никто не покупал последние %d дн. Выставляется 1 шт., чтобы проверить цену.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "Здесь это никто не покупал за последние сутки. Выставляется 1 шт., чтобы проверить цену.",
  ["Sells about %s a day here"] = "Здесь продаётся около %s шт. в день",
  ["No sales here in %d days"] = "Здесь нет продаж уже %d дн.",
  ["No sales here in the last day"] = "Здесь нет продаж за последние сутки",
  ["24 h: about %s sell a day here."] = "24 ч: здесь продаётся около %s шт. в день.",
  ["24 h: came back unsold %d times at %d h."] = "24 ч: возвратов без продажи %d со сроком %d ч.",
  ["Deposit %s instead of %s, returned when it sells."] = "Залог %s вместо %s, возвращается при продаже.",
  ["Post slow sellers for 24 h"] = "Медленный товар на 24 ч",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "Если вы не выбрали срок и группа его не задаёт, товар, который продаётся реже раза за выставление или дважды вернулся непроданным, выставляется на 24 ч.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "Оружие и доспехи с припиской вроде «медведя» всегда.",
  ["Came back unsold %d times since its last sale."] = "Возвратов без продажи с последней продажи: %d.",
  ["Came back unsold once since its last sale."] = "С последней продажи один раз вернулся непроданным.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "Сила атаки",
  ["Attack power, crit and dodge"] = "Сила атаки, крит и уклонение",
  ["Health while you level"] = "Здоровье при прокачке",
  ["Mana and spell crit"] = "Мана и крит заклинаний",
  ["Health and mana back between fights"] = "Восстановление здоровья и маны между боями",
  ["Less damage from hits"] = "Меньше урона от ударов",
  ["From Equip lines"] = "Из строк «Если на персонаже:»",
  ["Spell damage and healing"] = "Урон от заклинаний и магическое лечение",
  ["The weapon's damage per second"] = "Урон оружия в секунду",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "Правая рука: около 14 силы атаки. Левая вдвое меньше. Огнестрельное оружие, лук или метательное оружие учитываются только по характеристикам",
  ["Main hand, about 14 attack power"] = "Правая рука: около 14 силы атаки",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "Лук, огнестрельное оружие или арбалет: около 14 силы атаки. Оружие ближнего боя почти не в счёт",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "Урон жезла в секунду. Посох или кинжал учитывается только по характеристикам",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "Облики кошки и медведя его не используют, поэтому он не учитывается",
  ["%s · level %d"] = "%s · уровень %d",
  ["Scan %s ago"] = "Скан %s назад",
  ["Scan again to read each version's own stats."] = "Просканируйте ещё раз, чтобы прочитать характеристики каждой версии.",
  ["Mount at 40"] = "Ездовое животное к 40",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] =
    "Выбор GoldCap: часть самого сильного набора, который можно купить на ваше золото",
  ["How HERO works"] = "Как работает HERO",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "Откройте BUY и купите список там, на аукционе. Кнопка «Выбрать статы» задаёт, что ищет HERO.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO: улучшения снаряжения для вашего персонажа с аукциона",
  ["Open BUY"] = "Открыть BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "На аукционе пока нет ничего, на что хватит вашего золота.",
  ["What counts for a %s"] = "%s: что важно",
  ["The list changes as you type"] = "Список меняется, пока вы вводите",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "Сила, ловкость, сила атаки и урон в секунду берутся у вашего персонажа и меняются, пока он растёт в уровне и одевается. Измените число, и ваши значения сохранятся до сброса.",
  ["Sword, mace, fist"] = "Меч, дробящее, кистевое",
  ["Dagger"] = "Кинжал",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "По оружию в правой руке. «Удар в спину» работает только с кинжалом.",
  ["Reset to %s"] = "Сбросить (%s)",
  ["Gold for your mount"] = "Золото на ездовое животное",
  ["Riding at level 40"] = "Верховая езда с 40 уровня",
  ["Gold you carry"] = "Золото при себе",
  ["Your bags"] = "Ваши сумки",
  ["Each stack at the better of a vendor and the AH"] = "Каждая стопка по лучшей цене: у торговца или на аукционе",
  ["%d items fetch more on the AH"] = "Предметов дороже на аукционе: %d",
  ["%s more than a vendor pays"] = "На %s больше, чем даст торговец",
  ["The upgrade on your list leaves %s toward it."] = "После улучшения из списка на ездовое животное останется %s.",
  ["The %d upgrades on your list leave %s toward it."] = "После улучшений из списка (%d) на ездовое животное останется %s.",
  ["Riding cost"] = "Цена верховой езды",
  ["%s at the trainer. Type your own after a discount."] = "%s у учителя. Со скидкой введите свою цену.",
  ["Share in chat"] = "Поделиться в чате",
  ["Upgrades"] = "Улучшения",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "Выбрать статы",
  ["%d-day median price"] = "Медианная цена за %d дн.",
  ["%d min ago"] = "%d мин назад",
  ["%d h ago"] = "%d ч назад",
  ["%d of %d sold · %d left"] = "продано %d из %d · осталось %d",
  ["%d listed · none sold yet"] = "выставлено %d · пока ничего не продано",
  ["SOLD SO FAR"] = "УЖЕ ПРОДАНО",
  ["nothing yet"] = "пока ничего",
  ["one sale"] = "одна продажа",
  ["%d sales"] = "продаж: %d",
  ["SOLD OUT %d"] = "РАСПРОДАНО %d",
  ["all %d sold · money in your mailbox"] = "продано все %d · деньги в почтовом ящике",
  ["all %d sold · money arrives in %d min"] = "продано все %d · деньги придут через %d мин",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "продано все %d за %s · куплено за %s · деньги в почтовом ящике",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "продано все %d за %s · куплено за %s · деньги придут через %d мин",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "С ПРОШЛОГО РАЗА · 1 ПРОДАЖА",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "С ПРОШЛОГО РАЗА · ПРОДАЖ: %d",
  ["%s waiting in your mailbox"] = "%s ждут в почтовом ящике",
  ["%s on its way to your mailbox"] = "%s в пути к почтовому ящику",
  ["Waiting in your mailbox"] = "Ждёт в почтовом ящике",
  ["On its way to your mailbox"] = "В пути к почтовому ящику",
  ["%s profit on %d of %d sales"] = "%s прибыли с %d из %d продаж",
  ["+%d more"] = "ещё +%d",
  ["STILL ON THE AH %s after the 5%% cut"] = "ЕЩЁ НА АУКЦИОНЕ %s после комиссии 5%%",
  ["Sold-out lots leave once you open the mail"] = "Распроданные лоты уйдут, когда откроешь почту",
  ["%s listed"] = "%s выставлено",
  ["%s too pricey"] = "%s слишком дорого",
  ["%s · CHECKED %s AGO"] = "%s · ПРОВЕРЕНО %s НАЗАД",
  ["%s · CHECKED LIVE %s AGO"] = "%s · ПРОВЕРЕНО ВЖИВУЮ %s НАЗАД",
  ["AH %s"] = "Аукцион %s",
  ["AH VALUE"] = "ЦЕНА НА АУКЦИОНЕ",
  ["BUY LESS"] = "КУПИТЬ МЕНЬШЕ",
  ["CLICK"] = "КЛИК",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "НУЖНО %s НА ЭТОМ ПЕРСОНАЖЕ",
  ["NEEDS GOLD"] = "НЕ ХВАТАЕТ ЗОЛОТА",
  ["NOT CHECKED YET"] = "ЕЩЁ НЕ ПРОВЕРЕНО",
  ["Over your limit by"] = "Выше вашего лимита на",
  ["RARE FIND"] = "РЕДКАЯ НАХОДКА",
  ["RETURN"] = "ДОХОДНОСТЬ",
  ["RMB"] = "ПКМ",
  ["SAFE"] = "БЕЗОПАСНО",
  ["SAFE · LIVE %s AGO"] = "БЕЗОПАСНО · ВЖИВУЮ %s НАЗАД",
  ["SELLS PER DAY"] = "ПРОДАЖ В ДЕНЬ",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "Самый дешёвый стоит %s. Выгодно только дешевле %s — это %d%% от цены на аукционе %s.",
  ["The cheapest costs %s. It's a deal only under %s."] =
    "Самый дешёвый стоит %s. Выгодно только дешевле %s.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "Самый дешёвый стоит %s. Выгодно только дешевле %s; торговец платит %s.",
  ["VENDOR PAYS"] = "ТОРГОВЕЦ ПЛАТИТ",
  ["WATCHING"] = "ОТСЛЕЖИВАЕТСЯ",
  ["WON'T BUY"] = "НЕ ПОКУПАТЬ",
  ["YOU PAY"] = "ВЫ ПЛАТИТЕ",
  ["YOUR CALL"] = "РЕШАТЬ ВАМ",
  ["You make"] = "Вы получите",
  ["You make about"] = "Вы получите около",
  ["cheapest %s"] = "дешевле всего %s",
  ["limit %s"] = "лимит %s",
  ["open details"] = "открыть подробности",
  ["resale speed unknown"] = "скорость перепродажи неизвестна",
  ["stop watching"] = "перестать следить",
  ["try it on"] = "примерить",
  ["unknown"] = "неизвестно",
  ["vendor %s"] = "торговец %s",
  ["watch it"] = "следить",
  ["your limit %s"] = "ваш лимит %s",
  ["your limit %s · nothing under it"] = "ваш лимит %s · ниже ничего",
  ["ALL"] = "ВСЁ",
  ["ALL %s"] = "ВСЕ %s",
  ["CHEAPEST LISTINGS"] = "САМЫЕ ДЕШЁВЫЕ ЛОТЫ",
  ["COMMODITY"] = "ТОВАР",
  ["COMMODITY · %s LISTED"] = "ТОВАР · %s ВЫСТАВЛЕНО",
  ["HIDE ITEM"] = "СКРЫТЬ",
  ["HIDE THIS ITEM"] = "СКРЫТЬ ЭТОТ ПРЕДМЕТ",
  ["ITEM · %s LISTED"] = "ПРЕДМЕТ · %s ВЫСТАВЛЕНО",
  ["SHOW THIS ITEM AGAIN"] = "СНОВА ПОКАЗЫВАТЬ",
  ["STOP WATCHING"] = "ПЕРЕСТАТЬ СЛЕДИТЬ",
  ["WATCH FOR UNDER %s"] = "ЖДАТЬ ДЕШЕВЛЕ %s",
  ["WATCH THIS ITEM"] = "СЛЕДИТЬ ЗА ПРЕДМЕТОМ",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "Отметить все",
  ["Untick all"] = "Снять все отметки",
  ["Tick the flips to buy"] = "Отметьте, что купить",
  ["ADD %d TO BUY"] =
    "ДОБАВИТЬ %d В BUY",
  ["herbs, ore, potions"] = "травы, руда, зелья",
  ["gear, pets, recipes"] = "снаряжение, питомцы, рецепты",
  ["buy there, sell here"] = "купить там, продать здесь",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "АУКЦИОННЫЙ ДОМ ЧЕРНОВОДЬЯ · ПИРАТСКАЯ БУХТА, ПРИБАМБАССК, КРУГОВЗОР",
  ["Blackwater flips"] =
    "Перепродажа из Черноводья",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "Черноводье: что нейтральный аукцион в Пиратской Бухте, Прибамбасске и Круговзоре продаёт дешевле, чем аукцион вашей фракции. Купите там, выставьте дома.",
  ["BLACKWATER"] =
    "ЧЕРНОВОДЬЕ",
  ["SELLS FOR"] =
    "УХОДИТ ЗА",
  ["now from %s"] =
    "сейчас от %s",
  ["none listed now"] =
    "сейчас нет лотов",
  ["home buys about %s a day"] =
    "дома берут около %s в день",
  ["%d ticked"] =
    "Отмечено: %d",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "после 5%% комиссии, по цене, за которую каждый предмет дома правда покупают",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "Цены Черноводья на %s. Самые новые загрузит /reload.",
  ["Your scan of Blackwater, %s ago."] =
    "Ваш скан Черноводья, %s назад.",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "Скан Черноводья прервался и не сохранён. Ему нужно около 20 секунд с открытым окном GoldCap.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "Ваш скан Черноводья, %s назад: новых %d, раскуплено %d с %s.",
  ["Home prices up to %s old"] =
    "Цены дома не старше %s",
  ["for %d, after the 5%% cut"] =
    "за %d шт., после 5%% комиссии",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "Только %d: дома берут около %s в день, и продаёте не только вы.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "Только %d: под один предмет GoldCap занимает не больше %d ячеек в сумках.",
  ["AT BLACKWATER"] =
    "В ЧЕРНОВОДЬЕ",
  ["Pay at most"] =
    "Платите не больше",
  ["You spend"] =
    "Вы потратите",
  ["AT HOME"] =
    "ДОМА",
  ["Cheapest now"] =
    "Самый дешёвый",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "Этой доске нужны цены, за которые вещи дома правда продаются. Их присылает goldcap.gg через GoldCap Companion.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "Цен Черноводья пока нет. Их привезёт Companion с goldcap.gg: введите /reload после его следующей синхронизации.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "Сейчас в Черноводье нет ничего, что стоит везти домой.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "Это Черноводье, нейтральный аукцион. GoldCap читает его для доски ЧЕРНОВОДЬЕ и держит отдельно от цен вашей фракции.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "Цены получены %s назад. Новые привезёт Companion с goldcap.gg.",
  ["to buy it all: %s"] =
    "купить всё: %s",
  ["They go to BUY as the list %s"] =
    "Попадут в BUY списком «%s»",
  ["YOU MAKE"] =
    "ПРИБЫЛЬ",
  ["YOU SPEND"] =
    "ВЫ ПОТРАТИТЕ",
  ["Sells from %d%% of listings"] =
    "Продаётся %d%% лотов",
  ["%d%% of listings sell"] =
    "%d%% лотов продаётся",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS не показывает предметы ниже этого качества, если они просто дешёвые. Ниже цены торговца, ваша цена, группа, на которую вы подписаны, и закреплённые предметы показываются по-прежнему.",
  ["Poor"] = "Низкое",
  ["Common"] = "Обычное",
  ["Uncommon"] = "Необычное",
  ["Rare"] = "Редкое",
  ["Epic"] = "Эпическое",
  ["You already hold %d"] = "У вас уже есть: %d",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "сделки: %s",
  ["%s items"] = "предметы: %s",
  ["Your prices: %s"] = "Ваши цены: %s",
  ["batch %s of %s"] = "пакет %s из %s",
  ["next round in %s s"] = "новый круг через %s с",
  ["Without a proven price too"] =
    "И без проверенной цены",
  ["Estimated from other markets"] =
    "Оценка по другим рынкам",
  ["No estimate"] =
    "Без оценки",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "Около %s по %d продажам: %d здесь, %d %s, %d на других серверах",
  ["About %s from %d sales: %d here, %d %s"] =
    "Около %s по %d продажам: %d здесь, %d %s",
  ["About %s from %d sales on other servers"] =
    "Около %s по %d продажам на других серверах",
  ["About %s from %s's sales"] =
    "Около %s по продажам фракции %s",
  ["about +%s"] =
    "около +%s",
  ["%d here at %s"] =
    "%d здесь по %s",
  ["%d listed here, none sold this week"] =
    "%d выставлено здесь, за неделю ни одного не продано",
  ["Not seen on your auction house"] =
    "Не замечен на вашем аукционе",
  ["At today's cheapest lot %s: %s"] =
    "По самому дешёвому лоту сегодня %s: %s",
  ["Sold %d times: %s"] =
    "Продано %d раз: %s",
  ["Sells for %s in %s"] =
    "Продаётся за %s в %s",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "Если не продастся: распыление около %s, торговцу %s",
  ["If it does not sell: vendor %s"] =
    "Если не продастся: торговцу %s",
  ["Alliance"] =
    "Альянс",
  ["Horde"] =
    "Орда",
  ["Your version (%d) sold %d times this week, about %s"] =
    "Ваша версия (%d) продана %d раз за неделю, около %s",
  ["Your version sold %d times this week, about %s"] =
    "Ваша версия продана %d раз за неделю, около %s",
  ["Your version (%d) did not sell this week"] =
    "Ваша версия (%d) не продавалась на этой неделе",
  ["Your version did not sell this week"] =
    "Ваша версия не продавалась на этой неделе",
  ["The game did not say which version you make"] =
    "Игра не сказала, какую версию вы сделаете",
  ["No sales this week"] =
    "Продаж на этой неделе не было",
  ["Sale prices by version come with the Companion"] =
    "Цены продаж по версиям приходят через Companion",
  ["Quality %d (%d) sells for %s"] =
    "Качество %d (%d) продаётся за %s",
  ["Quality %d sells for %s"] =
    "Качество %d продаётся за %s",
  ["Sold %d times this week, item level %d"] =
    "Продано %d раз за неделю, уровень предмета %d",
  ["Sold %d times this week"] =
    "Продано %d раз за неделю",
  ["Sold for"] =
    "Продано за",
  ["%d sales this week, item level %d"] =
    "%d продаж за неделю, уровень предмета %d",
  ["Sold %d times this week, about %s"] =
    "Продано %d раз за неделю, около %s",
  ["This version (%d) did not sell this week"] =
    "Эта версия (%d) не продавалась на этой неделе",
  ["Listed across the region, every version"] =
    "Выставлено по региону, все версии",
  ["Version %s"] =
    "Версия %s",
  ["Auction house deals, selling and your gold in one window."] =
    "Сделки на аукционе, продажи и ваше золото в одном окне.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "Настройки GoldCap находятся в его собственном окне, и кнопки ниже открывают его. Команда /gc sniper тоже открывает и закрывает это окно.",
  ["Open GoldCap"] =
    "Открыть GoldCap",
  ["Not bound"] =
    "Не назначена",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "Изменить их можно в назначении клавиш игры, в разделе GoldCap.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "ниже обычной цены, SELL выставит за %s. Нажмите «Купить»",
  ["buy at %s or less, usual price %s"] = "покупать до %s, обычная цена %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "Купить за %s или меньше: стратегия goldcap.gg «Синие и фиолетовые вещи» покупает эту вещь ниже её обычной цены %s, по одной за раз, а SELL выставляет её на 24 часа. Эта покупка приносит примерно %s после комиссии 5%% и залога.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "выставляется в SELL за %s на 24 часа, за вычетом 5%% комиссии и залога",
  ["held %d of %d days"] = "держите %d из %d дн.",
  ["held %d days: sell it at market"] = "держите %d дн.: продайте по рынку",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "НОВОЕ",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "Клик: сначала самые новые строки, по времени, когда каждая появилась на доске. Ещё клик: обычный порядок.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "НОВОЕ отмечает строку, которая появилась на доске после её первых строк за этот заход на аукцион, пока она не пробудет на экране минуту.",
  ["Nothing on the auction house fits %d%% of your gold yet."] =
    "На аукционе пока нет ничего, на что хватит %d%% вашего золота.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Веса характеристик для вашей специализации (%s) и уровня задаёт Forever Leveling BiS. Специализацию и веса меняйте в нём: /bis",
  ["%s Forever Leveling BiS score"] = "%s к оценке Forever Leveling BiS",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS на этот раз не оценил ваше снаряжение, поэтому, пока он не ответит, действуют веса GoldCap.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "Всё равно купить",
  ["%d past your limit, the dearest at %s."] = "%d шт. сверх вашего лимита, самая дорогая по %s.",
  ["Past your limit. Click %s to buy."] = "Сверх вашего лимита. Нажмите «%s», чтобы купить.",
  ["Set the amount to every unit up to %s: %s."] = "Поставить количество: всё до %s, %s шт.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "После покупки следующий лот по %s. Если выставить на медяк дешевле, эти %d принесут %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "ПРОДАЖИ",
  ["under 1 a day"] = "меньше 1 в день",
  ["~%s a day"] = "~%s в день",
  ["%d%% of lots sell"] = "уходит %d%% лотов",
  ["%s up"] = "выставлено %s",
  ["THE PRICE"] = "ЦЕНА",
  ["HOW IT SELLS"] = "КАК ПРОДАЁТСЯ",
  ["LAST 7 DAYS"] = "ПОСЛЕДНИЕ 7 ДНЕЙ",
  ["your price: above every day"] = "ваша цена: выше всех дней",
  ["your price: below every day"] = "ваша цена: ниже всех дней",
  ["your price: at or below every day"] = "ваша цена: не выше ни одного дня",
  ["your price: above %d of %d days"] = "ваша цена: выше %d из %d дней",
  ["Green: that day it sold for your price or more."] = "Зелёный: в тот день продавали по вашей цене или дороже.",
  ["off the scale"] = "вне шкалы",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "Намного выше всех остальных дней: скорее всего истёкшие лоты, а не продажи. На линию не попадает.",
  ["steady"] = "цена ровная",
  ["up %d%%"] = "выросла на %d%%",
  ["down %d%%"] = "упала на %d%%",
  ["sold for %s"] = "продавалась за %s",
  ["no sales"] = "продаж не было",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "Зелёный: цена того дня покрывает этот лот и 5% аукциона.",
  ["This version sells for"] = "Эта версия продаётся за",
  ["Sells for"] = "Продаётся за",
  ["each"] = "за штуку",
  ["half of its %s sales this week went higher"] = "половина из %s продаж за неделю дороже",
  ["its one sale this week"] = "единственная продажа за неделю",
  ["%s (any)"] = "%s (любые)",
  ["every version, middle of the week"] = "все версии, середина недели",
  ["A vendor pays"] = "Торговец даст",
  ["if it does not sell"] = "если не продастся",
  ["Sold this week"] = "Продано за неделю",
  ["Sold in %d days"] = "Продано за %d дн.",
  ["Listings that sell"] = "Лоты, что продаются",
  ["Listed now"] = "Выставлено сейчас",
  ["this is the only one"] = "только этот",
  ["this one is the cheapest"] = "этот самый дешёвый",
  ["%s listed across all versions"] = "%s во всех версиях",
  ["requires %d"] = "требуется уровень %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "Золото в час считает монеты и предметы по цене торговца.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "Золото в час считает монеты и предметы по цене аукциона после комиссии.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "Золото в час считает монеты и каждый предмет по лучшей цене из торговца и аукциона.",
  ["Farming now: %s, %s an hour."] =
    "Фарм идёт: %s, %s в час.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "Фарм идёт: %s. Золото в час появится после 5 минут фарма.",
  ["Last farm: %s, %s an hour."] =
    "Последний фарм: %s, %s в час.",
  ["Last farm: %s, too short for gold an hour."] =
    "Последний фарм: %s, слишком коротко для золота в час.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "Монеты %s. Предметы: %s у торговца, %s на аукционе после комиссии.",
  ["%d items have no AH price yet: scan the auction house."] =
    "Предметов без цены аукциона: %d. Просканируйте аукцион.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "Лучшая добыча: %s.",
  ["Where: %s."] =
    "Где: %s.",
  ["Type /gc farm reset to start a new session."] =
    "Введите /gc farm reset, чтобы начать новую сессию.",
  ["The next loot starts a new farm session."] =
    "Следующая добыча начнёт новую сессию фарма.",
  ["No farm session yet: your next loot starts one."] =
    "Сессии фарма ещё нет: её начнёт ваша следующая добыча.",
  ["LOOT"] =
    "ДОБЫЧА",
  ["On the AH after its cut"] =
    "На аукционе после комиссии",
  ["FARMING NOW"] =
    "ФАРМ ИДЁТ",
  ["LAST FARM"] =
    "ПОСЛЕДНИЙ ФАРМ",
  ["%s an hour"] =
    "%s в час",
  ["%s in %s"] =
    "%s за %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "%s пока: золото в час после 5 минут",
  ["Time farmed"] =
    "Время фарма",
  ["Coin"] =
    "Монеты",
  ["Items at a vendor"] =
    "Предметы у торговца",
  ["Items on the AH after its cut"] =
    "Предметы на аукционе после комиссии",
  ["Gold an hour"] =
    "Золото в час",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "Сколько минимум должна стоить одна штука у торговца или на аукционе после комиссии, чтобы показать карточку. Вводите как 50s или 1g.",
  ["AH"] =
    "АУКЦИОН",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "Каждый предмет по лучшей цене из торговца и аукциона после комиссии, по цене торговца или по цене аукциона после комиссии. Монеты считаются всегда.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "ваш фарм: вкладка FARM, mini для окна поверх игры, reset, чтобы начать заново",
  ["Farm window"] =
    "Окно фарма",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "Маленькое окно поверх игры с золотом в час, пока вы фармите. Перетащите его куда удобно; + на нём показывает больше. Включить или выключить его можно и командой /gc farm mini.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "Окно фарма скрыто. Вернуть его: /gc farm mini или кнопка у миникарты.",
  ["%s earned"] =
    "заработано %s",
  ["Paused"] =
    "Пауза",
  ["Bags"] =
    "Сумки",
  ["%d free"] =
    "свободно: %d",
  ["Bags full"] =
    "Сумки полны",
  ["Open FARM"] =
    "Открыть FARM",
  ["Show more"] =
    "Показать больше",
  ["Show less"] =
    "Показать меньше",
  ["Hide"] =
    "Скрыть",
  ["About your usual %s"] =
    "Как обычно (%s)",
  ["%d%% over your usual %s"] =
    "на %d%% больше обычного (%s)",
  ["%d%% under your usual %s"] =
    "на %d%% меньше обычного (%s)",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "Перенести из TSM",
  ["TSM profile: %s"] =
    "Профиль TSM: %s",
  ["Change profile"] =
    "Другой профиль",
  ["Groups"] =
    "Группы",
  ["Items"] =
    "Предметы",
  ["Operations"] =
    "Операции",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "Каждая группа станет списком BUY. Каждый предмет переносится с количеством пополнения из операции «Покупки» и с максимальной ценой из «Покупок» или «Снайпера»: это самое большее, что GoldCap за него заплатит.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "Списки с прошлого переноса: %d. Они обновятся, а не создадутся заново.",
  ["Can't be moved: %d"] =
    "Нельзя перенести: %d",
  ["Battle pets: %d"] =
    "Боевые питомцы: %d",
  ["Items GoldCap cannot read: %d"] =
    "Предметы, которые GoldCap не может прочитать: %d",
  ["Crafting operations: %d"] =
    "Операции «Крафт»: %d",
  ["Mailing operations: %d"] =
    "Операции «Отправка»: %d",
  ["Vendoring operations: %d"] =
    "Операции «Продажа торговцу»: %d",
  ["Warehousing operations: %d"] =
    "Операции «Складирование»: %d",
  ["Other TSM operations: %d"] =
    "Другие операции TSM: %d",
  ["Auctioning operations after the first in a group: %d"] =
    "Операции «Аукцион» после первой в группе: %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "Минимальные цены «Аукциона», заданные формулой: %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap также сохраняет копию ваших групп и настроек «Аукциона» для goldcap.gg. Она запишется при следующем /reload.",
  ["Make BUY lists"] =
    "Создать списки BUY",
  ["Asking TSM for prices: %d of %d"] =
    "Запрашиваем цены у TSM: %d из %d",
  ["BUY lists made: %d"] =
    "Создано списков BUY: %d",
  ["BUY lists updated: %d"] =
    "Обновлено списков BUY: %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "Предметы без цены в TSM: %d. Для них BUY берёт свой потолок цены.",
  ["TSM is not loaded."] =
    "TSM не загружен.",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM ещё не загрузился. Попробуйте чуть позже.",
  ["This TSM profile has no groups with items."] =
    "В этом профиле TSM нет групп с предметами.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "Исцеление от ваших заклинаний",
  ["Ranged attack power from Equip lines"] = "Сила атаки дальнего боя из строк «Если на персонаже:»",
  ["Attack power in cat and bear forms"] = "Сила атаки в облике кошки и медведя",
  ["Chance to crit with melee and ranged attacks"] = "Шанс крита в ближнем и дальнем бою",
  ["Chance to hit with melee and ranged attacks"] = "Шанс попадания в ближнем и дальнем бою",
  ["Chance to crit with spells"] = "Шанс крита заклинаниями",
  ["Chance to hit with spells"] = "Шанс попадания заклинаниями",
  ["Mana every 5 seconds, even while casting"] = "Мана каждые 5 секунд, даже во время чтения заклинаний",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] =
    "Меньше пропущенных ударов и критов, больше уклонений, парирований и блоков",
  ["Chance to dodge an attack"] = "Шанс уклониться от атаки",
  ["Chance to parry an attack"] = "Шанс парировать атаку",
  ["Chance to block with a shield"] = "Шанс заблокировать щитом",
  ["Damage a shield block stops"] = "Урон, который останавливает блок щитом",
  ["Damage of spells of this school only"] = "Урон только от заклинаний этой школы",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "ближний бой",
  ["ranged"] = "дальний бой",
  ["caster"] = "заклинатель",
  ["healer"] = "лекарь",
  ["tank"] = "танк",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Эти веса берутся из вашего персонажа и его специализации, %s, как %s. Они меняются, когда он растёт в уровне, меняет снаряжение или тратит очки талантов. Измените число, и ваше останется до сброса.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Эти веса берутся из вашего персонажа, как %s. Они меняются, когда он растёт в уровне, меняет снаряжение или тратит очки талантов. Измените число, и ваше останется до сброса.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "Снаряжение оценивается для %s, как %s, по вашему выбору.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "Снаряжение оценивается для %s, как %s: очки талантов ещё не потрачены.",
  ["Weighing gear for %s, as %s, from your talents."] =
    "Снаряжение оценивается для %s, как %s, по вашим талантам.",
  ["Unknown spec %s. Use one of: %s"] = "Неизвестная специализация %s. Используйте одну из: %s",
  ["Unknown role %s. Use one of: %s"] = "Неизвестная роль %s. Используйте одну из: %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "Сохранённых весов пока нет. Сохраните эти: /gc weights save <имя>",
  ["Saved weights: %s"] = "Сохранённые веса: %s",
  ["Saved these weights as %s."] = "Эти веса сохранены как %s.",
  ["No saved weights named %s."] = "Нет сохранённых весов с именем %s.",
  ["Using your weights %s."] = "Используются ваши веса %s.",
  ["%d of %d slots"] = "Слотов: %d из %d",
  ["%d upgrades for %s"] = "Улучшений: %d за %s",
  ["%s left of the budget"] = "Осталось от бюджета: %s",
  ["%s over the budget"] = "Сверх бюджета: %s",
  ["%s points"] = "%s очк.",
  ["Add %d to BUY list"] = "Добавить %d в список BUY",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "Добавить в список BUY: кладёт в список самый сильный набор, который оплачивает ваш бюджет. Процент вверху задаёт, какую часть вашего золота можно потратить.",
  ["Already yours: equip it, it costs nothing."] = "Уже ваше: наденьте, это ничего не стоит.",
  ["Best set for your gold"] = "Лучший набор на ваше золото",
  ["Your set"] = "Ваш набор",
  ["Better ones need level %d: %d levels to go."] = "Лучшие требуют уровня %d: осталось уровней: %d.",
  ["Better ones need level %d: one level to go."] = "Лучшие требуют уровня %d: остался один уровень.",
  ["Costs more than your budget."] = "Дороже вашего бюджета.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "Каждый слот заполняется, когда взвешена его группа, по нескольку миллисекунд за кадр. Играйте дальше: ничего не зависает, а закрытие HERO останавливает взвешивание.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "Все улучшения здесь дороже вашего бюджета: самое дешёвое стоит %s.",
  ["Fits your budget, but the set spends it on stronger buys."] = "Укладывается в бюджет, но набор тратит его на более сильные покупки.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap не учитывает эффекты аксессуаров, рубашек и гербовых накидок.",
  ["In the best set for your gold."] = "В лучшем наборе на ваше золото.",
  ["In your bags:"] = "В сумках:",
  ["On your BUY list"] = "В вашем списке BUY",
  ["On your BUY list, not a pick now"] = "В вашем списке BUY, но уже не выбор",
  ["One upgrade for %s"] = "Одно улучшение за %s",
  ["Over budget"] = "Сверх бюджета",
  ["Points"] = "Очки",
  ["Score"] = "Оценка",
  ["Slot"] = "Слот",
  ["Still weighing this slot."] = "Этот слот ещё взвешивается.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "Полоса показывает, что надето в каждом слоте. Число под слотом: на аукционе есть что-то лучше. Наведите на слот, чтобы узнать, почему там ничего нет.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "Отметьте строку, чтобы добавить её в список Улучшения, снимите отметку, чтобы убрать. Звезда: выбор GoldCap.",
  ["Weighing the auction house"] = "Взвешиваем аукцион",
  ["You wear a two-hander, so the off hand stays empty."] = "У вас двуручное оружие, поэтому левая рука остаётся пустой.",
  ["You wear → best buy"] = "Надето → лучшая покупка",
  ["Your DPS %s → %s (+%d%%)"] = "Ваш DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "Выбор для правой руки: двуручное оружие.",
  ["lvl %d"] = "ур. %d",
  ["up to %s of %s"] = "до %s из %s",
  ["Equip"] = "Надеть",
  ["You cannot change gear in combat."] = "В бою нельзя менять экипировку.",
  ["%d points"] = "Очков: %d",
  ["1 point"] = "1 очко",
  ["HERO looks for"] = "HERO ищет",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "Надето",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "Заменяет %s",
  ["Empty slot"] = "Пустой слот",
  ["Best set"] = "Лучший набор",
  ["Click the row for other choices"] = "Щёлкните строку: другие варианты",
  ["Shift: full tooltips"] = "Shift: полные подсказки",
  ["%d more"] = "ещё %d",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "Всё ваше снаряжение",
  ["Each stat now and with the set on"] = "Каждая характеристика сейчас и с набором",
  ["What the gear itself gives, without talents and buffs."] = "Только то, что даёт само снаряжение, без талантов и баффов.",
  ["%d more stats"] = "ещё характеристик: %d",
  ["1 more stat"] = "ещё одна характеристика",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "Готово",
  ["Your pick"] = "Ваш выбор",
  ["Level %d"] = "Уровень %d",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "В список BUY идёт одна вещь на ячейку. Щёлкните отмеченную, чтобы убрать: %s.",
  ["All of them on your BUY list"] = "Все уже в списке BUY",
  ["One of them on your BUY list for %s"] = "Одно из них в списке BUY за %s",
  ["%d of them on your BUY list for %s"] = "Из них в списке BUY: %d за %s",
  ["Your choice for this slot."] = "Ваш выбор для этого слота.",
  ["For later: the set buys only what you can wear at your level."] = "На потом: набор берёт только то, что можно надеть на вашем уровне.",
  ["Another choice for this slot."] = "Другой вариант для этого слота.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "Только что",
  ["%s ago"] =
    "%s назад",
  ["shows after %d min"] =
    "появится через %d мин",
  ["in %d min"] =
    "через %d мин",
  ["under %d min"] =
    "меньше %d мин",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "Карточка добычи появляется для предмета ценой от %s или редкого качества и выше.",
  ["Loot cards are off."] =
    "Карточки добычи выключены.",
  ["farming for %s"] =
    "фарм идёт %s",
  ["New session"] =
    "Новая сессия",
  ["looted"] =
    "собрано",
  ["if you sell it all there"] =
    "если продать всё там",
  ["Items on the AH"] =
    "Предметы на аукционе",
  ["after the AH's %d%% cut"] =
    "после комиссии аукциона %d%%",
  ["Best loot"] =
    "Лучшая добыча",
  ["Where"] =
    "Где",
  ["No items with a price yet."] =
    "Пока нет предметов с ценой.",
  ["Sells better on the AH"] =
    "Выгоднее на аукционе",
  ["Sells better at a vendor"] =
    "Выгоднее у торговца",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "Золото в час, лучшая добыча и места фарма появятся здесь, пока вы фармите.",
  ["When"] =
    "Когда",
  ["Time"] =
    "Время",
  ["Earned"] =
    "Заработано",
  ["Last sessions"] =
    "Последние сессии",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "Сессия заканчивается после десяти минут без добычи, при выходе из игры или по кнопке Новая сессия. Хранятся последние десять.",
  ["No finished sessions yet."] =
    "Завершённых сессий пока нет.",
  ["Nothing farmed yet"] =
    "Пока ничего не нафармлено",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "Подберите любую добычу, и сессия начнётся сама. Здесь будут золото в час, ваша лучшая добыча, где вы фармили и ваши последние десять сессий.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "Уже нет: кто-то купил раньше, или на аукционе его больше нет",
  ["Weapons"] =
    "Оружие",
  ["Cloth"] =
    "Ткань",
  ["Leather"] =
    "Кожа",
  ["Mail"] =
    "Кольчуга",
  ["Plate and other armor"] =
    "Латы и прочая броня",
  ["Recipes"] =
    "Рецепты",
  ["Pets"] =
    "Питомцы",
  ["Other items"] =
    "Прочее",
  ["All items"] =
    "Все предметы",
  ["%d kinds"] =
    "Типов: %d",
  ["Show on ITEMS"] =
    "Показывать на ПРЕДМЕТАХ",
  ["Show everything"] =
    "Показывать всё",
  ["Min profit per item"] =
    "Мин. прибыль с предмета",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "Здесь же выбирается наименьшая прибыль с предмета. Сейчас: %s.",
  ["Show deals from %s"] =
    "Показать сделки от %s",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "Ставит минимум прибыли этой доски на %s. Изменить его можно в любой момент в настройках.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "Выберите, что показывает доска ПРЕДМЕТЫ. Между сканами снайпер читает только отмеченные оружие и броню, поэтому сделки по ним находятся быстрее. Рецепты, питомцы и прочие предметы по-прежнему приходят из полного скана раз в 15 минут: снятая галочка их только прячет. Закреплённые предметы видны всегда.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "Показывать и покупать сделку, только если она хотя бы настолько ниже рынка. Ниже цены торговца, ваша цена, группа, за которой вы следите, и закреплённые предметы показываются всегда. 0 значит любая скидка.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "Никогда не тратить на одну покупку больше этой суммы. Клавиша DEALS никогда не покупает дороже. 0 значит без лимита.",
  ["%d sold"] = "продано %d",
  ["%d unsold"] = "не продано %d",
  ["%d up now"] = "сейчас на аукционе %d",
  ["Listed once: %s."] = "Выставлялось один раз: %s.",
  ["Listed %d times: %s."] = "Выставлялось раз: %d. Из них %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "Большой риск: одна покупка может занять до %d%% вашего золота. Если она не продастся, это золото застрянет.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "Ваши статы: %s",
  ["Your DPS %s → %s (-%d%%)"] = "Ваш DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "Что нужно моему спеку",
  ["Stats I pick"] = "Статы, которые выберу я",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO тратит ваше золото так, чтобы выбранных статов было как можно больше. Остальное не считается.",
  ["More stats"] = "Ещё статы",
  ["Fewer stats"] = "Меньше статов",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "Выберите хотя бы один. До этого HERO ищет то, что нужно вашему спеку.",
  ["Your weapon gives way only to one that hits about as hard."] =
    "Ваше оружие уступит место только тому, которое бьёт примерно так же сильно.",
  ["What matters more"] = "Что важнее",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "При ×1 выбранные статы важны одинаково. При ×2 стат для HERO вдвое важнее.",
  ["The list changes as you click"] = "Список меняется с каждым щелчком",
  ["Not an upgrade: none of the stats you picked"] = "Не улучшение: нет ни одного из выбранных вами статов",
  ["Your DPS"] = "Ваш DPS",
  ["HERO now looks for: %s"] = "Теперь HERO ищет: %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] =
    "Назовите нужные статы, например /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "Цена снижена",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "Возвратов без продажи подряд: %d. На этой неделе игроки платили за него около %s, поэтому ВЫСТАВИТЬ ставит %s вместо %s.",
  ["Type your own price to change it."] = "Впишите свою цену, если хотите другую.",
  ["Lower the price of gear that keeps coming back"] = "Снижать цену вещей, которые возвращаются",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "Когда вещь с припиской вроде «медведя» раз за разом возвращается без продажи, а стоит намного дороже, чем игроки платили за неё на этой неделе, ВЫСТАВИТЬ ставит цену ниже, но не меньше того, во что она вам обошлась. Нужен GoldCap Companion.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "КУПЛЕНО ЗА",
  ["TIME LEFT"] = "ОСТАЛОСЬ",
  ["CHEAPEST"] = "ДЕШЕВЛЕ ВСЕХ",
  ["HELD BACK %d"] = "ПРИДЕРЖАНО %d",
  ["POST passes these by. Click one to post it yourself."] = "ВЫСТАВИТЬ их пропускает. Щёлкните, чтобы выставить вручную.",
  ["How often it sells"] = "Как часто продаётся",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "Сколько из недавно закончившихся лотов этого предмета продались, по данным goldcap.gg. Прочерк значит, что закончилось слишком мало лотов.",
  ["Time left"] = "Осталось времени",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "Сколько осталось до конца первого из ваших лотов этого предмета. Непроданный лот вернётся по почте, а его залог пропадёт.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "ПОЛУЧИТЕ минус то, что вы заплатили за этот товар. Видно, только пока GoldCap знает, сколько вы заплатили за весь товар.",
  ["%d min"] = "%d мин",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] =
    "При 0 показываются все сделки, даже с самой маленькой скидкой.",
  ["A whole stack earns at least"] = "Вся стопка приносит не меньше",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "Как только на КУПИТЬ появится молния. Если выключено, сначала открывается окно подтверждения.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "При 0 считается любой перебив. Лоты намного дешевле своей цены попадают в очередь на снятие всегда.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "У торговца: предметы, за которые торговец платит столько же, сколько дал бы аукцион.",
  ["Auction"] = "Аукцион",
  ["BUY buys in one click"] = "КУПИТЬ в один клик",
  ["Beside the game's own windows"] = "Рядом с окнами игры",
  ["Best"] = "Выгоднее",
  ["Best takes the vendor or the auction house, whichever pays more."] =
    "«Выгоднее»: торговец или аукцион, смотря кто платит больше.",
  ["By the stats that matter for you on the HERO tab."] =
    "По характеристикам, которые важны для вас во вкладке HERO.",
  ["Cancel when undercut by more than"] = "Снимать, если перебили больше чем на",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "Лоты дешевле вашей цены, в часах обычных продаж. Если больше, сделка отклоняется.",
  ["Count what you loot at"] = "Как считать добычу",
  ["Deals"] = "Сделки",
  ["Drag it anywhere on the screen."] = "Перетащите его в любое место экрана.",
  ["Each item takes"] = "Строк на предмет",
  ["Each material with its price and its chance."] = "Каждый материал с его ценой и шансом.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "Каждый поворот колеса над окном покупки нажимает его главную кнопку: Проверка, Купить или Подтвердить.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "Для товаров, которые продаются стопками. Если они продаются медленно, GoldCap берёт меньше.",
  ["For items that have no time of their own."] = "Для предметов, у которых нет своего срока.",
  ["For one item. Rare and better items always show."] =
    "За один предмет. Редкие и лучше показываются всегда.",
  ["From 90 to 130."] = "От 90 до 130.",
  ["From this price"] = "Начиная с цены",
  ["Gold"] = "Золото",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap выбирает цену, по которой продаётся. «Сравнять» берёт цену самого дешёвого лота, «Ниже» ставит чуть ниже неё.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "Помогает разделу «Где фармить» на goldcap.gg. Имя персонажа никогда не отправляется.",
  ["Herbs, ore, cloth, potions and other goods."] = "Травы, руда, ткань, зелья и другие товары.",
  ["Highest price to pay"] = "Наибольшая цена покупки",
  ["Hours a wall may take to sell"] = "Сколько часов может продаваться стена",
  ["How GoldCap looks"] = "Как выглядит GoldCap",
  ["How long"] = "Срок",
  ["How many items in your bags fetch more on the auction house."] =
    "Сколько предметов в сумках стоят на аукционе дороже.",
  ["In 24 hours. The price to sell at is then lowered."] = "За 24 часа. Тогда цена продажи занижается.",
  ["In a narrow window it is always two lines."] = "В узком окне всегда две строки.",
  ["In gold, after the auction house takes its cut."] = "В золоте, после комиссии аукциона.",
  ["In one buy, take at most"] = "За одну покупку не больше",
  ["In the last 24 hours. A falling price may keep falling."] =
    "За последние 24 часа. Падающая цена может падать и дальше.",
  ["It earns at least"] = "Приносит не меньше",
  ["It is cheaper than usual by"] = "Дешевле обычного на",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "Она появляется с ценой и играет ваш звук сделки. Щёлкните по ней, чтобы закрыть.",
  ["It then follows the game's master volume."] = "Тогда он следует общей громкости игры.",
  ["Items you chose to keep"] = "Предметы, которые вы решили оставить",
  ["Its profit is at least"] = "Прибыль не меньше",
  ["Its quality is at least"] = "Качество не ниже",
  ["Leave it empty for no limit."] = "Оставьте пустым, чтобы не ограничивать.",
  ["Loot and farm"] = "Добыча и фарм",
  ["Match"] = "Сравнять",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "Никогда не ниже того, что вы за неё заплатили. Нужен GoldCap Companion.",
  ["Nine to choose from. Changes after a reload."] = "На выбор девять. Меняется после перезагрузки.",
  ["Of the gold on you."] = "От золота, которое у вас с собой.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "От обычной цены. При 130% строка может стоить до 30% дороже, а остальное ждёт.",
  ["Of what you pay for it."] = "От суммы, которую вы платите.",
  ["On average, at today's prices."] = "В среднем, по сегодняшним ценам.",
  ["On the BUY tab"] = "Во вкладке BUY",
  ["On the DEALS list"] = "В списке DEALS",
  ["One item earns at least"] = "Один предмет приносит не меньше",
  ["One line"] = "Одна строка",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "В одну строку помещается вдвое больше предметов. В две строки подробности стоят под названием.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "На шаг выше самого дешёвого, если по данным аукциона так продаётся не медленнее.",
  ["Open GoldCap too"] = "Открывать и GoldCap",
  ["Panel at professions"] = "Панель у окна профессии",
  ["Part of your gold"] = "Доля вашего золота",
  ["Pick one to hear it."] = "Выберите, чтобы послушать.",
  ["Play a sound"] = "Проигрывать звук",
  ["Play it even when sound effects are off"] = "Играть, даже если звуковые эффекты выключены",
  ["Posting"] = "Выставление",
  ["Purchases"] = "Покупки",
  ["Put it back"] = "Вернуть",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "Рядом с ОБНОВИТЬ появляется кнопка КОЛЕСО. Включите её, и каждый поворот колеса выставляет следующий предмет. При каждом открытии аукциона она снова выключена.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "Рядом со СКАН появляется кнопка КОЛЕСО. Включите её, и каждый поворот колеса покупает следующую сделку. При каждом открытии аукциона она снова выключена.",
  ["Puts it back in the middle, at its first size."] = "Возвращает его в центр экрана, к исходному размеру.",
  ["Risk checks"] = "Проверка риска",
  ["Saved as you change them"] = "Сохраняются сразу при изменении",
  ["Sell to vendor card"] = "Карточка «Продать торговцу»",
  ["Show a card"] = "Показывать карточку",
  ["Show a deal only if"] = "Показывать сделку, только если",
  ["Show under an item"] = "Показывать под предметом",
  ["Size and place of the window"] = "Размер и место окна",
  ["Skip it if the price fell by more than"] = "Пропустить, если цена упала больше чем на",
  ["Small window with your gold an hour"] = "Маленькое окно с золотом в час",
  ["So you can look away while AUTO works."] = "Чтобы можно было отвлечься, пока работает АВТО.",
  ["Start and sound"] = "Запуск и звук",
  ["Start looking for deals"] = "Сразу искать сделки",
  ["Starting price"] = "Стартовая цена",
  ["Stop at your own price"] = "Остановка на своей цене",
  ["Text size"] = "Размер текста",
  ["The Sell to vendor card leaves them out."] = "Карточка «Продать торговцу» их не показывает.",
  ["The list on SELL"] = "Список в SELL",
  ["The same as the game, or one of your own."] = "Такой же, как в игре, или свой.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "Обычная цена за 7 дней и сколько продаётся в день. Нужен GoldCap Companion.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "Чтобы нажимать клавишей, назначьте «DEALS: следующий шаг» в разделе GoldCap в назначении клавиш.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "Чтобы нажимать клавишей, назначьте «SELL: выставить следующий» в разделе GoldCap в назначении клавиш.",
  ["Tooltips"] = "Подсказки",
  ["Treat a rise as a spike above"] = "Считать рост скачком, если он больше",
  ["Turns AUTO on for you."] = "Включает АВТО за вас.",
  ["Two lines"] = "Две строки",
  ["Undercut"] = "Ниже",
  ["Units"] = "Штук",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "Оружие, доспехи, кольца, рецепты и питомцы. После комиссии аукциона.",
  ["What disenchanting it gives"] = "Что даёт распыление",
  ["What disenchanting it is worth"] = "Сколько стоит распыление",
  ["What is worth crafting, and your craft queue."] = "Что выгодно крафтить, и ваша очередь крафта.",
  ["What it sold for this week"] = "Почём продавался на этой неделе",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "Что продаётся реже раза за выставление или дважды вернулось, а также вещи вроде «медведя».",
  ["When a deal is found"] = "Когда найдена сделка",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "Когда лот доходит до цены, заданной вами на goldcap.gg, скан останавливается и открывается окно покупки.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "Если выключено, откройте его вкладкой GoldCap внизу окна аукциона или командой /gc sniper.",
  ["When you loot something valuable"] = "Когда вы подбираете ценное",
  ["When you open the auction house"] = "Когда вы открываете аукцион",
  ["When you post"] = "Когда вы выставляете",
  ["Whether it is better than what you wear"] = "Лучше ли это, чем надетое",
  ["Which sound"] = "Какой звук",
  ["While you farm"] = "Пока вы фармите",
  ["Window"] = "Окно",
  ["With %s on you, one buy costs up to %s."] = "У вас с собой %s, одна покупка стоит до %s.",
  ["Worse items still show when a vendor pays more than they cost."] =
    "Предметы похуже всё равно показываются, если торговец платит за них больше их цены.",
  ["no limit"] = "без лимита",
  ["Set back to %s"] = "Вернуть %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "Скрыто вашими настройками: %d. Это скидка, нужная сделке, или золото, которое может взять одна покупка.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "Эту покупку останавливает только доля золота, которую может взять одна покупка. Увеличьте количество, чтобы купить сверх неё.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "Эта покупка берёт %s вашего золота. Одна покупка может взять %s.",
  ["This buy costs %s. One buy may take %s."] = "Эта покупка стоит %s. Одна покупка может стоить %s.",
  ["Costs more than the gold one buy may take."] = "Стоит больше золота, чем может взять одна покупка.",
  ["price went up"] = "цена выросла",
  ["bought or repriced"] = "выкуплен или переставлен",
  ["under your minimum profit"] = "меньше вашей минимальной прибыли",
  ["you have enough of it"] = "у вас их достаточно",
  ["cheaper copies are up"] = "такие же есть дешевле",
  ["reading its market"] = "читаем его рынок",
  ["over your gold for one buy"] = "больше вашего золота на одну покупку",
  ["You already have as many of these as should sell soon. Sell those first."] =
    "У вас уже столько таких, сколько должно скоро продаться. Сначала продайте их.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "Сделки, которые проверка отклонила, тоже в списке, у каждой указана причина. Нажмите, чтобы снова их скрыть.",
  ["Click to see the deals the check refused, each with the reason."] =
    "Нажмите, чтобы увидеть сделки, которые проверка отклонила, с причиной у каждой.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "Отклонённые сделки остаются в списке, пока вверху горит %s. Нажмите на него, чтобы их скрыть.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "Нет записей об этом персонаже за последние %s: игра закрылась, не успев сохраниться, или вы играли на другом компьютере либо без GoldCap. У купленного тогда нет закупа в SELL. Игра сохраняет данные только при выходе из игры и после /reload, поэтому вводите /reload после закупки.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "У GoldCap нет записи об одной из последних сессий этого персонажа. Если вы купили предмет тогда, он не знает, сколько вы заплатили. Нажмите на предмет, затем на кнопку «%s».",
}
