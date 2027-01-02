local _, GC = ...

-- French. Terminology follows apps/web/messages/fr.json where the site has the same concept.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.frFR = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · besoin %d · possédé %d · à acheter %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d à %s pièce  (%s au total, %s de commission)%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion garde ça à jour : /goldcap companion.",
  [" · %d keys"] = " · %d clés",
  [" · below cost"] = " · sous le prix d'achat",
  [" · identity unresolved"] = " · identité non résolue",
  [" · stale %ds"] = " · %ds d'ancienneté",
  [". Check again"] = ". Vérifiez à nouveau",
  ["%s · commands (/goldcap works too):"] =
    "%s · commandes (/goldcap marche aussi) :",
  ["open or close the GoldCap window"] =
    "ouvrir ou fermer la fenêtre GoldCap",
  ["scan the auction house now"] =
    "analyser l'hôtel des ventes maintenant",
  ["find gear upgrades on the auction house"] =
    "trouver des améliorations d'équipement à l'hôtel des ventes",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "vos pondérations de caractéristiques, par ex. /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "ce que vos sacs rapportent chez un marchand et à l'hôtel des ventes",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "l'or pour votre monture : fixer le prix, par ex. /gc mount 100g, ou clear, share",
  ["count what you loot: on, off or clear"] =
    "compter votre butin : on, off ou clear",
  ["disenchant your gear one press at a time"] =
    "désenchanter votre équipement, une pression par objet",
  ["what to put in and take out of the Warband Bank"] =
    "quoi déposer dans la banque de bataillon et quoi en retirer",
  ["your recent auction house sales"] =
    "vos dernières ventes à l'hôtel des ventes",
  ["sales and buys over the last 24 hours"] =
    "ventes et achats des dernières 24 heures",
  ["keep prices fresh with GoldCap Companion"] =
    "des prix à jour avec GoldCap Companion",
  ["paste prices copied from goldcap.gg"] =
    "coller des prix copiés depuis goldcap.gg",
  ["which prices GoldCap has and how old they are"] =
    "quels prix GoldCap a, et depuis quand",
  ["what GoldCap does, and how fresh your prices are"] =
    "ce que fait GoldCap, et la fraîcheur de vos prix",
  ["show or hide the GoldCap button by the minimap"] =
    "afficher ou masquer le bouton GoldCap près de la minicarte",
  ["move the window back to the middle of the screen"] =
    "remettre la fenêtre au milieu de l'écran",
  ["%d (whole lot)"] = "%d (lot entier)",
  ["%d ahead of you"] = "%d devant toi",
  ["%d at %s"] = "%d à %s",
  ["%d caps · %s"] = "%d plafonds · %s",
  ["%d days"] = "%d jours",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "%d affaires du dernier scan. Scan pour actualiser",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d écartées : difficiles à revendre, ou sous votre profit min. par achat",
  ["%d held back"] = "%d retenues",
  ["%d hidden: the live check refused them"] = "%d masqués : la vérification en direct les a refusés",
  ["%d hits"] = "%d trouvailles",
  ["%d lines"] = "%d lignes",
  ["%d lots, %s asked"] = "%d lots, %s demandés",
  ["%d of %d"] = "%d sur %d",
  ["%d of %d at or under your cap"] = "%d sur %d à ton plafond ou moins",
  ["%d of %d done"] = "%d sur %d faits",
  ["%d prices in one request · books still loading"] =
    "%d prix en une seule requête · carnets en cours de chargement",
  ["%d refused by live checks. Press %s above to review them"] =
    "%d refusées par la vérification en direct. Cliquez sur %s au-dessus pour les voir",
  ["%d units"] = "%d unités",
  ["1 unit"] = "1 unité",
  ["%d units · %d prices"] = "%d unités · %d prix",
  ["%d · %d/%d covered"] = "%d · %d/%d couverts",
  ["%d/%d covered"] = "%d/%d couverts",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · %s l'unité · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s l'unité    total %s -> %s",
  ["%s ahead"] = "%s devant",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s a besoin d'un nombre, par exemple /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s unités sur %d prix",
  ["%s · %s under market"] = "%s · %s sous le marché",
  ["%s · at market price"] = "%s · au prix du marché",
  ["%s: %d unit%s without a cost"] = "%s : %d unité%s sans prix d'achat",
  ["%s+ ahead"] = "%s+ devant",
  ["%s+, %d prices read"] = "%s+, %d prix lus",
  ["..."] = "...",
  ["1 lot, %s asked"] = "1 lot, %s demandés",
  ["24h trend"] = "Tendance 24 h",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "Un tiret signifie que GoldCap ne connaît pas encore le coût de chaque unité. Il ne le devinera jamais depuis le prix du marché.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "Une piste, pas une promesse : revente à 95% de la valeur de marché importée, pour la quantité que Vérifier approuverait lui-même.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "Si plusieurs achats sont regroupés sur une seule ligne, tous sont supprimés.",
  ["AH answered empty %ds ago"] = "l'hôtel des ventes a répondu vide il y a %ds",
  ["AH value"] = "Valeur HV",
  ["AH, cheapest version"] = "HV, version la moins chère",
  ["AUTO"] = "AUTO",
  ["AUTO · SCANNING"] = "AUTO · SCAN",
  ["AUTO · FULL SCAN"] = "AUTO · SCAN COMPLET",
  ["AVOID"] = "ÉVITER",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "Au-delà de cette hausse sur 24 heures, la valeur de marché est considérée comme une flambée et est atténuée.",
  ["Above your price: quoted %s, your price %s"] = "Au-dessus de ton prix : proposé %s, ton prix %s",
  ["Alert target"] = "Cible de l'alerte",
  ["Alerts"] = "Alertes",
  ["All"] = "Tout",
  ["Archive this run"] = "Archiver cette liste",
  ["Archived"] = "Archivées",
  ["Asks for a second click to confirm."] = "Demande un second clic pour confirmer.",
  ["At a vendor"] = "Chez un marchand",
  ["At your pace you reach it at level %d."] = "À votre rythme, vous l'atteignez au niveau %d.",
  ["At your pace you will be %s short at level 40."] = "À votre rythme, il vous manquera %s au niveau 40.",
  ["At your price"] = "À ton prix",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "L'hôtel des ventes n'a pas répondu. GoldCap redemande de lui-même.",
  ["Auction House is not open"] = "L'hôtel des ventes n'est pas ouvert",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "Auto : maintient le scan complet en continu et cède la place dès que vous achetez, cherchez vous-même à l'hôtel des ventes, ou regardez votre courrier. Cliquez pour basculer.",
  ["Avoid"] = "À éviter",
  ["BUY %d"] = "ACHETER %d",
  ["BUY (unverified)"] = "ACHETER (non vérifié)",
  ["Background check"] = "Vérification en arrière-plan",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "Blizzard n'a pas encore publié le coût de la monte. Tapez /gc mount et le coût que vous prévoyez.",
  ["Blizzard's price: %s"] = "Prix de Blizzard : %s",
  ["Blizzard's price: %s · %d s left"] = "Prix de Blizzard : %s · encore %d s",
  ["Bought"] = "Acheté",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "Le seuil de rentabilité est le prix le plus bas qui couvre encore votre coût après la commission. En dessous, vous perdez de l'argent.",
  ["Bundled %s data"] = "Données %s fournies",
  ["Bundled data"] = "Données fournies",
  ["Buy"] = "Acheter",
  ["Buy it whole instead"] = "L'acheter entier plutôt",
  ["Buy less"] = "Achète moins",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "Achats : %s · %d lignes · %d à acheter · %d chez le marchand · dépensé %s · reste ~%s",
  ["Buy: no run selected."] = "Achats : aucune liste choisie.",
  ["CANCEL %d"] = "ANNULER %d",
  ["CANCEL LOT?"] = "ANNULER LE LOT ?",
  ["CANCELLING…"] = "ANNULATION…",
  ["CONFIRM"] = "CONFIRMER",
  ["COST"] = "COÛT",
  ["Can't price this"] = "Prix non fiable",
  ["Cancel"] = "Annuler",
  ["Cancel lot"] = "Annuler",
  ["Cancel lot?"] = "Annuler ?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "Annuler ce lot et perdre la caution. Clique à nouveau pour confirmer",
  ["Cancel timed out"] = "Délai dépassé pour l'annulation",
  ["Cancelling lot…"] = "Annulation du lot…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "Annule cette enchère en cours. Elle n'est PAS remise en vente. La caution est perdue et les objets reviennent par courrier ; remettez-les en vente depuis cette ligne à leur arrivée.",
  ["Cannot post this position"] = "Impossible de mettre cette position en vente",
  ["Cannot remove this entry"] = "Impossible de supprimer cette entrée",
  ["Cannot repost this lot"] = "Impossible de remettre ce lot en vente",
  ["Cap for %s"] = "Plafond pour %s",
  ["Cap: %d%%"] = "Plafond : %d%%",
  ["Capped by how fast this actually sells, not by your wallet."] =
    "Limité par la vitesse réelle de vente, pas par ta bourse.",
  ["Change the cap…"] = "Changer le plafond…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "Il reste des enchères moins chères, mais au rythme de cet objet elles partent en quelques heures.",
  ["Check"] = "Vérifier",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "Vérifier recalcule à partir du carnet d'ordres en direct avant que l'or ne bouge, et peut donner moins (ou refuser) si le marché a bougé depuis votre dernier import.",
  ["Checked against the live order book a moment ago."] =
    "Vérifié à l'instant sur le carnet d'ordres en direct.",
  ["Checked: %d of the top %d on screen"] = "Vérifiées : %d sur les %d premières à l'écran",
  ["Checking prices…"] = "Vérification des prix…",
  ["Checking prices: waiting for the Auction House…"] = "Vérification des prix : en attente de l'hôtel des ventes…",
  ["Checking this item's price…"] = "Vérification du prix de cet objet…",
  ["Checking..."] = "Vérification...",
  ["Clear to buy"] = "Feu vert pour acheter",
  ["Click Confirm to post"] = "Clique sur Confirmer pour mettre en vente",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "Un nouveau clic annule l'enchère en cours. Elle n'est pas remise en vente : la caution est perdue et les objets reviennent par courrier plutôt que directement dans vos sacs.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "Un nouveau clic supprime définitivement ce coût saisi à la main.",
  ["Close"] = "Fermer",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "Companion garde les prix à jour : /goldcap companion",
  ["Companion sync rejected:"] = "Synchronisation Companion refusée :",
  ["Confirm"] = "Confirmer",
  ["Confirm the cancel"] = "Confirmer l'annulation",
  ["Confirm the removal"] = "Confirmer la suppression",
  ["Copy vendor list"] = "Copier la liste du marchand",
  ["Cost per unit"] = "Coût par unité",
  ["Cost unknown for %d of %d"] = "Prix d'achat inconnu pour %d sur %d",
  ["Costs more than your per-buy wallet limit allows."] =
    "Coûte plus que ne l'autorise votre limite par achat.",
  ["Could not read that amount. Type it like 12g 50s."] = "Montant illisible. Écrivez-le comme 12g 50s.",
  ["Don't skip"] = "Ne plus ignorer",
  ["Everything here is bought"] = "Tout est acheté ici",
  ["From goldcap.gg: manage it there"] = "De goldcap.gg : gère-la là-bas",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "GoldCap compte maintenant ce qui tombe de ce que vous pillez, pour les taux de butin sur goldcap.gg. Il garde les noms des créatures, des objets et des lieux, jamais ceux des joueurs. Le Companion les partagera quand cette partie sera publiée. Tapez /gc loot off pour arrêter.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "Avec le Companion associé, vos sessions de farm vont sur goldcap.gg. Où farmer > Mes farms les montre avec l'or par heure de chaque lieu, et elles comptent dans l'or par heure de chaque lieu pour tout le monde. Sont envoyés : temps, zones et donjons, les endroits de la carte où vous avez pillé, butin, niveau, classe, compétence en minage et en herboristerie et taille du groupe, jamais le nom de votre personnage. Les sessions déjà gardées partent aussi.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "Avec le Companion associé, vos farms apparaissent sur goldcap.gg, dans Où farmer > Mes farms, avec l'or par heure de chaque lieu. Ils comptent aussi dans l'or par heure de chaque lieu pour tout le monde, jamais avec le nom de votre personnage.",
  ["Turn it off in %s."] =
    "À désactiver dans %s.",
  ["Share farm sessions"] =
    "Partager les sessions de farm",
  ["Sharing off"] =
    "Partage désactivé",
  ["Farm sessions are no longer shared."] =
    "Les sessions de farm ne sont plus partagées.",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "Objets de vos sacs qui valent plus à l'hôtel des ventes que chez un marchand : %d (%s de plus).",
  ["Items still loading: %d. Open this again in a moment."] =
    "Objets encore en chargement : %d. Rouvre ceci dans un instant.",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "Le comptage du butin est désactivé. Tapez /gc loot clear pour supprimer ce qui a été enregistré.",
  ["Loot counting is on."] = "Le comptage du butin est activé.",
  ["Loot record cleared."] = "Journal de butin supprimé.",
  ["Market"] = "Marché",
  ["Mount cost cleared."] = "Coût de la monture effacé.",
  ["Mount cost set to %s."] = "Coût de la monture fixé à %s.",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "Aucun scan contenant de l'équipement pour l'instant. Ouvre l'hôtel des ventes et laisse GoldCap le scanner.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "Pas encore de pondérations pour ta classe. Définis-les ainsi : /gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] =
    "Rien à l'hôtel des ventes ne dépasse ce que tu portes à ton niveau.",
  ["Nothing on this list matches."] = "Rien ne correspond dans cette liste.",
  ["Over cap"] = "Au-dessus du plafond",
  ["PRICE EACH"] = "PRIX À L'UNITÉ",
  ["Play a little longer for an estimate of your pace."] =
    "Jouez encore un peu pour une estimation de votre rythme.",
  ["RAISE CAP TO %s"] = "PLAFOND À %s",
  ["SET CAP TO %s"] = "PLAFOND : %s",
  ["ROAD TO 40"] = "EN ROUTE VERS LE NIVEAU 40",
  ["Raise cap to %s"] = "Monter le plafond à %s",
  ["Restore %s"] = "Restaurer %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] =
    "En route vers le niveau 40 avec GoldCap : %s sur %s pour ma monture (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "En route vers le niveau 40 : %s sur %s (or %s, sacs %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "En route vers le niveau 40 : vous avez %s (or %s, sacs %s).",
  ["Runs"] = "Listes",
  ["Set cap"] = "Fixer le plafond",
  ["Skip"] = "Ignorer",
  ["Skip for now"] = "Ignorer pour l'instant",
  ["Skipped"] = "Ignoré",
  ["Split into reagents (craft %d×)"] = "Diviser en composants (fabriquer %d×)",
  ["Stat weights: %s"] = "Pondérations : %s",
  ["The rest is skipped for now"] = "Le reste est ignoré pour l'instant",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "Ce client ne fournit pas les caractéristiques des objets, GoldCap ne peut donc pas comparer l'équipement.",
  ["This lot holds more units than your Max units per buy."] =
    "Ce lot contient plus d'unités que ton « Unités max. par achat ».",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "Lot suivant de la file d'annulation introuvable. Réessaie",
  ["DISC"] = "REMISE",
  ["DONE"] = "TERMINÉ",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "Supprime un coût saisi à la main dans Définir le coût, jamais un achat que GoldCap a lui-même capturé ou rattaché à votre courrier.",
  ["Discount"] = "Remise",
  ["Discount vs market value from your GoldCap import"] =
    "Remise par rapport à la valeur de marché de votre import GoldCap",
  ["Duration"] = "Durée",
  ["Enlarge the window to see details"] = "Agrandissez la fenêtre pour voir les détails",
  ["Enter a whole quantity"] = "Saisis une quantité entière",
  ["Enter an exact positive cost"] = "Saisis un prix d'achat exact et positif",
  ["Entry price (avg fill)"] = "Prix d'entrée (exécution moy.)",
  ["Entry total"] = "Total à l'entrée",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "Tout le reste est bon. Avec plus d'or sur ce personnage, ce serait un achat.",
  ["FIFO allocations"] = "Affectations FIFO",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "Récupération d'un prix frais pour cet objet. Réappuie sur Vendre dans un instant",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "Récupération d'un prix frais pour ce lot. Réappuie sur Annuler dans un instant",
  ["Finish the pending post first"] = "Termine d'abord la mise en vente en cours",
  ["Finish the pending post or repost first"] =
    "Termine d'abord la mise en vente ou la remise en vente en cours",
  ["Full pass over them: %.1fs"] = "Passage complet : %.1fs",
  ["Full pass over them: measuring..."] = "Passage complet : mesure en cours...",
  ["Gold tied up"] = "Or immobilisé",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] =
    "GoldCap ne peut pas déterminer de quelle pile de sac il s'agit",
  ["GoldCap data age"] = "Ancienneté des données GoldCap",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap revérifie les %d lignes contre l'hôtel des ventes en direct, environ toutes les %d s. Les lignes refusées sont masquées. L'achat reste toujours un clic que vous faites.",
  ["GoldCap value"] = "Valeur GoldCap",
  ["GoldCap: Import realm prices"] = "GoldCap : Importer les prix du royaume",
  ["GoldCap's"] = "de GoldCap",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "La suggestion de GoldCap pour cet objet, et le prix qu'il utiliserait.",
  ["Gone"] = "Parti",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "Grisé signifie que la cotation a vieilli ; Vendre et Repost la rafraîchissent avant d'agir.",
  ["HIDDEN 0"] = "MASQUÉES 0",
  ["HOLDING %d"] = "À GARDER %d",
  ["Held back from cancelling"] = "Retenu de l'annulation",
  ["Held back from the queue"] = "Retenu de la file",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "Combien d'heures de ventes normales un mur sous votre prix de sortie peut tenir avant que l'affaire ne soit refusée.",
  ["ITEM"] = "OBJET",
  ["If it clears"] = "Si ça s'écoule",
  ["Import"] = "Importer",
  ["Import failed:"] = "Échec de l'import :",
  ["Import from goldcap.gg to arm the sniper"] = "Importez depuis goldcap.gg pour armer le sniper",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "Installez le GoldCap Companion gratuit pour garder les prix à jour automatiquement (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "C'est le prix à battre pour vendre vite, pas la valeur de l'objet. Un vendeur pressé peut descendre bien en dessous de la valeur, et GoldCap refusera de le suivre : voyez WHAT TO DO pour le prix auquel il mettrait réellement en vente.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "Il n'inventera pas un coût à partir du prix du marché : le profit reste inconnu tant que vous n'en saisissez pas un.",
  ["Item"] = "Objet",
  ["Item %d"] = "Objet %d",
  ["Item level %d, below the %d your price is for"] =
    "Niveau d'objet %d, sous le %d visé par ton prix",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Items : équipement, mascottes et recettes évalués par rapport à la référence régionale de ton import. La vitesse de vente n'est jamais mesurée, donc ils ne passent jamais SÛR. L'achat, c'est à toi de décider, et GoldCap ne les vérifie que tant que ce tableau est ouvert.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Flips : équipement, mascottes et recettes évalués par rapport à la référence régionale de ton import. La vitesse de vente n'est jamais mesurée, donc ils ne passent jamais SÛR. L'achat, c'est à toi de décider, et GoldCap ne les vérifie que tant que ce tableau est ouvert.",
  ["LISTED"] = "EN VENTE",
  ["Language"] = "Langue",
  ["Language changed. Type /reload to apply it everywhere."] =
    "Langue changée. Tapez /reload pour l'appliquer partout.",
  ["Skin"] = "Thème",
  ["Reload now"] = "Recharger maintenant",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "le thème choisi n'a pas pu être appliqué, cette session utilise le thème GoldCap",
  ["Last post may still go up. Wait a minute"] = "Le dépôt peut aboutir. Attends une minute",
  ["Level 40 reached: %s to go."] = "Niveau 40 atteint : il vous manque encore %s.",
  ["Last result: %ds ago"] = "Dernier résultat : il y a %ds",
  ["Last result: none yet this visit"] = "Dernier résultat : aucun pour cette visite",
  ["Listed"] = "En vente",
  ["Listed, all versions"] = "En vente, toutes versions",
  ["Listed at %s, far below market. Repost."] =
    "En vente à %s, bien sous le marché. Remets en vente.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "Mis en vente à ton prix fixé sur goldcap.gg ou en dessous. Sa revente, c'est à toi d'en juger.",
  ["Listings"] = "Ventes",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "Met cet objet en vente au prix de sa ligne : tout le sac pour une marchandise, une pile pour un objet normal, ou le nombre sous QUANTITÉ.",
  ["Live ask"] = "Prix en direct",
  ["Lot cancelled; wait for it to return to bags"] =
    "Lot annulé ; attends qu'il revienne dans les sacs",
  ["MARKET"] = "MARCHÉ",
  ["MARKET / UNIT"] = "MARCHÉ / UNITÉ",
  ["MATCH"] = "ÉGALER",
  ["Market per unit"] = "Marché à l'unité",
  ["Market reference"] = "Référence de marché",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "Sur %s, ignorer un achat si l'achat entier ne rapporte pas au moins ce montant après la commission de l'HV. Saisis-le ainsi : 20c, 5s ou 1g. 0 veut dire aucun minimum.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "Sur %s, ignorer un objet si la pièce ne rapporte pas au moins ce montant après la commission de l'HV. Saisis-le ainsi : 45s, 1g ou 1g 50s. 0 veut dire aucun minimum.",
  ["%d found under your %s minimum profit."] = "%d trouvailles sous ton profit minimum de %s.",
  ["Lower it in Settings to see them."] = "Baisse-le dans les Réglages pour les voir.",
  ["%d hidden: under your %s minimum profit"] = "%d masqués : sous ton profit minimum de %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "Saisis-le avec une unité : 50c, 5s ou 1g",
  ["To buy"] = "À acheter",
  ["To craft"] = "À fabriquer",
  ["Total: %s"] = "Total : %s",
  ["Unknown stat %s. Use one of: %s"] = "Caractéristique inconnue %s. Utilise l'une de : %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "Améliorations pour ton équipement à l'hôtel des ventes : %d. Tape /gc upgrades pour les voir.",
  ["Use the default cap"] = "Plafond par défaut",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "À partir de 5 %, une piste sous le prix du marchand peut utiliser la moitié de ta bourse, une sous le marché le quart, ou cette part si plus grande.",
  ["Missing cost"] = "Coût manquant",
  ["NO LIVE PRICE YET"] = "PAS ENCORE DE PRIX EN DIRECT",
  ["YOUR LISTS"] = "TES LISTES",
  ["NOTHING TO CANCEL"] = "RIEN À ANNULER",
  ["Needs a live price check before it can be bought."] =
    "Nécessite une vérification du prix en direct avant tout achat.",
  ["Needs gold"] = "Il faut de l'or",
  ["Never spend more than this share of your gold on one purchase."] =
    "Ne jamais dépenser plus que cette part de votre or pour un seul achat.",
  ["No answer yet, listening for a minute"] = "Pas de réponse, on écoute encore une minute",
  ["No deals passed the safety checks right now."] =
    "Aucune affaire ne passe les vérifications de sécurité pour l'instant.",
  ["No deals to show, and no realm prices yet."] =
    "Aucune affaire à afficher, et pas encore de prix du royaume.",
  ["No deals yet."] = "Pas encore d'affaires.",
  ["No exact auction key"] = "Pas de clé d'enchère exacte",
  ["No exact bag stack"] = "Pas de pile de sac exacte",
  ["No exact bag variant"] = "Pas de variante de sac exacte",
  ["No live listings came back for this item."] =
    "Aucune enchère active n'est revenue pour cet objet.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "Pas encore de prix de référence régional pour cet objet. Réimporte dès que goldcap.gg en publie un.",
  ["No safe resale price could be worked out."] = "Impossible d'établir un prix de revente sûr.",
  ["No sales data for this item."] = "Aucune donnée de vente pour cet objet.",
  ["Not enough gold on this character to buy what GoldCap finds"] = "Pas assez d'or sur ce personnage pour acheter ces affaires",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "Pas assez d'or pour ces affaires. Vos sacs valent %s à l'hôtel des ventes : mettez-les en vente dans SELL.",
  ["Not enough units on the Auction House to fill that quantity."] =
    "Pas assez d'unités à l'hôtel des ventes pour cette quantité.",
  ["The deposit outweighs the gain and is lost if unsold"] = "La caution dépasse le gain et est perdue sans vente",
  ["Nothing is being held back."] = "Rien n'est retenu.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "Après cet achat il ne reste rien contre quoi vendre : il n'y a donc pas de prix de sortie.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "Aucune vente n'atteint le niveau d'objet sur lequel le prix de référence a été mesuré.",
  ["Nothing listed on the AH right now"] = "Rien en vente à l'hôtel des ventes pour l'instant",
  ["Nothing to sell"] = "Rien à vendre",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "Rien à mettre en vente dans tes sacs. Achète dans l'onglet Deals ou récupère ton courrier : tout ce que tu peux vendre apparaît ici avec un prix prêt.",
  ["No auctions up"] = "Aucune enchère en cours",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "Aucune enchère active sur ce personnage. Ce que tu mets en vente apparaît ici, avec ce qu'il faut annuler et ce qu'il faut laisser.",
  ["No match"] = "Aucun résultat",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "Rien dans cet onglet ne correspond à cette recherche. Vide le champ pour tout voir.",
  ["Still pricing"] = "Prix en cours",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "L'hôtel des ventes répond encore. Les objets apparaissent ici à mesure que leurs prix arrivent.",
  ["Every cost is known"] = "Tous les coûts sont connus",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "Pour tout ce qui est dans tes sacs, ce que tu as payé est déjà enregistré. Désactive NO COST pour tout voir.",
  ["Nothing queued to cancel"] = "Rien à annuler dans la file",
  ["Nothing queued to post"] = "Rien à mettre en vente dans la file",
  ["Nothing to remove"] = "Rien à supprimer",
  ["ON THE AUCTION HOUSE"] = "À L'HÔTEL DES VENTES",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "Un scan unique de tout l'hôtel des ventes via des requêtes paginées. Prend environ 15 à 60 secondes sur les royaumes chargés. Aucun délai : relancez quand vous voulez.",
  ["Open the Auction House first."] = "Ouvrez d'abord l'hôtel des ventes.",
  ["Open the Auction House to begin scanning."] =
    "Ouvrez l'hôtel des ventes pour lancer le scan.",
  ["Open the deals board. /gc for commands."] = "Ouvre le tableau des affaires. /gc pour les commandes.",
  ["POSTING…"] = "MISE EN VENTE…",
  ["PRICE"] = "PRIX",
  ["PRICE ROSE %.1fx"] = "LE PRIX A MONTÉ DE %.1fx",
  ["PRICED TOO LOW %d"] = "TROP BAS %d",
  ["PRICING…"] = "PRIX…",
  ["PROFIT"] = "PROFIT",
  ["PROFIT / UNIT"] = "BÉNÉFICE / UNITÉ",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "Associez ou mettez à jour le GoldCap Companion pour voir les bénéfices de goldcap.gg",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "Collez la chaîne de votre royaume depuis goldcap.gg et appuyez sur Import.",
  ["Per-unit price of this auction"] = "Prix unitaire de cette enchère",
  ["Coins"] =
    "Pièces",
  ["Whisper"] =
    "Chuchotement",
  ["Map ping"] =
    "Signal sur la carte",
  ["Ready check"] =
    "Appel",
  ["Position scope changed"] = "Périmètre de la position modifié",
  ["Post"] = "Vendre",
  ["Post above the cheapest"] = "Poster au-dessus du moins cher",
  ["Post confirmation expired"] = "Confirmation de mise en vente expirée",
  ["SELL: post next"] = "SELL : publier le suivant",
  ["SELL: next item"] = "SELL : objet suivant",
  ["SELL: previous item"] = "SELL : objet précédent",
  ["SELL: skip item"] = "SELL : passer l'objet",
  ["Posted"] = "Mis en vente",
  ["Posting failed"] = "Échec de la mise en vente",
  ["Posting unavailable"] = "Mise en vente indisponible",
  ["Posting…"] = "Envoi…",
  ["Press Full Scan to find deals."] = "Appuyez sur Scan pour trouver des affaires.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "Appuyez sur Scan pour parcourir tout l'hôtel des ventes une fois, ou sur Auto pour scanner en continu.",
  ["Previous removal selection cleared"] = "Sélection de suppression précédente effacée",
  ["Previous repost selection cleared"] = "Sélection de remise en vente précédente effacée",
  ["Price"] = "Prix",
  ["Priced from bundled sample data, not from your realm."] =
    "Prix issu des données d'exemple fournies, pas de votre royaume.",
  ["Prices up to date"] = "Prix à jour",
  ["Prices up to date · %d did not answer"] = "Prix à jour · %d sans réponse",
  ["Pricing %d/%d…"] = "Cotation %d/%d…",
  ["Pricing paused while you use the Auction House"] = "Cotation en pause pendant que tu utilises l'hôtel des ventes",
  ["Pricing…"] = "Cotation…",
  ["Profit"] = "Profit",
  ["Profit per unit"] = "Profit par unité",
  ["No profit figure for this sale."] = "Aucun bénéfice chiffré pour cette vente.",
  ["Purchases are turned off in this build."] = "Les achats sont désactivés dans cette version.",
  ["Press Buy again to buy this quantity"] = "Clique de nouveau sur Acheter pour acheter cette quantité",
  ["QTY"] = "QTÉ",
  ["Quantity exceeds missing units"] = "La quantité dépasse les unités manquantes",
  ["Quantity is capped by how fast this item actually sells."] =
    "La quantité est plafonnée par la vitesse réelle de vente de cet objet.",
  ["REFRESH"] = "ACTUALISER",
  ["Reason"] = "Raison",
  ["Refresh"] = "Actualiser",
  ["Refresh waiting for prior result"] = "L'actualisation attend le résultat précédent",
  ["Refreshing listings…"] = "Actualisation des ventes…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "Refuser un achat si le prix a baissé de plus de ce seuil au cours des dernières 24 heures : il pourrait continuer à baisser.",
  ["Refused so far: %d"] = "Refusées jusqu'ici : %d",
  ["Removal confirmation expired"] = "Confirmation de suppression expirée",
  ["Remove"] = "Supprimer",
  ["Remove this cost"] = "Supprimer ce coût",
  ["Remove?"] = "Supprimer ?",
  ["Removed"] = "Supprimé",
  ["Removed %d entries"] = "%d entrées supprimées",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "Supprime tous les achats saisis à la main dans ce groupe. Clique à nouveau pour confirmer",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "Supprime cet achat saisi à la main. Clique à nouveau pour confirmer",
  ["Repost confirmation expired"] = "Confirmation de remise en vente expirée",
  ["SAFE +%s"] = "SÛR +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "SÛR = la vérification en direct a validé cet achat, au profit affiché",
  ["SCAN"] = "SCAN",
  ["SCANNING…"] = "SCAN…",
  ["Sales are costed from your oldest units first"] =
    "Les ventes sont imputées d'abord sur tes unités les plus anciennes",
  ["Search"] = "Rechercher",
  ["Sales evidence"] = "Ventes réelles",
  ["Sell it on the AH"] = "Vends-le à l'HV",
  ["Sell it on the AH (deposit not counted)"] = "Vends-le à l'HV (caution non comptée)",
  ["Sell it to a vendor"] = "Vends-le à un marchand",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "Vends-le maintenant : le prix n'est pas sous les ventes récentes",
  ["The price is %d%% below recent sales"] = "Le prix est %d%% sous les ventes récentes",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "Amélioration : %s par rapport à %s",
  ["Upgrade: %s, nothing worn there"] = "Amélioration : %s, rien d'équipé à cet emplacement",
  ["%s DPS"] = "%s DPS",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "Vitesse de %s à %s",
  ["You can wear it in %d levels"] = "Tu pourras le porter dans %d niveaux",
  ["You can wear it next level"] = "Tu pourras le porter au prochain niveau",
  ["Not an upgrade for your %s: nothing here you use"] = "Pas une amélioration pour ta classe (%s) : rien ici ne te sert",
  ["Sell-through"] = "Taux d'écoulement",
  ["Sellers"] = "Vendeurs",
  ["Sells too rarely: you would be holding it for a long time."] =
    "Se vend trop rarement : vous le garderiez longtemps.",
  ["Set cost"] = "Coût payé",
  ["Settings"] = "Réglages",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "Ignorer un achat s'il ne rapporte pas au moins ce montant après la commission de l'HV.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "Ignorer un achat si le profit ne représente pas au moins cette part de ce que vous payez.",
  ["Snapshot value"] = "Valeur de l'instantané",
  ["Sold per day"] = "Ventes par jour",
  ["Sold in the last 24h"] = "Ventes sur 24 h",
  ["Sold/day"] = "Ventes/jour",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "Triez dessus pour décider quoi vérifier en premier, pas quoi acheter.",
  ["Source"] = "Source",
  ["Source age"] = "Ancienneté de la source",
  ["Game language"] = "Langue du jeu",
  ["Status"] = "Statut",
  ["DEALS: next step"] = "DEALS : étape suivante",
  ["DEALS: next deal"] = "DEALS : affaire suivante",
  ["DEALS: previous deal"] = "DEALS : précédente",
  ["DEALS: hide deal"] = "DEALS : masquer",
  ["Buy with the mouse wheel"] = "Acheter avec la molette",
  ["To post"] = "À vendre",
  ["My lots"] = "Mes lots",
  ["READY"] = "PRÊTS",
  ["NO COST"] = "SANS COÛT",
  ["WHEEL"] = "MOLETTE",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Allumé : chaque cran de molette n'importe où dans cet onglet achète l'affaire encadrée en or, dès que son éclair est affiché depuis une demi-seconde. Éteint : la molette fait défiler la liste. Il s'éteint à chaque ouverture de l'hôtel des ventes.",
  ["The wheel buys. Press the button to scroll again"] = "La molette achète. Appuie sur le bouton pour faire défiler",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "Activé : ACHETER dans la liste DEALS achète tout de suite tant qu'il porte un éclair, un instant après que ton pointeur arrive sur la ligne. Si tu appuies plus tôt, le bouton affiche « ... » jusqu'à ce que l'éclair apparaisse : appuie encore une fois pour acheter. La fenêtre d'achat ne s'ouvre que si quelque chose a changé. Désactivé : ACHETER ouvre toujours la fenêtre d'achat.",
  ["Buying"] = "En achat",
  ["Post with the mouse wheel"] = "Vendre avec la molette",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Allumé : chaque cran de molette n'importe où dans cet onglet met en vente l'objet encadré en or, dès qu'il y est depuis une demi-seconde. Laisse le curseur sur un autre objet et la molette met celui-là en vente. Un objet qui te ferait perdre de l'or, ou que le jeu te demande de confirmer, est passé. Éteint : la molette fait défiler la liste. Il s'éteint à chaque ouverture de l'hôtel des ventes.",
  ["The wheel posts. Press the button to scroll again"] = "La molette met en vente. Appuie sur le bouton pour faire défiler",
  ["Passed over %s: %s"] = "%s passé : %s",
  ["the game asks you to confirm it"] = "le jeu te demande de le confirmer",
  ["Stress exit unit"] = "Prix de sortie sous stress",
  ["Stress profit"] = "Bénéfice sous stress",
  ["THE BOOK"] = "LE CARNET D'ORDRES",
  ["TREND"] = "TENDANCE",
  ["Tell GoldCap what you actually paid for these units."] =
    "Indiquez à GoldCap ce que vous avez réellement payé pour ces unités.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "L'hôtel des ventes n'a pas indiqué de caution : le coût est donc inconnu.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Le Companion synchronise, mais cet addon n'a pas pu lire ce qu'il a écrit :",
  ["The auction house did not answer. Try again"] =
    "L'hôtel des ventes n'a pas répondu. Réessaie",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "Le tableau l'a classé d'après l'instantané importé. Le carnet en direct ne le confirme pas.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "Le bouton attend un instant avant d'être cliquable : un double-clic accidental ne suffit jamais.",
  ["The cancel did not go through: the lot is still listed"] = "L'annulation n'a pas abouti : le lot est toujours en vente",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "La vente la moins chère n'est plus assez en dessous du prix de référence.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "Le même objet est déjà en vente moins cher. Mis en vente en dessous, cet achat rapporte trop peu pour le risque.",
  ["Waiting for a fresh look at this piece's market."] =
    "En attente d'un nouveau coup d'œil au marché de cette pièce.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "Le prix le plus bas demandé actuellement par QUELQU'UN D'AUTRE, d'après une requête en direct à l'hôtel des ventes. Vos propres ventes sont exclues, donc le chiffre ne se poursuit jamais lui-même vers le bas.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "Les données de cet objet sont malformées : GoldCap refuse de deviner.",
  ["The liquidity data is not reliable enough to act on."] =
    "Les données de liquidité ne sont pas assez fiables pour agir.",
  ["The market value is an estimate, not a measurement."] =
    "La valeur de marché est une estimation, pas une mesure.",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "Le maximum qu'un achat peut prendre. La vitesse à laquelle l'objet se vend peut encore le réduire.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "Les données de prix ont plus de trois heures. Synchronisez le Companion puis faites /reload. L'addon ne lit ses données qu'au chargement de l'interface.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "Le prix est vérifié. La vitesse de vente n'est mesurée nulle part : c'est à toi d'en juger.",
  ["The price is falling; buying into it is how you get stuck."] =
    "Le prix baisse ; y entrer, c'est exactement comme on se retrouve coincé.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "Le prix est la dernière cotation, vieille de deux minutes au plus. S'il change avant la confirmation, la mise en vente est abandonnée plutôt qu'envoyée à l'ancien prix.",
  ["The price moved: part of this quote may be above your price"] =
    "Le prix a bougé : une partie de cette offre peut dépasser ton prix",
  ["The price moved and the trade is no longer safe."] =
    "Le prix a bougé et l'opération n'est plus sûre.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "Le profit n'atteint pas votre minimum une fois la commission de 5 % et la caution payées.",
  ["What this buy would make is under your minimum profit."] =
    "Ce que cet achat rapporterait est inférieur à votre profit minimum.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "Aucune annulation possible. Le premier clic en demande un second pour confirmer.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "C'est un objet de royaume, et GoldCap ne vérifie que les prix des marchandises.",
  ["Too few sellers to read a real price."] = "Trop peu de vendeurs pour lire un vrai prix.",
  ["Too little of what is listed actually sells."] =
    "Trop peu de ce qui est mis en vente se vend réellement.",
  ["Too little price history to trust the value."] =
    "Trop peu d'historique de prix pour se fier à cette valeur.",
  ["Total cost to buy this auction"] = "Coût total pour acheter cette enchère",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "Saisis un prix en or, ou vide le champ pour prendre celui de GoldCap",
  ["UNDERCUT"] = "SOUS-COTER",
  ["UNDERCUT %d"] = "SOUS-COTÉS %d",
  ["UNIT"] = "UNITÉ",
  ["Unit price"] = "Prix unitaire",
  ["Unknown"] = "Inconnu",
  ["Unknown item"] = "Objet inconnu",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "Inconnu signifie que le coût est incomplet. Complétez-le avec Définir le coût.",
  ["VERDICT"] = "VERDICT",
  ["Verdict"] = "Verdict",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "EN ATTENTE DE L'HÔTEL DES VENTES %d",
  ["WATCH"] = "SURVEILLER",
  ["WATCH (computed SAFE)"] = "WATCH (calculé SÛR)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "SURVEILLER = la vérification en direct l'a refusé. Survolez la ligne pour la raison",
  ["WHAT TO DO"] = "QUE FAIRE",
  ["WHAT YOU PAID"] = "CE QUE TU AS PAYÉ",
  ["Waiting for Auction House…"] = "En attente de l'hôtel des ventes…",
  ["Waiting for a live price"] = "En attente d'un prix en direct",
  ["Waiting for the Auction House…"] = "En attente de l'hôtel des ventes…",
  ["Waiting for the purchase to finish…"] = "En attente de la fin de l'achat…",
  ["Watching closely: %d item%s"] = "Surveillés de près : %d objet%s",
  ["Watching: pinned, but not a deal right now"] =
    "Surveillé : épinglé, mais pas une affaire pour l'instant",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "Ce qu'une unité vous a réellement coûté, en moyenne sur les achats encore en stock.",
  ["What to do"] = "Que faire",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "Ce qui vous reste sur une unité si elle se vend au prix du marché : prix de vente, moins les 5 % de commission, moins votre coût.",
  ["Won't buy"] = "N'achètera pas",
  ["Worst case back"] = "Retour au pire",
  ["YOUR LOTS"] = "VOS LOTS",
  ["YOUR PRICE"] = "TON PRIX",
  ["You can pay for it now."] = "Vous pouvez la payer dès maintenant.",
  ["You get"] = "Tu reçois",
  ["You paid"] = "Payé",
  ["You pay"] = "Tu paies",
  ["You would get"] = "Tu recevrais",
  ["You would pay"] = "Tu paierais",
  ["Your call"] = "À toi de voir",
  ["Your cap"] = "Ton plafond",
  ["Your gold has not grown lately, so there is no pace to estimate."] =
    "Votre or n'a pas augmenté récemment, donc aucun rythme à estimer.",
  ["Your minimum"] = "Ton minimum",
  ["Your price"] = "Ton prix",
  ["a purchase landed that GoldCap could not attribute"] = "un achat est arrivé que GoldCap n'a pas pu attribuer",
  ["a purchase landed that GoldCap could not price"] = "un achat est arrivé dont GoldCap ne connaît pas le prix",
  ["a unit, at or under your price of %s"] = "l'unité, à ton prix de %s ou en dessous",
  ["a vendor sells it"] = "un marchand le vend",
  ["a vendor sells it for %s each"] = "un marchand le vend %s l'unité",
  ["a vendor sells it for %s each · the auction house asks %s"] = "un marchand le vend %s l'unité · l'hôtel des ventes demande %s",
  ["alert group · %d hits"] = "groupe d'alertes · %d trouvailles",
  ["already in your bags and bank"] = "déjà dans tes sacs et ta banque",
  ["another purchase is in flight"] = "un autre achat est en cours",
  ["at a vendor"] = "chez un marchand",
  ["at a vendor · %s each"] = "chez un marchand · %s l'unité",
  ["bought"] = "acheté",
  ["buy %d of %d"] = "acheter %d sur %d",
  ["buy %d of %d, have %d in bags and bank"] = "acheter %d sur %d, tu en as %d dans tes sacs et ta banque",
  ["buying..."] = "achat...",
  ["cap: alert target"] = "plafond : cible de l'alerte",
  ["cheapest seen %s"] = "le moins cher vu : %s",
  ["confirming..."] = "confirmation...",
  ["craft"] = "fabriquer",
  ["craft it for %s each"] = "fabrique-le pour %s l'unité",
  ["craft it for %s each · %s here"] = "fabrique-le pour %s l'unité · %s ici",
  ["craft it yourself"] = "fabrique-le toi-même",
  ["craft it · %s each"] = "fabriquer · %s l'unité",
  ["craft it: %s = %s each"] = "fabriquer : %s = %s l'unité",
  ["deals %s · items %s · filtered %s"] = "affaires %s · objets %s · écartées %s",
  ["done"] = "fait",
  ["from %s"] = "de %s",
  ["deals %s · items %s"] = "affaires %s · objets %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "le serveur a écourté le scan complet : affaires d'après les prix les plus bas seulement",
  ["in bags %d · in bank %d"] = "dans les sacs %d · en banque %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "dans les sacs %d · en banque %d · dans la boîte aux lettres %d",
  ["includes %d for crafting %s"] = "dont %d pour fabriquer %s",
  ["no answer. Check your mail"] = "pas de réponse. Regarde ton courrier",
  ["nothing at or under your cap of %s"] = "rien à ton plafond de %s ou moins",
  ["nothing on offer"] = "rien en vente",
  ["on %s"] = "sur %s",
  ["over your cap"] = "au-dessus du plafond",
  ["plan updated on goldcap.gg"] = "plan mis à jour sur goldcap.gg",
  ["price moved to %s"] = "le prix est passé à %s",
  ["purchase failed. Try again"] = "l'achat a échoué. Réessaie",
  ["right-click to skip or change the cap"] = "clic droit pour ignorer ou changer le plafond",
  ["seen %s ago"] = "vu il y a %s",
  ["skipped for now"] = "ignoré pour l'instant",
  ["skipped for this session, it stays on the list"] = "ignoré pour cette session, reste sur la liste",
  ["still on the list: %d at a vendor · %d to craft"] = "encore sur la liste : %d chez un marchand · %d à fabriquer",
  ["sure profit: a vendor pays %s each"] =
    "profit assuré : un marchand paie %s l'unité",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "revente à la valeur HV du scan, %s l'unité, moins 5%% et caution ; vitesse inconnue",
  ["Checked against the live auction house a moment ago."] =
    "Vérifié à l'instant sur l'hôtel des ventes en direct.",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "au-dessus du moins cher, dans le quart bon marché · %s unités devant",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "au-dessus du moins cher, dans la portée du jour · %s unités devant",
  ["age %ss"] = "il y a %ss",
  ["another purchase took over: nothing was confirmed"] =
    "un autre achat a pris la main : rien n'a été confirmé",
  ["any figure here would be invented out of the very number being refused"] =
    "tout chiffre ici serait inventé à partir du nombre même qui est refusé",
  ["at or under your price. Click Buy to purchase"] =
    "à ton prix ou en dessous. Clique sur Acheter pour acheter",
  ["auto off"] = "auto désactivé",
  ["auto-synced %dh ago"] = "synchronisé automatiquement il y a %dh",
  ["auto-synced data for %s loaded (%s old)"] =
    "données synchronisées pour %s chargées (%s d'ancienneté)",
  ["auto-synced data stale: /goldcap import"] =
    "données synchronisées périmées : /goldcap import",
  ["auto: paused"] = "auto : en pause",
  ["auto: browsing gear"] = "auto : tour d'équipement en cours",
  ["below the %s breakeven"] = "sous le seuil de rentabilité de %s",
  ["below cost"] = "sous le coût",
  ["below the %s you paid"] = "sous les %s que tu as payés",
  ["big buy"] = "gros achat",
  ["bought %d"] = "acheté %d",
  ["bought %d x %s"] = "acheté %d x %s",
  ["bought %d after AH close"] = "acheté %d après la fermeture de l'hôtel des ventes",
  ["buying commodity..."] = "achat de la marchandise...",
  ["cheapest not yours %s"] = "le moins cher qui n'est pas à toi %s",
  ["checking live price..."] = "vérification du prix en direct...",
  ["checking live safety..."] = "vérification de la sécurité en direct...",
  ["clears in ~%dd"] = "écoulé en ~%d j",
  ["clears in ~%dh"] = "écoulé en ~%d h",
  ["commodity purchase failed"] = "échec de l'achat de la marchandise",
  ["confirmed commodity purchase failed after AH close"] =
    "achat de marchandise confirmé échoué après la fermeture de l'hôtel des ventes",
  ["confirming purchase..."] = "confirmation de l'achat...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "prix d'achat incomplet. Renseigne-le pour obtenir un conseil de remise en vente",
  ["crafted %s"] = "fabriqué %s",
  ["due, will be asked next pass"] = "à faire, sera demandé au prochain passage",
  ["fair"] = "probables",
  ["far below market"] = "bien sous le marché",
  ["finish the pending buy first"] = "terminez d'abord l'achat en cours",
  ["first in line"] = "premier de la file",
  ["tied with %s"] = "à égalité avec %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "Coûte %s. Avec votre limite par achat de %d %%, il vous faut %s sur ce personnage.",
  ["fresh"] = "à jour",
  ["full scan already in progress"] = "scan complet déjà en cours",
  ["full scan interrupted. Confirm your purchase"] =
    "scan complet interrompu. Confirmez votre achat",
  ["full scan stalled. Press Full Scan to retry"] =
    "scan complet bloqué. Appuyez sur Scan pour réessayer",
  ["full scan stalled, retrying shortly"] = "scan complet bloqué, nouvelle tentative bientôt",
  ["full scan stopped. Press %s to run it again"] =
    "scan complet arrêté. Appuyez sur %s pour le relancer",
  ["gone / price changed"] = "disparu / prix modifié",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "Dans WoW: Forever, les prix de goldcap.gg arrivent par GoldCap Companion, pas par un texte collé.",
  ["strong"] = "certaines",
  ["hold"] = "garder",
  ["identity unresolved (variant item, not priced by design)"] =
    "identité non résolue (objet à variantes, volontairement sans prix)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "si tu achètes les %d et les revends au prix affiché en ce moment",
  ["ilvl %d"] = "niv. %d",
  ["import %dh old"] = "import vieux de %dh",
  ["import stale: /goldcap import or /goldcap companion"] =
    "import périmé : /goldcap import ou /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "%d objets importés pour %s (%s). Les prix sont actifs.",
  ["in the mail"] = "dans le courrier",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "c'est ce que ce marché absorbe. Au-delà, tu achètes du stock qui te restera sur les bras",
  ["item %d"] = "objet %d",
  ["%s: %s"] = "%s : %s",
  ["item level %d+"] = "niveau d'objet %d+",
  ["item variant unresolved"] = "variante de l'objet non résolue",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "dernières 24 h : %d ventes, %s brut, %s de commission, %d achats, %s dépensés",
  ["last live price %s ago"] = "dernier prix en direct, il y a %s",
  ["leave these alone"] = "à laisser tels quels",
  ["level %d"] = "niveau %d",
  ["listing gone: already bought out or price changed"] =
    "vente disparue : déjà rachetée ou prix modifié",
  ["listing gone: bought out or repriced"] = "l'enchère a disparu : achetée ou repositionnée",
  ["live safety confirmed. Click Buy to purchase"] =
    "sécurité confirmée en direct. Cliquez sur Acheter pour acheter",
  ["live verification required"] = "vérification en direct requise",
  ["the cheapest is %s, your cap is %s"] = "le moins cher : %s, ton plafond : %s",
  ["the run changed. Start again"] = "la liste a changé. Recommence",
  ["took too long. Try again"] = "trop long. Réessaie",
  ["usually cheapest around %s · %d%%"] = "souvent le moins cher vers %s · %d%%",
  ["vendor"] = "marchand",
  ["vs %s at the auction house · right-click to buy it whole"] = "contre %s à l'hôtel des ventes · clic droit pour l'acheter entier",
  ["vs %s at the auction house · right-click to split"] = "contre %s à l'hôtel des ventes · clic droit pour diviser",
  ["weak"] = "douteuses",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "import manuel. Companion garde ça à jour : /goldcap companion",
  ["market %s"] = "marché %s",
  ["needs %s"] = "exige %s",
  ["needs a fresh price. Press REFRESH"] =
    "a besoin d'un prix à jour. Appuie sur ACTUALISER",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "pas de confirmation du serveur : l'achat a pu aboutir quand même, vérifiez votre courrier. Fermer cette fenêtre ne l'annulera pas.",
  ["no cost"] = "pas de coût",
  ["no cost for %d"] = "pas de coût pour %d",
  ["no live price yet"] = "pas encore de prix en direct",
  ["no live price"] = "pas de prix en direct",
  ["no live quote yet, pricing…"] = "pas encore de cotation en direct, estimation du prix…",
  ["no market figure for caged pets"] = "pas de chiffre de marché pour les mascottes en cage",
  ["no market figure for this item level"] = "pas de chiffre de marché pour ce niveau d'objet",
  ["Makes %s"] = "Fabrique %s",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "pas encore de prix : /goldcap companion ou /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] =
    "aucune confirmation d'achat reçue. Annuler puis réessayez",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "aucune vente enregistrée. Ouvrez votre boîte aux lettres avec GoldCap chargé et elles seront lues sur les factures",
  ["no stock in bags or listed, nothing to price for"] =
    "aucun stock en sacs ni en vente, rien à coter",
  ["none"] = "aucun",
  ["not enough gold: total %s, you have %s"] = "pas assez d'or : total %s, vous avez %s",
  ["not enough gold for this quote. Cancel"] = "pas assez d'or pour cette cotation. Annuler",
  ["not enough gold on this character: you need %s"] = "pas assez d'or sur ce personnage : il vous faut %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "pas assez d'unités restantes pour cette quantité, nouvelle vérification de ce qui reste...",
  ["not ready to cancel"] = "pas prêt à annuler",
  ["not ready to post"] = "pas prêt à mettre en vente",
  ["nothing listed"] = "rien en vente",
  ["nothing listed: posts at your price"] = "rien en vente : mis en vente à ton prix",
  ["of %d"] = "sur %d",
  ["off"] = "désactivé",
  ["oldest units sell first"] = "les unités les plus anciennes se vendent d'abord",
  ["on"] = "activé",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "ouvre l'hôtel des ventes une fois pour que GoldCap sache comment ils se vendent",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "ou collez une chaîne depuis goldcap.gg avec /goldcap import.",
  ["paid sale unresolved"] = "vente encaissée non résolue",
  ["placing bid..."] = "dépôt de l'enchère...",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "achat de marchandise précédent réglé. %s pour revérifier le prix",
  ["price changed after you closed the buy window: nothing was bought"] =
    "le prix a changé après la fermeture de la fenêtre d'achat : rien n'a été acheté",
  ["price confirmed. Click Buy to purchase"] = "prix confirmé. Cliquez sur Acheter pour acheter",
  ["price rose %.1fx, still safe. Confirm"] = "le prix a monté de %.1fx, toujours sûr. Confirmez",
  ["price stands %d of %d"] = "ton prix : %d sur %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "les prix chargés viennent de %s (%s) mais vous jouez en %s : chaque remise et chaque profit est mesuré sur un autre marché",
  ["purchase canceled"] = "achat annulé",
  ["purchase complete"] = "achat terminé",
  ["purchase identity unresolved"] = "identité de l'achat non résolue",
  ["purchase pending exact cost"] = "achat en attente du coût exact",
  ["purchase total unavailable. Check your mail"] =
    "total de l'achat indisponible. Regardez votre boîte aux lettres",
  ["quote %s. Click Confirm to buy"] = "cotation %s. Cliquez sur Confirmer pour acheter",
  ["quote %ss ago"] = "cotation il y a %ss",
  ["quote expired. Refresh to re-check the price"] =
    "cotation expirée. Actualiser pour revérifier le prix",
  ["quote expires in %d s. Click Confirm to buy"] =
    "la cotation expire dans %d s. Cliquez sur Confirmer pour acheter",
  ["re-checking what remains at a safe price..."] =
    "nouvelle vérification de ce qui reste à un prix sûr...",
  ["recent sales (newest first):"] = "ventes récentes (les plus récentes d'abord) :",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "région %s · inclus : %d objets (%s), importés : %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "région corrigée sur %d lignes du journal ; %d ventes rattachées à leur stock",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "objet retrouvé pour %d ventes enregistrées sans lui ; %d rattachées à leur stock",
  ["relisting now would lock in a loss or a stall. Hold"] =
    "remettre en vente maintenant figerait une perte ou un blocage. Garde-le",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "%d enregistrements d'achat en double supprimés, laissés par un bug d'analyse du courrier",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "%d unités ne comptent plus comme stock : aucun de tes personnages ne les a encore",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "%d enregistrements de vente en double supprimés, laissés par un bug d'analyse du courrier",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "achats retirés qu'un bug d'analyse du courrier avait attribués au mauvais objet",
  ["sale name ambiguous"] = "nom de la vente ambigu",
  ["sale proceeds pending"] = "recettes de vente en attente",
  ["scanning auction house..."] = "scan de l'hôtel des ventes...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "se vend %s/jour",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "session : %d prises, %s dépensés, ~%s de bénéfice est.",
  ["sniped (listing changed on rescan)"] = "raflé (la vente a changé au rescan)",
  ["sniped for "] = "sniper pour ",
  ["stack not identified"] = "pile non identifiée",
  ["starting full scan..."] = "démarrage du scan complet...",
  ["stopped watching %s"] = "surveillance de %s arrêtée",
  ["the Companion wrote prices this addon could not read:"] =
    "le Companion a écrit des prix que cet addon n'a pas pu lire :",
  ["the auction house has not sent details for these yet"] =
    "l'hôtel des ventes n'a pas encore envoyé leurs détails",
  ["the import failed (%s)"] = "l'import a échoué (%s)",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "pour écouler %d unités à %s ventes par jour, avec %s immobilisé pendant tout ce temps",
  ["unavailable"] = "indisponible",
  ["under GoldCap's own floor of %s"] = "sous le plancher de GoldCap, %s",
  ["unknown evidence"] = "preuve inconnue",
  ["waiting for previous commodity purchase to settle"] =
    "en attente du règlement de l'achat de marchandise précédent",
  ["waiting for previous search result to settle"] =
    "en attente du résultat de recherche précédent",
  ["waiting..."] = "en attente…",
  ["wall"] = "mur",
  ["wall %s at %s: match its price to sell first"] =
    "mur de %s à %s: mets le même prix pour vendre d'abord",
  ["wall %s at %s behind you"] = "mur de %s à %s derrière toi",
  ["watching %s closely, re-checked every few seconds"] =
    "%s surveillé de près, revérifié toutes les quelques secondes",
  ["worst case, selling all %d back into the price standing there now"] =
    "au pire, en revendant les %d au prix affiché en ce moment",
  ["worth cancelling"] = "à annuler",
  ["would sell at a loss"] = "se vendrait à perte",
  ["you have enough gold for this now. Check again"] = "vous avez maintenant assez d'or. Cliquez sur Vérifier pour revérifier",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "vous n'avez pas encore importé les prix du royaume. Installez GoldCap Companion (/goldcap companion) ou collez une chaîne depuis goldcap.gg (/goldcap import).",
  ["you take %d"] = "tu en prends %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "votre client de jeu n'a pas de police pour cette langue, le texte s'affichera en carrés vides",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "votre import date de %d heures, les prix peuvent être faux. Collez une chaîne fraîche depuis goldcap.gg (/goldcap import).",
  ["your price is above every level shown"] = "ton prix dépasse tous les niveaux",
  ["your scan, %s ago"] = "ton scan, il y a %s",
  ["yours"] = "le tien",
  ["yours ×%s"] = "à toi ×%s",
  ["~%dd to reach you"] = "~%d j avant ton tour",
  ["~%dh to reach you"] = "~%d h avant ton tour",
  ["×%d in bags"] = "×%d en sacs",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "×%d dans tes sacs · Vendre en met %d en vente, la plus grande pile",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "×%d dans tes sacs · aucune pile que GoldCap puisse identifier exactement",
  ["×%d in your bags, ready to list"] = "×%d dans tes sacs, prêts à être vendus",
  ["×%d listed"] = "×%d en vente",
  ["×%d listed at %s each"] = "×%d en vente à %s pièce",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · acheté %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · fabriqué %s · %s",
  ["- = nothing is checking this row right now"] =
    "- = rien ne vérifie cette ligne pour le moment",
  ["… = a live check is queued for this row"] =
    "… = une vérification en direct est en file pour cette ligne",
  ["no answer %ds ago, resting"] = "aucune réponse il y a %ds, en pause",
  ["the last attempt is still settling, checking the price again..."] =
    "la dernière tentative n'est pas encore réglée, nouvelle vérification du prix...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "Mis en vente à ton prix fixé sur goldcap.gg ou en dessous (groupe : %s)",
  ["AUTO · PAUSED: BUY WINDOW"] = "AUTO · EN PAUSE : FENÊTRE D'ACHAT",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "En pause tant qu'une fenêtre d'achat est ouverte. Achète ou ferme-la et Auto reprend.",
  ["AUTO · PAUSED: YOUR SEARCH"] = "AUTO · EN PAUSE : TA RECHERCHE",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "En pause pendant que tu tapes dans la recherche de l'hôtel des ventes. Reprend quelques secondes après que tu l'as quittée.",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "AUTO · EN PAUSE : COURRIER OUVERT",
  ["AUTO · PAUSED: OTHER TAB"] = "AUTO · EN PAUSE : AUTRE ONGLET",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "En pause tant qu'un autre onglet de l'hôtel des ventes est ouvert : Vendre, Enchères ou celui d'un autre addon, comme Selling d'Auctionator. Un scan remplacerait ce que cet onglet affiche. Clique sur Acheter ou sur l'onglet GoldCap en bas de l'hôtel des ventes et Auto reprend.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "Le scan démarre quand tu quittes cet onglet : Acheter ou GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "En pause tant que la boîte aux lettres est ouverte. Ferme-la et Auto reprend.",
  ["AUTO · PAUSED: SELL TAB"] = "AUTO · EN PAUSE : ONGLET VENTE",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "En pause tant que l'onglet Vente est ouvert : il estime tes sacs par la même recherche. Reviens aux affaires et Auto reprend.",
  ["AUTO · PAUSED: BUY TAB"] = "AUTO · EN PAUSE : ONGLET BUY",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "En pause tant que l'onglet BUY est ouvert : il cherche les prix par la même recherche. Reviens aux affaires et Auto reprend.",
  ["AUTO · WAITING FOR YOU"] = "AUTO · T'ATTEND",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "Attend pendant que tu mets en vente, achètes ou parcours les panneaux de l'hôtel des ventes. Démarre dès que tu t'arrêtes.",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "AUTO · ATTEND : TA RECHERCHE À L'HV",
  ["AUTO · WAITING: ANOTHER ADDON"] = "AUTO · ATTEND : UN AUTRE ADDON",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "Attend pour qu'un scan ne remplace pas les résultats de ta propre recherche dans la liste d'achat de l'hôtel des ventes. Clique sur AUTO ou SCAN et il reprend.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Attend pendant qu'un autre addon fouille l'hôtel des ventes, comme le scan d'Auctionator, pour ne pas casser sa recherche. Auto reprend tout seul quelques secondes après la fin.",
  ["Market %s · unverified until a live Check"] =
    "Marché %s · non vérifié avant une vérification en direct",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "données du marché entier : %d marchandises, %d avec données de vente, %d objets de royaume (âge %s, %d Ko)",
  ["whole-market data not in use: %s"] = "données du marché entier non utilisées : %s",
  ["it is %s old, and the prices you imported are newer"] =
    "elles ont %s et les prix que vous avez importés sont plus récents",
  ["it is for another region than the prices loaded"] = "elles concernent une autre région que les prix chargés",
  ["its date cannot be right. Check this computer's clock"] =
    "leur date ne peut pas être juste. Vérifiez l'horloge de cet ordinateur",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "elles ont été mises de côté quand d'autres prix ont été chargés pendant cette session. /reload pour les réutiliser",
  ["On the AH now"] = "À l'HV maintenant",
  ["Cheapest"] = "Le moins cher",
  ["%s listed · %d min ago"] = "%s en vente · il y a %d min",
  ["%s listed · just now"] = "%s en vente · à l'instant",
  ["it could not be read (%s)"] = "elles n'ont pas pu être lues (%s)",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "elles concernent une région que cette version de GoldCap ne connaît pas. Mettez à jour l'addon",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "elles sont dans un format que cette version de GoldCap ne sait pas lire. Mettez à jour l'addon",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "elles sont trop volumineuses pour cette version de GoldCap. Mettez à jour l'addon",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "le Companion les a enregistrées vides. Laissez-le se synchroniser puis faites /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "le Companion les a enregistrées sans aucun prix. Laissez-le se synchroniser puis faites /reload",
  ["Scanning the auction house…"] = "Scan de l'hôtel des ventes…",
  ["do not close the auction house"] = "ne fermez pas l'hôtel des ventes",
  ["%s lots scanned and saved"] = "%s lots scannés et enregistrés",
  ["%s items scanned and saved"] = "%s objets scannés et enregistrés",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "Le scan complet est en recharge (%d min restantes). Scan par parcours en attendant",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "L'hôtel des ventes n'a pas répondu au scan complet. Scan par parcours à la place",
  ["reading the auction house: %s of %s lots"] = "lecture de l'hôtel des ventes : %s sur %s lots",
  ["receiving the auction house list: %s lots so far"] = "réception de la liste de l'hôtel des ventes : %s lots pour l'instant",
  ["The scan found nothing to save"] = "Le scan n'a rien trouvé à enregistrer",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "Scanne tout l'hôtel des ventes pour les prix : une liste complète au plus une fois toutes les 15 minutes, avec un scan par parcours entre-temps. GoldCap scanne aussi à l'ouverture de l'hôtel des ventes.",
  ["Next full list in %d min."] =
    "Prochaine liste complète dans %d min.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "La prochaine liste complète est disponible : appuyez sur SCAN, ou AUTO la demande tout seul.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "Vos sacs : %s chez un marchand, %s à l'HV après commission",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "Le bouton VENDRE de l'onglet Vente liste tout ce qui vaut plus qu'un marchand ne paie, un clic à la fois.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "Vos sacs : %s chez un marchand. Scannez l'hôtel des ventes pour voir ce qu'ils rapporteraient là-bas.",
  ["a vendor pays more: sell it there"] =
    "un marchand paie plus : vends-le là-bas",
  ["vendor pays more"] =
    "le marchand paie plus",
  ["Below vendor"] =
    "Sous PNJ",
  ["Under market"] =
    "Sous marché",
  ["stress exit, %s each"] = "sortie d'urgence, %s l'unité",
  ["sold at the AH value, %s"] = "vendu à la valeur HdV, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "Vendus à la valeur HdV de %s, les %d rapportent %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "S'il faut vendre tout de suite, un cuivre sous l'annonce suivante à %s : %s.",
  ["STRESS EXIT"] = "SORTIE D'URGENCE",
  ["This visit"] = "Cette visite",
  ["Bought: %d, spent: %s"] = "Achetés : %d, dépensé : %s",
  ["What they should make once sold: %s"] = "Ce qu'ils devraient rapporter une fois vendus : %s",
  ["1 buy"] = "1 achat",
  ["%d buys"] = "%d achats",
  ["profit once all of it sells"] = "bénéfice une fois tout vendu",
  ["deals sniped"] = "affaires achetées",
  ["spent"] = "dépensé",
  ["return"] = "rendement",
  ["Best finds"] = "Meilleures trouvailles",
  ["bought for %s"] = "acheté pour %s",
  ["bought %d for %s"] = "%d achetés pour %s",
  ["Click for your best finds."] = "Cliquez pour voir vos meilleures trouvailles.",
  ["Not looking for deals"] = "Ne cherche pas d'affaires",
  ["Press AUTO to start"] = "Appuyez sur AUTO pour démarrer",
  ["Waiting for you to buy, %s s"] = "En attente de votre achat, %s s",
  ["Waiting for you, %s s"] = "Vous attend, %s s",
  ["Waiting, %s s"] = "En attente, %s s",
  ["Scanning the auction house"] = "Scanne l'hôtel des ventes",
  ["Looking for new listings"] = "Cherche de nouvelles annonces",
  ["Looking through pets"] = "Parcourt les mascottes",
  ["Looking through armor"] = "Parcourt les armures",
  ["Looking through weapons"] = "Parcourt les armes",
  ["Next check in %s s"] = "Prochaine vérification dans %s s",
  ["Checking %s items"] = "Vérifie %s objets",
  ["Looking through the auction house"] = "Parcourt l'hôtel des ventes",
  ["Looking for deals"] = "Cherche des affaires",
  ["No deals"] = "Aucune affaire",
  ["1 deal"] = "1 affaire",
  ["%s in the last 5 min"] = "%s ces 5 dernières min",
  ["%s in 5 min"] = "%s en 5 min",
  ["AUTO in the last 5 minutes"] = "AUTO ces 5 dernières minutes",
  ["Looked cheap"] = "Semblait bon marché",
  ["Checked at the auctioneer"] = "Vérifié auprès du commissaire-priseur",
  ["Worth buying"] = "Vaut l'achat",
  ["A full scan is running."] = "Un scan complet est en cours.",
  ["The next full scan is in %s min."] = "Le prochain scan complet est dans %s min.",
  ["A full scan can start now."] = "Un scan complet peut démarrer maintenant.",
  ["Searching"] = "Recherche",
  ["Scanning"] = "Scan",
  ["ALL ON GOLDCAP.GG"] = "TOUT SUR GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "acheter à %s ou moins, le marchand paie %s",
  ["buy at %s or less, AH value %s"] = "acheter à %s ou moins, valeur HdV %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "Achetez à %s ou moins : un marchand paie %s l'unité. Cet achat rapporte %s.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "Achetez à %s ou moins : la valeur HV, ce que demande le dixième le moins cher des unités en vente, est de %s. La vitesse de revente est inconnue, ce qui rend cet achat plus risqué qu'une affaire chez le marchand. Cet achat rapporte environ %s après la commission de 5%% et la caution.",
  ["under the vendor price. Click Buy to purchase"] =
    "sous le prix du marchand. Clique sur Acheter pour acheter",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "bien sous le marché, vitesse de revente inconnue. Clique sur Acheter pour acheter",
  ["No deals in your last scan."] =
    "Aucune affaire dans votre dernier scan.",
  ["Full scan of the auction house…"] = "Scan complet de l'hôtel des ventes…",
  ["Deals appear as soon as the scan finds them."] =
    "Les bonnes affaires s'affichent dès que le scan les trouve.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap recherche les objets vendus moins cher que leur valeur. SCAN scanne à nouveau.",
  ["No scan of this auction house yet."] =
    "Aucun scan de cet hôtel des ventes pour l'instant.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "GoldCap scanne quand vous ouvrez l'hôtel des ventes ; SCAN sur ce tableau scanne à nouveau.",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "Dans WoW: Forever, les prix de GoldCap viennent de vos propres scans de l'hôtel des ventes.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "Ouvrez l'hôtel des ventes et GoldCap le scanne pour vous ; SCAN dans l'onglet Affaires scanne à nouveau.",
  ["%ds"] = "%d s",
  ["%dm"] = "%d min",
  ["%dh"] = "%d h",
  ["%dd"] = "%d j",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 scanner, il y a %s",
  ["%d scanners, %s ago"] = "%d scanners, il y a %s",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "revente à la valeur HV des scans des joueurs, %s l'unité, moins 5%% et caution ; vitesse inconnue",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "revente au prix des ventes récentes, %s l'unité, moins 5%% et caution ; environ %s ventes par jour",
  ["Shared with goldcap.gg on your next /reload"] = "Partagé avec goldcap.gg au prochain /reload",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "Vos scans restent sur cet ordinateur. Le GoldCap Companion les partage avec goldcap.gg et vous rapporte les prix de tous.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "Le GoldCap Companion partage vos scans avec goldcap.gg après chaque /reload et vous rapporte les prix de tous.",
  ["You opened %s: its first %s prices are yours."] =
    "Vous avez ouvert %s : ses %s premiers prix sont les vôtres.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "Votre scan a mis à jour %s prix sur %s, dont %s que personne d'autre n'avait ces dernières 24 heures.",
  ["Your scan updated %s prices on %s."] =
    "Votre scan a mis à jour %s prix sur %s.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d sur %d avec un coût",
  ["%d sales, after the cut"] = "%d ventes, après commission",
  ["1 sale, after the cut"] = "1 vente, après commission",
  ["set cost"] = "fixer le coût",
  ["RECEIPT"] = "REÇU",
  ["AGAINST TODAY'S MARKET"] = "FACE AU MARCHÉ DU JOUR",
  ["FINISH THIS SALE"] = "FINALISER CETTE VENTE",
  ["%d sold at %s"] = "%d vendus à %s",
  ["Auction house"] = "Hôtel des ventes",
  ["Auction house, 5%"] = "Hôtel des ventes, 5 %",
  ["%d%% above"] = "%d%% au-dessus",
  ["%d%% under"] = "%d%% en dessous",
  ["at the market"] = "au prix du marché",
  ["you %s"] = "vous %s",
  ["Paid each"] = "Payé l'unité",
  ["SAVE"] = "ENREGISTRER",
  ["%d MORE IN BAGS · SELL"] = "%d DE PLUS DANS LES SACS · SELL",
  ["1 MORE IN BAGS · SELL"] = "1 DE PLUS DANS LES SACS · SELL",
  ["sold today at %s"] = "vendu aujourd'hui à %s",
  ["sold %s at %s"] = "vendu le %s à %s",
  ["sold, the money is in your mail"] = "vendu, l'argent est dans votre courrier",
  ["This sale could not be matched to its stock."] = "Impossible de rattacher cette vente à son stock.",
  ["%d DAYS"] = "%d JOURS",
  ["TODAY"] = "AUJOURD'HUI",
  ["YESTERDAY"] = "HIER",
  ["SUN"] = "DIM",
  ["MON"] = "LUN",
  ["TUE"] = "MAR",
  ["WED"] = "MER",
  ["THU"] = "JEU",
  ["FRI"] = "VEN",
  ["SAT"] = "SAM",
  ["YOU GOT"] = "REÇU",
  ["%d here · all on goldcap.gg"] = "%d ici · toutes sur goldcap.gg",
  ["cost known for %d of %d"] = "coût connu pour %d sur %d",
  ["%s of %s"] = "%s sur %s",
  ["%s · gold %s, bags %s"] = "%s · or %s, sacs %s",
  ["set the riding cost: %s"] = "indiquez le coût de la monture : %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d JOURS",
  ["profit · synced %s ago"] = "profit · synchro il y a %s",
  ["after the AH cut · synced %s ago"] = "après commission · synchro il y a %s",
  ["BEST SALE"] = "MEILLEURE VENTE",
  ["%s profit"] = "%s de profit",
  ["no sale with a known profit yet"] = "aucune vente au profit connu pour l'instant",
  ["OPEN SELL"] = "OUVRIR SELL",
  ["Find an item"] = "Chercher un objet",
  ["JUST SOLD"] = "TOUT JUSTE VENDU",
  ["reaches goldcap.gg on /reload or logout"] = "arrive sur goldcap.gg au /reload ou à la déconnexion",
  ["ON GOLDCAP.GG"] = "SUR GOLDCAP.GG",
  ["latest %d of %d · the rest on goldcap.gg"] = "%d plus récentes sur %d · le reste sur goldcap.gg",
  ["last %d days"] = "%d derniers jours",
  ["%d sales · %s"] = "%d ventes · %s",
  ["1 sale · %s"] = "1 vente · %s",
  ["You got"] = "Reçu",
  ["You paid (%s)"] = "Payé (%s)",
  ["%s each"] = "%s l'unité",
  ["Sniper"] = "Sniper",
  ["BUY list"] = "liste BUY",
  ["set by you"] = "saisi par vous",
  ["the auction house"] = "l'hôtel des ventes",
  ["crafted"] = "fabriqué",
  ["The profit is worked out once the money arrives."] = "Le profit sera calculé à l'arrivée de l'argent.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap n'a jamais vu cet achat, il n'y a donc pas de profit à afficher. Indiquez son coût dans SELL.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "Vos ventes s'afficheront ici dès que vous ouvrirez une boîte aux lettres avec GoldCap chargé.",
  ["List something in SELL first."] = "Mettez d'abord quelque chose en vente dans SELL.",
  ["No sales match “%s” today."] = "Aucune vente ne correspond à « %s » aujourd'hui.",
  ["No sales match “%s” in these %d days."] = "Aucune vente ne correspond à « %s » sur ces %d jours.",
  ["No sales today."] = "Aucune vente aujourd'hui.",
  ["No sales in these %d days."] = "Aucune vente sur ces %d jours.",
  ["▲%d%% over the alert target"] = "▲%d%% au-dessus de la cible de l'alerte",
  ["▲%d%% over usual"] = "▲%d%% au-dessus de l'habituel",
  ["▲%d%% over your cap"] = "▲%d%% au-dessus de ton plafond",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap : la récompense dans le cadre doré est celle qui vaut le plus à l'hôtel des ventes (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "1 objet de tes sacs vaut plus à l'hôtel des ventes (+%s). Garde-le pour l'HV.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "%d objets de tes sacs valent plus à l'hôtel des ventes (+%s). Garde-les pour l'HV.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "ACHETER UN · %s",
  ["not enough gold"] = "pas assez d'or",
  ["set a cap first"] = "fixez d'abord un plafond",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d lots",
  ["%s · 1 lot"] = "%s · 1 lot",
  ["%s · over your cap"] = "%s · au-dessus de votre plafond",
  ["no cap for this item. Right-click the line to set one"] =
    "aucun plafond pour cet objet. Clic droit sur la ligne pour en fixer un",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "ACHETER %d · %s",
  ["BUY · %s"] = "ACHETER · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "Objet introuvable. Faites Maj+clic dessus, ou tapez son ID d'objet.",
  ["Item to add"] = "Objet à ajouter",
  ["Make a list once, buy it here at or under your price."] =
    "Faites une liste une fois, achetez ici à votre prix ou moins.",
  ["Remove from the list"] = "Retirer de la liste",
  ["or plan a whole profession on goldcap.gg"] = "ou planifiez tout un métier sur goldcap.gg",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "MASQUER LES DÉTAILS ▲",
  ["SHOW DETAILS ▼"] = "AFFICHER LES DÉTAILS ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] =
    "plan mis à jour sur goldcap.gg · +%d -%d lignes",
  ["~ goldcap.gg market value, no live quote yet"] =
    "~ valeur de marché goldcap.gg, pas encore de cotation en direct",
  ["→ needs price"] = "→ prix requis",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "Le jeu n'a pas encore chargé %d objets, ils sont laissés de côté. Exportez à nouveau dans un instant.",
  ["%s and %d more"] = "%s et %d autres",
  ["+ New"] = "+ Nouvelle",
  ["Add to favourites"] = "Ajouter aux favoris",
  ["Added %d items to %s."] = "%d objets ajoutés à %s.",
  ["%s (%d versions)"] = "%s (%d versions)",
  ["Added %d× %s to %s."] = "%d× %s ajouté à %s.",
  ["Added %d× %s to a new list, %s."] = "%d× %s ajouté à une nouvelle liste, %s.",
  ["Copy as a TSM item list"] = "Copier comme liste d'objets TSM",
  ["Copy for Auctionator"] = "Copier pour Auctionator",
  ["Delete"] = "Supprimer",
  ["Delete %s? This cannot be undone."] = "Supprimer %s ? Cette action est définitive.",
  ["Delete this list…"] = "Supprimer cette liste…",
  ["Export"] = "Exporter",
  ["From goldcap.gg: rename or remove it there"] =
    "De goldcap.gg : renomme-la ou retire-la là-bas",
  ["GoldCap: Import a list"] = "GoldCap : Importer une liste",
  ["Import a list…"] = "Importer une liste…",
  ["One list per subgroup"] = "Une liste par sous-groupe",
  ["Import into this list…"] = "Importer dans cette liste…",
  ["Imported %s with %d items."] = "%s importée avec %d objets.",
  ["List %d"] = "Liste %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "Les listes viennent de goldcap.gg par le Companion, ou créez-en une ici avec + Nouvelle.",
  ["Lists: click to switch, make, import or export one"] =
    "Listes : clique pour changer, créer, importer ou exporter une liste",
  ["Move down"] = "Descendre",
  ["Move up"] = "Monter",
  ["Name this list"] = "Nom de la liste",
  ["New list"] = "Nouvelle liste",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "Collez une liste de goldcap.gg, TSM ou Auctionator et cliquez sur Importer.",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "Collez une liste de goldcap.gg, TSM ou Auctionator et cliquez sur Importer. Ses objets sont ajoutés à %s.",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Appuyez sur Ctrl+C pour copier, puis importez-la dans l'onglet Achats d'Auctionator.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] =
    "Appuyez sur Ctrl+C pour copier, puis importez-la dans un groupe TSM.",
  ["Remove from favourites"] = "Retirer des favoris",
  ["Rename…"] = "Renommer…",
  ["Save"] = "Enregistrer",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "Le jeu n'a pas pu identifier ces objets : %s. Ajoutez-les plutôt par Maj+clic dans la case d'objet.",
  ["There are no items in this list."] = "Cette liste ne contient aucun objet.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "C'est l'export de groupe compressé de TSM, que seul TSM sait décompresser. Collez-le sur goldcap.gg/list, cliquez là-bas sur « Copier comme groupe TSM » et collez le résultat ici.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "GoldCap ne sait pas lire cette liste. Collez une liste de goldcap.gg, TSM ou Auctionator.",
  ["in game"] = "en jeu",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "Les composants de marchand de la liste. Appuyez sur Ctrl+C pour copier la liste.",
  ["Vendor list"] = "Liste du marchand",
  ["run imported: %s (%d lines)"] = "liste importée : %s (%d lignes)",
  ["the run string is not valid"] = "la chaîne de liste n'est pas valide",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "prochain achat : %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "Ajouter",
  ["Added %d items to a new list, %s."] = "%d objets ajoutés à une nouvelle liste, %s.",
  ["Clear"] = "Effacer",
  ["Could not read: %s."] = "Illisible : %s.",
  ["Items to add: %d (%s)"] = "À ajouter : %d (%s)",
  ["Recent:"] = "Récents :",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Maj+clic sur des objets, tapez un nom, ou un ID d'objet avec x et la quantité : 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "DISPONIBLES",
  ["Back to %s"] = "Retour à %s",
  ["Click to buy it here. Right-click to add it to a list."] =
    "Cliquez pour l'acheter ici. Clic droit pour l'ajouter à une liste.",
  ["Close search"] = "Fermer la recherche",
  ["How many"] = "Combien",
  ["Loading more results…"] = "Chargement d'autres résultats…",
  ["More results"] = "Plus de résultats",
  ["Nothing on sale for “%s”."] = "Rien en vente pour « %s ».",
  ["On sale for “%s”: %d"] = "En vente pour « %s » : %d",
  ["Open the auction house to search what's on sale."] =
    "Ouvrez l'hôtel des ventes pour chercher ce qui est en vente.",
  ["PRICE FROM"] = "À PARTIR DE",
  ["Search again"] = "Relancer la recherche",
  ["Searching the auction house for “%s”…"] = "Recherche de « %s » à l'hôtel des ventes…",
  ["The auction house did not answer. Search again."] =
    "L'hôtel des ventes n'a pas répondu. Relancez la recherche.",
  ["Waiting for the auction house…"] = "En attente de l'hôtel des ventes…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "cette recette transforme un composant en plusieurs objets différents (prospection, broyage, mouture), donc elle n'a pas de coût",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d : aucun achat trouvé, ni ici ni sur tes autres personnages",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d : seulement %d ont été achetés, le reste n'a pas de prix",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d : obtenu par prospection, broyage ou mouture, pas acheté",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d : acheté sous des variantes différentes, on ne sait donc pas laquelle a servi",
  ["%s: %d at the vendor price, %s each"] =
    "%s : %d au prix du marchand, %s pièce",
  ["%s: priced from another character's purchases"] =
    "%s : valorisé d'après les achats d'un autre personnage",
  ["%s: %d at the market price, %s each"] =
    "%s : %d au prix du marché, %s l'unité",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "Une partie de ce coût est une estimation : les composants que vous n'avez pas achetés sont comptés à leur prix actuel à l'hôtel des ventes",
  ["Vendor"] =
    "Marchand",
  ["SELLING %d"] = "EN VENTE %d",
  ["NOT SELLING %d"] = "PAS EN VENTE %d",
  ["POST lists these"] = "VENDRE les met en vente",
  ["Tick one to have POST list it."] = "Coche un objet pour que VENDRE le mette en vente.",
  ["Selling"] = "En vente",
  ["Not selling"] = "Pas en vente",
  ["POST lists it, and so does the key for posting the next item."] = "VENDRE le met en vente, de même que la touche pour l'objet suivant.",
  ["POST passes it by. Click the item to post it from the bar below."] = "VENDRE le passe. Clique sur l'objet pour le vendre depuis la barre du bas.",
  ["Marked for you: you bought it on DEALS."] = "Marqué pour toi : tu l'as acheté dans DEALS.",
  ["Click to change."] = "Clique pour changer.",
  ["Done for this visit"] = "Fait pour cette visite",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "VENDRE le passe jusqu'à ce que tu fermes l'hôtel des ventes. Clique pour que VENDRE le remette en vente.",
  ["Mark what to sell with the circle"] = "Marque d'un cercle ce que tu veux vendre",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "Ce que te rapporte tout ce que VENDRE met en vente si tout part à ces prix, après les 5 % de commission de l'hôtel des ventes.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "Ce que te rapportent tes enchères si elles partent toutes, après les 5 % de commission de l'hôtel des ventes.",
  ["HOW MANY"] = "QUANTITÉ",
  ["MAX"] = "MAX",
  ["skipped"] = "passé",
  ["posted"] = "en vente",
  ["POST"] = "VENDRE",
  ["SKIP"] = "PASSER",
  ["then %s"] = "puis %s",
  ["need %d"] = "besoin %d",
  ["need %d · have %d"] = "besoin %d · possédé %d",
  ["cap %s"] = "plafond %s",
  ["no cap"] = "sans plafond",
  ["%s under your cap"] = "%s sous ton plafond",
  ["at your cap"] = "pile au plafond",
  ["for %d"] = "pour %d",
  ["goes into %s"] = "pour %s",
  ["market price"] = "prix du marché",
  ["craft %d× (%d per craft)"] = "fabriquer %d× (%d par fabrication)",
  ["%s spent"] = "%s dépensé",
  ["No list yet"] = "Pas encore de liste",
  ["Add to %s"] = "Ajouter à %s",
  ["Add to a new list"] = "Ajouter à une nouvelle liste",
  ["Add %d to a list"] = "Ajouter %d à une liste",
  ["Checking %d gear, pets and recipes…"] = "Vérification de l'équipement, des mascottes et des recettes (%d)…",
  ["Deals appear here as the auction house answers."] = "Les bonnes affaires s'affichent ici à mesure que l'hôtel des ventes répond.",
  ["checking items %d of %d"] = "vérification des objets %d sur %d",
  ["deals %s · watching %d items"] = "affaires %s · %d objets surveillés",
  ["Flips"] = "Revente",
  ["Rare finds"] = "Trouvailles rares",
  ["No flips on this realm right now"] = "Rien à revendre sur ce royaume pour l'instant",
  ["No rare finds on this realm right now"] =
    "Aucune trouvaille rare sur ce royaume pour l'instant",
  ["Nothing here you lack"] = "Rien ici ne te manque",
  ["Only what I lack"] = "Seulement ce qui me manque",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "N'affiche que ce que ton compte n'a pas encore collecté : apparences, mascottes, jouets et montures, et les recettes que ce personnage ne connaît pas.",
  ["Not collected"] = "Non collecté",
  ["Not known by this character"] = "Inconnu de ce personnage",
  ["Appearance known"] = "Apparence connue",
  ["Cheapest of %d realms"] = "Le moins cher des %d royaumes",
  ["Among the cheapest 10%% of %d realms"] = "Parmi les 10%% les moins chers des %d royaumes",
  ["Cheaper than 3 in 4 of %d realms"] = "Moins cher que 3 royaumes sur 4 (sur %d)",
  ["Sold %d times in 30 days"] = "Vendu %d fois en 30 jours",
  ["Sold once in 30 days"] = "Vendu une fois en 30 jours",
  ["last for %s %s"] = "dernière vente à %s %s",
  ["%d days ago"] = "il y a %d jours",
  ["1 day ago"] = "il y a 1 jour",
  ["%d hours ago"] = "il y a %d heures",
  ["1 hour ago"] = "il y a 1 heure",
  ["less than an hour ago"] = "il y a moins d'une heure",
  ["No sale seen in 30 days"] = "Aucune vente vue en 30 jours",
  ["Sold %d times in 7 days on %d realms"] = "Vendu %d fois en 7 jours sur %d royaumes",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "Trouvaille rare : rarement vendue, donc GoldCap ne lui donne aucun prix",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "Bienvenue sur GoldCap",
  ["Your GoldCap prices"] = "Tes prix GoldCap",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap affiche ses prix dans les infobulles des objets. À l'hôtel des ventes, l'onglet GoldCap propose :",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "Trouve les objets en vente sous leur prix habituel et vérifie chacun avant que tu achètes.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "Trouve les objets en vente sous le prix d'un marchand, ou bien sous leur prix habituel.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "Estime tout ce qui est dans tes sacs. VENDRE le met en vente, un objet par clic.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "Ce que tu as vendu, et le bénéfice de chaque vente dont GoldCap connaît le prix d'achat.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "Listes de courses pour l'artisanat : achète chaque objet jusqu'au prix que tu fixes.",
  ["No prices for your region yet"] = "Pas encore de prix pour ta région",
  ["Only the prices GoldCap came with, from %s ago"] = "Seulement les prix livrés avec GoldCap, vieux de %s",
  ["Fresh prices from the Companion, %s ago"] = "Prix récents de Companion, il y a %s",
  ["The Companion last sent prices %s ago"] = "Companion a envoyé des prix pour la dernière fois il y a %s",
  ["You pasted these prices %s ago"] = "Tu as collé ces prix il y a %s",
  ["The Companion's prices could not be read"] = "Les prix de Companion n'ont pas pu être lus",
  ["Everyone's prices are in, from %s ago"] = "Les prix de tous les joueurs sont là, vieux de %s",
  ["The GoldCap Companion brought another auction house's prices."] =
    "GoldCap Companion a apporté les prix d'un autre hôtel des ventes.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "Pour avoir ceux d'ici, laisse un scan se terminer ici, tape /reload, attends une dizaine de secondes et tape encore /reload.",
  ["No prices from other players for this auction house yet"] =
    "Pas encore de prix d'autres joueurs pour cet hôtel des ventes",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "Pas de prix récents pour ton royaume, donc DEALS ne trouve aucune affaire. GoldCap Companion les apporte et les garde à jour : %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "Tes prix collés datent de %s. GoldCap Companion en récupère des récents toutes les 30 minutes et apporte tes groupes de goldcap.gg : %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion n'a pas envoyé de prix depuis %s. Vérifie qu'il est lancé, son icône se trouve à côté de l'horloge : %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Impossible de lire ce que le Companion a écrit. Mets à jour GoldCap et GoldCap Companion : %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion ajoute à tes scans ceux de tous les joueurs GoldCap de cet hôtel des ventes, pour plus d'objets avec un prix et des prix plus récents : %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "Pas encore de prix d'autres joueurs pour cet hôtel des ventes. Si GoldCap Companion n'est pas lancé, lance-le : %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "Personne n'a partagé de scan de cet hôtel des ventes depuis %s",
  ["Prices from your own scans only"] = "Prix issus de tes propres scans uniquement",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "Ces prix sont fournis avec GoldCap et ne changent que quand GoldCap lui-même est mis à jour. DEALS a besoin de prix récents de ton royaume pour trouver quelque chose, donc d'ici là il ne trouve aucune bonne affaire.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "GoldCap n'est fourni avec aucun prix pour ta région, donc DEALS ne trouve aucune bonne affaire tant que GoldCap Companion ne les apporte pas.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "Les nouveaux prix arrivent dans GoldCap à chaque connexion ou avec /reload.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS et tous les prix se basent sur ce qu'il a envoyé en dernier. Vérifie que GoldCap Companion est lancé (son icône se trouve à côté de l'horloge), puis tape /reload.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Un texte collé est périmé en moins d'un jour. GoldCap Companion récupère des prix récents pour toi toutes les 30 minutes.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Avec des prix aussi vieux, DEALS peut montrer des affaires qui n'existent plus. GoldCap Companion récupère des prix récents pour toi toutes les 30 minutes.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap n'a pas pu lire ce que Companion a écrit (%s). Mets à jour GoldCap et GoldCap Companion, puis tape /reload.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "Tes propres scans et ceux de tous les autres joueurs GoldCap sont combinés : pour chaque objet, le prix le plus récent l'emporte.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "Tes propres scans fonctionnent toujours. Vérifie que GoldCap Companion est lancé (son icône se trouve à côté de l'horloge), puis tape /reload.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "Tes propres scans fonctionnent en attendant. Si GoldCap Companion n'est pas lancé, démarre-le et tape /reload.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion est lancé et apporte chaque scan de cet hôtel des ventes que partagent les joueurs GoldCap, mais aucun n'est arrivé récemment. Tes propres scans fonctionnent toujours.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap ne connaît que ce que tes propres scans de cet hôtel des ventes ont trouvé. Avec GoldCap Companion, tu reçois aussi les scans de tous les joueurs GoldCap d'ici : plus d'objets avec un prix, et des prix plus récents.",
  ["Get GoldCap Companion"] = "Obtenir GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "Une petite application gratuite pour Windows, macOS et Linux. Elle récupère les prix de ton royaume toutes les 30 minutes, sans compte. Son code est ouvert sur GitHub.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "Une petite application gratuite pour Windows, macOS et Linux. Toutes les 30 minutes, elle apporte les prix scannés par chaque joueur GoldCap dans ton hôtel des ventes, sans compte. Son code est ouvert sur GitHub.",
  ["1. Copy this link (%s) and open it in your browser:"] =
    "1. Copie ce lien (%s) et ouvre-le dans ton navigateur :",
  ["2. Install GoldCap Companion and start it."] = "2. Installe GoldCap Companion et lance-le.",
  ["3. Back in the game, type /reload."] = "3. De retour en jeu, tape /reload.",
  ["Not installed on this computer? It is here:"] = "Pas installé sur cet ordinateur ? Il est ici :",
  ["The latest version is here:"] = "La dernière version est ici :",
  ["/gc companion opens this window again."] = "/gc companion rouvre cette fenêtre.",
  ["Got it"] = "Compris",
  ["Don't remind me"] = "Ne plus me rappeler",
  ["sells within a day"] = "se vend en moins d'un jour",
  ["sells in about 1 day"] = "se vend en 1 jour environ",
  ["sells in about %d days"] = "se vend en %d jours environ",
  ["Sell here for %s, %s"] = "Vendez-le ici à %s, %s",
  ["Sell on %s for %s, %s"] = "Vendez-le sur %s à %s, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "Rapporte plus sur %s, où vous n'avez aucun personnage : %s, %s",
  ["Among the 5 cheapest of %d realms"] = "Parmi les 5 moins chers des %d royaumes",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "Le prix est vérifié par rapport à ce que l'objet s'est vendu dans la région. Où il se vend le mieux, juste en dessous.",
  ["Sell on"] = "Vendre sur",
  ["Cheapest realms"] = "Moins chers",
  ["Better on"] = "Mieux sur",
  ["under a day"] = "moins d'un jour",
  ["about 1 day"] = "1 jour environ",
  ["about %d days"] = "%d jours environ",
  ["top 5 of %d"] = "top 5 sur %d",
  ["this realm"] = "ce royaume",
  ["Put in the Warband Bank"] = "Déposer à la banque de bataillon",
  ["Take out to sell here"] = "Retirer pour vendre ici",
  ["Can't be sold"] = "Invendable",
  ["Warbound until equipped: the auction house refuses it"] = "Lié au bataillon jusqu'à ce qu'il soit équipé : l'hôtel des ventes le refuse",
  ["here: %s, %s"] = "ici : %s, %s",
  ["for %s: %s, %s"] = "pour %s : %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "Connectez ensuite un personnage de ce royaume et ouvrez une banque : GoldCap indique quoi retirer.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "Mettez-le ensuite en vente depuis l'onglet Vendre de GoldCap à l'hôtel des ventes.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "À une banque : quels objets à revendre déposer à la banque de bataillon pour un autre de vos royaumes, et lesquels retirer pour les vendre ici. /gc route les liste partout.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "Où chaque objet se vend arrive avec les données de région du Companion : rien pour l'instant.",
  ["Nothing in your bags sells notably better on another of your realms."] = "Rien dans vos sacs ne se vend nettement mieux sur un autre de vos royaumes.",
  ["What to take out of the Warband Bank shows at a bank."] = "Ce qu'il faut retirer de la banque de bataillon s'affiche à une banque.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "GROUPE",
  ["Listed at or under the deal price of a group you follow (%s)"] = "Mis en vente au prix de bonne affaire d'un groupe que tu suis ou en dessous (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "1 à la fois",
  ["all you have"] = "tout ce que tu as",
  ["%d h"] = "%d h",
  ["not under %d%% of usual"] = "pas sous %d%% du prix habituel",
  ["not under the cost to craft"] = "pas sous le coût de fabrication",
  ["%d%% cheaper each time it comes back"] = "%d%% moins cher à chaque retour",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "Groupe que tu suis : %s",
  ["Marked for you: it is in a group you follow."] = "Marqué pour toi : il est dans un groupe que tu suis.",
  ["under group floor"] = "sous le plancher du groupe",
  ["the market is under your group's floor. Type a price to post anyway"] = "le marché est sous le plancher de ton groupe. Saisis un prix pour mettre en vente quand même",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "petit écart",
  ["relisting would go under your group's floor. Hold"] = "remettre en vente passerait sous le plancher de ton groupe. Garde-le",
  ["undercut by less than your cancel setting. Hold"] = "écart plus petit que ton réglage d'annulation. Garde-le",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "Annuler %d lots ? Tu perds %s de cautions. Un appui par lot, d'abord CONFIRMER.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "Annuler %d lots ? Un appui par lot, d'abord CONFIRMER.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "Annuler 1 lot ? Tu perds sa caution de %s. Appuie sur CONFIRMER.",
  ["Cancel 1 lot? Press CONFIRM."] = "Annuler 1 lot ? Appuie sur CONFIRMER.",
  ["CANCEL NEXT (%d)"] = "ANNULER LE SUIVANT (%d)",
  ["Press again to cancel the next lot"] = "Appuie à nouveau pour annuler le lot suivant",
  ["Stopped: 20 seconds without a press"] = "Arrêté : 20 secondes sans appui",
  ["Stop"] = "Arrêter",
  ["Forget kept items"] = "Oublier les objets gardés",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "Vendre au marchand liste les objets non liés qu'un marchand paie autant que l'hôtel des ventes après sa commission, d'après un prix de l'hôtel des ventes des dernières 24 heures seulement, jamais d'après les prix fournis avec l'addon. Les objets gris restent au bouton de vente de la camelote de la fenêtre du marchand.",
  ["Sell to vendor"] = "Vendre au marchand",
  ["Sell %d for %s"] = "Vendre %d pour %s",
  ["%d more after this"] = "%d de plus après celle-ci",
  ["Right click a line to keep that item."] = "Clic droit sur une ligne pour garder cet objet.",
  ["Never sell this"] = "Ne jamais vendre",
  ["The game sells one stack per press here."] = "Le jeu ne vend ici qu'une pile par appui.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "%d piles vendues pour %s. Le rachat garde les 12 dernières ventes.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "1 pile vendue pour %s. Le rachat garde les 12 dernières ventes.",
  ["Reagents cost %s"] = "Les composants coûtent %s",
  ["One craft sells for %s after the auction house cut"] = "Une fabrication se vend %s après la commission de l'hôtel des ventes",
  ["Profit %s"] = "Profit %s",
  ["No GoldCap price for %s"] = "Pas de prix GoldCap pour %s",
  ["Worth crafting"] = "Rentable à fabriquer",
  ["Sells about %s a day"] = "Se vend environ %s fois par jour",
  ["Slow seller"] = "Se vend lentement",
  ["Reagents for one craft"] = "Composants pour une fabrication",
  ["Sold a day on your auction house"] = "Vendus par jour dans votre hôtel des ventes",
  ["under one"] = "moins d'un",
  ["Profit a day if you sold them all"] = "Profit par jour si vous les vendez tous",
  ["up to %s"] = "jusqu'à %s",
  ["Deposit to post one"] = "Dépôt pour en mettre un en vente",
  ["%s, back when it sells"] = "%s, rendu à la vente",
  ["Click to open the recipe. Right-click to queue it."] = "Cliquez pour ouvrir la recette. Clic droit pour la mettre en file.",
  ["Not learned yet. Click to see the recipe."] = "Pas encore apprise. Cliquez pour voir la recette.",
  ["Unlearned recipes too"] = "Recettes non apprises aussi",
  ["Not learned"] = "Non apprise",
  ["The profession window's own filter hides recipes you have not learned."] = "Le filtre de la fenêtre de métier masque les recettes que vous n'avez pas apprises.",
  ["Best profit a craft"] = "Meilleur profit par fabrication",
  ["reagents at their cheapest quality"] = "composants à leur qualité la moins chère",
  ["Costs %s, sells for %s"] = "Coûte %s, se vend %s",
  ["%d a craft. Costs %s, sells for %s"] = "%d par fabrication. Coûte %s, se vend %s",
  ["about %s a day"] = "environ %s par jour",
  ["Add one craft to the queue"] = "Ajouter une fabrication à la file",
  ["Hide this panel"] = "Masquer ce panneau",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "Le bouton GoldCap au bord de la fenêtre le fait revenir. RÉGLAGES, AFFICHAGE désactive les deux.",
  ["Note at vendors"] = "Note chez les marchands",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "Afficher le panneau GoldCap : Rentable à fabriquer et la file de fabrication.",
  ["1 more recipe makes no profit now."] = "1 autre recette ne rapporte aucun profit pour l'instant.",
  ["%d more recipes make no profit now."] = "%d autres recettes ne rapportent aucun profit pour l'instant.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "1 recette n'a pas de prix GoldCap pour un composant ou ce qu'elle fabrique.",
  ["%d have no GoldCap price for a reagent or what they make."] = "%d recettes n'ont pas de prix GoldCap pour un composant ou ce qu'elles fabriquent.",
  ["No recipe here has a GoldCap price yet"] = "Aucune recette ici n'a encore de prix GoldCap",
  ["No recipe here makes a profit now"] = "Aucune recette ici ne rapporte de profit pour l'instant",
  ["This recipe"] = "Cette recette",
  ["In queue: %d"] = "Dans la file : %d",
  ["Restock to %d"] = "Compléter à %d",
  ["Reagents"] = "Composants",
  ["Sells for, after cut"] = "Vente après commission",
  ["Profit a craft"] = "Profit par fabrication",
  ["Add to queue"] = "Ajouter à la file",
  ["Restock to"] = "Compléter à",
  ["How many crafts of %s?"] = "Combien de fabrications de %s ?",
  ["Restock %s to how many? 0 takes it off the queue."] = "Compléter %s jusqu'à combien ? 0 le retire de la file.",
  ["Type a whole number"] = "Saisis un nombre entier",
  ["Queue"] = "File",
  ["%d to craft"] = "%d à fabriquer",
  ["%d to craft. Reagents for %d now"] = "%d à fabriquer. Composants pour %d maintenant",
  ["Restock to %d: you hold %d, %d crafts"] = "Compléter à %d : %d en stock, %d fabrications",
  ["Restock to %d: you hold %d, 1 craft"] = "Compléter à %d : %d en stock, 1 fabrication",
  ["%d crafted, %d to go"] = "%d fabriqués, encore %d",
  ["Crafting %d one after another. Moving stops it."] = "Fabrique %d l'un après l'autre. Bouger l'interrompt.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "Enchères pas encore comptées : ouvre l'onglet Vendre de GoldCap à l'hôtel des ventes",
  ["Remove from queue"] = "Retirer de la file",
  ["The queue is empty. Add a recipe from This recipe."] = "La file est vide. Ajoute une recette depuis « Cette recette ».",
  ["Missing"] = "Manquant",
  ["about %s to buy"] = "environ %s à acheter",
  ["%d have no price yet"] = "%d n'ont pas encore de prix",
  ["1 has no price yet"] = "1 n'a pas encore de prix",
  ["%d in your mailbox"] = "%d dans ta boîte aux lettres",
  ["about %s"] = "environ %s",
  ["%s is not sold on the auction house"] = "%s ne se vend pas à l'hôtel des ventes",
  ["Nothing is missing for the queue"] = "Rien ne manque pour la file",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "Rien à acheter. Récupère ce qui attend dans ta boîte aux lettres avant de fabriquer.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "Des composants attendent dans ta boîte aux lettres. Récupère-les avant de fabriquer.",
  ["Make a BUY list"] = "Créer une liste BUY",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "L'onglet BUY de l'hôtel des ventes achète ce qui manque, et la liste suit la file.",
  ["Craft queue"] = "File de fabrication",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "La liste BUY %s est prête dans l'onglet BUY de l'hôtel des ventes",
  ["Currency %d"] = "Monnaie %d",
  ["%d in bags, %d in the Warband Bank"] = "%d dans les sacs, %d à la banque de bataillon",
  ["Keep in bags: %d of each"] = "Garder dans les sacs : %d de chaque",
  ["How many of each item in %s to keep in your bags?"] = "Combien de chaque objet de %s garder dans tes sacs ?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "Reste dans les sacs : %s ×%d, encore remboursable",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "Reste dans les sacs : %s ×%d, la banque de bataillon ne le prend pas",
  ["%d in bags, %d in your bank"] = "%d dans les sacs, %d dans ta banque",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "Reste dans les sacs : %s ×%d, ta banque ne le prend pas",
  ["None of your groups' items are in your bags or this bank."] = "Aucun objet de tes groupes n'est dans tes sacs ni dans cette banque.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "Aucun objet de tes groupes n'est dans tes sacs ni dans cette banque. Il y en a dans %s : choisis-la en haut.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "Tu ne suis encore aucun groupe. Suis-en sur goldcap.gg, dans Groupes, et GoldCap Companion les amène ici : ce que chacun a dans tes sacs et cette banque, à déposer ou retirer en un clic.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "Trésor",
  ["Bags %d free"] = "Sacs : %d libres",
  ["Bank %d free"] = "Banque : %d libres",
  ["Your groups"] = "Tes groupes",
  ["bags"] = "sacs",
  ["bank"] = "banque",
  ["Store all"] = "Tout déposer",
  ["Take all out"] = "Tout retirer",
  ["Store"] = "Déposer",
  ["Take out"] = "Retirer",
  ["%s ×%d (%d left)"] = "%s ×%d (encore %d)",
  ["Nothing to move"] = "Rien à déplacer",
  ["Gather"] = "Récolte",
  ["Craft"] = "Artisanat",
  ["Flip"] = "Revente",
  ["Stock"] = "Réserve",
  ["%d groups"] = "%d groupes",
  ["%d more groups have nothing to move at this bank"] = "%d autres groupes n'ont rien à déplacer dans cette banque",
  ["1 more group has nothing to move at this bank"] = "1 autre groupe n'a rien à déplacer dans cette banque",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "À déplacer %d",
  ["All %d"] = "Tous %d",
  ["By value"] = "Par valeur",
  ["By name"] = "Par nom",
  ["No group or item matches your search."] = "Aucun groupe ni objet ne correspond à ta recherche.",
  ["%d groups selected"] = "%d groupes sélectionnés",
  ["1 group selected"] = "1 groupe sélectionné",
  ["Clear the selection"] = "Effacer la sélection",
  ["Moving to %s"] = "Déplacement vers la %s",
  ["Moving to your bags"] = "Déplacement vers tes sacs",
  ["Tick groups to move several at once"] = "Coche des groupes pour en déplacer plusieurs à la fois",
  ["Worth about %s"] = "Valeur d'environ %s",
  ["Stop moving"] = "Arrêter le déplacement",
  ["%d stacks into %s"] = "%d piles vers la %s",
  ["1 stack into %s"] = "1 pile vers la %s",
  ["%d stacks into your bags"] = "%d piles vers tes sacs",
  ["1 stack into your bags"] = "1 pile vers tes sacs",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", %d masqués",
  ["Ready now"] = "Prêt maintenant",
  ["Prices are up"] = "Les prix montent",
  ["For your crafts"] = "Pour ton artisanat",
  ["Put away"] = "Ranger",
  ["%d items sell above your usual price"] = "%d objets se vendent au-dessus de ton prix habituel",
  ["1 item sells above your usual price"] = "1 objet se vend au-dessus de ton prix habituel",
  ["Nothing sells above your usual price now"] = "Rien ne se vend au-dessus de ton prix habituel pour l'instant",
  ["Reagents for the %d crafts in your queue"] = "Composants pour les %d fabrications de ta file",
  ["Reagents for the craft in your queue"] = "Composants pour la fabrication de ta file",
  ["Your craft queue is empty"] = "Ta file de fabrication est vide",
  ["What you are not selling now, keeping what each group keeps"] = "Ce que tu ne vends pas maintenant ; ce que chaque groupe garde reste dans tes sacs",
  ["Take out %s"] = "Retirer %s",
  ["Take out %d stacks"] = "Retirer %d piles",
  ["Take out 1 stack"] = "Retirer 1 pile",
  ["Store %d stacks"] = "Déposer %d piles",
  ["Store 1 stack"] = "Déposer 1 pile",
  ["%d stacks"] = "%d piles",
  ["1 stack"] = "1 pile",
  ["and %d more"] = "et %d de plus",
  ["These sell above the usual price you set for their group."] = "Ils se vendent au-dessus du prix habituel que tu as fixé pour leur groupe.",
  ["Price per unit: now / usual"] = "Prix à l'unité : maintenant / habituel",
  ["Takes them out to your bags, ready for the Sell tab."] = "Les retire dans tes sacs, prêts pour l'onglet Vendre.",
  ["What your craft queue needs that your bags lack, from this bank."] = "Ce dont ta file de fabrication a besoin et qui manque dans tes sacs, depuis cette banque.",
  ["Per reagent: need / in bags / taken"] = "Par composant : besoin / dans les sacs / retiré",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "Laisse de côté ce qui se vend au-dessus de son prix habituel et ce dont ta file de fabrication a besoin.",
  ["Carry to another realm"] = "À emporter sur un autre royaume",
  ["Put in"] = "Déposer",
  ["Make room"] = "Faire de la place",
  ["Put back"] = "Remettre",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "Déplace vers la %s chaque pile de tes sacs qu'elle accepte, sauf la pierre de foyer, et retient ce qui est parti pour Remettre.",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "Reprend de la %s ce que Faire de la place y a mis. Cela arrive là où tes sacs ont de la place, pas dans les anciens emplacements.",
  ["What Make room put away is in %s: switch to it to put it back."] = "Ce que Faire de la place a rangé est dans la %s : passe sur celle-ci pour le remettre.",
  ["Make room has put nothing away to bring back."] = "Faire de la place n'a rien rangé à remettre.",
  ["Prices from the Companion, %s ago"] = "Prix de Companion, il y a %s",
  ["What Make room put away is still in %s: put it back first."] = "Ce que Faire de la place a rangé est toujours dans la %s : remets-le d'abord.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "Une version plus récente de GoldCap a enregistré ce dont Faire de la place se souvient : mets GoldCap à jour pour l'utiliser.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap ne connaît pas encore le nom et le royaume de ce personnage, donc Faire de la place ne peut pas retenir ce qu'il range.",
  ["GROUPS"] = "GROUPES",
  ["ALL %d"] = "TOUT %d",
  ["MY GROUPS %d"] = "MES GROUPES %d",
  ["MY GROUPS"] = "MES GROUPES",
  ["Post goes through your groups only"] = "VENDRE ne parcourt que tes groupes",
  ["Post goes through %s only"] = "VENDRE ne parcourt que %s",
  ["Nothing left in this group"] = "Plus rien dans ce groupe",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "Tout ce que tes sacs contenaient de ce groupe est en vente. Choisis TOUT pour voir le reste de tes sacs.",
  ["Nothing of this group is listed"] = "Rien de ce groupe n'est en vente",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "Aucun objet de ce groupe n'a d'enchère en cours. Choisis TOUT pour voir toutes tes enchères.",
  ["Posting your groups: %d of %d done"] = "Mise en vente de tes groupes : %d sur %d faits",
  ["Posting %s: %d of %d done"] = "Mise en vente de %s : %d sur %d faits",
  ["your default from Settings"] = "ton prix par défaut des Réglages",
  ["%s never posts under %s"] = "%s n'est jamais mis en vente sous %s",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "Chaque objet démarre à ce prix. Le plancher d'un groupe tient toujours, et un prix sous ce que tu as payé reste en rouge.",
  ["Sells here within a day"] = "Se vend ici en moins d'un jour",
  ["Sells here in about 1 day"] = "Se vend ici en 1 jour environ",
  ["Sells here in about %d days"] = "Se vend ici en %d jours environ",
  ["Sells on %s within a day"] = "Se vend sur %s en moins d'un jour",
  ["Sells on %s in about 1 day"] = "Se vend sur %s en 1 jour environ",
  ["Sells on %s in about %d days"] = "Se vend sur %s en %d jours environ",
  ["Sold once in 7 days"] = "Vendu une fois en 7 jours",
  ["Sold %d times in 7 days"] = "Vendu %d fois en 7 jours",
  ["after the 5% cut, if it sells at the region's price"] = "après la commission de 5%, s'il se vend au prix de la région",
  ["a unit, at or under the group's price of %s"] = "l'unité, au prix du groupe de %s ou en dessous",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "D'un groupe que tu suis sur goldcap.gg. À toi de juger s'il se revend.",
  ["Region price"] = "Prix de la région",
  ["Group's price"] = "Prix du groupe",
  ["at or under the group's price. Click Buy to purchase"] = "au prix du groupe ou en dessous. Clique sur Acheter pour acheter",
  ["price checked a moment ago. Whether it sells is your call"] = "prix vérifié à l'instant. À toi de juger s'il se vend",
  ["GoldCap is checking prices here"] = "GoldCap vérifie les prix ici",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "L'hôtel des ventes affiche les recherches de GoldCap dans cette liste, elle change donc toute seule. Pour t'en servir, fais une recherche, choisis une catégorie ou clique sur l'étoile. GoldCap te la laisse ensuite jusqu'à ce que tu cliques sur AUTO ou SCAN.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "Sur ce tableau, Auto vérifie les objets qu'il suit, tour après tour. Passe aux Marchandises et il scanne de nouveau le marché des marchandises.",
  ["Craft %d"] = "Fabriquer %d",
  ["Crafting"] = "Fabrication",
  ["Crafting %s now. Wait for it to finish."] = "Fabrication en cours : %s. Attends que ce soit fini.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "Fabrique %d maintenant, l'un après l'autre, avec les composants que prendrait la fenêtre de métier. Bouger l'interrompt.",
  ["Open %s to craft it here."] = "Ouvre %s pour le fabriquer ici.",
  ["Open this recipe's profession to craft it here."] =
    "Ouvre le métier de cette recette pour la fabriquer ici.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "Pas assez de composants pour une fabrication. Manquant, plus bas, dit quoi trouver.",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "Envoyer aux rerolls",
  ["Postage"] = "Frais de port",
  ["Send all"] = "Tout envoyer",
  ["1 mail to 1 of your characters"] = "1 courrier pour 1 de tes personnages",
  ["%d mails to 1 of your characters"] = "%d courriers pour 1 de tes personnages",
  ["%d mails to %d of your characters"] = "%d courriers pour %d de tes personnages",
  ["%s to %s"] = "%s pour %s",
  ["%s to %s in one mail"] = "%s pour %s en un courrier",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s et %s",
  ["%s. %d stacks."] = "%s. %d piles.",
  ["%s. 1 stack."] = "%s. 1 pile.",
  ["Sending 1 mail"] = "Envoi de 1 courrier",
  ["Sending %d mails"] = "Envoi de %d courriers",
  ["%s went to %s."] = "%s : envoyé à %s.",
  ["%s went to %s in one mail."] = "%s : envoyé à %s en un courrier.",
  ["Sending %s to %s now."] = "Envoi de %s à %s en cours.",
  ["Mail %d of %d: %s to %s"] = "Courrier %d sur %d : %s pour %s",
  ["%d sent"] = "Envoyés : %d",
  ["Nothing to send now"] = "Rien à envoyer pour l'instant",
  ["Follow groups on goldcap.gg to send them to your alts here."] =
    "Suis des groupes sur goldcap.gg pour les envoyer ici à tes rerolls.",
  ["Your groups have nothing in your bags beyond what they keep."] =
    "Tes groupes n'ont rien dans tes sacs au-delà de ce qu'ils gardent.",
  ["Your groups in your bags"] = "Tes groupes dans tes sacs",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "L'or n'est jamais envoyé, et ce qu'un groupe garde reste dans tes sacs. Les objets liés restent aussi. Un courrier contient jusqu'à 12 piles, donc un gros groupe part en plusieurs courriers.",
  ["Keep %d"] = "Garder %d",
  ["Who sells it?"] = "Qui le vend ?",
  ["This character"] = "Ce personnage",
  ["Send"] = "Envoyer",
  ["Send to %s? Press again"] = "Envoyer à %s ? Appuie à nouveau",
  ["Sent"] = "Envoyé",
  ["Sending"] = "Envoi",
  ["Next"] = "Ensuite",
  ["Choose who it goes to, once. GoldCap remembers."] = "Choisis une fois à qui ça va. GoldCap s'en souvient.",
  ["This character sells them, so they stay."] = "Ce personnage les vend, donc ils restent.",
  ["Nothing to send beyond what it keeps."] = "Rien à envoyer au-delà de ce qu'il garde.",
  ["Bound to you: a mail cannot take it."] = "Lié à toi : un courrier ne peut pas l'emporter.",
  ["Can still be refunded: a mail would end that, so it stays."] =
    "Encore remboursable : un courrier y mettrait fin, donc il reste.",
  ["Who sells %s?"] = "Qui vend %s ?",
  ["Your characters on this realm"] = "Tes personnages sur ce royaume",
  ["Type a name"] = "Saisir un nom",
  ["Nobody yet"] = "Personne pour l'instant",
  ["gets %s"] = "reçoit %s",
  ["seen today"] = "vu aujourd'hui",
  ["seen yesterday"] = "vu hier",
  ["seen %d days ago"] = "vu il y a %d jours",
  ["Name or Name-Realm"] = "Nom ou Nom-Royaume",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "Pour un nom qui n'est pas l'un de tes personnages, GoldCap demande une fois, avant le premier courrier.",
  ["Type a character name"] = "Saisis un nom de personnage",
  ["Mail goes only to a character on this realm or a connected one."] =
    "Le courrier ne va qu'à un personnage de ce royaume ou d'un royaume connecté.",
  ["Mail goes only to a character of your faction."] = "Le courrier ne va qu'à un personnage de ta faction.",
  ["Don't send this group"] = "Ne pas envoyer ce groupe",
  ["Send this group again"] = "Envoyer de nouveau ce groupe",
  ["Not sent"] = "Non envoyé",
  ["Not sent from this realm."] = "Non envoyé depuis ce royaume.",
  ["Show 1 group not sent"] = "Afficher 1 groupe non envoyé",
  ["Show %d groups not sent"] = "Afficher %d groupes non envoyés",
  ["Hide the groups not sent"] = "Masquer les groupes non envoyés",
  ["Every group here is set not to be sent."] = "Tous les groupes ici sont réglés pour ne pas être envoyés.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] =
    "La boîte aux lettres n'a pas répondu. Vérifie tes sacs et l'onglet Envoyer un message.",
  ["Stopped: something is on your cursor."] = "Arrêté : tu as quelque chose sur le curseur.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "Aucun emplacement libre pour diviser %s : il en reste donc plus que le nombre à garder.",
  ["The split did not show up in your bags in time and was put back."] = "La part divisée n'est pas apparue à temps dans tes sacs et a été remise à sa place.",
  ["Stopped: the Send Mail tab already holds items."] =
    "Arrêté : l'onglet Envoyer un message contient déjà des objets.",
  ["Stopped: %s would not go into the mail."] = "Arrêté : %s n'a pas pu être joint au courrier.",
  ["Stopped."] = "Arrêté.",
  ["The Send Mail tab was closed."] = "L'onglet Envoyer un message a été fermé.",
  ["Sent 1 mail."] = "1 courrier envoyé.",
  ["Sent %d mails."] = "%d courriers envoyés.",
  ["The mail to %s did not go."] = "Le courrier pour %s n'est pas parti.",
  ["Postage is %s and this character has %s."] = "Les frais de port sont de %s et ce personnage a %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "Tes autres personnages apparaissent ici dès que chacun s'est connecté avec GoldCap.",
  ["Disenchant"] = "Désenchanter",
  ["Disenchant next"] = "Désenchanter le suivant",
  ["Now"] = "En cours",
  ["Mats pay more: about %s against %s from a vendor."] =
    "Les compos rapportent plus : environ %s contre %s chez un marchand.",
  ["A vendor pays more: %s against about %s in mats."] = "Un marchand paie plus : %s contre environ %s en compos.",
  ["GoldCap learns what this gives the first time."] = "GoldCap apprend la première fois ce que cela donne.",
  ["GoldCap has no price yet for what this gives."] = "GoldCap n'a pas encore de prix pour ce que cela donne.",
  ["The auction house pays more: %s after its cut."] = "L'hôtel des ventes paie plus : %s après sa commission.",
  ["Disenchanting"] = "Désenchantement",
  ["One press, one item. A key works too: %s, GoldCap, %s."] =
    "Un clic, un objet. Une touche marche aussi : %s, GoldCap, %s.",
  ["You get about"] = "Tu obtiens environ",
  ["Got so far"] = "Obtenu jusqu'ici",
  ["GoldCap learns what these give as you disenchant."] =
    "GoldCap apprend ce qu'ils donnent au fil de tes désenchantements.",
  ["In this order"] = "Dans cet ordre",
  ["Mats"] = "Compos",
  ["Never disenchant this"] = "Ne jamais désenchanter",
  ["Left out: the auction house pays more"] = "Écartés : l'hôtel des ventes paie plus",
  ["Left out: a vendor pays more"] = "Écartés : un marchand paie plus",
  ["Mats: about %s"] = "Compos : environ %s",
  ["Vendor %s, mats about %s"] = "Marchand %s, compos environ %s",
  ["Disenchant anyway"] = "Désenchanter quand même",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "Compos, c'est ce que tes propres désenchantements de tels objets ont donné, aux prix du jour. Jamais dans la liste : les objets d'un ensemble d'équipement, ceux que tu peux encore rendre ou échanger, ceux d'un groupe que tu suis et ceux que tu gardes. Clic sur une ligne pour que l'objet soit le prochain désenchanté. Clic droit sur une ligne pour garder l'objet.",
  ["Nothing in your bags to disenchant."] = "Rien à désenchanter dans tes sacs.",
  ["Worth disenchanting: %d"] = "Rentable à désenchanter : %d",
  ["Not learned yet: %d"] = "Pas encore appris : %d",
  ["The auction house pays more: %d"] = "L'hôtel des ventes paie plus : %d",
  ["A vendor pays more: %d"] = "Un marchand paie plus : %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "Tableau des affaires",
  ["Disenchant (%d)"] = "Désenchanter (%d)",
  ["Hide this button"] = "Masquer ce bouton",
  ["Click for GoldCap. Drag to move it."] = "Clique pour ouvrir GoldCap. Fais-le glisser pour le déplacer.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "Le bouton GoldCap près de la minicarte est masqué. Tape /gc minimap pour le faire revenir.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "Rien de rentable à désenchanter pour l'instant : un marchand paie plus pour tout ce qui suit.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "Rien de rentable à désenchanter pour l'instant : tout ce qui suit se vend plus cher.",
  ["This character does not know Disenchant."] = "Ce personnage ne connaît pas Désenchanter.",
  ["item level %d"] = "niveau d'objet %d",
  ["%s, next"] = "%s, ensuite",
  ["%s, AH pays more"] = "%s, l'HV paie plus",
  ["%s, vendor pays more"] = "%s, le marchand paie plus",
  ["kept"] = "gardé",
  ["cannot be disenchanted"] = "impossible à désenchanter",
  ["not learned yet"] = "pas encore appris",
  ["no price yet"] = "pas encore de prix",
  ["Kept: 1 item"] = "Conservé : 1 objet",
  ["Kept: %d items"] = "Conservés : %d objets",
  ["Show"] = "Afficher",
  ["Never disenchanted"] = "Jamais désenchantés",
  ["Disenchant it again"] = "Désenchanter de nouveau",
  ["GoldCap could not disenchant these"] = "GoldCap n'a pas pu désenchanter ceux-ci",
  ["Try again"] = "Réessayer",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] =
    "Annuler ce lot et perdre sa caution de %s. Clique à nouveau pour confirmer",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "la caution perdue en annulant peut dépasser ce que la remise en vente te rapporte. Garde-le",
  ["deposit"] = "caution",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "caution %s",
  ["deposit outweighs the gain"] = "caution supérieure au gain",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "Cet objet ne se met en vente qu'en argent entier. Indique un prix sans cuivre",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "Prix de ton scan d'il y a %s et de Companion d'il y a %s",
  ["Prices from your scan %s ago"] = "Prix de ton scan d'il y a %s",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "Un composant vendu par un marchand reçoit son prix dès que tu ouvres ce marchand.",
  ["An auction house price needs at least %d listed."] =
    "Un prix de l'hôtel des ventes demande au moins %d unités en vente.",
  ["Sell for at least %s each to break even."] =
    "Vends au moins %s l'unité pour rentrer dans tes frais.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "Suffisamment en vente",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "Revient sans cesse",
  ["Earns under %s"] = "Rapporte moins de %s",
  ["Raise: next price is %d%% higher"] = "Augmenter : le prix suivant est %d%% plus haut",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "Tes %d déjà en vente couvrent environ %d h de ventes. VENDRE en met %d de plus.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "Il y en a déjà suffisamment en vente. Réappuie sur VENDRE pour mettre les tiens quand même",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] =
    "Environ %d se vendent ici en %d h.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "Personne ne l'a acheté ici ces %d derniers jours. 1 mis en vente pour tester le prix.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "Personne ne l'a acheté ici depuis un jour. 1 mis en vente pour tester le prix.",
  ["Sells about %s a day here"] = "Se vend ici environ %s par jour",
  ["No sales here in %d days"] = "Aucune vente ici depuis %d jours",
  ["No sales here in the last day"] = "Aucune vente ici depuis un jour",
  ["24 h: about %s sell a day here."] = "24 h : il s'en vend ici environ %s par jour.",
  ["24 h: came back unsold %d times at %d h."] = "24 h : revenu invendu %d fois à %d h.",
  ["Deposit %s instead of %s, returned when it sells."] = "Caution %s au lieu de %s, rendue à la vente.",
  ["Post slow sellers for 24 h"] = "Mettre en vente 24 h ce qui se vend lentement",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "Si tu ne choisis pas de durée et qu'aucun groupe n'en fixe, ce qui se vend moins d'une fois par mise en vente, ou est revenu invendu deux fois, part pour 24 h.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "Les armes et armures avec un suffixe, comme « de l'ours », toujours.",
  ["Came back unsold %d times since its last sale."] = "Revenu invendu %d fois depuis sa dernière vente.",
  ["Came back unsold once since its last sale."] = "Revenu invendu une fois depuis sa dernière vente.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "Puissance d'attaque",
  ["Attack power, crit and dodge"] = "Puissance d'attaque, critique et esquive",
  ["Health while you level"] = "De la vie pendant la montée en niveau",
  ["Mana and spell crit"] = "Mana et critique des sorts",
  ["Health and mana back between fights"] = "Vie et mana récupérés entre les combats",
  ["Less damage from hits"] = "Moins de dégâts subis par coup",
  ["From Equip lines"] = "Des lignes « Equipé : »",
  ["Spell damage and healing"] = "Dégâts et soins des sorts",
  ["The weapon's damage per second"] = "Les dégâts par seconde de l'arme",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "Main droite : environ 14 de puissance d'attaque. Main gauche la moitié. Une arme à feu, un arc ou une arme de jet ne compte que pour ses caractéristiques",
  ["Main hand, about 14 attack power"] = "Main droite : environ 14 de puissance d'attaque",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "Arc, arme à feu ou arbalète : environ 14 de puissance d'attaque. Les armes de mêlée comptent à peine",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "Les dégâts par seconde de la baguette. Un bâton ou une dague ne compte que pour ses caractéristiques",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "Les formes de félin et d'ours ne s'en servent pas, ils ne comptent donc pas",
  ["%s · level %d"] = "%s · niveau %d",
  ["Scan %s ago"] = "Scan d'il y a %s",
  ["Scan again to read each version's own stats."] = "Relance un scan pour lire les caractéristiques propres à chaque version.",
  ["Mount at 40"] = "Monture au niveau 40",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] =
    "Choix de GoldCap : fait partie de la meilleure combinaison que ton or peut payer",
  ["How HERO works"] = "Comment fonctionne HERO",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "Ouvre BUY et achète la liste là-bas, à l'hôtel des ventes. « Choisir les stats » règle ce que HERO cherche.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO : améliorations d'équipement pour ton personnage à l'hôtel des ventes",
  ["Open BUY"] = "Ouvrir BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "Rien à l'hôtel des ventes n'est encore à la portée de l'or que tu as.",
  ["What counts for a %s"] = "%s : ce qui compte",
  ["The list changes as you type"] = "La liste change pendant que tu tapes",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "La Force, l'Agilité, la Puissance d'attaque et les DPS viennent de ton personnage et changent à mesure qu'il monte de niveau et s'équipe. Change un nombre et les tiens restent jusqu'à la réinitialisation.",
  ["Sword, mace, fist"] = "Épée, masse, arme de pugilat",
  ["Dagger"] = "Dague",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "D'après l'arme en main droite. Attaque sournoise exige une dague.",
  ["Reset to %s"] = "Réinitialiser (%s)",
  ["Gold for your mount"] = "De l'or pour ta monture",
  ["Riding at level 40"] = "La monte dès le niveau 40",
  ["Gold you carry"] = "Or sur toi",
  ["Your bags"] = "Vos sacs",
  ["Each stack at the better of a vendor and the AH"] = "Chaque pile au meilleur prix entre marchand et HV",
  ["%d items fetch more on the AH"] = "Objets qui valent plus à l'HV : %d",
  ["%s more than a vendor pays"] = "%s de plus que ce que paie un marchand",
  ["The upgrade on your list leaves %s toward it."] = "Avec l'amélioration de ta liste, il reste %s pour la monture.",
  ["The %d upgrades on your list leave %s toward it."] = "Avec les %d améliorations de ta liste, il reste %s pour la monture.",
  ["Riding cost"] = "Coût de la monture",
  ["%s at the trainer. Type your own after a discount."] = "%s chez le maître. Saisis le tien après une remise.",
  ["Share in chat"] = "Partager dans le chat",
  ["Upgrades"] = "Améliorations",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "Choisir les stats",
  ["%d-day median price"] = "Prix médian sur %d jours",
  ["%d min ago"] = "il y a %d min",
  ["%d h ago"] = "il y a %d h",
  ["%d of %d sold · %d left"] = "%d sur %d vendus · %d restants",
  ["%d listed · none sold yet"] = "%d en vente · rien de vendu pour l'instant",
  ["SOLD SO FAR"] = "DÉJÀ VENDU",
  ["nothing yet"] = "rien encore",
  ["one sale"] = "une vente",
  ["%d sales"] = "%d ventes",
  ["SOLD OUT %d"] = "ÉPUISÉS %d",
  ["all %d sold · money in your mailbox"] = "les %d vendus · l'argent est dans ta boîte aux lettres",
  ["all %d sold · money arrives in %d min"] = "les %d vendus · l'argent arrive dans %d min",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "les %d vendus pour %s · payé %s · l'argent est dans ta boîte aux lettres",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "les %d vendus pour %s · payé %s · l'argent arrive dans %d min",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "DEPUIS TON DERNIER PASSAGE · 1 VENTE",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "DEPUIS TON DERNIER PASSAGE · %d VENTES",
  ["%s waiting in your mailbox"] = "%s t'attendent dans ta boîte aux lettres",
  ["%s on its way to your mailbox"] = "%s en route vers ta boîte aux lettres",
  ["Waiting in your mailbox"] = "T'attend dans ta boîte aux lettres",
  ["On its way to your mailbox"] = "En route vers ta boîte aux lettres",
  ["%s profit on %d of %d sales"] = "%s de profit sur %d ventes sur %d",
  ["+%d more"] = "+%d de plus",
  ["STILL ON THE AH %s after the 5%% cut"] = "ENCORE À L'HV %s après la commission de 5 %%",
  ["Sold-out lots leave once you open the mail"] = "Les lots épuisés partent dès que tu ouvres le courrier",
  ["%s listed"] = "%s en vente",
  ["%s too pricey"] = "%s trop cher",
  ["%s · CHECKED %s AGO"] = "%s · VÉRIFIÉ IL Y A %s",
  ["%s · CHECKED LIVE %s AGO"] = "%s · VÉRIFIÉ EN DIRECT IL Y A %s",
  ["AH %s"] = "HV %s",
  ["AH VALUE"] = "VALEUR HV",
  ["BUY LESS"] = "ACHETEZ MOINS",
  ["CLICK"] = "CLIC",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "IL FAUT %s SUR CE PERSONNAGE",
  ["NEEDS GOLD"] = "OR MANQUANT",
  ["NOT CHECKED YET"] = "PAS ENCORE VÉRIFIÉ",
  ["Over your limit by"] = "Au-dessus de votre limite de",
  ["RARE FIND"] = "TROUVAILLE RARE",
  ["RETURN"] = "RENDEMENT",
  ["RMB"] = "CLIC DR.",
  ["SAFE"] = "SÛR",
  ["SAFE · LIVE %s AGO"] = "SÛR · EN DIRECT IL Y A %s",
  ["SELLS PER DAY"] = "VENTES PAR JOUR",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "Le moins cher coûte %s. Ce n'est une affaire qu'en dessous de %s, %d%% de la valeur HV de %s.",
  ["The cheapest costs %s. It's a deal only under %s."] =
    "Le moins cher coûte %s. Ce n'est une affaire qu'en dessous de %s.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "Le moins cher coûte %s. Ce n'est une affaire qu'en dessous de %s ; un marchand paie %s.",
  ["VENDOR PAYS"] = "LE MARCHAND PAIE",
  ["WATCHING"] = "SURVEILLÉ",
  ["WON'T BUY"] = "À NE PAS ACHETER",
  ["YOU PAY"] = "VOUS PAYEZ",
  ["YOUR CALL"] = "À VOUS DE VOIR",
  ["You make"] = "Vous gagnez",
  ["You make about"] = "Vous gagnez environ",
  ["cheapest %s"] = "le moins cher %s",
  ["limit %s"] = "limite %s",
  ["open details"] = "ouvrir les détails",
  ["resale speed unknown"] = "vitesse de revente inconnue",
  ["stop watching"] = "ne plus surveiller",
  ["try it on"] = "l'essayer",
  ["unknown"] = "inconnu",
  ["vendor %s"] = "marchand %s",
  ["watch it"] = "le surveiller",
  ["your limit %s"] = "votre limite %s",
  ["your limit %s · nothing under it"] = "votre limite %s · rien en dessous",
  ["ALL"] = "TOUT",
  ["ALL %s"] = "TOUT %s",
  ["CHEAPEST LISTINGS"] = "ANNONCES LES MOINS CHÈRES",
  ["COMMODITY"] = "MARCHANDISE",
  ["COMMODITY · %s LISTED"] = "MARCHANDISE · %s EN VENTE",
  ["HIDE ITEM"] = "MASQUER",
  ["HIDE THIS ITEM"] = "MASQUER CET OBJET",
  ["ITEM · %s LISTED"] = "OBJET · %s EN VENTE",
  ["SHOW THIS ITEM AGAIN"] = "RÉAFFICHER",
  ["STOP WATCHING"] = "NE PLUS SURVEILLER",
  ["WATCH FOR UNDER %s"] = "SURVEILLER SOUS %s",
  ["WATCH THIS ITEM"] = "SURVEILLER CET OBJET",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "Tout cocher",
  ["Untick all"] = "Tout décocher",
  ["Tick the flips to buy"] = "Cochez ce que vous voulez acheter",
  ["ADD %d TO BUY"] =
    "AJOUTER %d À BUY",
  ["herbs, ore, potions"] = "herbes, minerai, potions",
  ["gear, pets, recipes"] = "équipement, mascottes, recettes",
  ["buy there, sell here"] = "acheter là-bas, vendre ici",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "HÔTEL DES VENTES DES FLOTS NOIRS · BAIE-DU-BUTIN, GADGETZAN, LONG-GUET",
  ["Blackwater flips"] =
    "Reventes des Flots noirs",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "Flots noirs : ce que l'hôtel des ventes neutre de Baie-du-Butin, Gadgetzan et Long-guet vend moins cher que celui de votre faction. Achetez là-bas, revendez chez vous.",
  ["BLACKWATER"] =
    "FLOTS NOIRS",
  ["SELLS FOR"] =
    "SE VEND À",
  ["now from %s"] =
    "en vente dès %s",
  ["none listed now"] =
    "aucun en vente",
  ["home buys about %s a day"] =
    "environ %s vendus par jour chez vous",
  ["%d ticked"] =
    "Cochés : %d",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "après la taxe de 5%%, au prix où chaque objet se vend vraiment chez vous",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "Prix des Flots noirs relevés à %s. /reload charge les plus récents.",
  ["Your scan of Blackwater, %s ago."] =
    "Votre scan des Flots noirs, il y a %s.",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "Le scan des Flots noirs a été interrompu et n'est pas enregistré. Il lui faut environ 20 secondes avec la fenêtre de GoldCap ouverte.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "Votre scan des Flots noirs, il y a %s. Nouveaux : %d, épuisés : %d depuis %s.",
  ["Home prices up to %s old"] =
    "Prix de chez vous vieux de %s au plus",
  ["for %d, after the 5%% cut"] =
    "pour %d, après la taxe de 5%%",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "Seulement %d : environ %s se vendent par jour chez vous, et d'autres en vendent aussi.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "Seulement %d : GoldCap se limite à %d emplacements de sac par objet.",
  ["AT BLACKWATER"] =
    "AUX FLOTS NOIRS",
  ["Pay at most"] =
    "Payez au maximum",
  ["You spend"] =
    "Vous dépensez",
  ["AT HOME"] =
    "CHEZ VOUS",
  ["Cheapest now"] =
    "Le moins cher",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "Ce tableau a besoin des prix auxquels les objets se vendent chez vous. goldcap.gg les envoie avec le GoldCap Companion.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "Pas encore de prix des Flots noirs. Le Companion les apporte de goldcap.gg : tapez /reload après sa prochaine synchro.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "Rien aux Flots noirs ne vaut d'être rapporté chez vous pour l'instant.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "Ici, c'est l'hôtel des ventes des Flots noirs, le neutre. GoldCap le lit pour le tableau FLOTS NOIRS et le garde à part des prix de votre faction.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "Ces prix sont vieux de %s. Le Companion en apporte de nouveaux depuis goldcap.gg.",
  ["to buy it all: %s"] =
    "tout acheter : %s",
  ["They go to BUY as the list %s"] =
    "Ils vont dans BUY sous la liste %s",
  ["YOU MAKE"] =
    "VOUS GAGNEZ",
  ["YOU SPEND"] =
    "VOUS DÉPENSEZ",
  ["Sells from %d%% of listings"] =
    "Se vend dans %d%% des annonces",
  ["%d%% of listings sell"] =
    "%d%% des annonces vendues",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS écarte les objets sous cette qualité quand ils sont seulement bon marché. Sous le prix du marchand, votre prix, un groupe suivi ou un objet épinglé restent affichés.",
  ["Poor"] = "Médiocre",
  ["Common"] = "Classique",
  ["Uncommon"] = "Inhabituel",
  ["Rare"] = "Rare",
  ["Epic"] = "Épique",
  ["You already hold %d"] = "Vous en avez déjà %d",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "%s affaires",
  ["%s items"] = "%s objets",
  ["Your prices: %s"] = "Tes prix : %s",
  ["batch %s of %s"] = "lot %s sur %s",
  ["next round in %s s"] = "tour suivant dans %s s",
  ["Without a proven price too"] =
    "Sans prix avéré aussi",
  ["Estimated from other markets"] =
    "Estimé d'après d'autres marchés",
  ["No estimate"] =
    "Pas d'estimation",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "Environ %s sur %d ventes : %d ici, %d %s, %d sur d'autres serveurs",
  ["About %s from %d sales: %d here, %d %s"] =
    "Environ %s sur %d ventes : %d ici, %d %s",
  ["About %s from %d sales on other servers"] =
    "Environ %s sur %d ventes sur d'autres serveurs",
  ["About %s from %s's sales"] =
    "Environ %s d'après les ventes côté %s",
  ["about +%s"] =
    "environ +%s",
  ["%d here at %s"] =
    "%d ici à %s",
  ["%d listed here, none sold this week"] =
    "%d en vente ici, aucun vendu cette semaine",
  ["Not seen on your auction house"] =
    "Jamais vu à ton hôtel des ventes",
  ["At today's cheapest lot %s: %s"] =
    "Au lot le moins cher du jour, %s : %s",
  ["Sold %d times: %s"] =
    "Vendu %d fois : %s",
  ["Sells for %s in %s"] =
    "Se vend %s en %s",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "S'il ne se vend pas : désenchanter environ %s, marchand %s",
  ["If it does not sell: vendor %s"] =
    "S'il ne se vend pas : marchand %s",
  ["Alliance"] =
    "Alliance",
  ["Horde"] =
    "Horde",
  ["Your version (%d) sold %d times this week, about %s"] =
    "Votre version (%d) s'est vendue %d fois cette semaine, environ %s",
  ["Your version sold %d times this week, about %s"] =
    "Votre version s'est vendue %d fois cette semaine, environ %s",
  ["Your version (%d) did not sell this week"] =
    "Votre version (%d) ne s'est pas vendue cette semaine",
  ["Your version did not sell this week"] =
    "Votre version ne s'est pas vendue cette semaine",
  ["The game did not say which version you make"] =
    "Le jeu n'a pas dit quelle version vous fabriquez",
  ["No sales this week"] =
    "Aucune vente cette semaine",
  ["Sale prices by version come with the Companion"] =
    "Les prix de vente par version arrivent avec le Companion",
  ["Quality %d (%d) sells for %s"] =
    "Qualité %d (%d) se vend %s",
  ["Quality %d sells for %s"] =
    "Qualité %d se vend %s",
  ["Sold %d times this week, item level %d"] =
    "Vendu %d fois cette semaine, niveau d'objet %d",
  ["Sold %d times this week"] =
    "Vendu %d fois cette semaine",
  ["Sold for"] =
    "Vendu pour",
  ["%d sales this week, item level %d"] =
    "%d ventes cette semaine, niveau d'objet %d",
  ["Sold %d times this week, about %s"] =
    "Vendu %d fois cette semaine, environ %s",
  ["This version (%d) did not sell this week"] =
    "Cette version (%d) ne s'est pas vendue cette semaine",
  ["Listed across the region, every version"] =
    "En vente dans la région, toutes versions",
  ["Version %s"] =
    "Version %s",
  ["Auction house deals, selling and your gold in one window."] =
    "Les bonnes affaires de l'hôtel des ventes, la vente et ton or dans une seule fenêtre.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "Ses réglages sont dans sa propre fenêtre, et les boutons ci-dessous l'ouvrent. /gc sniper l'ouvre et la ferme aussi.",
  ["Open GoldCap"] =
    "Ouvrir GoldCap",
  ["Not bound"] =
    "Non attribué",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "Modifie-les dans les Raccourcis du jeu, dans la section GoldCap.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "sous son prix habituel, SELL le met en vente à %s. Clique sur Acheter pour acheter",
  ["buy at %s or less, usual price %s"] = "acheter à %s ou moins, prix habituel %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "Achetez à %s ou moins : la stratégie « Équipement bleu et violet » de goldcap.gg achète cette pièce sous son prix habituel de %s, une à la fois, et SELL la met en vente pour 24 heures. Cet achat rapporte environ %s après la commission de 5%% et la caution.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "mis en vente à %s sur SELL pour 24 heures, moins 5%% et caution",
  ["held %d of %d days"] = "gardé %d jours sur %d",
  ["held %d days: sell it at market"] = "gardé %d jours : vends-le au prix du marché",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "NOUVEAU",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "Clic : les lignes les plus récentes d'abord, selon le moment où chacune est arrivée sur le tableau. Un autre clic : l'ordre habituel.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "NOUVEAU marque une ligne arrivée sur le tableau après ses premières lignes de cette visite à l'hôtel des ventes, jusqu'à ce qu'elle soit restée une minute sur votre écran.",
  ["Nothing on the auction house fits %d%% of your gold yet."] =
    "Rien à l'hôtel des ventes n'est encore à la portée de %d%% de ton or.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Forever Leveling BiS fixe les pondérations pour ta spécialisation, %s, et ton niveau. Change la spécialisation ou ses pondérations là-bas : /bis",
  ["%s Forever Leveling BiS score"] = "%s de score dans Forever Leveling BiS",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "Forever Leveling BiS n'a donné aucun score pour ton équipement cette fois, ce sont donc les pondérations de GoldCap jusqu'à ce qu'il le fasse.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "Acheter quand même",
  ["%d past your limit, the dearest at %s."] = "%d au-delà de votre limite, la plus chère à %s.",
  ["Past your limit. Click %s to buy."] = "Au-delà de votre limite. Cliquez sur %s pour acheter.",
  ["Set the amount to every unit up to %s: %s."] =
    "Régler la quantité sur toutes les unités jusqu'à %s : %s.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "Après cet achat, l'annonce suivante est à %s. Mises en vente un cuivre en dessous, les %d rapportent %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "VENTES",
  ["under 1 a day"] = "moins de 1/jour",
  ["~%s a day"] = "~%s par jour",
  ["%d%% of lots sell"] = "%d%% se vendent",
  ["%s up"] = "%s en vente",
  ["THE PRICE"] = "LE PRIX",
  ["HOW IT SELLS"] = "COMMENT IL SE VEND",
  ["LAST 7 DAYS"] = "7 DERNIERS JOURS",
  ["your price: above every day"] = "ton prix : au-dessus de tous les jours",
  ["your price: below every day"] = "ton prix : en dessous de tous les jours",
  ["your price: at or below every day"] = "ton prix : jamais au-dessus",
  ["your price: above %d of %d days"] = "ton prix : au-dessus de %d jours sur %d",
  ["Green: that day it sold for your price or more."] = "Vert : ce jour-là, il s'est vendu à ton prix ou plus.",
  ["off the scale"] = "hors échelle",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "Bien au-dessus de tous les autres jours : sans doute des lots expirés, pas des ventes. Hors de la ligne.",
  ["steady"] = "stable",
  ["up %d%%"] = "en hausse de %d%%",
  ["down %d%%"] = "en baisse de %d%%",
  ["sold for %s"] = "vendu pour %s",
  ["no sales"] = "aucune vente",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "Vert : le prix de ce jour couvre ce lot et les 5% de l'hôtel des ventes.",
  ["This version sells for"] = "Cette version se vend",
  ["Sells for"] = "Se vend",
  ["each"] = "l'unité",
  ["half of its %s sales this week went higher"] = "la moitié de ses %s ventes de la semaine s'est faite plus cher",
  ["its one sale this week"] = "sa seule vente de la semaine",
  ["%s (any)"] = "%s (toutes)",
  ["every version, middle of the week"] = "toutes versions, milieu de la semaine",
  ["A vendor pays"] = "Un marchand paie",
  ["if it does not sell"] = "s'il ne se vend pas",
  ["Sold this week"] = "Vendus cette semaine",
  ["Sold in %d days"] = "Vendus en %d jours",
  ["Listings that sell"] = "Annonces qui se vendent",
  ["Listed now"] = "En vente maintenant",
  ["this is the only one"] = "seulement celui-ci",
  ["this one is the cheapest"] = "celui-ci est le moins cher",
  ["%s listed across all versions"] = "%s toutes versions confondues",
  ["requires %d"] = "niveau %d requis",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "L'or par heure compte les pièces et les objets au prix du marchand.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "L'or par heure compte les pièces et les objets à l'HV après sa commission.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "L'or par heure compte les pièces et chaque objet au meilleur prix entre marchand et HV.",
  ["Farming now: %s, %s an hour."] =
    "Farm en cours : %s, %s par heure.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "Farm en cours : %s. L'or par heure s'affiche après 5 minutes de farm.",
  ["Last farm: %s, %s an hour."] =
    "Dernier farm : %s, %s par heure.",
  ["Last farm: %s, too short for gold an hour."] =
    "Dernier farm : %s, trop court pour l'or par heure.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "Pièces %s. Objets : %s chez le marchand, %s à l'HV après sa commission.",
  ["%d items have no AH price yet: scan the auction house."] =
    "%d objets n'ont pas encore de prix à l'HV : scanne l'hôtel des ventes.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "Meilleur butin : %s.",
  ["Where: %s."] =
    "Où : %s.",
  ["Type /gc farm reset to start a new session."] =
    "Tape /gc farm reset pour commencer une nouvelle session.",
  ["The next loot starts a new farm session."] =
    "Le prochain butin commence une nouvelle session de farm.",
  ["No farm session yet: your next loot starts one."] =
    "Pas encore de session de farm : ton prochain butin en commence une.",
  ["LOOT"] =
    "BUTIN",
  ["On the AH after its cut"] =
    "À l'HV après sa commission",
  ["FARMING NOW"] =
    "FARM EN COURS",
  ["LAST FARM"] =
    "DERNIER FARM",
  ["%s an hour"] =
    "%s par heure",
  ["%s in %s"] =
    "%s en %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "%s pour l'instant : l'or par heure après 5 minutes",
  ["Time farmed"] =
    "Temps de farm",
  ["Coin"] =
    "Pièces",
  ["Items at a vendor"] =
    "Objets chez le marchand",
  ["Items on the AH after its cut"] =
    "Objets à l'HV après sa commission",
  ["Gold an hour"] =
    "Or par heure",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "Le minimum qu'une unité doit rapporter, chez le marchand ou à l'HV après sa commission, pour une carte. Tape-le comme 50s ou 1g.",
  ["AH"] =
    "HV",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "Chaque objet au meilleur prix entre marchand et HV après sa commission, au prix du marchand, ou à l'HV après sa commission. Les pièces comptent toujours.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "ton farm : l'onglet FARM, mini pour la fenêtre au-dessus du jeu, reset pour recommencer",
  ["Farm window"] =
    "Fenêtre de farm",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "Une petite fenêtre au-dessus du jeu avec l'or par heure pendant que tu farmes. Fais-la glisser où tu veux ; + dessus en montre plus. /gc farm mini l'affiche ou la masque aussi.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "Fenêtre de farm masquée. /gc farm mini ou le bouton de la minicarte la fait revenir.",
  ["%s earned"] =
    "%s gagné",
  ["Paused"] =
    "En pause",
  ["Bags"] =
    "Sacs",
  ["%d free"] =
    "%d libres",
  ["Bags full"] =
    "Sacs pleins",
  ["Open FARM"] =
    "Ouvrir FARM",
  ["Show more"] =
    "Afficher plus",
  ["Show less"] =
    "Afficher moins",
  ["Hide"] =
    "Masquer",
  ["About your usual %s"] =
    "Comme d'habitude (%s)",
  ["%d%% over your usual %s"] =
    "%d%% de plus que d'habitude (%s)",
  ["%d%% under your usual %s"] =
    "%d%% de moins que d'habitude (%s)",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "Reprendre depuis TSM",
  ["TSM profile: %s"] =
    "Profil TSM : %s",
  ["Change profile"] =
    "Autre profil",
  ["Groups"] =
    "Groupes",
  ["Items"] =
    "Objets",
  ["Operations"] =
    "Opérations",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "Chaque groupe devient une liste BUY. Chaque objet arrive avec sa quantité de réapprovisionnement d'Achats et son prix maximum d'Achats ou de Sniper, le plus que GoldCap paiera pour un exemplaire.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "Listes de votre dernière reprise : %d. Elles sont mises à jour, pas recréées.",
  ["Can't be moved: %d"] =
    "Impossible à reprendre : %d",
  ["Battle pets: %d"] =
    "Mascottes de combat : %d",
  ["Items GoldCap cannot read: %d"] =
    "Objets que GoldCap ne sait pas lire : %d",
  ["Crafting operations: %d"] =
    "Opérations d'Artisanat : %d",
  ["Mailing operations: %d"] =
    "Opérations d'Envoi : %d",
  ["Vendoring operations: %d"] =
    "Opérations de Vente : %d",
  ["Warehousing operations: %d"] =
    "Opérations d'Entreposage : %d",
  ["Other TSM operations: %d"] =
    "Autres opérations TSM : %d",
  ["Auctioning operations after the first in a group: %d"] =
    "Opérations de Mise aux Enchères après la première d'un groupe : %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "Prix minimums de Mise aux Enchères écrits en formule : %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap garde aussi une copie de vos groupes et de leurs réglages de Mise aux Enchères pour goldcap.gg. Elle est enregistrée à votre prochain /reload.",
  ["Make BUY lists"] =
    "Créer les listes BUY",
  ["Asking TSM for prices: %d of %d"] =
    "Prix demandés à TSM : %d sur %d",
  ["BUY lists made: %d"] =
    "Listes BUY créées : %d",
  ["BUY lists updated: %d"] =
    "Listes BUY mises à jour : %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "Objets sans prix TSM : %d. BUY leur applique son propre plafond de prix.",
  ["TSM is not loaded."] =
    "TSM n'est pas chargé.",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM n'a pas fini de se charger. Réessayez dans un instant.",
  ["This TSM profile has no groups with items."] =
    "Ce profil TSM n'a aucun groupe avec des objets.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "Soins de tes sorts",
  ["Ranged attack power from Equip lines"] = "Puissance d'attaque à distance des lignes « Equipé : »",
  ["Attack power in cat and bear forms"] = "Puissance d'attaque en forme de félin et d'ours",
  ["Chance to crit with melee and ranged attacks"] = "Chances de critique en mêlée et à distance",
  ["Chance to hit with melee and ranged attacks"] = "Chances de toucher en mêlée et à distance",
  ["Chance to crit with spells"] = "Chances de critique des sorts",
  ["Chance to hit with spells"] = "Chances de toucher des sorts",
  ["Mana every 5 seconds, even while casting"] = "Du mana toutes les 5 secondes, même en incantation",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] =
    "Moins de coups et de critiques subis, plus d'esquives, de parades et de blocages",
  ["Chance to dodge an attack"] = "Chances d'esquiver une attaque",
  ["Chance to parry an attack"] = "Chances de parer une attaque",
  ["Chance to block with a shield"] = "Chances de bloquer avec un bouclier",
  ["Damage a shield block stops"] = "Dégâts qu'arrête un blocage au bouclier",
  ["Damage of spells of this school only"] = "Seulement les dégâts des sorts de cette école",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "corps à corps",
  ["ranged"] = "distance",
  ["caster"] = "lanceur de sorts",
  ["healer"] = "soigneur",
  ["tank"] = "tank",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Ces valeurs viennent de ton personnage et de sa spécialisation, %s, en tant que %s. Elles changent quand il monte de niveau, s'équipe ou dépense des points de talent. Change un nombre et le tien reste jusqu'à la réinitialisation.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Ces valeurs viennent de ton personnage, en tant que %s. Elles changent quand il monte de niveau, s'équipe ou dépense des points de talent. Change un nombre et le tien reste jusqu'à la réinitialisation.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] =
    "L'équipement est évalué pour %s, en tant que %s, selon ton choix.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "L'équipement est évalué pour %s, en tant que %s : aucun point de talent dépensé pour l'instant.",
  ["Weighing gear for %s, as %s, from your talents."] =
    "L'équipement est évalué pour %s, en tant que %s, d'après tes talents.",
  ["Unknown spec %s. Use one of: %s"] = "Spécialisation inconnue : %s. Utilise l'une de celles-ci : %s",
  ["Unknown role %s. Use one of: %s"] = "Rôle inconnu : %s. Utilise l'un de ceux-ci : %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "Aucune pondération enregistrée. Enregistre celles-ci avec /gc weights save <nom>",
  ["Saved weights: %s"] = "Pondérations enregistrées : %s",
  ["Saved these weights as %s."] = "Pondérations enregistrées sous %s.",
  ["No saved weights named %s."] = "Aucune pondération enregistrée nommée %s.",
  ["Using your weights %s."] = "Tes pondérations %s sont utilisées.",
  ["%d of %d slots"] = "%d sur %d emplacements",
  ["%d upgrades for %s"] = "%d améliorations pour %s",
  ["%s left of the budget"] = "%s restants du budget",
  ["%s over the budget"] = "%s au-dessus du budget",
  ["%s points"] = "%s points",
  ["Add %d to BUY list"] = "Ajouter %d à la liste BUY",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "Ajouter à la liste BUY met sur la liste le meilleur mélange que ton budget peut payer. Le pourcentage en haut fixe la part de ton or qu'il peut dépenser.",
  ["Already yours: equip it, it costs nothing."] = "Déjà à toi : équipe-le, il ne coûte rien.",
  ["Best set for your gold"] = "Meilleur ensemble pour ton or",
  ["Your set"] = "Ton ensemble",
  ["Better ones need level %d: %d levels to go."] = "Les meilleures exigent le niveau %d : encore %d niveaux.",
  ["Better ones need level %d: one level to go."] = "Les meilleures exigent le niveau %d : encore un niveau.",
  ["Costs more than your budget."] = "Coûte plus que ton budget.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "Chaque emplacement se remplit dès que son groupe est pesé, quelques millisecondes par image. Continue à jouer : rien ne se fige, et fermer HERO l'arrête.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "Toutes les améliorations ici coûtent plus que ton budget : la moins chère coûte %s.",
  ["Fits your budget, but the set spends it on stronger buys."] = "Dans ton budget, mais l'ensemble le dépense pour des achats plus forts.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap ne pèse pas les effets des bijoux, chemises et tabards.",
  ["In the best set for your gold."] = "Dans le meilleur ensemble pour ton or.",
  ["In your bags:"] = "Dans tes sacs :",
  ["On your BUY list"] = "Sur ta liste BUY",
  ["On your BUY list, not a pick now"] = "Sur ta liste BUY, plus un choix maintenant",
  ["One upgrade for %s"] = "Une amélioration pour %s",
  ["Over budget"] = "Hors budget",
  ["Points"] = "Points",
  ["Score"] = "Score",
  ["Slot"] = "Emplacement",
  ["Still weighing this slot."] = "Cet emplacement est encore en cours de pesée.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "La bande montre ce que tu portes à chaque emplacement. Un chiffre sous un emplacement : l'hôtel des ventes a mieux pour lui. Survole un emplacement pour voir pourquoi il n'a rien.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "Coche une ligne pour la mettre sur ta liste Améliorations, décoche-la pour l'en retirer. L'étoile est le choix de GoldCap.",
  ["Weighing the auction house"] = "Pesée de l'hôtel des ventes",
  ["You wear a two-hander, so the off hand stays empty."] = "Tu portes une arme à deux mains, la main gauche reste donc vide.",
  ["You wear → best buy"] = "Tu portes → meilleur achat",
  ["Your DPS %s → %s (+%d%%)"] = "Ton DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "Le choix pour la main droite est une arme à deux mains.",
  ["lvl %d"] = "niv. %d",
  ["up to %s of %s"] = "jusqu'à %s sur %s",
  ["Equip"] = "Équiper",
  ["You cannot change gear in combat."] = "Impossible de changer d'équipement en combat.",
  ["%d points"] = "%d points",
  ["1 point"] = "1 point",
  ["HERO looks for"] = "HERO cherche",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "Tu portes",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "Remplace %s",
  ["Empty slot"] = "Emplacement vide",
  ["Best set"] = "Meilleur ensemble",
  ["Click the row for other choices"] = "Clique sur la ligne pour d'autres choix",
  ["Shift: full tooltips"] = "Maj : infobulles complètes",
  ["%d more"] = "%d de plus",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "Tout ton équipement",
  ["Each stat now and with the set on"] = "Chaque caractéristique maintenant et avec l'ensemble",
  ["What the gear itself gives, without talents and buffs."] = "Ce que donne l'équipement seul, sans les talents ni les améliorations.",
  ["%d more stats"] = "%d caractéristiques de plus",
  ["1 more stat"] = "1 caractéristique de plus",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "Terminé",
  ["Your pick"] = "Ton choix",
  ["Level %d"] = "Niveau %d",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "Une pièce par emplacement va sur ta liste BUY. Clique sur celle cochée pour retirer %s.",
  ["All of them on your BUY list"] = "Toutes sur ta liste BUY",
  ["One of them on your BUY list for %s"] = "Une d'entre elles sur ta liste BUY pour %s",
  ["%d of them on your BUY list for %s"] = "%d d'entre elles sur ta liste BUY pour %s",
  ["Your choice for this slot."] = "Ton choix pour cet emplacement.",
  ["For later: the set buys only what you can wear at your level."] = "Pour plus tard : l'ensemble n'achète que ce que tu peux porter à ton niveau.",
  ["Another choice for this slot."] = "Un autre choix pour cet emplacement.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "À l'instant",
  ["%s ago"] =
    "il y a %s",
  ["shows after %d min"] =
    "affiché après %d min",
  ["in %d min"] =
    "dans %d min",
  ["under %d min"] =
    "moins de %d min",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "Une carte de butin s'affiche pour un objet qui vaut %s ou plus, ou de qualité rare ou mieux.",
  ["Loot cards are off."] =
    "Les cartes de butin sont désactivées.",
  ["farming for %s"] =
    "en farm depuis %s",
  ["NOW"] =
    "MAINTENANT",
  ["New session"] =
    "Nouvelle session",
  ["looted"] =
    "ramassées",
  ["if you sell it all there"] =
    "si tu vends tout là-bas",
  ["Items on the AH"] =
    "Objets à l'HV",
  ["after the AH's %d%% cut"] =
    "après la commission de %d%% de l'HV",
  ["Best loot"] =
    "Meilleur butin",
  ["Where"] =
    "Où",
  ["No items with a price yet."] =
    "Pas encore d'objet avec un prix.",
  ["Sells better on the AH"] =
    "Se vend mieux à l'HV",
  ["Sells better at a vendor"] =
    "Se vend mieux chez le marchand",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "L'or par heure, le meilleur butin et où tu farmes s'affichent ici pendant que tu farmes.",
  ["When"] =
    "Quand",
  ["Time"] =
    "Durée",
  ["Earned"] =
    "Gagné",
  ["Last sessions"] =
    "Dernières sessions",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "Une session se termine après dix minutes sans butin, quand tu te déconnectes ou avec Nouvelle session. Les dix dernières sont gardées.",
  ["No finished sessions yet."] =
    "Pas encore de session terminée.",
  ["Nothing farmed yet"] =
    "Rien farmé pour l'instant",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "Ramasse n'importe quel butin et une session commence d'elle-même. Ici, tu verras l'or par heure, ton meilleur butin, où tu as farmé et tes dix dernières sessions.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "Déjà parti : quelqu'un l'a acheté avant, ou l'hôtel des ventes ne l'a plus",
  ["Weapons"] =
    "Armes",
  ["Cloth"] =
    "Tissu",
  ["Leather"] =
    "Cuir",
  ["Mail"] =
    "Mailles",
  ["Plate and other armor"] =
    "Plaques et autres armures",
  ["Recipes"] =
    "Recettes",
  ["Pets"] =
    "Mascottes",
  ["Other items"] =
    "Autres objets",
  ["All items"] =
    "Tous les objets",
  ["%d kinds"] =
    "%d types",
  ["Show on ITEMS"] =
    "Afficher sur ITEMS",
  ["Show everything"] =
    "Tout afficher",
  ["Min profit per item"] =
    "Profit min. par objet",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "Le profit minimum par objet se choisit aussi ici. Actuel : %s.",
  ["Show deals from %s"] =
    "Afficher les affaires dès %s",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "Règle le profit minimum de ce tableau sur %s. Vous pouvez le changer à tout moment dans les Réglages.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "Choisissez ce qu'affiche le tableau ITEMS. Entre deux scans, le sniper ne lit que les armes et armures cochées, leurs affaires apparaissent donc plus tôt. Les recettes, mascottes et autres objets viennent toujours du scan complet toutes les 15 minutes : les décocher ne fait que les masquer. Les objets épinglés s'affichent toujours.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "Affiche et achète une affaire seulement si elle est au moins aussi loin sous le marché. Ce qui est sous le prix du marchand, ton prix, un groupe suivi et un objet épinglé restent affichés. 0 veut dire n'importe quelle remise.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "Ne dépense jamais plus que cette somme d'or pour un achat. La touche DEALS n'achète jamais au-delà. 0 veut dire sans limite.",
  ["%d sold"] = "vendu %d",
  ["%d unsold"] = "invendu %d",
  ["%d up now"] = "en vente %d",
  ["Listed once: %s."] = "Mis en vente une fois : %s.",
  ["Listed %d times: %s."] = "Mis en vente %d fois : %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "Gros risque : un seul achat peut prendre jusqu'à %d%% de ton or. S'il ne se revend pas, cet or reste bloqué.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "Tes stats : %s",
  ["Your DPS %s → %s (-%d%%)"] = "Ton DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "Ce que veut ma spécialisation",
  ["Stats I pick"] = "Les stats que je choisis",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO dépense ton or pour obtenir le plus possible des stats que tu choisis. Rien d'autre ne compte.",
  ["More stats"] = "Plus de stats",
  ["Fewer stats"] = "Moins de stats",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "Choisis-en au moins une. D'ici là, HERO cherche ce que veut ta spécialisation.",
  ["Your weapon gives way only to one that hits about as hard."] =
    "Ton arme ne cède la place qu'à une arme qui frappe à peu près aussi fort.",
  ["What matters more"] = "Ce qui compte le plus",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "À ×1, tes stats comptent autant l'une que l'autre. À ×2, une stat compte double pour HERO.",
  ["The list changes as you click"] = "La liste change à chaque clic",
  ["Not an upgrade: none of the stats you picked"] = "Pas une amélioration : aucune des stats que tu as choisies",
  ["Your DPS"] = "Ton DPS",
  ["HERO now looks for: %s"] = "HERO cherche maintenant : %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] =
    "Indique les stats voulues, par exemple /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "Prix baissé",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "Revenu %d fois de suite. Cette semaine, les joueurs l'ont payé environ %s, donc VENDRE le met à %s au lieu de %s.",
  ["Type your own price to change it."] = "Tape ton propre prix pour le changer.",
  ["Lower the price of gear that keeps coming back"] =
    "Baisser le prix de l'équipement qui revient sans cesse",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "Quand un équipement avec un suffixe, comme « de l'ours », revient sans cesse invendu et coûte bien plus que ce que les joueurs l'ont payé cette semaine, VENDRE le met moins cher, jamais sous ce qu'il t'a coûté. Nécessite GoldCap Companion.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "PAYÉ",
  ["TIME LEFT"] = "TEMPS",
  ["CHEAPEST"] = "MOINS CHER",
  ["HELD BACK %d"] = "RETENU %d",
  ["POST passes these by. Click one to post it yourself."] = "VENDRE les saute. Clique sur un objet pour le vendre toi-même.",
  ["How often it sells"] = "À quelle fréquence il se vend",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "Parmi les annonces de cet objet terminées récemment, combien se sont vendues, d'après goldcap.gg. Un tiret signifie que trop peu sont terminées pour le dire.",
  ["Time left"] = "Temps restant",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "Le temps avant que le premier de tes lots de cet objet n'expire. Un lot invendu revient par courrier et son dépôt est perdu.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "TU REÇOIS moins ce que tu as payé ce stock. Affiché seulement tant que GoldCap sait ce que tu l'as payé en entier.",
  ["%d min"] = "%d min",
  ["YOU GET"] = "TU REÇOIS",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] =
    "À 0, toutes les affaires s'affichent, même avec une toute petite remise.",
  ["A whole stack earns at least"] = "Une pile entière rapporte au moins",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "Dès qu'ACHETER porte un éclair. Désactivé, il ouvre d'abord une fenêtre pour confirmer.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "À 0, tout écart compte. Les lots très en dessous de leur valeur vont toujours dans la file.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "Chez un marchand : les objets qu'un marchand paie autant que l'hôtel des ventes.",
  ["Auction"] = "Enchères",
  ["BUY buys in one click"] = "ACHETER achète en un clic",
  ["Beside the game's own windows"] = "À côté des fenêtres du jeu",
  ["Best"] = "Meilleur",
  ["Best takes the vendor or the auction house, whichever pays more."] =
    "Meilleur prend le marchand ou l'hôtel des ventes, celui qui paie le plus.",
  ["By the stats that matter for you on the HERO tab."] =
    "Selon les stats qui comptent pour toi dans l'onglet HERO.",
  ["Cancel when undercut by more than"] = "Annuler si l'écart dépasse",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "Les annonces moins chères que ton prix, en heures de ventes normales. Au-delà, l'affaire est refusée.",
  ["Count what you loot at"] = "Compter le butin selon",
  ["Deals"] = "Affaires",
  ["Drag it anywhere on the screen."] = "Fais-la glisser n'importe où sur l'écran.",
  ["Each item takes"] = "Chaque objet prend",
  ["Each material with its price and its chance."] = "Chaque matériau avec son prix et sa probabilité.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "Chaque cran de molette sur la fenêtre d'achat appuie sur son bouton principal : Vérifier, Acheter ou Confirmer.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "Pour les marchandises vendues en piles. GoldCap en achète moins quand elles se vendent lentement.",
  ["For items that have no time of their own."] = "Pour les objets qui n'ont pas leur propre durée.",
  ["For one item. Rare and better items always show."] =
    "Pour un objet. Les objets de qualité rare ou mieux s'affichent toujours.",
  ["From 90 to 130."] = "De 90 à 130.",
  ["From this price"] = "À partir de ce prix",
  ["Gold"] = "Or",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap choisit un prix qui se vend. Égaler prend le moins cher, Sous-coter passe juste en dessous.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "Aide « Où farmer » sur goldcap.gg. Le nom de ton personnage n'est jamais envoyé.",
  ["Herbs, ore, cloth, potions and other goods."] = "Herbes, minerai, tissu, potions et autres marchandises.",
  ["Highest price to pay"] = "Prix maximum à payer",
  ["Hours a wall may take to sell"] = "Heures pour écouler un mur",
  ["How GoldCap looks"] = "Apparence de GoldCap",
  ["How long"] = "Durée",
  ["How many items in your bags fetch more on the auction house."] =
    "Combien d'objets de tes sacs rapportent plus à l'hôtel des ventes.",
  ["In 24 hours. The price to sell at is then lowered."] =
    "En 24 heures. Le prix de vente est alors abaissé.",
  ["In a narrow window it is always two lines."] = "Dans une fenêtre étroite, c'est toujours deux lignes.",
  ["In gold, after the auction house takes its cut."] = "En or, après la commission de l'hôtel des ventes.",
  ["In one buy, take at most"] = "Par achat, au maximum",
  ["In the last 24 hours. A falling price may keep falling."] =
    "Sur les dernières 24 heures. Un prix qui baisse peut continuer à baisser.",
  ["It earns at least"] = "Elle rapporte au moins",
  ["It is cheaper than usual by"] = "Elle est moins chère que d'habitude de",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "Elle apparaît avec le prix et joue ton son d'affaire. Clique dessus pour la fermer.",
  ["It then follows the game's master volume."] = "Il suit alors le volume général du jeu.",
  ["Items you chose to keep"] = "Objets que tu as choisi de garder",
  ["Its profit is at least"] = "Son profit est d'au moins",
  ["Its quality is at least"] = "Sa qualité est au moins",
  ["Leave it empty for no limit."] = "Laisse vide pour ne fixer aucune limite.",
  ["Loot and farm"] = "Butin et farm",
  ["Match"] = "Égaler",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "Jamais sous ce que tu l'as payé. Nécessite GoldCap Companion.",
  ["Nine to choose from. Changes after a reload."] = "Neuf au choix. S'applique après un rechargement.",
  ["Of the gold on you."] = "De l'or que tu as sur toi.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "Du prix habituel. À 130 %, une ligne peut coûter jusqu'à 30 % plus cher, et le reste attend.",
  ["Of what you pay for it."] = "De ce que tu paies.",
  ["On average, at today's prices."] = "En moyenne, aux prix du jour.",
  ["On the BUY tab"] = "Dans l'onglet BUY",
  ["On the DEALS list"] = "Dans la liste DEALS",
  ["One item earns at least"] = "Un objet rapporte au moins",
  ["One line"] = "Une ligne",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "Une ligne affiche deux fois plus d'objets. Deux lignes mettent les détails sous le nom.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "Un cran au-dessus du moins cher, quand l'hôtel des ventes indique que ça se vend aussi vite.",
  ["Open GoldCap too"] = "Ouvrir aussi GoldCap",
  ["Panel at professions"] = "Panneau des métiers",
  ["Part of your gold"] = "Part de ton or",
  ["Pick one to hear it."] = "Choisis-en un pour l'écouter.",
  ["Play a sound"] = "Jouer un son",
  ["Play it even when sound effects are off"] = "Le jouer même sans effets sonores",
  ["Posting"] = "Mise en vente",
  ["Purchases"] = "Achats",
  ["Put it back"] = "Réinitialiser",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "Ajoute un bouton MOLETTE à côté d'ACTUALISER. Allume-le, et chaque cran de molette met en vente l'objet suivant. Il s'éteint à chaque visite.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "Ajoute un bouton MOLETTE à côté de SCAN. Allume-le, et chaque cran de molette achète l'affaire suivante. Il s'éteint à chaque visite.",
  ["Puts it back in the middle, at its first size."] = "La remet au centre, à sa taille d'origine.",
  ["Risk checks"] = "Contrôle des risques",
  ["Saved as you change them"] = "Enregistrés dès que tu les modifies",
  ["Sell to vendor card"] = "Carte « Vendre au marchand »",
  ["Show a card"] = "Afficher une carte",
  ["Show a deal only if"] = "N'afficher une affaire que si",
  ["Show under an item"] = "Afficher sous un objet",
  ["Size and place of the window"] = "Taille et position de la fenêtre",
  ["Skip it if the price fell by more than"] = "L'ignorer si le prix a baissé de plus de",
  ["Small window with your gold an hour"] = "Petite fenêtre avec ton or par heure",
  ["So you can look away while AUTO works."] = "Pour pouvoir regarder ailleurs pendant qu'AUTO travaille.",
  ["Start and sound"] = "Début et son",
  ["Start looking for deals"] = "Commencer à chercher des affaires",
  ["Starting price"] = "Prix de départ",
  ["Stop at your own price"] = "S'arrêter à ton propre prix",
  ["Text size"] = "Taille du texte",
  ["The Sell to vendor card leaves them out."] = "La carte « Vendre au marchand » les écarte.",
  ["The list on SELL"] = "La liste SELL",
  ["The same as the game, or one of your own."] = "Celle du jeu, ou une autre de ton choix.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "Le prix habituel sur 7 jours, et combien s'en vendent par jour. Nécessite GoldCap Companion.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "Pour utiliser une touche à la place, attribue « DEALS : étape suivante » sous GoldCap dans les Raccourcis.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "Pour utiliser une touche à la place, attribue « SELL : publier le suivant » sous GoldCap dans les Raccourcis.",
  ["Tooltips"] = "Infobulles",
  ["Treat a rise as a spike above"] = "Voir une flambée dans une hausse de plus de",
  ["Turns AUTO on for you."] = "Active AUTO pour toi.",
  ["Two lines"] = "Deux lignes",
  ["Undercut"] = "Sous-coter",
  ["Units"] = "Unités",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "Armes, armures, anneaux, recettes et mascottes. Après la commission de l'hôtel des ventes.",
  ["What disenchanting it gives"] = "Ce que donne son désenchantement",
  ["What disenchanting it is worth"] = "Ce que vaut son désenchantement",
  ["What is worth crafting, and your craft queue."] =
    "Ce qui vaut la peine d'être fabriqué, et ta file de fabrication.",
  ["What it sold for this week"] = "À combien il s'est vendu cette semaine",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "Ce qui se vend moins d'une fois par mise en vente ou est revenu deux fois, et l'équipement « de l'ours » et similaire.",
  ["When a deal is found"] = "Quand une affaire est trouvée",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "Quand une annonce atteint un prix que tu as fixé sur goldcap.gg, le scan s'arrête et sa fenêtre d'achat s'ouvre.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "Désactivé, ouvre-le depuis l'onglet GoldCap en bas de l'hôtel des ventes, ou tape /gc sniper.",
  ["When you loot something valuable"] = "Quand tu ramasses un objet de valeur",
  ["When you open the auction house"] = "Quand tu ouvres l'hôtel des ventes",
  ["When you post"] = "Quand tu mets en vente",
  ["Whether it is better than what you wear"] = "S'il est meilleur que ce que tu portes",
  ["Which sound"] = "Quel son",
  ["While you farm"] = "Pendant que tu farmes",
  ["Window"] = "Fenêtre",
  ["With %s on you, one buy costs up to %s."] = "Avec %s sur toi, un achat coûte jusqu'à %s.",
  ["Worse items still show when a vendor pays more than they cost."] =
    "Les objets de moindre qualité s'affichent quand même si un marchand paie plus qu'ils ne coûtent.",
  ["no limit"] = "sans limite",
  ["Set back to %s"] = "Revenir à %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "%d masquées par vos réglages : la remise qu'il faut à une affaire, ou l'or qu'un achat peut prendre.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "Seule la part de votre or qu'un achat peut prendre bloque cet achat. Augmentez la quantité pour acheter au-delà.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "Cet achat prend %s de votre or. Un achat peut en prendre %s.",
  ["This buy costs %s. One buy may take %s."] = "Cet achat coûte %s. Un achat peut coûter %s.",
  ["Costs more than the gold one buy may take."] = "Coûte plus que l'or qu'un achat peut prendre.",
  ["price went up"] = "le prix a monté",
  ["bought or repriced"] = "achetée ou repositionnée",
  ["under your minimum profit"] = "sous votre profit minimum",
  ["you have enough of it"] = "vous en avez assez",
  ["cheaper copies are up"] = "il y en a de moins chers",
  ["reading its market"] = "lecture de son marché",
  ["over your gold for one buy"] = "au-delà de votre or par achat",
  ["You already have as many of these as should sell soon. Sell those first."] =
    "Vous en avez déjà autant qu'il devrait s'en vendre bientôt. Vendez d'abord ceux-là.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "Les affaires refusées par la vérification sont aussi dans la liste, chacune avec la raison. Cliquez pour les masquer à nouveau.",
  ["Click to see the deals the check refused, each with the reason."] =
    "Cliquez pour voir les affaires refusées par la vérification, chacune avec la raison.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "Les affaires refusées restent dans la liste tant que %s est allumé en haut. Cliquez dessus pour les masquer.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "Aucune trace de ce personnage depuis %s : le jeu s'est fermé avant de sauvegarder, ou tu as joué sur un autre ordinateur ou sans GoldCap. Ce que tu as acheté alors n'a pas de coût dans SELL. Le jeu ne sauvegarde qu'à la déconnexion ou avec /reload : tape /reload après une série d'achats.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "GoldCap n'a aucune trace d'une des dernières sessions de ce personnage. Si tu l'as acheté à ce moment-là, il ne sait pas ce que tu as payé. Clique sur l'objet, puis sur %s.",
}
