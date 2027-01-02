local _, GC = ...

-- Italian. Terminology follows apps/web/messages/it.json where the site has the same concept.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.itIT = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · servono %d · hai %d · da comprare %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d a %s l'uno  (%s in totale, %s di commissione)%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion lo tiene aggiornato: /goldcap companion.",
  [" · %d keys"] = " · %d chiavi",
  [" · below cost"] = " · sotto il costo",
  [" · identity unresolved"] = " · identità non risolta",
  [" · stale %ds"] = " · vecchio di %ds",
  [". Check again"] = ". Controlla di nuovo",
  ["%s · commands (/goldcap works too):"] =
    "%s · comandi (va bene anche /goldcap):",
  ["open or close the GoldCap window"] =
    "apri o chiudi la finestra di GoldCap",
  ["scan the auction house now"] =
    "scansiona la casa d'aste adesso",
  ["find gear upgrades on the auction house"] =
    "trova miglioramenti di equipaggiamento alla casa d'aste",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "i tuoi pesi delle statistiche per i miglioramenti, es. /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "quanto rendono le tue borse da un mercante e alla casa d'aste",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "oro per la cavalcatura: imposta il costo, es. /gc mount 100g, oppure clear, share",
  ["count what you loot: on, off or clear"] =
    "conta il bottino: on, off o clear",
  ["disenchant your gear one press at a time"] =
    "disincanta l'equipaggiamento, una pressione per oggetto",
  ["what to put in and take out of the Warband Bank"] =
    "cosa mettere nella banca della brigata e cosa prelevare",
  ["your recent auction house sales"] =
    "le tue vendite recenti alla casa d'aste",
  ["sales and buys over the last 24 hours"] =
    "vendite e acquisti delle ultime 24 ore",
  ["keep prices fresh with GoldCap Companion"] =
    "prezzi aggiornati con GoldCap Companion",
  ["paste prices copied from goldcap.gg"] =
    "incolla i prezzi copiati da goldcap.gg",
  ["which prices GoldCap has and how old they are"] =
    "quali prezzi ha GoldCap e quanto sono vecchi",
  ["what GoldCap does, and how fresh your prices are"] =
    "cosa fa GoldCap e quanto sono freschi i tuoi prezzi",
  ["show or hide the GoldCap button by the minimap"] =
    "mostra o nascondi il pulsante di GoldCap vicino alla minimappa",
  ["move the window back to the middle of the screen"] =
    "riporta la finestra al centro dello schermo",
  ["%d (whole lot)"] = "%d (lotto intero)",
  ["%d ahead of you"] = "%d davanti a te",
  ["%d at %s"] = "%d a %s",
  ["%d caps · %s"] = "%d tetti · %s",
  ["%d days"] = "%d giorni",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "%d occasioni dall'ultima scansione. Scansiona per aggiornare",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d scartate: difficili da rivendere o sotto il tuo profitto min. per acquisto",
  ["%d held back"] = "%d trattenute",
  ["%d hidden: the live check refused them"] = "%d nascoste: la verifica dal vivo le ha rifiutate",
  ["%d hits"] = "%d trovati",
  ["%d lines"] = "%d righe",
  ["%d lots, %s asked"] = "%d lotti, richiesti %s",
  ["%d of %d"] = "%d di %d",
  ["%d of %d at or under your cap"] = "%d di %d al tuo tetto o meno",
  ["%d of %d done"] = "%d di %d fatti",
  ["%d prices in one request · books still loading"] =
    "%d prezzi in una sola richiesta · book ancora in caricamento",
  ["%d refused by live checks. Press %s above to review them"] =
    "%d rifiutate dal controllo dal vivo. Premi %s sopra per vederle",
  ["%d units"] = "%d unità",
  ["1 unit"] = "1 unità",
  ["%d units · %d prices"] = "%d unità · %d prezzi",
  ["%d · %d/%d covered"] = "%d · %d/%d coperti",
  ["%d/%d covered"] = "%d/%d coperti",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · %s l'uno · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s per unità    totale %s -> %s",
  ["%s ahead"] = "%s davanti",
  ["%s each"] = "%s l'uno",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s ha bisogno di un numero, per esempio /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s unità su %d prezzi",
  ["%s · %s under market"] = "%s · %s sotto il mercato",
  ["%s · at market price"] = "%s · a prezzo di mercato",
  ["%s: %d unit%s without a cost"] = "%s: %d unità%s senza costo",
  ["%s+ ahead"] = "%s+ davanti",
  ["%s+, %d prices read"] = "%s+, %d prezzi letti",
  ["..."] = "...",
  ["1 lot, %s asked"] = "1 lotto, richiesti %s",
  ["24h trend"] = "Andamento 24h",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "Un trattino significa che GoldCap non conosce ancora il costo di ogni unità: non lo indovinerà mai dal prezzo di mercato.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "Un indizio, non una promessa: rivendita al 95% del valore di mercato importato, per la quantità che Verifica stesso approverebbe.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "Se più acquisti sono raggruppati su una riga, vengono rimossi tutti.",
  ["AH answered empty %ds ago"] = "la casa d'aste ha risposto vuota %ds fa",
  ["AH value"] = "Valore d'asta",
  ["AH, cheapest version"] = "Asta, versione più economica",
  ["AUTO"] = "AUTO",
  ["AUTO · SCANNING"] = "AUTO · SCANSIONE",
  ["AUTO · FULL SCAN"] = "AUTO · SCANSIONE COMPLETA",
  ["AVOID"] = "EVITA",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "Oltre questo aumento in 24 ore il valore di mercato è considerato un'impennata e viene ridotto.",
  ["Above your price: quoted %s, your price %s"] = "Sopra il tuo prezzo: quotato %s, il tuo prezzo %s",
  ["Alert target"] = "Obiettivo dell'avviso",
  ["Alerts"] = "Avvisi",
  ["All"] = "Tutti",
  ["Archive this run"] = "Archivia questa lista",
  ["Archived"] = "Archiviate",
  ["Asks for a second click to confirm."] = "Chiede un secondo clic per confermare.",
  ["At a vendor"] = "Dal mercante",
  ["At your pace you reach it at level %d."] = "Al tuo ritmo ci arrivi al livello %d.",
  ["At your pace you will be %s short at level 40."] = "Al tuo ritmo ti mancheranno %s al livello 40.",
  ["At your price"] = "Al tuo prezzo",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "La casa d'aste non ha risposto. GoldCap richiede da solo.",
  ["Auction House is not open"] = "La casa d'aste non è aperta",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "Auto: tiene la scansione completa sempre attiva e cede subito il passo quando compri, cerca tu stesso nella casa d'aste, o controlla la posta. Clicca per alternare.",
  ["Avoid"] = "Evita",
  ["BUY %d"] = "COMPRA %d",
  ["BUY (unverified)"] = "COMPRA (non verificato)",
  ["Background check"] = "Controllo in background",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "Blizzard non ha ancora pubblicato il costo della cavalcatura. Scrivi /gc mount e il costo che prevedi.",
  ["Blizzard's price: %s"] = "Prezzo di Blizzard: %s",
  ["Blizzard's price: %s · %d s left"] = "Prezzo di Blizzard: %s · restano %d s",
  ["Bought"] = "Comprati",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "Il pareggio è il prezzo più basso che copre ancora il tuo costo dopo la commissione. Sotto quello ci rimetti.",
  ["Bundled %s data"] = "Dati %s inclusi",
  ["Bundled data"] = "Dati inclusi",
  ["Buy"] = "Compra",
  ["Buy it whole instead"] = "Meglio comprarlo intero",
  ["Buy less"] = "Compra meno",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "Acquisti: %s · %d righe · %d da comprare · %d dal mercante · speso %s · restano ~%s",
  ["Buy: no run selected."] = "Acquisti: nessuna lista scelta.",
  ["CANCEL %d"] = "ANNULLA %d",
  ["CANCEL LOT?"] = "ANNULLARE IL LOTTO?",
  ["CANCELLING…"] = "ANNULLAMENTO…",
  ["CONFIRM"] = "CONFERMA",
  ["COST"] = "COSTO",
  ["Can't price this"] = "Prezzo non affidabile",
  ["Cancel"] = "Annulla",
  ["Cancel lot"] = "Annulla",
  ["Cancel lot?"] = "Annullare?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "Annulla questo lotto e perdi la cauzione. Clicca di nuovo per confermare",
  ["Cancel timed out"] = "Annullamento scaduto",
  ["Cancelling lot…"] = "Annullamento del lotto…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "Annulla questa asta attiva. NON la ripubblica. Il deposito è perso e gli oggetti tornano per posta; rimettili in vendita da questa riga quando arrivano.",
  ["Cannot post this position"] = "Impossibile mettere in vendita questa posizione",
  ["Cannot remove this entry"] = "Impossibile eliminare questa voce",
  ["Cannot repost this lot"] = "Impossibile rimettere in vendita questo lotto",
  ["Cap for %s"] = "Tetto per %s",
  ["Cap: %d%%"] = "Tetto: %d%%",
  ["Capped by how fast this actually sells, not by your wallet."] =
    "Limitato da quanto in fretta si vende davvero, non dal tuo portafoglio.",
  ["Change the cap…"] = "Cambia il tetto…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "Restano aste più economiche, ma al ritmo di questo oggetto si esauriscono in poche ore.",
  ["Check"] = "Verifica",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "Verifica ricalcola sul book degli ordini dal vivo prima che l'oro si muova, e può comunque risultare più basso (o rifiutare) se il mercato si è mosso dall'ultima importazione.",
  ["Checked against the live order book a moment ago."] =
    "Verificato poco fa sul book degli ordini in tempo reale.",
  ["Checked: %d of the top %d on screen"] = "Controllate: %d delle prime %d a schermo",
  ["Checking prices…"] = "Controllo dei prezzi…",
  ["Checking prices: waiting for the Auction House…"] = "Controllo dei prezzi: in attesa della casa d'aste…",
  ["Checking this item's price…"] = "Controllo del prezzo di questo oggetto…",
  ["Checking..."] = "Verifica...",
  ["Clear to buy"] = "Via libera all'acquisto",
  ["Click Confirm to post"] = "Clicca Conferma per mettere in vendita",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "Un altro clic annulla l'asta attiva. Non la ripubblica: il deposito è perso e gli oggetti tornano per posta anziché direttamente nelle borse.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "Un altro clic elimina definitivamente questo costo inserito a mano.",
  ["Close"] = "Chiudi",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "Companion tiene i prezzi aggiornati: /goldcap companion",
  ["Companion sync rejected:"] = "Sincronizzazione Companion rifiutata:",
  ["Confirm"] = "Conferma",
  ["Confirm the cancel"] = "Conferma l'annullamento",
  ["Confirm the removal"] = "Conferma la rimozione",
  ["Copy vendor list"] = "Copia la lista del mercante",
  ["Cost per unit"] = "Costo per unità",
  ["Cost unknown for %d of %d"] = "Costo sconosciuto per %d su %d",
  ["Costs more than your per-buy wallet limit allows."] =
    "Costa più di quanto consenta il tuo limite per acquisto.",
  ["Could not read that amount. Type it like 12g 50s."] = "Importo non leggibile. Scrivilo così: 12g 50s.",
  ["Don't skip"] = "Non saltare",
  ["Everything here is bought"] = "Qui è tutto comprato",
  ["From goldcap.gg: manage it there"] = "Da goldcap.gg: gestiscila lì",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap ora conta cosa esce da ciò che saccheggi, per le probabilità di bottino su goldcap.gg. Conserva i nomi di creature, oggetti e luoghi, mai quelli dei giocatori. Il Companion li condividerà quando quella parte sarà pubblicata. Scrivi /gc loot off per smettere.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "Con il Companion associato, le tue sessioni di farm vanno su goldcap.gg. Dove farmare > I miei farm le mostra con l'oro all'ora di ogni luogo, e contano nell'oro all'ora di ogni luogo per tutti. Si inviano: tempo, zone e spedizioni, i punti della mappa in cui hai depredato, bottino, livello, classe, abilità in estrazione ed erbalismo e dimensione del gruppo, mai il nome del tuo personaggio. Vanno anche le sessioni già salvate.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "Con il Companion associato, i tuoi farm compaiono su goldcap.gg, in Dove farmare > I miei farm, con l'oro all'ora di ogni luogo. Contano anche nell'oro all'ora di ogni luogo per tutti, mai con il nome del tuo personaggio.",
  ["Turn it off in %s."] =
    "Disattivalo in %s.",
  ["Share farm sessions"] =
    "Condividi le sessioni di farm",
  ["Sharing off"] =
    "Condivisione disattivata",
  ["Farm sessions are no longer shared."] =
    "Le sessioni di farm non vengono più condivise.",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "Oggetti nelle borse che valgono di più alla casa d'aste che da un mercante: %d (%s in più).",
  ["Items still loading: %d. Open this again in a moment."] =
    "Oggetti ancora in caricamento: %d. Riapri tra un momento.",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "Il conteggio del bottino è disattivato. Scrivi /gc loot clear per rimuovere quanto registrato.",
  ["Loot counting is on."] = "Il conteggio del bottino è attivo.",
  ["Loot record cleared."] = "Registro del bottino rimosso.",
  ["Market"] = "Mercato",
  ["Mount cost cleared."] = "Costo della cavalcatura cancellato.",
  ["Mount cost set to %s."] = "Costo della cavalcatura impostato a %s.",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "Ancora nessuna scansione con equipaggiamento. Apri la casa d'aste e lascia che GoldCap la scansioni.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "Nessun peso delle statistiche per la tua classe. Impostali così: /gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] =
    "Niente alla casa d'aste batte ciò che indossi al tuo livello.",
  ["Nothing on this list matches."] = "Niente in questa lista corrisponde.",
  ["Over cap"] = "Sopra il tetto",
  ["PRICE EACH"] = "PREZZO UNITARIO",
  ["Play a little longer for an estimate of your pace."] = "Gioca ancora un po' per una stima del tuo ritmo.",
  ["RAISE CAP TO %s"] = "TETTO A %s",
  ["SET CAP TO %s"] = "TETTO: %s",
  ["ROAD TO 40"] = "VERSO IL LIVELLO 40",
  ["Raise cap to %s"] = "Alza il tetto a %s",
  ["Restore %s"] = "Ripristina %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] =
    "Verso il livello 40 con GoldCap: %s su %s per la mia cavalcatura (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "Verso il livello 40: %s su %s (oro %s, borse %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "Verso il livello 40: hai %s (oro %s, borse %s).",
  ["Runs"] = "Liste",
  ["Set cap"] = "Imposta il tetto",
  ["Skip"] = "Salta",
  ["Skip for now"] = "Salta per ora",
  ["Skipped"] = "Saltati",
  ["Split into reagents (craft %d×)"] = "Dividi nei reagenti (crea %d×)",
  ["Stat weights: %s"] = "Pesi delle statistiche: %s",
  ["The rest is skipped for now"] = "Il resto è saltato per ora",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "Questo client non fornisce le statistiche degli oggetti, quindi GoldCap non può confrontare l'equipaggiamento.",
  ["This lot holds more units than your Max units per buy."] =
    "Questo lotto ha più unità del tuo «Max. unità per acquisto».",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "Non trovo il prossimo lotto in coda da annullare. Riprova",
  ["DISC"] = "SCONTO",
  ["DONE"] = "FATTO",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "Elimina un costo inserito a mano in Imposta costo, mai un acquisto che GoldCap ha rilevato o abbinato alla tua posta.",
  ["Discount"] = "Sconto",
  ["Discount vs market value from your GoldCap import"] =
    "Sconto rispetto al valore di mercato del tuo import GoldCap",
  ["Duration"] = "Durata",
  ["Enlarge the window to see details"] = "Ingrandisci la finestra per vedere i dettagli",
  ["Enter a whole quantity"] = "Inserisci una quantità intera",
  ["Enter an exact positive cost"] = "Inserisci un costo esatto e positivo",
  ["Entry price (avg fill)"] = "Prezzo d'ingresso (esecuzione media)",
  ["Entry total"] = "Totale d'ingresso",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "Tutto il resto torna. Con più oro su questo personaggio, sarebbe un acquisto.",
  ["FIFO allocations"] = "Allocazioni FIFO",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "Sto recuperando un prezzo aggiornato per questo oggetto. Ripremi Vendi tra un istante",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "Sto recuperando un prezzo aggiornato per questo lotto. Ripremi Annulla tra un istante",
  ["Finish the pending post first"] = "Completa prima la vendita in corso",
  ["Finish the pending post or repost first"] =
    "Completa prima la vendita o la rimessa in vendita in corso",
  ["Full pass over them: %.1fs"] = "Passaggio completo: %.1fs",
  ["Full pass over them: measuring..."] = "Passaggio completo: misurazione...",
  ["Gold tied up"] = "Oro immobilizzato",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] =
    "GoldCap non riesce a stabilire quale pila della borsa sia questa",
  ["GoldCap data age"] = "Età dei dati GoldCap",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap ricontrolla le prime %d righe contro la casa d'aste dal vivo, all'incirca ogni %d s. Le righe rifiutate vengono nascoste. Comprare resta sempre un clic che fai tu.",
  ["GoldCap value"] = "Valore GoldCap",
  ["GoldCap: Import realm prices"] = "GoldCap: Importa i prezzi del reame",
  ["GoldCap's"] = "di GoldCap",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "Il suggerimento di GoldCap per questo oggetto e il prezzo che userebbe.",
  ["Gone"] = "Sparito",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "In grigio significa che la quotazione è invecchiata; Vendi e Repost la aggiornano prima di agire.",
  ["HIDDEN 0"] = "NASCOSTE 0",
  ["HOLDING %d"] = "DA TENERE %d",
  ["Held back from cancelling"] = "Trattenuto dall'annullamento",
  ["Held back from the queue"] = "Trattenuto dalla coda",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "Per quante ore di vendite normali un muro sotto il tuo prezzo d'uscita può reggere prima che l'affare venga rifiutato.",
  ["ITEM"] = "OGGETTO",
  ["If it clears"] = "Se si vende",
  ["Import"] = "Importa",
  ["Import failed:"] = "Importazione fallita:",
  ["Import from goldcap.gg to arm the sniper"] = "Importa da goldcap.gg per attivare lo sniper",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "Installa il GoldCap Companion gratuito per tenere i prezzi aggiornati da soli (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "È il prezzo da battere per vendere in fretta, non quanto vale l'oggetto. Un venditore di fretta può metterlo molto sotto il valore, e GoldCap non lo seguirà al ribasso: guarda WHAT TO DO per il prezzo a cui metterebbe davvero in vendita.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "Non inventerà un costo dal prezzo di mercato, quindi il profitto resta ignoto finché non ne inserisci uno.",
  ["Item"] = "Oggetto",
  ["Item %d"] = "Oggetto %d",
  ["Item level %d, below the %d your price is for"] =
    "Livello oggetto %d, sotto il %d per cui vale il tuo prezzo",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Items: equipaggiamento, mascotte e ricette valutati rispetto al riferimento regionale del tuo import. La velocità di vendita non viene mai misurata, quindi non diventano mai SICURO. L'acquisto lo decidi tu, e GoldCap li controlla solo finché questa lista è aperta.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Flips: equipaggiamento, mascotte e ricette valutati rispetto al riferimento regionale del tuo import. La velocità di vendita non viene mai misurata, quindi non diventano mai SICURO. L'acquisto lo decidi tu, e GoldCap li controlla solo finché questa lista è aperta.",
  ["LISTED"] = "IN VENDITA",
  ["Language"] = "Lingua",
  ["Language changed. Type /reload to apply it everywhere."] =
    "Lingua cambiata. Digita /reload per applicarla ovunque.",
  ["Skin"] = "Aspetto",
  ["Reload now"] = "Ricarica ora",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "non è stato possibile applicare l'aspetto scelto, questa sessione usa l'aspetto GoldCap",
  ["Last post may still go up. Wait a minute"] = "Può ancora uscire. Aspetta un minuto",
  ["Level 40 reached: %s to go."] = "Livello 40 raggiunto: ti mancano ancora %s.",
  ["Last result: %ds ago"] = "Ultimo risultato: %ds fa",
  ["Last result: none yet this visit"] = "Ultimo risultato: nessuno in questa visita",
  ["Listed"] = "In vendita",
  ["Listed, all versions"] = "In vendita, tutte le versioni",
  ["Listed at %s, far below market. Repost."] =
    "In vendita a %s, molto sotto mercato. Rimettilo in vendita.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "In vendita al prezzo che hai fissato su goldcap.gg o meno. Se si rivende, giudichi tu.",
  ["Listings"] = "Vendite",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "Mette in vendita questo oggetto al prezzo della sua riga: l'intera borsa per una merce, una pila per un oggetto normale, o il numero sotto QUANTITÀ.",
  ["Live ask"] = "Prezzo attuale",
  ["Lot cancelled; wait for it to return to bags"] =
    "Lotto annullato; aspetta che torni nelle borse",
  ["MARKET"] = "MERCATO",
  ["MARKET / UNIT"] = "MERCATO / UNITÀ",
  ["MATCH"] = "PAREGGIA",
  ["Market per unit"] = "Mercato per unità",
  ["Market reference"] = "Riferimento di mercato",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "Su %s, salta un acquisto se l'acquisto intero non frutta almeno questa cifra dopo la commissione della CA. Scrivilo così: 20c, 5s o 1g. 0 vuol dire nessun minimo.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "Su %s, salta un oggetto se il singolo pezzo non frutta almeno questa cifra dopo la commissione della CA. Scrivilo così: 45s, 1g o 1g 50s. 0 vuol dire nessun minimo.",
  ["%d found under your %s minimum profit."] = "%d trovati sotto il tuo profitto minimo di %s.",
  ["Lower it in Settings to see them."] = "Abbassalo nelle Impostazioni per vederli.",
  ["%d hidden: under your %s minimum profit"] = "%d nascosti: sotto il tuo profitto minimo di %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "Scrivilo con l'unità: 50c, 5s o 1g",
  ["To buy"] = "Da comprare",
  ["To craft"] = "Da creare",
  ["Total: %s"] = "Totale: %s",
  ["Unknown stat %s. Use one of: %s"] = "Statistica sconosciuta %s. Usa una tra: %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "Miglioramenti per il tuo equipaggiamento alla casa d'aste: %d. Scrivi /gc upgrades per vederli.",
  ["Use the default cap"] = "Usa il tetto predefinito",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "Dal 5% in su, un'occasione sotto il prezzo del venditore può usare metà del tuo oro, una sotto il mercato un quarto, o questa quota se maggiore.",
  ["Missing cost"] = "Costo mancante",
  ["NO LIVE PRICE YET"] = "ANCORA NESSUN PREZZO DAL VIVO",
  ["YOUR LISTS"] = "LE TUE LISTE",
  ["NOTHING TO CANCEL"] = "NIENTE DA ANNULLARE",
  ["Needs a live price check before it can be bought."] =
    "Serve un controllo del prezzo dal vivo prima di poterlo comprare.",
  ["Needs gold"] = "Serve oro",
  ["Never spend more than this share of your gold on one purchase."] =
    "Non spendere mai più di questa quota del tuo oro in un solo acquisto.",
  ["No answer yet, listening for a minute"] = "Nessuna risposta, ascolto ancora un minuto",
  ["No deals passed the safety checks right now."] =
    "Al momento nessuna occasione ha superato i controlli di sicurezza.",
  ["No deals to show, and no realm prices yet."] =
    "Nessuna occasione da mostrare, e ancora nessun prezzo del reame.",
  ["No deals yet."] = "Ancora nessuna occasione.",
  ["No exact auction key"] = "Nessuna chiave d'asta esatta",
  ["No exact bag stack"] = "Nessuna pila esatta nella borsa",
  ["No exact bag variant"] = "Nessuna variante esatta nella borsa",
  ["No live listings came back for this item."] =
    "Nessuna asta attiva è tornata per questo oggetto.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "Nessun prezzo di riferimento regionale per questo oggetto. Reimporta appena goldcap.gg ne pubblica uno.",
  ["No safe resale price could be worked out."] =
    "Non è stato possibile calcolare un prezzo di rivendita sicuro.",
  ["No sales data for this item."] = "Nessun dato di vendita per questo oggetto.",
  ["Not enough gold on this character to buy what GoldCap finds"] = "Oro insufficiente per comprare le offerte trovate",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "Oro insufficiente per queste offerte. Le tue borse valgono %s all'asta: mettile in vendita in SELL.",
  ["Not enough units on the Auction House to fill that quantity."] =
    "Non ci sono abbastanza unità alla casa d'aste per quella quantità.",
  ["The deposit outweighs the gain and is lost if unsold"] = "La cauzione supera il guadagno e si perde se resta invenduto",
  ["Nothing is being held back."] = "Non è trattenuto nulla.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "Dopo questo acquisto non resta nulla contro cui vendere, quindi non c'è prezzo di uscita.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "Nessuna inserzione raggiunge il livello oggetto su cui è stato misurato il prezzo di riferimento.",
  ["Nothing listed on the AH right now"] = "Al momento non c'è nulla in vendita all'asta",
  ["Nothing to sell"] = "Niente da vendere",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "Nelle tue borse non c'è niente da mettere all'asta. Compra nella scheda Deals o ritira la posta: tutto ciò che puoi vendere compare qui con un prezzo pronto.",
  ["No auctions up"] = "Nessuna asta attiva",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "Nessuna asta attiva su questo personaggio. Ciò che metti all'asta compare qui, con cosa annullare e cosa lasciare.",
  ["No match"] = "Nessun risultato",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "Niente in questa scheda corrisponde a questa ricerca. Svuota la casella per vedere tutto.",
  ["Still pricing"] = "Prezzi in arrivo",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "La casa d'aste sta ancora rispondendo. Gli oggetti compaiono qui man mano che arrivano i loro prezzi.",
  ["Every cost is known"] = "Tutti i costi sono noti",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "Per tutto ciò che hai nelle borse è già registrato quanto hai pagato. Disattiva NO COST per vederli tutti.",
  ["Nothing queued to cancel"] = "Nulla in coda da annullare",
  ["Nothing queued to post"] = "Nulla in coda da mettere in vendita",
  ["Nothing to remove"] = "Nulla da eliminare",
  ["ON THE AUCTION HOUSE"] = "ALLA CASA D'ASTE",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "Una scansione unica di tutta la casa d'aste tramite query paginate. Richiede circa 15-60 secondi sui reami affollati. Nessuna attesa: riscansiona quando vuoi.",
  ["Open the Auction House first."] = "Apri prima la casa d'aste.",
  ["Open the Auction House to begin scanning."] = "Apri la casa d'aste per iniziare la scansione.",
  ["Open the deals board. /gc for commands."] = "Apre la lista delle occasioni. /gc per i comandi.",
  ["POSTING…"] = "INVIO…",
  ["PRICE"] = "PREZZO",
  ["PRICE ROSE %.1fx"] = "IL PREZZO È SALITO DI %.1fx",
  ["PRICED TOO LOW %d"] = "TROPPO BASSO %d",
  ["PRICING…"] = "PREZZI…",
  ["PROFIT"] = "PROFITTO",
  ["PROFIT / UNIT"] = "PROFITTO / UNITÀ",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "Collega o aggiorna il GoldCap Companion per vedere il profitto da goldcap.gg",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "Incolla la stringa del tuo reame da goldcap.gg e premi Import.",
  ["Per-unit price of this auction"] = "Prezzo unitario di questa asta",
  ["Coins"] =
    "Monete",
  ["Whisper"] =
    "Sussurro",
  ["Map ping"] =
    "Segnale sulla mappa",
  ["Ready check"] =
    "Controllo prontezza",
  ["Position scope changed"] = "L'ambito della posizione è cambiato",
  ["Post"] = "Vendi",
  ["Post above the cheapest"] = "Pubblica sopra il più economico",
  ["Post confirmation expired"] = "La conferma della vendita è scaduta",
  ["SELL: post next"] = "SELL: metti il prossimo",
  ["SELL: next item"] = "SELL: oggetto successivo",
  ["SELL: previous item"] = "SELL: oggetto precedente",
  ["SELL: skip item"] = "SELL: salta oggetto",
  ["Posted"] = "Messo in vendita",
  ["Posting failed"] = "Messa in vendita fallita",
  ["Posting unavailable"] = "Messa in vendita non disponibile",
  ["Posting…"] = "Invio…",
  ["Press Full Scan to find deals."] = "Premi Scansiona per trovare occasioni.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "Premi Scansiona per percorrere tutta la casa d'aste una volta, o Auto per scansionare di continuo.",
  ["Previous removal selection cleared"] = "Selezione di eliminazione precedente annullata",
  ["Previous repost selection cleared"] = "Selezione di rimessa in vendita precedente annullata",
  ["Price"] = "Prezzo",
  ["Priced from bundled sample data, not from your realm."] =
    "Prezzo preso dai dati di esempio inclusi, non dal tuo reame.",
  ["Prices up to date"] = "Prezzi aggiornati",
  ["Prices up to date · %d did not answer"] = "Prezzi aggiornati · %d non hanno risposto",
  ["Pricing %d/%d…"] = "Quotazione %d/%d…",
  ["Pricing paused while you use the Auction House"] = "Quotazione in pausa mentre usi la casa d'aste",
  ["Pricing…"] = "Quotazione…",
  ["Profit"] = "Profitto",
  ["Profit per unit"] = "Profitto per unità",
  ["No profit figure for this sale."] = "Nessun dato di profitto per questa vendita.",
  ["Purchases are turned off in this build."] = "Gli acquisti sono disattivati in questa build.",
  ["Press Buy again to buy this quantity"] = "Premi di nuovo Compra per acquistare questa quantità",
  ["QTY"] = "QTÀ",
  ["Quantity exceeds missing units"] = "La quantità supera le unità mancanti",
  ["Quantity is capped by how fast this item actually sells."] =
    "La quantità è limitata da quanto in fretta l'oggetto si vende davvero.",
  ["REFRESH"] = "AGGIORNA",
  ["Reason"] = "Motivo",
  ["Refresh"] = "Aggiorna",
  ["Refresh waiting for prior result"] = "L'aggiornamento attende il risultato precedente",
  ["Refreshing listings…"] = "Aggiornamento delle vendite…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "Rifiuta un acquisto se il prezzo è sceso più di questo nelle ultime 24 ore: potrebbe continuare a scendere.",
  ["Refused so far: %d"] = "Rifiutate finora: %d",
  ["Removal confirmation expired"] = "La conferma di eliminazione è scaduta",
  ["Remove"] = "Elimina",
  ["Remove this cost"] = "Rimuovi questo costo",
  ["Remove?"] = "Eliminare?",
  ["Removed"] = "Rimosso",
  ["Removed %d entries"] = "%d voci rimosse",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "Elimina tutti gli acquisti inseriti a mano in questo gruppo. Clicca di nuovo per confermare",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "Elimina questo acquisto inserito a mano. Clicca di nuovo per confermare",
  ["Repost confirmation expired"] = "La conferma di rimessa in vendita è scaduta",
  ["SAFE +%s"] = "SICURO +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "SICURO = il controllo dal vivo ha approvato questo acquisto, al profitto mostrato",
  ["SCAN"] = "SCANSIONA",
  ["SCANNING…"] = "SCANSIONE…",
  ["Sales are costed from your oldest units first"] =
    "Le vendite vengono imputate prima alle tue unità più vecchie",
  ["Search"] = "Cerca",
  ["Sales evidence"] = "Dati vendite",
  ["Sell it on the AH"] = "Vendilo all'asta",
  ["Sell it on the AH (deposit not counted)"] = "Vendilo all'asta (deposito non conteggiato)",
  ["Sell it to a vendor"] = "Vendilo a un venditore",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "Vendilo ora: il prezzo non è sotto le vendite recenti",
  ["The price is %d%% below recent sales"] = "Il prezzo è del %d%% sotto le vendite recenti",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "Miglioramento: %s rispetto a %s",
  ["Upgrade: %s, nothing worn there"] = "Miglioramento: %s, lì non indossi nulla",
  ["%s DPS"] = "%s DPS",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "Velocità da %s a %s",
  ["You can wear it in %d levels"] = "Potrai indossarlo tra %d livelli",
  ["You can wear it next level"] = "Potrai indossarlo al prossimo livello",
  ["Not an upgrade for your %s: nothing here you use"] = "Non è un miglioramento per la tua classe (%s): niente che usi",
  ["Sell-through"] = "Tasso di vendita",
  ["Sellers"] = "Venditori",
  ["Sells too rarely: you would be holding it for a long time."] =
    "Si vende troppo di rado: te lo terresti a lungo.",
  ["Set cost"] = "Costo",
  ["Settings"] = "Impostazioni",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "Salta un acquisto se non frutta almeno questa cifra dopo la commissione della CA.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "Salta un acquisto se il profitto non è almeno questa quota di quanto paghi.",
  ["Snapshot value"] = "Valore dello snapshot",
  ["Sold per day"] = "Vendite al giorno",
  ["Sold in the last 24h"] = "Vendite in 24h",
  ["Sold/day"] = "Vendite/giorno",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "Ordina in base a esso per decidere cosa controllare per primo, non cosa comprare.",
  ["Source"] = "Fonte",
  ["Source age"] = "Età della fonte",
  ["Game language"] = "Lingua del gioco",
  ["Status"] = "Stato",
  ["DEALS: next step"] = "DEALS: passo successivo",
  ["DEALS: next deal"] = "DEALS: offerta successiva",
  ["DEALS: previous deal"] = "DEALS: offerta precedente",
  ["DEALS: hide deal"] = "DEALS: nascondi offerta",
  ["Buy with the mouse wheel"] = "Compra con la rotellina",
  ["To post"] = "Da vendere",
  ["My lots"] = "Le mie aste",
  ["READY"] = "PRONTI",
  ["NO COST"] = "SENZA COSTO",
  ["WHEEL"] = "ROTELLINA",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Acceso: ogni scatto della rotellina in qualsiasi punto di questa scheda compra l'offerta con la cornice dorata, quando il suo fulmine è visibile da mezzo secondo. Spento: la rotellina scorre l'elenco. Si spegne ogni volta che apri la casa d'aste.",
  ["The wheel buys. Press the button to scroll again"] = "La rotellina compra. Premi il pulsante per scorrere",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "Attivato: COMPRA nella lista DEALS compra subito finché mostra un fulmine, un attimo dopo che il puntatore arriva sulla riga. Se premi prima, il pulsante mostra \"...\" finché non compare il fulmine: premi di nuovo per comprare. La finestra d'acquisto si apre solo se qualcosa è cambiato. Disattivato: COMPRA apre sempre la finestra d'acquisto.",
  ["Buying"] = "In acquisto",
  ["Post with the mouse wheel"] = "Vendi con la rotellina",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Acceso: ogni scatto della rotellina in qualsiasi punto di questa scheda mette in vendita l'oggetto con la cornice dorata, quando è lì da mezzo secondo. Lascia il cursore su un altro oggetto e la rotellina mette in vendita quello. Un oggetto che ti farebbe perdere oro, o uno che il gioco ti chiede di confermare, viene saltato. Spento: la rotellina scorre l'elenco. Si spegne ogni volta che apri la casa d'aste.",
  ["The wheel posts. Press the button to scroll again"] = "La rotellina vende. Premi il pulsante per scorrere",
  ["Passed over %s: %s"] = "%s saltato: %s",
  ["the game asks you to confirm it"] = "il gioco ti chiede di confermarlo",
  ["Stress exit unit"] = "Prezzo d'uscita sotto stress",
  ["Stress profit"] = "Profitto sotto stress",
  ["THE BOOK"] = "IL BOOK",
  ["TREND"] = "TENDENZA",
  ["Tell GoldCap what you actually paid for these units."] =
    "Di' a GoldCap quanto hai davvero pagato per queste unità.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "La casa d'aste non ha indicato un deposito, quindi il costo è ignoto.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Il Companion sta sincronizzando, ma questo addon non è riuscito a leggere ciò che ha scritto:",
  ["The auction house did not answer. Try again"] = "La casa d'aste non ha risposto. Riprova",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "La lista lo ha classificato sullo snapshot importato. Il book in tempo reale non lo conferma.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "Il pulsante attende un momento prima di poter essere premuto, così un doppio clic accidentale non basta mai.",
  ["The cancel did not go through: the lot is still listed"] = "L'annullamento non è andato a buon fine: il lotto è ancora in vendita",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "L'inserzione più economica non è più abbastanza sotto il prezzo di riferimento.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "Lo stesso oggetto è già in vendita a meno. Messo sotto quel prezzo, questo acquisto rende troppo poco per il rischio.",
  ["Waiting for a fresh look at this piece's market."] =
    "In attesa di un nuovo sguardo al mercato di questo pezzo.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "È il prezzo più basso che sta chiedendo QUALCUN ALTRO adesso, da una query dal vivo alla casa d'aste. Le tue vendite sono escluse, così il numero non insegue mai se stesso verso il basso.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "I dati di questo oggetto sono malformati, quindi GoldCap si rifiuta di indovinare.",
  ["The liquidity data is not reliable enough to act on."] =
    "I dati di liquidità non sono abbastanza affidabili per agire.",
  ["The market value is an estimate, not a measurement."] =
    "Il valore di mercato è una stima, non una misura.",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "Il massimo che un acquisto può prendere. La velocità con cui l'oggetto si vende può ancora ridurlo.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "I dati di prezzo hanno più di tre ore. Sincronizza il Companion e poi fai /reload: l'addon legge i suoi dati solo al caricamento dell'interfaccia.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "Il prezzo è verificato. La velocità di vendita non è misurata da nessuna parte: giudichi tu.",
  ["The price is falling; buying into it is how you get stuck."] =
    "Il prezzo sta scendendo; entrarci è il modo per restare incastrato.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "Il prezzo è l'ultima quotazione, vecchia al massimo di due minuti. Se cambia prima della conferma, la pubblicazione viene abbandonata anziché inviata al vecchio prezzo.",
  ["The price moved: part of this quote may be above your price"] =
    "Il prezzo si è mosso: parte di questa quotazione può superare il tuo prezzo",
  ["The price moved and the trade is no longer safe."] =
    "Il prezzo si è mosso e l'operazione non è più sicura.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "Il profitto non raggiunge il tuo minimo una volta pagati il 5 % di commissione e il deposito.",
  ["What this buy would make is under your minimum profit."] =
    "Quanto renderebbe questo acquisto è sotto il tuo profitto minimo.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "Non si può annullare. Il primo clic ne chiede un secondo per confermare.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "È un oggetto di reame, e GoldCap verifica solo i prezzi delle merci.",
  ["Too few sellers to read a real price."] = "Troppo pochi venditori per leggere un prezzo reale.",
  ["Too little of what is listed actually sells."] =
    "Troppo poco di ciò che è in vendita viene davvero venduto.",
  ["Too little price history to trust the value."] =
    "Troppo poco storico dei prezzi per fidarsi del valore.",
  ["Total cost to buy this auction"] = "Costo totale per comprare questa asta",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "Scrivi un prezzo in oro, o svuota il campo per usare quello di GoldCap",
  ["UNDERCUT"] = "RIBASSA",
  ["UNDERCUT %d"] = "SUPERATI %d",
  ["UNIT"] = "UNITÀ",
  ["Unit price"] = "Prezzo unitario",
  ["Unknown"] = "Sconosciuto",
  ["Unknown item"] = "Oggetto sconosciuto",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "Ignoto significa che il lato costi è incompleto: completalo con Imposta costo.",
  ["VERDICT"] = "VERDETTO",
  ["Verdict"] = "Verdetto",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "IN ATTESA DELLA CASA D'ASTE %d",
  ["WATCH"] = "OSSERVA",
  ["WATCH (computed SAFE)"] = "WATCH (calcolato SICURO)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "OSSERVA = il controllo dal vivo lo ha rifiutato. Passa sulla riga per il motivo",
  ["WHAT TO DO"] = "COSA FARE",
  ["WHAT YOU PAID"] = "QUANTO HAI PAGATO",
  ["Waiting for Auction House…"] = "In attesa della casa d'aste…",
  ["Waiting for a live price"] = "In attesa di un prezzo dal vivo",
  ["Waiting for the Auction House…"] = "In attesa della casa d'aste…",
  ["Waiting for the purchase to finish…"] = "In attesa che l'acquisto finisca…",
  ["Watching closely: %d item%s"] = "Sorvegliati da vicino: %d oggetto%s",
  ["Watching: pinned, but not a deal right now"] =
    "Sorvegliato: fissato, ma al momento non è un'occasione",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "Quanto ti è costata davvero una unità, in media sugli acquisti ancora in magazzino.",
  ["What to do"] = "Cosa fare",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "Quanto ti resta su un'unità se si vende al prezzo di mercato: prezzo di vendita, meno il 5 % di commissione, meno il tuo costo.",
  ["Won't buy"] = "Non compro",
  ["Worst case back"] = "Rientro nel caso peggiore",
  ["YOUR LOTS"] = "I TUOI LOTTI",
  ["YOUR PRICE"] = "IL TUO PREZZO",
  ["You can pay for it now."] = "Puoi già pagarla.",
  ["You get"] = "Ricevi",
  ["You paid"] = "Hai pagato",
  ["You pay"] = "Paghi",
  ["You would get"] = "Riceveresti",
  ["You would pay"] = "Pagheresti",
  ["Your call"] = "Decidi tu",
  ["Your cap"] = "Il tuo tetto",
  ["Your gold has not grown lately, so there is no pace to estimate."] =
    "Il tuo oro non è cresciuto di recente, quindi non c'è un ritmo da stimare.",
  ["Your minimum"] = "Il tuo minimo",
  ["Your price"] = "Il tuo prezzo",
  ["a purchase landed that GoldCap could not attribute"] = "è arrivato un acquisto che GoldCap non ha saputo attribuire",
  ["a purchase landed that GoldCap could not price"] = "è arrivato un acquisto di cui GoldCap non conosce il prezzo",
  ["a unit, at or under your price of %s"] = "a unità, al tuo prezzo di %s o meno",
  ["a vendor sells it"] = "lo vende un mercante",
  ["a vendor sells it for %s each"] = "un mercante lo vende a %s l'uno",
  ["a vendor sells it for %s each · the auction house asks %s"] = "un mercante lo vende a %s l'uno · la casa d'aste chiede %s",
  ["alert group · %d hits"] = "gruppo di avvisi · %d trovati",
  ["already in your bags and bank"] = "già nelle borse e in banca",
  ["another purchase is in flight"] = "c'è un altro acquisto in corso",
  ["at a vendor"] = "dal mercante",
  ["at a vendor · %s each"] = "dal mercante · %s l'uno",
  ["bought"] = "comprato",
  ["buy %d of %d"] = "compra %d di %d",
  ["buy %d of %d, have %d in bags and bank"] = "compra %d di %d, ne hai %d nelle borse e in banca",
  ["buying..."] = "acquisto...",
  ["cap: alert target"] = "tetto: obiettivo dell'avviso",
  ["cheapest seen %s"] = "il più economico visto: %s",
  ["confirming..."] = "conferma...",
  ["craft"] = "creare",
  ["craft it for %s each"] = "crealo per %s l'uno",
  ["craft it for %s each · %s here"] = "crealo per %s l'uno · qui %s",
  ["craft it yourself"] = "crealo tu",
  ["craft it · %s each"] = "crealo · %s l'uno",
  ["craft it: %s = %s each"] = "crealo: %s = %s l'uno",
  ["deals %s · items %s · filtered %s"] = "occasioni %s · oggetti %s · scartate %s",
  ["done"] = "fatto",
  ["from %s"] = "di %s",
  ["deals %s · items %s"] = "occasioni %s · oggetti %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "il server ha troncato la scansione completa: affari solo dai prezzi più bassi",
  ["in bags %d · in bank %d"] = "nelle borse %d · in banca %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "nelle borse %d · in banca %d · nella cassetta postale %d",
  ["includes %d for crafting %s"] = "di cui %d per creare %s",
  ["no answer. Check your mail"] = "nessuna risposta. Controlla la posta",
  ["nothing at or under your cap of %s"] = "niente al tuo tetto di %s o meno",
  ["nothing on offer"] = "niente in vendita",
  ["on %s"] = "su %s",
  ["over your cap"] = "sopra il tetto",
  ["plan updated on goldcap.gg"] = "piano aggiornato su goldcap.gg",
  ["price moved to %s"] = "il prezzo è passato a %s",
  ["purchase failed. Try again"] = "acquisto non riuscito. Riprova",
  ["right-click to skip or change the cap"] = "clic destro per saltare o cambiare il tetto",
  ["seen %s ago"] = "visto %s fa",
  ["skipped for now"] = "saltato per ora",
  ["skipped for this session, it stays on the list"] = "saltato per questa sessione, resta in lista",
  ["still on the list: %d at a vendor · %d to craft"] = "ancora in lista: %d dal mercante · %d da creare",
  ["sure profit: a vendor pays %s each"] =
    "profitto sicuro: un venditore paga %s a unità",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "rivendita al valore d'asta dello scan, %s l'una, meno 5%% e cauzione; velocità ignota",
  ["Checked against the live auction house a moment ago."] =
    "Verificato sulla casa d'aste dal vivo un momento fa.",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "sopra il più economico, nel quarto economico · %s unità davanti",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "sopra il più economico, entro la portata del giorno · %s unità davanti",
  ["age %ss"] = "%ss fa",
  ["another purchase took over: nothing was confirmed"] =
    "un altro acquisto è subentrato: non è stato confermato nulla",
  ["any figure here would be invented out of the very number being refused"] =
    "qualsiasi cifra qui sarebbe inventata proprio dal numero che viene rifiutato",
  ["at or under your price. Click Buy to purchase"] =
    "al tuo prezzo o meno. Clicca Compra per acquistare",
  ["auto off"] = "auto disattivato",
  ["auto-synced %dh ago"] = "sincronizzato automaticamente %dh fa",
  ["auto-synced data for %s loaded (%s old)"] =
    "dati sincronizzati per %s caricati (vecchi di %s)",
  ["auto-synced data stale: /goldcap import"] =
    "i dati sincronizzati sono scaduti: /goldcap import",
  ["auto: paused"] = "auto: in pausa",
  ["auto: browsing gear"] = "auto: giro dell'equipaggiamento in corso",
  ["below the %s breakeven"] = "sotto il pareggio di %s",
  ["below cost"] = "sotto costo",
  ["below the %s you paid"] = "sotto i %s che hai pagato",
  ["big buy"] = "acquisto grosso",
  ["bought %d"] = "comprati %d",
  ["bought %d x %s"] = "comprati %d x %s",
  ["bought %d after AH close"] = "comprati %d dopo la chiusura della casa d'aste",
  ["buying commodity..."] = "acquisto della merce...",
  ["cheapest not yours %s"] = "il più basso che non è tuo %s",
  ["checking live price..."] = "controllo del prezzo dal vivo...",
  ["checking live safety..."] = "controllo della sicurezza dal vivo...",
  ["clears in ~%dd"] = "esaurito in ~%d g",
  ["clears in ~%dh"] = "esaurito in ~%d h",
  ["commodity purchase failed"] = "acquisto della merce fallito",
  ["confirmed commodity purchase failed after AH close"] =
    "acquisto di merce confermato fallito dopo la chiusura della casa d'aste",
  ["confirming purchase..."] = "conferma dell'acquisto...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "base di costo incompleta. Imposta i costi per avere un consiglio sulla rimessa in vendita",
  ["crafted %s"] = "creato %s",
  ["due, will be asked next pass"] = "in scadenza, verrà richiesto al prossimo passaggio",
  ["fair"] = "discreti",
  ["far below market"] = "molto sotto mercato",
  ["finish the pending buy first"] = "completa prima l'acquisto in corso",
  ["first in line"] = "primo della fila",
  ["tied with %s"] = "alla pari con %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "Costa %s. Con il tuo limite per acquisto del %d%% ti servono %s su questo personaggio.",
  ["fresh"] = "recente",
  ["full scan already in progress"] = "scansione completa già in corso",
  ["full scan interrupted. Confirm your purchase"] =
    "scansione completa interrotta. Conferma il tuo acquisto",
  ["full scan stalled. Press Full Scan to retry"] =
    "la scansione completa si è bloccata. Premi Scansiona per riprovare",
  ["full scan stalled, retrying shortly"] =
    "la scansione completa si è bloccata, nuovo tentativo a breve",
  ["full scan stopped. Press %s to run it again"] =
    "scansione completa interrotta. Premi %s per rilanciarla",
  ["gone / price changed"] = "sparito / prezzo cambiato",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "In WoW: Forever i prezzi di goldcap.gg arrivano tramite GoldCap Companion, non da un testo incollato.",
  ["strong"] = "solidi",
  ["hold"] = "tenere",
  ["identity unresolved (variant item, not priced by design)"] =
    "identità non risolta (oggetto con varianti, senza prezzo per scelta)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "se compri tutte e %d e le rivendi al prezzo esposto adesso",
  ["ilvl %d"] = "liv. %d",
  ["import %dh old"] = "importazione vecchia di %dh",
  ["import stale: /goldcap import or /goldcap companion"] =
    "importazione scaduta: /goldcap import o /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "importati %d oggetti per %s (%s). I prezzi sono attivi.",
  ["in the mail"] = "nella posta",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "è quanto assorbe questo mercato. Oltre compri merce che ti resterà in mano",
  ["item %d"] = "oggetto %d",
  ["%s: %s"] = "%s: %s",
  ["item level %d+"] = "livello oggetto %d+",
  ["item variant unresolved"] = "variante dell'oggetto non risolta",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "ultime 24 h: %d vendite, %s lordo, %s di commissione, %d acquisti, %s spesi",
  ["last live price %s ago"] = "ultimo prezzo in tempo reale, %s fa",
  ["leave these alone"] = "lasciali stare",
  ["level %d"] = "livello %d",
  ["listing gone: already bought out or price changed"] =
    "vendita sparita: già comprata o prezzo cambiato",
  ["listing gone: bought out or repriced"] = "l'asta non c'è più: comprata o riprezzata",
  ["live safety confirmed. Click Buy to purchase"] =
    "sicurezza confermata dal vivo. Clicca Compra per comprare",
  ["live verification required"] = "serve una verifica dal vivo",
  ["the cheapest is %s, your cap is %s"] = "il più economico: %s, il tuo tetto: %s",
  ["the run changed. Start again"] = "la lista è cambiata. Ricomincia",
  ["took too long. Try again"] = "troppo tempo. Riprova",
  ["usually cheapest around %s · %d%%"] = "di solito più economico verso le %s · %d%%",
  ["vendor"] = "mercante",
  ["vs %s at the auction house · right-click to buy it whole"] = "contro %s alla casa d'aste · clic destro per comprarlo intero",
  ["vs %s at the auction house · right-click to split"] = "contro %s alla casa d'aste · clic destro per dividerlo",
  ["weak"] = "scarsi",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "importazione manuale. Companion lo tiene aggiornato: /goldcap companion",
  ["market %s"] = "mercato %s",
  ["needs %s"] = "serve %s",
  ["needs a fresh price. Press REFRESH"] =
    "serve un prezzo aggiornato. Premi AGGIORNA",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "nessuna conferma dal server. L'acquisto potrebbe essere andato a buon fine lo stesso, controlla la posta. Chiudere questa finestra non lo annulla.",
  ["no cost"] = "nessun costo",
  ["no cost for %d"] = "nessun costo per %d",
  ["no live price yet"] = "ancora nessun prezzo dal vivo",
  ["no live price"] = "nessun prezzo dal vivo",
  ["no live quote yet, pricing…"] = "ancora nessuna quotazione dal vivo, calcolo del prezzo…",
  ["no market figure for caged pets"] = "nessun dato di mercato per le mascotte in gabbia",
  ["no market figure for this item level"] = "nessun dato di mercato per questo livello oggetto",
  ["Makes %s"] = "Crea %s",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "ancora nessun prezzo: /goldcap companion o /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] =
    "nessuna conferma d'acquisto ricevuta. Premi Annulla e riprova",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "ancora nessuna vendita registrata. Apri la cassetta postale con GoldCap caricato e verranno lette dalle ricevute",
  ["no stock in bags or listed, nothing to price for"] =
    "nessuna scorta nelle borse né in vendita, niente da quotare",
  ["none"] = "nessuno",
  ["not enough gold: total %s, you have %s"] = "oro insufficiente: totale %s, tu hai %s",
  ["not enough gold for this quote. Cancel"] = "oro insufficiente per questa quotazione. Annulla",
  ["not enough gold on this character: you need %s"] = "oro insufficiente su questo personaggio: ti servono %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "non restano abbastanza unità per quella quantità, ricontrollo di ciò che resta...",
  ["not ready to cancel"] = "non ancora pronto per l'annullamento",
  ["not ready to post"] = "non ancora pronto per la vendita",
  ["nothing listed"] = "niente in vendita",
  ["nothing listed: posts at your price"] = "niente in vendita: va in vendita al tuo prezzo",
  ["of %d"] = "di %d",
  ["off"] = "disattivo",
  ["oldest units sell first"] = "le unità più vecchie si vendono per prime",
  ["on"] = "attivo",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "apri la casa d'aste una volta perché GoldCap sappia come si vendono",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "oppure incolla una stringa da goldcap.gg con /goldcap import.",
  ["paid sale unresolved"] = "vendita incassata non risolta",
  ["placing bid..."] = "invio dell'offerta...",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "acquisto di merce precedente chiuso. Premi %s per ricontrollare il prezzo",
  ["price changed after you closed the buy window: nothing was bought"] =
    "il prezzo è cambiato dopo che hai chiuso la finestra di acquisto: non è stato comprato nulla",
  ["price confirmed. Click Buy to purchase"] = "prezzo confermato. Clicca Compra per comprare",
  ["price rose %.1fx, still safe. Confirm"] = "il prezzo è salito di %.1fx, ancora sicuro, conferma",
  ["price stands %d of %d"] = "il tuo prezzo: %d su %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "i prezzi caricati sono di %s (%s) ma stai giocando in %s, ogni sconto e profitto è misurato su un altro mercato",
  ["purchase canceled"] = "acquisto annullato",
  ["purchase complete"] = "acquisto completato",
  ["purchase identity unresolved"] = "identità dell'acquisto non risolta",
  ["purchase pending exact cost"] = "acquisto in attesa del costo esatto",
  ["purchase total unavailable. Check your mail"] =
    "totale dell'acquisto non disponibile. Controlla la cassetta postale",
  ["quote %s. Click Confirm to buy"] = "quotazione %s. Clicca Conferma per comprare",
  ["quote %ss ago"] = "quotazione di %ss fa",
  ["quote expired. Refresh to re-check the price"] =
    "quotazione scaduta. Premi Aggiorna per ricontrollare il prezzo",
  ["quote expires in %d s. Click Confirm to buy"] =
    "la quotazione scade tra %d s. Premi Conferma per comprare",
  ["re-checking what remains at a safe price..."] =
    "ricontrollo di ciò che resta a un prezzo sicuro...",
  ["recent sales (newest first):"] = "vendite recenti (dalla più nuova):",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "regione %s · inclusi: %d oggetti (%s), importati: %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "regione corretta su %d righe del registro; %d vendite riabbinate alle scorte",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "oggetto aggiunto a %d vendite registrate senza; %d riabbinate alle scorte",
  ["relisting now would lock in a loss or a stall. Hold"] =
    "rimettere in vendita adesso fisserebbe una perdita o uno stallo. Aspetta",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "eliminati %d registri di acquisto duplicati lasciati da un errore nella lettura della posta",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "%d unità non contano più come scorte: nessuno dei tuoi personaggi le ha ancora",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "eliminati %d registri di vendita duplicati lasciati da un errore nella lettura della posta",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "rimossi gli acquisti che un errore nella lettura della posta aveva assegnato all'oggetto sbagliato",
  ["sale name ambiguous"] = "nome della vendita ambiguo",
  ["sale proceeds pending"] = "ricavo della vendita in attesa",
  ["scanning auction house..."] = "scansione della casa d'aste...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "vende %s/giorno",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "sessione: %d colpi, %s spesi, ~%s di profitto stim.",
  ["sniped (listing changed on rescan)"] = "soffiato (la vendita è cambiata alla riscansione)",
  ["sniped for "] = "preso per ",
  ["stack not identified"] = "pila non identificata",
  ["starting full scan..."] = "avvio della scansione completa...",
  ["stopped watching %s"] = "ho smesso di sorvegliare %s",
  ["the Companion wrote prices this addon could not read:"] =
    "il Companion ha scritto prezzi che questo addon non è riuscito a leggere:",
  ["the auction house has not sent details for these yet"] =
    "la casa d'aste non ha ancora inviato i dettagli",
  ["the import failed (%s)"] = "l'importazione è fallita (%s)",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "per smaltire %d unità a %s vendite al giorno, con %s immobilizzato per tutto il tempo",
  ["unavailable"] = "non disponibile",
  ["under GoldCap's own floor of %s"] = "sotto la soglia di GoldCap, %s",
  ["unknown evidence"] = "prova sconosciuta",
  ["waiting for previous commodity purchase to settle"] =
    "in attesa che si chiuda l'acquisto di merce precedente",
  ["waiting for previous search result to settle"] =
    "in attesa del risultato di ricerca precedente",
  ["waiting..."] = "in attesa…",
  ["wall"] = "muro",
  ["wall %s at %s: match its price to sell first"] =
    "muro di %s a %s: metti il suo stesso prezzo per vendere prima",
  ["wall %s at %s behind you"] = "muro di %s a %s dietro di te",
  ["watching %s closely, re-checked every few seconds"] =
    "%s sorvegliato da vicino, ricontrollato ogni pochi secondi",
  ["worst case, selling all %d back into the price standing there now"] =
    "nel caso peggiore, rivendendo tutte e %d al prezzo esposto adesso",
  ["worth cancelling"] = "conviene annullare",
  ["would sell at a loss"] = "venderebbe in perdita",
  ["you have enough gold for this now. Check again"] = "ora hai oro a sufficienza. Clicca Verifica per ricontrollare",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "non hai ancora importato i prezzi del reame. Installa GoldCap Companion (/goldcap companion) o incolla una stringa da goldcap.gg (/goldcap import).",
  ["you take %d"] = "ne prendi %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "il tuo client di gioco non ha un font per questa lingua, il testo apparirà come quadrati vuoti",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "la tua importazione ha %d ore. I prezzi possono essere sbagliati. Incolla una stringa fresca da goldcap.gg (/goldcap import).",
  ["your price is above every level shown"] = "il tuo prezzo supera ogni livello",
  ["your scan, %s ago"] = "la tua scansione, %s fa",
  ["yours"] = "il tuo",
  ["yours ×%s"] = "tuoi ×%s",
  ["~%dd to reach you"] = "~%d g al tuo turno",
  ["~%dh to reach you"] = "~%d h al tuo turno",
  ["×%d in bags"] = "×%d nelle borse",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "×%d nelle tue borse · Vendi ne mette in vendita %d, la pila più grande",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "×%d nelle tue borse · nessuna pila che GoldCap possa identificare con esattezza",
  ["×%d in your bags, ready to list"] = "×%d nelle tue borse, pronti per la vendita",
  ["×%d listed"] = "×%d in vendita",
  ["×%d listed at %s each"] = "×%d in vendita a %s l'uno",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · comprato %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · creato %s · %s",
  ["- = nothing is checking this row right now"] =
    "- = nulla sta controllando questa riga in questo momento",
  ["… = a live check is queued for this row"] =
    "… = un controllo dal vivo è in coda per questa riga",
  ["no answer %ds ago, resting"] = "nessuna risposta %ds fa, in pausa",
  ["the last attempt is still settling, checking the price again..."] =
    "l'ultimo tentativo non è ancora concluso, ricontrollo del prezzo...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "In vendita al prezzo che hai fissato su goldcap.gg o meno (gruppo: %s)",
  ["AUTO · PAUSED: BUY WINDOW"] = "AUTO · IN PAUSA: FINESTRA D'ACQUISTO",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "In pausa finché è aperta una finestra d'acquisto. Compra o chiudila e Auto riprende.",
  ["AUTO · PAUSED: YOUR SEARCH"] = "AUTO · IN PAUSA: LA TUA RICERCA",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "In pausa mentre scrivi nella ricerca della casa d'aste. Riprende qualche secondo dopo che la lasci.",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "AUTO · IN PAUSA: POSTA APERTA",
  ["AUTO · PAUSED: OTHER TAB"] = "AUTO · IN PAUSA: ALTRA SCHEDA",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "In pausa finché è aperta un'altra scheda della casa d'aste: Vendi, Aste o quella di un altro addon, come Selling di Auctionator. Una scansione sostituirebbe ciò che quella scheda mostra. Clicca Compra o la scheda GoldCap in fondo alla casa d'aste e Auto riprende.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "La scansione parte quando lasci la scheda: Compra o GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "In pausa finché la cassetta della posta è aperta. Chiudila e Auto riprende.",
  ["AUTO · PAUSED: SELL TAB"] = "AUTO · IN PAUSA: SCHEDA VENDI",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "In pausa finché la scheda Vendi è aperta: prezza le tue borse con la stessa ricerca. Torna alle offerte e Auto riprende.",
  ["AUTO · PAUSED: BUY TAB"] = "AUTO · IN PAUSA: SCHEDA BUY",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "In pausa finché la scheda BUY è aperta: cerca i prezzi con la stessa ricerca. Torna alle offerte e Auto riprende.",
  ["AUTO · WAITING FOR YOU"] = "AUTO · TI ASPETTA",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "Aspetta mentre metti all'asta, compri o sfogli nei pannelli della casa d'aste. Parte appena smetti.",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "AUTO · ATTESA: LA TUA RICERCA ALL'ASTA",
  ["AUTO · WAITING: ANOTHER ADDON"] = "AUTO · ATTESA: UN ALTRO ADDON",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "Attende perché una scansione non sostituisca i risultati della tua ricerca nell'elenco d'acquisto della casa d'aste. Clicca AUTO o SCANSIONA e riprende.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Attende mentre un altro addon cerca nella casa d'aste, come la scansione di Auctionator, per non interrompere la sua ricerca. Auto riprende da solo pochi secondi dopo la fine.",
  ["Market %s · unverified until a live Check"] =
    "Mercato %s · non verificato fino a un controllo dal vivo",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "dati dell'intero mercato: %d merci, %d con dati di vendita, %d oggetti del reame (età %s, %d KB)",
  ["whole-market data not in use: %s"] = "dati dell'intero mercato non in uso: %s",
  ["it is %s old, and the prices you imported are newer"] =
    "sono vecchi di %s e i prezzi che hai importato sono più recenti",
  ["it is for another region than the prices loaded"] = "sono di una regione diversa da quella dei prezzi caricati",
  ["its date cannot be right. Check this computer's clock"] =
    "la loro data non può essere giusta. Controlla l'orologio di questo computer",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "sono stati messi da parte quando in questa sessione sono stati caricati altri prezzi. /reload per usarli di nuovo",
  ["On the AH now"] = "All'asta adesso",
  ["Cheapest"] = "Il più economico",
  ["%s listed · %d min ago"] = "%s in vendita · %d min fa",
  ["%s listed · just now"] = "%s in vendita · proprio ora",
  ["it could not be read (%s)"] = "non è stato possibile leggerli (%s)",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "sono di una regione che questa versione di GoldCap non conosce. Aggiorna l'addon",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "sono in un formato che questa versione di GoldCap non sa leggere. Aggiorna l'addon",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "sono più grandi di quanto questa versione di GoldCap possa leggere. Aggiorna l'addon",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "il Companion li ha salvati vuoti. Lascialo sincronizzare e poi fai /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "il Companion li ha salvati senza prezzi. Lascialo sincronizzare e poi fai /reload",
  ["Scanning the auction house…"] = "Scansione della casa d'aste…",
  ["do not close the auction house"] = "non chiudere la casa d'aste",
  ["%s lots scanned and saved"] = "%s lotti scansionati e salvati",
  ["%s items scanned and saved"] = "%s oggetti scansionati e salvati",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "La scansione completa è in ricarica (%d min rimanenti). Nel frattempo si scansiona sfogliando",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "La casa d'aste non ha risposto alla scansione completa. Si scansiona sfogliando invece",
  ["reading the auction house: %s of %s lots"] = "lettura della casa d'aste: %s di %s lotti",
  ["receiving the auction house list: %s lots so far"] = "ricezione dell'elenco della casa d'aste: %s lotti finora",
  ["The scan found nothing to save"] = "La scansione non ha trovato nulla da salvare",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "Scansiona l'intera casa d'aste per i prezzi: una lista completa al massimo ogni 15 minuti, sfogliando nel frattempo. GoldCap scansiona anche quando apri la casa d'aste.",
  ["Next full list in %d min."] =
    "Prossima lista completa tra %d min.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "La prossima lista completa è pronta: premi SCANSIONA, oppure AUTO la richiede da solo.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "Le tue borse: %s dal venditore, %s all'asta dopo la commissione",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "Il pulsante VENDI della scheda Vendi elenca tutto ciò che vale più di quanto paga un venditore, un clic alla volta.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "Le tue borse: %s dal venditore. Scansiona la casa d'aste per vedere quanto renderebbero lì.",
  ["a vendor pays more: sell it there"] =
    "un venditore paga di più: vendilo lì",
  ["vendor pays more"] =
    "il venditore paga di più",
  ["Below vendor"] =
    "Sotto PNG",
  ["Under market"] =
    "Sotto merc.",
  ["stress exit, %s each"] = "uscita d'emergenza, %s l'uno",
  ["sold at the AH value, %s"] = "venduto al valore d'asta, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "Venduti al valore d'asta di %s, i %d rendono %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "Se va venduto subito, un rame sotto la prossima inserzione a %s: %s.",
  ["STRESS EXIT"] = "USCITA D'EMERGENZA",
  ["This visit"] = "Questa visita",
  ["Bought: %d, spent: %s"] = "Comprati: %d, speso: %s",
  ["What they should make once sold: %s"] = "Quanto dovrebbero rendere una volta venduti: %s",
  ["1 buy"] = "1 acquisto",
  ["%d buys"] = "%d acquisti",
  ["profit once all of it sells"] = "profitto a vendita completata",
  ["deals sniped"] = "affari comprati",
  ["spent"] = "speso",
  ["return"] = "rendimento",
  ["Best finds"] = "Migliori affari",
  ["bought for %s"] = "comprato per %s",
  ["bought %d for %s"] = "%d comprati per %s",
  ["Click for your best finds."] = "Clicca per vedere i tuoi migliori affari.",
  ["Not looking for deals"] = "Non cerca occasioni",
  ["Press AUTO to start"] = "Premi AUTO per iniziare",
  ["Waiting for you to buy, %s s"] = "In attesa del tuo acquisto, %s s",
  ["Waiting for you, %s s"] = "Ti aspetta, %s s",
  ["Waiting, %s s"] = "In attesa, %s s",
  ["Scanning the auction house"] = "Scansiona la casa d'aste",
  ["Looking for new listings"] = "Cerca nuove inserzioni",
  ["Looking through pets"] = "Scorre le mascotte",
  ["Looking through armor"] = "Scorre le armature",
  ["Looking through weapons"] = "Scorre le armi",
  ["Next check in %s s"] = "Prossimo controllo tra %s s",
  ["Checking %s items"] = "Controlla %s oggetti",
  ["Looking through the auction house"] = "Scorre la casa d'aste",
  ["Looking for deals"] = "Cerca occasioni",
  ["No deals"] = "Nessuna occasione",
  ["1 deal"] = "1 occasione",
  ["%s in the last 5 min"] = "%s negli ultimi 5 min",
  ["%s in 5 min"] = "%s in 5 min",
  ["AUTO in the last 5 minutes"] = "AUTO negli ultimi 5 minuti",
  ["Looked cheap"] = "Sembrava economico",
  ["Checked at the auctioneer"] = "Controllato dal banditore",
  ["Worth buying"] = "Vale l'acquisto",
  ["A full scan is running."] = "È in corso una scansione completa.",
  ["The next full scan is in %s min."] = "La prossima scansione completa è tra %s min.",
  ["A full scan can start now."] = "Una scansione completa può partire ora.",
  ["Searching"] = "Cerca",
  ["Scanning"] = "Scansione",
  ["ALL ON GOLDCAP.GG"] = "TUTTO SU GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "compra a %s o meno, il mercante paga %s",
  ["buy at %s or less, AH value %s"] = "compra a %s o meno, valore all'asta %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "Compra a %s o meno: un venditore paga %s a unità. Questo acquisto rende %s.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "Compra a %s o meno: il valore d'asta, cioè quanto chiede il decimo più economico delle unità elencate, è %s. La velocità di rivendita è sconosciuta, quindi è più rischioso di un affare col venditore. Questo acquisto rende circa %s dopo la commissione del 5%% e la cauzione.",
  ["under the vendor price. Click Buy to purchase"] =
    "sotto il prezzo del venditore. Clicca Compra per acquistare",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "molto sotto il mercato, velocità di rivendita sconosciuta. Clicca Compra per acquistare",
  ["No deals in your last scan."] =
    "Nessun affare nella tua ultima scansione.",
  ["Full scan of the auction house…"] = "Scansione completa della casa d'aste…",
  ["Deals appear as soon as the scan finds them."] =
    "Le occasioni compaiono appena la scansione le trova.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap cerca oggetti in vendita a meno di quanto valgono. SCANSIONA scansiona di nuovo.",
  ["No scan of this auction house yet."] =
    "Ancora nessuna scansione di questa casa d'aste.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "GoldCap scansiona quando apri la casa d'aste; SCANSIONA su questa bacheca scansiona di nuovo.",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "In WoW: Forever i prezzi di GoldCap provengono dalle tue scansioni della casa d'aste.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "Apri la casa d'aste e GoldCap la scansiona per te; SCANSIONA nella scheda Offerte scansiona di nuovo.",
  ["%ds"] = "%d s",
  ["%dm"] = "%d min",
  ["%dh"] = "%d h",
  ["%dd"] = "%d g",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 scanner, %s fa",
  ["%d scanners, %s ago"] = "%d scanner, %s fa",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "rivendita al valore d'asta delle scansioni dei giocatori, %s l'una, meno 5%% e cauzione; velocità ignota",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "rivendita al prezzo delle vendite recenti, %s l'una, meno 5%% e cauzione; circa %s vendite al giorno",
  ["Shared with goldcap.gg on your next /reload"] = "Condiviso con goldcap.gg al prossimo /reload",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "Le tue scansioni restano su questo computer. Il GoldCap Companion le condivide con goldcap.gg e riporta i prezzi di tutti.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "Il GoldCap Companion condivide le tue scansioni con goldcap.gg dopo ogni /reload e riporta i prezzi di tutti.",
  ["You opened %s: its first %s prices are yours."] =
    "Hai aperto %s: i primi %s prezzi sono tuoi.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "La tua scansione ha aggiornato %s prezzi su %s. %s di questi non li aveva nessun altro nelle ultime 24 ore.",
  ["Your scan updated %s prices on %s."] =
    "La tua scansione ha aggiornato %s prezzi su %s.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d su %d con un costo",
  ["%d sales, after the cut"] = "%d vendite, dopo la commissione",
  ["1 sale, after the cut"] = "1 vendita, dopo la commissione",
  ["set cost"] = "imposta costo",
  ["RECEIPT"] = "RICEVUTA",
  ["AGAINST TODAY'S MARKET"] = "RISPETTO AL MERCATO DI OGGI",
  ["FINISH THIS SALE"] = "COMPLETA QUESTA VENDITA",
  ["%d sold at %s"] = "%d venduti a %s",
  ["Auction house"] = "Casa d'aste",
  ["Auction house, 5%"] = "Casa d'aste, 5%",
  ["%d%% above"] = "%d%% sopra",
  ["%d%% under"] = "%d%% sotto",
  ["at the market"] = "a prezzo di mercato",
  ["you %s"] = "tu %s",
  ["Paid each"] = "Pagato al pezzo",
  ["SAVE"] = "SALVA",
  ["%d MORE IN BAGS · SELL"] = "ALTRI %d NELLE BORSE · SELL",
  ["1 MORE IN BAGS · SELL"] = "ANCORA 1 NELLE BORSE · SELL",
  ["sold today at %s"] = "venduto oggi alle %s",
  ["sold %s at %s"] = "venduto il %s alle %s",
  ["sold, the money is in your mail"] = "venduto, il denaro è nella posta",
  ["This sale could not be matched to its stock."] = "Impossibile collegare questa vendita alle sue scorte.",
  ["%d DAYS"] = "%d GIORNI",
  ["TODAY"] = "OGGI",
  ["YESTERDAY"] = "IERI",
  ["SUN"] = "DOM",
  ["MON"] = "LUN",
  ["TUE"] = "MAR",
  ["WED"] = "MER",
  ["THU"] = "GIO",
  ["FRI"] = "VEN",
  ["SAT"] = "SAB",
  ["YOU GOT"] = "RICEVUTO",
  ["%d here · all on goldcap.gg"] = "%d qui · tutte su goldcap.gg",
  ["cost known for %d of %d"] = "costo noto per %d su %d",
  ["%s of %s"] = "%s su %s",
  ["%s · gold %s, bags %s"] = "%s · oro %s, borse %s",
  ["set the riding cost: %s"] = "imposta il costo della cavalcatura: %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d GIORNI",
  ["profit · synced %s ago"] = "profitto · sinc. %s fa",
  ["after the AH cut · synced %s ago"] = "dopo la commissione · sinc. %s fa",
  ["BEST SALE"] = "VENDITA MIGLIORE",
  ["%s profit"] = "%s di profitto",
  ["no sale with a known profit yet"] = "ancora nessuna vendita con profitto noto",
  ["OPEN SELL"] = "APRI SELL",
  ["Find an item"] = "Cerca un oggetto",
  ["JUST SOLD"] = "APPENA VENDUTO",
  ["reaches goldcap.gg on /reload or logout"] = "arriva su goldcap.gg con /reload o al logout",
  ["ON GOLDCAP.GG"] = "SU GOLDCAP.GG",
  ["latest %d of %d · the rest on goldcap.gg"] = "ultime %d di %d · il resto su goldcap.gg",
  ["last %d days"] = "ultimi %d giorni",
  ["%d sales · %s"] = "%d vendite · %s",
  ["1 sale · %s"] = "1 vendita · %s",
  ["You got"] = "Ricevuto",
  ["You paid (%s)"] = "Hai pagato (%s)",
  ["Sniper"] = "Sniper",
  ["BUY list"] = "lista BUY",
  ["set by you"] = "inserito da te",
  ["the auction house"] = "la casa d'aste",
  ["crafted"] = "creato",
  ["The profit is worked out once the money arrives."] = "Il profitto si calcola quando arriva il denaro.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap non ha mai visto questo acquisto, quindi non c'è profitto da mostrare. Indica quanto ti è costato in SELL.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "Le tue vendite compaiono qui quando apri una cassetta delle lettere con GoldCap caricato.",
  ["List something in SELL first."] = "Prima metti in vendita qualcosa in SELL.",
  ["No sales match “%s” today."] = "Oggi nessuna vendita corrisponde a «%s».",
  ["No sales match “%s” in these %d days."] = "Nessuna vendita corrisponde a «%s» in questi %d giorni.",
  ["No sales today."] = "Nessuna vendita oggi.",
  ["No sales in these %d days."] = "Nessuna vendita in questi %d giorni.",
  ["▲%d%% over the alert target"] = "▲%d%% sopra l'obiettivo dell'avviso",
  ["▲%d%% over usual"] = "▲%d%% sopra il solito",
  ["▲%d%% over your cap"] = "▲%d%% sopra il tuo tetto",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap: la ricompensa nella cornice dorata è quella che vale di più alla casa d'aste (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "1 oggetto nelle tue borse vale di più alla casa d'aste (+%s). Tienilo per l'asta.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "%d oggetti nelle tue borse valgono di più alla casa d'aste (+%s). Tienili per l'asta.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "COMPRA UNO · %s",
  ["not enough gold"] = "oro insufficiente",
  ["set a cap first"] = "prima imposta un tetto",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d lotti",
  ["%s · 1 lot"] = "%s · 1 lotto",
  ["%s · over your cap"] = "%s · oltre il tuo tetto",
  ["no cap for this item. Right-click the line to set one"] =
    "nessun tetto per questo oggetto. Clic destro sulla riga per impostarlo",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "COMPRA %d · %s",
  ["BUY · %s"] = "COMPRA · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "Oggetto non trovato. Fai Maiusc+clic su di esso, o scrivi il suo ID oggetto.",
  ["Item to add"] = "Oggetto da aggiungere",
  ["Make a list once, buy it here at or under your price."] =
    "Crea una lista una volta, compra qui al tuo prezzo o meno.",
  ["Remove from the list"] = "Togli dalla lista",
  ["or plan a whole profession on goldcap.gg"] =
    "oppure pianifica un'intera professione su goldcap.gg",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "NASCONDI DETTAGLI ▲",
  ["SHOW DETAILS ▼"] = "MOSTRA DETTAGLI ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] = "piano aggiornato su goldcap.gg · +%d -%d righe",
  ["~ goldcap.gg market value, no live quote yet"] =
    "~ valore di mercato goldcap.gg, ancora nessuna quotazione dal vivo",
  ["→ needs price"] = "→ serve il prezzo",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "Il gioco non ha ancora caricato %d oggetti, che sono stati esclusi. Esporta di nuovo tra un momento.",
  ["%s and %d more"] = "%s e altri %d",
  ["+ New"] = "+ Nuova",
  ["Add to favourites"] = "Aggiungi ai preferiti",
  ["Added %d items to %s."] = "Aggiunti %d oggetti a %s.",
  ["%s (%d versions)"] = "%s (%d versioni)",
  ["Added %d× %s to %s."] = "Aggiunti %d× %s a %s.",
  ["Added %d× %s to a new list, %s."] = "Aggiunti %d× %s a una nuova lista, %s.",
  ["Copy as a TSM item list"] = "Copia come lista di oggetti TSM",
  ["Copy for Auctionator"] = "Copia per Auctionator",
  ["Delete"] = "Elimina",
  ["Delete %s? This cannot be undone."] = "Eliminare %s? Non si può annullare.",
  ["Delete this list…"] = "Elimina questa lista…",
  ["Export"] = "Esporta",
  ["From goldcap.gg: rename or remove it there"] = "Da goldcap.gg: rinominala o rimuovila lì",
  ["GoldCap: Import a list"] = "GoldCap: Importa una lista",
  ["Import a list…"] = "Importa una lista…",
  ["One list per subgroup"] = "Una lista per sottogruppo",
  ["Import into this list…"] = "Importa in questa lista…",
  ["Imported %s with %d items."] = "Importata %s con %d oggetti.",
  ["List %d"] = "Lista %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "Le liste arrivano da goldcap.gg tramite il Companion, oppure creane una qui con + Nuova.",
  ["Lists: click to switch, make, import or export one"] =
    "Liste: clicca per cambiare, crearne, importarne o esportarne una",
  ["Move down"] = "Sposta giù",
  ["Move up"] = "Sposta su",
  ["Name this list"] = "Nome della lista",
  ["New list"] = "Nuova lista",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "Incolla una lista di goldcap.gg, TSM o Auctionator e premi Importa.",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "Incolla una lista di goldcap.gg, TSM o Auctionator e premi Importa. I suoi oggetti vengono aggiunti a %s.",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Premi Ctrl+C per copiare, poi importala nella scheda Acquista di Auctionator.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] =
    "Premi Ctrl+C per copiare, poi importala in un gruppo TSM.",
  ["Remove from favourites"] = "Togli dai preferiti",
  ["Rename…"] = "Rinomina…",
  ["Save"] = "Salva",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "Il gioco non è riuscito a capire quali oggetti siano: %s. Aggiungili invece con Maiusc+clic nella casella degli oggetti.",
  ["There are no items in this list."] = "Questa lista non contiene oggetti.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "Questa è l'esportazione compressa dei gruppi di TSM, che solo TSM sa decomprimere. Incollala su goldcap.gg/list, premi lì «Copia come gruppo TSM» e incolla qui il risultato.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "GoldCap non riesce a leggere questa lista. Incolla una lista di goldcap.gg, TSM o Auctionator.",
  ["in game"] = "in gioco",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "I reagenti del mercante della lista. Premi Ctrl+C per copiare la lista.",
  ["Vendor list"] = "Lista del mercante",
  ["run imported: %s (%d lines)"] = "lista importata: %s (%d righe)",
  ["the run string is not valid"] = "la stringa della lista non è valida",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "prossimo acquisto: %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "Aggiungi",
  ["Added %d items to a new list, %s."] = "Aggiunti %d oggetti a una nuova lista, %s.",
  ["Clear"] = "Cancella",
  ["Could not read: %s."] = "Non leggibile: %s.",
  ["Items to add: %d (%s)"] = "Da aggiungere: %d (%s)",
  ["Recent:"] = "Recenti:",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Maiusc+clic sugli oggetti, scrivi un nome o un ID oggetto con x e la quantità: 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "DISPONIBILI",
  ["Back to %s"] = "Torna a %s",
  ["Click to buy it here. Right-click to add it to a list."] =
    "Clicca per comprarlo qui. Clic destro per aggiungerlo a una lista.",
  ["Close search"] = "Chiudi la ricerca",
  ["How many"] = "Quanti",
  ["Loading more results…"] = "Caricamento di altri risultati…",
  ["More results"] = "Altri risultati",
  ["Nothing on sale for “%s”."] = "Niente in vendita per «%s».",
  ["On sale for “%s”: %d"] = "In vendita per «%s»: %d",
  ["Open the auction house to search what's on sale."] =
    "Apri la casa d'aste per cercare ciò che è in vendita.",
  ["PRICE FROM"] = "PREZZO DA",
  ["Search again"] = "Cerca di nuovo",
  ["Searching the auction house for “%s”…"] = "Ricerca di «%s» nella casa d'aste…",
  ["The auction house did not answer. Search again."] =
    "La casa d'aste non ha risposto. Cerca di nuovo.",
  ["Waiting for the auction house…"] = "In attesa della casa d'aste…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "questa ricetta trasforma un ingrediente in più oggetti diversi (prospezione, frantumazione, macinazione), quindi non ha un costo",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d: nessun acquisto trovato, né qui né sugli altri tuoi personaggi",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d: ne sono stati comprati solo %d, per il resto non c'è un prezzo",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d: ottenuto con prospezione, frantumazione o macinazione, non comprato",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d: comprato in varianti diverse, quindi non è chiaro quale sia stata usata",
  ["%s: %d at the vendor price, %s each"] =
    "%s: %d al prezzo del venditore, %s ciascuno",
  ["%s: priced from another character's purchases"] =
    "%s: valutato in base agli acquisti di un altro personaggio",
  ["%s: %d at the market price, %s each"] =
    "%s: %d al prezzo di mercato, %s l'uno",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "Parte di questo costo è una stima: i reagenti che non hai comprato sono contati al loro prezzo attuale alla casa d'aste",
  ["Vendor"] =
    "Venditore",
  ["SELLING %d"] = "IN VENDITA %d",
  ["NOT SELLING %d"] = "NON IN VENDITA %d",
  ["POST lists these"] = "VENDI li mette in vendita",
  ["Tick one to have POST list it."] = "Spunta un oggetto perché VENDI lo metta in vendita.",
  ["Selling"] = "In vendita",
  ["Not selling"] = "Non in vendita",
  ["POST lists it, and so does the key for posting the next item."] = "VENDI lo mette in vendita, e così il tasto per l'oggetto successivo.",
  ["POST passes it by. Click the item to post it from the bar below."] = "VENDI lo salta. Clicca sull'oggetto per venderlo dalla barra in basso.",
  ["Marked for you: you bought it on DEALS."] = "Segnato per te: l'hai comprato in DEALS.",
  ["Click to change."] = "Clicca per cambiare.",
  ["Done for this visit"] = "Fatto per questa visita",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "VENDI lo salta finché non chiudi la casa d'aste. Clicca perché VENDI lo metta di nuovo in vendita.",
  ["Mark what to sell with the circle"] = "Segna con il cerchio cosa vuoi vendere",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "Quanto ti rende tutto ciò che VENDI mette in vendita se si vende a questi prezzi, dopo il 5% di commissione della casa d'aste.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "Quanto ti rendono le tue aste se si vendono tutte, dopo il 5% di commissione della casa d'aste.",
  ["HOW MANY"] = "QUANTITÀ",
  ["MAX"] = "MAX",
  ["skipped"] = "saltato",
  ["posted"] = "in vendita",
  ["POST"] = "VENDI",
  ["SKIP"] = "SALTA",
  ["then %s"] = "poi %s",
  ["need %d"] = "servono %d",
  ["need %d · have %d"] = "servono %d · hai %d",
  ["cap %s"] = "tetto %s",
  ["no cap"] = "nessun tetto",
  ["%s under your cap"] = "%s sotto il tetto",
  ["at your cap"] = "proprio al tetto",
  ["for %d"] = "per %d",
  ["goes into %s"] = "per %s",
  ["market price"] = "prezzo di mercato",
  ["craft %d× (%d per craft)"] = "crea %d× (%d per creazione)",
  ["%s spent"] = "%s spesi",
  ["No list yet"] = "Ancora nessuna lista",
  ["Add to %s"] = "Aggiungi a %s",
  ["Add to a new list"] = "Aggiungi a una nuova lista",
  ["Add %d to a list"] = "Aggiungi %d a una lista",
  ["Checking %d gear, pets and recipes…"] = "Controllo di equipaggiamento, mascotte e ricette (%d)…",
  ["Deals appear here as the auction house answers."] = "Le occasioni compaiono qui man mano che la casa d'aste risponde.",
  ["checking items %d of %d"] = "controllo oggetti %d di %d",
  ["deals %s · watching %d items"] = "occasioni %s · %d oggetti osservati",
  ["Flips"] = "Rivendita",
  ["Rare finds"] = "Rarità",
  ["No flips on this realm right now"] = "Ora non c'è nulla da rivendere su questo reame",
  ["No rare finds on this realm right now"] = "Ora non ci sono rarità su questo reame",
  ["Nothing here you lack"] = "Qui non ti manca nulla",
  ["Only what I lack"] = "Solo ciò che mi manca",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "Mostra solo ciò che il tuo account non ha ancora collezionato: aspetti, mascotte, giocattoli e cavalcature, e ricette che questo personaggio non conosce.",
  ["Not collected"] = "Non collezionato",
  ["Not known by this character"] = "Non conosciuto da questo personaggio",
  ["Appearance known"] = "Aspetto conosciuto",
  ["Cheapest of %d realms"] = "Il più economico di %d reami",
  ["Among the cheapest 10%% of %d realms"] = "Tra il 10%% più economico di %d reami",
  ["Cheaper than 3 in 4 of %d realms"] = "Più economico di 3 reami su 4 (su %d)",
  ["Sold %d times in 30 days"] = "Venduto %d volte in 30 giorni",
  ["Sold once in 30 days"] = "Venduto una volta in 30 giorni",
  ["last for %s %s"] = "l'ultima a %s %s",
  ["%d days ago"] = "%d giorni fa",
  ["1 day ago"] = "1 giorno fa",
  ["%d hours ago"] = "%d ore fa",
  ["1 hour ago"] = "1 ora fa",
  ["less than an hour ago"] = "meno di un'ora fa",
  ["No sale seen in 30 days"] = "Nessuna vendita vista in 30 giorni",
  ["Sold %d times in 7 days on %d realms"] = "Venduto %d volte in 7 giorni su %d reami",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "Rarità: si vende poco, quindi GoldCap non le dà un prezzo",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "Benvenuto in GoldCap",
  ["Your GoldCap prices"] = "I tuoi prezzi GoldCap",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap mostra i suoi prezzi nel tooltip degli oggetti. Alla casa d'aste, la scheda GoldCap ha:",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "Trova gli oggetti in vendita sotto il prezzo a cui di solito si vendono e controlla ciascuno prima che tu compri.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "Trova gli oggetti in vendita sotto il prezzo che paga un mercante, o molto sotto il loro prezzo abituale.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "Dà un prezzo a tutto ciò che hai nelle borse. VENDI lo mette in vendita, un oggetto per clic.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "Ciò che hai venduto e il profitto di ogni vendita di cui GoldCap conosce il prezzo d'acquisto.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "Liste della spesa per l'artigianato: compra ogni oggetto fino al prezzo che imposti.",
  ["No prices for your region yet"] = "Ancora nessun prezzo per la tua regione",
  ["Only the prices GoldCap came with, from %s ago"] = "Solo i prezzi inclusi in GoldCap, di %s fa",
  ["Fresh prices from the Companion, %s ago"] = "Prezzi aggiornati da Companion, %s fa",
  ["The Companion last sent prices %s ago"] = "Companion ha inviato prezzi l'ultima volta %s fa",
  ["You pasted these prices %s ago"] = "Hai incollato questi prezzi %s fa",
  ["The Companion's prices could not be read"] = "Non è stato possibile leggere i prezzi di Companion",
  ["Everyone's prices are in, from %s ago"] = "Ci sono i prezzi di tutti i giocatori, di %s fa",
  ["The GoldCap Companion brought another auction house's prices."] =
    "GoldCap Companion ha portato i prezzi di un'altra casa d'aste.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "Per avere quelli di questa, lascia finire una scansione qui, scrivi /reload, aspetta una decina di secondi e scrivi di nuovo /reload.",
  ["No prices from other players for this auction house yet"] =
    "Ancora nessun prezzo di altri giocatori per questa casa d'aste",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "Nessun prezzo aggiornato per il tuo reame, quindi DEALS non trova affari. GoldCap Companion li porta e li tiene aggiornati: %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "I prezzi che hai incollato hanno %s. GoldCap Companion ne recupera di aggiornati ogni 30 minuti e porta i tuoi gruppi da goldcap.gg: %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion non invia prezzi da %s. Controlla che sia in esecuzione, la sua icona è accanto all'orologio: %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Impossibile leggere ciò che ha scritto il Companion. Aggiorna GoldCap e GoldCap Companion: %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion aggiunge alle tue scansioni quelle di tutti i giocatori GoldCap in questa casa d'aste, per più oggetti con un prezzo e prezzi più recenti: %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "Non ci sono ancora prezzi di altri giocatori per questa casa d'aste. Se GoldCap Companion non è in esecuzione, avvialo: %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "Nessuno condivide una scansione di questa casa d'aste da %s",
  ["Prices from your own scans only"] = "Prezzi solo dalle tue scansioni",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "Questi prezzi sono arrivati con GoldCap e cambiano solo quando GoldCap stesso si aggiorna. DEALS ha bisogno di prezzi aggiornati del tuo reame per trovare qualcosa, quindi fino ad allora non trova alcun affare.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "GoldCap non include prezzi per la tua regione, quindi DEALS non trova affari finché GoldCap Companion non li porta.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "I nuovi prezzi arrivano a GoldCap a ogni accesso o con /reload.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS e tutti i prezzi si basano su ciò che ha inviato per ultimo. Controlla che GoldCap Companion sia in esecuzione (la sua icona è accanto all'orologio), poi scrivi /reload.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Un testo incollato diventa vecchio in un giorno. GoldCap Companion recupera prezzi aggiornati per te ogni 30 minuti.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Con prezzi così vecchi, DEALS può mostrare affari che non ci sono più. GoldCap Companion recupera prezzi aggiornati per te ogni 30 minuti.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap non è riuscito a leggere ciò che ha scritto Companion (%s). Aggiorna GoldCap e GoldCap Companion, poi scrivi /reload.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "Le tue scansioni e quelle di tutti gli altri giocatori GoldCap vengono unite: per ogni oggetto vince il prezzo più recente.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "Le tue scansioni funzionano ancora. Controlla che GoldCap Companion sia in esecuzione (la sua icona è accanto all'orologio), poi scrivi /reload.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "Nel frattempo le tue scansioni funzionano. Se GoldCap Companion non è in esecuzione, avvialo e scrivi /reload.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion è in esecuzione e porta ogni scansione di questa casa d'aste condivisa dai giocatori GoldCap, ma di recente non ne è arrivata nessuna. Le tue scansioni funzionano ancora.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap conosce solo ciò che le tue scansioni di questa casa d'aste hanno trovato. Con GoldCap Companion ricevi anche le scansioni di tutti i giocatori GoldCap di qui: più oggetti con un prezzo e prezzi più recenti.",
  ["Get GoldCap Companion"] = "Scarica GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "Una piccola app gratuita per Windows, macOS e Linux. Recupera i prezzi del tuo reame ogni 30 minuti, senza bisogno di un account. Il suo codice è aperto su GitHub.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "Una piccola app gratuita per Windows, macOS e Linux. Ogni 30 minuti porta i prezzi che ogni giocatore GoldCap ha scansionato nella tua casa d'aste, senza bisogno di un account. Il suo codice è aperto su GitHub.",
  ["1. Copy this link (%s) and open it in your browser:"] = "1. Copia questo link (%s) e aprilo nel browser:",
  ["2. Install GoldCap Companion and start it."] = "2. Installa GoldCap Companion e avvialo.",
  ["3. Back in the game, type /reload."] = "3. Tornato in gioco, scrivi /reload.",
  ["Not installed on this computer? It is here:"] = "Non è installato su questo computer? Eccolo qui:",
  ["The latest version is here:"] = "L'ultima versione è qui:",
  ["/gc companion opens this window again."] = "/gc companion riapre questa finestra.",
  ["Got it"] = "Ho capito",
  ["Don't remind me"] = "Non ricordarmelo",
  ["sells within a day"] = "si vende entro un giorno",
  ["sells in about 1 day"] = "si vende in circa 1 giorno",
  ["sells in about %d days"] = "si vende in circa %d giorni",
  ["Sell here for %s, %s"] = "Vendilo qui a %s, %s",
  ["Sell on %s for %s, %s"] = "Vendilo su %s a %s, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "Rende di più su %s, dove non hai personaggi: %s, %s",
  ["Among the 5 cheapest of %d realms"] = "Tra i 5 più economici di %d reami",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "Il prezzo è verificato su quanto si è venduto nella regione. Dove si vende meglio è qui sotto.",
  ["Sell on"] = "Vendi su",
  ["Cheapest realms"] = "Reami economici",
  ["Better on"] = "Meglio su",
  ["under a day"] = "meno di un giorno",
  ["about 1 day"] = "circa 1 giorno",
  ["about %d days"] = "circa %d giorni",
  ["top 5 of %d"] = "top 5 su %d",
  ["this realm"] = "questo reame",
  ["Put in the Warband Bank"] = "Deposita nella banca della brigata",
  ["Take out to sell here"] = "Preleva per vendere qui",
  ["Can't be sold"] = "Non vendibile",
  ["Warbound until equipped: the auction house refuses it"] = "Vincolato alla brigata finché non viene equipaggiato: la casa d'aste lo rifiuta",
  ["here: %s, %s"] = "qui: %s, %s",
  ["for %s: %s, %s"] = "per %s: %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "Poi entra con un personaggio di quel reame e apri una banca: GoldCap ti dice cosa prelevare.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "Poi mettilo in vendita dalla scheda Vendi di GoldCap alla casa d'aste.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "In banca: quali oggetti da rivendere depositare nella banca della brigata per un altro tuo reame e quali prelevare e vendere qui. /gc route li elenca ovunque.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "Dove si vende ogni oggetto arriva con i dati di regione del Companion: ancora niente.",
  ["Nothing in your bags sells notably better on another of your realms."] = "Niente nelle tue borse si vende molto meglio su un altro tuo reame.",
  ["What to take out of the Warband Bank shows at a bank."] = "Cosa prelevare dalla banca della brigata si vede in banca.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "GRUPPO",
  ["Listed at or under the deal price of a group you follow (%s)"] = "In vendita al prezzo d'affare di un gruppo che segui o meno (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "1 alla volta",
  ["all you have"] = "tutto quello che hai",
  ["%d h"] = "%d h",
  ["not under %d%% of usual"] = "non sotto il %d%% del prezzo abituale",
  ["not under the cost to craft"] = "non sotto il costo di creazione",
  ["%d%% cheaper each time it comes back"] = "%d%% in meno ogni volta che torna",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "Gruppo che segui: %s",
  ["Marked for you: it is in a group you follow."] = "Segnato per te: è in un gruppo che segui.",
  ["under group floor"] = "sotto il minimo del gruppo",
  ["the market is under your group's floor. Type a price to post anyway"] = "il mercato è sotto il minimo del tuo gruppo. Scrivi un prezzo per mettere in vendita comunque",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "ribasso piccolo",
  ["relisting would go under your group's floor. Hold"] = "rimettere in vendita andrebbe sotto il minimo del tuo gruppo. Aspetta",
  ["undercut by less than your cancel setting. Hold"] = "ribasso inferiore alla tua impostazione di annullamento. Aspetta",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "Annullare %d lotti? Perdi %s di cauzioni. Una pressione per lotto, prima CONFERMA.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "Annullare %d lotti? Una pressione per lotto, prima CONFERMA.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "Annullare 1 lotto? Perdi la sua cauzione di %s. Premi CONFERMA.",
  ["Cancel 1 lot? Press CONFIRM."] = "Annullare 1 lotto? Premi CONFERMA.",
  ["CANCEL NEXT (%d)"] = "ANNULLA IL PROSSIMO (%d)",
  ["Press again to cancel the next lot"] = "Premi di nuovo per annullare il prossimo lotto",
  ["Stopped: 20 seconds without a press"] = "Interrotto: 20 secondi senza premere",
  ["Stop"] = "Ferma",
  ["Forget kept items"] = "Dimentica gli oggetti conservati",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "Vendi al mercante elenca gli oggetti non vincolati per cui un mercante paga quanto la casa d'aste dopo la sua commissione, giudicati solo con un prezzo della casa d'aste delle ultime 24 ore, mai con i prezzi inclusi nell'addon. Gli oggetti grigi restano al pulsante per vendere la spazzatura della finestra del mercante.",
  ["Sell to vendor"] = "Vendi al mercante",
  ["Sell %d for %s"] = "Vendi %d per %s",
  ["%d more after this"] = "%d in più dopo questa",
  ["Right click a line to keep that item."] = "Clic destro su una riga per tenere quell'oggetto.",
  ["Never sell this"] = "Non vendere mai",
  ["The game sells one stack per press here."] = "Il gioco qui vende una pila per pressione.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "%d pile vendute per %s. Il riacquisto tiene le ultime 12 vendite.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "1 pila venduta per %s. Il riacquisto tiene le ultime 12 vendite.",
  ["Reagents cost %s"] = "I reagenti costano %s",
  ["One craft sells for %s after the auction house cut"] = "Una creazione si vende a %s al netto della commissione della casa d'aste",
  ["Profit %s"] = "Profitto %s",
  ["No GoldCap price for %s"] = "Nessun prezzo GoldCap per %s",
  ["Worth crafting"] = "Conviene creare",
  ["Sells about %s a day"] = "Si vende circa %s volte al giorno",
  ["Slow seller"] = "Si vende lentamente",
  ["Reagents for one craft"] = "Reagenti per una creazione",
  ["Sold a day on your auction house"] = "Venduti al giorno nella tua casa d'aste",
  ["under one"] = "meno di uno",
  ["Profit a day if you sold them all"] = "Profitto al giorno se li vendi tutti",
  ["up to %s"] = "fino a %s",
  ["Deposit to post one"] = "Deposito per metterne uno in vendita",
  ["%s, back when it sells"] = "%s, restituito alla vendita",
  ["Click to open the recipe. Right-click to queue it."] = "Clic per aprire la ricetta. Clic destro per metterla in coda.",
  ["Not learned yet. Click to see the recipe."] = "Non ancora appresa. Clic per vedere la ricetta.",
  ["Unlearned recipes too"] = "Anche ricette non apprese",
  ["Not learned"] = "Non appresa",
  ["The profession window's own filter hides recipes you have not learned."] = "Il filtro della finestra della professione nasconde le ricette che non hai appreso.",
  ["Best profit a craft"] = "Miglior profitto per creazione",
  ["reagents at their cheapest quality"] = "reagenti alla qualità più economica",
  ["Costs %s, sells for %s"] = "Costa %s, si vende a %s",
  ["%d a craft. Costs %s, sells for %s"] = "%d per creazione. Costa %s, si vende a %s",
  ["about %s a day"] = "circa %s al giorno",
  ["Add one craft to the queue"] = "Aggiungi una creazione alla coda",
  ["Hide this panel"] = "Nascondi questo pannello",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "Il pulsante GoldCap sul bordo della finestra lo riporta. IMPOSTAZIONI, VISUALIZZAZIONE disattiva entrambi.",
  ["Note at vendors"] = "Nota dai mercanti",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "Mostra il pannello di GoldCap: Conviene creare e la coda di creazione.",
  ["1 more recipe makes no profit now."] = "Un'altra ricetta non dà profitto ora.",
  ["%d more recipes make no profit now."] = "Altre %d ricette non danno profitto ora.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "1 ricetta non ha un prezzo GoldCap per un reagente o per ciò che crea.",
  ["%d have no GoldCap price for a reagent or what they make."] = "%d ricette non hanno un prezzo GoldCap per un reagente o per ciò che creano.",
  ["No recipe here has a GoldCap price yet"] = "Nessuna ricetta qui ha ancora un prezzo GoldCap",
  ["No recipe here makes a profit now"] = "Nessuna ricetta qui dà profitto ora",
  ["This recipe"] = "Questa ricetta",
  ["In queue: %d"] = "In coda: %d",
  ["Restock to %d"] = "Rifornisci fino a %d",
  ["Reagents"] = "Reagenti",
  ["Sells for, after cut"] = "Vendita al netto della commissione",
  ["Profit a craft"] = "Profitto per creazione",
  ["Add to queue"] = "Aggiungi alla coda",
  ["Restock to"] = "Rifornisci fino a",
  ["How many crafts of %s?"] = "Quante volte creare %s?",
  ["Restock %s to how many? 0 takes it off the queue."] = "Rifornire %s fino a quanti? 0 lo toglie dalla coda.",
  ["Type a whole number"] = "Scrivi un numero intero",
  ["Queue"] = "Coda",
  ["%d to craft"] = "%d da creare",
  ["%d to craft. Reagents for %d now"] = "%d da creare. Reagenti per %d ora",
  ["Restock to %d: you hold %d, %d crafts"] = "Rifornisci fino a %d: ne hai %d, %d creazioni",
  ["Restock to %d: you hold %d, 1 craft"] = "Rifornisci fino a %d: ne hai %d, 1 creazione",
  ["%d crafted, %d to go"] = "%d creati, ne mancano %d",
  ["Crafting %d one after another. Moving stops it."] = "Crea %d uno dopo l'altro. Muoversi lo interrompe.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "Aste non ancora contate: apri la scheda Vendi di GoldCap alla casa d'aste",
  ["Remove from queue"] = "Togli dalla coda",
  ["The queue is empty. Add a recipe from This recipe."] = "La coda è vuota. Aggiungi una ricetta da «Questa ricetta».",
  ["Missing"] = "Manca",
  ["about %s to buy"] = "circa %s da comprare",
  ["%d have no price yet"] = "%d non hanno ancora un prezzo",
  ["1 has no price yet"] = "1 non ha ancora un prezzo",
  ["%d in your mailbox"] = "%d nella tua cassetta postale",
  ["about %s"] = "circa %s",
  ["%s is not sold on the auction house"] = "%s non si vende alla casa d'aste",
  ["Nothing is missing for the queue"] = "Non manca nulla per la coda",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "Niente da comprare. Ritira ciò che è nella tua cassetta postale prima di creare.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "Alcuni reagenti sono nella tua cassetta postale. Ritirali prima di creare.",
  ["Make a BUY list"] = "Crea lista BUY",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "La scheda BUY della casa d'aste compra ciò che manca, e la lista segue la coda.",
  ["Craft queue"] = "Coda di creazione",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "La lista BUY %s è pronta nella scheda BUY della casa d'aste",
  ["Currency %d"] = "Valuta %d",
  ["%d in bags, %d in the Warband Bank"] = "%d nelle borse, %d nella banca della brigata",
  ["Keep in bags: %d of each"] = "Tieni nelle borse: %d di ognuno",
  ["How many of each item in %s to keep in your bags?"] = "Quanti di ogni oggetto di %s tenere nelle borse?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "Resta nelle borse: %s ×%d, si può ancora rimborsare",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "Resta nelle borse: %s ×%d, la banca della brigata non lo accetta",
  ["%d in bags, %d in your bank"] = "%d nelle borse, %d nella tua banca",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "Resta nelle borse: %s ×%d, la tua banca non lo accetta",
  ["None of your groups' items are in your bags or this bank."] = "Nessun oggetto dei tuoi gruppi è nelle tue borse o in questa banca.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "Nessun oggetto dei tuoi gruppi è nelle tue borse o in questa banca. Alcuni sono in %s: sceglila in alto.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "Non segui ancora nessun gruppo. Seguine alcuni su goldcap.gg, in Gruppi, e GoldCap Companion li porta qui: cosa ha ognuno nelle tue borse e in questa banca, da depositare o ritirare con un clic.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "Tesoro",
  ["Bags %d free"] = "Borse: %d posti liberi",
  ["Bank %d free"] = "Banca: %d posti liberi",
  ["Your groups"] = "I tuoi gruppi",
  ["bags"] = "borse",
  ["bank"] = "banca",
  ["Store all"] = "Deposita tutto",
  ["Take all out"] = "Preleva tutto",
  ["Store"] = "Deposita",
  ["Take out"] = "Preleva",
  ["%s ×%d (%d left)"] = "%s ×%d (ne restano %d)",
  ["Nothing to move"] = "Niente da spostare",
  ["Gather"] = "Raccolta",
  ["Craft"] = "Creazione",
  ["Flip"] = "Rivendita",
  ["Stock"] = "Scorta",
  ["%d groups"] = "%d gruppi",
  ["%d more groups have nothing to move at this bank"] = "Altri %d gruppi non hanno niente da spostare in questa banca",
  ["1 more group has nothing to move at this bank"] = "1 altro gruppo non ha niente da spostare in questa banca",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "Da spostare %d",
  ["All %d"] = "Tutti %d",
  ["By value"] = "Per valore",
  ["By name"] = "Per nome",
  ["No group or item matches your search."] = "Nessun gruppo od oggetto corrisponde alla ricerca.",
  ["%d groups selected"] = "%d gruppi selezionati",
  ["1 group selected"] = "1 gruppo selezionato",
  ["Clear the selection"] = "Annulla la selezione",
  ["Moving to %s"] = "Spostamento nella %s",
  ["Moving to your bags"] = "Spostamento nelle borse",
  ["Tick groups to move several at once"] = "Spunta i gruppi per spostarne diversi insieme",
  ["Worth about %s"] = "Valore circa %s",
  ["Stop moving"] = "Interrompi lo spostamento",
  ["%d stacks into %s"] = "%d pile nella %s",
  ["1 stack into %s"] = "1 pila nella %s",
  ["%d stacks into your bags"] = "%d pile nelle borse",
  ["1 stack into your bags"] = "1 pila nelle borse",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", %d nascosti",
  ["Ready now"] = "Pronto ora",
  ["Prices are up"] = "Prezzi in rialzo",
  ["For your crafts"] = "Per le tue creazioni",
  ["Put away"] = "Metti via",
  ["%d items sell above your usual price"] = "%d oggetti si vendono sopra il tuo prezzo abituale",
  ["1 item sells above your usual price"] = "1 oggetto si vende sopra il tuo prezzo abituale",
  ["Nothing sells above your usual price now"] = "Ora niente si vende sopra il tuo prezzo abituale",
  ["Reagents for the %d crafts in your queue"] = "Reagenti per le %d creazioni in coda",
  ["Reagents for the craft in your queue"] = "Reagenti per la creazione in coda",
  ["Your craft queue is empty"] = "La tua coda di creazione è vuota",
  ["What you are not selling now, keeping what each group keeps"] = "Ciò che ora non vendi; ciò che ogni gruppo tiene resta nelle borse",
  ["Take out %s"] = "Preleva %s",
  ["Take out %d stacks"] = "Preleva %d pile",
  ["Take out 1 stack"] = "Preleva 1 pila",
  ["Store %d stacks"] = "Deposita %d pile",
  ["Store 1 stack"] = "Deposita 1 pila",
  ["%d stacks"] = "%d pile",
  ["1 stack"] = "1 pila",
  ["and %d more"] = "e altri %d",
  ["These sell above the usual price you set for their group."] = "Si vendono sopra il prezzo abituale che hai impostato per il loro gruppo.",
  ["Price per unit: now / usual"] = "Prezzo unitario: ora / abituale",
  ["Takes them out to your bags, ready for the Sell tab."] = "Li porta nelle borse, pronti per la scheda Vendi.",
  ["What your craft queue needs that your bags lack, from this bank."] = "Ciò che serve alla tua coda di creazione e manca nelle borse, da questa banca.",
  ["Per reagent: need / in bags / taken"] = "Per reagente: serve / nelle borse / prelevato",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "Esclude ciò che si vende sopra il prezzo abituale e ciò che serve alla tua coda di creazione.",
  ["Carry to another realm"] = "Porta su un altro reame",
  ["Put in"] = "Deposita",
  ["Make room"] = "Fai spazio",
  ["Put back"] = "Rimetti",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "Sposta nella %s ogni pila delle borse che accetta, tranne la Pietra del Ritorno, e ricorda cosa è andato per Rimetti.",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "Riprende dalla %s ciò che Fai spazio ci ha messo. Finisce dove le borse hanno spazio, non nei vecchi posti.",
  ["What Make room put away is in %s: switch to it to put it back."] = "Ciò che Fai spazio ha messo via è nella %s: passa a quella per rimetterlo.",
  ["Make room has put nothing away to bring back."] = "Fai spazio non ha messo via nulla da rimettere.",
  ["Prices from the Companion, %s ago"] = "Prezzi da Companion, %s fa",
  ["What Make room put away is still in %s: put it back first."] = "Ciò che Fai spazio ha messo via è ancora nella %s: rimettilo prima.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "Una versione più recente di GoldCap ha salvato ciò che Fai spazio ricorda: aggiorna GoldCap per usarlo.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap non conosce ancora il nome e il reame di questo personaggio, quindi Fai spazio non può ricordare ciò che mette via.",
  ["GROUPS"] = "GRUPPI",
  ["ALL %d"] = "TUTTI %d",
  ["MY GROUPS %d"] = "I MIEI GRUPPI %d",
  ["MY GROUPS"] = "I MIEI GRUPPI",
  ["Post goes through your groups only"] = "VENDI scorre solo i tuoi gruppi",
  ["Post goes through %s only"] = "VENDI scorre solo %s",
  ["Nothing left in this group"] = "Non resta niente in questo gruppo",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "Tutto ciò che avevi di questo gruppo nelle borse è in vendita. Scegli TUTTI per vedere il resto delle borse.",
  ["Nothing of this group is listed"] = "Niente di questo gruppo è in vendita",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "Nessun oggetto di questo gruppo ha un'asta attiva. Scegli TUTTI per vedere tutte le aste.",
  ["Posting your groups: %d of %d done"] = "Vendita dei tuoi gruppi: %d di %d fatti",
  ["Posting %s: %d of %d done"] = "Vendita di %s: %d di %d fatti",
  ["your default from Settings"] = "il tuo predefinito dalle Impostazioni",
  ["%s never posts under %s"] = "%s non va mai in vendita sotto %s",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "Ogni oggetto parte da questo prezzo. Il minimo di un gruppo resta valido, e un prezzo sotto quanto hai pagato resta in rosso.",
  ["Sells here within a day"] = "Qui si vende entro un giorno",
  ["Sells here in about 1 day"] = "Qui si vende in circa 1 giorno",
  ["Sells here in about %d days"] = "Qui si vende in circa %d giorni",
  ["Sells on %s within a day"] = "Su %s si vende entro un giorno",
  ["Sells on %s in about 1 day"] = "Su %s si vende in circa 1 giorno",
  ["Sells on %s in about %d days"] = "Su %s si vende in circa %d giorni",
  ["Sold once in 7 days"] = "Venduto una volta in 7 giorni",
  ["Sold %d times in 7 days"] = "Venduto %d volte in 7 giorni",
  ["after the 5% cut, if it sells at the region's price"] = "dopo la commissione del 5%, se si vende al prezzo della regione",
  ["a unit, at or under the group's price of %s"] = "a unità, al prezzo del gruppo di %s o meno",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "Da un gruppo che segui su goldcap.gg. Se si rivende lo giudichi tu.",
  ["Region price"] = "Prezzo della regione",
  ["Group's price"] = "Prezzo del gruppo",
  ["at or under the group's price. Click Buy to purchase"] = "al prezzo del gruppo o meno. Clicca Compra per acquistare",
  ["price checked a moment ago. Whether it sells is your call"] = "prezzo verificato un attimo fa. Se si vende lo decidi tu",
  ["GoldCap is checking prices here"] = "GoldCap sta controllando i prezzi qui",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "La casa d'aste mostra le ricerche di GoldCap in questo elenco, quindi cambia da solo. Per usarlo tu, cerca, scegli una categoria o clicca sulla stella. GoldCap poi te lo lascia finché non clicchi AUTO o SCANSIONA.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "In questo elenco, Auto continua a controllare gli oggetti che segue, giro dopo giro. Passa alle merci e torna a scansionare il mercato delle merci.",
  ["Craft %d"] = "Crea %d",
  ["Crafting"] = "In creazione",
  ["Crafting %s now. Wait for it to finish."] = "Creazione di %s in corso. Aspetta che finisca.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "Crea %d ora, uno dopo l'altro, con i reagenti che userebbe la finestra della professione. Muoversi lo interrompe.",
  ["Open %s to craft it here."] = "Apri %s per crearlo qui.",
  ["Open this recipe's profession to craft it here."] =
    "Apri la professione di questa ricetta per crearla qui.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "Reagenti insufficienti per una creazione. Sotto, Manca dice cosa procurarti.",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "Invia agli alt",
  ["Postage"] = "Affrancatura",
  ["Send all"] = "Invia tutto",
  ["1 mail to 1 of your characters"] = "1 lettera a 1 dei tuoi personaggi",
  ["%d mails to 1 of your characters"] = "%d lettere a 1 dei tuoi personaggi",
  ["%d mails to %d of your characters"] = "%d lettere a %d dei tuoi personaggi",
  ["%s to %s"] = "%s a %s",
  ["%s to %s in one mail"] = "%s a %s in una lettera",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s e %s",
  ["%s. %d stacks."] = "%s. %d pile.",
  ["%s. 1 stack."] = "%s. 1 pila.",
  ["Sending 1 mail"] = "Invio di 1 lettera",
  ["Sending %d mails"] = "Invio di %d lettere",
  ["%s went to %s."] = "%s: inviato a %s.",
  ["%s went to %s in one mail."] = "%s: inviato a %s in una lettera.",
  ["Sending %s to %s now."] = "Ora si invia %s a %s.",
  ["Mail %d of %d: %s to %s"] = "Lettera %d di %d: %s a %s",
  ["%d sent"] = "Inviate: %d",
  ["Nothing to send now"] = "Niente da inviare ora",
  ["Follow groups on goldcap.gg to send them to your alts here."] =
    "Segui dei gruppi su goldcap.gg per inviarli qui ai tuoi alt.",
  ["Your groups have nothing in your bags beyond what they keep."] =
    "I tuoi gruppi non hanno nulla nelle borse oltre a ciò che tengono.",
  ["Your groups in your bags"] = "I tuoi gruppi nelle borse",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "L'oro non viene mai inviato, e ciò che un gruppo tiene resta nelle borse. Anche gli oggetti vincolati restano. Ogni lettera contiene fino a 12 pile, quindi un gruppo grande parte in più lettere.",
  ["Keep %d"] = "Tieni %d",
  ["Who sells it?"] = "Chi lo vende?",
  ["This character"] = "Questo personaggio",
  ["Send"] = "Invia",
  ["Send to %s? Press again"] = "Inviare a %s? Premi di nuovo",
  ["Sent"] = "Inviato",
  ["Sending"] = "Invio",
  ["Next"] = "Dopo",
  ["Choose who it goes to, once. GoldCap remembers."] = "Scegli una volta a chi va. GoldCap se lo ricorda.",
  ["This character sells them, so they stay."] = "Questo personaggio li vende, quindi restano.",
  ["Nothing to send beyond what it keeps."] = "Niente da inviare oltre a ciò che tiene.",
  ["Bound to you: a mail cannot take it."] = "Vincolato a te: una lettera non può portarlo.",
  ["Can still be refunded: a mail would end that, so it stays."] =
    "Ancora rimborsabile: una lettera lo impedirebbe, quindi resta.",
  ["Who sells %s?"] = "Chi vende %s?",
  ["Your characters on this realm"] = "I tuoi personaggi in questo reame",
  ["Type a name"] = "Scrivi un nome",
  ["Nobody yet"] = "Ancora nessuno",
  ["gets %s"] = "riceve %s",
  ["seen today"] = "visto oggi",
  ["seen yesterday"] = "visto ieri",
  ["seen %d days ago"] = "visto %d giorni fa",
  ["Name or Name-Realm"] = "Nome o Nome-Reame",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "Per un nome che non è di un tuo personaggio, GoldCap chiede conferma una volta, prima della prima lettera.",
  ["Type a character name"] = "Scrivi il nome di un personaggio",
  ["Mail goes only to a character on this realm or a connected one."] =
    "La posta arriva solo ai personaggi di questo reame o di uno collegato.",
  ["Mail goes only to a character of your faction."] = "La posta arriva solo ai personaggi della tua fazione.",
  ["Don't send this group"] = "Non inviare questo gruppo",
  ["Send this group again"] = "Invia di nuovo questo gruppo",
  ["Not sent"] = "Non inviato",
  ["Not sent from this realm."] = "Non inviato da questo reame.",
  ["Show 1 group not sent"] = "Mostra 1 gruppo non inviato",
  ["Show %d groups not sent"] = "Mostra %d gruppi non inviati",
  ["Hide the groups not sent"] = "Nascondi i gruppi non inviati",
  ["Every group here is set not to be sent."] = "Ogni gruppo qui è impostato per non essere inviato.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] =
    "La cassetta postale non ha risposto. Controlla le borse e la scheda Invia posta.",
  ["Stopped: something is on your cursor."] = "Interrotto: hai qualcosa sul cursore.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "Nessuno slot libero per dividere %s, quindi ne resta più di quanto vuoi tenere.",
  ["The split did not show up in your bags in time and was put back."] = "La parte divisa non è comparsa in tempo nelle tue borse ed è stata rimessa a posto.",
  ["Stopped: the Send Mail tab already holds items."] = "Interrotto: la scheda Invia posta contiene già oggetti.",
  ["Stopped: %s would not go into the mail."] = "Interrotto: %s non è entrato nella lettera.",
  ["Stopped."] = "Interrotto.",
  ["The Send Mail tab was closed."] = "La scheda Invia posta è stata chiusa.",
  ["Sent 1 mail."] = "1 lettera inviata.",
  ["Sent %d mails."] = "%d lettere inviate.",
  ["The mail to %s did not go."] = "La lettera a %s non è partita.",
  ["Postage is %s and this character has %s."] = "L'affrancatura è di %s e questo personaggio ha %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "Gli altri tuoi personaggi compaiono qui dopo che ognuno ha effettuato l'accesso con GoldCap.",
  ["Disenchant"] = "Disincantare",
  ["Disenchant next"] = "Disincanta il prossimo",
  ["Now"] = "Ora",
  ["Mats pay more: about %s against %s from a vendor."] =
    "I materiali rendono di più: circa %s contro %s dal venditore.",
  ["A vendor pays more: %s against about %s in mats."] = "Il venditore paga di più: %s contro circa %s in materiali.",
  ["GoldCap learns what this gives the first time."] = "GoldCap impara la prima volta cosa dà.",
  ["GoldCap has no price yet for what this gives."] = "GoldCap non ha ancora un prezzo per ciò che dà.",
  ["The auction house pays more: %s after its cut."] = "La casa d'aste paga di più: %s al netto della commissione.",
  ["Disenchanting"] = "Disincanto in corso",
  ["One press, one item. A key works too: %s, GoldCap, %s."] =
    "Un clic, un oggetto. Va bene anche un tasto: %s, GoldCap, %s.",
  ["You get about"] = "Ottieni circa",
  ["Got so far"] = "Ottenuto finora",
  ["GoldCap learns what these give as you disenchant."] = "GoldCap impara cosa danno mentre disincanti.",
  ["In this order"] = "In quest'ordine",
  ["Mats"] = "Materiali",
  ["Never disenchant this"] = "Non disincantare mai",
  ["Left out: the auction house pays more"] = "Esclusi: la casa d'aste paga di più",
  ["Left out: a vendor pays more"] = "Esclusi: un venditore paga di più",
  ["Mats: about %s"] = "Materiali: circa %s",
  ["Vendor %s, mats about %s"] = "Venditore %s, materiali circa %s",
  ["Disenchant anyway"] = "Disincanta comunque",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "Materiali è ciò che hanno dato i tuoi disincantamenti di oggetti simili, ai prezzi di oggi. Mai nella lista: oggetti di un set di equipaggiamento, oggetti che puoi ancora rendere o scambiare, oggetti di un gruppo che segui e oggetti che tieni. Clic su una riga per rendere l'oggetto il prossimo da disincantare. Clic destro su una riga per tenere l'oggetto.",
  ["Nothing in your bags to disenchant."] = "Niente da disincantare nelle tue borse.",
  ["Worth disenchanting: %d"] = "Conviene disincantare: %d",
  ["Not learned yet: %d"] = "Non ancora appreso: %d",
  ["The auction house pays more: %d"] = "La casa d'aste paga di più: %d",
  ["A vendor pays more: %d"] = "Un venditore paga di più: %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "Lista delle occasioni",
  ["Disenchant (%d)"] = "Disincantare (%d)",
  ["Hide this button"] = "Nascondi questo pulsante",
  ["Click for GoldCap. Drag to move it."] = "Clicca per aprire GoldCap. Trascinalo per spostarlo.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "Il pulsante di GoldCap accanto alla minimappa è nascosto. Scrivi /gc minimap per farlo tornare.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "Per ora non conviene disincantare nulla: un venditore paga di più per tutto quello qui sotto.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "Per ora non conviene disincantare nulla: tutto quello qui sotto rende di più se venduto.",
  ["This character does not know Disenchant."] = "Questo personaggio non conosce Disincantare.",
  ["item level %d"] = "livello oggetto %d",
  ["%s, next"] = "%s, il prossimo",
  ["%s, AH pays more"] = "%s, l'asta paga di più",
  ["%s, vendor pays more"] = "%s, il venditore paga di più",
  ["kept"] = "tenuto",
  ["cannot be disenchanted"] = "non disincantabile",
  ["not learned yet"] = "non ancora appreso",
  ["no price yet"] = "ancora senza prezzo",
  ["Kept: 1 item"] = "Tenuti: 1 oggetto",
  ["Kept: %d items"] = "Tenuti: %d oggetti",
  ["Show"] = "Mostra",
  ["Never disenchanted"] = "Mai disincantati",
  ["Disenchant it again"] = "Disincanta di nuovo",
  ["GoldCap could not disenchant these"] = "GoldCap non è riuscito a disincantare questi",
  ["Try again"] = "Riprova",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] =
    "Annulla questo lotto e perdi la sua cauzione di %s. Clicca di nuovo per confermare",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "la cauzione persa annullando può superare quanto rende rimettere in vendita. Aspetta",
  ["deposit"] = "cauzione",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "cauzione %s",
  ["deposit outweighs the gain"] = "cauzione oltre il guadagno",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "Questo oggetto si mette in vendita solo ad argento intero. Imposta un prezzo senza rame",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "Prezzi dalla tua scansione di %s fa e da Companion di %s fa",
  ["Prices from your scan %s ago"] = "Prezzi dalla tua scansione di %s fa",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "Un reagente venduto da un mercante riceve il suo prezzo appena apri quel mercante.",
  ["An auction house price needs at least %d listed."] =
    "Un prezzo della casa d'aste richiede almeno %d unità in vendita.",
  ["Sell for at least %s each to break even."] =
    "Vendi ad almeno %s l'uno per andare in pari.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "Già abbastanza in vendita",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "Continua a tornare",
  ["Earns under %s"] = "Rende meno di %s",
  ["Raise: next price is %d%% higher"] = "Alza: il prezzo successivo è più alto del %d%%",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "I tuoi %d già in vendita coprono circa %d h di vendite. VENDI ne mette in vendita altri %d.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "Ne hai già abbastanza in vendita. Ripremi VENDI per mettere in vendita anche questi",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] = "Qui se ne vendono circa %d in %d h.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "Nessuno l'ha comprato qui negli ultimi %d giorni. Se ne mette in vendita 1 per provare il prezzo.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "Nessuno l'ha comprato qui nell'ultimo giorno. Se ne mette in vendita 1 per provare il prezzo.",
  ["Sells about %s a day here"] = "Qui se ne vendono circa %s al giorno",
  ["No sales here in %d days"] = "Nessuna vendita qui da %d giorni",
  ["No sales here in the last day"] = "Nessuna vendita qui nell'ultimo giorno",
  ["24 h: about %s sell a day here."] = "24 h: qui se ne vendono circa %s al giorno.",
  ["24 h: came back unsold %d times at %d h."] = "24 h: tornato invenduto %d volte a %d h.",
  ["Deposit %s instead of %s, returned when it sells."] =
    "Cauzione %s invece di %s, restituita alla vendita.",
  ["Post slow sellers for 24 h"] = "Metti in vendita per 24 h ciò che vende piano",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "Se non scegli una durata e nessun gruppo la fissa, ciò che vende meno di una volta per inserzione, o è tornato invenduto due volte, va in vendita per 24 h.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "Armi e armature con un suffisso, come «dell'Orso», sempre.",
  ["Came back unsold %d times since its last sale."] = "Tornato invenduto %d volte dall'ultima vendita.",
  ["Came back unsold once since its last sale."] = "Tornato invenduto una volta dall'ultima vendita.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "Potenza d'attacco",
  ["Attack power, crit and dodge"] = "Potenza d'attacco, critico e schivata",
  ["Health while you level"] = "Salute mentre sali di livello",
  ["Mana and spell crit"] = "Mana e critico degli incantesimi",
  ["Health and mana back between fights"] = "Salute e mana recuperati tra un combattimento e l'altro",
  ["Less damage from hits"] = "Meno danni dai colpi",
  ["From Equip lines"] = "Dagli effetti dell'equipaggiamento indossato",
  ["Spell damage and healing"] = "Danni e cure degli incantesimi",
  ["The weapon's damage per second"] = "I danni al secondo dell'arma",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "Mano principale: circa 14 di potenza d'attacco. Mano secondaria la metà. Un'arma da fuoco, un arco o un'arma da lancio conta solo per le sue statistiche",
  ["Main hand, about 14 attack power"] = "Mano principale: circa 14 di potenza d'attacco",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "Arco, arma da fuoco o balestra: circa 14 di potenza d'attacco. Le armi da mischia contano poco",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "I danni al secondo della bacchetta. Un bastone o un pugnale conta solo per le sue statistiche",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "Le forme di felino e di orso non li usano, quindi non contano",
  ["%s · level %d"] = "%s · livello %d",
  ["Scan %s ago"] = "Scansione di %s fa",
  ["Scan again to read each version's own stats."] = "Scansiona di nuovo per leggere le statistiche di ogni versione.",
  ["Mount at 40"] = "Cavalcatura al livello 40",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] =
    "Scelta di GoldCap: parte della combinazione più forte che il tuo oro può pagare",
  ["How HERO works"] = "Come funziona HERO",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "Apri BUY e compra lì la lista, alla casa d'aste. «Scegli le statistiche» stabilisce cosa cerca HERO.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO: miglioramenti dell'equipaggiamento per il tuo personaggio dalla casa d'aste",
  ["Open BUY"] = "Apri BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "Alla casa d'aste non c'è ancora niente alla portata dell'oro che hai.",
  ["What counts for a %s"] = "%s: cosa conta",
  ["The list changes as you type"] = "La lista cambia mentre scrivi",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "Forza, Agilità, Potenza d'attacco e DPS vengono dal tuo personaggio e cambiano man mano che sale di livello e si equipaggia. Cambia un numero e i tuoi restano fino al ripristino.",
  ["Sword, mace, fist"] = "Spada, mazza, tirapugni",
  ["Dagger"] = "Pugnale",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "In base all'arma nella mano principale. Backstab richiede un pugnale.",
  ["Reset to %s"] = "Ripristina (%s)",
  ["Gold for your mount"] = "Oro per la tua cavalcatura",
  ["Riding at level 40"] = "Equitazione dal livello 40",
  ["Gold you carry"] = "Oro che hai con te",
  ["Your bags"] = "Le tue borse",
  ["Each stack at the better of a vendor and the AH"] = "Ogni pila al prezzo migliore tra mercante e asta",
  ["%d items fetch more on the AH"] = "Oggetti che valgono di più all'asta: %d",
  ["%s more than a vendor pays"] = "%s in più di quanto paga un mercante",
  ["The upgrade on your list leaves %s toward it."] = "Con il miglioramento della tua lista restano %s per la cavalcatura.",
  ["The %d upgrades on your list leave %s toward it."] = "Con i %d miglioramenti della tua lista restano %s per la cavalcatura.",
  ["Riding cost"] = "Costo della cavalcatura",
  ["%s at the trainer. Type your own after a discount."] = "%s dall'addestratore. Scrivi il tuo dopo uno sconto.",
  ["Share in chat"] = "Condividi in chat",
  ["Upgrades"] = "Miglioramenti",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "Scegli le statistiche",
  ["%d-day median price"] = "Prezzo mediano di %d giorni",
  ["%d min ago"] = "%d min fa",
  ["%d h ago"] = "%d h fa",
  ["%d of %d sold · %d left"] = "%d su %d venduti · ne restano %d",
  ["%d listed · none sold yet"] = "%d in vendita · ancora nessuna vendita",
  ["SOLD SO FAR"] = "GIÀ VENDUTO",
  ["nothing yet"] = "ancora niente",
  ["one sale"] = "una vendita",
  ["%d sales"] = "%d vendite",
  ["SOLD OUT %d"] = "ESAURITI %d",
  ["all %d sold · money in your mailbox"] = "venduti tutti i %d · i soldi sono nella cassetta della posta",
  ["all %d sold · money arrives in %d min"] = "venduti tutti i %d · i soldi arrivano tra %d min",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "venduti tutti i %d per %s · pagati %s · i soldi sono nella cassetta della posta",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "venduti tutti i %d per %s · pagati %s · i soldi arrivano tra %d min",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "DALL'ULTIMA VOLTA · 1 VENDITA",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "DALL'ULTIMA VOLTA · %d VENDITE",
  ["%s waiting in your mailbox"] = "%s ti aspettano nella cassetta della posta",
  ["%s on its way to your mailbox"] = "%s in arrivo nella cassetta della posta",
  ["Waiting in your mailbox"] = "Ti aspetta nella cassetta della posta",
  ["On its way to your mailbox"] = "In arrivo nella cassetta della posta",
  ["%s profit on %d of %d sales"] = "%s di profitto su %d di %d vendite",
  ["+%d more"] = "+%d altri",
  ["STILL ON THE AH %s after the 5%% cut"] = "ANCORA ALL'ASTA %s dopo la commissione del 5%%",
  ["Sold-out lots leave once you open the mail"] = "I lotti esauriti spariscono quando apri la posta",
  ["%s listed"] = "%s in vendita",
  ["%s too pricey"] = "%s troppo caro",
  ["%s · CHECKED %s AGO"] = "%s · CONTROLLATO %s FA",
  ["%s · CHECKED LIVE %s AGO"] = "%s · CONTROLLATO DAL VIVO %s FA",
  ["AH %s"] = "CA %s",
  ["AH VALUE"] = "VALORE CA",
  ["BUY LESS"] = "COMPRA MENO",
  ["CLICK"] = "CLIC",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "SERVONO %s SU QUESTO PERSONAGGIO",
  ["NEEDS GOLD"] = "SERVE ORO",
  ["NOT CHECKED YET"] = "NON ANCORA CONTROLLATO",
  ["Over your limit by"] = "Sopra il tuo limite di",
  ["RARE FIND"] = "SCOPERTA RARA",
  ["RETURN"] = "RENDIMENTO",
  ["RMB"] = "TASTO DX",
  ["SAFE"] = "SICURO",
  ["SAFE · LIVE %s AGO"] = "SICURO · DAL VIVO %s FA",
  ["SELLS PER DAY"] = "VENDITE AL GIORNO",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "Il più economico costa %s. È un affare solo sotto %s, il %d%% del valore CA di %s.",
  ["The cheapest costs %s. It's a deal only under %s."] =
    "Il più economico costa %s. È un affare solo sotto %s.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "Il più economico costa %s. È un affare solo sotto %s; un mercante paga %s.",
  ["VENDOR PAYS"] = "PAGA IL MERCANTE",
  ["WATCHING"] = "SOTTO OSSERVAZIONE",
  ["WON'T BUY"] = "NON COMPRARE",
  ["YOU PAY"] = "PAGHI",
  ["YOUR CALL"] = "DECIDI TU",
  ["You make"] = "Guadagni",
  ["You make about"] = "Guadagni circa",
  ["cheapest %s"] = "più economico %s",
  ["limit %s"] = "limite %s",
  ["open details"] = "apri dettagli",
  ["resale speed unknown"] = "velocità di rivendita ignota",
  ["stop watching"] = "smetti di osservare",
  ["try it on"] = "provalo",
  ["unknown"] = "sconosciuto",
  ["vendor %s"] = "mercante %s",
  ["watch it"] = "osservalo",
  ["your limit %s"] = "il tuo limite %s",
  ["your limit %s · nothing under it"] = "il tuo limite %s · niente sotto",
  ["ALL"] = "TUTTO",
  ["ALL %s"] = "TUTTI %s",
  ["CHEAPEST LISTINGS"] = "INSERZIONI PIÙ ECONOMICHE",
  ["COMMODITY"] = "MERCE",
  ["COMMODITY · %s LISTED"] = "MERCE · %s IN VENDITA",
  ["HIDE ITEM"] = "NASCONDI",
  ["HIDE THIS ITEM"] = "NASCONDI QUESTO OGGETTO",
  ["ITEM · %s LISTED"] = "OGGETTO · %s IN VENDITA",
  ["SHOW THIS ITEM AGAIN"] = "MOSTRA DI NUOVO",
  ["STOP WATCHING"] = "SMETTI DI OSSERVARE",
  ["WATCH FOR UNDER %s"] = "OSSERVA SOTTO %s",
  ["WATCH THIS ITEM"] = "OSSERVA QUESTO OGGETTO",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "Spunta tutti",
  ["Untick all"] = "Togli tutte le spunte",
  ["Tick the flips to buy"] = "Spunta ciò che vuoi comprare",
  ["ADD %d TO BUY"] =
    "AGGIUNGI %d A BUY",
  ["herbs, ore, potions"] = "erbe, minerali, pozioni",
  ["gear, pets, recipes"] = "equipaggiamento, mascotte, ricette",
  ["buy there, sell here"] = "compra lì, vendi qui",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "CASA D'ASTE DI ACQUANERA · BAIA DEL BOTTINO, MECCANIA, LUNGAVISTA",
  ["Blackwater flips"] =
    "Rivendite da Acquanera",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "Acquanera: ciò che la casa d'aste neutrale di Baia del Bottino, Meccania e Lungavista vende a meno di quella della tua fazione. Compra lì, metti all'asta a casa.",
  ["BLACKWATER"] =
    "ACQUANERA",
  ["SELLS FOR"] =
    "SI VENDE A",
  ["now from %s"] =
    "ora da %s",
  ["none listed now"] =
    "ora nessuno",
  ["home buys about %s a day"] =
    "a casa se ne vendono circa %s al giorno",
  ["%d ticked"] =
    "Spuntati: %d",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "dopo la commissione del 5%%, al prezzo a cui ogni oggetto si vende davvero a casa",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "Prezzi di Acquanera delle %s. /reload carica i più recenti.",
  ["Your scan of Blackwater, %s ago."] =
    "La tua scansione di Acquanera, %s fa.",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "La scansione di Acquanera si è interrotta e non è stata salvata. Servono circa 20 secondi con la finestra di GoldCap aperta.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "La tua scansione di Acquanera, %s fa. Nuovi: %d, esauriti: %d dalle %s.",
  ["Home prices up to %s old"] =
    "Prezzi di casa vecchi al massimo di %s",
  ["for %d, after the 5%% cut"] =
    "per %d, al netto del 5%%",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "Solo %d: a casa se ne vendono circa %s al giorno, e li vendono anche altri.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "Solo %d: GoldCap non occupa più di %d slot nelle borse con un solo oggetto.",
  ["AT BLACKWATER"] =
    "AD ACQUANERA",
  ["Pay at most"] =
    "Paga al massimo",
  ["You spend"] =
    "Spendi",
  ["AT HOME"] =
    "A CASA",
  ["Cheapest now"] =
    "Il più economico ora",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "Questa lista ha bisogno dei prezzi a cui gli oggetti si vendono a casa. goldcap.gg li invia con il GoldCap Companion.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "Non ci sono ancora prezzi di Acquanera. Il Companion li porta da goldcap.gg: scrivi /reload dopo la sua prossima sincronizzazione.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "Al momento niente ad Acquanera vale la pena di essere portato a casa.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "Questa è la casa d'aste di Acquanera, quella neutrale. GoldCap la legge per la lista ACQUANERA e la tiene separata dai prezzi della tua fazione.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "Questi prezzi hanno %s. Il Companion ne porta di nuovi da goldcap.gg.",
  ["to buy it all: %s"] =
    "comprare tutto: %s",
  ["They go to BUY as the list %s"] =
    "Finiscono in BUY come lista %s",
  ["YOU MAKE"] =
    "GUADAGNI",
  ["YOU SPEND"] =
    "SPENDI",
  ["Sells from %d%% of listings"] =
    "Si vende nel %d%% delle inserzioni",
  ["%d%% of listings sell"] =
    "%d%% delle inserzioni vendute",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS esclude gli oggetti sotto questa qualità quando sono solo economici. Sotto il prezzo del mercante, il tuo prezzo, un gruppo che segui o un oggetto fissato restano visibili.",
  ["Poor"] = "Scadente",
  ["Common"] = "Comune",
  ["Uncommon"] = "Non comune",
  ["Rare"] = "Raro",
  ["Epic"] = "Epico",
  ["You already hold %d"] = "Ne hai già %d",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "%s occasioni",
  ["%s items"] = "%s oggetti",
  ["Your prices: %s"] = "I tuoi prezzi: %s",
  ["batch %s of %s"] = "lotto %s di %s",
  ["next round in %s s"] = "prossimo giro tra %s s",
  ["Without a proven price too"] =
    "Anche senza prezzo provato",
  ["Estimated from other markets"] =
    "Stimato da altri mercati",
  ["No estimate"] =
    "Nessuna stima",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "Circa %s da %d vendite: %d qui, %d %s, %d su altri server",
  ["About %s from %d sales: %d here, %d %s"] =
    "Circa %s da %d vendite: %d qui, %d %s",
  ["About %s from %d sales on other servers"] =
    "Circa %s da %d vendite su altri server",
  ["About %s from %s's sales"] =
    "Circa %s dalle vendite dell'%s",
  ["about +%s"] =
    "circa +%s",
  ["%d here at %s"] =
    "%d qui a %s",
  ["%d listed here, none sold this week"] =
    "%d in vendita qui, nessuno venduto questa settimana",
  ["Not seen on your auction house"] =
    "Mai visto nella tua casa d'aste",
  ["At today's cheapest lot %s: %s"] =
    "Al lotto più economico di oggi %s: %s",
  ["Sold %d times: %s"] =
    "Venduto %d volte: %s",
  ["Sells for %s in %s"] =
    "Si vende a %s in %s",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "Se non si vende: disincanta circa %s, mercante %s",
  ["If it does not sell: vendor %s"] =
    "Se non si vende: mercante %s",
  ["Alliance"] =
    "Alleanza",
  ["Horde"] =
    "Orda",
  ["Your version (%d) sold %d times this week, about %s"] =
    "La tua versione (%d) è stata venduta %d volte questa settimana, a circa %s",
  ["Your version sold %d times this week, about %s"] =
    "La tua versione è stata venduta %d volte questa settimana, a circa %s",
  ["Your version (%d) did not sell this week"] =
    "La tua versione (%d) non è stata venduta questa settimana",
  ["Your version did not sell this week"] =
    "La tua versione non è stata venduta questa settimana",
  ["The game did not say which version you make"] =
    "Il gioco non ha detto quale versione crei",
  ["No sales this week"] =
    "Nessuna vendita questa settimana",
  ["Sale prices by version come with the Companion"] =
    "I prezzi di vendita per versione arrivano con il Companion",
  ["Quality %d (%d) sells for %s"] =
    "Qualità %d (%d) si vende a %s",
  ["Quality %d sells for %s"] =
    "Qualità %d si vende a %s",
  ["Sold %d times this week, item level %d"] =
    "Venduto %d volte questa settimana, livello oggetto %d",
  ["Sold %d times this week"] =
    "Venduto %d volte questa settimana",
  ["Sold for"] =
    "Venduto a",
  ["%d sales this week, item level %d"] =
    "%d vendite questa settimana, livello oggetto %d",
  ["Sold %d times this week, about %s"] =
    "Venduto %d volte questa settimana, a circa %s",
  ["This version (%d) did not sell this week"] =
    "Questa versione (%d) non è stata venduta questa settimana",
  ["Listed across the region, every version"] =
    "In vendita nella regione, tutte le versioni",
  ["Version %s"] =
    "Versione %s",
  ["Auction house deals, selling and your gold in one window."] =
    "Gli affari della casa d'aste, le vendite e il tuo oro in un'unica finestra.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "Le sue impostazioni sono nella sua finestra, e i pulsanti qui sotto la aprono. Anche /gc sniper la apre e la chiude.",
  ["Open GoldCap"] =
    "Apri GoldCap",
  ["Not bound"] =
    "Non assegnato",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "Puoi cambiarli in Assegnazione tasti del gioco, nella sezione GoldCap.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "sotto il suo prezzo abituale, SELL lo mette all'asta a %s. Clicca Compra per acquistare",
  ["buy at %s or less, usual price %s"] = "compra a %s o meno, prezzo abituale %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "Compra a %s o meno: la strategia «Equipaggiamento blu e viola» di goldcap.gg compra questo pezzo sotto il suo prezzo abituale di %s, uno alla volta, e SELL lo mette all'asta per 24 ore. Questo acquisto rende circa %s dopo la commissione del 5%% e la cauzione.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "messo all'asta a %s su SELL per 24 ore, meno 5%% e cauzione",
  ["held %d of %d days"] = "tenuto %d giorni su %d",
  ["held %d days: sell it at market"] = "tenuto %d giorni: vendilo a prezzo di mercato",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "NUOVO",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "Clic: prima le righe più nuove, secondo quando ciascuna è arrivata nella lista. Un altro clic: l'ordine abituale.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "NUOVO segna una riga arrivata nella lista dopo le sue prime righe di questa visita alla casa d'aste, finché non è rimasta per un minuto sul tuo schermo.",
  ["Nothing on the auction house fits %d%% of your gold yet."] =
    "Alla casa d'aste non c'è ancora niente alla portata del %d%% del tuo oro.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Forever Leveling BiS imposta i pesi delle statistiche per la tua specializzazione, %s, e il tuo livello. Cambia la specializzazione o i suoi pesi lì: /bis",
  ["%s Forever Leveling BiS score"] = "%s di punteggio in Forever Leveling BiS",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS non ha dato un punteggio per il tuo equipaggiamento questa volta, quindi questi sono i pesi di GoldCap finché non lo farà.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "Compra comunque",
  ["%d past your limit, the dearest at %s."] = "%d oltre il tuo limite, la più cara a %s.",
  ["Past your limit. Click %s to buy."] = "Oltre il tuo limite. Clicca %s per comprare.",
  ["Set the amount to every unit up to %s: %s."] = "Imposta la quantità su tutte le unità fino a %s: %s.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "Dopo questo acquisto la prossima inserzione è a %s. Messe in vendita un rame sotto, le %d rendono %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "VENDITE",
  ["under 1 a day"] = "meno di 1/giorno",
  ["~%s a day"] = "~%s al giorno",
  ["%d%% of lots sell"] = "si vende il %d%%",
  ["%s up"] = "%s in vendita",
  ["THE PRICE"] = "IL PREZZO",
  ["HOW IT SELLS"] = "COME SI VENDE",
  ["LAST 7 DAYS"] = "ULTIMI 7 GIORNI",
  ["your price: above every day"] = "il tuo prezzo: sopra ogni giorno",
  ["your price: below every day"] = "il tuo prezzo: sotto ogni giorno",
  ["your price: at or below every day"] = "il tuo prezzo: mai sopra",
  ["your price: above %d of %d days"] = "il tuo prezzo: sopra %d giorni su %d",
  ["Green: that day it sold for your price or more."] = "Verde: quel giorno si è venduto al tuo prezzo o più.",
  ["off the scale"] = "fuori scala",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "Molto sopra tutti gli altri giorni: probabilmente lotti scaduti, non vendite. Fuori dalla linea.",
  ["steady"] = "stabile",
  ["up %d%%"] = "su del %d%%",
  ["down %d%%"] = "giù del %d%%",
  ["sold for %s"] = "venduto a %s",
  ["no sales"] = "nessuna vendita",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "Verde: il prezzo di quel giorno copre questo lotto e il 5% della casa d'aste.",
  ["This version sells for"] = "Questa versione si vende a",
  ["Sells for"] = "Si vende a",
  ["each"] = "l'uno",
  ["half of its %s sales this week went higher"] = "metà delle sue %s vendite della settimana è andata più in alto",
  ["its one sale this week"] = "la sua unica vendita della settimana",
  ["%s (any)"] = "%s (qualsiasi)",
  ["every version, middle of the week"] = "tutte le versioni, metà della settimana",
  ["A vendor pays"] = "Un mercante paga",
  ["if it does not sell"] = "se non si vende",
  ["Sold this week"] = "Venduti questa settimana",
  ["Sold in %d days"] = "Venduti in %d giorni",
  ["Listings that sell"] = "Inserzioni che si vendono",
  ["Listed now"] = "In vendita ora",
  ["this is the only one"] = "solo questo",
  ["this one is the cheapest"] = "questo è il più economico",
  ["%s listed across all versions"] = "%s in tutte le versioni",
  ["requires %d"] = "richiede livello %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "L'oro all'ora conta le monete e gli oggetti al prezzo del mercante.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "L'oro all'ora conta le monete e gli oggetti all'asta dopo la commissione.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "L'oro all'ora conta le monete e ogni oggetto al prezzo migliore tra mercante e asta.",
  ["Farming now: %s, %s an hour."] =
    "Farm in corso: %s, %s all'ora.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "Farm in corso: %s. L'oro all'ora appare dopo 5 minuti di farm.",
  ["Last farm: %s, %s an hour."] =
    "Ultimo farm: %s, %s all'ora.",
  ["Last farm: %s, too short for gold an hour."] =
    "Ultimo farm: %s, troppo breve per l'oro all'ora.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "Monete %s. Oggetti: %s dal mercante, %s all'asta dopo la commissione.",
  ["%d items have no AH price yet: scan the auction house."] =
    "%d oggetti non hanno ancora un prezzo d'asta: scansiona la casa d'aste.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "Bottino migliore: %s.",
  ["Where: %s."] =
    "Dove: %s.",
  ["Type /gc farm reset to start a new session."] =
    "Scrivi /gc farm reset per iniziare una nuova sessione.",
  ["The next loot starts a new farm session."] =
    "Il prossimo bottino inizia una nuova sessione di farm.",
  ["No farm session yet: your next loot starts one."] =
    "Nessuna sessione di farm per ora: il tuo prossimo bottino ne inizia una.",
  ["LOOT"] =
    "BOTTINO",
  ["On the AH after its cut"] =
    "All'asta dopo la commissione",
  ["FARMING NOW"] =
    "FARM IN CORSO",
  ["LAST FARM"] =
    "ULTIMO FARM",
  ["%s an hour"] =
    "%s all'ora",
  ["%s in %s"] =
    "%s in %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "%s finora: l'oro all'ora dopo 5 minuti",
  ["Time farmed"] =
    "Tempo di farm",
  ["Coin"] =
    "Monete",
  ["Items at a vendor"] =
    "Oggetti dal mercante",
  ["Items on the AH after its cut"] =
    "Oggetti all'asta dopo la commissione",
  ["Gold an hour"] =
    "Oro all'ora",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "Il minimo che una unità deve rendere, dal mercante o all'asta dopo la commissione, per una scheda. Scrivilo come 50s o 1g.",
  ["AH"] =
    "ASTA",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "Ogni oggetto al prezzo migliore tra mercante e asta dopo la commissione, al prezzo del mercante, o all'asta dopo la commissione. Le monete contano sempre.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "il tuo farm: la scheda FARM, mini per la finestra sopra il gioco, reset per ricominciare",
  ["Farm window"] =
    "Finestra del farm",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "Una piccola finestra sopra il gioco con l'oro all'ora mentre farmi. Trascinala dove vuoi; + su di essa mostra di più. Anche /gc farm mini la attiva o la disattiva.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "Finestra del farm nascosta. /gc farm mini o il pulsante della minimappa la riporta.",
  ["%s earned"] =
    "%s guadagnato",
  ["Paused"] =
    "In pausa",
  ["Bags"] =
    "Borse",
  ["%d free"] =
    "%d libere",
  ["Bags full"] =
    "Borse piene",
  ["Open FARM"] =
    "Apri FARM",
  ["Show more"] =
    "Mostra di più",
  ["Show less"] =
    "Mostra di meno",
  ["Hide"] =
    "Nascondi",
  ["About your usual %s"] =
    "Come al solito (%s)",
  ["%d%% over your usual %s"] =
    "%d%% in più del solito (%s)",
  ["%d%% under your usual %s"] =
    "%d%% in meno del solito (%s)",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "Porta da TSM",
  ["TSM profile: %s"] =
    "Profilo TSM: %s",
  ["Change profile"] =
    "Altro profilo",
  ["Groups"] =
    "Gruppi",
  ["Items"] =
    "Oggetti",
  ["Operations"] =
    "Operazioni",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "Ogni gruppo diventa una lista BUY. Ogni oggetto arriva con la sua quantità di rifornimento di Acquisti (Shopping) e con il suo prezzo massimo di Acquisti o di Sniper come il massimo che GoldCap paga per uno.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "Liste dal tuo ultimo trasferimento: %d. Vengono aggiornate, non ricreate.",
  ["Can't be moved: %d"] =
    "Non trasferibili: %d",
  ["Battle pets: %d"] =
    "Mascotte da combattimento: %d",
  ["Items GoldCap cannot read: %d"] =
    "Oggetti che GoldCap non sa leggere: %d",
  ["Crafting operations: %d"] =
    "Operazioni di Creazione (Crafting): %d",
  ["Mailing operations: %d"] =
    "Operazioni di Invio (Mailing): %d",
  ["Vendoring operations: %d"] =
    "Operazioni di Vendita: %d",
  ["Warehousing operations: %d"] =
    "Operazioni di Magazzinaggio: %d",
  ["Other TSM operations: %d"] =
    "Altre operazioni TSM: %d",
  ["Auctioning operations after the first in a group: %d"] =
    "Operazioni d'asta (Auctioning) dopo la prima di un gruppo: %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "Prezzi minimi d'asta (Auctioning) scritti come formula: %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap tiene anche una copia dei tuoi gruppi e delle loro impostazioni d'asta per goldcap.gg. Viene salvata al tuo prossimo /reload.",
  ["Make BUY lists"] =
    "Crea liste BUY",
  ["Asking TSM for prices: %d of %d"] =
    "Chiedo i prezzi a TSM: %d di %d",
  ["BUY lists made: %d"] =
    "Liste BUY create: %d",
  ["BUY lists updated: %d"] =
    "Liste BUY aggiornate: %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "Oggetti senza prezzo TSM: %d. Per loro BUY usa il suo tetto di prezzo.",
  ["TSM is not loaded."] =
    "TSM non è caricato.",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM non ha finito di caricarsi. Riprova tra un momento.",
  ["This TSM profile has no groups with items."] =
    "Questo profilo TSM non ha gruppi con oggetti.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "Cure dei tuoi incantesimi",
  ["Ranged attack power from Equip lines"] =
    "Potenza d'attacco a distanza dagli effetti dell'equipaggiamento",
  ["Attack power in cat and bear forms"] = "Potenza d'attacco in forma di felino e d'orso",
  ["Chance to crit with melee and ranged attacks"] = "Probabilità di critico in mischia e a distanza",
  ["Chance to hit with melee and ranged attacks"] = "Probabilità di colpire in mischia e a distanza",
  ["Chance to crit with spells"] = "Probabilità di critico degli incantesimi",
  ["Chance to hit with spells"] = "Probabilità di colpire con gli incantesimi",
  ["Mana every 5 seconds, even while casting"] = "Mana ogni 5 secondi, anche mentre lanci incantesimi",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] =
    "Meno colpi e critici subiti, più schivate, parate e blocchi",
  ["Chance to dodge an attack"] = "Probabilità di schivare un attacco",
  ["Chance to parry an attack"] = "Probabilità di parare un attacco",
  ["Chance to block with a shield"] = "Probabilità di bloccare con uno scudo",
  ["Damage a shield block stops"] = "Danni fermati da un blocco con lo scudo",
  ["Damage of spells of this school only"] = "Solo i danni degli incantesimi di questa scuola",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "mischia",
  ["ranged"] = "distanza",
  ["caster"] = "incantatore",
  ["healer"] = "guaritore",
  ["tank"] = "difensore",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Vengono dal tuo personaggio e dalla sua specializzazione, %s, come %s. Cambiano quando sale di livello, migliora l'equipaggiamento o spende punti talento. Se cambi un numero, il tuo resta fino a Ripristina.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Vengono dal tuo personaggio, come %s. Cambiano quando sale di livello, migliora l'equipaggiamento o spende punti talento. Se cambi un numero, il tuo resta fino a Ripristina.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "Equipaggiamento valutato per %s, come %s, per tua scelta.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "Equipaggiamento valutato per %s, come %s: nessun punto talento speso finora.",
  ["Weighing gear for %s, as %s, from your talents."] =
    "Equipaggiamento valutato per %s, come %s, in base ai tuoi talenti.",
  ["Unknown spec %s. Use one of: %s"] = "Specializzazione sconosciuta: %s. Usa una di queste: %s",
  ["Unknown role %s. Use one of: %s"] = "Ruolo sconosciuto: %s. Usa uno di questi: %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "Nessun peso salvato. Salva questi con /gc weights save <nome>",
  ["Saved weights: %s"] = "Pesi salvati: %s",
  ["Saved these weights as %s."] = "Pesi salvati come %s.",
  ["No saved weights named %s."] = "Nessun peso salvato con il nome %s.",
  ["Using your weights %s."] = "Ora usi i tuoi pesi %s.",
  ["%d of %d slots"] = "%d di %d slot",
  ["%d upgrades for %s"] = "%d miglioramenti per %s",
  ["%s left of the budget"] = "%s rimasti del budget",
  ["%s over the budget"] = "%s oltre il budget",
  ["%s points"] = "%s punti",
  ["Add %d to BUY list"] = "Aggiungi %d alla lista BUY",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "Aggiungi alla lista BUY mette in lista il mix più forte che il tuo budget può pagare. La percentuale in alto stabilisce quanto del tuo oro può spendere.",
  ["Already yours: equip it, it costs nothing."] = "È già tuo: indossalo, non costa nulla.",
  ["Best set for your gold"] = "Il miglior set per il tuo oro",
  ["Your set"] = "Il tuo set",
  ["Better ones need level %d: %d levels to go."] = "I migliori richiedono il livello %d: mancano %d livelli.",
  ["Better ones need level %d: one level to go."] = "I migliori richiedono il livello %d: manca un livello.",
  ["Costs more than your budget."] = "Costa più del tuo budget.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "Ogni slot si riempie quando il suo gruppo viene pesato, pochi millisecondi per fotogramma. Continua a giocare: nulla si blocca, e chiudere HERO lo ferma.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "Ogni miglioramento qui costa più del tuo budget: il più economico costa %s.",
  ["Fits your budget, but the set spends it on stronger buys."] = "Rientra nel budget, ma il set lo spende in acquisti più forti.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap non pesa gli effetti di monili, camicie e tabarri.",
  ["In the best set for your gold."] = "Nel miglior set per il tuo oro.",
  ["In your bags:"] = "Nelle tue borse:",
  ["On your BUY list"] = "Nella tua lista BUY",
  ["On your BUY list, not a pick now"] = "Nella tua lista BUY, non più una scelta",
  ["One upgrade for %s"] = "Un miglioramento per %s",
  ["Over budget"] = "Oltre il budget",
  ["Points"] = "Punti",
  ["Score"] = "Punteggio",
  ["Slot"] = "Slot",
  ["Still weighing this slot."] = "Questo slot è ancora in pesatura.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "La striscia mostra cosa indossi in ogni slot. Un numero sotto uno slot: la casa d'aste ha qualcosa di meglio. Passa il cursore su uno slot per vedere perché non ha nulla.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "Spunta una riga per metterla nella tua lista Miglioramenti, togli la spunta per rimuoverla. La stella è la scelta di GoldCap.",
  ["Weighing the auction house"] = "Pesatura della casa d'aste",
  ["You wear a two-hander, so the off hand stays empty."] = "Indossi un'arma a due mani, quindi la mano secondaria resta vuota.",
  ["You wear → best buy"] = "Indossi → miglior acquisto",
  ["Your DPS %s → %s (+%d%%)"] = "Il tuo DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "La scelta per la mano principale è un'arma a due mani.",
  ["lvl %d"] = "liv. %d",
  ["up to %s of %s"] = "fino a %s di %s",
  ["Equip"] = "Indossa",
  ["You cannot change gear in combat."] = "Non puoi cambiare equipaggiamento in combattimento.",
  ["%d points"] = "%d punti",
  ["1 point"] = "1 punto",
  ["HERO looks for"] = "HERO cerca",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "Indossi",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "Sostituisce %s",
  ["Empty slot"] = "Slot vuoto",
  ["Best set"] = "Set migliore",
  ["Click the row for other choices"] = "Clicca la riga per altre scelte",
  ["Shift: full tooltips"] = "Maiusc: tooltip completi",
  ["%d more"] = "altri %d",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "Tutto il tuo equipaggiamento",
  ["Each stat now and with the set on"] = "Ogni statistica ora e con il set indossato",
  ["What the gear itself gives, without talents and buffs."] = "Quello che dà l'equipaggiamento da solo, senza talenti e benefici.",
  ["%d more stats"] = "altre %d statistiche",
  ["1 more stat"] = "1 altra statistica",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "Fatto",
  ["Your pick"] = "Tua scelta",
  ["Level %d"] = "Livello %d",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "Un pezzo per slot va nella tua lista BUY. Clicca quello pieno per togliere %s.",
  ["All of them on your BUY list"] = "Tutti nella tua lista BUY",
  ["One of them on your BUY list for %s"] = "Uno di questi nella tua lista BUY per %s",
  ["%d of them on your BUY list for %s"] = "%d di questi nella tua lista BUY per %s",
  ["Your choice for this slot."] = "La tua scelta per questo slot.",
  ["For later: the set buys only what you can wear at your level."] = "Per dopo: il set compra solo ciò che puoi indossare al tuo livello.",
  ["Another choice for this slot."] = "Un'altra scelta per questo slot.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "Proprio ora",
  ["%s ago"] =
    "%s fa",
  ["shows after %d min"] =
    "appare dopo %d min",
  ["in %d min"] =
    "tra %d min",
  ["under %d min"] =
    "meno di %d min",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "Una scheda bottino appare per un oggetto che vale %s o più, o di qualità rara o superiore.",
  ["Loot cards are off."] =
    "Le schede bottino sono disattivate.",
  ["farming for %s"] =
    "in farm da %s",
  ["NOW"] =
    "ORA",
  ["New session"] =
    "Nuova sessione",
  ["looted"] =
    "raccolte",
  ["if you sell it all there"] =
    "se vendi tutto lì",
  ["Items on the AH"] =
    "Oggetti all'asta",
  ["after the AH's %d%% cut"] =
    "dopo la commissione del %d%% dell'asta",
  ["Best loot"] =
    "Bottino migliore",
  ["Where"] =
    "Dove",
  ["No items with a price yet."] =
    "Ancora nessun oggetto con un prezzo.",
  ["Sells better on the AH"] =
    "Si vende meglio all'asta",
  ["Sells better at a vendor"] =
    "Si vende meglio al mercante",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "Oro all'ora, bottino migliore e dove fai farm appaiono qui mentre fai farm.",
  ["When"] =
    "Quando",
  ["Time"] =
    "Tempo",
  ["Earned"] =
    "Guadagnato",
  ["Last sessions"] =
    "Ultime sessioni",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "Una sessione finisce dopo dieci minuti senza bottino, quando esci dal gioco o con Nuova sessione. Le ultime dieci restano salvate.",
  ["No finished sessions yet."] =
    "Ancora nessuna sessione finita.",
  ["Nothing farmed yet"] =
    "Ancora niente farm",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "Raccogli un bottino qualsiasi e una sessione parte da sola. Qui vedrai l'oro all'ora, il tuo bottino migliore, dove hai fatto farm e le tue ultime dieci sessioni.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "Già sparito: qualcuno l'ha comprato prima, o la casa d'aste non ce l'ha più",
  ["Weapons"] =
    "Armi",
  ["Cloth"] =
    "Stoffa",
  ["Leather"] =
    "Cuoio",
  ["Mail"] =
    "Maglia",
  ["Plate and other armor"] =
    "Piastre e altre armature",
  ["Recipes"] =
    "Ricette",
  ["Pets"] =
    "Mascotte",
  ["Other items"] =
    "Altri oggetti",
  ["All items"] =
    "Tutti gli oggetti",
  ["%d kinds"] =
    "%d tipi",
  ["Show on ITEMS"] =
    "Mostra su ITEMS",
  ["Show everything"] =
    "Mostra tutto",
  ["Min profit per item"] =
    "Profitto min. per oggetto",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "Qui scegli anche il profitto minimo per oggetto. Ora: %s.",
  ["Show deals from %s"] =
    "Mostra offerte da %s",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "Imposta il profitto minimo di questa bacheca su %s. Puoi cambiarlo quando vuoi nelle Impostazioni.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "Scegli cosa mostra la bacheca ITEMS. Tra una scansione e l'altra lo sniper legge solo le armi e le armature spuntate, così le loro offerte arrivano prima. Ricette, mascotte e altri oggetti arrivano sempre dalla scansione completa ogni 15 minuti: togliere la spunta li nasconde soltanto. Gli oggetti fissati si vedono sempre.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "Mostra e compra un affare solo se è almeno così sotto il mercato. Sotto il prezzo del mercante, il tuo prezzo, un gruppo che segui e gli oggetti fissati restano visibili. 0 significa qualsiasi sconto.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "Non spendere mai più di questo oro in un solo acquisto. Il tasto DEALS non compra mai oltre. 0 significa nessun limite.",
  ["%d sold"] = "venduto %d",
  ["%d unsold"] = "invenduto %d",
  ["%d up now"] = "ora in vendita %d",
  ["Listed once: %s."] = "Messo in vendita una volta: %s.",
  ["Listed %d times: %s."] = "Messo in vendita %d volte: %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "Rischio alto: un solo acquisto può prendere fino al %d%% del tuo oro. Se non si rivende, quell'oro resta bloccato.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "Le tue statistiche: %s",
  ["Your DPS %s → %s (-%d%%)"] = "Il tuo DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "Ciò che serve alla mia specializzazione",
  ["Stats I pick"] = "Quelle che scelgo io",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO spende il tuo oro per avere il massimo delle statistiche che scegli. Il resto non conta.",
  ["More stats"] = "Altre statistiche",
  ["Fewer stats"] = "Meno statistiche",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "Scegline almeno una. Fino ad allora HERO cerca ciò che serve alla tua specializzazione.",
  ["Your weapon gives way only to one that hits about as hard."] =
    "La tua arma lascia il posto solo a una che colpisce più o meno altrettanto forte.",
  ["What matters more"] = "Cosa conta di più",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "Con ×1 contano tutte allo stesso modo. Con ×2 HERO conta quella statistica il doppio.",
  ["The list changes as you click"] = "La lista cambia a ogni clic",
  ["Not an upgrade: none of the stats you picked"] =
    "Non è un miglioramento: nessuna delle statistiche che hai scelto",
  ["Your DPS"] = "Il tuo DPS",
  ["HERO now looks for: %s"] = "HERO ora cerca: %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] =
    "Scrivi le statistiche che vuoi, per esempio /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "Prezzo abbassato",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "È tornato %d volte di fila. Questa settimana i giocatori l'hanno pagato circa %s, quindi VENDI lo mette a %s invece di %s.",
  ["Type your own price to change it."] = "Scrivi il tuo prezzo per cambiarlo.",
  ["Lower the price of gear that keeps coming back"] =
    "Abbassa il prezzo dell'equipaggiamento che continua a tornare",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "Quando un pezzo con un suffisso, come «dell'Orso», continua a tornare invenduto e costa molto più di quanto i giocatori l'hanno pagato questa settimana, VENDI lo mette a meno, mai sotto quanto ti è costato. Richiede GoldCap Companion.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "PAGATO",
  ["TIME LEFT"] = "TEMPO",
  ["CHEAPEST"] = "PIÙ BASSO",
  ["HELD BACK %d"] = "TRATTENUTI %d",
  ["POST passes these by. Click one to post it yourself."] = "VENDI li salta. Clicca su uno per venderlo tu.",
  ["How often it sells"] = "Quanto spesso si vende",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "Delle inserzioni di questo oggetto terminate di recente, quante sono state vendute, da goldcap.gg. Un trattino vuol dire che ne sono terminate troppo poche per dirlo.",
  ["Time left"] = "Tempo rimasto",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "Quanto manca alla scadenza del primo dei tuoi lotti di questo oggetto. Un lotto invenduto torna per posta e il suo deposito è perso.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "RICEVI meno quanto hai pagato questa merce. Si vede solo finché GoldCap sa quanto l'hai pagata tutta.",
  ["%d min"] = "%d min",
  ["YOU GET"] = "RICEVI",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] =
    "Con 0 compare ogni affare, per quanto piccolo sia lo sconto.",
  ["A whole stack earns at least"] = "Una pila intera rende almeno",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "Appena COMPRA mostra un fulmine. Se disattivato, apre prima una finestra per confermare.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "A 0 conta qualsiasi ribasso. I lotti molto sotto il loro valore entrano sempre in coda.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "Dal mercante: gli oggetti per cui un mercante paga quanto la casa d'aste.",
  ["Auction"] = "Asta",
  ["BUY buys in one click"] = "COMPRA compra con un clic",
  ["Beside the game's own windows"] = "Accanto alle finestre del gioco",
  ["Best"] = "Migliore",
  ["Best takes the vendor or the auction house, whichever pays more."] =
    "Migliore prende il venditore o la casa d'aste, quello che paga di più.",
  ["By the stats that matter for you on the HERO tab."] =
    "In base alle statistiche che contano per te nella scheda HERO.",
  ["Cancel when undercut by more than"] = "Annulla se il ribasso supera",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "Le inserzioni più economiche del tuo prezzo, in ore di vendite normali. Oltre, l'affare viene rifiutato.",
  ["Count what you loot at"] = "Conta il bottino secondo",
  ["Deals"] = "Affari",
  ["Drag it anywhere on the screen."] = "Trascinala dove vuoi sullo schermo.",
  ["Each item takes"] = "Ogni oggetto occupa",
  ["Each material with its price and its chance."] = "Ogni materiale con il suo prezzo e la sua probabilità.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "Ogni scatto della rotellina sulla finestra d'acquisto preme il suo pulsante principale: Verifica, Compra o Conferma.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "Per le merci vendute a pile. GoldCap ne compra meno quando si vendono lentamente.",
  ["For items that have no time of their own."] = "Per gli oggetti senza una durata propria.",
  ["For one item. Rare and better items always show."] =
    "Per un oggetto. Gli oggetti di qualità rara o superiore compaiono sempre.",
  ["From 90 to 130."] = "Da 90 a 130.",
  ["From this price"] = "Da questo prezzo",
  ["Gold"] = "Oro",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap sceglie un prezzo che vende. Pareggia prende il più economico, Ribassa va appena sotto.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "Aiuta «Dove farmare» su goldcap.gg. Il nome del tuo personaggio non viene mai inviato.",
  ["Herbs, ore, cloth, potions and other goods."] = "Erbe, minerali, stoffa, pozioni e altre merci.",
  ["Highest price to pay"] = "Prezzo massimo da pagare",
  ["Hours a wall may take to sell"] = "Ore per smaltire un muro",
  ["How GoldCap looks"] = "Aspetto di GoldCap",
  ["How long"] = "Durata",
  ["How many items in your bags fetch more on the auction house."] =
    "Quanti oggetti nelle tue borse rendono di più alla casa d'aste.",
  ["In 24 hours. The price to sell at is then lowered."] =
    "In 24 ore. Il prezzo di vendita viene allora abbassato.",
  ["In a narrow window it is always two lines."] = "In una finestra stretta sono sempre due righe.",
  ["In gold, after the auction house takes its cut."] = "In oro, dopo la commissione della casa d'aste.",
  ["In one buy, take at most"] = "Per acquisto, al massimo",
  ["In the last 24 hours. A falling price may keep falling."] =
    "Nelle ultime 24 ore. Un prezzo in calo può continuare a scendere.",
  ["It earns at least"] = "Rende almeno",
  ["It is cheaper than usual by"] = "È più economico del solito del",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "Compare con il prezzo e riproduce il suono dell'affare. Cliccala per chiuderla.",
  ["It then follows the game's master volume."] = "Segue allora il volume generale del gioco.",
  ["Items you chose to keep"] = "Oggetti che hai scelto di tenere",
  ["Its profit is at least"] = "Il profitto è almeno",
  ["Its quality is at least"] = "La qualità è almeno",
  ["Leave it empty for no limit."] = "Lascialo vuoto per nessun limite.",
  ["Loot and farm"] = "Bottino e farm",
  ["Match"] = "Pareggia",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "Mai sotto quanto l'hai pagato. Richiede GoldCap Companion.",
  ["Nine to choose from. Changes after a reload."] = "Nove tra cui scegliere. Cambia dopo un ricaricamento.",
  ["Of the gold on you."] = "Dell'oro che hai con te.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "Del prezzo abituale. Al 130%, una riga può essere fino al 30% più cara, e il resto aspetta.",
  ["Of what you pay for it."] = "Di quanto paghi.",
  ["On average, at today's prices."] = "In media, ai prezzi di oggi.",
  ["On the BUY tab"] = "Nella scheda BUY",
  ["On the DEALS list"] = "Nella lista DEALS",
  ["One item earns at least"] = "Un oggetto rende almeno",
  ["One line"] = "Una riga",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "Una riga mostra il doppio degli oggetti. Due righe mettono i dettagli sotto il nome.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "Un gradino sopra il più economico, quando la casa d'aste dice che si vende altrettanto in fretta.",
  ["Open GoldCap too"] = "Apri anche GoldCap",
  ["Panel at professions"] = "Pannello delle professioni",
  ["Part of your gold"] = "Parte del tuo oro",
  ["Pick one to hear it."] = "Scegline uno per ascoltarlo.",
  ["Play a sound"] = "Riproduci un suono",
  ["Play it even when sound effects are off"] = "Riproducilo anche con gli effetti sonori disattivati",
  ["Posting"] = "Vendita",
  ["Purchases"] = "Acquisti",
  ["Put it back"] = "Ripristina",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "Aggiunge un pulsante ROTELLINA accanto ad AGGIORNA. Accendilo, e ogni scatto della rotellina mette in vendita l'oggetto successivo. Si spegne a ogni visita.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "Aggiunge un pulsante ROTELLINA accanto a SCANSIONA. Accendilo, e ogni scatto della rotellina compra l'affare successivo. Si spegne a ogni visita.",
  ["Puts it back in the middle, at its first size."] = "La rimette al centro, alla dimensione iniziale.",
  ["Risk checks"] = "Controllo rischi",
  ["Saved as you change them"] = "Le modifiche si salvano subito",
  ["Sell to vendor card"] = "Scheda «Vendi al mercante»",
  ["Show a card"] = "Mostra una scheda",
  ["Show a deal only if"] = "Mostra un affare solo se",
  ["Show under an item"] = "Mostra sotto un oggetto",
  ["Size and place of the window"] = "Dimensione e posizione della finestra",
  ["Skip it if the price fell by more than"] = "Saltalo se il prezzo è sceso di oltre",
  ["Small window with your gold an hour"] = "Piccola finestra con il tuo oro all'ora",
  ["So you can look away while AUTO works."] = "Così puoi guardare altrove mentre AUTO lavora.",
  ["Start and sound"] = "Avvio e suono",
  ["Start looking for deals"] = "Inizia a cercare affari",
  ["Starting price"] = "Prezzo iniziale",
  ["Stop at your own price"] = "Fermati al tuo prezzo",
  ["Text size"] = "Dimensione del testo",
  ["The Sell to vendor card leaves them out."] = "La scheda «Vendi al mercante» li esclude.",
  ["The list on SELL"] = "L'elenco di SELL",
  ["The same as the game, or one of your own."] = "Quella del gioco, o una a tua scelta.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "Il prezzo abituale in 7 giorni e quanti se ne vendono al giorno. Richiede GoldCap Companion.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "Per usare un tasto, assegna «DEALS: passo successivo» sotto GoldCap in Assegnazione tasti.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "Per usare un tasto, assegna «SELL: metti il prossimo» sotto GoldCap in Assegnazione tasti.",
  ["Tooltips"] = "Tooltip",
  ["Treat a rise as a spike above"] = "Considera impennata un rialzo oltre",
  ["Turns AUTO on for you."] = "Attiva AUTO per te.",
  ["Two lines"] = "Due righe",
  ["Undercut"] = "Ribassa",
  ["Units"] = "Unità",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "Armi, armature, anelli, ricette e mascotte. Dopo la commissione della casa d'aste.",
  ["What disenchanting it gives"] = "Cosa si ottiene disincantandolo",
  ["What disenchanting it is worth"] = "Quanto vale disincantarlo",
  ["What is worth crafting, and your craft queue."] = "Cosa conviene creare, e la tua coda di creazione.",
  ["What it sold for this week"] = "A quanto si è venduto questa settimana",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "Ciò che vende meno di una volta per inserzione o è tornato due volte, e l'equipaggiamento «dell'Orso» e simili.",
  ["When a deal is found"] = "Quando si trova un affare",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "Quando un'inserzione raggiunge un prezzo che hai fissato su goldcap.gg, la scansione si ferma e si apre la sua finestra d'acquisto.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "Se disattivato, aprilo dalla scheda GoldCap in fondo alla casa d'aste, o scrivi /gc sniper.",
  ["When you loot something valuable"] = "Quando raccogli qualcosa di prezioso",
  ["When you open the auction house"] = "Quando apri la casa d'aste",
  ["When you post"] = "Quando metti in vendita",
  ["Whether it is better than what you wear"] = "Se è migliore di ciò che indossi",
  ["Which sound"] = "Quale suono",
  ["While you farm"] = "Mentre farmi",
  ["Window"] = "Finestra",
  ["With %s on you, one buy costs up to %s."] = "Se hai con te %s, un acquisto costa fino a %s.",
  ["Worse items still show when a vendor pays more than they cost."] =
    "Gli oggetti peggiori compaiono comunque se un mercante paga più di quanto costano.",
  ["no limit"] = "nessun limite",
  ["Set back to %s"] = "Torna a %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "%d nascoste dalle tue impostazioni: lo sconto che serve a un'occasione, o l'oro che un acquisto può prendere.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "Solo la parte del tuo oro che un acquisto può prendere ferma questo acquisto. Aumenta la quantità per comprare oltre.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "Questo acquisto prende il %s del tuo oro. Un acquisto può prenderne il %s.",
  ["This buy costs %s. One buy may take %s."] = "Questo acquisto costa %s. Un acquisto può costare %s.",
  ["Costs more than the gold one buy may take."] = "Costa più dell'oro che un acquisto può prendere.",
  ["price went up"] = "il prezzo è salito",
  ["bought or repriced"] = "comprata o riprezzata",
  ["under your minimum profit"] = "sotto il tuo profitto minimo",
  ["you have enough of it"] = "ne hai abbastanza",
  ["cheaper copies are up"] = "ce ne sono di più economici",
  ["reading its market"] = "lettura del suo mercato",
  ["over your gold for one buy"] = "oltre il tuo oro per acquisto",
  ["You already have as many of these as should sell soon. Sell those first."] =
    "Ne hai già quanti dovrebbero vendersene a breve. Vendi prima quelli.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "Nell'elenco ci sono anche le offerte rifiutate dal controllo, ognuna con il motivo. Clicca per nasconderle di nuovo.",
  ["Click to see the deals the check refused, each with the reason."] =
    "Clicca per vedere le offerte rifiutate dal controllo, ognuna con il motivo.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "Le offerte rifiutate restano nell'elenco finché %s in alto è acceso. Cliccalo per nasconderle.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "Nessuna traccia di questo personaggio da %s: il gioco si è chiuso prima di salvare, oppure hai giocato su un altro computer o senza GoldCap. Quello che hai comprato allora non ha un costo in SELL. Il gioco salva solo quando esci o scrivi /reload: scrivi /reload dopo una serie di acquisti.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "GoldCap non ha traccia di una delle ultime sessioni di questo personaggio. Se l'hai comprato allora, non sa quanto hai pagato. Clicca l'oggetto, poi %s.",
}
