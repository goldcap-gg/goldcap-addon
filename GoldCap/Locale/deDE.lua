local _, GC = ...

-- German. Terminology follows apps/web/messages/de.json where the site has the same concept.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.deDE = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · Bedarf %d · vorhanden %d · kaufen %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d zu je %s  (%s gesamt, %s Gebühr)%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion hält das aktuell: /goldcap companion.",
  [" · %d keys"] = " · %d Schlüssel",
  [" · below cost"] = " · unter Einkaufspreis",
  [" · identity unresolved"] = " · Zuordnung ungeklärt",
  [" · stale %ds"] = " · %ds alt",
  [". Check again"] = ". Erneut prüfen",
  ["%s · commands (/goldcap works too):"] =
    "%s · Befehle (/goldcap geht auch):",
  ["open or close the GoldCap window"] =
    "GoldCap-Fenster öffnen oder schließen",
  ["scan the auction house now"] =
    "Auktionshaus jetzt scannen",
  ["find gear upgrades on the auction house"] =
    "Ausrüstungsverbesserungen im Auktionshaus finden",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "deine Wertgewichtung für Verbesserungen, etwa /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "was deine Taschen beim Händler und im Auktionshaus bringen",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "Gold fürs Reittier: Preis setzen, etwa /gc mount 100g, oder clear, share",
  ["count what you loot: on, off or clear"] =
    "Beute zählen: on, off oder clear",
  ["disenchant your gear one press at a time"] =
    "Ausrüstung entzaubern, ein Tastendruck pro Teil",
  ["what to put in and take out of the Warband Bank"] =
    "was in die Kriegsmeutenbank soll und was heraus",
  ["your recent auction house sales"] =
    "deine letzten Verkäufe im Auktionshaus",
  ["sales and buys over the last 24 hours"] =
    "Verkäufe und Käufe der letzten 24 Stunden",
  ["keep prices fresh with GoldCap Companion"] =
    "Preise aktuell halten mit GoldCap Companion",
  ["paste prices copied from goldcap.gg"] =
    "von goldcap.gg kopierte Preise einfügen",
  ["which prices GoldCap has and how old they are"] =
    "welche Preise GoldCap hat und wie alt sie sind",
  ["what GoldCap does, and how fresh your prices are"] =
    "was GoldCap macht und wie aktuell deine Preise sind",
  ["show or hide the GoldCap button by the minimap"] =
    "GoldCap-Knopf an der Minikarte zeigen oder verbergen",
  ["move the window back to the middle of the screen"] =
    "Fenster zurück in die Bildschirmmitte",
  ["%d (whole lot)"] = "%d (ganzer Posten)",
  ["%d ahead of you"] = "%d vor dir",
  ["%d at %s"] = "%d zu %s",
  ["%d caps · %s"] = "%d Preisdeckel · %s",
  ["%d days"] = "%d Tage",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "%d Angebote aus dem letzten Scan. Scan zum Aktualisieren",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d aussortiert: schwer verkäuflich oder unter deinem Mindestgewinn pro Kauf",
  ["%d held back"] = "%d zurückgehalten",
  ["%d hidden: the live check refused them"] = "%d ausgeblendet: die Live-Prüfung hat sie abgelehnt",
  ["%d hits"] = "%d Treffer",
  ["%d lines"] = "%d Zeilen",
  ["%d lots, %s asked"] = "%d Posten, %s verlangt",
  ["%d of %d"] = "%d von %d",
  ["%d of %d at or under your cap"] = "%d von %d zu deinem Deckel oder darunter",
  ["%d of %d done"] = "%d von %d erledigt",
  ["%d prices in one request · books still loading"] =
    "%d Preise in einer Anfrage · Orderbücher laden noch",
  ["%d refused by live checks. Press %s above to review them"] =
    "%d von der Live-Prüfung abgelehnt. Oben auf %s klicken, um sie zu sehen",
  ["%d units"] = "%d Stück",
  ["1 unit"] = "1 Stück",
  ["%d units · %d prices"] = "%d Stück · %d Preise",
  ["%d · %d/%d covered"] = "%d · %d/%d abgedeckt",
  ["%d/%d covered"] = "%d/%d abgedeckt",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · %s pro Stück · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s pro Stück    gesamt %s -> %s",
  ["%s ahead"] = "%s davor",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s braucht eine Zahl, zum Beispiel /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s Stück · %d Preise",
  ["%s · %s under market"] = "%s · %s unter Markt",
  ["%s · at market price"] = "%s · zum Marktpreis",
  ["%s: %d unit%s without a cost"] = "%s: %d Stück%s ohne Einkaufspreis",
  ["%s+ ahead"] = "%s+ davor",
  ["%s+, %d prices read"] = "%s+ in %d Preisen",
  ["..."] = "...",
  ["1 lot, %s asked"] = "1 Posten, %s verlangt",
  ["24h trend"] = "24h-Trend",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "Ein Strich heißt, GoldCap kennt noch nicht die Kosten jeder Einheit. Es rät sie nie aus dem Marktpreis.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "Ein Anhaltspunkt, kein Versprechen: Weiterverkauf zu 95% des importierten Marktwerts, für die Menge, die Prüfen selbst freigeben würde.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "Sind mehrere Käufe zu einer Zeile zusammengefasst, werden alle davon entfernt.",
  ["AH answered empty %ds ago"] = "Auktionshaus antwortete vor %ds leer",
  ["AH value"] = "AH-Wert",
  ["AH, cheapest version"] = "AH, günstigste Version",
  ["AUTO"] = "AUTO",
  ["AUTO · SCANNING"] = "AUTO · SCANNT",
  ["AUTO · FULL SCAN"] = "AUTO · VOLLSCAN",
  ["AVOID"] = "MEIDEN",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "Über diesem 24-Stunden-Anstieg gilt der Marktwert als Ausreißer nach oben und wird gedämpft.",
  ["Above your price: quoted %s, your price %s"] = "Über deinem Preis: Angebot %s, dein Preis %s",
  ["Alert target"] = "Alarmziel",
  ["Alerts"] = "Alarme",
  ["All"] = "Alle",
  ["Archive this run"] = "Diese Liste archivieren",
  ["Archived"] = "Archiviert",
  ["Asks for a second click to confirm."] = "Verlangt einen zweiten Klick zur Bestätigung.",
  ["At a vendor"] = "Beim Händler",
  ["At your pace you reach it at level %d."] = "In deinem Tempo erreichst du es auf Stufe %d.",
  ["At your pace you will be %s short at level 40."] = "In deinem Tempo fehlen dir auf Stufe 40 noch %s.",
  ["At your price"] = "Zu deinem Preis",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "Das Auktionshaus hat nicht geantwortet. GoldCap fragt von selbst noch einmal.",
  ["Auction House is not open"] = "Auktionshaus ist nicht geöffnet",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "Auto: lässt den vollständigen Scan durchgehend laufen und tritt sofort zurück, sobald du kaufst, durchsuche das Auktionshaus selbst oder sieh in deine Post. Klick zum Umschalten.",
  ["Avoid"] = "Meiden",
  ["BUY %d"] = "KAUFEN %d",
  ["BUY (unverified)"] = "KAUFEN (ungeprüft)",
  ["Background check"] = "Hintergrundprüfung",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "Blizzard hat die Reitkosten noch nicht veröffentlicht. Gib /gc mount und die erwarteten Kosten ein.",
  ["Blizzard's price: %s"] = "Preis von Blizzard: %s",
  ["Blizzard's price: %s · %d s left"] = "Preis von Blizzard: %s · noch %d s",
  ["Bought"] = "Gekauft",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "Der Break-even ist der niedrigste Preis, der nach der Auktionshausgebühr noch deine Kosten deckt. Darunter machst du Verlust.",
  ["Bundled %s data"] = "Mitgelieferte %s-Daten",
  ["Bundled data"] = "Mitgelieferte Daten",
  ["Buy"] = "Kaufen",
  ["Buy it whole instead"] = "Lieber ganz kaufen",
  ["Buy less"] = "Weniger kaufen",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "Kaufen: %s · %d Zeilen · %d zu kaufen · %d beim Händler · ausgegeben %s · übrig ~%s",
  ["Buy: no run selected."] = "Kaufen: keine Liste gewählt.",
  ["CANCEL %d"] = "ABBRECHEN %d",
  ["CANCEL LOT?"] = "POSTEN ABBRECHEN?",
  ["CANCELLING…"] = "WIRD ABGEBROCHEN…",
  ["CONFIRM"] = "BESTÄTIGEN",
  ["COST"] = "EINSTAND",
  ["Can't price this"] = "Kein belastbarer Preis",
  ["Cancel"] = "Abbrechen",
  ["Cancel lot"] = "Abbrechen",
  ["Cancel lot?"] = "Abbrechen?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "Diesen Posten abbrechen und die Gebühr verlieren. Zum Bestätigen erneut klicken",
  ["Cancel timed out"] = "Zeitüberschreitung beim Abbrechen",
  ["Cancelling lot…"] = "Posten wird abgebrochen…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "Bricht diese laufende Auktion ab. Sie wird NICHT neu eingestellt. Die Gebühr ist verloren, die Gegenstände kommen per Post zurück; stelle sie aus dieser Zeile wieder ein, sobald sie da sind.",
  ["Cannot post this position"] = "Diese Position kann nicht eingestellt werden",
  ["Cannot remove this entry"] = "Dieser Eintrag kann nicht gelöscht werden",
  ["Cannot repost this lot"] = "Dieser Posten kann nicht neu eingestellt werden",
  ["Cap for %s"] = "Deckel für %s",
  ["Cap: %d%%"] = "Deckel: %d%%",
  ["Capped by how fast this actually sells, not by your wallet."] =
    "Begrenzt davon, wie schnell sich das wirklich verkauft, nicht von deinem Geldbeutel.",
  ["Change the cap…"] = "Deckel ändern…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "Es liegen noch günstigere Angebote, aber beim Tempo dieses Gegenstands sind sie in Stunden weg.",
  ["Check"] = "Prüfen",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "Prüfen rechnet das am laufenden Orderbuch neu, bevor Gold fließt, und kann niedriger ausfallen, oder ablehnen, wenn sich der Markt seit dem letzten Import bewegt hat.",
  ["Checked against the live order book a moment ago."] =
    "Gerade eben gegen das laufende Orderbuch geprüft.",
  ["Checked: %d of the top %d on screen"] = "Geprüft: %d der obersten %d auf dem Bildschirm",
  ["Checking prices…"] = "Preise werden geprüft…",
  ["Checking prices: waiting for the Auction House…"] = "Preise werden geprüft: warte auf das Auktionshaus…",
  ["Checking this item's price…"] = "Preis dieses Gegenstands wird geprüft…",
  ["Checking..."] = "Prüfe ...",
  ["Clear to buy"] = "Kauf freigegeben",
  ["Click Confirm to post"] = "Bestätigen klicken zum Einstellen",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "Ein weiterer Klick bricht die laufende Auktion ab. Sie wird nicht neu eingestellt: die Gebühr ist verloren, und die Gegenstände kommen per Post zurück statt direkt in die Taschen.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "Ein weiterer Klick löscht diese handeingetragenen Kosten endgültig.",
  ["Close"] = "Schließen",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "Companion hält die Preise aktuell: /goldcap companion",
  ["Companion sync rejected:"] = "Companion-Sync abgelehnt:",
  ["Confirm"] = "Bestätigen",
  ["Confirm the cancel"] = "Abbruch bestätigen",
  ["Confirm the removal"] = "Löschen bestätigen",
  ["Copy vendor list"] = "Händlerliste kopieren",
  ["Cost per unit"] = "Kosten pro Stück",
  ["Cost unknown for %d of %d"] = "Einkaufspreis unbekannt für %d von %d",
  ["Costs more than your per-buy wallet limit allows."] =
    "Kostet mehr, als dein Limit pro Kauf zulässt.",
  ["Could not read that amount. Type it like 12g 50s."] = "Dieser Betrag ist nicht lesbar. Gib ihn so ein: 12g 50s.",
  ["Don't skip"] = "Nicht überspringen",
  ["Everything here is bought"] = "Hier ist alles gekauft",
  ["From goldcap.gg: manage it there"] = "Von goldcap.gg: dort verwalten",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap zählt jetzt, was aus deiner Beute fällt, für Dropraten auf goldcap.gg. Es behält die Namen von Kreaturen, Objekten und Orten, nie die von Spielern. Der Companion teilt das, sobald dieser Teil veröffentlicht ist. Mit /gc loot off hörst du auf.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "Ist der Companion verbunden, gehen deine Farmsitzungen an goldcap.gg. Wo farmen > Meine Farmen zeigt sie mit dem Gold pro Stunde für jeden Ort, und sie zählen beim Gold pro Stunde für jeden Ort für alle mit. Gesendet werden: Zeit, Zonen und Dungeons, die Stellen auf der Karte, an denen du geplündert hast, Beute, Stufe, Klasse, Fertigkeit in Bergbau und Kräuterkunde und Gruppengröße, nie der Name deines Charakters. Die schon gespeicherten Sitzungen gehen auch mit.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "Ist der Companion verbunden, erscheinen deine Farmsitzungen auf goldcap.gg unter Wo farmen > Meine Farmen, mit dem Gold pro Stunde für jeden Ort. Sie zählen auch beim Gold pro Stunde für alle mit, nie mit dem Namen deines Charakters.",
  ["Turn it off in %s."] =
    "Ausschalten unter %s.",
  ["Share farm sessions"] =
    "Farmsitzungen teilen",
  ["Sharing off"] =
    "Teilen aus",
  ["Farm sessions are no longer shared."] =
    "Farmsitzungen werden nicht mehr geteilt.",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "Gegenstände in deinen Taschen, die im Auktionshaus mehr bringen als beim Händler: %d (%s mehr).",
  ["Items still loading: %d. Open this again in a moment."] =
    "Gegenstände, die noch laden: %d. Öffne dies gleich noch einmal.",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "Beutezählung ist aus. Tippe /gc loot clear, um das Aufgezeichnete zu entfernen.",
  ["Loot counting is on."] = "Beutezählung ist an.",
  ["Loot record cleared."] = "Beuteaufzeichnung gelöscht.",
  ["Market"] = "Markt",
  ["Mount cost cleared."] = "Reitkosten gelöscht.",
  ["Mount cost set to %s."] = "Reitkosten auf %s gesetzt.",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "Noch kein Scan mit Ausrüstung. Öffne das Auktionshaus und lass GoldCap es scannen.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "Für deine Klasse gibt es noch keine Wertgewichte. Setze sie so: /gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] =
    "Nichts im Auktionshaus schlägt deine Ausrüstung auf deiner Stufe.",
  ["Nothing on this list matches."] = "Nichts auf dieser Liste passt.",
  ["Over cap"] = "Über dem Deckel",
  ["PRICE EACH"] = "PREIS PRO STÜCK",
  ["Play a little longer for an estimate of your pace."] =
    "Spiel noch etwas weiter, dann gibt es eine Schätzung deines Tempos.",
  ["RAISE CAP TO %s"] = "DECKEL AUF %s",
  ["SET CAP TO %s"] = "DECKEL: %s",
  ["ROAD TO 40"] = "WEG ZU STUFE 40",
  ["Raise cap to %s"] = "Deckel auf %s anheben",
  ["Restore %s"] = "%s wiederherstellen",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] =
    "Weg zu Stufe 40 mit GoldCap: %s von %s für mein Reittier (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "Weg zu Stufe 40: %s von %s (Gold %s, Taschen %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "Weg zu Stufe 40: Du hast %s (Gold %s, Taschen %s).",
  ["Runs"] = "Listen",
  ["Set cap"] = "Deckel setzen",
  ["Skip"] = "Überspringen",
  ["Skip for now"] = "Vorerst überspringen",
  ["Skipped"] = "Übersprungen",
  ["Split into reagents (craft %d×)"] = "In Reagenzien aufteilen (%d× herstellen)",
  ["Stat weights: %s"] = "Wertgewichte: %s",
  ["The rest is skipped for now"] = "Der Rest ist vorerst übersprungen",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "Dieser Client liefert keine Gegenstandswerte, daher kann GoldCap keine Ausrüstung vergleichen.",
  ["This lot holds more units than your Max units per buy."] =
    "Dieser Posten hat mehr Stück als dein „Max. Stück pro Kauf“.",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "Nächster Posten der Abbruchwarteschlange nicht gefunden. Nochmal versuchen",
  ["DISC"] = "RABATT",
  ["DONE"] = "FERTIG",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "Löscht nur handeingetragene Kosten aus „Kosten eintragen“, nie einen Kauf, den GoldCap selbst erfasst oder deiner Post zugeordnet hat.",
  ["Discount"] = "Rabatt",
  ["Discount vs market value from your GoldCap import"] =
    "Rabatt gegenüber dem Marktwert aus deinem GoldCap-Import",
  ["Duration"] = "Laufzeit",
  ["Enlarge the window to see details"] = "Fenster vergrößern, um Details zu sehen",
  ["Enter a whole quantity"] = "Ganze Stückzahl eingeben",
  ["Enter an exact positive cost"] = "Genauen positiven Einkaufspreis eingeben",
  ["Entry price (avg fill)"] = "Einstiegspreis (Ø Ausführung)",
  ["Entry total"] = "Einstieg gesamt",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "Alles andere passt. Mit mehr Gold auf diesem Charakter wäre das ein Kauf.",
  ["FIFO allocations"] = "FIFO-Zuordnung",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "Neuer Preis für diesen Gegenstand wird geholt. Gleich nochmal Einstellen drücken",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "Neuer Preis für diesen Posten wird geholt. Gleich nochmal Abbrechen drücken",
  ["Finish the pending post first"] = "Zuerst das laufende Einstellen abschließen",
  ["Finish the pending post or repost first"] =
    "Zuerst das laufende Einstellen oder Neueinstellen abschließen",
  ["Full pass over them: %.1fs"] = "Ein kompletter Durchlauf: %.1fs",
  ["Full pass over them: measuring..."] = "Ein kompletter Durchlauf: wird gemessen...",
  ["Gold tied up"] = "Gebundenes Gold",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] =
    "GoldCap kann nicht bestimmen, welcher Taschenstapel das ist",
  ["GoldCap data age"] = "Alter der GoldCap-Daten",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap prüft die obersten %d Zeilen gegen das laufende Auktionshaus, etwa alle %ds. Abgelehnte Zeilen werden ausgeblendet. Kaufen bleibt immer ein Klick, den du machst.",
  ["GoldCap value"] = "GoldCap-Wert",
  ["GoldCap: Import realm prices"] = "GoldCap: Realmpreise importieren",
  ["GoldCap's"] = "GoldCaps",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "GoldCaps Vorschlag für diesen Gegenstand und der Preis, den es nehmen würde.",
  ["Gone"] = "Weg",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "Ausgegraut heißt, der Kurs ist veraltet; Einstellen und Repost aktualisieren ihn vor dem Handeln.",
  ["HIDDEN 0"] = "VERSTECKT 0",
  ["HOLDING %d"] = "HALTEN %d",
  ["Held back from cancelling"] = "Vom Abbrechen zurückgehalten",
  ["Held back from the queue"] = "Aus der Warteschlange zurückgehalten",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "Wie viele Stunden normaler Verkäufe eine Mauer unter deinem Ausstiegspreis halten darf, bevor der Deal abgelehnt wird.",
  ["ITEM"] = "GEGENSTAND",
  ["If it clears"] = "Wenn es durchgeht",
  ["Import"] = "Importieren",
  ["Import failed:"] = "Import fehlgeschlagen:",
  ["Import from goldcap.gg to arm the sniper"] = "Importiere von goldcap.gg, um den Sniper zu aktivieren",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "Installiere den kostenlosen GoldCap Companion, damit Preise automatisch aktuell bleiben (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "Das ist der Preis, den du unterbieten musst, um schnell zu verkaufen, nicht der Wert des Gegenstands. Ein Verkäufer in Eile kann ihn weit unter Wert setzen, und GoldCap folgt ihm nicht nach unten: den tatsächlichen Einstellpreis zeigt WHAT TO DO.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "Es erfindet keine Kosten aus dem Marktpreis, also bleibt der Gewinn unbekannt, bis du welche einträgst.",
  ["Item"] = "Gegenstand",
  ["Item %d"] = "Gegenstand %d",
  ["Item level %d, below the %d your price is for"] =
    "Gegenstandsstufe %d, unter der %d, für die dein Preis gilt",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Items: Ausrüstung, Haustiere und Rezepte, bepreist gegen die Regionsreferenz aus deinem Import. Das Verkaufstempo bleibt ungemessen, daher werden sie nie SICHER. Das entscheidest du, und GoldCap prüft sie nur, solange diese Liste offen ist.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Flips: Ausrüstung, Haustiere und Rezepte, bepreist gegen die Regionsreferenz aus deinem Import. Das Verkaufstempo bleibt ungemessen, daher werden sie nie SICHER. Das entscheidest du, und GoldCap prüft sie nur, solange diese Liste offen ist.",
  ["LISTED"] = "EINGESTELLT",
  ["Language"] = "Sprache",
  ["Language changed. Type /reload to apply it everywhere."] =
    "Sprache geändert. Gib /reload ein, damit sie überall greift.",
  ["Skin"] = "Design",
  ["Reload now"] = "Jetzt neu laden",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "das gewählte Design ließ sich nicht anwenden, diese Sitzung nutzt das GoldCap-Design",
  ["Last post may still go up. Wait a minute"] = "Einstellen läuft evtl. noch. Warte 1 Minute",
  ["Level 40 reached: %s to go."] = "Stufe 40 erreicht: noch %s.",
  ["Last result: %ds ago"] = "Letztes Ergebnis: vor %ds",
  ["Last result: none yet this visit"] = "Letztes Ergebnis: bei diesem Besuch noch keins",
  ["Listed"] = "Eingestellt",
  ["Listed, all versions"] = "Eingestellt, alle Versionen",
  ["Listed at %s, far below market. Repost."] =
    "Eingestellt zu %s, weit unter Markt. Neu einstellen.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "Zu oder unter dem Preis angeboten, den du auf goldcap.gg festgelegt hast. Ob es sich weiterverkaufen lässt, schätzt du selbst ein.",
  ["Listings"] = "Angebote",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "Stellt diesen Gegenstand zum Preis in seiner Zeile ein: eine Handelsware als gesamter Taschenbestand, ein normaler Gegenstand als ein Stapel, oder die Zahl unter ANZAHL.",
  ["Live ask"] = "Aktueller Preis",
  ["Lot cancelled; wait for it to return to bags"] =
    "Posten abgebrochen; warte, bis er in die Taschen zurückkommt",
  ["MARKET"] = "MARKT",
  ["MARKET / UNIT"] = "MARKT / STÜCK",
  ["MATCH"] = "ANGLEICHEN",
  ["Market per unit"] = "Markt pro Stück",
  ["Market reference"] = "Marktreferenz",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "Bei %s einen Kauf überspringen, wenn der ganze Kauf nach der AH-Gebühr nicht mindestens diesen Betrag einbringt. Gib ihn so ein: 20c, 5s oder 1g. 0 heißt kein Minimum.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "Bei %s einen Gegenstand überspringen, wenn das einzelne Stück nach der AH-Gebühr nicht mindestens diesen Betrag einbringt. Gib ihn so ein: 45s, 1g oder 1g 50s. 0 heißt kein Minimum.",
  ["%d found under your %s minimum profit."] = "%d Funde unter deinem Mindestgewinn von %s.",
  ["Lower it in Settings to see them."] = "Senke ihn in den Einstellungen, um sie zu sehen.",
  ["%d hidden: under your %s minimum profit"] = "%d ausgeblendet: unter deinem Mindestgewinn von %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "Mit Einheit eingeben: 50c, 5s oder 1g",
  ["To buy"] = "Zu kaufen",
  ["To craft"] = "Herzustellen",
  ["Total: %s"] = "Gesamt: %s",
  ["Unknown stat %s. Use one of: %s"] = "Unbekannter Wert %s. Nutze einen von: %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "Upgrades für deine Ausrüstung im Auktionshaus: %d. Tippe /gc upgrades, um sie zu sehen.",
  ["Use the default cap"] = "Standarddeckel verwenden",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "Ab 5 % darf ein Fund unter Händlerpreis die Hälfte deines Geldes verwenden, einer unter Marktpreis ein Viertel, oder diesen Anteil, wenn größer.",
  ["Missing cost"] = "Kosten fehlen",
  ["NO LIVE PRICE YET"] = "NOCH KEIN LIVE-PREIS",
  ["YOUR LISTS"] = "DEINE LISTEN",
  ["NOTHING TO CANCEL"] = "NICHTS ABZUBRECHEN",
  ["Needs a live price check before it can be bought."] =
    "Braucht eine Live-Preisprüfung, bevor es gekauft werden kann.",
  ["Needs gold"] = "Braucht Gold",
  ["Never spend more than this share of your gold on one purchase."] =
    "Nie mehr als diesen Anteil deines Goldes für einen einzigen Kauf ausgeben.",
  ["No answer yet, listening for a minute"] = "Noch keine Antwort, wir warten eine Minute",
  ["No deals passed the safety checks right now."] =
    "Gerade hat kein Angebot die Sicherheitsprüfungen bestanden.",
  ["No deals to show, and no realm prices yet."] =
    "Keine Angebote, und noch keine Realmpreise.",
  ["No deals yet."] = "Noch keine Angebote.",
  ["No exact auction key"] = "Kein exakter Auktionsschlüssel",
  ["No exact bag stack"] = "Kein exakter Taschenstapel",
  ["No exact bag variant"] = "Keine exakte Taschenvariante",
  ["No live listings came back for this item."] =
    "Für diesen Gegenstand kamen keine Live-Angebote zurück.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "Für diesen Gegenstand gibt es noch keinen Regionspreis. Importiere erneut, sobald goldcap.gg einen veröffentlicht.",
  ["No safe resale price could be worked out."] =
    "Es ließ sich kein sicherer Wiederverkaufspreis ermitteln.",
  ["No sales data for this item."] = "Keine Verkaufsdaten für diesen Gegenstand.",
  ["Not enough gold on this character to buy what GoldCap finds"] = "Zu wenig Gold auf diesem Charakter, um die Funde zu kaufen",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "Zu wenig Gold für diese Funde. Deine Taschen bringen %s im Auktionshaus: stell sie unter SELL ein.",
  ["Not enough units on the Auction House to fill that quantity."] =
    "Im Auktionshaus liegen nicht genug Einheiten für diese Menge.",
  ["The deposit outweighs the gain and is lost if unsold"] = "Die Gebühr übersteigt den Gewinn und verfällt ohne Verkauf",
  ["Nothing is being held back."] = "Es wird nichts zurückgehalten.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "Nach diesem Kauf bleibt nichts übrig, wogegen man verkaufen könnte, es gibt also keinen Ausstiegspreis.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "Kein Angebot erreicht die Gegenstandsstufe, auf der der Referenzpreis gemessen wurde.",
  ["Nothing listed on the AH right now"] = "Derzeit nichts im Auktionshaus eingestellt",
  ["Nothing to sell"] = "Nichts zu verkaufen",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "In deinen Taschen ist nichts zum Einstellen. Kauf auf dem Deals-Tab oder hol deine Post ab: Alles, was du verkaufen kannst, erscheint hier mit fertigem Preis.",
  ["No auctions up"] = "Keine Auktionen aktiv",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "Dieser Charakter hat keine laufenden Auktionen. Was du einstellst, erscheint hier, mit dem, was du abbrechen und was du stehen lassen solltest.",
  ["No match"] = "Kein Treffer",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "Auf diesem Reiter passt nichts zu dieser Suche. Leere das Feld, um alles zu sehen.",
  ["Still pricing"] = "Preise kommen noch",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "Das Auktionshaus antwortet noch. Die Gegenstände erscheinen hier, sobald ihre Preise da sind.",
  ["Every cost is known"] = "Alle Kosten bekannt",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "Für alles in deinen Taschen ist schon erfasst, was du bezahlt hast. Schalte NO COST aus, um alles zu sehen.",
  ["Nothing queued to cancel"] = "Nichts zum Abbrechen in der Warteschlange",
  ["Nothing queued to post"] = "Nichts zum Einstellen in der Warteschlange",
  ["Nothing to remove"] = "Nichts zu löschen",
  ["ON THE AUCTION HOUSE"] = "IM AUKTIONSHAUS",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "Einmaliger Scan des ganzen Auktionshauses über seitenweise Abfragen. Dauert etwa 15-60 Sekunden auf vollen Realms. Keine Abklingzeit. Jederzeit erneut scannen.",
  ["Open the Auction House first."] = "Öffne zuerst das Auktionshaus.",
  ["Open the Auction House to begin scanning."] = "Öffne das Auktionshaus, um zu scannen.",
  ["Open the deals board. /gc for commands."] = "Öffnet die Angebotsliste. /gc für Befehle.",
  ["POSTING…"] = "SENDEN…",
  ["PRICE"] = "PREIS",
  ["PRICE ROSE %.1fx"] = "PREIS STIEG UM %.1fx",
  ["PRICED TOO LOW %d"] = "ZU BILLIG %d",
  ["PRICING…"] = "PREISE…",
  ["PROFIT"] = "GEWINN",
  ["PROFIT / UNIT"] = "GEWINN / STÜCK",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "Verbinde oder aktualisiere den GoldCap Companion, um Gewinne von goldcap.gg zu sehen",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "Füge deine Realm-Zeichenkette von goldcap.gg ein und drücke Import.",
  ["Per-unit price of this auction"] = "Stückpreis dieser Auktion",
  ["Coins"] =
    "Münzen",
  ["Whisper"] =
    "Flüstern",
  ["Map ping"] =
    "Kartensignal",
  ["Ready check"] =
    "Bereitschaftscheck",
  ["Position scope changed"] = "Positionsbereich geändert",
  ["Post"] = "Einstellen",
  ["Post above the cheapest"] = "Über dem Günstigsten anbieten",
  ["Post confirmation expired"] = "Bestätigung zum Einstellen abgelaufen",
  ["SELL: post next"] = "SELL: nächsten einstellen",
  ["SELL: next item"] = "SELL: nächster Gegenstand",
  ["SELL: previous item"] = "SELL: voriger Gegenstand",
  ["SELL: skip item"] = "SELL: auslassen",
  ["Posted"] = "Eingestellt",
  ["Posting failed"] = "Einstellen fehlgeschlagen",
  ["Posting unavailable"] = "Einstellen nicht möglich",
  ["Posting…"] = "Senden…",
  ["Press Full Scan to find deals."] = "Drücke Scan, um Angebote zu finden.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "Drücke Scan, um das ganze Auktionshaus einmal zu durchsuchen, oder Auto für laufendes Scannen.",
  ["Previous removal selection cleared"] = "Vorherige Löschauswahl aufgehoben",
  ["Previous repost selection cleared"] = "Vorherige Auswahl zum Neueinstellen aufgehoben",
  ["Price"] = "Preis",
  ["Priced from bundled sample data, not from your realm."] =
    "Preis stammt aus mitgelieferten Beispieldaten, nicht von deinem Realm.",
  ["Prices up to date"] = "Preise aktuell",
  ["Prices up to date · %d did not answer"] = "Preise aktuell · %d ohne Antwort",
  ["Pricing %d/%d…"] = "Preisabfrage %d/%d…",
  ["Pricing paused while you use the Auction House"] = "Preisabfrage pausiert, solange du das Auktionshaus nutzt",
  ["Pricing…"] = "Preis lädt…",
  ["Profit"] = "Gewinn",
  ["Profit per unit"] = "Gewinn pro Stück",
  ["No profit figure for this sale."] = "Für diesen Verkauf gibt es keine Gewinnangabe.",
  ["Purchases are turned off in this build."] = "Käufe sind in dieser Version abgeschaltet.",
  ["Press Buy again to buy this quantity"] = "Klicke erneut auf Kaufen, um diese Stückzahl zu kaufen",
  ["QTY"] = "ANZ",
  ["Quantity exceeds missing units"] = "Menge übersteigt die fehlenden Stück",
  ["Quantity is capped by how fast this item actually sells."] =
    "Die Menge ist dadurch begrenzt, wie schnell sich der Gegenstand wirklich verkauft.",
  ["REFRESH"] = "AKTUALISIEREN",
  ["Reason"] = "Grund",
  ["Refresh"] = "Aktualisieren",
  ["Refresh waiting for prior result"] = "Aktualisierung wartet auf vorheriges Ergebnis",
  ["Refreshing listings…"] = "Angebote werden aktualisiert…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "Kauf ablehnen, wenn der Preis in den letzten 24 Stunden stärker gefallen ist als dieser Wert: er könnte weiter fallen.",
  ["Refused so far: %d"] = "Bisher abgelehnt: %d",
  ["Removal confirmation expired"] = "Löschbestätigung abgelaufen",
  ["Remove"] = "Löschen",
  ["Remove this cost"] = "Diese Kosten entfernen",
  ["Remove?"] = "Löschen?",
  ["Removed"] = "Entfernt",
  ["Removed %d entries"] = "%d Einträge entfernt",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "Löscht jeden von Hand eingetragenen Kauf in dieser Gruppe. Zum Bestätigen erneut klicken",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "Löscht diesen von Hand eingetragenen Kauf. Zum Bestätigen erneut klicken",
  ["Repost confirmation expired"] = "Bestätigung zum Neueinstellen abgelaufen",
  ["SAFE +%s"] = "SICHER +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "SICHER = die Live-Prüfung hat diesen Kauf freigegeben, zum angezeigten Gewinn",
  ["SCAN"] = "SCAN",
  ["SCANNING…"] = "SCANNT…",
  ["Sales are costed from your oldest units first"] =
    "Verkäufe werden zuerst gegen deine ältesten Stück gerechnet",
  ["Search"] = "Suche",
  ["Sales evidence"] = "Verkaufsdaten",
  ["Sell it on the AH"] = "Beim AH verkaufen",
  ["Sell it on the AH (deposit not counted)"] = "Beim AH verkaufen (Gebühr nicht eingerechnet)",
  ["Sell it to a vendor"] = "Beim Händler verkaufen",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "Jetzt verkaufen: Der Preis liegt nicht unter den letzten Verkäufen",
  ["The price is %d%% below recent sales"] = "Der Preis liegt %d%% unter den letzten Verkäufen",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "Upgrade: %s gegenüber %s",
  ["Upgrade: %s, nothing worn there"] = "Upgrade: %s, dort ist nichts angelegt",
  ["%s DPS"] = "%s DPS",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "Tempo %s auf %s",
  ["You can wear it in %d levels"] = "Tragbar in %d Stufen",
  ["You can wear it next level"] = "Tragbar ab der nächsten Stufe",
  ["Not an upgrade for your %s: nothing here you use"] = "Kein Upgrade für deine Klasse (%s): nichts, was du nutzt",
  ["Sell-through"] = "Abverkaufsquote",
  ["Sellers"] = "Verkäufer",
  ["Sells too rarely: you would be holding it for a long time."] =
    "Verkauft sich zu selten: du würdest lange darauf sitzen.",
  ["Set cost"] = "Kosten",
  ["Settings"] = "Einstellungen",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "Kauf überspringen, wenn er nach der AH-Gebühr nicht mindestens diesen Betrag einbringt.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "Kauf überspringen, wenn der Gewinn nicht mindestens diesen Anteil des Kaufpreises beträgt.",
  ["Snapshot value"] = "Snapshot-Wert",
  ["Sold per day"] = "Verkäufe pro Tag",
  ["Sold in the last 24h"] = "Verkäufe in 24h",
  ["Sold/day"] = "Verkäufe/Tag",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "Danach sortieren, um zu entscheiden, was zuerst geprüft wird, nicht, was gekauft wird.",
  ["Source"] = "Quelle",
  ["Source age"] = "Alter der Quelle",
  ["Game language"] = "Spielsprache",
  ["Status"] = "Status",
  ["DEALS: next step"] = "DEALS: nächster Schritt",
  ["DEALS: next deal"] = "DEALS: nächstes Angebot",
  ["DEALS: previous deal"] = "DEALS: voriges Angebot",
  ["DEALS: hide deal"] = "DEALS: Angebot ausblenden",
  ["Buy with the mouse wheel"] = "Mit dem Mausrad kaufen",
  ["To post"] = "Einstellen",
  ["My lots"] = "Meine Auktionen",
  ["READY"] = "BEREIT",
  ["NO COST"] = "OHNE KOSTEN",
  ["WHEEL"] = "MAUSRAD",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Leuchtet: Jede Drehung des Mausrads irgendwo in diesem Tab kauft das golden umrahmte Angebot, sobald das Blitzsymbol eine halbe Sekunde zu sehen war. Aus: Das Rad scrollt die Liste. Beim nächsten Öffnen des Auktionshauses ist der Knopf wieder aus.",
  ["The wheel buys. Press the button to scroll again"] = "Das Mausrad kauft. Drück den Knopf, um wieder zu scrollen",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "An: KAUFEN in der DEALS-Liste kauft sofort, solange es ein Blitzzeichen trägt, einen Moment nachdem dein Mauszeiger auf die Zeile kommt. Drückst du früher, zeigt die Schaltfläche „...“, bis das Zeichen erscheint: Drück dann noch einmal, um zu kaufen. Das Kauffenster öffnet sich nur, wenn sich etwas geändert hat. Wenn aus: KAUFEN öffnet immer das Kauffenster.",
  ["Buying"] = "Kauf läuft",
  ["Post with the mouse wheel"] = "Mit dem Mausrad einstellen",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Leuchtet: Jede Drehung des Mausrads irgendwo in diesem Tab stellt den golden umrahmten Gegenstand ein, sobald er eine halbe Sekunde dort war. Lass den Mauszeiger auf einem anderen Gegenstand ruhen, und das Rad stellt diesen ein. Ein Gegenstand, mit dem du Gold verlieren würdest, oder einer, den das Spiel bestätigen lassen will, wird übersprungen. Aus: Das Rad scrollt die Liste. Beim nächsten Öffnen des Auktionshauses ist der Knopf wieder aus.",
  ["The wheel posts. Press the button to scroll again"] = "Das Mausrad stellt ein. Drück den Knopf, um wieder zu scrollen",
  ["Passed over %s: %s"] = "%s übersprungen: %s",
  ["the game asks you to confirm it"] = "das Spiel will eine Bestätigung",
  ["Stress exit unit"] = "Stress-Ausstiegspreis",
  ["Stress profit"] = "Stress-Gewinn",
  ["THE BOOK"] = "DAS ORDERBUCH",
  ["TREND"] = "TREND",
  ["Tell GoldCap what you actually paid for these units."] =
    "Sag GoldCap, was du für diese Einheiten tatsächlich bezahlt hast.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "Das Auktionshaus nannte keine Einstellgebühr, also sind die Kosten unbekannt.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Der Companion synchronisiert, aber dieses Addon konnte das Geschriebene nicht lesen:",
  ["The auction house did not answer. Try again"] =
    "Auktionshaus hat nicht geantwortet. Nochmal versuchen",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "Die Liste hat das aus dem importierten Snapshot eingestuft. Das laufende Orderbuch stützt es nicht.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "Der Knopf wartet kurz, bevor er gedrückt werden kann, ein versehentlicher Doppelklick reicht also nie.",
  ["The cancel did not go through: the lot is still listed"] = "Der Abbruch ging nicht durch: der Posten ist noch eingestellt",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "Das günstigste Angebot liegt nicht mehr weit genug unter dem Referenzpreis.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "Dieser Gegenstand steht schon günstiger im Auktionshaus. Darunter eingestellt bringt der Kauf zu wenig für das Risiko.",
  ["Waiting for a fresh look at this piece's market."] =
    "Warte auf einen frischen Blick auf den Markt dieses Teils.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "Der günstigste Preis, den gerade JEMAND ANDERES verlangt, aus einer Live-Abfrage des Auktionshauses. Deine eigenen Angebote sind ausgenommen, damit die Zahl sich nicht selbst nach unten jagt.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "Die Daten zu diesem Gegenstand sind fehlerhaft, also rät GoldCap nicht.",
  ["The liquidity data is not reliable enough to act on."] =
    "Die Liquiditätsdaten sind nicht verlässlich genug, um danach zu handeln.",
  ["The market value is an estimate, not a measurement."] =
    "Der Marktwert ist eine Schätzung, keine Messung.",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "Mehr nimmt ein einzelner Kauf nicht. Wie schnell sich der Gegenstand verkauft, kann es weniger machen.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "Die Preisdaten sind über drei Stunden alt. Synchronisiere den Companion und mache dann /reload. Das Addon liest seine Daten nur beim Laden der Oberfläche.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "Der Preis ist geprüft. Wie schnell sich das verkauft, misst niemand. Das musst du selbst einschätzen.",
  ["The price is falling; buying into it is how you get stuck."] =
    "Der Preis fällt; da einzusteigen ist genau, wie man festsitzt.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "Der Preis ist der zuletzt geholte, höchstens zwei Minuten alt. Ändert er sich vor dem Bestätigen, wird das Einstellen abgebrochen statt zum alten Preis abgeschickt.",
  ["The price moved: part of this quote may be above your price"] =
    "Der Preis hat sich bewegt: ein Teil dieses Angebots liegt womöglich über deinem Preis",
  ["The price moved and the trade is no longer safe."] =
    "Der Preis hat sich bewegt, der Handel ist nicht mehr sicher.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "Der Gewinn erreicht dein Minimum nicht, sobald die 5 % Gebühr und die Einstellgebühr bezahlt sind.",
  ["What this buy would make is under your minimum profit."] =
    "Was dieser Kauf einbringen würde, liegt unter deinem Mindestgewinn.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "Das lässt sich nicht rückgängig machen. Ein Klick verlangt einen zweiten zur Bestätigung.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "Das ist ein realmgebundener Gegenstand; GoldCap prüft nur Handelswarenpreise.",
  ["Too few sellers to read a real price."] =
    "Zu wenige Verkäufer, um einen echten Preis abzulesen.",
  ["Too little of what is listed actually sells."] =
    "Zu wenig von dem, was eingestellt ist, wird tatsächlich verkauft.",
  ["Too little price history to trust the value."] =
    "Zu wenig Preisverlauf, um dem Wert zu trauen.",
  ["Total cost to buy this auction"] = "Gesamtkosten für diese Auktion",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "Gib einen Preis in Gold ein, oder leere das Feld, um GoldCaps zu nehmen",
  ["UNDERCUT"] = "UNTERBIETEN",
  ["UNDERCUT %d"] = "UNTERBOTEN %d",
  ["UNIT"] = "STÜCK",
  ["Unit price"] = "Stückpreis",
  ["Unknown"] = "Unbekannt",
  ["Unknown item"] = "Unbekannter Gegenstand",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "Unbekannt heißt, die Kostenseite ist unvollständig. Trage sie mit „Kosten eintragen“ nach.",
  ["VERDICT"] = "URTEIL",
  ["Verdict"] = "Urteil",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "WARTET AUFS AUKTIONSHAUS %d",
  ["WATCH"] = "BEOBACHTEN",
  ["WATCH (computed SAFE)"] = "WATCH (berechnet SICHER)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "BEOBACHTEN = die Live-Prüfung hat abgelehnt. Grund steht am Zeilen-Tooltip",
  ["WHAT TO DO"] = "WAS ZU TUN IST",
  ["WHAT YOU PAID"] = "WAS DU BEZAHLT HAST",
  ["Waiting for Auction House…"] = "Warte auf das Auktionshaus…",
  ["Waiting for a live price"] = "Warte auf einen Live-Preis",
  ["Waiting for the Auction House…"] = "Warte auf das Auktionshaus…",
  ["Waiting for the purchase to finish…"] = "Warte auf den Abschluss des Kaufs…",
  ["Watching closely: %d item%s"] = "Genau beobachtet: %d Gegenstand%s",
  ["Watching: pinned, but not a deal right now"] =
    "Beobachtet: angeheftet, aber gerade kein Angebot",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "Was dich eines davon tatsächlich gekostet hat, gemittelt über die noch vorhandenen Käufe.",
  ["What to do"] = "Was zu tun ist",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "Was bei einer Einheit übrig bleibt, wenn sie zum Marktpreis verkauft: Verkaufspreis minus 5 % Auktionshausgebühr minus deine Kosten.",
  ["Won't buy"] = "Kaufe nicht",
  ["Worst case back"] = "Rückfluss im schlimmsten Fall",
  ["YOUR LOTS"] = "DEINE POSTEN",
  ["YOUR PRICE"] = "DEIN PREIS",
  ["You can pay for it now."] = "Du kannst es dir jetzt leisten.",
  ["You get"] = "Du bekommst",
  ["You paid"] = "Bezahlt",
  ["You pay"] = "Du zahlst",
  ["You would get"] = "Du bekämst",
  ["You would pay"] = "Du zahltest",
  ["Your call"] = "Deine Entscheidung",
  ["Your cap"] = "Dein Deckel",
  ["Your gold has not grown lately, so there is no pace to estimate."] =
    "Dein Gold ist zuletzt nicht gewachsen, daher gibt es kein Tempo zu schätzen.",
  ["Your minimum"] = "Dein Minimum",
  ["Your price"] = "Dein Preis",
  ["a purchase landed that GoldCap could not attribute"] = "ein Kauf kam an, den GoldCap keiner Zeile zuordnen konnte",
  ["a purchase landed that GoldCap could not price"] = "ein Kauf kam an, dessen Preis GoldCap nicht kennt",
  ["a unit, at or under your price of %s"] = "pro Stück, zu oder unter deinem Preis von %s",
  ["a vendor sells it"] = "ein Händler verkauft es",
  ["a vendor sells it for %s each"] = "ein Händler verkauft es für %s pro Stück",
  ["a vendor sells it for %s each · the auction house asks %s"] = "ein Händler verkauft es für %s pro Stück · das Auktionshaus verlangt %s",
  ["alert group · %d hits"] = "Alarmgruppe · %d Treffer",
  ["already in your bags and bank"] = "schon in Taschen und Bank",
  ["another purchase is in flight"] = "ein anderer Kauf läuft noch",
  ["at a vendor"] = "beim Händler",
  ["at a vendor · %s each"] = "beim Händler · %s pro Stück",
  ["bought"] = "gekauft",
  ["buy %d of %d"] = "%d von %d kaufen",
  ["buy %d of %d, have %d in bags and bank"] = "%d von %d kaufen, %d in Taschen und Bank",
  ["buying..."] = "kaufe...",
  ["cap: alert target"] = "Deckel: Alarmziel",
  ["cheapest seen %s"] = "am günstigsten gesehen: %s",
  ["confirming..."] = "bestätige...",
  ["craft"] = "herstellen",
  ["craft it for %s each"] = "herstellen für %s pro Stück",
  ["craft it for %s each · %s here"] = "herstellen für %s pro Stück · hier %s",
  ["craft it yourself"] = "stell es selbst her",
  ["craft it · %s each"] = "herstellen · %s pro Stück",
  ["craft it: %s = %s each"] = "herstellen: %s = %s pro Stück",
  ["deals %s · items %s · filtered %s"] = "Angebote %s · Gegenstände %s · aussortiert %s",
  ["done"] = "erledigt",
  ["from %s"] = "von %s",
  ["deals %s · items %s"] = "Angebote %s · Gegenstände %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "der Server hat den vollen Scan gekürzt: Deals nur nach den niedrigsten Preisen",
  ["in bags %d · in bank %d"] = "in Taschen %d · in der Bank %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "in Taschen %d · in der Bank %d · im Briefkasten %d",
  ["includes %d for crafting %s"] = "davon %d zum Herstellen von %s",
  ["no answer. Check your mail"] = "keine Antwort. Sieh in der Post nach",
  ["nothing at or under your cap of %s"] = "nichts zu deinem Deckel von %s oder darunter",
  ["nothing on offer"] = "nichts im Angebot",
  ["on %s"] = "auf %s",
  ["over your cap"] = "über deinem Deckel",
  ["plan updated on goldcap.gg"] = "Plan auf goldcap.gg aktualisiert",
  ["price moved to %s"] = "Preis jetzt %s",
  ["purchase failed. Try again"] = "Kauf fehlgeschlagen. Versuch es noch mal",
  ["right-click to skip or change the cap"] = "Rechtsklick zum Überspringen oder Ändern des Deckels",
  ["seen %s ago"] = "vor %s gesehen",
  ["skipped for now"] = "vorerst übersprungen",
  ["skipped for this session, it stays on the list"] = "für diese Sitzung übersprungen, bleibt auf der Liste",
  ["still on the list: %d at a vendor · %d to craft"] = "noch auf der Liste: %d beim Händler · %d herzustellen",
  ["sure profit: a vendor pays %s each"] =
    "sicherer Gewinn: ein Händler zahlt %s pro Stück",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "Wiederverkauf zum Scan-AH-Wert, %s/Stück, abzgl. 5%% Provision und Gebühr; Tempo unbekannt",
  ["Checked against the live auction house a moment ago."] =
    "Eben mit dem Live-Auktionshaus abgeglichen.",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "über dem Günstigsten, im günstigen Viertel · %s Einheiten vor dir",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "über dem Günstigsten, innerhalb der Tagesreichweite · %s Einheiten vor dir",
  ["age %ss"] = "vor %ss",
  ["another purchase took over: nothing was confirmed"] =
    "ein anderer Kauf hat übernommen: nichts wurde bestätigt",
  ["any figure here would be invented out of the very number being refused"] =
    "jede Zahl hier wäre aus genau dem Wert erfunden, der gerade abgelehnt wird",
  ["at or under your price. Click Buy to purchase"] =
    "zu oder unter deinem Preis. Kaufen klicken zum Kaufen",
  ["auto off"] = "auto aus",
  ["auto-synced %dh ago"] = "vor %dh automatisch synchronisiert",
  ["auto-synced data for %s loaded (%s old)"] =
    "automatisch synchronisierte Daten für %s geladen (%s alt)",
  ["auto-synced data stale: /goldcap import"] =
    "automatisch synchronisierte Daten veraltet: /goldcap import",
  ["auto: paused"] = "auto: pausiert",
  ["auto: browsing gear"] = "auto: Ausrüstungsrunde läuft",
  ["below the %s breakeven"] = "unter dem Break-even von %s",
  ["below cost"] = "unter Einstand",
  ["below the %s you paid"] = "unter den %s, die du bezahlt hast",
  ["big buy"] = "großer Kauf",
  ["bought %d"] = "%d gekauft",
  ["bought %d x %s"] = "%d x %s gekauft",
  ["bought %d after AH close"] = "%d nach Schließen des Auktionshauses gekauft",
  ["buying commodity..."] = "Ware wird gekauft...",
  ["cheapest not yours %s"] = "günstigster fremder %s",
  ["checking live price..."] = "Live-Preis wird geprüft...",
  ["checking live safety..."] = "Live-Sicherheit wird geprüft...",
  ["clears in ~%dd"] = "weg in ~%d Tg.",
  ["clears in ~%dh"] = "weg in ~%d Std.",
  ["commodity purchase failed"] = "Warenkauf fehlgeschlagen",
  ["confirmed commodity purchase failed after AH close"] =
    "bestätigter Warenkauf nach Schließen des Auktionshauses fehlgeschlagen",
  ["confirming purchase..."] = "Kauf wird bestätigt...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "Kostenbasis unvollständig. Kosten setzen, um einen Rat zum Neueinstellen zu bekommen",
  ["crafted %s"] = "hergestellt %s",
  ["due, will be asked next pass"] = "fällig, wird im nächsten Durchlauf abgefragt",
  ["fair"] = "brauchbar",
  ["far below market"] = "weit unter Markt",
  ["finish the pending buy first"] = "zuerst den laufenden Kauf abschließen",
  ["first in line"] = "als Erster dran",
  ["tied with %s"] = "gleichauf mit %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "Kostet %s. Mit deinem Limit pro Kauf von %d%% brauchst du %s auf diesem Charakter.",
  ["fresh"] = "aktuell",
  ["full scan already in progress"] = "vollständiger Scan läuft bereits",
  ["full scan interrupted. Confirm your purchase"] =
    "vollständiger Scan unterbrochen. Bestätige deinen Kauf",
  ["full scan stalled. Press Full Scan to retry"] =
    "vollständiger Scan hängt. Scan drücken, um es erneut zu versuchen",
  ["full scan stalled, retrying shortly"] = "vollständiger Scan hängt, gleich neuer Versuch",
  ["full scan stopped. Press %s to run it again"] =
    "vollständiger Scan angehalten. %s drücken, um ihn erneut zu starten",
  ["gone / price changed"] = "weg / Preis geändert",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "In WoW: Forever kommen die Preise von goldcap.gg über GoldCap Companion, nicht über einen eingefügten Text.",
  ["strong"] = "solide",
  ["hold"] = "halten",
  ["identity unresolved (variant item, not priced by design)"] =
    "nicht eindeutig (Variantengegenstand, absichtlich ohne Preis)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "wenn du alle %d kaufst und zum aktuell dort stehenden Preis wieder verkaufst",
  ["ilvl %d"] = "GS %d",
  ["import %dh old"] = "Import %dh alt",
  ["import stale: /goldcap import or /goldcap companion"] =
    "Import veraltet: /goldcap import oder /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "%d Gegenstände für %s (%s) importiert. Die Preise sind jetzt aktiv.",
  ["in the mail"] = "in der Post",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "nimmt dieser Markt auf. Darüber hinaus kaufst du Ware, auf der du sitzen bleibst",
  ["item %d"] = "Gegenstand %d",
  ["%s: %s"] = "%s: %s",
  ["item level %d+"] = "Gegenstandsstufe %d+",
  ["item variant unresolved"] = "Gegenstandsvariante ungeklärt",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "letzte 24h: %d Verkäufe, %s brutto, %s Auktionsgebühr, %d Käufe, %s ausgegeben",
  ["last live price %s ago"] = "letzter Live-Preis vor %s",
  ["leave these alone"] = "diese in Ruhe lassen",
  ["level %d"] = "Stufe %d",
  ["listing gone: already bought out or price changed"] =
    "Angebot weg: bereits aufgekauft oder Preis geändert",
  ["listing gone: bought out or repriced"] = "Angebot weg: gekauft oder neu bepreist",
  ["live safety confirmed. Click Buy to purchase"] =
    "Live-Sicherheit bestätigt. Kaufen klicken zum Kaufen",
  ["live verification required"] = "Live-Prüfung erforderlich",
  ["the cheapest is %s, your cap is %s"] = "am günstigsten: %s, dein Deckel: %s",
  ["the run changed. Start again"] = "die Liste hat sich geändert. Fang neu an",
  ["took too long. Try again"] = "hat zu lange gedauert. Versuch es noch mal",
  ["usually cheapest around %s · %d%%"] = "meist am günstigsten gegen %s · %d%%",
  ["vendor"] = "Händler",
  ["vs %s at the auction house · right-click to buy it whole"] = "gegenüber %s im Auktionshaus · Rechtsklick, um es ganz zu kaufen",
  ["vs %s at the auction house · right-click to split"] = "gegenüber %s im Auktionshaus · Rechtsklick zum Aufteilen",
  ["weak"] = "dünn",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "manueller Import. Companion hält das aktuell: /goldcap companion",
  ["market %s"] = "Markt %s",
  ["needs %s"] = "%s nötig",
  ["needs a fresh price. Press REFRESH"] =
    "braucht einen aktuellen Preis. Drücke AKTUALISIEREN",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "keine Bestätigung vom Server. Der Kauf kann trotzdem durchgegangen sein, prüfe deine Post. Dieses Fenster zu schließen macht ihn nicht rückgängig.",
  ["no cost"] = "kein Einstand",
  ["no cost for %d"] = "kein Einstand für %d",
  ["no live price yet"] = "noch kein Live-Preis",
  ["no live price"] = "kein Live-Preis",
  ["no live quote yet, pricing…"] = "noch kein Live-Kurs, Preis wird ermittelt…",
  ["no market figure for caged pets"] = "keine Marktdaten für Haustiere im Käfig",
  ["no market figure for this item level"] = "keine Marktdaten für diese Gegenstandsstufe",
  ["Makes %s"] = "Stellt %s her",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "noch keine Preise: /goldcap companion oder /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] =
    "keine Kaufbestätigung erhalten. Abbrechen und erneut versuchen",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "noch keine Verkäufe erfasst. Öffne deinen Briefkasten mit geladenem GoldCap, sie werden aus den Rechnungen gelesen",
  ["no stock in bags or listed, nothing to price for"] =
    "kein Bestand in den Taschen und nichts eingestellt, nichts zu bepreisen",
  ["none"] = "keine",
  ["not enough gold: total %s, you have %s"] = "nicht genug Gold: gesamt %s, du hast %s",
  ["not enough gold for this quote. Cancel"] = "nicht genug Gold für diesen Kurs. Abbrechen",
  ["not enough gold on this character: you need %s"] = "nicht genug Gold auf diesem Charakter: du brauchst %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "nicht genug Einheiten für diese Menge übrig, prüfe erneut, was noch da ist...",
  ["not ready to cancel"] = "noch nicht bereit zum Abbrechen",
  ["not ready to post"] = "noch nicht bereit zum Einstellen",
  ["nothing listed"] = "nichts eingestellt",
  ["nothing listed: posts at your price"] = "nichts eingestellt: geht zu deinem Preis rein",
  ["of %d"] = "von %d",
  ["off"] = "aus",
  ["oldest units sell first"] = "die ältesten Einheiten verkaufen sich zuerst",
  ["on"] = "ein",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "öffne das Auktionshaus einmal, damit GoldCap weiß, wie sich diese verkaufen",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "oder füge mit /goldcap import eine Zeichenkette von goldcap.gg ein.",
  ["paid sale unresolved"] = "bezahlter Verkauf ungeklärt",
  ["placing bid..."] = "Gebot wird abgegeben...",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "vorheriger Warenkauf abgeschlossen. %s, um den Preis erneut zu prüfen",
  ["price changed after you closed the buy window: nothing was bought"] =
    "Preis hat sich geändert, nachdem du das Kauffenster geschlossen hast: nichts wurde gekauft",
  ["price confirmed. Click Buy to purchase"] = "Preis bestätigt. Kaufen klicken zum Kaufen",
  ["price rose %.1fx, still safe. Confirm"] =
    "Preis stieg um %.1fx, weiterhin sicher, bestätige",
  ["price stands %d of %d"] = "Preis steht %d von %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "geladene Preise sind %s (%s), du spielst aber in %s, jeder Rabatt und Gewinn wird an einem anderen Markt gemessen",
  ["purchase canceled"] = "Kauf abgebrochen",
  ["purchase complete"] = "Kauf abgeschlossen",
  ["purchase identity unresolved"] = "Kaufzuordnung ungeklärt",
  ["purchase pending exact cost"] = "Kauf wartet auf genaue Kosten",
  ["purchase total unavailable. Check your mail"] =
    "Kaufsumme nicht verfügbar. Sieh in deinen Briefkasten",
  ["quote %s. Click Confirm to buy"] = "Kurs %s. Bestätigen klicken zum Kaufen",
  ["quote %ss ago"] = "Kurs vor %ss",
  ["quote expired. Refresh to re-check the price"] =
    "Kurs abgelaufen. Aktualisieren, um den Preis erneut zu prüfen",
  ["quote expires in %d s. Click Confirm to buy"] =
    "Kurs läuft in %d s ab. Bestätigen klicken, um zu kaufen",
  ["re-checking what remains at a safe price..."] =
    "prüfe erneut, was zu einem sicheren Preis übrig ist...",
  ["recent sales (newest first):"] = "letzte Verkäufe (neueste zuerst):",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "Region %s · mitgeliefert: %d Gegenstände (%s), importiert: %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "Region bei %d Buchungen korrigiert; %d Verkäufe wieder ihrem Bestand zugeordnet",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "Artikel bei %d Verkäufen ohne Artikel ergänzt; %d wieder ihrem Bestand zugeordnet",
  ["relisting now would lock in a loss or a stall. Hold"] =
    "jetzt neu einzustellen würde einen Verlust oder Stillstand festschreiben. Halten",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "%d doppelte Kaufeinträge entfernt, die ein Fehler beim Postscan hinterlassen hat",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "%d Einheiten zählen nicht mehr als Bestand: keiner deiner Charaktere hat sie noch",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "%d doppelte Verkaufseinträge entfernt, die ein Fehler beim Postscan hinterlassen hat",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "Käufe entfernt, die ein Fehler beim Postscan dem falschen Gegenstand zugeordnet hatte",
  ["sale name ambiguous"] = "Verkaufsname mehrdeutig",
  ["sale proceeds pending"] = "Verkaufserlös ausstehend",
  ["scanning auction house..."] = "Auktionshaus wird gescannt...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "verkauft %s/Tag",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "Sitzung: %d Zugriffe, %s ausgegeben, ~%s gesch. Gewinn",
  ["sniped (listing changed on rescan)"] = "weggeschnappt (Angebot beim erneuten Scan geändert)",
  ["sniped for "] = "geschnappt für ",
  ["stack not identified"] = "Stapel nicht zugeordnet",
  ["starting full scan..."] = "vollständiger Scan startet...",
  ["stopped watching %s"] = "%s wird nicht mehr beobachtet",
  ["the Companion wrote prices this addon could not read:"] =
    "der Companion hat Preise geschrieben, die dieses Addon nicht lesen konnte:",
  ["the auction house has not sent details for these yet"] =
    "das Auktionshaus hat dazu noch keine Details geschickt",
  ["the import failed (%s)"] = "der Import ist fehlgeschlagen (%s)",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "um %d Stück bei %s Verkäufen pro Tag abzustoßen, mit %s die ganze Zeit gebunden",
  ["unavailable"] = "nicht verfügbar",
  ["under GoldCap's own floor of %s"] = "unter GoldCaps eigener Untergrenze von %s",
  ["unknown evidence"] = "unbekannter Nachweis",
  ["waiting for previous commodity purchase to settle"] =
    "warte, bis der vorherige Warenkauf abgeschlossen ist",
  ["waiting for previous search result to settle"] = "warte auf das vorherige Suchergebnis",
  ["waiting..."] = "warte...",
  ["wall"] = "Wand",
  ["wall %s at %s: match its price to sell first"] =
    "Wand %s bei %s: zum selben Preis anbieten, um zuerst zu verkaufen",
  ["wall %s at %s behind you"] = "Wand %s bei %s hinter dir",
  ["watching %s closely, re-checked every few seconds"] =
    "%s wird genau beobachtet, alle paar Sekunden neu geprüft",
  ["worst case, selling all %d back into the price standing there now"] =
    "im schlimmsten Fall, wenn du alle %d zum aktuell dort stehenden Preis zurückverkaufst",
  ["worth cancelling"] = "Abbruch lohnt sich",
  ["would sell at a loss"] = "würde mit Verlust verkaufen",
  ["you have enough gold for this now. Check again"] = "jetzt ist genug Gold dafür da. Prüfen klicken zum erneuten Prüfen",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "du hast noch keine Realmpreise importiert. Installiere GoldCap Companion (/goldcap companion) oder füge eine Zeichenkette von goldcap.gg ein (/goldcap import).",
  ["you take %d"] = "du nimmst %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "dein Spielclient hat keine Schrift für diese Sprache, der Text erscheint als leere Kästchen",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "dein Import ist %d Stunden alt. Die Preise können abweichen. Füge eine frische Zeichenkette von goldcap.gg ein (/goldcap import).",
  ["your price is above every level shown"] = "dein Preis liegt über allen Stufen",
  ["your scan, %s ago"] = "dein Scan, vor %s",
  ["yours"] = "deiner",
  ["yours ×%s"] = "deins ×%s",
  ["~%dd to reach you"] = "~%d Tg. bis zu dir",
  ["~%dh to reach you"] = "~%d Std. bis zu dir",
  ["×%d in bags"] = "×%d in Taschen",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "×%d in deinen Taschen · Einstellen stellt davon %d ein, den größten Stapel",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "×%d in deinen Taschen · kein Stapel, den GoldCap exakt bestimmen kann",
  ["×%d in your bags, ready to list"] = "×%d in deinen Taschen, bereit zum Einstellen",
  ["×%d listed"] = "×%d eingestellt",
  ["×%d listed at %s each"] = "×%d eingestellt zu je %s",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · gekauft %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · hergestellt %s · %s",
  ["- = nothing is checking this row right now"] = "- = diese Zeile wird gerade nicht geprüft",
  ["… = a live check is queued for this row"] =
    "… = für diese Zeile ist eine Live-Prüfung eingereiht",
  ["no answer %ds ago, resting"] = "keine Antwort vor %ds, pausiert",
  ["the last attempt is still settling, checking the price again..."] =
    "der letzte Versuch ist noch nicht abgeschlossen, Preis wird erneut geprüft...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "Zu oder unter dem Preis angeboten, den du auf goldcap.gg festgelegt hast (Gruppe: %s)",
  ["AUTO · PAUSED: BUY WINDOW"] = "AUTO · PAUSIERT: KAUFFENSTER",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "Pausiert, solange ein Kauffenster offen ist. Kauf oder schließ es, dann läuft Auto weiter.",
  ["AUTO · PAUSED: YOUR SEARCH"] = "AUTO · PAUSIERT: DEINE SUCHE",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "Pausiert, während du im Suchfeld des Auktionshauses tippst. Läuft ein paar Sekunden, nachdem du es verlässt, weiter.",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "AUTO · PAUSIERT: POST OFFEN",
  ["AUTO · PAUSED: OTHER TAB"] = "AUTO · PAUSIERT: ANDERER TAB",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "Pausiert, solange ein anderer Tab im Auktionshaus offen ist: Verkaufen, Auktionen oder der Tab eines anderen Addons, etwa Selling von Auctionator. Ein Scan würde ersetzen, was dieser Tab zeigt. Klick unten im Auktionshaus auf Kaufen oder den GoldCap-Tab, dann läuft Auto weiter.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "Scan startet, sobald du den Tab verlässt: Kaufen oder GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "Pausiert, solange der Briefkasten offen ist. Schließ ihn, dann läuft Auto weiter.",
  ["AUTO · PAUSED: SELL TAB"] = "AUTO · PAUSIERT: VERKAUFEN-TAB",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "Pausiert, solange der Verkaufen-Tab offen ist: Er bepreist deine Taschen über dieselbe Suche. Geh zurück zu den Deals, dann läuft Auto weiter.",
  ["AUTO · PAUSED: BUY TAB"] = "AUTO · PAUSIERT: BUY-TAB",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "Pausiert, solange der BUY-Tab offen ist: Er schlägt Preise über dieselbe Suche nach. Geh zurück zu den Deals, dann läuft Auto weiter.",
  ["AUTO · WAITING FOR YOU"] = "AUTO · WARTET AUF DICH",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "Wartet, während du in den Fenstern des Auktionshauses einstellst, kaufst oder stöberst. Startet, sobald du aufhörst.",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "AUTO · WARTET: DEINE SUCHE IM AH",
  ["AUTO · WAITING: ANOTHER ADDON"] = "AUTO · WARTET: ANDERES ADDON",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "Wartet, damit ein Scan die Ergebnisse deiner eigenen Suche in der Kaufliste des Auktionshauses nicht ersetzt. Klick auf AUTO oder SCAN, dann läuft es weiter.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Wartet, während ein anderes Addon das Auktionshaus durchsucht, etwa der Scan von Auctionator, damit dessen Suche nicht abbricht. Auto läuft ein paar Sekunden nach dem Ende von selbst weiter.",
  ["Market %s · unverified until a live Check"] = "Markt %s · ungeprüft bis zu einer Live-Prüfung",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "Marktdaten der Region: %d Handelswaren, %d mit Verkaufsdaten, %d Realm-Gegenstände (%s alt, %d KB)",
  ["whole-market data not in use: %s"] = "Marktdaten der Region nicht in Verwendung: %s",
  ["it is %s old, and the prices you imported are newer"] = "sie sind %s alt, und deine importierten Preise sind neuer",
  ["it is for another region than the prices loaded"] = "sie gehören zu einer anderen Region als die geladenen Preise",
  ["its date cannot be right. Check this computer's clock"] =
    "ihr Datum kann nicht stimmen. Prüfe die Uhr dieses Computers",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "sie wurden zurückgestellt, als in dieser Sitzung andere Preise geladen wurden. /reload, um sie wieder zu nutzen",
  ["On the AH now"] = "Im AH",
  ["Cheapest"] = "Am günstigsten",
  ["%s listed · %d min ago"] = "%s eingestellt · vor %d Min.",
  ["%s listed · just now"] = "%s eingestellt · gerade eben",
  ["it could not be read (%s)"] = "sie ließen sich nicht lesen (%s)",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "sie gehören zu einer Region, die diese GoldCap-Version nicht kennt. Aktualisiere das Addon",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "sie liegen in einem Format vor, das diese GoldCap-Version nicht lesen kann. Aktualisiere das Addon",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "sie sind größer, als diese GoldCap-Version lesen kann. Aktualisiere das Addon",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "der Companion hat sie ohne Inhalt gespeichert. Lass ihn synchronisieren und mache dann /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "der Companion hat sie ohne Preise gespeichert. Lass ihn synchronisieren und mache dann /reload",
  ["Scanning the auction house…"] = "Scanne das Auktionshaus…",
  ["do not close the auction house"] = "Auktionshaus nicht schließen",
  ["%s lots scanned and saved"] = "%s Posten gescannt und gespeichert",
  ["%s items scanned and saved"] = "%s Gegenstände gescannt und gespeichert",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "Der vollständige Scan hat noch Abklingzeit (noch %d Min.). Es wird stattdessen durchsucht",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "Das Auktionshaus hat auf den vollständigen Scan nicht geantwortet. Es wird stattdessen durchsucht",
  ["reading the auction house: %s of %s lots"] = "durchsuche das Auktionshaus: %s von %s Posten",
  ["receiving the auction house list: %s lots so far"] = "empfange die Liste des Auktionshauses: bisher %s Posten",
  ["The scan found nothing to save"] = "Der Scan hat nichts zum Speichern gefunden",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "Durchsucht das gesamte Auktionshaus nach Preisen: eine vollständige Liste höchstens alle 15 Minuten, dazwischen wird durchsucht. GoldCap scannt auch, wenn du das Auktionshaus öffnest.",
  ["Next full list in %d min."] =
    "Nächste vollständige Liste in %d Min.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "Die nächste vollständige Liste ist bereit: Drücke SCAN, oder AUTO holt sie von selbst.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "Deine Taschen: %s beim Händler, %s auf dem AH nach Gebühr",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "Die Schaltfläche EINSTELLEN im Verkaufen-Tab listet alles, was mehr wert ist als der Händler zahlt, ein Klick pro Posten.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "Deine Taschen: %s beim Händler. Scanne das Auktionshaus, um zu sehen, was sie dort bringen würden.",
  ["a vendor pays more: sell it there"] =
    "der Händler zahlt mehr: verkauf es dort",
  ["vendor pays more"] =
    "Händler zahlt mehr",
  ["Below vendor"] =
    "Unter NPC",
  ["Under market"] =
    "Unter Markt",
  ["stress exit, %s each"] = "Notverkauf, %s pro Stück",
  ["sold at the AH value, %s"] = "zum AH-Wert verkauft, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "Zum AH-Wert von %s bringen die %d %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "Muss es sofort weg, einen Kupfer unter dem nächsten Angebot zu %s: %s.",
  ["STRESS EXIT"] = "NOTVERKAUF",
  ["This visit"] = "Dieser Besuch",
  ["Bought: %d, spent: %s"] = "Gekauft: %d, ausgegeben: %s",
  ["What they should make once sold: %s"] = "Was sie nach dem Verkauf bringen sollten: %s",
  ["1 buy"] = "1 Kauf",
  ["%d buys"] = "%d Käufe",
  ["profit once all of it sells"] = "Gewinn, wenn alles verkauft ist",
  ["deals sniped"] = "Deals gekauft",
  ["spent"] = "ausgegeben",
  ["return"] = "Rendite",
  ["Best finds"] = "Beste Funde",
  ["bought for %s"] = "gekauft für %s",
  ["bought %d for %s"] = "%d gekauft für %s",
  ["Click for your best finds."] = "Klicke für deine besten Funde.",
  ["Not looking for deals"] = "Sucht keine Deals",
  ["Press AUTO to start"] = "Drücke AUTO zum Starten",
  ["Waiting for you to buy, %s s"] = "Wartet auf deinen Kauf, %s s",
  ["Waiting for you, %s s"] = "Wartet auf dich, %s s",
  ["Waiting, %s s"] = "Wartet, %s s",
  ["Scanning the auction house"] = "Scannt das Auktionshaus",
  ["Looking for new listings"] = "Sucht neue Angebote",
  ["Looking through pets"] = "Durchsucht Haustiere",
  ["Looking through armor"] = "Durchsucht Rüstungen",
  ["Looking through weapons"] = "Durchsucht Waffen",
  ["Next check in %s s"] = "Nächste Prüfung in %s s",
  ["Checking %s items"] = "Prüft %s Gegenstände",
  ["Looking through the auction house"] = "Durchsucht das Auktionshaus",
  ["Looking for deals"] = "Sucht Deals",
  ["No deals"] = "Keine Deals",
  ["1 deal"] = "1 Deal",
  ["%s in the last 5 min"] = "%s in den letzten 5 Min.",
  ["%s in 5 min"] = "%s in 5 Min.",
  ["AUTO in the last 5 minutes"] = "AUTO in den letzten 5 Minuten",
  ["Looked cheap"] = "Sah günstig aus",
  ["Checked at the auctioneer"] = "Beim Auktionator geprüft",
  ["Worth buying"] = "Lohnt den Kauf",
  ["A full scan is running."] = "Ein vollständiger Scan läuft.",
  ["The next full scan is in %s min."] = "Der nächste vollständige Scan ist in %s Min.",
  ["A full scan can start now."] = "Ein vollständiger Scan kann jetzt starten.",
  ["Searching"] = "Sucht",
  ["Scanning"] = "Scannt",
  ["ALL ON GOLDCAP.GG"] = "ALLES AUF GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "kaufen bis %s, Händler zahlt %s",
  ["buy at %s or less, AH value %s"] = "kaufen bis %s, AH-Wert %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "Kaufe für %s oder weniger: Ein Händler zahlt %s pro Stück. Dieser Kauf bringt %s.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "Kaufe für %s oder weniger: Der AH-Wert, den das günstigste Zehntel der gelisteten Stückzahl verlangt, liegt bei %s. Wie schnell es weiterverkauft wird, ist ungewiss, das macht diesen Kauf riskanter als ein Händlergeschäft. Nach 5%% Provision und der Gebühr bringt dieser Kauf etwa %s.",
  ["under the vendor price. Click Buy to purchase"] =
    "unter dem Händlerpreis. Kaufen klicken zum Kaufen",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "weit unter Marktpreis, Weiterverkaufstempo unbekannt, Kaufen klicken zum Kaufen",
  ["No deals in your last scan."] =
    "Keine Angebote in deinem letzten Scan.",
  ["Full scan of the auction house…"] = "Vollständiger Scan des Auktionshauses…",
  ["Deals appear as soon as the scan finds them."] =
    "Angebote erscheinen, sobald der Scan sie findet.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap sucht nach Gegenständen, die billiger gelistet sind, als sie wert sind. SCAN scannt erneut.",
  ["No scan of this auction house yet."] =
    "Noch kein Scan dieses Auktionshauses.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "GoldCap scannt, wenn du das Auktionshaus öffnest; SCAN auf diesem Board scannt erneut.",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "In WoW: Forever kommen GoldCaps Preise aus deinen eigenen Auktionshaus-Scans.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "Öffne das Auktionshaus, und GoldCap scannt es für dich; SCAN im Deals-Tab scannt erneut.",
  ["%ds"] = "%d Sek.",
  ["%dm"] = "%d Min.",
  ["%dh"] = "%d Std.",
  ["%dd"] = "%d T.",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 Scanner, vor %s",
  ["%d scanners, %s ago"] = "%d Scanner, vor %s",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "Wiederverkauf zum AH-Wert der Spieler-Scans, %s pro Stück, abzgl. 5%% Provision und Gebühr; Tempo unbekannt",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "Wiederverkauf zum zuletzt erzielten Preis, %s pro Stück, abzgl. 5%% Provision und Gebühr; etwa %s Verkäufe am Tag",
  ["Shared with goldcap.gg on your next /reload"] = "Wird beim nächsten /reload mit goldcap.gg geteilt",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "Deine Scans bleiben auf diesem Computer. Der GoldCap Companion teilt sie mit goldcap.gg und bringt die Preise aller zurück.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "Der GoldCap Companion teilt deine Scans nach jedem /reload mit goldcap.gg und bringt die Preise aller zurück.",
  ["You opened %s: its first %s prices are yours."] =
    "Du hast %s eröffnet: die ersten %s Preise dort stammen von dir.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "Dein Scan hat %s Preise auf %s aktualisiert. %s davon hatte in den letzten 24 Stunden sonst niemand.",
  ["Your scan updated %s prices on %s."] =
    "Dein Scan hat %s Preise auf %s aktualisiert.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d von %d mit Kosten",
  ["%d sales, after the cut"] = "%d Verkäufe, nach Gebühr",
  ["1 sale, after the cut"] = "1 Verkauf, nach Gebühr",
  ["set cost"] = "Kosten setzen",
  ["RECEIPT"] = "QUITTUNG",
  ["AGAINST TODAY'S MARKET"] = "GEGEN DEN HEUTIGEN MARKT",
  ["FINISH THIS SALE"] = "VERKAUF ABSCHLIESSEN",
  ["%d sold at %s"] = "%d verkauft zu je %s",
  ["Auction house"] = "Auktionshaus",
  ["Auction house, 5%"] = "Auktionshaus, 5 %",
  ["%d%% above"] = "%d%% darüber",
  ["%d%% under"] = "%d%% darunter",
  ["at the market"] = "zum Marktpreis",
  ["you %s"] = "du %s",
  ["Paid each"] = "Bezahlt pro Stück",
  ["SAVE"] = "SPEICHERN",
  ["%d MORE IN BAGS · SELL"] = "%d WEITERE IN TASCHEN · SELL",
  ["1 MORE IN BAGS · SELL"] = "1 WEITERES IN TASCHEN · SELL",
  ["sold today at %s"] = "heute um %s verkauft",
  ["sold %s at %s"] = "verkauft am %s um %s",
  ["sold, the money is in your mail"] = "verkauft, das Gold liegt in der Post",
  ["This sale could not be matched to its stock."] = "Dieser Verkauf ließ sich keinem Bestand zuordnen.",
  ["%d DAYS"] = "%d TAGE",
  ["TODAY"] = "HEUTE",
  ["YESTERDAY"] = "GESTERN",
  ["SUN"] = "SO",
  ["MON"] = "MO",
  ["TUE"] = "DI",
  ["WED"] = "MI",
  ["THU"] = "DO",
  ["FRI"] = "FR",
  ["SAT"] = "SA",
  ["YOU GOT"] = "ERHALTEN",
  ["%d here · all on goldcap.gg"] = "%d hier · alle auf goldcap.gg",
  ["cost known for %d of %d"] = "Kosten bekannt bei %d von %d",
  ["%s of %s"] = "%s von %s",
  ["%s · gold %s, bags %s"] = "%s · Gold %s, Taschen %s",
  ["set the riding cost: %s"] = "Reitkosten festlegen: %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d TAGE",
  ["profit · synced %s ago"] = "Gewinn · Sync vor %s",
  ["after the AH cut · synced %s ago"] = "nach AH-Gebühr · Sync vor %s",
  ["BEST SALE"] = "BESTER VERKAUF",
  ["%s profit"] = "%s Gewinn",
  ["no sale with a known profit yet"] = "noch kein Verkauf mit bekanntem Gewinn",
  ["OPEN SELL"] = "SELL ÖFFNEN",
  ["Find an item"] = "Gegenstand suchen",
  ["JUST SOLD"] = "GERADE VERKAUFT",
  ["reaches goldcap.gg on /reload or logout"] = "kommt bei /reload oder Logout auf goldcap.gg an",
  ["ON GOLDCAP.GG"] = "AUF GOLDCAP.GG",
  ["latest %d of %d · the rest on goldcap.gg"] = "neueste %d von %d · der Rest auf goldcap.gg",
  ["last %d days"] = "letzte %d Tage",
  ["%d sales · %s"] = "%d Verkäufe · %s",
  ["1 sale · %s"] = "1 Verkauf · %s",
  ["You got"] = "Erhalten",
  ["You paid (%s)"] = "Bezahlt (%s)",
  ["%s each"] = "%s pro Stück",
  ["Sniper"] = "Sniper",
  ["BUY list"] = "BUY-Liste",
  ["set by you"] = "von dir eingetragen",
  ["the auction house"] = "Auktionshaus",
  ["crafted"] = "hergestellt",
  ["The profit is worked out once the money arrives."] = "Der Gewinn wird berechnet, sobald das Gold ankommt.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap hat diesen Kauf nie gesehen, daher gibt es keinen Gewinn anzuzeigen. Trag in SELL ein, was er dich gekostet hat.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "Deine Verkäufe erscheinen hier, sobald du mit geladenem GoldCap einen Briefkasten öffnest.",
  ["List something in SELL first."] = "Stell zuerst etwas in SELL ein.",
  ["No sales match “%s” today."] = "Heute keine Verkäufe zu „%s“.",
  ["No sales match “%s” in these %d days."] = "Keine Verkäufe zu „%s“ in diesen %d Tagen.",
  ["No sales today."] = "Heute keine Verkäufe.",
  ["No sales in these %d days."] = "Keine Verkäufe in diesen %d Tagen.",
  ["▲%d%% over the alert target"] = "▲%d%% über dem Alarmziel",
  ["▲%d%% over usual"] = "▲%d%% über üblich",
  ["▲%d%% over your cap"] = "▲%d%% über deinem Deckel",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap: Die Belohnung im goldenen Rahmen ist im Auktionshaus am meisten wert (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "1 Gegenstand in deinen Taschen bringt im Auktionshaus mehr ein (+%s). Behalte ihn fürs Auktionshaus.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "%d Gegenstände in deinen Taschen bringen im Auktionshaus mehr ein (+%s). Behalte sie fürs Auktionshaus.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "EINS KAUFEN · %s",
  ["not enough gold"] = "nicht genug Gold",
  ["set a cap first"] = "erst einen Deckel setzen",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d Lose",
  ["%s · 1 lot"] = "%s · 1 Los",
  ["%s · over your cap"] = "%s · über deinem Deckel",
  ["no cap for this item. Right-click the line to set one"] =
    "kein Deckel für diesen Gegenstand. Rechtsklick auf die Zeile setzt einen",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "KAUFEN %d · %s",
  ["BUY · %s"] = "KAUFEN · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "Gegenstand nicht gefunden. Mit Umschalt+Klick einfügen oder die Item-ID eingeben.",
  ["Item to add"] = "Gegenstand hinzufügen",
  ["Make a list once, buy it here at or under your price."] =
    "Einmal eine Liste anlegen, hier zu deinem Preis oder darunter kaufen.",
  ["Remove from the list"] = "Von der Liste entfernen",
  ["or plan a whole profession on goldcap.gg"] = "oder plane einen ganzen Beruf auf goldcap.gg",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "DETAILS AUSBLENDEN ▲",
  ["SHOW DETAILS ▼"] = "DETAILS ZEIGEN ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] =
    "Plan auf goldcap.gg aktualisiert · +%d -%d Zeilen",
  ["~ goldcap.gg market value, no live quote yet"] =
    "~ goldcap.gg-Marktwert, noch kein Live-Kurs",
  ["→ needs price"] = "→ braucht Preis",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "%d Gegenstände hat das Spiel noch nicht geladen, sie fehlen. Gleich noch einmal exportieren.",
  ["%s and %d more"] = "%s und %d weitere",
  ["+ New"] = "+ Neu",
  ["Add to favourites"] = "Zu Favoriten hinzufügen",
  ["Added %d items to %s."] = "%d Gegenstände zu %s hinzugefügt.",
  ["%s (%d versions)"] = "%s (%d Versionen)",
  ["Added %d× %s to %s."] = "%d× %s zu %s hinzugefügt.",
  ["Added %d× %s to a new list, %s."] = "%d× %s zu einer neuen Liste hinzugefügt: %s.",
  ["Copy as a TSM item list"] = "Als TSM-Itemliste kopieren",
  ["Copy for Auctionator"] = "Für Auctionator kopieren",
  ["Delete"] = "Löschen",
  ["Delete %s? This cannot be undone."] = "%s löschen? Das lässt sich nicht rückgängig machen.",
  ["Delete this list…"] = "Diese Liste löschen…",
  ["Export"] = "Exportieren",
  ["From goldcap.gg: rename or remove it there"] =
    "Von goldcap.gg: dort umbenennen oder entfernen",
  ["GoldCap: Import a list"] = "GoldCap: Liste importieren",
  ["Import a list…"] = "Liste importieren…",
  ["One list per subgroup"] = "Eine Liste pro Untergruppe",
  ["Import into this list…"] = "In diese Liste importieren…",
  ["Imported %s with %d items."] = "%s mit %d Gegenständen importiert.",
  ["List %d"] = "Liste %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "Listen kommen über den Companion von goldcap.gg, oder hier mit + Neu eine anlegen.",
  ["Lists: click to switch, make, import or export one"] =
    "Listen: klicken zum Wechseln, Anlegen, Importieren oder Exportieren",
  ["Move down"] = "Nach unten",
  ["Move up"] = "Nach oben",
  ["Name this list"] = "Name der Liste",
  ["New list"] = "Neue Liste",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "Eine Liste von goldcap.gg, TSM oder Auctionator einfügen und Importieren drücken.",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "Eine Liste von goldcap.gg, TSM oder Auctionator einfügen und Importieren drücken. Ihre Gegenstände kommen zu %s.",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Mit Strg+C kopieren, dann in Auctionator im Tab „Einkaufen“ importieren.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] =
    "Mit Strg+C kopieren, dann in eine TSM-Gruppe importieren.",
  ["Remove from favourites"] = "Aus Favoriten entfernen",
  ["Rename…"] = "Umbenennen…",
  ["Save"] = "Speichern",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "Das Spiel konnte diese Gegenstände nicht zuordnen: %s. Stattdessen mit Umschalt+Klick ins Gegenstandsfeld einfügen.",
  ["There are no items in this list."] = "In dieser Liste sind keine Gegenstände.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "Das ist der gepackte Gruppenexport von TSM, den nur TSM entpacken kann. Auf goldcap.gg/list einfügen, dort „Als TSM-Gruppe kopieren“ drücken und das Ergebnis hier einfügen.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "Das ist keine Liste, die GoldCap lesen kann. Eine Liste von goldcap.gg, TSM oder Auctionator einfügen.",
  ["in game"] = "im Spiel",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "Die Händler-Reagenzien der Liste. Mit Strg+C kopieren.",
  ["Vendor list"] = "Händlerliste",
  ["run imported: %s (%d lines)"] = "Liste importiert: %s (%d Zeilen)",
  ["the run string is not valid"] = "die Listenzeichenfolge ist ungültig",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "nächster Kauf: %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "Hinzufügen",
  ["Added %d items to a new list, %s."] = "%d Gegenstände zu einer neuen Liste hinzugefügt: %s.",
  ["Clear"] = "Leeren",
  ["Could not read: %s."] = "Nicht lesbar: %s.",
  ["Items to add: %d (%s)"] = "Hinzuzufügen: %d (%s)",
  ["Recent:"] = "Zuletzt:",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Gegenstände mit Umschalt+Klick einfügen, einen Namen eingeben oder eine Item-ID mit x und Anzahl: 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "VERFÜGBAR",
  ["Back to %s"] = "Zurück zu %s",
  ["Click to buy it here. Right-click to add it to a list."] =
    "Klicken, um es hier zu kaufen. Rechtsklick, um es zu einer Liste hinzuzufügen.",
  ["Close search"] = "Suche schließen",
  ["How many"] = "Wie viele",
  ["Loading more results…"] = "Weitere Ergebnisse werden geladen…",
  ["More results"] = "Weitere Ergebnisse",
  ["Nothing on sale for “%s”."] = "Für „%s“ wird nichts angeboten.",
  ["On sale for “%s”: %d"] = "Treffer für „%s“: %d",
  ["Open the auction house to search what's on sale."] =
    "Öffne das Auktionshaus, um das Angebot zu durchsuchen.",
  ["PRICE FROM"] = "PREIS AB",
  ["Search again"] = "Erneut suchen",
  ["Searching the auction house for “%s”…"] = "Suche im Auktionshaus nach „%s“…",
  ["The auction house did not answer. Search again."] =
    "Das Auktionshaus hat nicht geantwortet. Suche erneut.",
  ["Waiting for the auction house…"] = "Warte auf das Auktionshaus…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "dieses Rezept macht aus einer Zutat mehrere verschiedene Gegenstände (Sondieren, Zermalmen, Mahlen), darum bekommt es keine Kosten",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d: kein Kauf gefunden, weder hier noch bei deinen anderen Charakteren",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d: nur %d davon wurden gekauft, für den Rest gibt es keinen Preis",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d: durch Sondieren, Zermalmen oder Mahlen entstanden, nicht gekauft",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d: als verschiedene Varianten gekauft, darum ist unklar, welche benutzt wurde",
  ["%s: %d at the vendor price, %s each"] =
    "%s: %d zum Händlerpreis von je %s",
  ["%s: priced from another character's purchases"] =
    "%s: nach den Käufen eines anderen Charakters bepreist",
  ["%s: %d at the market price, %s each"] =
    "%s: %d zum Marktpreis von je %s",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "Ein Teil dieser Kosten ist eine Schätzung: Reagenzien, die du nicht gekauft hast, werden zu ihrem aktuellen Auktionshauspreis gerechnet",
  ["Vendor"] =
    "Händler",
  ["SELLING %d"] = "VERKAUFE %d",
  ["NOT SELLING %d"] = "VERKAUFE NICHT %d",
  ["POST lists these"] = "EINSTELLEN stellt diese ein",
  ["Tick one to have POST list it."] = "Hake einen an, dann stellt EINSTELLEN ihn ein.",
  ["Selling"] = "Verkaufe",
  ["Not selling"] = "Verkaufe nicht",
  ["POST lists it, and so does the key for posting the next item."] = "EINSTELLEN stellt es ein, ebenso die Taste für den nächsten Gegenstand.",
  ["POST passes it by. Click the item to post it from the bar below."] = "EINSTELLEN lässt es aus. Klicke auf den Gegenstand, um ihn unten in der Leiste einzustellen.",
  ["Marked for you: you bought it on DEALS."] = "Für dich markiert: du hast es unter DEALS gekauft.",
  ["Click to change."] = "Klicken zum Ändern.",
  ["Done for this visit"] = "Für diesen Besuch erledigt",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "EINSTELLEN lässt es aus, bis du das Auktionshaus schließt. Klicke, damit EINSTELLEN es wieder einstellt.",
  ["Mark what to sell with the circle"] = "Markiere mit dem Kreis, was du verkaufen willst",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "Was alles, was EINSTELLEN einstellt, zu diesen Preisen einbringt, nach der Gebühr des Auktionshauses von 5 %.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "Was deine Auktionen einbringen, wenn alle verkauft werden, nach der Gebühr des Auktionshauses von 5 %.",
  ["HOW MANY"] = "ANZAHL",
  ["MAX"] = "MAX",
  ["skipped"] = "übersprungen",
  ["posted"] = "eingestellt",
  ["POST"] = "EINSTELLEN",
  ["SKIP"] = "AUSLASSEN",
  ["then %s"] = "danach %s",
  ["need %d"] = "Bedarf %d",
  ["need %d · have %d"] = "Bedarf %d · vorhanden %d",
  ["cap %s"] = "Deckel %s",
  ["no cap"] = "kein Deckel",
  ["%s under your cap"] = "%s unter deinem Deckel",
  ["at your cap"] = "genau dein Deckel",
  ["for %d"] = "für %d",
  ["goes into %s"] = "für %s",
  ["market price"] = "Marktpreis",
  ["craft %d× (%d per craft)"] = "%d× herstellen (%d pro Herstellung)",
  ["%s spent"] = "%s ausgegeben",
  ["No list yet"] = "Noch keine Liste",
  ["Add to %s"] = "Zu %s hinzufügen",
  ["Add to a new list"] = "Zu einer neuen Liste hinzufügen",
  ["Add %d to a list"] = "%d zu einer Liste hinzufügen",
  ["Checking %d gear, pets and recipes…"] = "Prüfe Ausrüstung, Haustiere und Rezepte (%d)…",
  ["Deals appear here as the auction house answers."] = "Angebote erscheinen hier, sobald das Auktionshaus antwortet.",
  ["checking items %d of %d"] = "prüfe Gegenstände %d von %d",
  ["deals %s · watching %d items"] = "Angebote %s · beobachte %d Gegenstände",
  ["Flips"] = "Weiterverkauf",
  ["Rare finds"] = "Seltene Funde",
  ["No flips on this realm right now"] = "Gerade nichts zum Weiterverkaufen auf diesem Realm",
  ["No rare finds on this realm right now"] = "Gerade keine seltenen Funde auf diesem Realm",
  ["Nothing here you lack"] = "Hier fehlt dir nichts",
  ["Only what I lack"] = "Nur was mir fehlt",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "Zeigt nur, was dein Account noch nicht gesammelt hat: Aussehen, Haustiere, Spielzeuge und Reittiere, und Rezepte, die dieser Charakter nicht kennt.",
  ["Not collected"] = "Nicht gesammelt",
  ["Not known by this character"] = "Diesem Charakter unbekannt",
  ["Appearance known"] = "Aussehen bekannt",
  ["Cheapest of %d realms"] = "Am günstigsten von %d Realms",
  ["Among the cheapest 10%% of %d realms"] = "Unter den günstigsten 10%% von %d Realms",
  ["Cheaper than 3 in 4 of %d realms"] = "Günstiger als 3 von 4 der %d Realms",
  ["Sold %d times in 30 days"] = "In 30 Tagen %d-mal verkauft",
  ["Sold once in 30 days"] = "In 30 Tagen einmal verkauft",
  ["last for %s %s"] = "zuletzt für %s %s",
  ["%d days ago"] = "vor %d Tagen",
  ["1 day ago"] = "vor 1 Tag",
  ["%d hours ago"] = "vor %d Stunden",
  ["1 hour ago"] = "vor 1 Stunde",
  ["less than an hour ago"] = "vor weniger als einer Stunde",
  ["No sale seen in 30 days"] = "In 30 Tagen kein Verkauf gesehen",
  ["Sold %d times in 7 days on %d realms"] = "In 7 Tagen %d-mal auf %d Realms verkauft",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "Seltener Fund: selten verkauft, darum nennt GoldCap keinen Preis dafür",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "Willkommen bei GoldCap",
  ["Your GoldCap prices"] = "Deine GoldCap-Preise",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap zeigt seine Preise in den Tooltips der Gegenstände. Im Auktionshaus hat der GoldCap-Tab:",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "Findet Gegenstände, die unter ihrem üblichen Verkaufspreis angeboten werden, und prüft jeden vor dem Kauf.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "Findet Gegenstände, die unter dem Händlerpreis oder weit unter ihrem üblichen Preis angeboten werden.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "Bewertet alles in deinen Taschen. EINSTELLEN stellt es ein, ein Gegenstand pro Klick.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "Was du verkauft hast, und der Gewinn bei jedem Verkauf, dessen Einkaufspreis GoldCap kennt.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "Einkaufslisten für Handwerk: kauft jeden Gegenstand bis zum Preis, den du festlegst.",
  ["No prices for your region yet"] = "Noch keine Preise für deine Region",
  ["Only the prices GoldCap came with, from %s ago"] = "Nur die mitgelieferten Preise von GoldCap, Stand vor %s",
  ["Fresh prices from the Companion, %s ago"] = "Frische Preise vom Companion, vor %s",
  ["The Companion last sent prices %s ago"] = "Der Companion hat zuletzt vor %s Preise gesendet",
  ["You pasted these prices %s ago"] = "Du hast diese Preise vor %s eingefügt",
  ["The Companion's prices could not be read"] = "Die Preise des Companion konnten nicht gelesen werden",
  ["Everyone's prices are in, from %s ago"] = "Preise aller Spieler sind da, Stand vor %s",
  ["The GoldCap Companion brought another auction house's prices."] =
    "Der GoldCap Companion hat die Preise eines anderen Auktionshauses gebracht.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "Für die Preise von hier: Lass einen Scan hier durchlaufen, gib /reload ein, warte etwa zehn Sekunden und gib noch einmal /reload ein.",
  ["No prices from other players for this auction house yet"] =
    "Noch keine Preise anderer Spieler für dieses Auktionshaus",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "Keine frischen Preise für deinen Realm, deshalb findet DEALS keine Angebote. GoldCap Companion bringt sie und hält sie frisch: %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "Deine eingefügten Preise sind %s alt. GoldCap Companion holt alle 30 Minuten frische und bringt deine Gruppen von goldcap.gg: %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion hat seit %s keine Preise gesendet. Prüfe, ob er läuft, sein Symbol sitzt neben der Uhr: %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Konnte nicht lesen, was der Companion geschrieben hat. Aktualisiere GoldCap und GoldCap Companion: %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion ergänzt deine Scans um die Scans aller Spieler mit GoldCap in diesem Auktionshaus, für mehr Gegenstände mit Preis und neuere Preise: %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "Für dieses Auktionshaus gibt es noch keine Preise von anderen Spielern. Wenn GoldCap Companion nicht läuft, starte ihn: %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "Seit %s hat niemand einen Scan dieses Auktionshauses geteilt",
  ["Prices from your own scans only"] = "Preise nur aus deinen eigenen Scans",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "Diese Preise kamen mit GoldCap und ändern sich nur, wenn GoldCap selbst aktualisiert wird. DEALS braucht frische Preise von deinem Realm, um etwas zu finden, bis dahin findet es keine Deals.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "GoldCap hat keine mitgelieferten Preise für deine Region, deshalb findet DEALS keine Deals, bis GoldCap Companion sie liefert.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "Neue Preise erreichen GoldCap bei jedem Login und bei /reload.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS und alle Preise richten sich nach dem, was zuletzt gesendet wurde. Prüfe, ob GoldCap Companion läuft (sein Symbol sitzt neben der Uhr), und gib dann /reload ein.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Ein eingefügter Text ist nach einem Tag veraltet. GoldCap Companion holt alle 30 Minuten frische Preise für dich.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Bei so alten Preisen kann DEALS Deals zeigen, die es nicht mehr gibt. GoldCap Companion holt alle 30 Minuten frische Preise für dich.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap konnte nicht lesen, was der Companion geschrieben hat (%s). Aktualisiere GoldCap und GoldCap Companion und gib dann /reload ein.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "Deine eigenen Scans und die aller anderen GoldCap-Spieler werden kombiniert: Bei jedem Gegenstand gewinnt der neuere Preis.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "Deine eigenen Scans funktionieren weiter. Prüfe, ob GoldCap Companion läuft (sein Symbol sitzt neben der Uhr), und gib dann /reload ein.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "Deine eigenen Scans funktionieren in der Zwischenzeit. Falls GoldCap Companion nicht läuft, starte ihn und gib /reload ein.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion läuft und bringt jeden Scan dieses Auktionshauses, den GoldCap-Spieler teilen, aber in letzter Zeit kam keiner. Deine eigenen Scans funktionieren weiterhin.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap kennt nur, was deine eigenen Scans dieses Auktionshauses gefunden haben. Mit GoldCap Companion bekommst du auch die Scans aller GoldCap-Spieler hier: mehr Gegenstände mit Preis und neuere Preise.",
  ["Get GoldCap Companion"] = "GoldCap Companion holen",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "Eine kleine kostenlose App für Windows, macOS und Linux. Sie holt alle 30 Minuten die Preise deines Realms, ganz ohne Konto. Ihr Code ist offen auf GitHub.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "Eine kleine kostenlose App für Windows, macOS und Linux. Alle 30 Minuten bringt sie die Preise, die jeder GoldCap-Spieler in deinem Auktionshaus gescannt hat, ganz ohne Konto. Ihr Code ist offen auf GitHub.",
  ["1. Copy this link (%s) and open it in your browser:"] =
    "1. Kopiere diesen Link (%s) und öffne ihn in deinem Browser:",
  ["2. Install GoldCap Companion and start it."] = "2. Installiere GoldCap Companion und starte ihn.",
  ["3. Back in the game, type /reload."] = "3. Zurück im Spiel: gib /reload ein.",
  ["Not installed on this computer? It is here:"] =
    "Nicht auf diesem Computer installiert? Hier gibt es ihn:",
  ["The latest version is here:"] = "Die neueste Version gibt es hier:",
  ["/gc companion opens this window again."] = "/gc companion öffnet dieses Fenster erneut.",
  ["Got it"] = "Verstanden",
  ["Don't remind me"] = "Nicht mehr erinnern",
  ["sells within a day"] = "verkauft sich innerhalb eines Tages",
  ["sells in about 1 day"] = "verkauft sich in etwa 1 Tag",
  ["sells in about %d days"] = "verkauft sich in etwa %d Tagen",
  ["Sell here for %s, %s"] = "Hier verkaufen für %s, %s",
  ["Sell on %s for %s, %s"] = "Auf %s verkaufen für %s, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "Bringt mehr auf %s, wo du keinen Charakter hast: %s, %s",
  ["Among the 5 cheapest of %d realms"] = "Unter den 5 billigsten von %d Realms",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "Der Preis ist mit dem geprüft, wofür das in der Region verkauft wurde. Wo es sich am besten verkauft, steht unten.",
  ["Sell on"] = "Verkaufen auf",
  ["Cheapest realms"] = "Billigste Realms",
  ["Better on"] = "Besser auf",
  ["under a day"] = "unter einem Tag",
  ["about 1 day"] = "etwa 1 Tag",
  ["about %d days"] = "etwa %d Tage",
  ["top 5 of %d"] = "Top 5 von %d",
  ["this realm"] = "dieser Realm",
  ["Put in the Warband Bank"] = "In die Kriegsmeutenbank legen",
  ["Take out to sell here"] = "Entnehmen und hier verkaufen",
  ["Can't be sold"] = "Nicht verkäuflich",
  ["Warbound until equipped: the auction house refuses it"] = "Bis zum Anlegen an die Kriegsmeute gebunden: das Auktionshaus nimmt es nicht an",
  ["here: %s, %s"] = "hier: %s, %s",
  ["for %s: %s, %s"] = "für %s: %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "Dann logge einen Charakter auf diesem Realm ein und öffne eine Bank: GoldCap zeigt, was du entnehmen sollst.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "Dann stelle es im Auktionshaus über den Verkaufen-Reiter von GoldCap ein.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "An einer Bank: welche Flips du für einen anderen deiner Realms in die Kriegsmeutenbank legst und welche du entnimmst und hier verkaufst. /gc route zeigt sie überall.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "Wo sich jeder Flip verkauft, kommt mit den Regionsdaten des Companion: noch nichts da.",
  ["Nothing in your bags sells notably better on another of your realms."] = "Nichts in deinen Taschen verkauft sich auf einem anderen deiner Realms deutlich besser.",
  ["What to take out of the Warband Bank shows at a bank."] = "Was du aus der Kriegsmeutenbank nehmen sollst, zeigt sich an einer Bank.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "GRUPPE",
  ["Listed at or under the deal price of a group you follow (%s)"] = "Zum Dealpreis einer Gruppe, der du folgst, oder darunter angeboten (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "jeweils 1",
  ["all you have"] = "alles, was du hast",
  ["%d h"] = "%d Std.",
  ["not under %d%% of usual"] = "nicht unter %d%% des üblichen Preises",
  ["not under the cost to craft"] = "nicht unter den Herstellungskosten",
  ["%d%% cheaper each time it comes back"] = "jedes Mal %d%% billiger, wenn es zurückkommt",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "Gruppe, der du folgst: %s",
  ["Marked for you: it is in a group you follow."] = "Für dich markiert: es ist in einer Gruppe, der du folgst.",
  ["under group floor"] = "unter Gruppenboden",
  ["the market is under your group's floor. Type a price to post anyway"] = "der Markt liegt unter dem Boden deiner Gruppe. Gib einen Preis ein, um trotzdem einzustellen",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "kleines Unterbieten",
  ["relisting would go under your group's floor. Hold"] = "neu einzustellen ginge unter den Boden deiner Gruppe. Halten",
  ["undercut by less than your cancel setting. Hold"] = "um weniger als deine Abbruch-Einstellung unterboten. Halten",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "%d Posten abbrechen? Du verlierst %s an Gebühren. Ein Druck pro Posten, zuerst BESTÄTIGEN.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "%d Posten abbrechen? Ein Druck pro Posten, zuerst BESTÄTIGEN.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "1 Posten abbrechen? Du verlierst die Gebühr von %s. Drücke BESTÄTIGEN.",
  ["Cancel 1 lot? Press CONFIRM."] = "1 Posten abbrechen? Drücke BESTÄTIGEN.",
  ["CANCEL NEXT (%d)"] = "NÄCHSTEN ABBRECHEN (%d)",
  ["Press again to cancel the next lot"] = "Drücke erneut, um den nächsten Posten abzubrechen",
  ["Stopped: 20 seconds without a press"] = "Angehalten: 20 Sekunden nicht gedrückt",
  ["Stop"] = "Stopp",
  ["Forget kept items"] = "Behaltene Gegenstände vergessen",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "An Händler verkaufen listet ungebundene Gegenstände auf, für die ein Händler so viel zahlt wie das Auktionshaus nach seinem Anteil, gemessen nur an einem Auktionshauspreis aus den letzten 24 Stunden, nie an den Preisen, die das Addon mitbringt. Graue Gegenstände überlässt es der Plunder-Schaltfläche des Händlerfensters.",
  ["Sell to vendor"] = "An Händler verkaufen",
  ["Sell %d for %s"] = "%d für %s verkaufen",
  ["%d more after this"] = "%d weitere danach",
  ["Right click a line to keep that item."] = "Rechtsklick auf eine Zeile, um diesen Gegenstand zu behalten.",
  ["Never sell this"] = "Nie verkaufen",
  ["The game sells one stack per press here."] = "Das Spiel verkauft hier pro Klick nur einen Stapel.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "%d Stapel für %s verkauft. Der Rückkauf hält die letzten 12 Verkäufe.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "1 Stapel für %s verkauft. Der Rückkauf hält die letzten 12 Verkäufe.",
  ["Reagents cost %s"] = "Reagenzien kosten %s",
  ["One craft sells for %s after the auction house cut"] = "Eine Herstellung bringt nach der Auktionshausgebühr %s",
  ["Profit %s"] = "Gewinn %s",
  ["No GoldCap price for %s"] = "Kein GoldCap-Preis für %s",
  ["Worth crafting"] = "Lohnt sich herzustellen",
  ["Sells about %s a day"] = "Verkauft sich etwa %s-mal am Tag",
  ["Slow seller"] = "Verkauft sich langsam",
  ["Reagents for one craft"] = "Reagenzien für eine Herstellung",
  ["Sold a day on your auction house"] = "Pro Tag in deinem Auktionshaus verkauft",
  ["under one"] = "weniger als eins",
  ["Profit a day if you sold them all"] = "Gewinn pro Tag, wenn du alle verkaufst",
  ["up to %s"] = "bis zu %s",
  ["Deposit to post one"] = "Kaution für ein Angebot",
  ["%s, back when it sells"] = "%s, zurück beim Verkauf",
  ["Click to open the recipe. Right-click to queue it."] = "Klicken öffnet das Rezept. Rechtsklick reiht es ein.",
  ["Not learned yet. Click to see the recipe."] = "Noch nicht erlernt. Klicken zeigt das Rezept.",
  ["Unlearned recipes too"] = "Auch nicht erlernte Rezepte",
  ["Not learned"] = "Nicht erlernt",
  ["The profession window's own filter hides recipes you have not learned."] = "Der Filter des Berufsfensters blendet Rezepte aus, die du nicht erlernt hast.",
  ["Best profit a craft"] = "Bester Gewinn pro Herstellung",
  ["reagents at their cheapest quality"] = "Reagenzien in der günstigsten Qualität",
  ["Costs %s, sells for %s"] = "Kostet %s, bringt %s",
  ["%d a craft. Costs %s, sells for %s"] = "%d pro Herstellung. Kostet %s, bringt %s",
  ["about %s a day"] = "etwa %s am Tag",
  ["Add one craft to the queue"] = "Eine Herstellung zur Warteschlange hinzufügen",
  ["Hide this panel"] = "Dieses Panel ausblenden",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "Der GoldCap-Knopf am Fensterrand holt es zurück. EINSTELLUNGEN, ANZEIGE schaltet beides aus.",
  ["Note at vendors"] = "Hinweis beim Händler",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "GoldCap-Panel anzeigen: Lohnt sich herzustellen und die Herstellungs-Warteschlange.",
  ["1 more recipe makes no profit now."] = "1 weiteres Rezept bringt gerade keinen Gewinn.",
  ["%d more recipes make no profit now."] = "%d weitere Rezepte bringen gerade keinen Gewinn.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "1 Rezept hat keinen GoldCap-Preis für ein Reagenz oder das Ergebnis.",
  ["%d have no GoldCap price for a reagent or what they make."] = "%d Rezepte haben keinen GoldCap-Preis für ein Reagenz oder das Ergebnis.",
  ["No recipe here has a GoldCap price yet"] = "Hier hat noch kein Rezept einen GoldCap-Preis",
  ["No recipe here makes a profit now"] = "Hier bringt gerade kein Rezept Gewinn",
  ["This recipe"] = "Dieses Rezept",
  ["In queue: %d"] = "In der Warteschlange: %d",
  ["Restock to %d"] = "Auffüllen auf %d",
  ["Reagents"] = "Reagenzien",
  ["Sells for, after cut"] = "Verkauf nach Gebühr",
  ["Profit a craft"] = "Gewinn pro Herstellung",
  ["Add to queue"] = "Zur Warteschlange",
  ["Restock to"] = "Auffüllen auf",
  ["How many crafts of %s?"] = "Wie oft %s herstellen?",
  ["Restock %s to how many? 0 takes it off the queue."] = "%s auf wie viele auffüllen? 0 nimmt es aus der Warteschlange.",
  ["Type a whole number"] = "Gib eine ganze Zahl ein",
  ["Queue"] = "Warteschlange",
  ["%d to craft"] = "%d herzustellen",
  ["%d to craft. Reagents for %d now"] = "%d herzustellen. Reagenzien jetzt für %d",
  ["Restock to %d: you hold %d, %d crafts"] = "Auffüllen auf %d: %d vorrätig, %d Herstellungen",
  ["Restock to %d: you hold %d, 1 craft"] = "Auffüllen auf %d: %d vorrätig, 1 Herstellung",
  ["%d crafted, %d to go"] = "%d hergestellt, noch %d",
  ["Crafting %d one after another. Moving stops it."] = "Stellt %d nacheinander her. Bewegung bricht es ab.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "Auktionen noch nicht gezählt: öffne im Auktionshaus den Verkaufen-Reiter von GoldCap",
  ["Remove from queue"] = "Aus der Warteschlange nehmen",
  ["The queue is empty. Add a recipe from This recipe."] = "Die Warteschlange ist leer. Füge ein Rezept unter „Dieses Rezept“ hinzu.",
  ["Missing"] = "Fehlt",
  ["about %s to buy"] = "Einkauf für etwa %s",
  ["%d have no price yet"] = "%d haben noch keinen Preis",
  ["1 has no price yet"] = "1 hat noch keinen Preis",
  ["%d in your mailbox"] = "%d im Briefkasten",
  ["about %s"] = "etwa %s",
  ["%s is not sold on the auction house"] = "%s gibt es nicht im Auktionshaus",
  ["Nothing is missing for the queue"] = "Für die Warteschlange fehlt nichts",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "Nichts zu kaufen. Nimm vor dem Herstellen, was im Briefkasten liegt.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "Einige Reagenzien liegen im Briefkasten. Nimm sie vor dem Herstellen heraus.",
  ["Make a BUY list"] = "BUY-Liste erstellen",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "Der BUY-Tab am Auktionshaus kauft, was fehlt, und die Liste folgt der Warteschlange.",
  ["Craft queue"] = "Herstellungs-Warteschlange",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "BUY-Liste %s liegt im BUY-Tab am Auktionshaus bereit",
  ["Currency %d"] = "Währung %d",
  ["%d in bags, %d in the Warband Bank"] = "%d in den Taschen, %d in der Kriegsmeutenbank",
  ["Keep in bags: %d of each"] = "In den Taschen behalten: je %d",
  ["How many of each item in %s to keep in your bags?"] = "Wie viele von jedem Gegenstand aus %s willst du in den Taschen behalten?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "Bleibt in den Taschen: %s ×%d, kann noch zurückgegeben werden",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "Bleibt in den Taschen: %s ×%d, die Kriegsmeutenbank nimmt es nicht",
  ["%d in bags, %d in your bank"] = "%d in den Taschen, %d in deiner Bank",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "Bleibt in den Taschen: %s ×%d, deine Bank nimmt es nicht",
  ["None of your groups' items are in your bags or this bank."] = "Keine Gegenstände deiner Gruppen sind in deinen Taschen oder in dieser Bank.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "Keine Gegenstände deiner Gruppen sind in deinen Taschen oder in dieser Bank. Einige liegen in der %s: wähle sie oben.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "Du folgst noch keiner Gruppe. Folge welchen auf goldcap.gg unter Gruppen, und der GoldCap Companion bringt sie hierher: was jede in deinen Taschen und dieser Bank hat, mit einem Klick eingelagert oder herausgenommen.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "Hort",
  ["Bags %d free"] = "Taschen: %d frei",
  ["Bank %d free"] = "Bank: %d frei",
  ["Your groups"] = "Deine Gruppen",
  ["bags"] = "Taschen",
  ["bank"] = "Bank",
  ["Store all"] = "Alles einlagern",
  ["Take all out"] = "Alles entnehmen",
  ["Store"] = "Einlagern",
  ["Take out"] = "Entnehmen",
  ["%s ×%d (%d left)"] = "%s ×%d (noch %d)",
  ["Nothing to move"] = "Nichts zu verschieben",
  ["Gather"] = "Sammeln",
  ["Craft"] = "Herstellung",
  ["Flip"] = "Weiterverkauf",
  ["Stock"] = "Vorrat",
  ["%d groups"] = "%d Gruppen",
  ["%d more groups have nothing to move at this bank"] = "%d weitere Gruppen haben in dieser Bank nichts zu verschieben",
  ["1 more group has nothing to move at this bank"] = "1 weitere Gruppe hat in dieser Bank nichts zu verschieben",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "Zu verschieben %d",
  ["All %d"] = "Alle %d",
  ["By value"] = "Nach Wert",
  ["By name"] = "Nach Name",
  ["No group or item matches your search."] = "Keine Gruppe und kein Gegenstand passt zu deiner Suche.",
  ["%d groups selected"] = "%d Gruppen ausgewählt",
  ["1 group selected"] = "1 Gruppe ausgewählt",
  ["Clear the selection"] = "Auswahl aufheben",
  ["Moving to %s"] = "Verschieben in die %s",
  ["Moving to your bags"] = "Verschieben in die Taschen",
  ["Tick groups to move several at once"] = "Hake Gruppen ab, um mehrere auf einmal zu verschieben",
  ["Worth about %s"] = "Wert etwa %s",
  ["Stop moving"] = "Verschieben stoppen",
  ["%d stacks into %s"] = "%d Stapel in die %s",
  ["1 stack into %s"] = "1 Stapel in die %s",
  ["%d stacks into your bags"] = "%d Stapel in die Taschen",
  ["1 stack into your bags"] = "1 Stapel in die Taschen",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", %d nicht angezeigt",
  ["Ready now"] = "Jetzt bereit",
  ["Prices are up"] = "Preise sind gestiegen",
  ["For your crafts"] = "Für deine Herstellung",
  ["Put away"] = "Wegräumen",
  ["%d items sell above your usual price"] = "%d Gegenstände verkaufen sich über deinem üblichen Preis",
  ["1 item sells above your usual price"] = "1 Gegenstand verkauft sich über deinem üblichen Preis",
  ["Nothing sells above your usual price now"] = "Gerade verkauft sich nichts über deinem üblichen Preis",
  ["Reagents for the %d crafts in your queue"] = "Reagenzien für die %d Herstellungen in deiner Warteschlange",
  ["Reagents for the craft in your queue"] = "Reagenzien für die Herstellung in deiner Warteschlange",
  ["Your craft queue is empty"] = "Deine Herstellungs-Warteschlange ist leer",
  ["What you are not selling now, keeping what each group keeps"] = "Was du gerade nicht verkaufst; was jede Gruppe behält, bleibt in den Taschen",
  ["Take out %s"] = "%s entnehmen",
  ["Take out %d stacks"] = "%d Stapel entnehmen",
  ["Take out 1 stack"] = "1 Stapel entnehmen",
  ["Store %d stacks"] = "%d Stapel einlagern",
  ["Store 1 stack"] = "1 Stapel einlagern",
  ["%d stacks"] = "%d Stapel",
  ["1 stack"] = "1 Stapel",
  ["and %d more"] = "und %d weitere",
  ["These sell above the usual price you set for their group."] = "Diese verkaufen sich über dem üblichen Preis, den du für ihre Gruppe festgelegt hast.",
  ["Price per unit: now / usual"] = "Preis pro Stück: jetzt / üblich",
  ["Takes them out to your bags, ready for the Sell tab."] = "Legt sie in deine Taschen, bereit für den Verkaufen-Reiter.",
  ["What your craft queue needs that your bags lack, from this bank."] = "Was deine Herstellungs-Warteschlange braucht und deinen Taschen fehlt, aus dieser Bank.",
  ["Per reagent: need / in bags / taken"] = "Je Reagenz: benötigt / in Taschen / entnommen",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "Lässt aus, was sich über seinem üblichen Preis verkauft und was deine Herstellungs-Warteschlange braucht.",
  ["Carry to another realm"] = "Auf einen anderen Realm bringen",
  ["Put in"] = "Einlegen",
  ["Make room"] = "Platz schaffen",
  ["Put back"] = "Zurücklegen",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "Legt jeden Stapel aus deinen Taschen, den die %s nimmt, hinein, außer dem Ruhestein, und merkt sich alles für Zurücklegen.",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "Holt aus der %s zurück, was Platz schaffen dort hineingelegt hat. Es landet dort, wo deine Taschen Platz haben, nicht an den alten Plätzen.",
  ["What Make room put away is in %s: switch to it to put it back."] = "Was Platz schaffen weggelegt hat, liegt in der %s: wechsle dorthin, um es zurückzulegen.",
  ["Make room has put nothing away to bring back."] = "Platz schaffen hat nichts weggelegt, das zurückzuholen wäre.",
  ["Prices from the Companion, %s ago"] = "Preise vom Companion, vor %s",
  ["What Make room put away is still in %s: put it back first."] = "Was Platz schaffen weggelegt hat, liegt noch in der %s: lege es zuerst zurück.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "Eine neuere Version von GoldCap hat gespeichert, was Platz schaffen sich merkt: aktualisiere GoldCap, um es zu nutzen.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap kennt Namen und Realm dieses Charakters noch nicht, daher kann sich Platz schaffen nicht merken, was es weglegt.",
  ["GROUPS"] = "GRUPPEN",
  ["ALL %d"] = "ALLE %d",
  ["MY GROUPS %d"] = "MEINE GRUPPEN %d",
  ["MY GROUPS"] = "MEINE GRUPPEN",
  ["Post goes through your groups only"] = "EINSTELLEN geht nur deine Gruppen durch",
  ["Post goes through %s only"] = "EINSTELLEN geht nur %s durch",
  ["Nothing left in this group"] = "In dieser Gruppe ist nichts mehr übrig",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "Alles aus dieser Gruppe in deinen Taschen ist eingestellt. Wähle ALLE, um den Rest deiner Taschen zu sehen.",
  ["Nothing of this group is listed"] = "Nichts aus dieser Gruppe ist eingestellt",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "Kein Gegenstand dieser Gruppe hat eine laufende Auktion. Wähle ALLE, um alle Auktionen zu sehen.",
  ["Posting your groups: %d of %d done"] = "Deine Gruppen einstellen: %d von %d erledigt",
  ["Posting %s: %d of %d done"] = "%s einstellen: %d von %d erledigt",
  ["your default from Settings"] = "dein Standard aus den Einstellungen",
  ["%s never posts under %s"] = "%s wird nie unter %s eingestellt",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "Jeder Gegenstand startet mit diesem Preis. Der Boden einer Gruppe gilt weiter, und ein Preis unter dem, was du bezahlt hast, steht weiter in Rot.",
  ["Sells here within a day"] = "Verkauft sich hier innerhalb eines Tages",
  ["Sells here in about 1 day"] = "Verkauft sich hier in etwa 1 Tag",
  ["Sells here in about %d days"] = "Verkauft sich hier in etwa %d Tagen",
  ["Sells on %s within a day"] = "Verkauft sich auf %s innerhalb eines Tages",
  ["Sells on %s in about 1 day"] = "Verkauft sich auf %s in etwa 1 Tag",
  ["Sells on %s in about %d days"] = "Verkauft sich auf %s in etwa %d Tagen",
  ["Sold once in 7 days"] = "In 7 Tagen einmal verkauft",
  ["Sold %d times in 7 days"] = "In 7 Tagen %d-mal verkauft",
  ["after the 5% cut, if it sells at the region's price"] = "nach 5% Gebühr, falls er sich zum Regionspreis verkauft",
  ["a unit, at or under the group's price of %s"] = "pro Stück, zu oder unter dem Gruppenpreis von %s",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "Aus einer Gruppe, der du auf goldcap.gg folgst. Ob er sich weiterverkauft, entscheidest du.",
  ["Region price"] = "Regionspreis",
  ["Group's price"] = "Gruppenpreis",
  ["at or under the group's price. Click Buy to purchase"] = "zu oder unter dem Gruppenpreis. Kaufen klicken zum Kaufen",
  ["price checked a moment ago. Whether it sells is your call"] = "Preis gerade eben geprüft. Ob er sich verkauft, entscheidest du",
  ["GoldCap is checking prices here"] = "GoldCap prüft hier Preise",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "Das Auktionshaus zeigt die Suchen von GoldCap in dieser Liste, deshalb ändert sie sich von selbst. Um die Liste selbst zu nutzen, such etwas, wähl eine Kategorie oder klick auf den Stern. GoldCap überlässt sie dir dann, bis du auf AUTO oder SCAN klickst.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "Auf dieser Liste prüft Auto die Items, die sie beobachtet, Runde um Runde. Wechsle zu Waren, dann scannt es wieder den Warenmarkt.",
  ["Craft %d"] = "Herstellen %d",
  ["Crafting"] = "Stellt her",
  ["Crafting %s now. Wait for it to finish."] = "%s wird gerade hergestellt. Warte, bis es fertig ist.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "Stellt jetzt %d nacheinander her, mit den Reagenzien, die das Berufsfenster nehmen würde. Bewegung bricht es ab.",
  ["Open %s to craft it here."] = "Öffne %s, um es hier herzustellen.",
  ["Open this recipe's profession to craft it here."] =
    "Öffne den Beruf dieses Rezepts, um es hier herzustellen.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "Die Reagenzien reichen für keine Herstellung. Unter Fehlt steht, was dir fehlt.",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "An Twinks senden",
  ["Postage"] = "Porto",
  ["Send all"] = "Alle senden",
  ["1 mail to 1 of your characters"] = "1 Brief an 1 deiner Charaktere",
  ["%d mails to 1 of your characters"] = "%d Briefe an 1 deiner Charaktere",
  ["%d mails to %d of your characters"] = "%d Briefe an %d deiner Charaktere",
  ["%s to %s"] = "%s an %s",
  ["%s to %s in one mail"] = "%s an %s in einem Brief",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s und %s",
  ["%s. %d stacks."] = "%s. %d Stapel.",
  ["%s. 1 stack."] = "%s. 1 Stapel.",
  ["Sending 1 mail"] = "1 Brief wird gesendet",
  ["Sending %d mails"] = "%d Briefe werden gesendet",
  ["%s went to %s."] = "%s: an %s gesendet.",
  ["%s went to %s in one mail."] = "%s: in einem Brief an %s gesendet.",
  ["Sending %s to %s now."] = "Jetzt geht %s an %s.",
  ["Mail %d of %d: %s to %s"] = "Brief %d von %d: %s an %s",
  ["%d sent"] = "%d gesendet",
  ["Nothing to send now"] = "Gerade nichts zu senden",
  ["Follow groups on goldcap.gg to send them to your alts here."] =
    "Folge Gruppen auf goldcap.gg, um sie hier an deine Twinks zu senden.",
  ["Your groups have nothing in your bags beyond what they keep."] =
    "Deine Gruppen haben in den Taschen nichts über das hinaus, was sie behalten.",
  ["Your groups in your bags"] = "Deine Gruppen in den Taschen",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "Gold wird nie gesendet, und was eine Gruppe behält, bleibt in deinen Taschen. Seelengebundenes bleibt auch. Ein Brief fasst bis zu 12 Stapel, eine große Gruppe geht also in mehreren Briefen.",
  ["Keep %d"] = "Behalten %d",
  ["Who sells it?"] = "Wer verkauft es?",
  ["This character"] = "Dieser Charakter",
  ["Send"] = "Senden",
  ["Send to %s? Press again"] = "An %s senden? Drücke erneut",
  ["Sent"] = "Gesendet",
  ["Sending"] = "Wird gesendet",
  ["Next"] = "Als Nächstes",
  ["Choose who it goes to, once. GoldCap remembers."] = "Wähle einmal, an wen es geht. GoldCap merkt es sich.",
  ["This character sells them, so they stay."] = "Dieser Charakter verkauft sie, also bleiben sie.",
  ["Nothing to send beyond what it keeps."] = "Nichts zu senden über das hinaus, was sie behält.",
  ["Bound to you: a mail cannot take it."] = "An dich gebunden: Ein Brief kann es nicht mitnehmen.",
  ["Can still be refunded: a mail would end that, so it stays."] =
    "Noch erstattbar: Ein Brief würde das beenden, also bleibt es.",
  ["Who sells %s?"] = "Wer verkauft %s?",
  ["Your characters on this realm"] = "Deine Charaktere auf diesem Realm",
  ["Type a name"] = "Namen eingeben",
  ["Nobody yet"] = "Noch niemand",
  ["gets %s"] = "bekommt %s",
  ["seen today"] = "heute gesehen",
  ["seen yesterday"] = "gestern gesehen",
  ["seen %d days ago"] = "vor %d Tagen gesehen",
  ["Name or Name-Realm"] = "Name oder Name-Realm",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "Bei einem Namen, der keiner deiner Charaktere ist, fragt GoldCap einmal nach, bevor der erste Brief geht.",
  ["Type a character name"] = "Gib einen Charakternamen ein",
  ["Mail goes only to a character on this realm or a connected one."] =
    "Briefe gehen nur an Charaktere auf diesem Realm oder einem verbundenen.",
  ["Mail goes only to a character of your faction."] = "Briefe gehen nur an Charaktere deiner Fraktion.",
  ["Don't send this group"] = "Diese Gruppe nicht senden",
  ["Send this group again"] = "Diese Gruppe wieder senden",
  ["Not sent"] = "Nicht gesendet",
  ["Not sent from this realm."] = "Von diesem Realm wird nichts gesendet.",
  ["Show 1 group not sent"] = "1 nicht gesendete Gruppe zeigen",
  ["Show %d groups not sent"] = "%d nicht gesendete Gruppen zeigen",
  ["Hide the groups not sent"] = "Nicht gesendete Gruppen ausblenden",
  ["Every group here is set not to be sent."] = "Jede Gruppe hier ist auf Nicht senden gestellt.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] =
    "Der Briefkasten hat nicht geantwortet. Sieh in deinen Taschen und im Reiter Brief senden nach.",
  ["Stopped: something is on your cursor."] = "Gestoppt: Du hast etwas am Mauszeiger.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "Kein freier Taschenplatz, um %s zu teilen, deshalb bleibt mehr davon übrig, als du behalten willst.",
  ["The split did not show up in your bags in time and was put back."] = "Der geteilte Teil erschien nicht rechtzeitig in deinen Taschen und wurde zurückgelegt.",
  ["Stopped: the Send Mail tab already holds items."] = "Gestoppt: Im Reiter Brief senden liegen schon Gegenstände.",
  ["Stopped: %s would not go into the mail."] = "Gestoppt: %s ließ sich nicht anhängen.",
  ["Stopped."] = "Gestoppt.",
  ["The Send Mail tab was closed."] = "Der Reiter Brief senden wurde geschlossen.",
  ["Sent 1 mail."] = "1 Brief gesendet.",
  ["Sent %d mails."] = "%d Briefe gesendet.",
  ["The mail to %s did not go."] = "Der Brief an %s ging nicht raus.",
  ["Postage is %s and this character has %s."] = "Das Porto beträgt %s, dieser Charakter hat %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "Deine anderen Charaktere erscheinen hier, sobald sich jeder einmal mit GoldCap eingeloggt hat.",
  ["Disenchant"] = "Entzaubern",
  ["Disenchant next"] = "Nächsten Gegenstand entzaubern",
  ["Now"] = "Jetzt",
  ["Mats pay more: about %s against %s from a vendor."] =
    "Das Material bringt mehr: etwa %s gegenüber %s beim Händler.",
  ["A vendor pays more: %s against about %s in mats."] = "Der Händler zahlt mehr: %s gegenüber etwa %s an Material.",
  ["GoldCap learns what this gives the first time."] = "GoldCap lernt beim ersten Mal, was das ergibt.",
  ["GoldCap has no price yet for what this gives."] = "GoldCap hat noch keinen Preis für das, was das ergibt.",
  ["The auction house pays more: %s after its cut."] = "Das Auktionshaus zahlt mehr: %s nach seiner Gebühr.",
  ["Disenchanting"] = "Wird entzaubert",
  ["One press, one item. A key works too: %s, GoldCap, %s."] =
    "Ein Druck, ein Gegenstand. Eine Taste geht auch: %s, GoldCap, %s.",
  ["You get about"] = "Du bekommst etwa",
  ["Got so far"] = "Bisher bekommen",
  ["GoldCap learns what these give as you disenchant."] = "GoldCap lernt beim Entzaubern, was diese ergeben.",
  ["In this order"] = "In dieser Reihenfolge",
  ["Mats"] = "Material",
  ["Never disenchant this"] = "Nie entzaubern",
  ["Left out: the auction house pays more"] = "Ausgelassen: Das Auktionshaus zahlt mehr",
  ["Left out: a vendor pays more"] = "Ausgelassen: Ein Händler zahlt mehr",
  ["Mats: about %s"] = "Material: etwa %s",
  ["Vendor %s, mats about %s"] = "Händler %s, Material etwa %s",
  ["Disenchant anyway"] = "Trotzdem entzaubern",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "Material ist, was deine eigenen Entzauberungen solcher Gegenstände ergaben, zu heutigen Preisen. Nie auf der Liste: Gegenstände in einem Ausrüstungsset, Gegenstände, die du noch zurückgeben oder handeln kannst, Gegenstände in einer Gruppe, der du folgst, und Gegenstände, die du behältst. Klick auf eine Zeile entzaubert den Gegenstand als Nächstes. Rechtsklick auf eine Zeile behält den Gegenstand.",
  ["Nothing in your bags to disenchant."] = "Nichts in deinen Taschen zum Entzaubern.",
  ["Worth disenchanting: %d"] = "Entzaubern lohnt sich: %d",
  ["Not learned yet: %d"] = "Noch nicht gelernt: %d",
  ["The auction house pays more: %d"] = "Das Auktionshaus zahlt mehr: %d",
  ["A vendor pays more: %d"] = "Ein Händler zahlt mehr: %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "Angebotsliste",
  ["Disenchant (%d)"] = "Entzaubern (%d)",
  ["Hide this button"] = "Diese Schaltfläche ausblenden",
  ["Click for GoldCap. Drag to move it."] = "Klicken öffnet GoldCap. Ziehen verschiebt die Schaltfläche.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "Die GoldCap-Schaltfläche an der Minikarte ist ausgeblendet. Gib /gc minimap ein, um sie zurückzuholen.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "Gerade lohnt sich kein Entzaubern: Für alles unten zahlt ein Händler mehr.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "Gerade lohnt sich kein Entzaubern: Alles unten bringt beim Verkauf mehr ein.",
  ["This character does not know Disenchant."] = "Dieser Charakter beherrscht Entzaubern nicht.",
  ["item level %d"] = "Gegenstandsstufe %d",
  ["%s, next"] = "%s, als Nächstes",
  ["%s, AH pays more"] = "%s, AH zahlt mehr",
  ["%s, vendor pays more"] = "%s, Händler zahlt mehr",
  ["kept"] = "behalten",
  ["cannot be disenchanted"] = "nicht entzauberbar",
  ["not learned yet"] = "noch nicht gelernt",
  ["no price yet"] = "noch kein Preis",
  ["Kept: 1 item"] = "Behalten: 1 Gegenstand",
  ["Kept: %d items"] = "Behalten: %d Gegenstände",
  ["Show"] = "Anzeigen",
  ["Never disenchanted"] = "Nie entzaubert",
  ["Disenchant it again"] = "Wieder entzaubern",
  ["GoldCap could not disenchant these"] = "GoldCap konnte diese nicht entzaubern",
  ["Try again"] = "Erneut versuchen",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] =
    "Diesen Posten abbrechen und die Gebühr von %s verlieren. Zum Bestätigen erneut klicken",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "die Gebühr, die ein Abbruch kostet, kann mehr sein, als neu Einstellen einbringt. Halten",
  ["deposit"] = "Gebühr",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "Gebühr %s",
  ["deposit outweighs the gain"] = "Gebühr übersteigt den Gewinn",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "Dieser Gegenstand wird nur in ganzem Silber eingestellt. Gib einen Preis ohne Kupfer ein",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "Preise aus deinem Scan vor %s und vom Companion vor %s",
  ["Prices from your scan %s ago"] = "Preise aus deinem Scan vor %s",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "Ein Reagenz, das ein Händler verkauft, bekommt seinen Preis, sobald du diesen Händler öffnest.",
  ["An auction house price needs at least %d listed."] =
    "Ein Auktionshauspreis braucht mindestens %d angebotene Stück.",
  ["Sell for at least %s each to break even."] =
    "Verkaufe für mindestens %s pro Stück, um kostendeckend zu sein.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "Genug eingestellt",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "Kommt immer wieder zurück",
  ["Earns under %s"] = "Bringt unter %s",
  ["Raise: next price is %d%% higher"] = "Erhöhen: nächster Preis %d%% höher",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "Deine %d eingestellten decken etwa %d Std. Verkäufe ab. EINSTELLEN bringt %d weitere ins Auktionshaus.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "Davon ist schon genug eingestellt. Drück nochmal EINSTELLEN, um deine trotzdem einzustellen",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] =
    "Etwa %d verkaufen sich hier in %d Std.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "Hier hat das in den letzten %d Tagen niemand gekauft. 1 wird eingestellt, um den Preis zu testen.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "Hier hat das am letzten Tag niemand gekauft. 1 wird eingestellt, um den Preis zu testen.",
  ["Sells about %s a day here"] = "Verkauft sich hier etwa %s pro Tag",
  ["No sales here in %d days"] = "Hier seit %d Tagen keine Verkäufe",
  ["No sales here in the last day"] = "Hier am letzten Tag keine Verkäufe",
  ["24 h: about %s sell a day here."] = "24 Std.: hier verkaufen sich etwa %s pro Tag.",
  ["24 h: came back unsold %d times at %d h."] = "24 Std.: %d-mal unverkauft zurückgekommen bei %d Std.",
  ["Deposit %s instead of %s, returned when it sells."] = "Gebühr %s statt %s, zurück beim Verkauf.",
  ["Post slow sellers for 24 h"] = "Langsame Ware für 24 Std. einstellen",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "Wählst du keine Laufzeit und legt keine Gruppe eine fest, wird Ware, die sich seltener als einmal pro Angebot verkauft oder zweimal unverkauft zurückkam, für 24 Std. eingestellt.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "Waffen und Rüstungen mit einem Zusatz wie „des Bären“ immer.",
  ["Came back unsold %d times since its last sale."] =
    "Seit dem letzten Verkauf %d-mal unverkauft zurückgekommen.",
  ["Came back unsold once since its last sale."] =
    "Seit dem letzten Verkauf einmal unverkauft zurückgekommen.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "Angriffskraft",
  ["Attack power, crit and dodge"] = "Angriffskraft, kritische Treffer und Ausweichen",
  ["Health while you level"] = "Gesundheit beim Leveln",
  ["Mana and spell crit"] = "Mana und kritische Zaubertreffer",
  ["Health and mana back between fights"] = "Gesundheit und Mana regenerieren zwischen Kämpfen",
  ["Less damage from hits"] = "Weniger Schaden durch Treffer",
  ["From Equip lines"] = "Aus den Zeilen „Anlegen:“",
  ["Spell damage and healing"] = "Zauberschaden und Zauberheilung",
  ["The weapon's damage per second"] = "Der Schaden pro Sekunde der Waffe",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "Waffenhand: etwa 14 Angriffskraft. Schildhand die Hälfte. Schusswaffe, Bogen oder Wurfwaffe zählen nur mit ihren Werten",
  ["Main hand, about 14 attack power"] = "Waffenhand: etwa 14 Angriffskraft",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "Bogen, Schusswaffe oder Armbrust: etwa 14 Angriffskraft. Nahkampfwaffen zählen kaum",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "Der Schaden pro Sekunde des Zauberstabs. Ein Stab oder Dolch zählt nur mit seinen Werten",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "Katzen- und Bärengestalt kämpfen ohne ihn, daher zählt er nicht",
  ["%s · level %d"] = "%s · Stufe %d",
  ["Scan %s ago"] = "Scan vor %s",
  ["Scan again to read each version's own stats."] = "Scanne erneut, um die Werte jeder Version einzeln zu lesen.",
  ["Mount at 40"] = "Reittier mit 40",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] =
    "GoldCaps Wahl: Teil der stärksten Kombination, die du mit deinem Gold bezahlen kannst",
  ["How HERO works"] = "So funktioniert HERO",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "Öffne BUY und kaufe die Liste dort, im Auktionshaus. Unter „Werte wählen“ legst du fest, wonach HERO sucht.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO: Ausrüstungs-Upgrades für deinen Charakter aus dem Auktionshaus",
  ["Open BUY"] = "BUY öffnen",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "Im Auktionshaus passt noch nichts zu dem Gold, das du dabeihast.",
  ["What counts for a %s"] = "%s: worauf es ankommt",
  ["The list changes as you type"] = "Die Liste ändert sich beim Tippen",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "Stärke, Beweglichkeit, Angriffskraft und DPS kommen von deinem Charakter und ändern sich, während er aufsteigt und sich ausrüstet. Ändere eine Zahl, dann bleiben deine bis zum Zurücksetzen.",
  ["Sword, mace, fist"] = "Schwert, Streitkolben, Faustwaffe",
  ["Dagger"] = "Dolch",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "Nach der Waffe in deiner Waffenhand. Meucheln braucht einen Dolch.",
  ["Reset to %s"] = "Zurücksetzen (%s)",
  ["Gold for your mount"] = "Gold für dein Reittier",
  ["Riding at level 40"] = "Reiten ab Stufe 40",
  ["Gold you carry"] = "Gold, das du dabeihast",
  ["Your bags"] = "Deine Taschen",
  ["Each stack at the better of a vendor and the AH"] = "Jeder Stapel zum besseren Preis von Händler und AH",
  ["%d items fetch more on the AH"] = "Gegenstände, die im AH mehr bringen: %d",
  ["%s more than a vendor pays"] = "%s mehr, als der Händler zahlt",
  ["The upgrade on your list leaves %s toward it."] = "Mit dem Upgrade auf deiner Liste bleiben %s für das Reittier.",
  ["The %d upgrades on your list leave %s toward it."] = "Mit den %d Upgrades auf deiner Liste bleiben %s für das Reittier.",
  ["Riding cost"] = "Reitkosten",
  ["%s at the trainer. Type your own after a discount."] = "%s beim Lehrer. Trag nach einem Rabatt deinen eigenen Preis ein.",
  ["Share in chat"] = "Im Chat teilen",
  ["Upgrades"] = "Upgrades",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "Werte wählen",
  ["%d-day median price"] = "%d-Tage-Medianpreis",
  ["%d min ago"] = "vor %d Min.",
  ["%d h ago"] = "vor %d Std.",
  ["%d of %d sold · %d left"] = "%d von %d verkauft · %d übrig",
  ["%d listed · none sold yet"] = "%d eingestellt · noch nichts verkauft",
  ["SOLD SO FAR"] = "BISHER VERKAUFT",
  ["nothing yet"] = "noch nichts",
  ["one sale"] = "ein Verkauf",
  ["%d sales"] = "%d Verkäufe",
  ["SOLD OUT %d"] = "AUSVERKAUFT %d",
  ["all %d sold · money in your mailbox"] = "alle %d verkauft · Gold im Briefkasten",
  ["all %d sold · money arrives in %d min"] = "alle %d verkauft · Gold kommt in %d Min.",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "alle %d für %s verkauft · bezahlt %s · Gold im Briefkasten",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "alle %d für %s verkauft · bezahlt %s · Gold kommt in %d Min.",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "SEIT DEINEM LETZTEN BLICK · 1 VERKAUF",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "SEIT DEINEM LETZTEN BLICK · %d VERKÄUFE",
  ["%s waiting in your mailbox"] = "%s warten in deinem Briefkasten",
  ["%s on its way to your mailbox"] = "%s unterwegs zu deinem Briefkasten",
  ["Waiting in your mailbox"] = "Wartet in deinem Briefkasten",
  ["On its way to your mailbox"] = "Unterwegs zu deinem Briefkasten",
  ["%s profit on %d of %d sales"] = "%s Gewinn bei %d von %d Verkäufen",
  ["+%d more"] = "+%d weitere",
  ["STILL ON THE AH %s after the 5%% cut"] = "NOCH IM AH %s nach 5 %% Gebühr",
  ["Sold-out lots leave once you open the mail"] = "Ausverkaufte Posten verschwinden, sobald du die Post öffnest",
  ["%s listed"] = "%s gelistet",
  ["%s too pricey"] = "%s zu teuer",
  ["%s · CHECKED %s AGO"] = "%s · GEPRÜFT VOR %s",
  ["%s · CHECKED LIVE %s AGO"] = "%s · LIVE GEPRÜFT VOR %s",
  ["AH %s"] = "AH %s",
  ["AH VALUE"] = "AH-WERT",
  ["BUY LESS"] = "WENIGER KAUFEN",
  ["CLICK"] = "KLICK",
  ["CTRL"] = "STRG",
  ["NEEDS %s ON THIS CHARACTER"] = "BRAUCHT %s AUF DIESEM CHARAKTER",
  ["NEEDS GOLD"] = "GOLD FEHLT",
  ["NOT CHECKED YET"] = "NOCH NICHT GEPRÜFT",
  ["Over your limit by"] = "Über deinem Limit um",
  ["RARE FIND"] = "SELTENER FUND",
  ["RETURN"] = "RENDITE",
  ["RMB"] = "RMT",
  ["SAFE"] = "SICHER",
  ["SAFE · LIVE %s AGO"] = "SICHER · LIVE VOR %s",
  ["SELLS PER DAY"] = "VERKÄUFE PRO TAG",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "Das günstigste kostet %s. Ein Deal ist es erst unter %s, %d%% des AH-Werts von %s.",
  ["The cheapest costs %s. It's a deal only under %s."] =
    "Das günstigste kostet %s. Ein Deal ist es erst unter %s.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "Das günstigste kostet %s. Ein Deal ist es erst unter %s; ein Händler zahlt %s.",
  ["VENDOR PAYS"] = "HÄNDLER ZAHLT",
  ["WATCHING"] = "BEOBACHTET",
  ["WON'T BUY"] = "NICHT KAUFEN",
  ["YOU PAY"] = "DU ZAHLST",
  ["YOUR CALL"] = "DEINE ENTSCHEIDUNG",
  ["You make"] = "Du verdienst",
  ["You make about"] = "Du verdienst etwa",
  ["cheapest %s"] = "günstigste %s",
  ["limit %s"] = "Limit %s",
  ["open details"] = "Details öffnen",
  ["resale speed unknown"] = "Wiederverkaufstempo unbekannt",
  ["stop watching"] = "nicht mehr beobachten",
  ["try it on"] = "anprobieren",
  ["unknown"] = "unbekannt",
  ["vendor %s"] = "Händler %s",
  ["watch it"] = "beobachten",
  ["your limit %s"] = "dein Limit %s",
  ["your limit %s · nothing under it"] = "dein Limit %s · nichts darunter",
  ["ALL"] = "ALLE",
  ["ALL %s"] = "ALLE %s",
  ["CHEAPEST LISTINGS"] = "GÜNSTIGSTE ANGEBOTE",
  ["COMMODITY"] = "HANDELSWARE",
  ["COMMODITY · %s LISTED"] = "HANDELSWARE · %s GELISTET",
  ["HIDE ITEM"] = "AUSBLENDEN",
  ["HIDE THIS ITEM"] = "DIESEN GEGENSTAND AUSBLENDEN",
  ["ITEM · %s LISTED"] = "GEGENSTAND · %s GELISTET",
  ["SHOW THIS ITEM AGAIN"] = "WIEDER ANZEIGEN",
  ["STOP WATCHING"] = "NICHT MEHR BEOBACHTEN",
  ["WATCH FOR UNDER %s"] = "UNTER %s BEOBACHTEN",
  ["WATCH THIS ITEM"] = "DIESEN GEGENSTAND BEOBACHTEN",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "Alle markieren",
  ["Untick all"] = "Alle Markierungen aufheben",
  ["Tick the flips to buy"] = "Markiere, was du kaufen willst",
  ["ADD %d TO BUY"] =
    "%d ZU BUY HINZUFÜGEN",
  ["herbs, ore, potions"] = "Kräuter, Erz, Tränke",
  ["gear, pets, recipes"] = "Ausrüstung, Haustiere, Rezepte",
  ["buy there, sell here"] = "dort kaufen, hier verkaufen",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "AUKTIONSHAUS DER SCHWARZMEERRÄUBER · BEUTEBUCHT, GADGETZAN, EWIGE WARTE",
  ["Blackwater flips"] =
    "Schwarzmeerräuber-Flips",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "Schwarzmeerräuber: was das neutrale Auktionshaus in Beutebucht, Gadgetzan und Ewige Warte günstiger verkauft als das Auktionshaus deiner Fraktion. Dort kaufen, daheim einstellen.",
  ["BLACKWATER"] =
    "SCHWARZMEERRÄUBER",
  ["SELLS FOR"] =
    "VERKAUFT FÜR",
  ["now from %s"] =
    "jetzt ab %s",
  ["none listed now"] =
    "gerade keins da",
  ["home buys about %s a day"] =
    "daheim gehen etwa %s am Tag weg",
  ["%d ticked"] =
    "%d markiert",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "nach 5%% Gebühr, zu dem Preis, zu dem jeder Gegenstand daheim wirklich weggeht",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "Preise der Schwarzmeerräuber, Stand %s. /reload lädt die neuesten.",
  ["Your scan of Blackwater, %s ago."] =
    "Dein Scan der Schwarzmeerräuber, vor %s",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "Der Scan der Schwarzmeerräuber wurde unterbrochen und nicht gespeichert. Er braucht etwa 20 Sekunden bei geöffnetem GoldCap-Fenster.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "Dein Scan der Schwarzmeerräuber, vor %s: %d neu, %d weggekauft seit %s.",
  ["Home prices up to %s old"] =
    "Preise daheim bis zu %s alt",
  ["for %d, after the 5%% cut"] =
    "für %d, nach 5%% Gebühr",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "Nur %d: daheim gehen etwa %s am Tag weg, und andere verkaufen dort auch.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "Nur %d: GoldCap belegt höchstens %d Taschenplätze mit einem Gegenstand.",
  ["AT BLACKWATER"] =
    "BEI DEN SCHWARZMEERRÄUBERN",
  ["Pay at most"] =
    "Zahle höchstens",
  ["You spend"] =
    "Du gibst aus",
  ["AT HOME"] =
    "DAHEIM",
  ["Cheapest now"] =
    "Günstigstes Angebot",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "Diese Liste braucht die Preise, zu denen Gegenstände daheim wirklich weggehen. goldcap.gg schickt sie mit dem GoldCap Companion.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "Noch keine Preise der Schwarzmeerräuber. Der Companion holt sie von goldcap.gg: gib nach seinem nächsten Abgleich /reload ein.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "Bei den Schwarzmeerräubern lohnt sich gerade nichts für den Heimweg.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "Das ist das Auktionshaus der Schwarzmeerräuber, das neutrale. GoldCap liest es für die Liste SCHWARZMEERRÄUBER und hält es von den Preisen deiner Fraktion getrennt.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "Diese Preise sind %s alt. Der Companion holt neue von goldcap.gg.",
  ["to buy it all: %s"] =
    "alles kaufen: %s",
  ["They go to BUY as the list %s"] =
    "Sie kommen als Liste %s in BUY",
  ["YOU MAKE"] =
    "DU VERDIENST",
  ["YOU SPEND"] =
    "DU GIBST AUS",
  ["Sells from %d%% of listings"] =
    "Verkauft sich bei %d%% der Angebote",
  ["%d%% of listings sell"] =
    "%d%% der Angebote verkauft",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS lässt Gegenstände unter dieser Qualität weg, wenn sie nur günstig sind. Unter dem Händlerpreis, dein Preis, eine Gruppe, der du folgst, oder ein Pin erscheinen weiterhin.",
  ["Poor"] = "Schlecht",
  ["Common"] = "Verbreitet",
  ["Uncommon"] = "Selten",
  ["Rare"] = "Rar",
  ["Epic"] = "Episch",
  ["You already hold %d"] = "Du hast schon %d",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "%s Deals",
  ["%s items"] = "%s Gegenstände",
  ["Your prices: %s"] = "Deine Preise: %s",
  ["batch %s of %s"] = "Paket %s von %s",
  ["next round in %s s"] = "nächste Runde in %s s",
  ["Without a proven price too"] =
    "Auch ohne belegten Preis",
  ["Estimated from other markets"] =
    "Geschätzt aus anderen Märkten",
  ["No estimate"] =
    "Keine Schätzung",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "Etwa %s aus %d Verkäufen: %d hier, %d %s, %d auf anderen Servern",
  ["About %s from %d sales: %d here, %d %s"] =
    "Etwa %s aus %d Verkäufen: %d hier, %d %s",
  ["About %s from %d sales on other servers"] =
    "Etwa %s aus %d Verkäufen auf anderen Servern",
  ["About %s from %s's sales"] =
    "Etwa %s aus den Verkäufen der %s",
  ["about +%s"] =
    "etwa +%s",
  ["%d here at %s"] =
    "%d hier zu %s",
  ["%d listed here, none sold this week"] =
    "%d hier angeboten, diese Woche keins verkauft",
  ["Not seen on your auction house"] =
    "In deinem Auktionshaus nicht gesehen",
  ["At today's cheapest lot %s: %s"] =
    "Zum günstigsten Angebot heute %s: %s",
  ["Sold %d times: %s"] =
    "%d Mal verkauft: %s",
  ["Sells for %s in %s"] =
    "Verkauft sich für %s in %s",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "Wenn es sich nicht verkauft: Entzaubern etwa %s, Händler %s",
  ["If it does not sell: vendor %s"] =
    "Wenn es sich nicht verkauft: Händler %s",
  ["Alliance"] =
    "Allianz",
  ["Horde"] =
    "Horde",
  ["Your version (%d) sold %d times this week, about %s"] =
    "Deine Version (%d) wurde diese Woche %d Mal verkauft, für etwa %s",
  ["Your version sold %d times this week, about %s"] =
    "Deine Version wurde diese Woche %d Mal verkauft, für etwa %s",
  ["Your version (%d) did not sell this week"] =
    "Deine Version (%d) wurde diese Woche nicht verkauft",
  ["Your version did not sell this week"] =
    "Deine Version wurde diese Woche nicht verkauft",
  ["The game did not say which version you make"] =
    "Das Spiel hat nicht gesagt, welche Version du herstellst",
  ["No sales this week"] =
    "Diese Woche keine Verkäufe",
  ["Sale prices by version come with the Companion"] =
    "Verkaufspreise nach Version kommen mit dem Companion",
  ["Quality %d (%d) sells for %s"] =
    "Qualität %d (%d) verkauft sich für %s",
  ["Quality %d sells for %s"] =
    "Qualität %d verkauft sich für %s",
  ["Sold %d times this week, item level %d"] =
    "Diese Woche %d Mal verkauft, Gegenstandsstufe %d",
  ["Sold %d times this week"] =
    "Diese Woche %d Mal verkauft",
  ["Sold for"] =
    "Verkauft für",
  ["%d sales this week, item level %d"] =
    "%d Verkäufe diese Woche, Gegenstandsstufe %d",
  ["Sold %d times this week, about %s"] =
    "Diese Woche %d Mal verkauft, für etwa %s",
  ["This version (%d) did not sell this week"] =
    "Diese Version (%d) wurde diese Woche nicht verkauft",
  ["Listed across the region, every version"] =
    "In der Region angeboten, alle Versionen",
  ["Version %s"] =
    "Version %s",
  ["Auction house deals, selling and your gold in one window."] =
    "Deals im Auktionshaus, Verkaufen und dein Gold in einem Fenster.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "Die Einstellungen sind in GoldCaps eigenem Fenster, und die Knöpfe unten öffnen es. /gc sniper öffnet und schließt es auch.",
  ["Open GoldCap"] =
    "GoldCap öffnen",
  ["Not bound"] =
    "Nicht belegt",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "Ändern kannst du sie in der Tastaturbelegung des Spiels, im Abschnitt GoldCap.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "unter dem üblichen Preis, SELL stellt ihn für %s ein. Kaufen klicken zum Kaufen",
  ["buy at %s or less, usual price %s"] = "kaufen bis %s, üblicher Preis %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "Kaufe für %s oder weniger: Die Strategie „Blaue und lila Ausrüstung“ von goldcap.gg kauft dieses Teil unter seinem üblichen Preis von %s, eins nach dem anderen, und SELL stellt es für 24 Stunden ein. Dieser Kauf bringt etwa %s nach 5%% Provision und Gebühr.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "in SELL für %s eingestellt, 24 Stunden, abzgl. 5%% Provision und Gebühr",
  ["held %d of %d days"] = "%d von %d Tagen gehalten",
  ["held %d days: sell it at market"] = "%d Tage gehalten: zum Marktpreis verkaufen",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "NEU",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "Klick: die neuesten Zeilen zuerst, danach, wann jede auf die Liste kam. Noch ein Klick: die gewohnte Reihenfolge.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "NEU markiert eine Zeile, die nach den ersten Zeilen dieses Besuchs im Auktionshaus auf die Liste kam, bis sie eine Minute lang auf deinem Bildschirm war.",
  ["Nothing on the auction house fits %d%% of your gold yet."] =
    "Im Auktionshaus passt noch nichts zu %d%% deines Goldes.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Forever Leveling BiS legt die Wertgewichte für deine Spezialisierung, %s, und deine Stufe fest. Spezialisierung und Gewichte änderst du dort: /bis",
  ["%s Forever Leveling BiS score"] = "%s Wertung in Forever Leveling BiS",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS hat diesmal keine Wertung für deine Ausrüstung geliefert, daher gelten die Gewichte von GoldCap, bis es das tut.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "Trotzdem kaufen",
  ["%d past your limit, the dearest at %s."] = "%d über deinem Limit, die teuerste zu %s.",
  ["Past your limit. Click %s to buy."] = "Über deinem Limit. Klicke %s zum Kaufen.",
  ["Set the amount to every unit up to %s: %s."] = "Menge auf alle Einheiten bis %s setzen: %s.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "Nach diesem Kauf ist das nächste Angebot bei %s. Einen Kupfer darunter eingestellt, bringen die %d %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "VERKAUF",
  ["under 1 a day"] = "unter 1 pro Tag",
  ["~%s a day"] = "~%s pro Tag",
  ["%d%% of lots sell"] = "%d%% verkauft",
  ["%s up"] = "%s im Angebot",
  ["THE PRICE"] = "DER PREIS",
  ["HOW IT SELLS"] = "WIE ES SICH VERKAUFT",
  ["LAST 7 DAYS"] = "LETZTE 7 TAGE",
  ["your price: above every day"] = "Dein Preis: über allen Tagen",
  ["your price: below every day"] = "Dein Preis: unter allen Tagen",
  ["your price: at or below every day"] = "Dein Preis: an keinem Tag darüber",
  ["your price: above %d of %d days"] = "Dein Preis: über %d von %d Tagen",
  ["Green: that day it sold for your price or more."] = "Grün: An diesem Tag wurde es zu deinem Preis oder teurer verkauft.",
  ["off the scale"] = "außerhalb der Skala",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "Weit über allen anderen Tagen: wahrscheinlich abgelaufene Angebote, keine Verkäufe. Nicht in der Linie.",
  ["steady"] = "stabil",
  ["up %d%%"] = "%d%% gestiegen",
  ["down %d%%"] = "%d%% gefallen",
  ["sold for %s"] = "verkauft für %s",
  ["no sales"] = "keine Verkäufe",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "Grün: Der Preis dieses Tages deckt dieses Angebot und die 5% des Auktionshauses.",
  ["This version sells for"] = "Diese Version verkauft sich für",
  ["Sells for"] = "Verkauft sich für",
  ["each"] = "pro Stück",
  ["half of its %s sales this week went higher"] = "die Hälfte der %s Verkäufe dieser Woche lag höher",
  ["its one sale this week"] = "der einzige Verkauf dieser Woche",
  ["%s (any)"] = "%s (alle)",
  ["every version, middle of the week"] = "alle Versionen, Mitte der Woche",
  ["A vendor pays"] = "Ein Händler zahlt",
  ["if it does not sell"] = "falls es sich nicht verkauft",
  ["Sold this week"] = "Diese Woche verkauft",
  ["Sold in %d days"] = "In %d Tagen verkauft",
  ["Listings that sell"] = "Angebote, die sich verkaufen",
  ["Listed now"] = "Jetzt im Angebot",
  ["this is the only one"] = "nur dieses",
  ["this one is the cheapest"] = "dieses ist das günstigste",
  ["%s listed across all versions"] = "%s in allen Versionen",
  ["requires %d"] = "benötigt Stufe %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "Gold pro Stunde zählt das Geld und die Gegenstände zum Händlerpreis.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "Gold pro Stunde zählt das Geld und die Gegenstände zum AH-Preis nach Gebühr.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "Gold pro Stunde zählt das Geld und jeden Gegenstand zum besseren Preis von Händler und AH.",
  ["Farming now: %s, %s an hour."] =
    "Farmen läuft: %s, %s pro Stunde.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "Farmen läuft: %s. Gold pro Stunde nach 5 Minuten Farmen.",
  ["Last farm: %s, %s an hour."] =
    "Letztes Farmen: %s, %s pro Stunde.",
  ["Last farm: %s, too short for gold an hour."] =
    "Letztes Farmen: %s, zu kurz für Gold pro Stunde.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "Geld %s. Gegenstände: %s beim Händler, %s im AH nach Gebühr.",
  ["%d items have no AH price yet: scan the auction house."] =
    "%d Gegenstände haben noch keinen AH-Preis: Scanne das Auktionshaus.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "Beste Beute: %s.",
  ["Where: %s."] =
    "Wo: %s.",
  ["Type /gc farm reset to start a new session."] =
    "Gib /gc farm reset ein, um eine neue Sitzung zu beginnen.",
  ["The next loot starts a new farm session."] =
    "Die nächste Beute beginnt eine neue Farm-Sitzung.",
  ["No farm session yet: your next loot starts one."] =
    "Noch keine Farm-Sitzung: Deine nächste Beute beginnt eine.",
  ["LOOT"] =
    "BEUTE",
  ["On the AH after its cut"] =
    "Im AH nach Gebühr",
  ["FARMING NOW"] =
    "FARMEN LÄUFT",
  ["LAST FARM"] =
    "LETZTES FARMEN",
  ["%s an hour"] =
    "%s pro Stunde",
  ["%s in %s"] =
    "%s in %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "%s bisher: Gold pro Stunde nach 5 Minuten",
  ["Time farmed"] =
    "Gefarmte Zeit",
  ["Coin"] =
    "Geld",
  ["Items at a vendor"] =
    "Gegenstände beim Händler",
  ["Items on the AH after its cut"] =
    "Gegenstände im AH nach Gebühr",
  ["Gold an hour"] =
    "Gold pro Stunde",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "So viel muss ein Stück beim Händler oder im AH nach Gebühr bringen, damit eine Karte erscheint. Gib es ein wie 50s oder 1g.",
  ["AH"] =
    "AH",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "Jeden Gegenstand zum besseren Preis von Händler und AH nach Gebühr, zum Händlerpreis oder zum AH-Preis nach Gebühr. Geld zählt immer.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "dein Farmen: der FARM-Tab, mini für das Fenster über dem Spiel, reset für eine neue Sitzung",
  ["Farm window"] =
    "Farm-Fenster",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "Ein kleines Fenster über dem Spiel mit Gold pro Stunde, während du farmst. Zieh es, wohin du willst; + darauf zeigt mehr. /gc farm mini schaltet es auch ein und aus.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "Farm-Fenster ausgeblendet. /gc farm mini oder die Schaltfläche an der Minikarte holt es zurück.",
  ["%s earned"] =
    "%s verdient",
  ["Paused"] =
    "Pausiert",
  ["Bags"] =
    "Taschen",
  ["%d free"] =
    "%d frei",
  ["Bags full"] =
    "Taschen voll",
  ["Open FARM"] =
    "FARM öffnen",
  ["Show more"] =
    "Mehr zeigen",
  ["Show less"] =
    "Weniger zeigen",
  ["Hide"] =
    "Ausblenden",
  ["About your usual %s"] =
    "Etwa wie üblich (%s)",
  ["%d%% over your usual %s"] =
    "%d%% mehr als üblich (%s)",
  ["%d%% under your usual %s"] =
    "%d%% weniger als üblich (%s)",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "Von TSM übernehmen",
  ["TSM profile: %s"] =
    "TSM-Profil: %s",
  ["Change profile"] =
    "Anderes Profil",
  ["Groups"] =
    "Gruppen",
  ["Items"] =
    "Gegenstände",
  ["Operations"] =
    "Operationen",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "Jede Gruppe wird eine BUY-Liste. Jeder Gegenstand kommt mit seiner Nachfüllmenge aus Einkaufen und mit seinem maximalen Preis aus Einkaufen oder Sniper als dem Höchsten, was GoldCap für einen zahlt.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "Listen vom letzten Übernehmen: %d. Sie werden aktualisiert, nicht neu angelegt.",
  ["Can't be moved: %d"] =
    "Nicht übernehmbar: %d",
  ["Battle pets: %d"] =
    "Kampfhaustiere: %d",
  ["Items GoldCap cannot read: %d"] =
    "Gegenstände, die GoldCap nicht lesen kann: %d",
  ["Crafting operations: %d"] =
    "Herstellen-Operationen: %d",
  ["Mailing operations: %d"] =
    "Versand-Operationen: %d",
  ["Vendoring operations: %d"] =
    "Händlerverkauf-Operationen: %d",
  ["Warehousing operations: %d"] =
    "Lagerverwaltung-Operationen: %d",
  ["Other TSM operations: %d"] =
    "Andere TSM-Operationen: %d",
  ["Auctioning operations after the first in a group: %d"] =
    "Auktionserstellung-Operationen nach der ersten einer Gruppe: %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "Mindestpreise der Auktionserstellung, die Formeln sind: %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap hebt außerdem eine Kopie deiner Gruppen und ihrer Einstellungen für die Auktionserstellung für goldcap.gg auf. Sie wird beim nächsten /reload gespeichert.",
  ["Make BUY lists"] =
    "BUY-Listen anlegen",
  ["Asking TSM for prices: %d of %d"] =
    "Frage TSM nach Preisen: %d von %d",
  ["BUY lists made: %d"] =
    "BUY-Listen angelegt: %d",
  ["BUY lists updated: %d"] =
    "BUY-Listen aktualisiert: %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "Gegenstände ohne TSM-Preis: %d. Für sie nimmt BUY seinen eigenen Preisdeckel.",
  ["TSM is not loaded."] =
    "TSM ist nicht geladen.",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM ist noch nicht fertig geladen. Versuche es gleich noch einmal.",
  ["This TSM profile has no groups with items."] =
    "Dieses TSM-Profil hat keine Gruppen mit Gegenständen.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "Heilung durch deine Zauber",
  ["Ranged attack power from Equip lines"] = "Distanzangriffskraft aus den Zeilen „Anlegen:“",
  ["Attack power in cat and bear forms"] = "Angriffskraft in Katzen- und Bärengestalt",
  ["Chance to crit with melee and ranged attacks"] =
    "Chance auf kritische Treffer mit Nah- und Fernkampfangriffen",
  ["Chance to hit with melee and ranged attacks"] = "Trefferchance mit Nah- und Fernkampfangriffen",
  ["Chance to crit with spells"] = "Chance auf kritische Zaubertreffer",
  ["Chance to hit with spells"] = "Trefferchance mit Zaubern",
  ["Mana every 5 seconds, even while casting"] = "Mana alle 5 Sekunden, auch beim Zaubern",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] =
    "Weniger erlittene Treffer und kritische Treffer, mehr Ausweichen, Parieren und Blocken",
  ["Chance to dodge an attack"] = "Chance, einem Angriff auszuweichen",
  ["Chance to parry an attack"] = "Chance, einen Angriff zu parieren",
  ["Chance to block with a shield"] = "Chance, mit einem Schild zu blocken",
  ["Damage a shield block stops"] = "Schaden, den ein Schildblock abfängt",
  ["Damage of spells of this school only"] = "Nur Schaden von Zaubern dieser Schule",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "Nahkampf",
  ["ranged"] = "Fernkampf",
  ["caster"] = "Zauberwirker",
  ["healer"] = "Heiler",
  ["tank"] = "Tank",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Diese Werte kommen von deinem Charakter und seiner Spezialisierung, %s, als %s. Sie ändern sich, wenn er aufsteigt, neue Ausrüstung anlegt oder Talentpunkte verteilt. Änderst du eine Zahl, bleibt deine bis zum Zurücksetzen.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Diese Werte kommen von deinem Charakter, als %s. Sie ändern sich, wenn er aufsteigt, neue Ausrüstung anlegt oder Talentpunkte verteilt. Änderst du eine Zahl, bleibt deine bis zum Zurücksetzen.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] =
    "Ausrüstung wird für %s gewertet, als %s, nach deiner Wahl.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "Ausrüstung wird für %s gewertet, als %s: noch keine Talentpunkte verteilt.",
  ["Weighing gear for %s, as %s, from your talents."] =
    "Ausrüstung wird für %s gewertet, als %s, nach deinen Talenten.",
  ["Unknown spec %s. Use one of: %s"] = "Unbekannte Spezialisierung %s. Nutze eine davon: %s",
  ["Unknown role %s. Use one of: %s"] = "Unbekannte Rolle %s. Nutze eine davon: %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "Noch keine gespeicherten Gewichte. Speichere diese mit /gc weights save <Name>",
  ["Saved weights: %s"] = "Gespeicherte Gewichte: %s",
  ["Saved these weights as %s."] = "Diese Gewichte sind als %s gespeichert.",
  ["No saved weights named %s."] = "Keine gespeicherten Gewichte mit dem Namen %s.",
  ["Using your weights %s."] = "Deine Gewichte %s sind jetzt aktiv.",
  ["%d of %d slots"] = "%d von %d Plätzen",
  ["%d upgrades for %s"] = "%d Verbesserungen für %s",
  ["%s left of the budget"] = "%s vom Budget übrig",
  ["%s over the budget"] = "%s über dem Budget",
  ["%s points"] = "%s Punkte",
  ["Add %d to BUY list"] = "%d auf die BUY-Liste",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "Auf die BUY-Liste setzt die stärkste Mischung, die dein Budget bezahlt, auf die Liste. Der Prozentwert oben legt fest, wie viel deines Goldes sie ausgeben darf.",
  ["Already yours: equip it, it costs nothing."] = "Gehört dir schon: leg es an, es kostet nichts.",
  ["Best set for your gold"] = "Bestes Set für dein Gold",
  ["Your set"] = "Dein Set",
  ["Better ones need level %d: %d levels to go."] = "Bessere brauchen Stufe %d: noch %d Stufen.",
  ["Better ones need level %d: one level to go."] = "Bessere brauchen Stufe %d: noch eine Stufe.",
  ["Costs more than your budget."] = "Kostet mehr als dein Budget.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "Jeder Platz füllt sich, sobald seine Gruppe gewogen ist, ein paar Millisekunden pro Frame. Spiel weiter: nichts friert ein, und HERO zu schließen hält es an.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "Jede Verbesserung hier kostet mehr als dein Budget: die günstigste kostet %s.",
  ["Fits your budget, but the set spends it on stronger buys."] = "Passt ins Budget, aber das Set gibt es für stärkere Käufe aus.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap wertet keine Effekte von Schmuckstücken, Hemden und Wappenröcken.",
  ["In the best set for your gold."] = "Im besten Set für dein Gold.",
  ["In your bags:"] = "In deinen Taschen:",
  ["On your BUY list"] = "Auf deiner BUY-Liste",
  ["On your BUY list, not a pick now"] = "Auf deiner BUY-Liste, jetzt keine Wahl mehr",
  ["One upgrade for %s"] = "Eine Verbesserung für %s",
  ["Over budget"] = "Über Budget",
  ["Points"] = "Punkte",
  ["Score"] = "Wertung",
  ["Slot"] = "Platz",
  ["Still weighing this slot."] = "Dieser Platz wird noch gewogen.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "Die Leiste zeigt, was du in jedem Platz trägst. Eine Zahl unter einem Platz: Das Auktionshaus hat dafür etwas Besseres. Fahre über einen Platz, um zu sehen, warum er keins hat.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "Hake eine Zeile an, um sie auf deine Upgrades-Liste zu setzen, nimm den Haken weg, um sie zu entfernen. Der Stern ist GoldCaps Wahl.",
  ["Weighing the auction house"] = "Das Auktionshaus wird gewogen",
  ["You wear a two-hander, so the off hand stays empty."] = "Du trägst eine Zweihandwaffe, die Nebenhand bleibt also leer.",
  ["You wear → best buy"] = "Du trägst → bester Kauf",
  ["Your DPS %s → %s (+%d%%)"] = "Deine DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "Die Wahl für die Haupthand ist eine Zweihandwaffe.",
  ["lvl %d"] = "St. %d",
  ["up to %s of %s"] = "bis %s von %s",
  ["Equip"] = "Anlegen",
  ["You cannot change gear in combat."] = "Im Kampf kannst du keine Ausrüstung wechseln.",
  ["%d points"] = "%d Punkte",
  ["1 point"] = "1 Punkt",
  ["HERO looks for"] = "HERO sucht nach",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "Du trägst",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "Ersetzt %s",
  ["Empty slot"] = "Leerer Platz",
  ["Best set"] = "Bestes Set",
  ["Click the row for other choices"] = "Klick auf die Zeile: andere Auswahl",
  ["Shift: full tooltips"] = "Umschalt: volle Tooltips",
  ["%d more"] = "%d weitere",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "Deine ganze Ausrüstung",
  ["Each stat now and with the set on"] = "Jeder Wert jetzt und mit dem Set",
  ["What the gear itself gives, without talents and buffs."] = "Was die Ausrüstung selbst bringt, ohne Talente und Buffs.",
  ["%d more stats"] = "%d weitere Werte",
  ["1 more stat"] = "1 weiterer Wert",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "Fertig",
  ["Your pick"] = "Deine Wahl",
  ["Level %d"] = "Stufe %d",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "Ein Teil pro Platz kommt auf deine BUY-Liste. Klick das gefüllte, um %s herunterzunehmen.",
  ["All of them on your BUY list"] = "Alle auf deiner BUY-Liste",
  ["One of them on your BUY list for %s"] = "Davon eine auf deiner BUY-Liste für %s",
  ["%d of them on your BUY list for %s"] = "Davon %d auf deiner BUY-Liste für %s",
  ["Your choice for this slot."] = "Deine Wahl für diesen Platz.",
  ["For later: the set buys only what you can wear at your level."] = "Für später: Das Set kauft nur, was du auf deiner Stufe tragen kannst.",
  ["Another choice for this slot."] = "Eine andere Wahl für diesen Platz.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "Gerade eben",
  ["%s ago"] =
    "vor %s",
  ["shows after %d min"] =
    "ab %d Min.",
  ["in %d min"] =
    "in %d Min.",
  ["under %d min"] =
    "unter %d Min.",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "Eine Beutekarte erscheint für einen Gegenstand ab %s Wert oder ab seltener Qualität.",
  ["Loot cards are off."] =
    "Beutekarten sind aus.",
  ["farming for %s"] =
    "farmst seit %s",
  ["NOW"] =
    "JETZT",
  ["New session"] =
    "Neue Sitzung",
  ["looted"] =
    "gelootet",
  ["if you sell it all there"] =
    "wenn du alles dort verkaufst",
  ["Items on the AH"] =
    "Gegenstände im AH",
  ["after the AH's %d%% cut"] =
    "nach %d%% AH-Gebühr",
  ["Best loot"] =
    "Beste Beute",
  ["Where"] =
    "Wo",
  ["No items with a price yet."] =
    "Noch keine Gegenstände mit Preis.",
  ["Sells better on the AH"] =
    "Verkauft sich besser im AH",
  ["Sells better at a vendor"] =
    "Verkauft sich besser beim Händler",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "Gold pro Stunde, beste Beute und wo du farmst erscheinen hier, während du farmst.",
  ["When"] =
    "Wann",
  ["Time"] =
    "Zeit",
  ["Earned"] =
    "Verdient",
  ["Last sessions"] =
    "Letzte Sitzungen",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "Eine Sitzung endet nach zehn Minuten ohne Beute, beim Ausloggen oder mit Neue Sitzung. Die letzten zehn bleiben gespeichert.",
  ["No finished sessions yet."] =
    "Noch keine beendeten Sitzungen.",
  ["Nothing farmed yet"] =
    "Noch nichts gefarmt",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "Loote irgendetwas, und eine Sitzung beginnt von selbst. Hier siehst du Gold pro Stunde, deine beste Beute, wo du gefarmt hast und deine letzten zehn Sitzungen.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "Schon weg: jemand hat es zuerst gekauft, oder das Auktionshaus hat es nicht mehr",
  ["Weapons"] =
    "Waffen",
  ["Cloth"] =
    "Stoff",
  ["Leather"] =
    "Leder",
  ["Mail"] =
    "Kette",
  ["Plate and other armor"] =
    "Platte und andere Rüstung",
  ["Recipes"] =
    "Rezepte",
  ["Pets"] =
    "Haustiere",
  ["Other items"] =
    "Andere Gegenstände",
  ["All items"] =
    "Alle Gegenstände",
  ["%d kinds"] =
    "%d Arten",
  ["Show on ITEMS"] =
    "Auf ITEMS zeigen",
  ["Show everything"] =
    "Alles zeigen",
  ["Min profit per item"] =
    "Mindestgewinn pro Gegenstand",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "Hier wählst du auch, wie viel ein Gegenstand mindestens bringen muss. Jetzt: %s.",
  ["Show deals from %s"] =
    "Deals ab %s zeigen",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "Setzt den Mindestgewinn dieser Tafel auf %s. Du kannst ihn jederzeit in den Einstellungen ändern.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "Wähle, was die ITEMS-Tafel zeigt. Zwischen den Scans liest der Sniper nur die angehakten Waffen und Rüstungen, so tauchen ihre Deals früher auf. Rezepte, Haustiere und andere Gegenstände kommen weiter aus dem vollen Scan alle 15 Minuten: Abhaken blendet sie nur aus. Angepinnte Gegenstände werden immer gezeigt.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "Zeige und kaufe einen Deal nur, wenn er mindestens so weit unter dem Markt liegt. Unter dem Händlerpreis, dein Preis, eine verfolgte Gruppe und angepinnte Gegenstände werden weiter gezeigt. 0 heißt: jeder Rabatt.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "Gib für einen Kauf nie mehr als so viel Gold aus. Die DEALS-Taste kauft nie darüber hinaus. 0 heißt: kein Limit.",
  ["%d sold"] = "%d verkauft",
  ["%d unsold"] = "%d unverkauft",
  ["%d up now"] = "%d jetzt eingestellt",
  ["Listed once: %s."] = "Einmal eingestellt: %s.",
  ["Listed %d times: %s."] = "%d-mal eingestellt: %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "Hohes Risiko: Ein Kauf darf bis zu %d%% deines Goldes kosten. Verkauft er sich nicht, steckt dieses Gold fest.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "Deine Werte: %s",
  ["Your DPS %s → %s (-%d%%)"] = "Deine DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "Was meine Spezialisierung braucht",
  ["Stats I pick"] = "Werte, die ich wähle",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO gibt dein Gold für möglichst viel von den Werten aus, die du wählst. Sonst zählt nichts.",
  ["More stats"] = "Mehr Werte",
  ["Fewer stats"] = "Weniger Werte",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "Wähle mindestens einen. Bis dahin sucht HERO nach dem, was deine Spezialisierung braucht.",
  ["Your weapon gives way only to one that hits about as hard."] =
    "Deine Waffe weicht nur einer, die etwa gleich hart trifft.",
  ["What matters more"] = "Was wichtiger ist",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "Bei ×1 zählen alle gewählten Werte gleich. Bei ×2 zählt ein Wert für HERO doppelt.",
  ["The list changes as you click"] = "Die Liste ändert sich beim Klicken",
  ["Not an upgrade: none of the stats you picked"] = "Kein Upgrade: keiner der Werte, die du gewählt hast",
  ["Your DPS"] = "Deine DPS",
  ["HERO now looks for: %s"] = "HERO sucht jetzt nach: %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] =
    "Nenne die gewünschten Werte, zum Beispiel /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "Preis gesenkt",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "Kam %d-mal in Folge zurück. Spieler zahlten diese Woche etwa %s dafür, deshalb ist der Preis bei EINSTELLEN %s statt %s.",
  ["Type your own price to change it."] = "Gib deinen eigenen Preis ein, um das zu ändern.",
  ["Lower the price of gear that keeps coming back"] =
    "Preis von Ausrüstung senken, die immer wieder zurückkommt",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "Wenn Ausrüstung mit einem Zusatz wie „des Bären“ immer wieder unverkauft zurückkommt und weit mehr kosten soll, als Spieler diese Woche dafür gezahlt haben, stellt EINSTELLEN sie günstiger ein, nie unter dem, was sie dich gekostet hat. Benötigt GoldCap Companion.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "BEZAHLT",
  ["TIME LEFT"] = "RESTZEIT",
  ["CHEAPEST"] = "GÜNSTIGSTER",
  ["HELD BACK %d"] = "ZURÜCKGEHALTEN %d",
  ["POST passes these by. Click one to post it yourself."] = "EINSTELLEN überspringt diese. Zum Einstellen selbst anklicken.",
  ["How often it sells"] = "Wie oft es sich verkauft",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "Wie viele der zuletzt beendeten Angebote dieses Gegenstands verkauft wurden, von goldcap.gg. Ein Strich heißt: Zu wenige sind beendet, um das zu sagen.",
  ["Time left"] = "Restzeit",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "Wie lange es dauert, bis der erste deiner Posten dieses Gegenstands ausläuft. Ein unverkaufter Posten kommt per Post zurück, und seine Einlage ist verloren.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "DU ERHÄLTST abzüglich dessen, was du für diese Ware bezahlt hast. Nur sichtbar, solange GoldCap weiß, was du für alles bezahlt hast.",
  ["%d min"] = "%d Min.",
  ["YOU GET"] = "DU ERHÄLTST",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] =
    "Bei 0 erscheint jeder Deal, egal wie klein der Rabatt ist.",
  ["A whole stack earns at least"] = "Gewinn pro Stapel ab",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "Sobald KAUFEN ein Blitzzeichen trägt. Wenn aus, öffnet es erst ein Fenster zum Bestätigen.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "Bei 0 zählt jedes Unterbieten. Angebote weit unter ihrem Wert kommen immer in die Liste.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "Beim Händler: die Gegenstände, für die ein Händler so viel zahlt wie das Auktionshaus.",
  ["Auction"] = "Auktion",
  ["BUY buys in one click"] = "KAUFEN kauft mit einem Klick",
  ["Beside the game's own windows"] = "Neben den Fenstern des Spiels",
  ["Best"] = "Bester",
  ["Best takes the vendor or the auction house, whichever pays more."] =
    "Bester nimmt Händler oder Auktionshaus, je nachdem, wer mehr zahlt.",
  ["By the stats that matter for you on the HERO tab."] = "Nach den Werten, die im HERO-Tab für dich zählen.",
  ["Cancel when undercut by more than"] = "Abbrechen bei Unterbietung um mehr als",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "Günstigere Angebote als dein Preis, in Stunden normaler Verkäufe. Darüber wird der Deal abgelehnt.",
  ["Count what you loot at"] = "Beute bewerten nach",
  ["Deals"] = "Deals",
  ["Drag it anywhere on the screen."] = "Zieh es an jede Stelle des Bildschirms.",
  ["Each item takes"] = "Jeder Gegenstand braucht",
  ["Each material with its price and its chance."] = "Jedes Material mit Preis und Chance.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "Jede Raddrehung über dem Kauffenster drückt dessen Hauptknopf: Prüfen, Kaufen oder Bestätigen.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "Für Waren, die im Stapel verkauft werden. GoldCap kauft weniger, wenn sie sich langsam verkaufen.",
  ["For items that have no time of their own."] = "Für Gegenstände ohne eigene Laufzeit.",
  ["For one item. Rare and better items always show."] =
    "Für ein Stück. Gegenstände ab Qualität Rar erscheinen immer.",
  ["From 90 to 130."] = "Von 90 bis 130.",
  ["From this price"] = "Ab diesem Preis",
  ["Gold"] = "Gold",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap wählt einen Preis, der sich verkauft. Angleichen nimmt den günstigsten, Unterbieten geht knapp darunter.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "Hilft „Wo farmen“ auf goldcap.gg. Der Name deines Charakters wird nie gesendet.",
  ["Herbs, ore, cloth, potions and other goods."] = "Kräuter, Erz, Stoff, Tränke und andere Waren.",
  ["Highest price to pay"] = "Höchstpreis",
  ["Hours a wall may take to sell"] = "Stunden, bis eine Mauer verkauft ist",
  ["How GoldCap looks"] = "So sieht GoldCap aus",
  ["How long"] = "Laufzeit",
  ["How many items in your bags fetch more on the auction house."] =
    "Wie viele Gegenstände in deinen Taschen im Auktionshaus mehr bringen.",
  ["In 24 hours. The price to sell at is then lowered."] =
    "In 24 Stunden. Der Verkaufspreis wird dann gesenkt.",
  ["In a narrow window it is always two lines."] = "In einem schmalen Fenster sind es immer zwei Zeilen.",
  ["In gold, after the auction house takes its cut."] = "In Gold, nach der Gebühr des Auktionshauses.",
  ["In one buy, take at most"] = "Pro Kauf höchstens",
  ["In the last 24 hours. A falling price may keep falling."] =
    "In den letzten 24 Stunden. Ein fallender Preis kann weiter fallen.",
  ["It earns at least"] = "Gewinn ab",
  ["It is cheaper than usual by"] = "Rabatt zum üblichen Preis ab",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "Sie erscheint mit dem Preis und spielt deinen Deal-Ton. Klick sie an, um sie zu schließen.",
  ["It then follows the game's master volume."] = "Er folgt dann der Gesamtlautstärke des Spiels.",
  ["Items you chose to keep"] = "Gegenstände, die du behältst",
  ["Its profit is at least"] = "Rendite ab",
  ["Its quality is at least"] = "Qualität ab",
  ["Leave it empty for no limit."] = "Leer bedeutet: kein Limit.",
  ["Loot and farm"] = "Beute & Farm",
  ["Match"] = "Angleichen",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "Nie unter dem, was du dafür bezahlt hast. Benötigt GoldCap Companion.",
  ["Nine to choose from. Changes after a reload."] = "Neun zur Auswahl. Wirkt nach dem Neuladen.",
  ["Of the gold on you."] = "Vom Gold, das du dabeihast.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "Vom üblichen Preis. Bei 130 % kann eine Zeile bis zu 30 % mehr kosten, der Rest wartet.",
  ["Of what you pay for it."] = "Von dem, was du dafür zahlst.",
  ["On average, at today's prices."] = "Im Schnitt, zu heutigen Preisen.",
  ["On the BUY tab"] = "Im BUY-Tab",
  ["On the DEALS list"] = "In der DEALS-Liste",
  ["One item earns at least"] = "Gewinn pro Stück ab",
  ["One line"] = "Eine Zeile",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "Eine Zeile zeigt doppelt so viele Gegenstände. Zwei Zeilen setzen die Details unter den Namen.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "Eine Stufe über dem Günstigsten, wenn das Auktionshaus sagt, dass es sich genauso schnell verkauft.",
  ["Open GoldCap too"] = "GoldCap auch öffnen",
  ["Panel at professions"] = "Panel bei Berufen",
  ["Part of your gold"] = "Anteil deines Goldes",
  ["Pick one to hear it."] = "Wähl einen aus, um ihn zu hören.",
  ["Play a sound"] = "Ton abspielen",
  ["Play it even when sound effects are off"] = "Auch bei stummen Soundeffekten abspielen",
  ["Posting"] = "Einstellen",
  ["Purchases"] = "Käufe",
  ["Put it back"] = "Zurücksetzen",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "Setzt einen Knopf MAUSRAD neben AKTUALISIEREN. Schalte ihn ein, und jede Raddrehung stellt den nächsten Gegenstand ein. Bei jedem Besuch ist er wieder aus.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "Setzt einen Knopf MAUSRAD neben SCAN. Schalte ihn ein, und jede Raddrehung kauft den nächsten Deal. Bei jedem Besuch ist er wieder aus.",
  ["Puts it back in the middle, at its first size."] =
    "Setzt es in die Mitte zurück, in der ursprünglichen Größe.",
  ["Risk checks"] = "Risikoprüfung",
  ["Saved as you change them"] = "Änderungen werden sofort gespeichert",
  ["Sell to vendor card"] = "Karte „An Händler verkaufen“",
  ["Show a card"] = "Karte zeigen",
  ["Show a deal only if"] = "Deal nur zeigen bei",
  ["Show under an item"] = "Unter einem Gegenstand zeigen",
  ["Size and place of the window"] = "Größe und Position des Fensters",
  ["Skip it if the price fell by more than"] = "Auslassen bei Preisverfall über",
  ["Small window with your gold an hour"] = "Kleines Fenster mit deinem Gold pro Stunde",
  ["So you can look away while AUTO works."] = "So kannst du wegschauen, während AUTO arbeitet.",
  ["Start and sound"] = "Start und Ton",
  ["Start looking for deals"] = "Gleich nach Deals suchen",
  ["Starting price"] = "Startpreis",
  ["Stop at your own price"] = "Bei deinem eigenen Preis anhalten",
  ["Text size"] = "Schriftgröße",
  ["The Sell to vendor card leaves them out."] = "Die Karte „An Händler verkaufen“ lässt sie aus.",
  ["The list on SELL"] = "Die SELL-Liste",
  ["The same as the game, or one of your own."] = "Wie im Spiel oder eine eigene.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "Der übliche Preis über 7 Tage und wie viele sich pro Tag verkaufen. Benötigt GoldCap Companion.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "Für eine Taste stattdessen belege „DEALS: nächster Schritt“ unter GoldCap in der Tastaturbelegung.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "Für eine Taste stattdessen belege „SELL: nächsten einstellen“ unter GoldCap in der Tastaturbelegung.",
  ["Tooltips"] = "Tooltips",
  ["Treat a rise as a spike above"] = "Anstieg als Kursspitze werten ab",
  ["Turns AUTO on for you."] = "Schaltet AUTO für dich ein.",
  ["Two lines"] = "Zwei Zeilen",
  ["Undercut"] = "Unterbieten",
  ["Units"] = "Stück",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "Waffen, Rüstungen, Ringe, Rezepte und Haustiere. Nach der Gebühr des Auktionshauses.",
  ["What disenchanting it gives"] = "Was seine Entzauberung ergibt",
  ["What disenchanting it is worth"] = "Was seine Entzauberung wert ist",
  ["What is worth crafting, and your craft queue."] =
    "Was sich herzustellen lohnt, und deine Herstellungs-Warteschlange.",
  ["What it sold for this week"] = "Wofür er diese Woche verkauft wurde",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "Was sich seltener als einmal pro Angebot verkauft oder zweimal zurückkam, und Ausrüstung „des Bären“ und Ähnliches.",
  ["When a deal is found"] = "Wenn ein Deal gefunden wird",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "Erreicht ein Angebot einen Preis, den du auf goldcap.gg festgelegt hast, stoppt der Scan und sein Kauffenster öffnet sich.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "Wenn aus, öffne es über den GoldCap-Tab unten im Auktionshaus oder tippe /gc sniper.",
  ["When you loot something valuable"] = "Wenn du etwas Wertvolles lootest",
  ["When you open the auction house"] = "Wenn du das Auktionshaus öffnest",
  ["When you post"] = "Beim Einstellen",
  ["Whether it is better than what you wear"] = "Ob er besser ist als das, was du trägst",
  ["Which sound"] = "Welcher Ton",
  ["While you farm"] = "Beim Farmen",
  ["Window"] = "Fenster",
  ["With %s on you, one buy costs up to %s."] = "Mit %s in der Tasche kostet ein Kauf bis zu %s.",
  ["Worse items still show when a vendor pays more than they cost."] =
    "Schlechtere Gegenstände erscheinen weiter, wenn ein Händler mehr zahlt, als sie kosten.",
  ["no limit"] = "kein Limit",
  ["Set back to %s"] = "Zurück auf %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "%d ausgeblendet durch deine Einstellungen: den Rabatt, den ein Deal braucht, oder das Gold, das ein Kauf kosten darf.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "Nur der Anteil deines Goldes, den ein Kauf nehmen darf, hält diesen Kauf auf. Erhöhe die Menge, um darüber hinaus zu kaufen.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "Dieser Kauf kostet %s deines Goldes. Ein Kauf darf %s davon nehmen.",
  ["This buy costs %s. One buy may take %s."] = "Dieser Kauf kostet %s. Ein Kauf darf %s kosten.",
  ["Costs more than the gold one buy may take."] = "Kostet mehr Gold, als ein Kauf nehmen darf.",
  ["price went up"] = "Preis gestiegen",
  ["bought or repriced"] = "gekauft oder neu bepreist",
  ["under your minimum profit"] = "unter deinem Mindestgewinn",
  ["you have enough of it"] = "davon hast du genug",
  ["cheaper copies are up"] = "es gibt günstigere",
  ["reading its market"] = "Markt wird gelesen",
  ["over your gold for one buy"] = "über deinem Gold pro Kauf",
  ["You already have as many of these as should sell soon. Sell those first."] =
    "Du hast schon so viele davon, wie sich bald verkaufen dürften. Verkaufe erst diese.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "Auch die von der Prüfung abgelehnten Deals stehen in der Liste, jeweils mit Grund. Klicken, um sie wieder auszublenden.",
  ["Click to see the deals the check refused, each with the reason."] =
    "Klicken, um die von der Prüfung abgelehnten Deals mit Grund zu sehen.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "Abgelehnte Deals bleiben in der Liste, solange %s oben leuchtet. Klicke darauf, um sie auszublenden.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "Für diesen Charakter fehlen die letzten %s: Das Spiel wurde geschlossen, bevor es gespeichert hat, oder du hast auf einem anderen Computer oder ohne GoldCap gespielt. Was du da gekauft hast, hat in SELL keinen Einstand. Das Spiel speichert nur beim Ausloggen oder bei /reload. Gib darum nach einer Einkaufsrunde /reload ein.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "GoldCap fehlt eine der letzten Sitzungen dieses Charakters. Hast du den Gegenstand da gekauft, weiß es nicht, was du bezahlt hast. Klicke ihn an und dann auf %s.",
}
