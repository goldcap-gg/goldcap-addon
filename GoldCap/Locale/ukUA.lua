local _, GC = ...

-- Ukrainian. There is no Ukrainian WoW client and GetLocale() never returns ukUA, so this
-- language is reachable only through the picker in Settings -- which is why the picker exists.
-- Terminology follows the site's own wording where the site has it; the Cyrillic renders in the
-- addon's bundled font, which covers і, ї and ґ (checked against the font's cmap).
--
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.ukUA = {
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d по %s за штуку  (%s разом, %s комісія)%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion оновлює це сам: /goldcap companion.",
  [" · %d keys"] = " · ключів: %d",
  [" · below cost"] = " · нижче собівартості",
  [" · identity unresolved"] = " · позиція не впізнана",
  [" · stale %ds"] = " · застаріло %dс",
  [". Check again"] = ". Перевірте ще раз",
  ["%s · commands (/goldcap works too):"] =
    "%s · команди (можна й /goldcap):",
  ["open or close the GoldCap window"] =
    "відкрити або закрити вікно GoldCap",
  ["scan the auction house now"] =
    "сканувати аукціон зараз",
  ["find gear upgrades on the auction house"] =
    "знайти покращення спорядження на аукціоні",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "ваги характеристик для покращень, наприклад /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "скільки дадуть за сумки торговець і аукціон",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "золото на транспорт: задати ціну, наприклад /gc mount 100g, або clear, share",
  ["count what you loot: on, off or clear"] =
    "рахувати здобич: on, off або clear",
  ["disenchant your gear one press at a time"] =
    "розпилювати спорядження по одному натисканню",
  ["what to put in and take out of the Warband Bank"] =
    "що покласти в банк загону і що забрати з нього",
  ["your recent auction house sales"] =
    "ваші останні продажі на аукціоні",
  ["sales and buys over the last 24 hours"] =
    "продажі й покупки за останні 24 години",
  ["keep prices fresh with GoldCap Companion"] =
    "свіжі ціни через GoldCap Companion",
  ["paste prices copied from goldcap.gg"] =
    "вставити ціни, скопійовані з goldcap.gg",
  ["which prices GoldCap has and how old they are"] =
    "які ціни має GoldCap і наскільки вони давні",
  ["what GoldCap does, and how fresh your prices are"] =
    "що вміє GoldCap і наскільки свіжі ваші ціни",
  ["show or hide the GoldCap button by the minimap"] =
    "показати або сховати кнопку GoldCap біля мінікарти",
  ["move the window back to the middle of the screen"] =
    "повернути вікно в середину екрана",
  ["%d (whole lot)"] = "%d (увесь лот)",
  ["%d ahead of you"] = "%d попереду вас",
  ["%d at %s"] = "%d по %s",
  ["%d caps · %s"] = "%d стель · %s",
  ["%d days"] = "%d дн.",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "%d угод з останнього сканування. Натисніть «Скан», щоб оновити",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d відсіяно: важко перепродати або нижче вашого мінімального прибутку з купівлі",
  ["%d held back"] = "%d притримано",
  ["%d hidden: the live check refused them"] = "%d приховано: жива перевірка їх відхилила",
  ["%d hits"] = "знахідок: %d",
  ["%d lots, %s asked"] = "%d лотів, просять %s",
  ["%d of %d"] = "%d з %d",
  ["%d of %d at or under your cap"] = "%d з %d за вашою стелею або дешевше",
  ["%d of %d done"] = "готово %d з %d",
  ["%d prices in one request · books still loading"] = "%d цін одним запитом · стакани довантажуються",
  ["%d refused by live checks. Press %s above to review them"] =
    "%d відхилено живою перевіркою. Натисніть %s вгорі, щоб переглянути",
  ["%d units"] = "%d шт.",
  ["1 unit"] = "1 шт.",
  ["%d units · %d prices"] = "%d шт. · %d цін",
  ["%d · %d/%d covered"] = "%d · %d/%d покрито",
  ["%d/%d covered"] = "%d/%d покрито",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s за штуку    разом %s -> %s",
  ["%s ahead"] = "%s попереду",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s: потрібне число, наприклад /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s шт. за %d цінами",
  ["%s · %s under market"] = "%s · на %s нижче ринку",
  ["%s · at market price"] = "%s · за ринковою ціною",
  ["%s: %d unit%s without a cost"] = "%s: %d одиниц%s без собівартості",
  ["%s+ ahead"] = "%s+ попереду",
  ["%s+, %d prices read"] = "%s+, прочитано %d цін",
  ["1 lot, %s asked"] = "1 лот, просять %s",
  ["24h trend"] = "Тренд за 24г",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "Прочерк означає, що собівартість відома не за всіма одиницями. З ринкової ціни вона ніколи не вигадується.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "Орієнтир, а не обіцянка: перепродаж за 95% імпортованої ринкової вартості, на кількість, яку схвалить сама перевірка.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "Якщо кілька покупок згорнуті в один рядок, видаляться вони всі.",
  ["AH answered empty %ds ago"] = "Аукціон відповів порожньо %dс тому",
  ["AH value"] = "Оцінка на аукціоні",
  ["AH, cheapest version"] = "Аукціон, найдешевша версія",
  ["AUTO"] = "АВТО",
  ["AUTO · SCANNING"] = "АВТО · СКАН",
  ["AUTO · FULL SCAN"] = "АВТО · ПОВНИЙ СКАН",
  ["AVOID"] = "УНИКАТИ",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "Вище цього зростання за 24 години ринкова вартість вважається стрибком і занижується.",
  ["Above your price: quoted %s, your price %s"] = "Вище за вашу ціну: котирування %s, ваша ціна %s",
  ["Alert target"] = "Ціль сповіщення",
  ["All"] = "Усі",
  ["Archive this run"] = "Перенести список до архіву",
  ["Archived"] = "Архів",
  ["Asks for a second click to confirm."] = "Потребує другого кліку для підтвердження.",
  ["At a vendor"] = "У торговця",
  ["At your pace you reach it at level %d."] = "У вашому темпі ви назбираєте до %d рівня.",
  ["At your pace you will be %s short at level 40."] = "У вашому темпі на 40 рівні бракуватиме %s.",
  ["At your price"] = "За вашою ціною",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "Аукціон не відповів. GoldCap сам запитає ще раз.",
  ["Auction House is not open"] = "Аукціон не відкрито",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "Авто: тримає повне сканування увімкненим постійно й миттєво поступається, коли ви купуєте, пошукайте на аукціоні самі або перевірте пошту. Клік перемикає.",
  ["Avoid"] = "Уникати",
  ["BUY (unverified)"] = "КУПИТИ (без перевірки)",
  ["Background check"] = "Фонова перевірка",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "Blizzard ще не оприлюднила ціну верхової їзди. Введіть /gc mount і очікувану ціну.",
  ["Blizzard's price: %s"] = "Ціна Blizzard: %s",
  ["Blizzard's price: %s · %d s left"] = "Ціна Blizzard: %s · лишилося %d с",
  ["Bought"] = "Куплено",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "Точка беззбитковості: найнижча ціна, яка після комісії ще повертає вашу собівартість. Нижче неї збиток.",
  ["Bundled %s data"] = "Вбудовані дані %s",
  ["Bundled data"] = "Вбудовані дані",
  ["Buy"] = "Купити",
  ["Buy it whole instead"] = "Краще купити цілим",
  ["Buy less"] = "Купити менше",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "Покупки: %s · рядків %d · купити %d · у торговця %d · витрачено %s · лишилося ~%s",
  ["Buy: no run selected."] = "Покупки: список не вибрано.",
  ["CANCEL %d"] = "СКАСУВАТИ %d",
  ["CANCEL LOT?"] = "СКАСУВАТИ ЛОТ?",
  ["CANCELLING…"] = "СКАСУВАННЯ…",
  ["CONFIRM"] = "ПІДТВЕРДИТИ",
  ["COST"] = "ЗАКУП",
  ["Can't price this"] = "Ціну не оцінити",
  ["Cancel"] = "Скасувати",
  ["Cancel lot"] = "Скасувати",
  ["Cancel lot?"] = "Скасувати?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "Скасувати цей лот і втратити заставу. Натисніть ще раз для підтвердження",
  ["Cancel timed out"] = "Час на скасування вичерпано",
  ["Cancelling lot…"] = "Скасовуємо лот…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "Скасовує цей активний лот, але заново він НЕ виставляється. Застава втрачається, предмети приходять поштою; коли прийдуть, виставте їх заново із цього ж рядка.",
  ["Cannot post this position"] = "Не можна виставити цю позицію",
  ["Cannot remove this entry"] = "Не можна видалити цей запис",
  ["Cannot repost this lot"] = "Не можна перевиставити цей лот",
  ["Cap for %s"] = "Стеля для %s",
  ["Capped by how fast this actually sells, not by your wallet."] =
    "Обмежено швидкістю продажу, а не вашим золотом.",
  ["Change the cap…"] = "Змінити стелю…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "Дешевші лоти ще є, але за такої швидкості їх розберуть за години.",
  ["Check"] = "Перевір",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "Перевірка перераховує це за живою книгою заявок, перш ніж рушить золото, і може дати менше або взагалі відмовити, якщо ринок змінився після останнього імпорту.",
  ["Checked against the live order book a moment ago."] = "Щойно звірено з живим стаканом заявок.",
  ["Checked: %d of the top %d on screen"] = "Перевірено: %d з %d верхніх на екрані",
  ["Checking prices…"] = "Перевіряємо ціни…",
  ["Checking prices: waiting for the Auction House…"] = "Перевіряємо ціни: чекаємо на аукціон…",
  ["Checking this item's price…"] = "Перевіряємо ціну цього предмета…",
  ["Checking..."] = "Перевіряю...",
  ["Clear to buy"] = "Можна купувати",
  ["Click Confirm to post"] = "Натисніть «Підтвердити», щоб виставити",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "Ще один клік скасує активний лот. Заново він не виставляється: застава втрачається, а предмети прийдуть поштою, а не одразу в сумки.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "Ще один клік видалить цю введену вручну собівартість назавжди.",
  ["Close"] = "Закрити",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "Companion сам оновлює ціни: /goldcap companion",
  ["Companion sync rejected:"] = "Синхронізацію Companion відхилено:",
  ["Confirm"] = "Підтвердити",
  ["Confirm the cancel"] = "Підтвердити скасування",
  ["Confirm the removal"] = "Підтвердити видалення",
  ["Copy vendor list"] = "Скопіювати список для торговця",
  ["Cost per unit"] = "Собівартість за штуку",
  ["Cost unknown for %d of %d"] = "Собівартість невідома для %d з %d",
  ["Costs more than your per-buy wallet limit allows."] =
    "Коштує більше, ніж дозволяє ваш ліміт на одну купівлю.",
  ["Could not read that amount. Type it like 12g 50s."] = "Не вдалося прочитати суму. Введіть так: 12g 50s.",
  ["Don't skip"] = "Не пропускати",
  ["Everything here is bought"] = "Тут усе куплено",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap тепер рахує, що випадає з вашої здобичі, для шансів випадіння на goldcap.gg. Він зберігає назви істот, об'єктів і місць, але ніколи не імена гравців. Companion почне ділитися цим, коли вийде ця частина. Щоб зупинити, введіть /gc loot off.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "Якщо Companion під'єднано, сесії фарму надсилаються на goldcap.gg. У розділі Where to farm > My farms їх видно із золотом за годину по місцях, і вони ж враховуються в золоті за годину по місцях для всіх. Надсилаються час, зони й підземелля, місця на карті, де ви зібрали здобич, сама здобич, рівень, клас, навичка гірництва й травництва та розмір групи, але ніколи не ім'я персонажа. Уже збережені сесії теж надішлються.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "Якщо Companion під'єднано, ваш фарм видно на goldcap.gg, у розділі Where to farm > My farms, із золотом за годину по місцях. Він враховується і в золоті за годину по місцях для всіх, але завжди без імені персонажа.",
  ["Turn it off in %s."] =
    "Вимкнути можна в %s.",
  ["Share farm sessions"] =
    "Ділитися сесіями фарму",
  ["Sharing off"] =
    "Надсилання вимкнено",
  ["Farm sessions are no longer shared."] =
    "Сесії фарму більше не надсилаються.",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "Предметів у сумках, що на аукціоні коштують більше, ніж у торговця: %d (на %s більше).",
  ["Items still loading: %d. Open this again in a moment."] =
    "Ще завантажується предметів: %d. Відкрийте це знову за мить.",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "Підрахунок здобичі вимкнено. Введіть /gc loot clear, щоб видалити записане.",
  ["Loot counting is on."] = "Підрахунок здобичі увімкнено.",
  ["Loot record cleared."] = "Запис здобичі видалено.",
  ["Market"] = "Ринок",
  ["Mount cost cleared."] = "Ціну верхової їзди скинуто.",
  ["Mount cost set to %s."] = "Ціна верхової їзди: %s.",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "Ще немає сканування зі спорядженням. Відкрийте аукціон, і GoldCap його просканує.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "Для вашого класу ще немає ваг характеристик. Задайте їх так: /gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] =
    "На аукціоні немає нічого кращого за ваше спорядження для вашого рівня.",
  ["Nothing on this list matches."] = "У цьому списку нічого не підходить.",
  ["Over cap"] = "Вище стелі",
  ["PRICE EACH"] = "ЦІНА ЗА ШТ.",
  ["Play a little longer for an estimate of your pace."] = "Пограйте ще трохи, щоб оцінити ваш темп.",
  ["RAISE CAP TO %s"] = "ПІДНЯТИ ДО %s",
  ["SET CAP TO %s"] = "СТЕЛЯ %s",
  ["ROAD TO 40"] = "ШЛЯХ ДО 40 РІВНЯ",
  ["Raise cap to %s"] = "Підняти стелю до %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] =
    "Шлях до 40 рівня з GoldCap: %s з %s на скакуна (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "Шлях до 40 рівня: %s з %s (золото %s, сумки %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "Шлях до 40 рівня: у вас %s (золото %s, сумки %s).",
  ["Runs"] = "Списки",
  ["Set cap"] = "Задати стелю",
  ["Skip"] = "Пропустити",
  ["Skip for now"] = "Поки пропустити",
  ["Skipped"] = "Пропущено",
  ["Split into reagents (craft %d×)"] = "Розкласти на реагенти (крафт %d×)",
  ["Stat weights: %s"] = "Ваги характеристик: %s",
  ["The rest is skipped for now"] = "Решту поки пропущено",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "Цей клієнт не повідомляє характеристики предметів, тому GoldCap не може порівняти спорядження.",
  ["This lot holds more units than your Max units per buy."] =
    "У цьому лоті більше штук, ніж ваш «Макс. штук за одну купівлю».",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "Не вдалося знайти наступний лот у черзі на скасування. Спробуйте ще раз",
  ["DISC"] = "ЗНИЖКА",
  ["DONE"] = "ГОТОВО",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "Видаляє лише собівартість, введену вручну у «Вказати ціну», але не покупку, яку GoldCap упіймав сам чи зіставив із поштою.",
  ["Discount"] = "Знижка",
  ["Discount vs market value from your GoldCap import"] =
    "Знижка від ринкової вартості з вашого імпорту GoldCap",
  ["Duration"] = "Тривалість",
  ["Enlarge the window to see details"] = "Збільшіть вікно, щоб побачити деталі",
  ["Enter a whole quantity"] = "Введіть цілу кількість",
  ["Enter an exact positive cost"] = "Введіть точну додатну собівартість",
  ["Entry price (avg fill)"] = "Ціна входу (середнє виконання)",
  ["Entry total"] = "Разом на вході",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "Усе інше гаразд. Було б на цьому персонажі більше золота, це була б купівля.",
  ["FIFO allocations"] = "Розподіл FIFO",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "Отримуємо свіжу ціну для цього предмета. Натисніть «Виставити» ще раз за мить",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "Отримуємо свіжу ціну для цього лота. Натисніть «Скасувати» ще раз за мить",
  ["Finish the pending post first"] = "Спершу завершіть виставлення, що триває",
  ["Finish the pending post or repost first"] =
    "Спершу завершіть виставлення або перевиставлення, що триває",
  ["Full pass over them: %.1fs"] = "Повний прохід по них: %.1fс",
  ["Full pass over them: measuring..."] = "Повний прохід по них: вимірюємо...",
  ["GOLDCAP"] = "GOLDCAP",
  ["Gold tied up"] = "Заморожено золота",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] =
    "GoldCap не може точно визначити, який це стек у сумці",
  ["GoldCap data age"] = "Вік даних GoldCap",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap перевіряє верхні %d рядків проти живого аукціону приблизно кожні %dс. Відхилені рядки приховано. Купівля завжди лишається вашим кліком.",
  ["GoldCap value"] = "Оцінка GoldCap",
  ["GoldCap: Import realm prices"] = "GoldCap: імпорт цін реалму",
  ["GoldCap's"] = "від GoldCap",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "Що GoldCap радить щодо цього предмета і за якою ціною.",
  ["Gone"] = "Зник",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "Сірий колір означає, що котирування застаріло; «Виставити» і перевиставлення оновлять його перед дією.",
  ["HIDDEN 0"] = "ПРИХОВАНО 0",
  ["HOLDING %d"] = "ТРИМАЄМО %d",
  ["Held back from cancelling"] = "Притримано від скасування",
  ["Held back from the queue"] = "Притримано з черги",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "Скільки годин звичайних продажів може тримати стіна під вашою ціною виходу, перш ніж угоду буде відхилено.",
  ["IN THE LOT"] = "У ЛОТІ",
  ["ITEM"] = "ПРЕДМЕТ",
  ["If it clears"] = "Якщо продасться",
  ["Import"] = "Імпорт",
  ["Import failed:"] = "Імпорт не вдався:",
  ["Import from goldcap.gg to arm the sniper"] = "Імпортуйте дані з goldcap.gg, щоб увімкнути снайпер",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "Встановіть безкоштовний GoldCap Companion, щоб ціни оновлювались самі (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "Це те, що треба перебити, аби продати швидко, а не те, скільки предмет вартий. Один продавець поспіхом може опустити ціну значно нижче вартості, і GoldCap не піде за ним униз. Дивіться WHAT TO DO, щоб побачити ціну, за якою він справді виставить.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "Собівартість не вигадується з ринкової ціни, тому доки ви її не введете, прибуток лишиться невідомим.",
  ["Item"] = "Предмет",
  ["Item %d"] = "Предмет %d",
  ["Item level %d, below the %d your price is for"] =
    "Рів. предмета %d, нижче за %d, на який розрахована ваша ціна",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Предмети: спорядження, вихованці та рецепти, оцінені за еталоном регіону з вашого імпорту. Швидкість продажу не вимірюється, тож вони ніколи не отримують статус БЕЗПЕЧНО. Купувати чи ні, вирішувати вам, а GoldCap перевіряє їх лише поки ця дошка відкрита.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Перепродаж: спорядження, вихованці та рецепти, оцінені за еталоном регіону з вашого імпорту. Швидкість продажу не вимірюється, тож вони ніколи не отримують статус БЕЗПЕЧНО. Купувати чи ні, вирішувати вам, а GoldCap перевіряє їх лише поки ця дошка відкрита.",
  ["LISTED"] = "ВИСТАВЛЕНО",
  ["LISTED AS"] = "ВИСТАВЛЕНО",
  ["Language"] = "Мова",
  ["Language changed. Type /reload to apply it everywhere."] =
    "Мову змінено. Введіть /reload, щоб застосувати її всюди.",
  ["Skin"] = "Оформлення",
  ["Reload now"] = "Перезавантажити зараз",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "не вдалося застосувати вибране оформлення, у цьому сеансі використовується оформлення GoldCap",
  ["Last post may still go up. Wait a minute"] = "Ще може виставитися. Зачекайте хвилину",
  ["Level 40 reached: %s to go."] = "Рівень 40 досягнуто: бракує %s.",
  ["Last result: %ds ago"] = "Останній результат: %dс тому",
  ["Last result: none yet this visit"] = "Останній результат: ще не було цього візиту",
  ["Listed"] = "Виставлено",
  ["Listed, all versions"] = "Виставлено, усі версії",
  ["Listed at %s, far below market. Repost."] =
    "Виставлено за %s, значно нижче ринку. Перевиставте.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "Виставлено за ціною, яку ви задали на goldcap.gg, або дешевше. Чи перепродасться, судити вам.",
  ["Listings"] = "Лотів",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "Виставляє цей предмет за ціною з його рядка: товар усім обсягом, звичайний предмет одним стеком, або стільки, скільки вказано в СКІЛЬКИ.",
  ["Live ask"] = "Ціна в стакані",
  ["Lot cancelled; wait for it to return to bags"] =
    "Лот скасовано; чекайте, поки він повернеться до сумок",
  ["MARKET"] = "РИНОК",
  ["MARKET / UNIT"] = "РИНОК / ШТ",
  ["MATCH"] = "ЗРІВНЯТИ",
  ["Market per unit"] = "Ринок за штуку",
  ["Market reference"] = "Ринковий орієнтир",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "На вкладці %s пропускати купівлю, якщо вся купівля після комісії аукціону дає менше цієї суми. Вводьте так: 20c, 5s або 1g. 0 означає без мінімуму.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "На вкладці %s пропускати предмет, якщо одна штука після комісії аукціону дає менше цієї суми. Вводьте так: 45s, 1g або 1g 50s. 0 означає без мінімуму.",
  ["%d found under your %s minimum profit."] = "Знахідок: %d, усі нижче вашого мінімуму прибутку %s.",
  ["Lower it in Settings to see them."] = "Знизьте його в налаштуваннях, щоб їх побачити.",
  ["%d hidden: under your %s minimum profit"] = "%d приховано: нижче вашого мінімуму прибутку %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "Введіть з одиницею: 50c, 5s або 1g",
  ["To buy"] = "До купівлі",
  ["To craft"] = "Крафт",
  ["Unknown stat %s. Use one of: %s"] = "Невідома характеристика %s. Використайте одну з: %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "Покращень спорядження на аукціоні: %d. Введіть /gc upgrades, щоб їх побачити.",
  ["Use the default cap"] = "Стеля за замовчуванням",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "При 5% і вище лот нижче ціни торговця може витрачати половину вашого золота, нижче ринку чверть, або цю частку, якщо вона більша.",
  ["Missing cost"] = "Немає собівартості",
  ["NO LIVE PRICE YET"] = "ПОКИ НЕМАЄ ЖИВОЇ ЦІНИ",
  ["YOUR LISTS"] = "ВАШІ СПИСКИ",
  ["NO COST"] = "БЕЗ ЧЕКА",
  ["NOTHING TO CANCEL"] = "НЕМА ЩО СКАСОВУВАТИ",
  ["Needs a live price check before it can be bought."] =
    "Перед покупкою потрібна жива перевірка ціни.",
  ["Needs gold"] = "Потрібне золото",
  ["Never spend more than this share of your gold on one purchase."] =
    "Ніколи не витрачати на одну покупку більше цієї частки вашого золота.",
  ["No answer yet, listening for a minute"] = "Аукціон ще не відповів, чекаємо ще хвилину",
  ["No deals passed the safety checks right now."] =
    "Зараз жодна угода не пройшла перевірок безпеки.",
  ["No deals to show, and no realm prices yet."] =
    "Немає угод, і цін реалму ще немає.",
  ["No deals yet."] = "Поки що немає угод.",
  ["No exact auction key"] = "Немає точного ключа аукціону",
  ["No exact bag stack"] = "Немає точного стека в сумці",
  ["No exact bag variant"] = "Немає точного варіанта в сумці",
  ["No live listings came back for this item."] =
    "За цим предметом не прийшло жодного живого лота.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "Для цього предмета ще немає еталонної ціни регіону. Імпортуйте знову, коли goldcap.gg її опублікує.",
  ["No safe resale price could be worked out."] = "Безпечну ціну перепродажу обчислити не вдалося.",
  ["No sales data for this item."] = "Немає даних про продажі цього предмета.",
  ["Not enough gold on this character to buy what GoldCap finds"] = "Бракує золота на цьому персонажі, щоб купити знахідки",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "Бракує золота на знахідки. Речі в сумках коштують %s на аукціоні: виставте їх у SELL.",
  ["Not enough units on the Auction House to fill that quantity."] =
    "На аукціоні не вистачає одиниць, щоб набрати цю кількість.",
  ["The deposit outweighs the gain and is lost if unsold"] = "Застава більша за вигоду і пропаде, якщо не куплять",
  ["Nothing is being held back."] = "Нічого не притримано.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "Після цієї покупки не лишиться того, у що продавати, тому ціни виходу немає.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "Жоден лот не дотягує до рівня предмета, на якому виміряно еталонну ціну.",
  ["Nothing listed on the AH right now"] = "Зараз на аукціоні нічого не виставлено",
  ["Nothing to sell"] = "Нічого продавати",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "У сумках немає чого виставити. Купіть щось на вкладці DEALS або заберіть пошту: усе, що можна продати, з'явиться тут із готовою ціною.",
  ["No auctions up"] = "Лотів немає",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "На цьому персонажі немає активних лотів. Те, що ви виставите, з'явиться тут, з підказкою, що зняти, а що залишити.",
  ["No match"] = "Нічого не знайдено",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "На цій вкладці нічого не відповідає пошуку. Очистьте поле, щоб побачити все.",
  ["Still pricing"] = "Ціни ще надходять",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "Аукціон ще відповідає. Предмети з'являться тут, щойно надійдуть їхні ціни.",
  ["Every cost is known"] = "Собівартість відома",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "Для всього в сумках уже записано, скільки ви заплатили. Вимкніть БЕЗ ЧЕКА, щоб побачити все.",
  ["Nothing queued to cancel"] = "У черзі на скасування нічого немає",
  ["Nothing queued to post"] = "У черзі на виставлення нічого немає",
  ["Nothing to remove"] = "Нічого видаляти",
  ["ON THE AUCTION HOUSE"] = "НА АУКЦІОНІ",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "Одноразове сканування всього аукціону сторінковими запитами. Триває приблизно 15-60 секунд на завантажених реалмах. Без відкату: скануйте будь-коли.",
  ["Open the Auction House first."] = "Спершу відкрийте аукціон.",
  ["Open the Auction House to begin scanning."] = "Відкрийте аукціон, щоб почати сканування.",
  ["Open the deals board. /gc for commands."] = "Відкрити дошку угод. /gc покаже команди.",
  ["POSTING…"] = "ВИСТАВЛЯЄМО…",
  ["PRICE"] = "ЦІНА",
  ["PRICE ROSE %.1fx"] = "ЦІНА ЗРОСЛА В %.1fx",
  ["PRICED TOO LOW %d"] = "НАДТО ДЕШЕВО %d",
  ["PRICING…"] = "ЦІНИ…",
  ["PROFIT"] = "ПРИБУТОК",
  ["PROFIT / UNIT"] = "ПРИБУТОК / ШТ",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "Прив'яжіть або оновіть GoldCap Companion, щоб бачити прибуток з goldcap.gg",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "Вставте рядок свого реалму з goldcap.gg і натисніть Import.",
  ["Per-unit price of this auction"] = "Ціна за одну штуку в цьому лоті",
  ["Coins"] =
    "Монети",
  ["Whisper"] =
    "Шепіт",
  ["Map ping"] =
    "Сигнал на мапі",
  ["Ready check"] =
    "Перевірка готовності",
  ["Position scope changed"] = "Область позиції змінилася",
  ["Post"] = "Виставити",
  ["Post above the cheapest"] = "Виставляти вище найдешевшого",
  ["Post confirmation expired"] = "Підтвердження виставлення протерміновано",
  ["SELL: post next"] = "SELL: виставити наступний",
  ["SELL: next item"] = "SELL: наступний предмет",
  ["SELL: previous item"] = "SELL: попередній предмет",
  ["SELL: skip item"] = "SELL: пропустити предмет",
  ["Posted"] = "Виставлено",
  ["Posting failed"] = "Виставлення не вдалося",
  ["Posting unavailable"] = "Виставлення недоступне",
  ["Posting…"] = "Ставимо…",
  ["Press Full Scan to find deals."] = "Натисніть «Скан», щоб знайти угоди.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "Натисніть «Скан», щоб один раз обійти весь аукціон, або «Авто», щоб сканувати постійно.",
  ["Previous removal selection cleared"] = "Попередній вибір для видалення скинуто",
  ["Previous repost selection cleared"] = "Попередній вибір для перевиставлення скинуто",
  ["Price"] = "Ціна",
  ["Priced from bundled sample data, not from your realm."] =
    "Ціна з вкладеного зразка даних, а не з вашого реалму.",
  ["Prices up to date"] = "Ціни актуальні",
  ["Prices up to date · %d did not answer"] = "Ціни актуальні · %d не відповіли",
  ["Pricing %d/%d…"] = "Оцінюємо %d/%d…",
  ["Pricing paused while you use the Auction House"] = "Оцінювання на паузі, поки ви користуєтеся аукціоном",
  ["Pricing…"] = "Оцінюємо…",
  ["Profit"] = "Прибуток",
  ["Profit per unit"] = "Прибуток за штуку",
  ["No profit figure for this sale."] = "Для цього продажу немає даних про прибуток.",
  ["Purchases are turned off in this build."] = "У цій збірці покупки вимкнено.",
  ["Press Buy again to buy this quantity"] = "Натисніть Купити ще раз, щоб купити цю кількість",
  ["QTY"] = "К-ТЬ",
  ["Quantity exceeds missing units"] = "Кількість перевищує відсутні одиниці",
  ["Quantity is capped by how fast this item actually sells."] =
    "Кількість обмежена тим, як швидко предмет реально продається.",
  ["READY"] = "ГОТОВЕ",
  ["REFRESH"] = "ОНОВИТИ",
  ["Reason"] = "Причина",
  ["Refresh"] = "Оновити",
  ["Refresh waiting for prior result"] = "Оновлення чекає на попередній результат",
  ["Refreshing listings…"] = "Оновлюємо лоти…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "Відхилити купівлю, якщо ціна впала більше ніж на це за останні 24 години: вона може падати й далі.",
  ["Refused so far: %d"] = "Відхилено наразі: %d",
  ["Removal confirmation expired"] = "Підтвердження видалення протерміновано",
  ["Remove"] = "Видалити",
  ["Remove this cost"] = "Видалити цю собівартість",
  ["Remove?"] = "Видалити?",
  ["Removed"] = "Видалено",
  ["Removed %d entries"] = "Видалено записів: %d",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "Видаляє всі введені вручну купівлі в цій групі. Натисніть ще раз для підтвердження",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "Видаляє цю введену вручну купівлю. Натисніть ще раз для підтвердження",
  ["Repost confirmation expired"] = "Підтвердження перевиставлення протерміновано",
  ["SAFE +%s"] = "БЕЗПЕЧНО +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "БЕЗПЕЧНО = жива перевірка схвалила цю купівлю із показаним прибутком",
  ["SCAN"] = "СКАН",
  ["SCANNING…"] = "СКАНУЄМО…",
  ["Sales are costed from your oldest units first"] =
    "Продажі списуються спершу з найстаріших одиниць",
  ["Search"] = "Пошук",
  ["Sales evidence"] = "Дані продажів",
  ["Sell it on the AH"] = "Продайте на аукціоні",
  ["Sell it on the AH (deposit not counted)"] = "Продайте на аукціоні (застава не врахована)",
  ["Sell it to a vendor"] = "Продайте торговцю",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "Продайте зараз: ціна не нижча за недавні продажі",
  ["The price is %d%% below recent sales"] = "Ціна на %d%% нижча за недавні продажі",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "Покращення: %s, зараз надягнуто: %s",
  ["Upgrade: %s, nothing worn there"] = "Покращення: %s, у цьому слоті нічого не надягнуто",
  ["%s DPS"] = "%s шкоди за секунду",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "Швидкість з %s до %s",
  ["You can wear it in %d levels"] = "Можна буде надягнути через %d рів.",
  ["You can wear it next level"] = "Можна буде надягнути на наступному рівні",
  ["Not an upgrade for your %s: nothing here you use"] = "Не покращення для вашого класу (%s): тут немає нічого, що ви використовуєте",
  ["Sell-through"] = "Викуповуваність",
  ["Sellers"] = "Продавців",
  ["Sells too rarely: you would be holding it for a long time."] =
    "Продається надто рідко: триматимете його довго.",
  ["Set cost"] = "Витрати",
  ["Settings"] = "Налаштування",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "Пропустити купівлю, якщо після комісії аукціону вона дає менше цієї суми.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "Пропустити купівлю, якщо прибуток менший за цю частку від сплаченого.",
  ["Snapshot value"] = "Значення зі знімка",
  ["Sold per day"] = "Продажів на день",
  ["Sold in the last 24h"] = "Продажів за 24г",
  ["Sold/day"] = "Продажів на день",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "Сортуйте за ним, щоб вирішити, що перевірити першим, а не що купувати.",
  ["Source"] = "Джерело",
  ["Source age"] = "Вік джерела",
  ["Game language"] = "Мова гри",
  ["Status"] = "Статус",
  ["DEALS: next step"] = "DEALS: наступний крок",
  ["DEALS: next deal"] = "DEALS: наступна угода",
  ["DEALS: previous deal"] = "DEALS: попередня угода",
  ["DEALS: hide deal"] = "DEALS: сховати угоду",
  ["Buy with the mouse wheel"] = "Купівля коліщатком миші",
  ["To post"] = "Виставити",
  ["My lots"] = "Мої лоти",
  ["WHEEL"] = "КОЛІЩАТКО",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Світиться: кожен поворот коліщатка миші в будь-якому місці цієї вкладки купує угоду в золотій рамці, коли її блискавку видно вже пів секунди. Не світиться: коліщатко прокручує список. Щоразу, коли ви відкриваєте аукціон, кнопка знову вимкнена.",
  ["The wheel buys. Press the button to scroll again"] = "Коліщатко купує. Натисніть кнопку, щоб гортати список",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "Якщо ввімкнено, КУПИТИ у списку DEALS купує одразу, поки на кнопці значок блискавки (він з'являється за мить після того, як курсор став на рядок). Якщо натиснути раніше, на кнопці стоїть «...», доки блискавка не з'явиться: натисніть ще раз, щоб купити. Вікно купівлі відкривається, лише якщо щось змінилося. Якщо вимкнено, КУПИТИ завжди відкриває вікно купівлі.",
  ["Buying"] = "Купую",
  ["Post with the mouse wheel"] = "Виставлення коліщатком миші",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Світиться: кожен поворот коліщатка миші в будь-якому місці цієї вкладки виставляє предмет у золотій рамці, коли він стоїть там уже пів секунди. Затримайте курсор на іншому предметі, і коліщатко виставить його. Предмет, на якому ви втратите золото, або той, який гра просить підтвердити, пропускається. Не світиться: коліщатко прокручує список. Щоразу, коли ви відкриваєте аукціон, кнопка знову вимкнена.",
  ["The wheel posts. Press the button to scroll again"] = "Коліщатко виставляє. Натисніть кнопку, щоб гортати список",
  ["Passed over %s: %s"] = "Пропущено, %s: %s",
  ["the game asks you to confirm it"] = "гра просить підтвердити",
  ["Stress exit unit"] = "Ціна стрес-виходу",
  ["Stress profit"] = "Стрес-прибуток",
  ["THE BOOK"] = "СТАКАН ЗАЯВОК",
  ["TREND"] = "ТРЕНД",
  ["Tell GoldCap what you actually paid for these units."] =
    "Вкажіть, скільки ви насправді заплатили за ці одиниці.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "Аукціон не назвав заставу, тому вартість невідома.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Companion синхронізується, але аддон не зміг прочитати те, що він записав:",
  ["The auction house did not answer. Try again"] = "Аукціон не відповів. Спробуйте ще раз",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "Дошка оцінила лот за імпортованим знімком. Живий стакан цього не підтверджує.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "Кнопка стає натискною не одразу, тож випадковий подвійний клік її не спрацює.",
  ["The cancel did not go through: the lot is still listed"] = "Скасування не пройшло: лот досі виставлений",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "Найдешевший лот уже не настільки нижчий за еталонну ціну.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "Такий самий предмет уже виставлено дешевше. Якщо продавати ще дешевше, прибуток замалий для такого ризику.",
  ["Waiting for a fresh look at this piece's market."] =
    "Чекаємо на свіжий погляд на ринок цієї речі.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "Найдешевша ціна, яку зараз просить ХТОСЬ ІНШИЙ, за живим запитом до аукціону. Ваші власні лоти виключено, тому число ніколи не женеться саме за собою вниз.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "Дані щодо цього предмета пошкоджені, і GoldCap відмовляється вгадувати.",
  ["The liquidity data is not reliable enough to act on."] =
    "Дані про ліквідність недостатньо надійні, щоб на них діяти.",
  ["The market value is an estimate, not a measurement."] =
    "Ринкова вартість є оцінкою, а не вимірюванням.",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "Більше цієї кількості одна купівля не візьме. Швидкість продажу товару може зробити її меншою.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "Даним про ціни більше трьох годин. Синхронізуйте Companion і зробіть /reload. Аддон читає свої дані лише під час завантаження інтерфейсу.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "Ціну перевірено. Швидкість продажу ніде не вимірюється, тож судити вам.",
  ["The price is falling; buying into it is how you get stuck."] =
    "Ціна падає: купивши зараз, ви ризикуєте застрягти з товаром.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "Ціну взято з останнього котирування, їй не більше двох хвилин. Якщо вона зміниться до підтвердження, виставлення скасовується, а не йде за старою ціною.",
  ["The price moved: part of this quote may be above your price"] =
    "Ціна зрушила: частина цього котирування може бути вищою за вашу ціну",
  ["The price moved and the trade is no longer safe."] =
    "Ціна зрушила, і угода більше не безпечна.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "Прибуток не дотягує до вашого мінімуму після 5% комісії та застави.",
  ["What this buy would make is under your minimum profit."] =
    "Прибуток від цієї покупки менший за ваш мінімум.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "Скасувати не можна. Перший клік просить другий для підтвердження.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "Це предмет реалму, а GoldCap перевіряє лише ціни товарів.",
  ["Too few sellers to read a real price."] = "Замало продавців, щоб прочитати справжню ціну.",
  ["Too little of what is listed actually sells."] =
    "Із виставленого реально продається надто мало.",
  ["Too little price history to trust the value."] = "Замало історії цін, щоб вірити цій вартості.",
  ["Total cost to buy this auction"] = "Повна вартість купівлі цього лота",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "Введіть ціну в золоті або очистіть поле, щоб узяти ціну GoldCap",
  ["UNDERCUT"] = "НИЖЧЕ",
  ["UNDERCUT %d"] = "ПЕРЕБИТІ %d",
  ["UNIT"] = "ЗА ШТ",
  ["Unit price"] = "Ціна за штуку",
  ["Unknown"] = "Невідомо",
  ["Unknown item"] = "Невідомий предмет",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "«Невідомо» означає, що собівартість заповнена не вся. Допишіть її через «Вказати ціну».",
  ["VERDICT"] = "ВЕРДИКТ",
  ["Verdict"] = "Вердикт",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "ЧЕКАЄМО НА АУКЦІОН %d",
  ["WATCH"] = "СТЕЖИТИ",
  ["WATCH (computed SAFE)"] = "WATCH (розраховано БЕЗПЕЧНО)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "СТЕЖИТИ = жива перевірка відмовила. Наведіть на рядок, щоб побачити причину",
  ["WHAT TO DO"] = "ЩО РОБИТИ",
  ["WHAT YOU PAID"] = "СКІЛЬКИ ВИ ЗАПЛАТИЛИ",
  ["Waiting for Auction House…"] = "Чекаємо на аукціон…",
  ["Waiting for a live price"] = "Чекаємо на живу ціну",
  ["Waiting for the Auction House…"] = "Чекаємо на аукціон…",
  ["Waiting for the purchase to finish…"] = "Чекаємо завершення купівлі…",
  ["Watching closely: %d item%s"] = "Пильно стежимо: %d предмет%s",
  ["Watching: pinned, but not a deal right now"] =
    "Стежимо: закріплено, але зараз це не угода",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "Скільки насправді коштувала одна штука, у середньому за ще не проданими покупками.",
  ["What to do"] = "Що робити",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "Скільки лишається з однієї штуки при продажу за ринком: ціна продажу мінус 5% комісії аукціону мінус ваша собівартість.",
  ["Won't buy"] = "Не куплю",
  ["Worst case back"] = "Повернеться в найгіршому разі",
  ["YOU GET"] = "ОТРИМАЄШ",
  ["YOUR LOTS"] = "ВАШІ ЛОТИ",
  ["YOUR PRICE"] = "ВАША ЦІНА",
  ["You can pay for it now."] = "Ви вже можете заплатити.",
  ["You get"] = "Отримаєш",
  ["You paid"] = "Ви заплатили",
  ["You pay"] = "Ви платите",
  ["You would get"] = "Ви отримаєте",
  ["You would pay"] = "Ви заплатите",
  ["Your call"] = "Вирішувати вам",
  ["Your cap"] = "Ваша стеля",
  ["Your gold has not grown lately, so there is no pace to estimate."] =
    "Ваше золото останнім часом не зростає, тож темп оцінити не можна.",
  ["Your minimum"] = "Твій мінімум",
  ["Your price"] = "Ваша ціна",
  ["a purchase landed that GoldCap could not attribute"] = "пройшла купівля, яку GoldCap не зміг віднести до рядка",
  ["a purchase landed that GoldCap could not price"] = "пройшла купівля, ціни якої GoldCap не знає",
  ["a unit, at or under your price of %s"] = "за штуку, за вашою ціною %s або нижче",
  ["a vendor sells it"] = "продає торговець",
  ["a vendor sells it for %s each"] = "торговець продає по %s за шт.",
  ["a vendor sells it for %s each · the auction house asks %s"] = "торговець продає по %s за шт. · на аукціоні %s",
  ["alert group · %d hits"] = "група сповіщень · знахідок: %d",
  ["already in your bags and bank"] = "вже є в сумках і банку",
  ["another purchase is in flight"] = "інша купівля ще не завершилася",
  ["at a vendor"] = "у торговця",
  ["at a vendor · %s each"] = "у торговця · %s за шт.",
  ["bought"] = "куплено",
  ["buy %d of %d"] = "купити %d з %d",
  ["buy %d of %d, have %d in bags and bank"] = "купити %d з %d, у сумках і банку %d",
  ["cheapest seen %s"] = "найдешевше: %s",
  ["confirming..."] = "підтвердження...",
  ["craft it for %s each"] = "крафт: %s за шт.",
  ["craft it for %s each · %s here"] = "крафт: %s за шт. · тут %s",
  ["craft it yourself"] = "скрафтіть самі",
  ["craft it · %s each"] = "крафт · %s за шт.",
  ["craft it: %s = %s each"] = "крафт: %s = %s за шт.",
  ["includes %d for crafting %s"] = "з них %d на крафт: %s",
  ["no answer. Check your mail"] = "немає відповіді. Перевірте пошту",
  ["nothing at or under your cap of %s"] = "нічого за вашою стелею %s або дешевше",
  ["nothing on offer"] = "у продажу немає",
  ["over your cap"] = "вище стелі",
  ["purchase failed. Try again"] = "купівля не вдалася. Спробуйте ще раз",
  ["right-click to skip or change the cap"] = "ПКМ: пропустити або змінити стелю",
  ["seen %s ago"] = "бачили %s тому",
  ["skipped for now"] = "поки пропущено",
  ["skipped for this session, it stays on the list"] = "пропущено до кінця сеансу, у списку лишається",
  ["still on the list: %d at a vendor · %d to craft"] = "ще в списку: у торговця %d · скрафтити %d",
  ["sure profit: a vendor pays %s each"] =
    "гарантований прибуток: торговець платить %s за штуку",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "перепродаж за оцінкою сканування, %s/шт., мінус 5%% комісії та застава; швидкість невідома",
  ["Checked against the live auction house a moment ago."] =
    "Щойно звірено з аукціоном у реальному часі.",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "вище найдешевшого, у дешевій чверті · попереду %s шт.",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "вище найдешевшого, у межах денного розмаху · попереду %s шт.",
  ["age %ss"] = "%sс тому",
  ["another purchase took over: nothing was confirmed"] =
    "інша купівля зайняла її місце, нічого не підтверджено",
  ["any figure here would be invented out of the very number being refused"] =
    "будь-яка цифра тут була б вигадана з того самого числа, якому не довіряють",
  ["at or under your price. Click Buy to purchase"] =
    "за вашою ціною або дешевше. Натисніть «Купити»",
  ["auto off"] = "авто вимкнено",
  ["auto-synced %dh ago"] = "автосинхронізація %dг тому",
  ["auto-synced data for %s loaded (%s old)"] =
    "автосинхронізовані дані для %s завантажено (вік %s)",
  ["auto-synced data stale: /goldcap import"] =
    "автосинхронізовані дані застаріли: /goldcap import",
  ["auto: paused"] = "авто: пауза",
  ["auto: browsing gear"] = "авто: триває обхід спорядження",
  ["below the %s breakeven"] = "нижче точки беззбитковості %s",
  ["below cost"] = "нижче закупу",
  ["below the %s you paid"] = "нижче %s, які ви заплатили",
  ["big buy"] = "велика купівля",
  ["bought %d"] = "куплено %d",
  ["bought %d x %s"] = "куплено %d x %s",
  ["bought %d after AH close"] = "куплено %d після закриття аукціону",
  ["buying commodity..."] = "купуємо товар...",
  ["cheapest not yours %s"] = "найдешевший не ваш %s",
  ["checking live price..."] = "перевіряємо живу ціну...",
  ["checking live safety..."] = "перевіряємо безпеку наживо...",
  ["clears in ~%dd"] = "розійдеться за ~%d дн.",
  ["clears in ~%dh"] = "розійдеться за ~%d год",
  ["commodity purchase failed"] = "купівля товару не вдалася",
  ["confirmed commodity purchase failed after AH close"] =
    "підтверджена купівля товару не вдалася після закриття аукціону",
  ["confirming purchase..."] = "підтверджуємо купівлю...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "собівартість неповна. Задайте її, щоб отримати пораду з перевиставлення",
  ["crafted %s"] = "скрафчено %s",
  ["due, will be asked next pass"] = "черга: запитаємо наступним проходом",
  ["fair"] = "прийнятні",
  ["far below market"] = "значно нижче ринку",
  ["finish the pending buy first"] = "спершу завершіть купівлю, що триває",
  ["first in line"] = "перший у черзі",
  ["tied with %s"] = "нарівні з %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "Коштує %s. З вашим лімітом %d%% на одну купівлю на цьому персонажі потрібно %s.",
  ["fresh"] = "свіже",
  ["full scan already in progress"] = "повне сканування вже триває",
  ["full scan interrupted. Confirm your purchase"] =
    "повне сканування перервано. Підтвердіть купівлю",
  ["full scan stalled. Press Full Scan to retry"] =
    "повне сканування зупинилося. Натисніть «Скан» ще раз",
  ["full scan stalled, retrying shortly"] = "повне сканування зупинилося, скоро повторимо",
  ["full scan stopped. Press %s to run it again"] =
    "повне сканування зупинено. Натисніть %s, щоб запустити його знову",
  ["gone / price changed"] = "зникло / ціна змінилася",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "У WoW: Forever ціни goldcap.gg надходять через GoldCap Companion, а не вставленим рядком.",
  ["strong"] = "надійні",
  ["hold"] = "тримати",
  ["identity unresolved (variant item, not priced by design)"] =
    "не вдалося визначити (варіативний предмет, ціна не рахується навмисно)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "якщо купити всі %d і продати назад за ціною, що стоїть там зараз",
  ["ilvl %d"] = "рів. %d",
  ["import %dh old"] = "імпорту %dг",
  ["import stale: /goldcap import or /goldcap companion"] =
    "імпорт застарів: /goldcap import або /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "імпортовано %d предметів для %s (%s). Ціни вже живі.",
  ["in the mail"] = "у пошті",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "стільки цей ринок перетравлює. Понад те ви купуєте товар, що зависне",
  ["item %d"] = "предмет %d",
  ["%s: %s"] = "%s: %s",
  ["item level %d+"] = "рів. предмета %d+",
  ["item variant unresolved"] = "варіант предмета не визначено",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "останні 24 год: %d продажів, %s валовий, %s комісія аукціону, %d купівель, %s витрачено",
  ["last live price %s ago"] = "остання жива ціна, %s тому",
  ["leave these alone"] = "ці не чіпати",
  ["level %d"] = "рівень %d",
  ["listing gone: already bought out or price changed"] =
    "лот зник: уже викуплений або ціна змінилася",
  ["listing gone: bought out or repriced"] = "лот зник: викуплений або переставлений за ціною",
  ["live safety confirmed. Click Buy to purchase"] =
    "безпеку підтверджено наживо. Натисніть «Купити»",
  ["live verification required"] = "потрібна жива перевірка",
  ["the cheapest is %s, your cap is %s"] = "найдешевше: %s, ваша стеля: %s",
  ["the run changed. Start again"] = "список змінився. Почніть знову",
  ["took too long. Try again"] = "надто довго. Спробуйте ще раз",
  ["vs %s at the auction house · right-click to split"] = "проти %s на аукціоні · ПКМ: розкласти на реагенти",
  ["weak"] = "слабкі",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "ручний імпорт. Companion оновлює це сам: /goldcap companion",
  ["market %s"] = "ринок %s",
  ["needs %s"] = "треба %s",
  ["needs a fresh price. Press REFRESH"] =
    "потрібна свіжа ціна. Натисніть ОНОВИТИ",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "сервер не підтвердив. Купівля все одно могла пройти, перевірте пошту. Закриття цього вікна її не скасує.",
  ["no cost"] = "без закупу",
  ["no cost for %d"] = "немає собівартості у %d",
  ["no live price yet"] = "живої ціни ще немає",
  ["no live price"] = "немає живої ціни",
  ["no live quote yet, pricing…"] = "живого котирування ще немає, оцінюємо ціну…",
  ["no market figure for caged pets"] = "немає ринкових даних для вихованців у клітці",
  ["no market figure for this item level"] = "немає ринкових даних для цього рівня предмета",
  ["Makes %s"] = "Створює %s",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "цін ще немає: /goldcap companion або /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] =
    "підтвердження купівлі не отримано. Натисніть «Скасувати» і спробуйте ще раз",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "продажів ще не записано. Відкрийте пошту з увімкненим GoldCap, і їх буде зчитано з рахунків",
  ["no stock in bags or listed, nothing to price for"] =
    "немає запасу в сумках і на аукціоні, нема для чого рахувати ціну",
  ["none"] = "немає",
  ["not enough gold: total %s, you have %s"] = "недостатньо золота: разом %s, у вас %s",
  ["not enough gold for this quote. Cancel"] = "недостатньо золота за цією ціною. Натисніть «Скасувати»",
  ["not enough gold on this character: you need %s"] = "недостатньо золота на цьому персонажі: потрібно %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "для такої кількості одиниць уже не вистачає, перевіряємо ще раз, що лишилося...",
  ["not ready to cancel"] = "не готово до скасування",
  ["not ready to post"] = "не готово до виставлення",
  ["nothing in your bags to price"] = "у сумках немає чого оцінювати",
  ["nothing listed"] = "нічого не виставлено",
  ["nothing listed: posts at your price"] = "нічого не виставлено: виставить за вашою ціною",
  ["of %d"] = "з %d",
  ["off"] = "вимк",
  ["oldest units sell first"] = "спершу продаються старші",
  ["on"] = "увімк",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "відкрийте аукціон один раз, щоб GoldCap дізнався, як вони продаються",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "або вставте рядок з goldcap.gg через /goldcap import.",
  ["paid %s each"] = "по %s",
  ["paid sale unresolved"] = "оплачений продаж не зіставлено",
  ["placing bid..."] = "робимо ставку...",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "попередню купівлю товару завершено. %s, щоб перевірити ціну ще раз",
  ["price changed after you closed the buy window: nothing was bought"] =
    "ціна змінилася після закриття вікна купівлі: нічого не куплено",
  ["price confirmed. Click Buy to purchase"] =
    "ціну підтверджено. Натисніть «Купити»",
  ["price rose %.1fx, still safe. Confirm"] = "ціна зросла в %.1fx, усе ще безпечно. Підтвердіть",
  ["price stands %d of %d"] = "ваша ціна: %d з %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "завантажено ціни %s (%s), а граєте ви в %s, тому всі знижки й прибуток рахуються за чужим ринком",
  ["purchase canceled"] = "купівлю скасовано",
  ["purchase complete"] = "покупку здійснено",
  ["purchase identity unresolved"] = "покупку не впізнано",
  ["purchase pending exact cost"] = "купівля очікує точної собівартості",
  ["purchase total unavailable. Check your mail"] =
    "загальна сума купівлі недоступна. Перевірте пошту",
  ["quote %s. Click Confirm to buy"] = "котирування %s. Натисніть «Підтвердити», щоб купити",
  ["quote %ss ago"] = "котирування %sс тому",
  ["quote expired. Refresh to re-check the price"] =
    "котирування протерміновано. Натисніть «Оновити», щоб перевірити ціну ще раз",
  ["quote expires in %d s. Click Confirm to buy"] =
    "котирування спливає за %d с. Натисніть «Підтвердити», щоб купити",
  ["re-checking what remains at a safe price..."] =
    "перевіряємо ще раз, що лишилося за безпечною ціною...",
  ["recent sales (newest first):"] = "останні продажі (найновіші зверху):",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "регіон %s · вбудовано: %d предметів (%s), імпортовано: %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "регіон виправлено в %d записах; %d продажів зіставлено зі своїм запасом",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "предмет вказано в %d продажах, записаних без нього; %d зіставлено зі своїм запасом",
  ["relisting now would lock in a loss or a stall. Hold"] =
    "перевиставлення зараз зафіксує збиток або застій. Притримайте",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "видалено %d дубльованих записів купівлі, залишених помилкою сканування пошти",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "%d шт. більше не вважаються запасом: їх немає в жодного з ваших персонажів",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "видалено %d дубльованих записів продажу, залишених помилкою сканування пошти",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "прибрано покупки, які помилка сканування пошти записала не на той предмет",
  ["sale name ambiguous"] = "назва в продажу неоднозначна",
  ["sale proceeds pending"] = "виторг очікується",
  ["scanning auction house..."] = "скануємо аукціон...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "продається %s/день",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "сесія: %d перехоплень, витрачено %s, ~%s орієнт. прибутку",
  ["sniped (listing changed on rescan)"] = "перехоплено (лот змінився при перескануванні)",
  ["sniped for "] = "снайпнуто за ",
  ["stack not identified"] = "стак не розпізнано",
  ["starting full scan..."] = "починаємо повне сканування...",
  ["stopped watching %s"] = "перестали стежити за %s",
  ["the Companion wrote prices this addon could not read:"] =
    "Companion записав ціни, які аддон не зміг прочитати:",
  ["the Auction House has not answered for this item yet"] = "аукціон ще не відповів по цьому предмету",
  ["the auction house has not sent details for these yet"] =
    "аукціон ще не надіслав відомостей про ці предмети",
  ["the import failed (%s)"] = "імпорт не вдався (%s)",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "щоб розпродати %d шт. за %s продажів на день, і весь цей час %s заморожено",
  ["unavailable"] = "недоступне",
  ["under GoldCap's own floor of %s"] = "нижче власного порога GoldCap: %s",
  ["unknown evidence"] = "невідоме підтвердження",
  ["waiting for previous commodity purchase to settle"] =
    "чекаємо, поки завершиться попередня купівля товару",
  ["waiting for previous search result to settle"] =
    "чекаємо, поки завершиться попередній пошук",
  ["waiting..."] = "очікування…",
  ["wall"] = "стіна",
  ["wall %s at %s: match its price to sell first"] =
    "стіна %s шт. по %s: поставте ту саму ціну, щоб продати раніше",
  ["wall %s at %s behind you"] = "стіна %s шт. по %s позаду вас",
  ["watching %s closely, re-checked every few seconds"] =
    "пильно стежимо за %s, перевірка кожні кілька секунд",
  ["worst case, selling all %d back into the price standing there now"] =
    "у найгіршому разі, якщо продати всі %d за ціною, що стоїть там зараз",
  ["worth cancelling"] = "варто скасувати",
  ["would sell at a loss"] = "продалося б у збиток",
  ["you have enough gold for this now. Check again"] = "тепер золота вистачає. Натисніть «Перевір» ще раз",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "ви ще не імпортували ціни реалму. Встановіть GoldCap Companion (/goldcap companion) або вставте рядок з goldcap.gg (/goldcap import).",
  ["you take %d"] = "берете %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "у вашому клієнті гри немає шрифту для цієї мови, текст відображатиметься порожніми квадратами",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "вашому імпорту %d годин, ціни можуть бути хибними. Вставте свіжий рядок з goldcap.gg (/goldcap import).",
  ["your price is above every level shown"] = "твоя ціна вища за всі показані рівні",
  ["your scan, %s ago"] = "твоє сканування, %s тому",
  ["yours"] = "ваша",
  ["yours ×%s"] = "ваші ×%s",
  ["~%dd to reach you"] = "~%d дн. до вас",
  ["~%dh to reach you"] = "~%d год до вас",
  ["×%d in bags"] = "×%d у сумках",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "×%d у ваших сумках · за кнопкою «Виставити» піде %d із них, найбільший стек",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "×%d у ваших сумках · немає стека, який GoldCap може точно визначити",
  ["×%d in your bags, ready to list"] = "×%d у ваших сумках, готові до виставлення",
  ["×%d listed"] = "×%d виставлено",
  ["×%d listed at %s each"] = "×%d виставлено по %s за штуку",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · куплено %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · виготовлено %s · %s",
  ["- = nothing is checking this row right now"] = "- = зараз цей рядок ніхто не перевіряє",
  ["… = a live check is queued for this row"] =
    "… = для цього рядка жива перевірка вже в черзі",
  ["no answer %ds ago, resting"] = "немає відповіді %dс тому, пауза",
  ["the last attempt is still settling, checking the price again..."] =
    "попередня спроба ще не завершилася, перевіряємо ціну знову...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "Виставлено за ціною, яку ви задали на goldcap.gg, або дешевше (група: %s)",
  ["AUTO · PAUSED: BUY WINDOW"] = "АВТО · ПАУЗА: ВІКНО КУПІВЛІ",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "Пауза, поки відкрите вікно купівлі. Купіть або закрийте його, і Авто продовжить.",
  ["AUTO · PAUSED: YOUR SEARCH"] = "АВТО · ПАУЗА: ВАШ ПОШУК",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "Пауза, поки ви друкуєте в пошуку аукціону. Продовжить за кілька секунд після того, як ви з нього вийдете.",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "АВТО · ПАУЗА: ВІДКРИТА ПОШТА",
  ["AUTO · PAUSED: OTHER TAB"] = "АВТО · ПАУЗА: ІНША ВКЛАДКА",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "Пауза, поки відкрита інша вкладка аукціону: Продаж, Аукціони або вкладка іншого аддона, наприклад Selling в Auctionator. Скан замінив би те, що вона показує. Натисніть Купити або вкладку GoldCap унизу аукціону, і Авто продовжить.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "Скан почнеться, коли підете з вкладки: Купити або GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "Пауза, поки відкрита поштова скринька. Закрийте її, і Авто продовжить.",
  ["AUTO · PAUSED: SELL TAB"] = "АВТО · ПАУЗА: ВКЛАДКА ПРОДАЖ",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "Пауза, поки відкрита вкладка Продаж: вона оцінює ваші сумки через той самий пошук. Поверніться до угод, і Авто продовжить.",
  ["AUTO · PAUSED: BUY TAB"] = "АВТО · ПАУЗА: ВКЛАДКА BUY",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "Пауза, поки відкрита вкладка BUY: вона дізнається ціни через той самий пошук. Поверніться до угод, і Авто продовжить.",
  ["AUTO · WAITING FOR YOU"] = "АВТО · ЧЕКАЄ НА ВАС",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "Чекає, поки ви виставляєте, купуєте чи переглядаєте у вікнах самого аукціону. Почне, щойно ви закінчите.",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "АВТО · ЧЕКАЄ: ВАШ ПОШУК НА АУКЦІОНІ",
  ["AUTO · WAITING: ANOTHER ADDON"] = "АВТО · ЧЕКАЄ: ІНШИЙ АДДОН",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "Чекає, щоб скан не замінив результати вашого пошуку в списку купівлі аукціону. Натисніть АВТО або СКАН, і він продовжить.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Чекає, поки інший аддон шукає на аукціоні, наприклад скан Auctionator, щоб не зламати його пошук. Авто продовжить сам за кілька секунд після його завершення.",
  ["Market %s · unverified until a live Check"] = "Ринок %s · не перевірено до живої перевірки",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "дані всього ринку: товарів %d, з даними про продажі %d, предметів світу %d (вік %s, %d КБ)",
  ["whole-market data not in use: %s"] = "дані всього ринку не використовуються: %s",
  ["it is %s old, and the prices you imported are newer"] = "їхній вік %s, а імпортовані вами ціни новіші",
  ["it is for another region than the prices loaded"] = "вони для іншого регіону, ніж завантажені ціни",
  ["its date cannot be right. Check this computer's clock"] =
    "їхня дата не може бути правильною. Перевірте годинник цього комп'ютера",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "їх відклали, коли в цій сесії завантажили інші ціни. /reload, щоб знову їх використати",
  ["On the AH now"] = "На аукціоні зараз",
  ["Cheapest"] = "Найдешевше",
  ["%s listed · %d min ago"] = "виставлено %s · %d хв тому",
  ["%s listed · just now"] = "виставлено %s · щойно",
  ["it could not be read (%s)"] = "їх не вдалося прочитати (%s)",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "вони для регіону, якого ця версія GoldCap не знає. Оновіть аддон",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "вони у форматі, який ця версія GoldCap не вміє читати. Оновіть аддон",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "вони більші, ніж може прочитати ця версія GoldCap. Оновіть аддон",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "Companion записав їх порожніми. Дайте йому синхронізуватися і зробіть /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "Companion записав їх без цін. Дайте йому синхронізуватися і зробіть /reload",
  ["Scanning the auction house…"] = "Скануємо аукціон…",
  ["do not close the auction house"] = "не закривайте аукціон",
  ["%s lots scanned and saved"] = "%s лотів відскановано і збережено",
  ["%s items scanned and saved"] = "%s предметів відскановано і збережено",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "Повне сканування ще відновлюється (лишилось %d хв). Поки що скануємо через огляд",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "Аукціон не відповів на повне сканування. Натомість скануємо через огляд",
  ["reading the auction house: %s of %s lots"] = "читаємо аукціон: %s з %s лотів",
  ["receiving the auction house list: %s lots so far"] = "отримуємо список аукціону: поки %s лотів",
  ["The scan found nothing to save"] = "Сканування не знайшло, що зберегти",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "Сканує весь аукціон у пошуках цін: повний список не частіше разу на 15 хвилин, а між ними через огляд. GoldCap також сканує, коли ви відкриваєте аукціон.",
  ["Next full list in %d min."] =
    "Наступний повний список через %d хв.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "Наступний повний список уже можна взяти: натисніть СКАН, або АВТО запросить його сам.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "Ваші сумки: %s у торговця, %s на аукціоні після комісії",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "Кнопка ВИСТАВИТИ на вкладці Продаж перелічує все, що коштує дорожче, ніж платить торговець, по одному кліку за раз.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "Ваші сумки: %s у торговця. Відскануйте аукціон, щоб дізнатися, скільки б за них дали там.",
  ["a vendor pays more: sell it there"] =
    "торговець платить більше: продайте йому",
  ["vendor pays more"] =
    "торговець платить більше",
  ["Below vendor"] =
    "Нижче НПС",
  ["Under market"] =
    "Під ринком",
  ["stress exit, %s each"] = "терміновий продаж, %s за шт.",
  ["sold at the AH value, %s"] = "за ціною аукціону, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "За ціною аукціону %s ці %d принесуть %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "Якщо продавати одразу, на мідяк дешевше наступного лоту, по %s: %s.",
  ["STRESS EXIT"] = "ТЕРМІНОВИЙ ПРОДАЖ",
  ["This visit"] = "За цей візит",
  ["Bought: %d, spent: %s"] = "Куплено: %d, витрачено: %s",
  ["What they should make once sold: %s"] = "Скільки мають принести після продажу: %s",
  ["1 buy"] = "1 покупка",
  ["%d buys"] = "покупок: %d",
  ["profit once all of it sells"] = "прибуток, коли все продасться",
  ["deals sniped"] = "куплено",
  ["spent"] = "витрачено",
  ["return"] = "дохідність",
  ["Best finds"] = "Найкращі знахідки",
  ["bought for %s"] = "куплено за %s",
  ["Click for your best finds."] = "Натисніть, щоб побачити найкращі знахідки.",
  ["Not looking for deals"] = "Не шукає угод",
  ["Press AUTO to start"] = "Натисніть АВТО, щоб почати",
  ["Waiting for you to buy, %s s"] = "Чекає на вашу покупку, %s с",
  ["Waiting for you, %s s"] = "Чекає на вас, %s с",
  ["Waiting, %s s"] = "Чекає, %s с",
  ["Scanning the auction house"] = "Сканує аукціон",
  ["Looking for new listings"] = "Шукає нові лоти",
  ["Looking through pets"] = "Переглядає вихованців",
  ["Looking through armor"] = "Переглядає броню",
  ["Looking through weapons"] = "Переглядає зброю",
  ["Next check in %s s"] = "Наступна перевірка через %s с",
  ["Checking %s items"] = "Перевіряє предмети: %s",
  ["Looking through the auction house"] = "Переглядає аукціон",
  ["Looking for deals"] = "Шукає угоди",
  ["No deals"] = "Угод немає",
  ["1 deal"] = "1 угода",
  ["%s in the last 5 min"] = "%s за останні 5 хв",
  ["%s in 5 min"] = "%s за 5 хв",
  ["AUTO in the last 5 minutes"] = "АВТО за останні 5 хвилин",
  ["Looked cheap"] = "Виглядало дешево",
  ["Checked at the auctioneer"] = "Перевірено в аукціоніста",
  ["Worth buying"] = "Варто купити",
  ["A full scan is running."] = "Іде повний скан.",
  ["The next full scan is in %s min."] = "Наступний повний скан через %s хв.",
  ["A full scan can start now."] = "Повний скан можна почати зараз.",
  ["Searching"] = "Шукає",
  ["Scanning"] = "Сканує",
  ["ALL ON GOLDCAP.GG"] = "УСЕ НА GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "купувати до %s, торговець платить %s",
  ["buy at %s or less, AH value %s"] = "купувати до %s, ціна на аукціоні %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "Купити за %s або менше: торговець платить %s за штуку. Ця покупка приносить %s.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "Купити за %s або менше: оцінка на аукціоні (ціна, яку просить найдешевша десята частина виставлених одиниць) становить %s. Швидкість перепродажу невідома, тож це ризикованіше за угоду з торговцем. Ця покупка приносить приблизно %s після комісії 5%% і застави.",
  ["under the vendor price. Click Buy to purchase"] =
    "нижче за ціну торговця. Натисніть «Купити»",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "набагато нижче за ринок, швидкість перепродажу невідома. Натисніть «Купити»",
  ["No deals in your last scan."] =
    "Немає угод в останньому скані.",
  ["Full scan of the auction house…"] = "Повне сканування аукціону…",
  ["Deals appear as soon as the scan finds them."] =
    "Угоди з’являться, щойно скан їх знайде.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap шукає предмети, виставлені дешевше, ніж вони коштують. СКАН сканує знову.",
  ["No scan of this auction house yet."] =
    "Цей аукціон ще не сканувався.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "GoldCap сканує, коли ви відкриваєте аукціон; СКАН на цій дошці сканує знову.",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "У WoW: Forever ціни GoldCap беруться з твоїх власних сканувань аукціону.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "Відкрийте аукціон, і GoldCap відсканує його за вас; СКАН на вкладці Угоди сканує знову.",
  ["%ds"] = "%d с",
  ["%dm"] = "%d хв",
  ["%dh"] = "%d год",
  ["%dd"] = "%d дн.",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 сканер, %s тому",
  ["%d scanners, %s ago"] = "сканерів: %d, %s тому",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "перепродаж за оцінкою на аукціоні зі сканувань гравців, %s/шт., мінус 5%% комісії та застава; швидкість невідома",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "перепродаж за ціною недавніх продажів, %s/шт., мінус 5%% комісії та застава; продається близько %s на день",
  ["Shared with goldcap.gg on your next /reload"] = "Буде передано на goldcap.gg під час наступного /reload",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "Ваші скани залишаються на цьому комп'ютері. GoldCap Companion передає їх на goldcap.gg і повертає ціни всіх гравців.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "GoldCap Companion передає ваші скани на goldcap.gg після кожного /reload і повертає ціни всіх гравців.",
  ["You opened %s: its first %s prices are yours."] =
    "Ви відкрили %s. Перші ціни тут ваші: %s.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "Ваш скан оновив цін: %s на %s. З них ні в кого більше не було за останні 24 години: %s.",
  ["Your scan updated %s prices on %s."] =
    "Ваш скан оновив цін: %s на %s.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d з %d із закупівлею",
  ["%d sales, after the cut"] = "продажів: %d, після комісії",
  ["1 sale, after the cut"] = "1 продаж, після комісії",
  ["set cost"] = "вказати закупівлю",
  ["RECEIPT"] = "ЧЕК",
  ["AGAINST TODAY'S MARKET"] = "ПРОТИ СЬОГОДНІШНЬОГО РИНКУ",
  ["FINISH THIS SALE"] = "ЗАВЕРШИТИ ПРОДАЖ",
  ["%d sold at %s"] = "%d продано по %s",
  ["Auction house"] = "Аукціон",
  ["Auction house, 5%"] = "Аукціон, 5%",
  ["%d%% above"] = "на %d%% дорожче",
  ["%d%% under"] = "на %d%% дешевше",
  ["at the market"] = "за ринковою ціною",
  ["you %s"] = "ви %s",
  ["Paid each"] = "Закупівля за штуку",
  ["SAVE"] = "ЗБЕРЕГТИ",
  ["%d MORE IN BAGS · SELL"] = "ЩЕ %d У СУМКАХ · SELL",
  ["1 MORE IN BAGS · SELL"] = "ЩЕ 1 У СУМКАХ · SELL",
  ["sold today at %s"] = "продано сьогодні о %s",
  ["sold %s at %s"] = "продано %s о %s",
  ["sold, the money is in your mail"] = "продано, гроші чекають у пошті",
  ["This sale could not be matched to its stock."] = "Цей продаж не вдалося пов'язати із запасом.",
  ["%d DAYS"] = "%d ДНІВ",
  ["TODAY"] = "СЬОГОДНІ",
  ["YESTERDAY"] = "УЧОРА",
  ["SUN"] = "НД",
  ["MON"] = "ПН",
  ["TUE"] = "ВТ",
  ["WED"] = "СР",
  ["THU"] = "ЧТ",
  ["FRI"] = "ПТ",
  ["SAT"] = "СБ",
  ["YOU GOT"] = "ОТРИМАНО",
  ["%d here · all on goldcap.gg"] = "тут %d · усі на goldcap.gg",
  ["cost known for %d of %d"] = "закупівля відома: %d з %d",
  ["%s of %s"] = "%s з %s",
  ["%s · gold %s, bags %s"] = "%s · золото %s, сумки %s",
  ["set the riding cost: %s"] = "вкажіть ціну верхової їзди: %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d ДН.",
  ["profit · synced %s ago"] = "прибуток · синхр. %s тому",
  ["after the AH cut · synced %s ago"] = "чистими · синхр. %s тому",
  ["BEST SALE"] = "НАЙКРАЩИЙ ПРОДАЖ",
  ["%s profit"] = "%s прибутку",
  ["no sale with a known profit yet"] = "поки немає продажів із відомим прибутком",
  ["OPEN SELL"] = "ВІДКРИТИ SELL",
  ["Find an item"] = "Знайти предмет",
  ["JUST SOLD"] = "ЩОЙНО ПРОДАНО",
  ["reaches goldcap.gg on /reload or logout"] = "потрапить на goldcap.gg після /reload або виходу",
  ["ON GOLDCAP.GG"] = "НА GOLDCAP.GG",
  ["latest %d of %d · the rest on goldcap.gg"] = "останні %d з %d · решта на goldcap.gg",
  ["last %d days"] = "за %d дн.",
  ["%d sales · %s"] = "продажів: %d · %s",
  ["1 sale · %s"] = "1 продаж · %s",
  ["You got"] = "Ви отримали",
  ["You paid (%s)"] = "Ви заплатили (%s)",
  ["%s each"] = "%s за шт.",
  ["Sniper"] = "снайпер",
  ["BUY list"] = "список BUY",
  ["set by you"] = "вказано вами",
  ["the auction house"] = "аукціон",
  ["crafted"] = "крафт",
  ["The profit is worked out once the money arrives."] = "Прибуток порахується, коли надійдуть гроші.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap не бачив цієї покупки, тому прибуток показати не можна. Вкажіть, скільки вона вам коштувала, у вкладці SELL.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "Ваші продажі з'являться тут, коли ви відкриєте поштову скриньку з увімкненим GoldCap.",
  ["List something in SELL first."] = "Спершу виставте щось у вкладці SELL.",
  ["No sales match “%s” today."] = "Сьогодні немає продажів за запитом «%s».",
  ["No sales match “%s” in these %d days."] = "Немає продажів за запитом «%s» за ці %d днів.",
  ["No sales today."] = "Сьогодні продажів немає.",
  ["No sales in these %d days."] = "За ці %d днів продажів немає.",
  -- Strings that had stayed English here: the BUY tab, the Sell decks and chips, the Deals boards, imports and chat lines.
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · треба %d · є %d · купити %d · %s",
  [" · watching"] = " · відстежується",
  ["%d items for %s (%s, %s)"] = "предметів: %d для %s (%s, %s)",
  ["%d lines"] = "рядків: %d",
  ["%d lines · %d to buy · %d at the vendor"] = "рядків: %d · купити: %d · у торговця: %d",
  ["%d lines · %d to buy · %d to craft · %d at the vendor"] =
    "рядків: %d · купити: %d · скрафтити: %d · у торговця: %d",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · %s за шт. · %s",
  ["..."] = "...",
  ["ACTION"] = "ДІЯ",
  ["Above this 24-hour rise the resale exit price is treated as spike-inflated and priced down."] =
    "Якщо ціна за 24 години зросла сильніше за це, ціна перепродажу вважається роздутою стрибком і занижується.",
  ["Alerts"] = "Сповіщення",
  ["BUY"] = "ВЗЯТИ",
  ["BUY %d"] = "КУПИТИ %d",
  ["Buy run"] = "закупівля BUY",
  ["COMMODITIES"] = "ТОВАРИ",
  ["Cap: %d%%"] = "Стеля: %d%%",
  ["Commodities: reagents, consumables, gems and enchants the scan found under their region price. These are the rows a live check can approve for buying."] =
    "Товари: реагенти, витратні матеріали, самоцвіти й чари, які скан знайшов дешевшими за ціну по регіону. Лише такі рядки жива перевірка може схвалити до купівлі.",
  ["From goldcap.gg: manage it there"] = "З goldcap.gg: керуйте там",
  ["Gear, pets and recipes need an import that carries the region's prices for them. Paste a fresh string from goldcap.gg."] =
    "Для спорядження, вихованців і рецептів потрібен імпорт із цінами регіону. Вставте свіжий рядок із goldcap.gg.",
  ["GoldCap could not tell which region you are playing in, so it is showing bundled US prices. /goldcap import or /goldcap companion loads your own realm's"] =
    "GoldCap не зміг визначити ваш регіон і показує вбудовані ціни US. /goldcap import або /goldcap companion завантажать ціни вашого реалму",
  ["GoldCap keeps checking them while this board is open."] = "GoldCap і далі їх перевіряє, поки відкрита ця дошка.",
  ["GoldCap realm median (unverified)"] = "Медіана реалму GoldCap (не перевірена)",
  ["GoldCap region price"] = "Ціна GoldCap по регіону",
  ["GoldCap region price (ilvl %d)"] = "Ціна GoldCap по регіону (рів. %d)",
  ["HAVE"] = "Є",
  ["HIDDEN %d"] = "СХОВАНО %d",
  ["ITEMS"] = "ПРЕДМЕТИ",
  ["FLIPS"] = "ПЕРЕПРОДАЖ",
  ["NEED"] = "ТРЕБА",
  ["NOW"] = "ЗАРАЗ",
  ["No gear, pets or recipes under their region price right now."] =
    "Зараз немає спорядження, вихованців чи рецептів, дешевших за ціну по регіону.",
  ["Nothing to watch on this board yet."] = "На цій дошці поки нічого відстежувати.",
  ["REAGENT"] = "РЕАГЕНТ",
  ["REFUSED %d"] = "ВІДМОВИ %d",
  ["Restore %s"] = "Повернути %s",
  ["The BUY tab never pays more than this share of the usual price for a line; it buys what fits and leaves the rest."] =
    "Вкладка BUY ніколи не платить за рядок більше цієї частки звичайної ціни: купує те, що вкладається, а решту залишає.",
  ["Total: %s"] = "Разом: %s",
  ["USUAL"] = "ЗАЗВИЧАЙ",
  ["auction house error"] = "помилка аукціону",
  ["auto-synced"] = "синхронізовано автоматично",
  ["bought %d for %s"] = "куплено %d за %s",
  ["buying..."] = "купівля...",
  ["cap: alert target"] = "стеля: ціль сповіщення",
  ["craft"] = "крафт",
  ["deals %s · items %s · filtered %s"] = "угоди %s · предмети %s · відсіяно %s",
  ["done"] = "готово",
  ["everything bought"] = "усе куплено",
  ["from %s"] = "від %s",
  ["deals %s · items %s"] = "угоди %s · предмети %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "сервер обрізав повний скан: угоди лише за найнижчими цінами",
  ["in bags %d · in bank %d"] = "у сумках %d · у банку %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "у сумках %d · у банку %d · у поштовій скриньці %d",
  ["in bags and bank · purchases arrive by mail"] = "у сумках і банку · покупки надходять поштою",
  ["manual import"] = "ручний імпорт",
  ["no answer from the auction house"] = "аукціон не відповів",
  ["on %s"] = "на %s",
  ["pasted"] = "вставлено",
  ["plan updated on goldcap.gg"] = "план оновлено на goldcap.gg",
  ["price moved to %s"] = "ціна стала %s",
  ["removed %d duplicate purchase record left by a mail-scan bug"] =
    "видалено %d дубльований запис купівлі, залишений помилкою сканування пошти",
  ["removed %d duplicate sale record left by a mail-scan bug"] =
    "видалено %d дубльований запис продажу, залишений помилкою сканування пошти",
  ["spent %s · left ~%s"] = "витрачено %s · лишилося ~%s",
  ["that does not look like a GoldCap import string"] = "це не схоже на рядок імпорту GoldCap",
  ["that looks like two import strings pasted together. Paste just one"] =
    "схоже, вставлено два рядки імпорту поспіль. Вставте один",
  ["that string carried no prices"] = "у цьому рядку немає цін",
  ["that string does not name a realm"] = "у цьому рядку не вказано реалм",
  ["that string is too long to import"] = "цей рядок задовгий для імпорту",
  ["the auction house reported an error"] = "аукціон повідомив про помилку",
  ["there was nothing to import"] = "імпортувати нічого",
  ["this build of GoldCap does not know that region. Update the addon"] =
    "ця версія GoldCap не знає такого регіону. Оновіть аддон",
  ["usually cheapest around %s · %d%%"] = "зазвичай найдешевше близько %s · %d%%",
  ["vendor"] = "торговець",
  ["vs %s at the auction house · right-click to buy it whole"] = "проти %s на аукціоні · ПКМ: купити цілим",
  ["window moved back to the middle of the screen at its default size"] =
    "вікно повернуто в центр екрана зі стандартним розміром",
  ["your saved purchase records are damaged. Cost tracking is off, the rest of GoldCap is running"] =
    "збережені записи про покупки пошкоджено: облік собівартості вимкнено, решта GoldCap працює",
  ["▲%d%% over the alert target"] = "▲на %d%% вище цілі сповіщення",
  ["▲%d%% over usual"] = "▲на %d%% вище звичайного",
  ["▲%d%% over your cap"] = "▲на %d%% вище вашої стелі",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap: нагорода в золотій рамці найдорожча на аукціоні (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "1 предмет у ваших сумках на аукціоні коштує більше (+%s). Залиште його для аукціону.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "Предметів у ваших сумках, що на аукціоні коштують більше: %d (+%s). Залиште їх для аукціону.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "КУПИТИ ОДИН · %s",
  ["not enough gold"] = "недостатньо золота",
  ["set a cap first"] = "спершу задайте стелю",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · лотів: %d",
  ["%s · 1 lot"] = "%s · 1 лот",
  ["%s · over your cap"] = "%s · вище стелі",
  ["no cap for this item. Right-click the line to set one"] =
    "у цього предмета немає стелі. Задайте її правим кліком по рядку",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "КУПИТИ %d · %s",
  ["BUY · %s"] = "КУПИТИ · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "Предмет не знайдено. Зробіть Shift+клік по ньому або введіть його ID.",
  ["Item to add"] = "Додати предмет",
  ["Make a list once, buy it here at or under your price."] =
    "Складіть список один раз і купуйте тут за своєю ціною або дешевше.",
  ["Remove from the list"] = "Прибрати зі списку",
  ["or plan a whole profession on goldcap.gg"] = "або сплануйте всю професію на goldcap.gg",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "СХОВАТИ ДЕТАЛІ ▲",
  ["SHOW DETAILS ▼"] = "ПОКАЗАТИ ДЕТАЛІ ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] = "план оновлено на goldcap.gg · рядків +%d -%d",
  ["~ goldcap.gg market value, no live quote yet"] =
    "~ ринкова вартість goldcap.gg, живого котирування ще немає",
  ["→ needs price"] = "→ потрібна ціна",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "Гра ще не завантажила предметів: %d, їх не додано. Експортуйте знову трохи згодом.",
  ["%s and %d more"] = "%s і ще %d",
  ["+ New"] = "+ Новий",
  ["Add to favourites"] = "Додати до обраного",
  ["Added %d items to %s."] = "Додано предметів: %d (список «%s»).",
  ["%s (%d versions)"] = "%s (версій: %d)",
  ["Added %d× %s to %s."] = "Додано: %d× %s (список «%s»).",
  ["Added %d× %s to a new list, %s."] = "Додано: %d× %s (новий список «%s»).",
  ["Copy as a TSM item list"] = "Скопіювати як список предметів TSM",
  ["Copy for Auctionator"] = "Скопіювати для Auctionator",
  ["Delete"] = "Видалити",
  ["Delete %s? This cannot be undone."] = "Видалити «%s»? Це не можна скасувати.",
  ["Delete this list…"] = "Видалити список…",
  ["Export"] = "Експорт",
  ["From goldcap.gg: rename or remove it there"] = "З goldcap.gg: перейменовуйте й видаляйте там",
  ["GoldCap: Import a list"] = "GoldCap: імпорт списку",
  ["Import a list…"] = "Імпортувати список…",
  ["One list per subgroup"] = "Список на кожну підгрупу",
  ["Import into this list…"] = "Імпортувати в цей список…",
  ["Imported %s with %d items."] = "Список «%s» імпортовано, предметів: %d.",
  ["List %d"] = "Список %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "Списки надходять із goldcap.gg через Companion, а свій можна створити тут кнопкою «+ Новий».",
  ["Lists: click to switch, make, import or export one"] =
    "Списки: натисніть, щоб змінити, створити, імпортувати або експортувати список",
  ["Move down"] = "Перемістити нижче",
  ["Move up"] = "Перемістити вище",
  ["Name this list"] = "Назва списку",
  ["New list"] = "Новий список",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "Вставте список із goldcap.gg, TSM або Auctionator і натисніть «Імпорт».",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "Вставте список із goldcap.gg, TSM або Auctionator і натисніть «Імпорт». Предмети додадуться до «%s».",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Натисніть Ctrl+C, щоб скопіювати, потім імпортуйте на вкладці покупок в Auctionator.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] =
    "Натисніть Ctrl+C, щоб скопіювати, потім імпортуйте в групу TSM.",
  ["Remove from favourites"] = "Прибрати з обраного",
  ["Rename…"] = "Перейменувати…",
  ["Save"] = "Зберегти",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "Гра не змогла визначити, що це за предмети: %s. Додайте їх Shift+кліком у поле предмета.",
  ["There are no items in this list."] = "У цьому списку немає предметів.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "Це стиснений експорт групи TSM, який розпакувати може лише TSM. Вставте його на goldcap.gg/list, натисніть там «Copy as TSM group» і вставте результат сюди.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "GoldCap не може прочитати такий список. Вставте список із goldcap.gg, TSM або Auctionator.",
  ["in game"] = "у грі",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "Реагенти зі списку, які продає торговець. Натисніть Ctrl+C, щоб скопіювати список.",
  ["Vendor list"] = "Список для торговця",
  ["run imported: %s (%d lines)"] = "список імпортовано: %s (рядків: %d)",
  ["the run string is not valid"] = "рядок списку пошкоджено",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "наступна покупка: %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "Додати",
  ["Added %d items to a new list, %s."] = "Додано предметів: %d (новий список «%s»).",
  ["Clear"] = "Очистити",
  ["Could not read: %s."] = "Не вдалося прочитати: %s.",
  ["Items to add: %d (%s)"] = "До додавання: %d (%s)",
  ["Recent:"] = "Нещодавні:",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Зробіть Shift+клік по предметах, введіть назву або ID предмета з x і кількістю: 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "У НАЯВНОСТІ",
  ["Back to %s"] = "До списку «%s»",
  ["Click to buy it here. Right-click to add it to a list."] =
    "Клік купує тут. Правий клік додає до списку.",
  ["Close search"] = "Закрити пошук",
  ["How many"] = "Скільки",
  ["Loading more results…"] = "Завантажуємо ще результати…",
  ["More results"] = "Ще результати",
  ["Nothing on sale for “%s”."] = "За запитом «%s» нічого не продається.",
  ["On sale for “%s”: %d"] = "Знайдено за запитом «%s»: %d",
  ["Open the auction house to search what's on sale."] =
    "Відкрийте аукціон, щоб шукати серед того, що продається.",
  ["PRICE FROM"] = "ЦІНА ВІД",
  ["Search again"] = "Шукати знову",
  ["Searching the auction house for “%s”…"] = "Шукаємо «%s» на аукціоні…",
  ["The auction house did not answer. Search again."] = "Аукціон не відповів. Повторіть пошук.",
  ["Waiting for the auction house…"] = "Чекаємо на аукціон…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "цей рецепт робить з одного матеріалу кілька різних предметів (просіювання, дроблення, помел), тому собівартість не рахується",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d: покупку не знайдено ні в цього персонажа, ні в інших твоїх персонажів",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d: куплено лише %d, для решти немає ціни",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d: отримано просіюванням, дробленням або помелом, не куплено",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d: куплено в різних варіантах, тому незрозуміло, який використано",
  ["%s: %d at the vendor price, %s each"] =
    "%s: %d за ціною торговця, %s за штуку",
  ["%s: priced from another character's purchases"] =
    "%s: ціну взято з покупок іншого персонажа",
  ["%s: %d at the market price, %s each"] =
    "%s: %d за ринковою ціною, по %s за штуку",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "Частина цієї вартості є оцінкою: реагенти, яких ви не купували, пораховано за їхньою поточною ціною на аукціоні",
  ["Vendor"] =
    "Торговець",
  ["SELLING %d"] = "ПРОДАЮ %d",
  ["NOT SELLING %d"] = "НЕ ПРОДАЮ %d",
  ["POST lists these"] = "їх виставляє ВИСТАВИТИ",
  ["Tick one to have POST list it."] = "Позначте предмет, і ВИСТАВИТИ його виставить.",
  ["Selling"] = "Продаю",
  ["Not selling"] = "Не продаю",
  ["POST lists it, and so does the key for posting the next item."] = "Виставляють ВИСТАВИТИ і клавіша для наступного предмета.",
  ["POST passes it by. Click the item to post it from the bar below."] = "ВИСТАВИТИ його пропускає. Клацніть по предмету, щоб виставити його з панелі внизу.",
  ["Marked for you: you bought it on DEALS."] = "Позначено саме: ви купили це на вкладці DEALS.",
  ["Click to change."] = "Клацніть, щоб змінити.",
  ["Done for this visit"] = "На цей захід готово",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "ВИСТАВИТИ пропускає його, доки ви не закриєте аукціон. Клацніть, щоб ВИСТАВИТИ знову його виставляв.",
  ["Mark what to sell with the circle"] = "Позначте кружком, що продавати",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "Скільки принесе все, що виставить ВИСТАВИТИ, якщо продасться за цими цінами, за вирахуванням 5% комісії аукціону.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "Скільки принесуть ваші лоти, якщо продадуться всі, за вирахуванням 5% комісії аукціону.",
  ["HOW MANY"] = "СКІЛЬКИ",
  ["MAX"] = "УСЕ",
  ["skipped"] = "пропущено",
  ["posted"] = "виставлено",
  ["POST"] = "ВИСТАВИТИ",
  ["SKIP"] = "ПРОПУСТИТИ",
  ["then %s"] = "далі %s",
  ["need %d"] = "треба %d",
  ["need %d · have %d"] = "треба %d · є %d",
  ["cap %s"] = "стеля %s",
  ["no cap"] = "без стелі",
  ["%s under your cap"] = "на %s нижче стелі",
  ["at your cap"] = "рівно стеля",
  ["for %d"] = "за %d шт.",
  ["goes into %s"] = "для %s",
  ["market price"] = "ринкова ціна",
  ["craft %d× (%d per craft)"] = "крафт %d× (по %d за крафт)",
  ["%s spent"] = "витрачено %s",
  ["No list yet"] = "Списку поки немає",
  ["Add to %s"] = "До списку «%s»",
  ["Add to a new list"] = "До нового списку",
  ["Add %d to a list"] = "Додати %d до списку",
  ["Checking %d gear, pets and recipes…"] = "Перевіряємо спорядження, вихованців і рецепти (%d)…",
  ["Deals appear here as the auction house answers."] = "Угоди з’являться тут у міру відповідей аукціону.",
  ["checking items %d of %d"] = "перевірка предметів: %d з %d",
  ["deals %s · watching %d items"] = "угоди %s · відстежується предметів: %d",
  ["Flips"] = "Перепродаж",
  ["Rare finds"] = "Рідкості",
  ["No flips on this realm right now"] = "Зараз на цьому реалмі перепродувати нічого",
  ["No rare finds on this realm right now"] = "Зараз на цьому реалмі рідкостей немає",
  ["Nothing here you lack"] = "Тут немає того, чого вам бракує",
  ["Only what I lack"] = "Лише те, чого немає",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "Показує лише те, чого ще немає в колекції вашого облікового запису: вигляди, вихованців, іграшки й транспорт, а також рецепти, яких не знає цей персонаж.",
  ["Not collected"] = "Немає в колекції",
  ["Not known by this character"] = "Цей персонаж не знає",
  ["Appearance known"] = "Вигляд уже зібрано",
  ["Cheapest of %d realms"] = "Найдешевше з %d реалмів",
  ["Among the cheapest 10%% of %d realms"] = "Серед 10%% найдешевших з %d реалмів",
  ["Cheaper than 3 in 4 of %d realms"] = "Дешевше, ніж на 3 з 4 реалмів (усього %d)",
  ["Sold %d times in 30 days"] = "Продажів за 30 дн.: %d",
  ["Sold once in 30 days"] = "Один продаж за 30 дн.",
  ["last for %s %s"] = "останній за %s, %s",
  ["%d days ago"] = "%d дн. тому",
  ["1 day ago"] = "день тому",
  ["%d hours ago"] = "%d год тому",
  ["1 hour ago"] = "годину тому",
  ["less than an hour ago"] = "менше години тому",
  ["No sale seen in 30 days"] = "За 30 дн. продажів не помічено",
  ["Sold %d times in 7 days on %d realms"] = "Продажів за 7 дн.: %d, на реалмах: %d",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "Рідкість: продається рідко, тому GoldCap не називає їй ціну",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "Ласкаво просимо до GoldCap",
  ["Your GoldCap prices"] = "Ваші ціни GoldCap",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap показує свої ціни в підказках до предметів. На аукціоні у вкладці GoldCap:",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "Знаходить лоти, дешевші за звичайну ціну продажу, і перевіряє кожен перед купівлею.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "Знаходить лоти, дешевші, ніж платить торговець, або набагато дешевші за звичайну ціну.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "Оцінює все у ваших сумках. ВИСТАВИТИ виставляє по одному предмету за клік.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "Що ви продали, і прибуток з кожного продажу, де GoldCap знає, за скільки ви купили.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "Списки покупок для ремесла: купує кожен предмет не дорожче за вказану вами ціну.",
  ["No prices for your region yet"] = "Для вашого регіону цін поки немає",
  ["Only the prices GoldCap came with, from %s ago"] = "Лише вбудовані в GoldCap ціни, зібрані %s тому",
  ["Fresh prices from the Companion, %s ago"] = "Свіжі ціни від Companion, %s тому",
  ["The Companion last sent prices %s ago"] = "Companion востаннє надсилав ціни %s тому",
  ["You pasted these prices %s ago"] = "Ви вставили ці ціни %s тому",
  ["The Companion's prices could not be read"] = "Не вдалося прочитати ціни від Companion",
  ["Everyone's prices are in, from %s ago"] = "Ціни інших гравців отримано %s тому",
  ["The GoldCap Companion brought another auction house's prices."] =
    "GoldCap Companion приніс ціни іншого аукціону.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "Щоб отримати ціни цього, дочекайтеся кінця сканування тут, введіть /reload, зачекайте секунд десять і введіть /reload ще раз.",
  ["No prices from other players for this auction house yet"] =
    "Цін від інших гравців для цього аукціону поки немає",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "Немає свіжих цін для вашого світу, тому DEALS не знаходить вигідних лотів. GoldCap Companion принесе їх і сам триматиме свіжими: %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "Вставленим цінам уже %s. GoldCap Companion сам завантажує свіжі кожні 30 хвилин і приносить ваші групи з goldcap.gg: %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion не надсилав цін уже %s. Перевірте, що його запущено, його значок поруч із годинником: %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Не вдалося прочитати те, що записав Companion. Оновіть GoldCap і GoldCap Companion: %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion додає до ваших сканів скани цього аукціону від усіх гравців GoldCap, тож більше предметів мають ціну і ціни свіжіші: %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "Цін від інших гравців для цього аукціону поки немає. Якщо GoldCap Companion не запущено, запустіть його: %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "Ніхто не ділився скануванням цього аукціону вже %s",
  ["Prices from your own scans only"] = "Ціни лише з ваших сканувань",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "Ці ціни прийшли разом із GoldCap і змінюються, лише коли оновлюється сам GoldCap. Вкладці DEALS потрібні свіжі ціни вашого світу, без них вона не знайде жодної угоди.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "У GoldCap немає вбудованих цін для вашого регіону, тому DEALS не знайде угод, доки їх не принесе GoldCap Companion.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "Нові ціни потрапляють у GoldCap під час кожного входу в гру або після /reload.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS і всі ціни спираються на те, що він надіслав останнім. Перевірте, що GoldCap Companion запущено (його значок поруч із годинником), і введіть /reload.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Вставлений рядок застаріває за день. GoldCap Companion сам завантажує свіжі ціни кожні 30 хвилин.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "З такими старими цінами DEALS може показувати угоди, яких уже немає. GoldCap Companion сам завантажує свіжі ціни кожні 30 хвилин.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap не зміг прочитати те, що записав Companion (%s). Оновіть GoldCap і GoldCap Companion, потім введіть /reload.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "Ваші сканування поєднуються зі скануваннями інших гравців GoldCap: для кожного предмета береться свіжіша ціна.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "Ваші сканування й далі працюють. Перевірте, що GoldCap Companion запущено (його значок поруч із годинником), і введіть /reload.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "Поки що працюють ваші сканування. Якщо GoldCap Companion не запущено, запустіть його й введіть /reload.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion запущено, і він приносить кожне сканування цього аукціону, яким діляться гравці GoldCap, але останнім часом нових не було. Ваші сканування й далі працюють.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap знає лише те, що знайшли ваші сканування цього аукціону. З GoldCap Companion ви отримуєте й сканування всіх гравців GoldCap тут: більше предметів із ціною та свіжіші ціни.",
  ["Get GoldCap Companion"] = "Встановіть GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "Невелика безкоштовна програма для Windows, macOS і Linux. Завантажує ціни вашого світу кожні 30 хвилин, обліковий запис не потрібен. Її код відкритий на GitHub.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "Невелика безкоштовна програма для Windows, macOS і Linux. Кожні 30 хвилин приносить ціни, які гравці GoldCap просканували на вашому аукціоні, обліковий запис не потрібен. Її код відкритий на GitHub.",
  ["1. Copy this link (%s) and open it in your browser:"] =
    "1. Скопіюйте посилання (%s) і відкрийте його в браузері:",
  ["2. Install GoldCap Companion and start it."] = "2. Встановіть GoldCap Companion і запустіть його.",
  ["3. Back in the game, type /reload."] = "3. Поверніться в гру та введіть /reload.",
  ["Not installed on this computer? It is here:"] = "Не встановлено на цьому комп'ютері? Він тут:",
  ["The latest version is here:"] = "Остання версія тут:",
  ["/gc companion opens this window again."] = "/gc companion знову відкриє це вікно.",
  ["Got it"] = "Зрозуміло",
  ["Don't remind me"] = "Не нагадувати",
  ["sells within a day"] = "продається за день",
  ["sells in about 1 day"] = "продається приблизно за 1 день",
  ["sells in about %d days"] = "продається приблизно за %d дн.",
  ["Sell here for %s, %s"] = "Продавайте тут за %s, %s",
  ["Sell on %s for %s, %s"] = "Продавайте на %s за %s, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "Дорожче на %s, де у вас немає персонажа: %s, %s",
  ["Among the 5 cheapest of %d realms"] = "У п'ятірці найдешевших (реалмів: %d)",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "Ціну звірено з тим, за скільки це продавалося в регіоні. Де продати найвигідніше, нижче.",
  ["Sell on"] = "Продати на",
  ["Cheapest realms"] = "Дешеві реалми",
  ["Better on"] = "Дорожче на",
  ["under a day"] = "менше дня",
  ["about 1 day"] = "близько 1 дня",
  ["about %d days"] = "близько %d дн.",
  ["top 5 of %d"] = "топ-5 з %d",
  ["this realm"] = "цей реалм",
  ["Put in the Warband Bank"] = "Покласти в банк загону",
  ["Take out to sell here"] = "Забрати й продати тут",
  ["Can't be sold"] = "Не продається",
  ["Warbound until equipped: the auction house refuses it"] = "Прив'язано до загону до вдягання: аукціон його не прийме",
  ["here: %s, %s"] = "тут: %s, %s",
  ["for %s: %s, %s"] = "для %s: %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "Потім зайдіть персонажем на цей реалм і відкрийте банк: GoldCap покаже, що забрати.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "Потім виставте його на аукціоні через вкладку «Продаж» GoldCap.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "У банку: які речі на перепродаж покласти в банк загону для іншого вашого реалму, а які забрати й продати тут. /gc route покаже список будь-де.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "Де що продається, надходить із даними регіону від Companion: поки даних немає.",
  ["Nothing in your bags sells notably better on another of your realms."] = "У сумках немає нічого, що помітно дорожче продається на іншому вашому реалмі.",
  ["What to take out of the Warband Bank shows at a bank."] = "Що забрати з банку загону, видно в банку.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "ГРУПА",
  ["Listed at or under the deal price of a group you follow (%s)"] = "Виставлено за вигідною ціною групи, на яку ви підписані, або дешевше (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "по одному",
  ["all you have"] = "усе, що є",
  ["%d h"] = "%d год",
  ["not under %d%% of usual"] = "не нижче %d%% від звичайної ціни",
  ["not under the cost to craft"] = "не нижче собівартості крафту",
  ["%d%% cheaper each time it comes back"] = "на %d%% дешевше після кожного повернення",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "Група, на яку ви підписані: %s",
  ["Marked for you: it is in a group you follow."] = "Позначено саме: це в групі, на яку ви підписані.",
  ["under group floor"] = "нижче порогу групи",
  ["the market is under your group's floor. Type a price to post anyway"] = "ринок нижче порогу вашої групи. Введіть ціну, щоб однаково виставити",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "дрібне перебиття",
  ["relisting would go under your group's floor. Hold"] = "перевиставлення пішло б нижче порогу вашої групи. Притримайте",
  ["undercut by less than your cancel setting. Hold"] = "перебили менше, ніж задано в налаштуванні зняття. Притримайте",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "Лотів до скасування: %d. Ви втратите заставу: %s. По натисканню на кожен лот, перше на ПІДТВЕРДИТИ.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "Лотів до скасування: %d. По натисканню на кожен лот, перше на ПІДТВЕРДИТИ.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "Скасувати 1 лот? Ви втратите заставу: %s. Натисніть ПІДТВЕРДИТИ.",
  ["Cancel 1 lot? Press CONFIRM."] = "Скасувати 1 лот? Натисніть ПІДТВЕРДИТИ.",
  ["CANCEL NEXT (%d)"] = "СКАСУВАТИ ЩЕ (%d)",
  ["Press again to cancel the next lot"] = "Натисніть ще раз, щоб скасувати наступний лот",
  ["Stopped: 20 seconds without a press"] = "Зупинено: 20 секунд без натискання",
  ["Stop"] = "Стоп",
  ["Forget kept items"] = "Забути збережені предмети",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "Продати торговцю показує предмети без прив'язки, за які торговець платить стільки ж, скільки аукціон після своєї комісії, лише за ціною аукціону за останні 24 години, ніколи за цінами, вбудованими в аддон. Сірі предмети лишаються кнопці продажу мотлоху у вікні торговця.",
  ["Sell to vendor"] = "Продати торговцю",
  ["Sell %d for %s"] = "Продати %d за %s",
  ["%d more after this"] = "Ще %d після цієї",
  ["Right click a line to keep that item."] = "Клацніть рядок правою кнопкою, щоб залишити цей предмет.",
  ["Never sell this"] = "Ніколи не продавати",
  ["The game sells one stack per press here."] = "Гра продає тут по одній стопці за натискання.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "Продано стопок: %d, за %s. Викуп зберігає 12 останніх продажів.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "Продано 1 стопку за %s. Викуп зберігає 12 останніх продажів.",
  ["Reagents cost %s"] = "Реагенти коштують %s",
  ["One craft sells for %s after the auction house cut"] = "Один крафт продається за %s за вирахуванням комісії аукціону",
  ["Profit %s"] = "Прибуток %s",
  ["No GoldCap price for %s"] = "Немає ціни GoldCap: %s",
  ["Worth crafting"] = "Вигідно крафтити",
  ["Sells about %s a day"] = "Продається приблизно %s раз на день",
  ["Slow seller"] = "Продається повільно",
  ["Reagents for one craft"] = "Реагенти на одне виготовлення",
  ["Sold a day on your auction house"] = "Продається за день на вашому аукціоні",
  ["under one"] = "менше одного",
  ["Profit a day if you sold them all"] = "Прибуток за день, якщо продати всі",
  ["up to %s"] = "до %s",
  ["Deposit to post one"] = "Застава за виставлення одного",
  ["%s, back when it sells"] = "%s, повернеться після продажу",
  ["Click to open the recipe. Right-click to queue it."] = "Клік відкриває рецепт. Правий клік ставить у чергу.",
  ["Not learned yet. Click to see the recipe."] = "Ще не вивчено. Клік показує рецепт.",
  ["Unlearned recipes too"] = "І невивчені рецепти",
  ["Not learned"] = "Не вивчено",
  ["The profession window's own filter hides recipes you have not learned."] = "Фільтр вікна професії приховує рецепти, які ви не вивчили.",
  ["Best profit a craft"] = "Найкращий прибуток за крафт",
  ["reagents at their cheapest quality"] = "реагенти в найдешевшій якості",
  ["Costs %s, sells for %s"] = "Коштує %s, продається за %s",
  ["%d a craft. Costs %s, sells for %s"] = "%d за крафт. Коштує %s, продається за %s",
  ["about %s a day"] = "близько %s на день",
  ["Add one craft to the queue"] = "Додати один крафт до черги",
  ["Hide this panel"] = "Сховати цю панель",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "Кнопка GoldCap біля краю вікна поверне її. У НАЛАШТУВАННЯХ, ВІДОБРАЖЕННЯ, вимикається і те, і те.",
  ["Note at vendors"] = "Нотатка у торговця",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "Показати панель GoldCap: Вигідно крафтити та черга крафту.",
  ["1 more recipe makes no profit now."] = "Ще 1 рецепт зараз не приносить прибутку.",
  ["%d more recipes make no profit now."] = "Ще рецептів без прибутку зараз: %d.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "У 1 рецепта немає ціни GoldCap на реагент або на те, що він створює.",
  ["%d have no GoldCap price for a reagent or what they make."] = "Рецептів без ціни GoldCap на реагент або результат: %d.",
  ["No recipe here has a GoldCap price yet"] = "Тут поки немає рецептів із ціною GoldCap",
  ["No recipe here makes a profit now"] = "Тут зараз немає рецептів із прибутком",
  ["This recipe"] = "Цей рецепт",
  ["In queue: %d"] = "У черзі: %d",
  ["Restock to %d"] = "Поповнити до %d",
  ["Reagents"] = "Реагенти",
  ["Sells for, after cut"] = "Продаж за вирахуванням комісії",
  ["Profit a craft"] = "Прибуток за крафт",
  ["Add to queue"] = "До черги",
  ["Restock to"] = "Поповнити до",
  ["How many crafts of %s?"] = "Скільки разів скрафтити %s?",
  ["Restock %s to how many? 0 takes it off the queue."] = "Поповнити %s до скількох? 0 прибирає з черги.",
  ["Type a whole number"] = "Введіть ціле число",
  ["Queue"] = "Черга",
  ["%d to craft"] = "Скрафтити: %d",
  ["%d to craft. Reagents for %d now"] = "Скрафтити: %d. Реагентів зараз на %d",
  ["Restock to %d: you hold %d, %d crafts"] = "Поповнити до %d: є %d, крафтів: %d",
  ["Restock to %d: you hold %d, 1 craft"] = "Поповнити до %d: є %d, потрібен 1 крафт",
  ["%d crafted, %d to go"] = "Готово: %d, лишилося: %d",
  ["Crafting %d one after another. Moving stops it."] = "Крафтить %d, одне за одним. Рух перериває крафт.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "Лоти на аукціоні ще не враховано: відкрийте на аукціоні вкладку «Продаж» GoldCap",
  ["Remove from queue"] = "Прибрати з черги",
  ["The queue is empty. Add a recipe from This recipe."] = "Черга порожня. Додайте рецепт у блоці «Цей рецепт».",
  ["Missing"] = "Бракує",
  ["about %s to buy"] = "докупити приблизно на %s",
  ["%d have no price yet"] = "Без ціни поки: %d",
  ["1 has no price yet"] = "1 поки без ціни",
  ["%d in your mailbox"] = "У пошті: %d",
  ["about %s"] = "близько %s",
  ["%s is not sold on the auction house"] = "%s не продається на аукціоні",
  ["Nothing is missing for the queue"] = "Для черги всього вистачає",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "Купувати нічого. Перед крафтом заберіть те, що чекає в пошті.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "Частина реагентів чекає в пошті. Заберіть їх перед крафтом.",
  ["Make a BUY list"] = "Створити список BUY",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "Вкладка BUY на аукціоні купує те, чого бракує, а список іде за чергою.",
  ["Craft queue"] = "Черга крафту",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "Список BUY %s готовий на вкладці BUY на аукціоні",
  ["Currency %d"] = "Валюта %d",
  ["%d in bags, %d in the Warband Bank"] = "%d у сумках, %d у банку загону",
  ["Keep in bags: %d of each"] = "Залишати в сумках: по %d",
  ["How many of each item in %s to keep in your bags?"] = "Скільки кожного предмета з %s залишати в сумках?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "Лишається в сумках: %s ×%d, його ще можна повернути торговцю",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "Лишається в сумках: %s ×%d, банк загону його не приймає",
  ["%d in bags, %d in your bank"] = "%d у сумках, %d у вашому банку",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "Лишається в сумках: %s ×%d, ваш банк його не приймає",
  ["None of your groups' items are in your bags or this bank."] = "Предметів ваших груп немає ні в сумках, ні в цьому банку.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "Предметів ваших груп немає ні в сумках, ні в цьому банку. Частина лежить у «%s»: виберіть його вгорі.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "Ви ще не підписані на жодну групу. Підпишіться на goldcap.gg у розділі «Групи», і GoldCap Companion принесе їх сюди: що з кожної лежить у сумках і в цьому банку, щоб покласти чи забрати одним натисканням.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "Скарб",
  ["Bags %d free"] = "Сумки: вільно %d",
  ["Bank %d free"] = "Банк: вільно %d",
  ["Your groups"] = "Ваші групи",
  ["bags"] = "сумки",
  ["bank"] = "банк",
  ["Store all"] = "Покласти все",
  ["Take all out"] = "Забрати все",
  ["Store"] = "Покласти",
  ["Take out"] = "Забрати",
  ["%s ×%d (%d left)"] = "%s ×%d (лишилося %d)",
  ["Nothing to move"] = "Нічого переносити",
  ["Gather"] = "Збір",
  ["Craft"] = "Крафт",
  ["Flip"] = "Перепродаж",
  ["Stock"] = "Запас",
  ["%d groups"] = "Груп: %d",
  ["%d more groups have nothing to move at this bank"] = "Ще груп, де в цьому банку нічого переносити: %d",
  ["1 more group has nothing to move at this bank"] = "Ще 1 група: у цьому банку нічого переносити",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "До перенесення %d",
  ["All %d"] = "Усі %d",
  ["By value"] = "За ціною",
  ["By name"] = "За назвою",
  ["No group or item matches your search."] = "Жодна група чи предмет не відповідає пошуку.",
  ["%d groups selected"] = "Вибрано груп: %d",
  ["1 group selected"] = "Вибрано 1 групу",
  ["Clear the selection"] = "Зняти вибір",
  ["Moving to %s"] = "Переносимо в %s",
  ["Moving to your bags"] = "Переносимо в сумки",
  ["Tick groups to move several at once"] = "Позначте групи, щоб перенести кілька одразу",
  ["Worth about %s"] = "Вартість близько %s",
  ["Stop moving"] = "Зупинити перенесення",
  ["%d stacks into %s"] = "Стопок: %d, у %s",
  ["1 stack into %s"] = "1 стопка у %s",
  ["%d stacks into your bags"] = "Стопок: %d, у сумки",
  ["1 stack into your bags"] = "1 стопка у сумки",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", приховано: %d",
  ["Ready now"] = "Готово зараз",
  ["Prices are up"] = "Ціни зросли",
  ["For your crafts"] = "Для крафту",
  ["Put away"] = "Прибрати",
  ["%d items sell above your usual price"] = "Продаються дорожче за звичайну ціну, предметів: %d",
  ["1 item sells above your usual price"] = "Продається дорожче за звичайну ціну: 1 предмет",
  ["Nothing sells above your usual price now"] = "Зараз нічого не продається дорожче за звичайну ціну",
  ["Reagents for the %d crafts in your queue"] = "Реагенти для черги крафту, крафтів: %d",
  ["Reagents for the craft in your queue"] = "Реагенти для крафту в черзі",
  ["Your craft queue is empty"] = "Черга крафту порожня",
  ["What you are not selling now, keeping what each group keeps"] = "Те, що ви зараз не продаєте; скільки тримає кожна група, лишається в сумках",
  ["Take out %s"] = "Забрати на %s",
  ["Take out %d stacks"] = "Забрати, стопок: %d",
  ["Take out 1 stack"] = "Забрати 1 стопку",
  ["Store %d stacks"] = "Покласти, стопок: %d",
  ["Store 1 stack"] = "Покласти 1 стопку",
  ["%d stacks"] = "Стопок: %d",
  ["1 stack"] = "1 стопка",
  ["and %d more"] = "і ще: %d",
  ["These sell above the usual price you set for their group."] = "Вони продаються дорожче за звичайну ціну, задану для їхньої групи.",
  ["Price per unit: now / usual"] = "Ціна за штуку: зараз / звичайна",
  ["Takes them out to your bags, ready for the Sell tab."] = "Забирає їх у сумки, до вкладки «Продаж».",
  ["What your craft queue needs that your bags lack, from this bank."] = "Чого бракує в сумках для черги крафту, з цього банку.",
  ["Per reagent: need / in bags / taken"] = "За реагентами: треба / у сумках / заберемо",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "Крім того, що продається дорожче за звичайну ціну, і того, що потрібно черзі крафту.",
  ["Carry to another realm"] = "Перевезти на інший реалм",
  ["Put in"] = "Покласти",
  ["Make room"] = "Звільнити місце",
  ["Put back"] = "Повернути",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "Переносить у «%s» кожну стопку із сумок, яку він приймає, крім каменя повернення, і запам'ятовує їх для «Повернути».",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "Забирає з «%s» те, що туди поклало «Звільнити місце». Воно потрапить у вільні комірки сумок, а не на колишні місця.",
  ["What Make room put away is in %s: switch to it to put it back."] = "Те, що прибрало «Звільнити місце», лежить у «%s»: перемкніться туди, щоб повернути.",
  ["Make room has put nothing away to bring back."] = "«Звільнити місце» нічого не прибирало, повертати нічого.",
  ["Prices from the Companion, %s ago"] = "Ціни від Companion, %s тому",
  ["What Make room put away is still in %s: put it back first."] = "Те, що прибрало «Звільнити місце», досі лежить у «%s»: спершу поверніть це.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "Новіша версія GoldCap зберегла те, що пам'ятає «Звільнити місце»: оновіть GoldCap, щоб ним користуватися.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap ще не знає ім'я та світ цього персонажа, тому «Звільнити місце» не може запам'ятати, що прибирає.",
  ["GROUPS"] = "ГРУПИ",
  ["ALL %d"] = "УСІ %d",
  ["MY GROUPS %d"] = "МОЇ ГРУПИ %d",
  ["MY GROUPS"] = "МОЇ ГРУПИ",
  ["Post goes through your groups only"] = "ВИСТАВИТИ йде лише вашими групами",
  ["Post goes through %s only"] = "ВИСТАВИТИ йде лише групою %s",
  ["Nothing left in this group"] = "У цій групі нічого не залишилося",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "Усе з цієї групи у ваших сумках виставлено. Оберіть УСІ, щоб побачити решту в сумках.",
  ["Nothing of this group is listed"] = "З цієї групи нічого не виставлено",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "Жоден предмет цієї групи не має лота на аукціоні. Оберіть УСІ, щоб побачити всі лоти.",
  ["Posting your groups: %d of %d done"] = "Виставляємо ваші групи: готово %d з %d",
  ["Posting %s: %d of %d done"] = "Виставляємо %s: готово %d з %d",
  ["your default from Settings"] = "ваша типова з налаштувань",
  ["%s never posts under %s"] = "%s ніколи не виставляється нижче %s",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "Кожен предмет відкривається з цією ціною. Поріг групи й далі діє, а ціна нижча за ціну купівлі й далі світиться червоним.",
  ["Sells here within a day"] = "Тут продається за день",
  ["Sells here in about 1 day"] = "Тут продається приблизно за 1 день",
  ["Sells here in about %d days"] = "Тут продається приблизно за %d дн.",
  ["Sells on %s within a day"] = "На %s продається за день",
  ["Sells on %s in about 1 day"] = "На %s продається приблизно за 1 день",
  ["Sells on %s in about %d days"] = "На %s продається приблизно за %d дн.",
  ["Sold once in 7 days"] = "Один продаж за 7 дн.",
  ["Sold %d times in 7 days"] = "Продажів за 7 дн.: %d",
  ["after the 5% cut, if it sells at the region's price"] = "за вирахуванням 5%, якщо продасться за ціною регіону",
  ["a unit, at or under the group's price of %s"] = "за штуку, за ціною групи %s або нижче",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "З групи, на яку ви підписані на goldcap.gg. Чи перепродасться, вирішувати вам.",
  ["Region price"] = "Ціна регіону",
  ["Group's price"] = "Ціна групи",
  ["at or under the group's price. Click Buy to purchase"] = "за ціною групи або дешевше. Натисніть «Купити»",
  ["price checked a moment ago. Whether it sells is your call"] = "ціну щойно перевірено. Чи продасться, вирішувати вам",
  ["GoldCap is checking prices here"] = "GoldCap перевіряє тут ціни",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "Аукціон показує в цьому списку пошуки GoldCap, тому список змінюється сам. Щоб користуватися ним самому, введіть пошук, виберіть категорію або натисніть зірочку. Тоді GoldCap не чіпатиме список, доки ви не натиснете АВТО або СКАН.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "На цій дошці Авто раз у раз перевіряє предмети, за якими стежить. Перемкніться на товари, і воно знову скануватиме ринок товарів.",
  ["Craft %d"] = "Скрафтити %d",
  ["Crafting"] = "Іде крафт",
  ["Crafting %s now. Wait for it to finish."] = "Триває крафт: %s. Зачекайте, доки він закінчиться.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "Скрафтить %d зараз, одне за одним, з тих реагентів, що взяло б вікно професії. Рух перериває крафт.",
  ["Open %s to craft it here."] = "Відкрийте %s, щоб скрафтити тут.",
  ["Open this recipe's profession to craft it here."] =
    "Відкрийте професію цього рецепта, щоб скрафтити тут.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "Реагентів не вистачає навіть на один крафт. Що докупити, написано нижче, у «Бракує».",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "Надіслати твінкам",
  ["Postage"] = "Вартість пересилання",
  ["Send all"] = "Надіслати все",
  ["1 mail to 1 of your characters"] = "1 лист одному з ваших персонажів",
  ["%d mails to 1 of your characters"] = "Листів: %d, одному з ваших персонажів",
  ["%d mails to %d of your characters"] = "Листів: %d, ваших персонажів: %d",
  ["%s to %s"] = "%s для %s",
  ["%s to %s in one mail"] = "%s для %s одним листом",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s і %s",
  ["%s. %d stacks."] = "%s. Стопок: %d.",
  ["%s. 1 stack."] = "%s. 1 стопка.",
  ["Sending 1 mail"] = "Надсилання 1 листа",
  ["Sending %d mails"] = "Надсилання листів: %d",
  ["%s went to %s."] = "%s: надіслано персонажу %s.",
  ["%s went to %s in one mail."] = "%s: надіслано персонажу %s одним листом.",
  ["Sending %s to %s now."] = "Зараз надсилаємо %s персонажу %s.",
  ["Mail %d of %d: %s to %s"] = "Лист %d з %d: %s для %s",
  ["%d sent"] = "Надіслано: %d",
  ["Nothing to send now"] = "Зараз нічого надсилати",
  ["Follow groups on goldcap.gg to send them to your alts here."] =
    "Підпишіться на групи на goldcap.gg, щоб надсилати їх тут своїм твінкам.",
  ["Your groups have nothing in your bags beyond what they keep."] =
    "У сумках ваших груп немає нічого понад те, що вони залишають.",
  ["Your groups in your bags"] = "Ваші групи в сумках",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "Золото не надсилається ніколи, а те, що група залишає, лишається в сумках. Персональні предмети теж лишаються. У лист вміщується до 12 стопок, тож велика група йде кількома листами.",
  ["Keep %d"] = "Залишати: %d",
  ["Who sells it?"] = "Хто продає?",
  ["This character"] = "Цей персонаж",
  ["Send"] = "Надіслати",
  ["Send to %s? Press again"] = "Надіслати персонажу %s? Натисніть ще раз",
  ["Sent"] = "Надіслано",
  ["Sending"] = "Надсилання",
  ["Next"] = "Далі",
  ["Choose who it goes to, once. GoldCap remembers."] = "Виберіть отримувача один раз. GoldCap запам'ятає.",
  ["This character sells them, so they stay."] = "Їх продає цей персонаж, тож вони лишаються.",
  ["Nothing to send beyond what it keeps."] = "Понад те, що залишається, надсилати нічого.",
  ["Bound to you: a mail cannot take it."] = "Прив'язано до вас: листом це не надіслати.",
  ["Can still be refunded: a mail would end that, so it stays."] =
    "Ще можна повернути за гроші: лист це скасує, тож лишається.",
  ["Who sells %s?"] = "Хто продає %s?",
  ["Your characters on this realm"] = "Ваші персонажі на цьому реалмі",
  ["Type a name"] = "Ввести ім'я",
  ["Nobody yet"] = "Поки ніхто",
  ["gets %s"] = "отримує %s",
  ["seen today"] = "у грі сьогодні",
  ["seen yesterday"] = "у грі вчора",
  ["seen %d days ago"] = "у грі %d дн. тому",
  ["Name or Name-Realm"] = "Ім'я або Ім'я-Реалм",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "Якщо ім'я не належить вашому персонажу, GoldCap один раз перепитає перед першим листом.",
  ["Type a character name"] = "Введіть ім'я персонажа",
  ["Mail goes only to a character on this realm or a connected one."] =
    "Лист можна надіслати лише персонажу цього реалму або пов'язаного з ним.",
  ["Mail goes only to a character of your faction."] = "Лист можна надіслати лише персонажу своєї фракції.",
  ["Don't send this group"] = "Не надсилати цю групу",
  ["Send this group again"] = "Знову надсилати цю групу",
  ["Not sent"] = "Не надсилається",
  ["Not sent from this realm."] = "З цього реалму не надсилається.",
  ["Show 1 group not sent"] = "Показати 1 групу без надсилання",
  ["Show %d groups not sent"] = "Показати групи без надсилання: %d",
  ["Hide the groups not sent"] = "Сховати групи без надсилання",
  ["Every group here is set not to be sent."] = "Усі групи тут позначені як ті, що не надсилаються.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] =
    "Поштова скринька не відповіла. Перевірте сумки та вкладку «Надіслати лист».",
  ["Stopped: something is on your cursor."] = "Зупинено: на курсорі щось є.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "Немає вільної комірки в сумках, щоб розділити %s, тому цього предмета лишається більше, ніж потрібно залишити.",
  ["The split did not show up in your bags in time and was put back."] = "Відокремлена частина не з'явилася в сумках вчасно і була повернута на місце.",
  ["Stopped: the Send Mail tab already holds items."] = "Зупинено: у вкладці «Надіслати лист» уже є предмети.",
  ["Stopped: %s would not go into the mail."] = "Зупинено: %s не вдалося вкласти в лист.",
  ["Stopped."] = "Зупинено.",
  ["The Send Mail tab was closed."] = "Вкладка «Надіслати лист» закрилася.",
  ["Sent 1 mail."] = "Надіслано 1 лист.",
  ["Sent %d mails."] = "Надіслано листів: %d.",
  ["The mail to %s did not go."] = "Пошта для %s не пішла.",
  ["Postage is %s and this character has %s."] = "Вартість пересилання: %s, а в цього персонажа %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "Інші ваші персонажі з'являться тут, коли кожен із них зайде в гру з GoldCap.",
  ["Disenchant"] = "Розпилення",
  ["Disenchant next"] = "Розпилити наступний",
  ["Now"] = "Зараз",
  ["Mats pay more: about %s against %s from a vendor."] = "Матеріали вигідніші: близько %s проти %s у торговця.",
  ["A vendor pays more: %s against about %s in mats."] =
    "Торговець платить більше: %s проти приблизно %s за матеріали.",
  ["GoldCap learns what this gives the first time."] = "GoldCap дізнається, що це дає, з першого разу.",
  ["GoldCap has no price yet for what this gives."] = "У GoldCap ще немає ціни на те, що це дає.",
  ["The auction house pays more: %s after its cut."] = "Аукціон платить більше: %s після комісії.",
  ["Disenchanting"] = "Розпилюється",
  ["One press, one item. A key works too: %s, GoldCap, %s."] =
    "Одне натискання, один предмет. Можна й клавішею: %s, GoldCap, %s.",
  ["You get about"] = "Ви отримаєте приблизно",
  ["Got so far"] = "Уже отримано",
  ["GoldCap learns what these give as you disenchant."] = "GoldCap дізнається, що вони дають, під час розпилення.",
  ["In this order"] = "У такому порядку",
  ["Mats"] = "Матеріали",
  ["Never disenchant this"] = "Ніколи не розпилювати",
  ["Left out: the auction house pays more"] = "Пропущено: аукціон платить більше",
  ["Left out: a vendor pays more"] = "Пропущено: торговець платить більше",
  ["Mats: about %s"] = "Матеріали: близько %s",
  ["Vendor %s, mats about %s"] = "Торговець %s, матеріали близько %s",
  ["Disenchant anyway"] = "Однаково розпилити",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "Матеріали: що дало вам розпилення таких предметів, за сьогоднішніми цінами. Ніколи не потрапляють до списку: предмети з комплекту спорядження, предмети, які ще можна повернути чи передати, предмети з групи, на яку ви підписані, і предмети, які ви залишаєте. Клік по рядку поставить предмет наступним на розпилення. Правий клік по рядку залишить предмет.",
  ["Nothing in your bags to disenchant."] = "У сумках нічого розпилювати.",
  ["Worth disenchanting: %d"] = "Варто розпилити: %d",
  ["Not learned yet: %d"] = "Ще не вивчено: %d",
  ["The auction house pays more: %d"] = "Аукціон платить більше: %d",
  ["A vendor pays more: %d"] = "Торговець платить більше: %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "Дошка угод",
  ["Disenchant (%d)"] = "Розпилення (%d)",
  ["Hide this button"] = "Сховати цю кнопку",
  ["Click for GoldCap. Drag to move it."] = "Натисніть, щоб відкрити GoldCap. Перетягніть, щоб пересунути.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "Кнопку GoldCap біля мінікарти сховано. Щоб повернути її, введіть /gc minimap.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "Зараз нічого вигідно розпилювати: за все нижче торговець платить більше.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "Зараз нічого вигідно розпилювати: все нижче вигідніше продати.",
  ["This character does not know Disenchant."] = "Цей персонаж не володіє Розпиленням.",
  ["item level %d"] = "рівень предмета %d",
  ["%s, next"] = "%s, наступний",
  ["%s, AH pays more"] = "%s, аукціон платить більше",
  ["%s, vendor pays more"] = "%s, торговець платить більше",
  ["kept"] = "залишено",
  ["cannot be disenchanted"] = "не можна розпилити",
  ["not learned yet"] = "ще не вивчено",
  ["no price yet"] = "ще немає ціни",
  ["Kept: 1 item"] = "Залишено предметів: 1",
  ["Kept: %d items"] = "Залишено предметів: %d",
  ["Show"] = "Показати",
  ["Never disenchanted"] = "Ніколи не розпилюються",
  ["Disenchant it again"] = "Розпилювати знову",
  ["GoldCap could not disenchant these"] = "GoldCap не зміг розпилити ці предмети",
  ["Try again"] = "Спробувати знову",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] =
    "Скасувати цей лот і втратити заставу: %s. Натисніть ще раз для підтвердження",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "застава, яку втрачає скасування, може виявитися більшою за виграш від перевиставлення. Притримайте",
  ["deposit"] = "застава",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "застава %s",
  ["deposit outweighs the gain"] = "застава більша за вигоду",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "Цей предмет виставляється лише за ціле срібло. Вкажіть ціну без міді",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "Ціни з твого сканування %s тому і від Companion %s тому",
  ["Prices from your scan %s ago"] = "Ціни з твого сканування, %s тому",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "Реагент, який продає торговець, отримає ціну, щойно ти відкриєш цього торговця.",
  ["An auction house price needs at least %d listed."] =
    "Для ціни аукціону потрібно щонайменше %d шт. у продажу.",
  ["Sell for at least %s each to break even."] =
    "Продавайте не дешевше %s за шт., щоб вийти в нуль.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "Виставлено досить",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "Постійно повертається",
  ["Earns under %s"] = "Дохід менше %s",
  ["Raise: next price is %d%% higher"] = "Підняти: наступна ціна вища на %d%%",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "Уже виставлених %d шт. вистачить приблизно на %d год продажів. ВИСТАВИТИ додасть ще %d шт.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "Виставлених уже досить. Натисніть «ВИСТАВИТИ» ще раз, щоб усе одно виставити",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] =
    "Тут продається близько %d шт. за %d год.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "Тут це ніхто не купував останні %d дн. Виставляється 1 шт., щоб перевірити ціну.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "Тут це ніхто не купував за останню добу. Виставляється 1 шт., щоб перевірити ціну.",
  ["Sells about %s a day here"] = "Тут продається близько %s шт. на день",
  ["No sales here in %d days"] = "Тут немає продажів уже %d дн.",
  ["No sales here in the last day"] = "Тут немає продажів за останню добу",
  ["24 h: about %s sell a day here."] = "24 год: тут продається близько %s шт. на день.",
  ["24 h: came back unsold %d times at %d h."] = "24 год: повернень без продажу %d із терміном %d год.",
  ["Deposit %s instead of %s, returned when it sells."] =
    "Застава %s замість %s, повертається після продажу.",
  ["Post slow sellers for 24 h"] = "Повільний товар на 24 год",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "Якщо ви не обрали строк і група його не задає, товар, що продається рідше разу за виставлення або двічі повернувся непроданим, виставляється на 24 год.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "Зброя й обладунки з припискою на кшталт «of the Bear» завжди.",
  ["Came back unsold %d times since its last sale."] = "Повернень без продажу від останнього продажу: %d.",
  ["Came back unsold once since its last sale."] = "Від останнього продажу один раз повернувся непроданим.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "Сила атаки",
  ["Attack power, crit and dodge"] = "Сила атаки, крит і ухилення",
  ["Health while you level"] = "Здоров'я під час прокачування",
  ["Mana and spell crit"] = "Мана і крит заклинань",
  ["Health and mana back between fights"] = "Відновлення здоров'я і мани між боями",
  ["Less damage from hits"] = "Менше шкоди від ударів",
  ["From Equip lines"] = "З ефектів надягнутих речей",
  ["Spell damage and healing"] = "Шкода від заклинань і лікування",
  ["The weapon's damage per second"] = "Шкода зброї за секунду",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "Права рука: близько 14 сили атаки. Ліва вдвічі менше. Вогнепальна зброя, лук чи метальна зброя враховуються лише за характеристиками",
  ["Main hand, about 14 attack power"] = "Права рука: близько 14 сили атаки",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "Лук, вогнепальна зброя чи арбалет: близько 14 сили атаки. Зброя ближнього бою майже не враховується",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "Шкода жезла за секунду. Посох чи кинджал враховується лише за характеристиками",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "Подоби кота й ведмедя її не використовують, тож вона не враховується",
  ["%s · level %d"] = "%s · рівень %d",
  ["Scan %s ago"] = "Сканування %s тому",
  ["Scan again to read each version's own stats."] = "Проскануйте ще раз, щоб прочитати характеристики кожної версії.",
  ["Mount at 40"] = "Скакун до 40 рівня",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] =
    "Вибір GoldCap: частина найсильнішого набору, який можна купити за ваше золото",
  ["How HERO works"] = "Як працює HERO",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "Відкрийте BUY і купіть список там, на аукціоні. Кнопка «Вибрати стати» задає, що шукає HERO.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO: покращення спорядження для вашого персонажа з аукціону",
  ["Open BUY"] = "Відкрити BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "На аукціоні поки немає нічого, на що вистачить вашого золота.",
  ["What counts for a %s"] = "%s: що важливо",
  ["The list changes as you type"] = "Список змінюється, поки ви вводите",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "Сила, спритність, сила атаки й шкода за секунду беруться з вашого персонажа й змінюються, поки він підвищує рівень і вдягається. Змініть число, і ваші значення залишаться до скидання.",
  ["Sword, mace, fist"] = "Меч, булава, кастет",
  ["Dagger"] = "Кинджал",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "За зброєю в правій руці. Для удару в спину потрібен кинджал.",
  ["Reset to %s"] = "Скинути (%s)",
  ["Gold for your mount"] = "Золото на скакуна",
  ["Riding at level 40"] = "Верхова їзда з 40 рівня",
  ["Gold you carry"] = "Золото при собі",
  ["Your bags"] = "Ваші сумки",
  ["Each stack at the better of a vendor and the AH"] = "Кожна стопка за кращою ціною: у торговця чи на аукціоні",
  ["%d items fetch more on the AH"] = "Предметів, дорожчих на аукціоні: %d",
  ["%s more than a vendor pays"] = "На %s більше, ніж дасть торговець",
  ["The upgrade on your list leaves %s toward it."] = "Після покращення зі списку на скакуна залишиться %s.",
  ["The %d upgrades on your list leave %s toward it."] = "Після покращень зі списку (%d) на скакуна залишиться %s.",
  ["Riding cost"] = "Ціна верхової їзди",
  ["%s at the trainer. Type your own after a discount."] = "%s у вчителя. Зі знижкою введіть свою ціну.",
  ["Share in chat"] = "Поділитися в чаті",
  ["Upgrades"] = "Покращення",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "Вибрати стати",
  ["%d-day median price"] = "Медіанна ціна за %d дн.",
  ["%d min ago"] = "%d хв тому",
  ["%d h ago"] = "%d год тому",
  ["%d of %d sold · %d left"] = "продано %d з %d · залишилось %d",
  ["%d listed · none sold yet"] = "виставлено %d · поки нічого не продано",
  ["SOLD SO FAR"] = "УЖЕ ПРОДАНО",
  ["nothing yet"] = "поки нічого",
  ["one sale"] = "один продаж",
  ["%d sales"] = "продажів: %d",
  ["SOLD OUT %d"] = "РОЗПРОДАНО %d",
  ["all %d sold · money in your mailbox"] = "продано всі %d · гроші в поштовій скриньці",
  ["all %d sold · money arrives in %d min"] = "продано всі %d · гроші прийдуть через %d хв",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "продано всі %d за %s · куплено за %s · гроші в поштовій скриньці",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "продано всі %d за %s · куплено за %s · гроші прийдуть через %d хв",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "З МИНУЛОГО РАЗУ · 1 ПРОДАЖ",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "З МИНУЛОГО РАЗУ · ПРОДАЖІВ: %d",
  ["%s waiting in your mailbox"] = "%s чекають у поштовій скриньці",
  ["%s on its way to your mailbox"] = "%s у дорозі до поштової скриньки",
  ["Waiting in your mailbox"] = "Чекає у поштовій скриньці",
  ["On its way to your mailbox"] = "У дорозі до поштової скриньки",
  ["%s profit on %d of %d sales"] = "%s прибутку з %d із %d продажів",
  ["+%d more"] = "ще +%d",
  ["STILL ON THE AH %s after the 5%% cut"] = "ЩЕ НА АУКЦІОНІ %s після комісії 5%%",
  ["Sold-out lots leave once you open the mail"] = "Розпродані лоти зникнуть, коли відкриєш пошту",
  ["%s listed"] = "%s виставлено",
  ["%s too pricey"] = "%s задорого",
  ["%s · CHECKED %s AGO"] = "%s · ПЕРЕВІРЕНО %s ТОМУ",
  ["%s · CHECKED LIVE %s AGO"] = "%s · ПЕРЕВІРЕНО НАЖИВО %s ТОМУ",
  ["AH %s"] = "Аукціон %s",
  ["AH VALUE"] = "ЦІНА НА АУКЦІОНІ",
  ["BUY LESS"] = "КУПИТИ МЕНШЕ",
  ["CLICK"] = "КЛАЦ",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "ПОТРІБНО %s НА ЦЬОМУ ПЕРСОНАЖІ",
  ["NEEDS GOLD"] = "БРАКУЄ ЗОЛОТА",
  ["NOT CHECKED YET"] = "ЩЕ НЕ ПЕРЕВІРЕНО",
  ["Over your limit by"] = "Вище за ваш ліміт на",
  ["RARE FIND"] = "РІДКІСНА ЗНАХІДКА",
  ["RETURN"] = "ДОХІДНІСТЬ",
  ["RMB"] = "ПКМ",
  ["SAFE"] = "БЕЗПЕЧНО",
  ["SAFE · LIVE %s AGO"] = "БЕЗПЕЧНО · НАЖИВО %s ТОМУ",
  ["SELLS PER DAY"] = "ПРОДАЖІВ НА ДЕНЬ",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "Найдешевший коштує %s. Вигідно лише дешевше за %s — це %d%% від ціни на аукціоні %s.",
  ["The cheapest costs %s. It's a deal only under %s."] =
    "Найдешевший коштує %s. Вигідно лише дешевше за %s.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "Найдешевший коштує %s. Вигідно лише дешевше за %s; торговець платить %s.",
  ["VENDOR PAYS"] = "ТОРГОВЕЦЬ ПЛАТИТЬ",
  ["WATCHING"] = "ВІДСТЕЖУЄТЬСЯ",
  ["WON'T BUY"] = "НЕ КУПУВАТИ",
  ["YOU PAY"] = "ВИ ПЛАТИТЕ",
  ["YOUR CALL"] = "ВИРІШУВАТИ ВАМ",
  ["You make"] = "Ви отримаєте",
  ["You make about"] = "Ви отримаєте близько",
  ["cheapest %s"] = "найдешевше %s",
  ["limit %s"] = "ліміт %s",
  ["open details"] = "відкрити подробиці",
  ["resale speed unknown"] = "швидкість перепродажу невідома",
  ["stop watching"] = "перестати стежити",
  ["try it on"] = "приміряти",
  ["unknown"] = "невідомо",
  ["vendor %s"] = "торговець %s",
  ["watch it"] = "стежити",
  ["your limit %s"] = "ваш ліміт %s",
  ["your limit %s · nothing under it"] = "ваш ліміт %s · нижче нічого",
  ["ALL"] = "УСЕ",
  ["ALL %s"] = "УСІ %s",
  ["CHEAPEST LISTINGS"] = "НАЙДЕШЕВШІ ЛОТИ",
  ["COMMODITY"] = "ТОВАР",
  ["COMMODITY · %s LISTED"] = "ТОВАР · %s ВИСТАВЛЕНО",
  ["HIDE ITEM"] = "СХОВАТИ",
  ["HIDE THIS ITEM"] = "СХОВАТИ ЦЕЙ ПРЕДМЕТ",
  ["ITEM · %s LISTED"] = "ПРЕДМЕТ · %s ВИСТАВЛЕНО",
  ["SHOW THIS ITEM AGAIN"] = "ЗНОВУ ПОКАЗУВАТИ",
  ["STOP WATCHING"] = "ПЕРЕСТАТИ СТЕЖИТИ",
  ["WATCH FOR UNDER %s"] = "ЧЕКАТИ ДЕШЕВШЕ ЗА %s",
  ["WATCH THIS ITEM"] = "СТЕЖИТИ ЗА ПРЕДМЕТОМ",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "Позначити всі",
  ["Untick all"] = "Зняти всі позначки",
  ["Tick the flips to buy"] = "Позначте, що купити",
  ["ADD %d TO BUY"] =
    "ДОДАТИ %d ДО BUY",
  ["herbs, ore, potions"] = "трави, руда, зілля",
  ["gear, pets, recipes"] = "спорядження, вихованці, рецепти",
  ["buy there, sell here"] = "купити там, продати тут",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "АУКЦІОННИЙ ДІМ ЧОРНОВОДДЯ · ПІРАТСЬКА БУХТА, ПРИБАМБАСЬК, КРУГОЗІР",
  ["Blackwater flips"] =
    "Перепродаж із Чорноводдя",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "Чорноводдя: що нейтральний аукціон у Піратській Бухті, Прибамбаську та Кругозорі продає дешевше, ніж аукціон вашої фракції. Купіть там, виставте вдома.",
  ["BLACKWATER"] =
    "ЧОРНОВОДДЯ",
  ["SELLS FOR"] =
    "ПРОДАЄТЬСЯ ЗА",
  ["now from %s"] =
    "зараз від %s",
  ["none listed now"] =
    "зараз немає лотів",
  ["home buys about %s a day"] =
    "удома купують близько %s на день",
  ["%d ticked"] =
    "Позначено: %d",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "після 5%% комісії, за ціною, за яку кожен предмет удома справді купують",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "Ціни Чорноводдя на %s. Найновіші завантажить /reload.",
  ["Your scan of Blackwater, %s ago."] =
    "Ваш скан Чорноводдя, %s тому.",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "Скан Чорноводдя перервався і не збережений. Йому потрібно близько 20 секунд з відкритим вікном GoldCap.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "Ваш скан Чорноводдя, %s тому: нових %d, розкуплено %d з %s.",
  ["Home prices up to %s old"] =
    "Ціни вдома: до %s тому",
  ["for %d, after the 5%% cut"] =
    "за %d шт., після 5%% комісії",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "Лише %d: удома купують близько %s на день, і продаєте не лише ви.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "Лише %d: під один предмет GoldCap займає не більше %d комірок у сумках.",
  ["AT BLACKWATER"] =
    "У ЧОРНОВОДДІ",
  ["Pay at most"] =
    "Платіть не більше",
  ["You spend"] =
    "Ви витратите",
  ["AT HOME"] =
    "УДОМА",
  ["Cheapest now"] =
    "Зараз найдешевше",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "Цій дошці потрібні ціни, за якими речі вдома справді продаються. Їх надсилає goldcap.gg через GoldCap Companion.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "Цін Чорноводдя ще немає. Їх привезе Companion з goldcap.gg: введіть /reload після його наступної синхронізації.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "Зараз у Чорноводді немає нічого, що варто везти додому.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "Це Чорноводдя, нейтральний аукціон. GoldCap читає його для дошки ЧОРНОВОДДЯ й тримає окремо від цін вашої фракції.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "Ціни отримано %s тому. Нові привезе Companion з goldcap.gg.",
  ["to buy it all: %s"] =
    "купити все: %s",
  ["They go to BUY as the list %s"] =
    "Потраплять до BUY списком «%s»",
  ["YOU MAKE"] =
    "ПРИБУТОК",
  ["YOU SPEND"] =
    "ВИ ВИТРАТИТЕ",
  ["Sells from %d%% of listings"] =
    "Продається %d%% лотів",
  ["%d%% of listings sell"] =
    "%d%% лотів продається",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS не показує предмети нижче цієї якості, якщо вони просто дешеві. Нижче ціни торговця, ваша ціна, група, на яку ви підписані, і закріплені предмети показуються як і раніше.",
  ["Poor"] = "Низька",
  ["Common"] = "Звичайна",
  ["Uncommon"] = "Незвичайна",
  ["Rare"] = "Рідкісна",
  ["Epic"] = "Епічна",
  ["You already hold %d"] = "У вас уже є: %d",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "угоди: %s",
  ["%s items"] = "предмети: %s",
  ["Your prices: %s"] = "Ваші ціни: %s",
  ["batch %s of %s"] = "пакет %s з %s",
  ["next round in %s s"] = "нове коло через %s с",
  ["Without a proven price too"] =
    "І без перевіреної ціни",
  ["Estimated from other markets"] =
    "Оцінка за іншими ринками",
  ["No estimate"] =
    "Без оцінки",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "Близько %s за %d продажами: %d тут, %d %s, %d на інших серверах",
  ["About %s from %d sales: %d here, %d %s"] =
    "Близько %s за %d продажами: %d тут, %d %s",
  ["About %s from %d sales on other servers"] =
    "Близько %s за %d продажами на інших серверах",
  ["About %s from %s's sales"] =
    "Близько %s за продажами фракції %s",
  ["about +%s"] =
    "близько +%s",
  ["%d here at %s"] =
    "%d тут по %s",
  ["%d listed here, none sold this week"] =
    "%d виставлено тут, за тиждень жодного не продано",
  ["Not seen on your auction house"] =
    "Не помічено на вашому аукціоні",
  ["At today's cheapest lot %s: %s"] =
    "За найдешевшим лотом сьогодні %s: %s",
  ["Sold %d times: %s"] =
    "Продано %d разів: %s",
  ["Sells for %s in %s"] =
    "Продається за %s у %s",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "Якщо не продасться: розпилення близько %s, торговцю %s",
  ["If it does not sell: vendor %s"] =
    "Якщо не продасться: торговцю %s",
  ["Alliance"] =
    "Альянс",
  ["Horde"] =
    "Орда",
  ["Your version (%d) sold %d times this week, about %s"] =
    "Ваша версія (%d) продана %d разів за тиждень, близько %s",
  ["Your version sold %d times this week, about %s"] =
    "Ваша версія продана %d разів за тиждень, близько %s",
  ["Your version (%d) did not sell this week"] =
    "Ваша версія (%d) не продавалася цього тижня",
  ["Your version did not sell this week"] =
    "Ваша версія не продавалася цього тижня",
  ["The game did not say which version you make"] =
    "Гра не сказала, яку версію ви зробите",
  ["No sales this week"] =
    "Продажів цього тижня не було",
  ["Sale prices by version come with the Companion"] =
    "Ціни продажу за версіями приходять через Companion",
  ["Quality %d (%d) sells for %s"] =
    "Якість %d (%d) продається за %s",
  ["Quality %d sells for %s"] =
    "Якість %d продається за %s",
  ["Sold %d times this week, item level %d"] =
    "Продано %d разів за тиждень, рівень предмета %d",
  ["Sold %d times this week"] =
    "Продано %d разів за тиждень",
  ["Sold for"] =
    "Продано за",
  ["%d sales this week, item level %d"] =
    "%d продажів за тиждень, рівень предмета %d",
  ["Sold %d times this week, about %s"] =
    "Продано %d разів за тиждень, близько %s",
  ["This version (%d) did not sell this week"] =
    "Ця версія (%d) не продавалася цього тижня",
  ["Listed across the region, every version"] =
    "Виставлено по регіону, усі версії",
  ["Version %s"] =
    "Версія %s",
  ["Auction house deals, selling and your gold in one window."] =
    "Угоди на аукціоні, продажі та ваше золото в одному вікні.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "Налаштування GoldCap містяться в його власному вікні, і кнопки нижче відкривають його. Команда /gc sniper теж відкриває та закриває це вікно.",
  ["Open GoldCap"] =
    "Відкрити GoldCap",
  ["Not bound"] =
    "Не призначена",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "Змінити їх можна в призначенні клавіш гри, у розділі GoldCap.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "нижче за звичайну ціну, SELL виставить за %s. Натисніть «Купити»",
  ["buy at %s or less, usual price %s"] = "купувати до %s, звичайна ціна %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "Купити за %s або менше: стратегія goldcap.gg «Сині та фіолетові речі» купує цю річ нижче за її звичайну ціну %s, по одній за раз, а SELL виставляє її на 24 години. Ця покупка приносить приблизно %s після комісії 5%% і застави.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "виставляється в SELL за %s на 24 години, мінус 5%% комісії та застава",
  ["held %d of %d days"] = "тримаєте %d з %d дн.",
  ["held %d days: sell it at market"] = "тримаєте %d дн.: продайте за ринковою ціною",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "НОВЕ",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "Клік: спершу найновіші рядки, за часом, коли кожен з'явився на дошці. Ще клік: звичайний порядок.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "НОВЕ позначає рядок, що з'явився на дошці після її перших рядків за цей захід на аукціон, доки він не пробуде на екрані хвилину.",
  ["Nothing on the auction house fits %d%% of your gold yet."] =
    "На аукціоні поки немає нічого, на що вистачить %d%% вашого золота.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Ваги характеристик для вашої спеціалізації (%s) і рівня задає Forever Leveling BiS. Спеціалізацію й ваги змінюйте в ньому: /bis",
  ["%s Forever Leveling BiS score"] = "%s до оцінки Forever Leveling BiS",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS цього разу не оцінив ваше спорядження, тож, доки він не відповість, діють ваги GoldCap.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "Все одно купити",
  ["%d past your limit, the dearest at %s."] = "%d шт. понад ваш ліміт, найдорожча по %s.",
  ["Past your limit. Click %s to buy."] = "Понад ваш ліміт. Натисніть «%s», щоб купити.",
  ["Set the amount to every unit up to %s: %s."] = "Поставити кількість: усе до %s, %s шт.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "Після покупки наступний лот по %s. Якщо виставити на мідяк дешевше, ці %d принесуть %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "ПРОДАЖІ",
  ["under 1 a day"] = "менше 1 на день",
  ["~%s a day"] = "~%s на день",
  ["%d%% of lots sell"] = "продаж %d%% лотів",
  ["%s up"] = "виставлено %s",
  ["THE PRICE"] = "ЦІНА",
  ["HOW IT SELLS"] = "ЯК ПРОДАЄТЬСЯ",
  ["LAST 7 DAYS"] = "ОСТАННІ 7 ДНІВ",
  ["your price: above every day"] = "ваша ціна: вища за всі дні",
  ["your price: below every day"] = "ваша ціна: нижча за всі дні",
  ["your price: at or below every day"] = "ваша ціна: не вища за жоден день",
  ["your price: above %d of %d days"] = "ваша ціна: вища за %d з %d днів",
  ["Green: that day it sold for your price or more."] = "Зелений: того дня продавали за вашою ціною або дорожче.",
  ["off the scale"] = "поза шкалою",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "Набагато вище за всі інші дні: найімовірніше лоти, що минули, а не продажі. На лінію не потрапляє.",
  ["steady"] = "ціна рівна",
  ["up %d%%"] = "зросла на %d%%",
  ["down %d%%"] = "впала на %d%%",
  ["sold for %s"] = "продавалася за %s",
  ["no sales"] = "продажів не було",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "Зелений: ціна того дня покриває цей лот і 5% аукціону.",
  ["This version sells for"] = "Ця версія продається за",
  ["Sells for"] = "Продається за",
  ["each"] = "за штуку",
  ["half of its %s sales this week went higher"] = "половина з %s продажів за тиждень дорожча",
  ["its one sale this week"] = "єдиний продаж за тиждень",
  ["%s (any)"] = "%s (будь-які)",
  ["every version, middle of the week"] = "усі версії, середина тижня",
  ["A vendor pays"] = "Торговець дасть",
  ["if it does not sell"] = "якщо не продасться",
  ["Sold this week"] = "Продано за тиждень",
  ["Sold in %d days"] = "Продано за %d дн.",
  ["Listings that sell"] = "Лоти, що продаються",
  ["Listed now"] = "Виставлено зараз",
  ["this is the only one"] = "лише цей",
  ["this one is the cheapest"] = "цей найдешевший",
  ["%s listed across all versions"] = "%s в усіх версіях",
  ["requires %d"] = "потрібен рівень %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "Золото за годину рахує монети й предмети за ціною торговця.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "Золото за годину рахує монети й предмети за ціною аукціону після комісії.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "Золото за годину рахує монети й кожен предмет за кращою ціною з торговця та аукціону.",
  ["Farming now: %s, %s an hour."] =
    "Фарм триває: %s, %s за годину.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "Фарм триває: %s. Золото за годину з'явиться після 5 хвилин фарму.",
  ["Last farm: %s, %s an hour."] =
    "Останній фарм: %s, %s за годину.",
  ["Last farm: %s, too short for gold an hour."] =
    "Останній фарм: %s, надто коротко для золота за годину.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "Монети %s. Предмети: %s у торговця, %s на аукціоні після комісії.",
  ["%d items have no AH price yet: scan the auction house."] =
    "Предметів без ціни аукціону: %d. Проскануйте аукціон.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "Найкраща здобич: %s.",
  ["Where: %s."] =
    "Де: %s.",
  ["Type /gc farm reset to start a new session."] =
    "Введіть /gc farm reset, щоб почати нову сесію.",
  ["The next loot starts a new farm session."] =
    "Наступна здобич почне нову сесію фарму.",
  ["No farm session yet: your next loot starts one."] =
    "Сесії фарму ще немає: її почне ваша наступна здобич.",
  ["LOOT"] =
    "ЗДОБИЧ",
  ["On the AH after its cut"] =
    "На аукціоні після комісії",
  ["FARMING NOW"] =
    "ФАРМ ТРИВАЄ",
  ["LAST FARM"] =
    "ОСТАННІЙ ФАРМ",
  ["%s an hour"] =
    "%s за годину",
  ["%s in %s"] =
    "%s за %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "%s поки що: золото за годину після 5 хвилин",
  ["Time farmed"] =
    "Час фарму",
  ["Coin"] =
    "Монети",
  ["Items at a vendor"] =
    "Предмети у торговця",
  ["Items on the AH after its cut"] =
    "Предмети на аукціоні після комісії",
  ["Gold an hour"] =
    "Золото за годину",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "Скільки щонайменше має коштувати одна штука у торговця або на аукціоні після комісії, щоб показати картку. Вводьте як 50s або 1g.",
  ["AH"] =
    "АУКЦІОН",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "Кожен предмет за кращою ціною з торговця та аукціону після комісії, за ціною торговця або за ціною аукціону після комісії. Монети рахуються завжди.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "ваш фарм: вкладка FARM, mini для вікна поверх гри, reset, щоб почати знову",
  ["Farm window"] =
    "Вікно фарму",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "Маленьке вікно поверх гри із золотом за годину, поки ви фармите. Перетягніть його куди зручно; + на ньому показує більше. Увімкнути чи вимкнути його можна й командою /gc farm mini.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "Вікно фарму сховано. Повернути його: /gc farm mini або кнопка біля мінімапи.",
  ["%s earned"] =
    "зароблено %s",
  ["Paused"] =
    "Пауза",
  ["Bags"] =
    "Сумки",
  ["%d free"] =
    "вільно: %d",
  ["Bags full"] =
    "Сумки повні",
  ["Open FARM"] =
    "Відкрити FARM",
  ["Show more"] =
    "Показати більше",
  ["Show less"] =
    "Показати менше",
  ["Hide"] =
    "Сховати",
  ["About your usual %s"] =
    "Як зазвичай (%s)",
  ["%d%% over your usual %s"] =
    "на %d%% більше, ніж зазвичай (%s)",
  ["%d%% under your usual %s"] =
    "на %d%% менше, ніж зазвичай (%s)",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "Перенести з TSM",
  ["TSM profile: %s"] =
    "Профіль TSM: %s",
  ["Change profile"] =
    "Інший профіль",
  ["Groups"] =
    "Групи",
  ["Items"] =
    "Предмети",
  ["Operations"] =
    "Операції",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "Кожна група стане списком BUY. Кожен предмет переноситься з кількістю поповнення з операції «Покупки» і з максимальною ціною з «Покупок» або «Снайпера»: це найбільше, що GoldCap за нього заплатить.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "Списки з минулого перенесення: %d. Їх буде оновлено, а не створено знову.",
  ["Can't be moved: %d"] =
    "Не можна перенести: %d",
  ["Battle pets: %d"] =
    "Бойові вихованці: %d",
  ["Items GoldCap cannot read: %d"] =
    "Предмети, які GoldCap не може прочитати: %d",
  ["Crafting operations: %d"] =
    "Операції «Крафт»: %d",
  ["Mailing operations: %d"] =
    "Операції «Відправлення»: %d",
  ["Vendoring operations: %d"] =
    "Операції «Продаж торговцю»: %d",
  ["Warehousing operations: %d"] =
    "Операції «Складування»: %d",
  ["Other TSM operations: %d"] =
    "Інші операції TSM: %d",
  ["Auctioning operations after the first in a group: %d"] =
    "Операції «Аукціон» після першої в групі: %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "Мінімальні ціни «Аукціону», задані формулою: %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap також зберігає копію ваших груп і налаштувань «Аукціону» для goldcap.gg. Її буде записано під час наступного /reload.",
  ["Make BUY lists"] =
    "Створити списки BUY",
  ["Asking TSM for prices: %d of %d"] =
    "Запитуємо ціни в TSM: %d з %d",
  ["BUY lists made: %d"] =
    "Створено списків BUY: %d",
  ["BUY lists updated: %d"] =
    "Оновлено списків BUY: %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "Предмети без ціни в TSM: %d. Для них BUY бере свою стелю ціни.",
  ["TSM is not loaded."] =
    "TSM не завантажено.",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM ще не завантажився. Спробуйте трохи згодом.",
  ["This TSM profile has no groups with items."] =
    "У цьому профілі TSM немає груп із предметами.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "Лікування від ваших заклинань",
  ["Ranged attack power from Equip lines"] = "Сила атаки дальнього бою з ефектів надягнутих речей",
  ["Attack power in cat and bear forms"] = "Сила атаки в подобі кота й ведмедя",
  ["Chance to crit with melee and ranged attacks"] = "Шанс криту в ближньому й дальньому бою",
  ["Chance to hit with melee and ranged attacks"] = "Шанс влучання в ближньому й дальньому бою",
  ["Chance to crit with spells"] = "Шанс криту заклинаннями",
  ["Chance to hit with spells"] = "Шанс влучання заклинаннями",
  ["Mana every 5 seconds, even while casting"] = "Мана кожні 5 секунд, навіть під час заклинань",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] =
    "Менше пропущених ударів і критів, більше ухилень, парирувань і блоків",
  ["Chance to dodge an attack"] = "Шанс ухилитися від атаки",
  ["Chance to parry an attack"] = "Шанс парирувати атаку",
  ["Chance to block with a shield"] = "Шанс заблокувати щитом",
  ["Damage a shield block stops"] = "Шкода, яку зупиняє блок щитом",
  ["Damage of spells of this school only"] = "Шкода лише від заклинань цієї школи",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "ближній бій",
  ["ranged"] = "дальній бій",
  ["caster"] = "заклинач",
  ["healer"] = "цілитель",
  ["tank"] = "танк",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Ці ваги беруться з вашого персонажа та його спеціалізації, %s, як %s. Вони змінюються, коли він росте в рівні, змінює спорядження чи витрачає очки талантів. Змініть число, і ваше залишиться до скидання.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Ці ваги беруться з вашого персонажа, як %s. Вони змінюються, коли він росте в рівні, змінює спорядження чи витрачає очки талантів. Змініть число, і ваше залишиться до скидання.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "Спорядження оцінюється для %s, як %s, за вашим вибором.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "Спорядження оцінюється для %s, як %s: очки талантів ще не витрачено.",
  ["Weighing gear for %s, as %s, from your talents."] =
    "Спорядження оцінюється для %s, як %s, за вашими талантами.",
  ["Unknown spec %s. Use one of: %s"] = "Невідома спеціалізація %s. Використайте одну з: %s",
  ["Unknown role %s. Use one of: %s"] = "Невідома роль %s. Використайте одну з: %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "Збережених ваг поки немає. Збережіть ці: /gc weights save <назва>",
  ["Saved weights: %s"] = "Збережені ваги: %s",
  ["Saved these weights as %s."] = "Ці ваги збережено як %s.",
  ["No saved weights named %s."] = "Немає збережених ваг із назвою %s.",
  ["Using your weights %s."] = "Використовуються ваші ваги %s.",
  ["%d of %d slots"] = "Слотів: %d з %d",
  ["%d upgrades for %s"] = "Покращень: %d за %s",
  ["%s left of the budget"] = "Залишилося з бюджету: %s",
  ["%s over the budget"] = "Понад бюджет: %s",
  ["%s points"] = "%s бал.",
  ["Add %d to BUY list"] = "Додати %d до списку BUY",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "Додати до списку BUY: кладе до списку найсильніший набір, який оплачує ваш бюджет. Відсоток угорі задає, яку частину вашого золота можна витратити.",
  ["Already yours: equip it, it costs nothing."] = "Уже ваше: вдягніть, це нічого не коштує.",
  ["Best set for your gold"] = "Найкращий набір на ваше золото",
  ["Your set"] = "Ваш набір",
  ["Better ones need level %d: %d levels to go."] = "Кращі потребують рівня %d: залишилося рівнів: %d.",
  ["Better ones need level %d: one level to go."] = "Кращі потребують рівня %d: залишився один рівень.",
  ["Costs more than your budget."] = "Дорожче за ваш бюджет.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "Кожен слот заповнюється, коли зважено його групу, по кілька мілісекунд за кадр. Грайте далі: нічого не зависає, а закриття HERO зупиняє зважування.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "Усі покращення тут дорожчі за ваш бюджет: найдешевше коштує %s.",
  ["Fits your budget, but the set spends it on stronger buys."] = "Вкладається в бюджет, але набір витрачає його на сильніші покупки.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap не враховує ефекти аксесуарів, сорочок і гербових накидок.",
  ["In the best set for your gold."] = "У найкращому наборі на ваше золото.",
  ["In your bags:"] = "У сумках:",
  ["On your BUY list"] = "У вашому списку BUY",
  ["On your BUY list, not a pick now"] = "У вашому списку BUY, але вже не вибір",
  ["One upgrade for %s"] = "Одне покращення за %s",
  ["Over budget"] = "Понад бюджет",
  ["Points"] = "Бали",
  ["Score"] = "Оцінка",
  ["Slot"] = "Слот",
  ["Still weighing this slot."] = "Цей слот ще зважується.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "Смуга показує, що вдягнено в кожному слоті. Число під слотом: на аукціоні є щось краще. Наведіть на слот, щоб дізнатися, чому там нічого немає.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "Позначте рядок, щоб додати його до списку Покращення, зніміть позначку, щоб прибрати. Зірка: вибір GoldCap.",
  ["Weighing the auction house"] = "Зважуємо аукціон",
  ["You wear a two-hander, so the off hand stays empty."] = "У вас дворучна зброя, тому ліва рука залишається порожньою.",
  ["You wear → best buy"] = "Вдягнено → найкраща покупка",
  ["Your DPS %s → %s (+%d%%)"] = "Ваш DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "Вибір для правої руки: дворучна зброя.",
  ["lvl %d"] = "рів. %d",
  ["up to %s of %s"] = "до %s з %s",
  ["Equip"] = "Вдягнути",
  ["You cannot change gear in combat."] = "У бою не можна змінювати спорядження.",
  ["%d points"] = "Балів: %d",
  ["1 point"] = "1 бал",
  ["HERO looks for"] = "HERO шукає",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "Вдягнено",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "Замінює %s",
  ["Empty slot"] = "Порожній слот",
  ["Best set"] = "Найкращий набір",
  ["Click the row for other choices"] = "Клацніть рядок: інші варіанти",
  ["Shift: full tooltips"] = "Shift: повні підказки",
  ["%d more"] = "ще %d",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "Усе ваше спорядження",
  ["Each stat now and with the set on"] = "Кожна характеристика зараз і з набором",
  ["What the gear itself gives, without talents and buffs."] = "Лише те, що дає саме спорядження, без талантів і бафів.",
  ["%d more stats"] = "ще характеристик: %d",
  ["1 more stat"] = "ще одна характеристика",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "Готово",
  ["Your pick"] = "Ваш вибір",
  ["Level %d"] = "Рівень %d",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "До списку BUY іде одна річ на комірку. Клацніть позначену, щоб прибрати: %s.",
  ["All of them on your BUY list"] = "Усі вже у списку BUY",
  ["One of them on your BUY list for %s"] = "Одне з них у списку BUY за %s",
  ["%d of them on your BUY list for %s"] = "З них у списку BUY: %d за %s",
  ["Your choice for this slot."] = "Ваш вибір для цього слота.",
  ["For later: the set buys only what you can wear at your level."] = "На потім: набір бере лише те, що можна вдягнути на вашому рівні.",
  ["Another choice for this slot."] = "Інший варіант для цього слота.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "Щойно",
  ["%s ago"] =
    "%s тому",
  ["shows after %d min"] =
    "з'явиться через %d хв",
  ["in %d min"] =
    "через %d хв",
  ["under %d min"] =
    "менше %d хв",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "Картка здобичі з'являється для предмета вартістю від %s або рідкісної якості й вище.",
  ["Loot cards are off."] =
    "Картки здобичі вимкнено.",
  ["farming for %s"] =
    "фарм триває %s",
  ["New session"] =
    "Нова сесія",
  ["looted"] =
    "зібрано",
  ["if you sell it all there"] =
    "якщо продати все там",
  ["Items on the AH"] =
    "Предмети на аукціоні",
  ["after the AH's %d%% cut"] =
    "після комісії аукціону %d%%",
  ["Best loot"] =
    "Найкраща здобич",
  ["Where"] =
    "Де",
  ["No items with a price yet."] =
    "Поки немає предметів із ціною.",
  ["Sells better on the AH"] =
    "Вигідніше на аукціоні",
  ["Sells better at a vendor"] =
    "Вигідніше в торговця",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "Золото за годину, найкраща здобич і місця фарму з'являться тут, поки ви фармите.",
  ["When"] =
    "Коли",
  ["Time"] =
    "Час",
  ["Earned"] =
    "Зароблено",
  ["Last sessions"] =
    "Останні сесії",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "Сесія закінчується після десяти хвилин без здобичі, коли ви виходите з гри або кнопкою Нова сесія. Зберігаються останні десять.",
  ["No finished sessions yet."] =
    "Завершених сесій поки немає.",
  ["Nothing farmed yet"] =
    "Поки нічого не нафармлено",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "Підберіть будь-яку здобич, і сесія почнеться сама. Тут будуть золото за годину, ваша найкраща здобич, де ви фармили, і ваші останні десять сесій.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "Вже немає: хтось купив раніше, або на аукціоні його більше немає",
  ["Weapons"] =
    "Зброя",
  ["Cloth"] =
    "Тканина",
  ["Leather"] =
    "Шкіра",
  ["Mail"] =
    "Кольчуга",
  ["Plate and other armor"] =
    "Лати й інша броня",
  ["Recipes"] =
    "Рецепти",
  ["Pets"] =
    "Улюбленці",
  ["Other items"] =
    "Інше",
  ["All items"] =
    "Усі предмети",
  ["%d kinds"] =
    "Типів: %d",
  ["Show on ITEMS"] =
    "Показувати на ПРЕДМЕТАХ",
  ["Show everything"] =
    "Показувати все",
  ["Min profit per item"] =
    "Мін. прибуток з предмета",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "Тут же обирається найменший прибуток з предмета. Зараз: %s.",
  ["Show deals from %s"] =
    "Показати угоди від %s",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "Встановлює мінімум прибутку цієї дошки на %s. Змінити його можна будь-коли в налаштуваннях.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "Виберіть, що показує дошка ПРЕДМЕТИ. Між скануваннями снайпер читає лише позначені зброю та броню, тож угоди з ними знаходяться швидше. Рецепти, улюбленці й інші предмети, як і раніше, надходять із повного сканування раз на 15 хвилин: зняте позначення їх лише ховає. Закріплені предмети видно завжди.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "Показувати й купувати угоду, лише якщо вона принаймні настільки нижча за ринок. Нижче ціни торговця, ваша ціна, група, за якою ви стежите, і закріплені предмети показуються завжди. 0 означає будь-яку знижку.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "Ніколи не витрачати на одну купівлю більше цієї суми. Клавіша DEALS ніколи не купує дорожче. 0 означає без ліміту.",
  ["%d sold"] = "продано %d",
  ["%d unsold"] = "не продано %d",
  ["%d up now"] = "зараз на аукціоні %d",
  ["Listed once: %s."] = "Виставлялося один раз: %s.",
  ["Listed %d times: %s."] = "Виставлялося разів: %d. З них %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "Великий ризик: одна купівля може забрати до %d%% вашого золота. Якщо вона не продасться, це золото застрягне.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "Ваші стати: %s",
  ["Your DPS %s → %s (-%d%%)"] = "Ваш DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "Що потрібно моєму спеку",
  ["Stats I pick"] = "Стати, які виберу я",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO витрачає ваше золото так, щоб вибраних статів було якомога більше. Решта не рахується.",
  ["More stats"] = "Ще стати",
  ["Fewer stats"] = "Менше статів",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "Виберіть хоча б один. До того HERO шукає те, що потрібно вашому спеку.",
  ["Your weapon gives way only to one that hits about as hard."] =
    "Ваша зброя поступиться місцем лише тій, що б'є приблизно так само сильно.",
  ["What matters more"] = "Що важливіше",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "При ×1 вибрані стати важать однаково. При ×2 стат для HERO удвічі важливіший.",
  ["The list changes as you click"] = "Список змінюється з кожним клацанням",
  ["Not an upgrade: none of the stats you picked"] = "Не покращення: немає жодного з вибраних вами статів",
  ["Your DPS"] = "Ваш DPS",
  ["HERO now looks for: %s"] = "Тепер HERO шукає: %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] =
    "Назвіть потрібні стати, наприклад /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "Ціну знижено",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "Повернень без продажу поспіль: %d. Цього тижня гравці платили за нього близько %s, тому ВИСТАВИТИ ставить %s замість %s.",
  ["Type your own price to change it."] = "Впишіть свою ціну, якщо хочете іншу.",
  ["Lower the price of gear that keeps coming back"] = "Знижувати ціну речей, що повертаються",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "Коли річ із припискою на кшталт «of the Bear» раз за разом повертається без продажу, а коштує набагато дорожче, ніж гравці платили за неї цього тижня, ВИСТАВИТИ ставить нижчу ціну, але не меншу за ту, у яку вона вам обійшлася. Потрібен GoldCap Companion.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "КУПЛЕНО ЗА",
  ["TIME LEFT"] = "ЛИШИЛОСЬ",
  ["CHEAPEST"] = "НАЙДЕШЕВШИЙ",
  ["HELD BACK %d"] = "ПРИТРИМАНО %d",
  ["POST passes these by. Click one to post it yourself."] = "ВИСТАВИТИ їх пропускає. Клацніть, щоб виставити вручну.",
  ["How often it sells"] = "Як часто продається",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "Скільки з лотів цього предмета, що закінчилися нещодавно, продалися, за даними goldcap.gg. Риска означає, що закінчилося замало лотів.",
  ["Time left"] = "Лишилося часу",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "Скільки лишилося до кінця першого з ваших лотів цього предмета. Непроданий лот повернеться поштою, а його застава пропаде.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "ОТРИМАЄШ мінус те, що ви заплатили за цей товар. Видно, лише поки GoldCap знає, скільки ви заплатили за весь товар.",
  ["%d min"] = "%d хв",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] =
    "При 0 показуються всі угоди, навіть із найменшою знижкою.",
  ["A whole stack earns at least"] = "Уся стопка приносить щонайменше",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "Щойно на КУПИТИ з'явиться блискавка. Якщо вимкнено, спершу відкривається вікно підтвердження.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "При 0 рахується будь-яке перебиття. Лоти, набагато дешевші за свою ціну, завжди потрапляють у чергу на зняття.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "У торговця: предмети, за які торговець платить стільки ж, скільки дав би аукціон.",
  ["Auction"] = "Аукціон",
  ["BUY buys in one click"] = "КУПИТИ в один клік",
  ["Beside the game's own windows"] = "Поруч із вікнами гри",
  ["Best"] = "Вигідніше",
  ["Best takes the vendor or the auction house, whichever pays more."] =
    "«Вигідніше»: торговець або аукціон, залежно від того, хто платить більше.",
  ["By the stats that matter for you on the HERO tab."] =
    "За характеристиками, які важливі для вас у вкладці HERO.",
  ["Cancel when undercut by more than"] = "Знімати, якщо перебили більше ніж на",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "Лоти, дешевші за вашу ціну, у годинах звичайних продажів. Якщо більше, угода відхиляється.",
  ["Count what you loot at"] = "Як рахувати здобич",
  ["Deals"] = "Угоди",
  ["Drag it anywhere on the screen."] = "Перетягніть його в будь-яке місце екрана.",
  ["Each item takes"] = "Рядків на предмет",
  ["Each material with its price and its chance."] = "Кожен матеріал із його ціною та шансом.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "Кожен поворот коліщатка над вікном купівлі натискає його головну кнопку: Перевір, Купити або Підтвердити.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "Для товарів, що продаються стопками. Якщо вони продаються повільно, GoldCap бере менше.",
  ["For items that have no time of their own."] = "Для предметів, які не мають власного строку.",
  ["For one item. Rare and better items always show."] =
    "За один предмет. Рідкісні й кращі показуються завжди.",
  ["From 90 to 130."] = "Від 90 до 130.",
  ["From this price"] = "Починаючи з ціни",
  ["Gold"] = "Золото",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap обирає ціну, за якою продається. «Зрівняти» бере ціну найдешевшого лота, «Нижче» ставить трохи нижче за неї.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "Допомагає розділу Where to farm на goldcap.gg. Ім'я персонажа ніколи не надсилається.",
  ["Herbs, ore, cloth, potions and other goods."] = "Трави, руда, тканина, зілля та інші товари.",
  ["Highest price to pay"] = "Найвища ціна купівлі",
  ["Hours a wall may take to sell"] = "Скільки годин може продаватися стіна",
  ["How GoldCap looks"] = "Як виглядає GoldCap",
  ["How long"] = "Строк",
  ["How many items in your bags fetch more on the auction house."] =
    "Скільки предметів у сумках коштують на аукціоні більше.",
  ["In 24 hours. The price to sell at is then lowered."] = "За 24 години. Тоді ціна продажу занижується.",
  ["In a narrow window it is always two lines."] = "У вузькому вікні завжди два рядки.",
  ["In gold, after the auction house takes its cut."] = "У золоті, після комісії аукціону.",
  ["In one buy, take at most"] = "За одну купівлю не більше",
  ["In the last 24 hours. A falling price may keep falling."] =
    "За останні 24 години. Ціна, що падає, може падати й далі.",
  ["It earns at least"] = "Приносить щонайменше",
  ["It is cheaper than usual by"] = "Дешевше за звичайне на",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "Вона з'являється з ціною і грає ваш звук угоди. Клацніть по ній, щоб закрити.",
  ["It then follows the game's master volume."] = "Тоді він іде за загальною гучністю гри.",
  ["Items you chose to keep"] = "Предмети, які ви вирішили залишити",
  ["Its profit is at least"] = "Прибуток щонайменше",
  ["Its quality is at least"] = "Якість не нижче",
  ["Leave it empty for no limit."] = "Залиште порожнім, щоб не обмежувати.",
  ["Loot and farm"] = "Здобич і фарм",
  ["Match"] = "Зрівняти",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "Ніколи не нижче за те, що ви за неї заплатили. Потрібен GoldCap Companion.",
  ["Nine to choose from. Changes after a reload."] = "На вибір дев'ять. Змінюється після перезавантаження.",
  ["Of the gold on you."] = "Від золота, яке у вас із собою.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "Від звичайної ціни. При 130% рядок може коштувати до 30% дорожче, а решта чекає.",
  ["Of what you pay for it."] = "Від суми, яку ви платите.",
  ["On average, at today's prices."] = "У середньому, за сьогоднішніми цінами.",
  ["On the BUY tab"] = "У вкладці BUY",
  ["On the DEALS list"] = "У списку DEALS",
  ["One item earns at least"] = "Один предмет приносить щонайменше",
  ["One line"] = "Один рядок",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "В один рядок уміщається вдвічі більше предметів. У два рядки подробиці стоять під назвою.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "На крок вище за найдешевший, якщо за даними аукціону так продається не повільніше.",
  ["Open GoldCap too"] = "Відкривати й GoldCap",
  ["Panel at professions"] = "Панель біля вікна професії",
  ["Part of your gold"] = "Частка вашого золота",
  ["Pick one to hear it."] = "Виберіть, щоб послухати.",
  ["Play a sound"] = "Програвати звук",
  ["Play it even when sound effects are off"] = "Грати, навіть якщо звукові ефекти вимкнено",
  ["Posting"] = "Виставлення",
  ["Purchases"] = "Покупки",
  ["Put it back"] = "Повернути",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "Поруч з ОНОВИТИ з'являється кнопка КОЛІЩАТКО. Увімкніть її, і кожен поворот коліщатка виставляє наступний предмет. Щоразу, коли ви відкриваєте аукціон, вона знову вимкнена.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "Поруч зі СКАН з'являється кнопка КОЛІЩАТКО. Увімкніть її, і кожен поворот коліщатка купує наступну угоду. Щоразу, коли ви відкриваєте аукціон, вона знову вимкнена.",
  ["Puts it back in the middle, at its first size."] =
    "Повертає його в центр екрана, до початкового розміру.",
  ["Risk checks"] = "Перевірка ризику",
  ["Saved as you change them"] = "Зберігаються одразу після зміни",
  ["Sell to vendor card"] = "Картка «Продати торговцю»",
  ["Show a card"] = "Показувати картку",
  ["Show a deal only if"] = "Показувати угоду, лише якщо",
  ["Show under an item"] = "Показувати під предметом",
  ["Size and place of the window"] = "Розмір і місце вікна",
  ["Skip it if the price fell by more than"] = "Пропустити, якщо ціна впала більше ніж на",
  ["Small window with your gold an hour"] = "Маленьке вікно із золотом за годину",
  ["So you can look away while AUTO works."] = "Щоб можна було відволіктися, поки працює АВТО.",
  ["Start and sound"] = "Запуск і звук",
  ["Start looking for deals"] = "Одразу шукати угоди",
  ["Starting price"] = "Стартова ціна",
  ["Stop at your own price"] = "Зупинка на своїй ціні",
  ["Text size"] = "Розмір тексту",
  ["The Sell to vendor card leaves them out."] = "Картка «Продати торговцю» їх не показує.",
  ["The list on SELL"] = "Список у SELL",
  ["The same as the game, or one of your own."] = "Така ж, як у грі, або своя.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "Звичайна ціна за 7 днів і скільки продається на день. Потрібен GoldCap Companion.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "Щоб натискати клавішею, призначте «DEALS: наступний крок» у розділі GoldCap у призначенні клавіш.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "Щоб натискати клавішею, призначте «SELL: виставити наступний» у розділі GoldCap у призначенні клавіш.",
  ["Tooltips"] = "Підказки",
  ["Treat a rise as a spike above"] = "Вважати зростання стрибком, якщо воно більше",
  ["Turns AUTO on for you."] = "Вмикає АВТО за вас.",
  ["Two lines"] = "Два рядки",
  ["Undercut"] = "Нижче",
  ["Units"] = "Штук",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "Зброя, обладунки, каблучки, рецепти й вихованці. Після комісії аукціону.",
  ["What disenchanting it gives"] = "Що дає розпилення",
  ["What disenchanting it is worth"] = "Скільки варте розпилення",
  ["What is worth crafting, and your craft queue."] = "Що вигідно крафтити, і ваша черга крафту.",
  ["What it sold for this week"] = "Почім продавався цього тижня",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "Що продається рідше разу за виставлення або двічі повернулося, а також речі на кшталт «of the Bear».",
  ["When a deal is found"] = "Коли знайдено угоду",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "Коли лот сягає ціни, яку ви задали на goldcap.gg, сканування зупиняється й відкривається вікно купівлі.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "Якщо вимкнено, відкрийте його вкладкою GoldCap унизу вікна аукціону або командою /gc sniper.",
  ["When you loot something valuable"] = "Коли ви підбираєте щось цінне",
  ["When you open the auction house"] = "Коли ви відкриваєте аукціон",
  ["When you post"] = "Коли ви виставляєте",
  ["Whether it is better than what you wear"] = "Чи краще це за надягнуте",
  ["Which sound"] = "Який звук",
  ["While you farm"] = "Поки ви фармите",
  ["Window"] = "Вікно",
  ["With %s on you, one buy costs up to %s."] = "У вас із собою %s, одна купівля коштує до %s.",
  ["Worse items still show when a vendor pays more than they cost."] =
    "Гірші предмети все одно показуються, якщо торговець платить за них більше, ніж вони коштують.",
  ["no limit"] = "без ліміту",
  ["Set back to %s"] = "Повернути %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "Приховано вашими налаштуваннями: %d. Це знижка, потрібна угоді, або золото, яке може взяти одна покупка.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "Цю покупку зупиняє лише частка золота, яку може взяти одна покупка. Збільште кількість, щоб купити понад неї.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "Ця покупка бере %s вашого золота. Одна покупка може взяти %s.",
  ["This buy costs %s. One buy may take %s."] = "Ця покупка коштує %s. Одна покупка може коштувати %s.",
  ["Costs more than the gold one buy may take."] = "Коштує більше золота, ніж може взяти одна покупка.",
  ["price went up"] = "ціна зросла",
  ["bought or repriced"] = "викуплений або переставлений",
  ["under your minimum profit"] = "менше за ваш мінімальний прибуток",
  ["you have enough of it"] = "у вас їх достатньо",
  ["cheaper copies are up"] = "такі самі є дешевше",
  ["reading its market"] = "читаємо його ринок",
  ["over your gold for one buy"] = "більше за ваше золото на одну купівлю",
  ["You already have as many of these as should sell soon. Sell those first."] =
    "У вас уже стільки таких, скільки має скоро продатися. Спершу продайте їх.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "Угоди, які перевірка відхилила, теж у списку, кожна з причиною. Натисніть, щоб знову їх приховати.",
  ["Click to see the deals the check refused, each with the reason."] =
    "Натисніть, щоб побачити угоди, які перевірка відхилила, кожну з причиною.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "Відхилені угоди лишаються в списку, поки вгорі світиться %s. Натисніть на нього, щоб їх приховати.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "Немає записів про цього персонажа за останні %s: гра закрилася, не встигнувши зберегтися, або ви грали на іншому комп'ютері чи без GoldCap. Куплене тоді не має закупу в SELL. Гра зберігає дані лише під час виходу з гри та після /reload, тож вводьте /reload після закупівлі.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "GoldCap не має запису про одну з останніх сесій цього персонажа. Якщо ви купили предмет тоді, він не знає, скільки ви заплатили. Клацніть на предмет, потім на кнопку «%s».",
}
