local _, GC = ...

-- Portuguese (Brazil) -- the only Portuguese locale the retail client reports. Terminology
-- follows apps/web/messages/pt.json where the site has the same concept.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.ptBR = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · precisa %d · tem %d · comprar %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d a %s cada  (%s no total, %s de taxa)%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " O Companion mantém isso atualizado: /goldcap companion.",
  [" · %d keys"] = " · %d chaves",
  [" · below cost"] = " · abaixo do custo",
  [" · identity unresolved"] = " · identidade não resolvida",
  [" · stale %ds"] = " · %ds de idade",
  [". Check again"] = ". Verifique de novo",
  ["%s · commands (/goldcap works too):"] =
    "%s · comandos (/goldcap também funciona):",
  ["open or close the GoldCap window"] =
    "abrir ou fechar a janela do GoldCap",
  ["scan the auction house now"] =
    "escanear a casa de leilões agora",
  ["find gear upgrades on the auction house"] =
    "achar melhorias de equipamento na casa de leilões",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "seus pesos de atributos para melhorias, ex. /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "quanto suas bolsas rendem num vendedor e na casa de leilões",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "ouro para a montaria: defina o custo, ex. /gc mount 100g, ou clear, share",
  ["count what you loot: on, off or clear"] =
    "contar o saque: on, off ou clear",
  ["disenchant your gear one press at a time"] =
    "desencantar seu equipamento, um toque por item",
  ["what to put in and take out of the Warband Bank"] =
    "o que pôr no banco do bando de guerra e o que tirar",
  ["your recent auction house sales"] =
    "suas vendas recentes na casa de leilões",
  ["sales and buys over the last 24 hours"] =
    "vendas e compras das últimas 24 horas",
  ["keep prices fresh with GoldCap Companion"] =
    "preços em dia com o GoldCap Companion",
  ["paste prices copied from goldcap.gg"] =
    "colar preços copiados do goldcap.gg",
  ["which prices GoldCap has and how old they are"] =
    "quais preços o GoldCap tem e de quando são",
  ["what GoldCap does, and how fresh your prices are"] =
    "o que o GoldCap faz e quão novos são seus preços",
  ["show or hide the GoldCap button by the minimap"] =
    "mostrar ou esconder o botão do GoldCap perto do minimapa",
  ["move the window back to the middle of the screen"] =
    "trazer a janela de volta ao meio da tela",
  ["%d (whole lot)"] = "%d (lote inteiro)",
  ["%d ahead of you"] = "%d à sua frente",
  ["%d at %s"] = "%d a %s",
  ["%d caps · %s"] = "%d tetos · %s",
  ["%d days"] = "%d dias",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "%d oportunidades da última varredura. Varrer para atualizar",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "%d descartadas: difíceis de revender ou abaixo do seu lucro mínimo por compra",
  ["%d held back"] = "%d retidas",
  ["%d hidden: the live check refused them"] = "%d ocultos: a verificação ao vivo os recusou",
  ["%d hits"] = "%d achados",
  ["%d lines"] = "%d linhas",
  ["%d lots, %s asked"] = "%d lotes, pedindo %s",
  ["%d of %d"] = "%d de %d",
  ["%d of %d at or under your cap"] = "%d de %d no seu teto ou abaixo",
  ["%d of %d done"] = "%d de %d feitos",
  ["%d prices in one request · books still loading"] =
    "%d preços em uma só consulta · livros ainda carregando",
  ["%d refused by live checks. Press %s above to review them"] =
    "%d recusadas pela verificação ao vivo. Clique em %s acima para vê-las",
  ["%d units"] = "%d unid.",
  ["1 unit"] = "1 unid.",
  ["%d units · %d prices"] = "%d unidades · %d preços",
  ["%d · %d/%d covered"] = "%d · %d/%d cobertos",
  ["%d/%d covered"] = "%d/%d cobertos",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · %s cada · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s por unidade    total %s -> %s",
  ["%s ahead"] = "%s à frente",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s precisa de um número, por exemplo /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s un. em %d preços",
  ["%s · %s under market"] = "%s · %s abaixo do mercado",
  ["%s · at market price"] = "%s · a preço de mercado",
  ["%s: %d unit%s without a cost"] = "%s: %d unidade%s sem custo",
  ["%s+ ahead"] = "%s+ à frente",
  ["%s+, %d prices read"] = "%s+, %d preços lidos",
  ["..."] = "...",
  ["1 lot, %s asked"] = "1 lote, pedindo %s",
  ["24h trend"] = "Tendência 24h",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "Um traço significa que o GoldCap ainda não sabe o custo de cada unidade. Ele nunca vai adivinhar pelo preço de mercado.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "Uma pista, não uma promessa: revenda a 95% do valor de mercado importado, na quantidade que o próprio Checar aprovaria.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "Se várias compras estiverem agrupadas em uma linha, todas são removidas.",
  ["AH answered empty %ds ago"] = "a casa de leilões respondeu vazia há %ds",
  ["AH value"] = "Valor no leilão",
  ["AH, cheapest version"] = "Leilão, versão mais barata",
  ["AUTO"] = "AUTO",
  ["AUTO · SCANNING"] = "AUTO · ESCANEANDO",
  ["AUTO · FULL SCAN"] = "AUTO · VARREDURA COMPLETA",
  ["AVOID"] = "EVITAR",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "Acima dessa alta em 24 horas, o valor de mercado é tratado como um pico e é reduzido.",
  ["Above your price: quoted %s, your price %s"] = "Acima do seu preço: cotado %s, seu preço %s",
  ["Alert target"] = "Alvo do alerta",
  ["Alerts"] = "Alertas",
  ["All"] = "Todos",
  ["Archive this run"] = "Arquivar esta lista",
  ["Archived"] = "Arquivadas",
  ["Asks for a second click to confirm."] = "Pede um segundo clique para confirmar.",
  ["At a vendor"] = "No vendedor",
  ["At your pace you reach it at level %d."] = "No seu ritmo você chega lá no nível %d.",
  ["At your pace you will be %s short at level 40."] = "No seu ritmo vão faltar %s no nível 40.",
  ["At your price"] = "No seu preço",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "A casa de leilões não respondeu. O GoldCap pergunta de novo sozinho.",
  ["Auction House is not open"] = "A casa de leilões não está aberta",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "Auto: mantém a varredura completa rodando sem parar e cede na hora quando você compra, procure você mesmo na casa de leilões, ou confira o correio. Clique para alternar.",
  ["Avoid"] = "Evitar",
  ["BUY %d"] = "COMPRAR %d",
  ["BUY (unverified)"] = "COMPRAR (não verificado)",
  ["Background check"] = "Verificação em segundo plano",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "A Blizzard ainda não publicou o custo de montaria. Digite /gc mount e o custo que você espera.",
  ["Blizzard's price: %s"] = "Preço da Blizzard: %s",
  ["Blizzard's price: %s · %d s left"] = "Preço da Blizzard: %s · faltam %d s",
  ["Bought"] = "Comprados",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "O ponto de equilíbrio é o menor preço que ainda cobre o seu custo depois da comissão. Vender abaixo dá prejuízo.",
  ["Bundled %s data"] = "Dados %s inclusos",
  ["Bundled data"] = "Dados inclusos",
  ["Buy"] = "Comprar",
  ["Buy it whole instead"] = "Comprar inteiro em vez disso",
  ["Buy less"] = "Compre menos",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "Compras: %s · %d linhas · %d a comprar · %d no vendedor · gasto %s · falta ~%s",
  ["Buy: no run selected."] = "Compras: nenhuma lista escolhida.",
  ["CANCEL %d"] = "CANCELAR %d",
  ["CANCEL LOT?"] = "CANCELAR O LOTE?",
  ["CANCELLING…"] = "CANCELANDO…",
  ["CONFIRM"] = "CONFIRMAR",
  ["COST"] = "CUSTO",
  ["Can't price this"] = "Sem preço confiável",
  ["Cancel"] = "Cancelar",
  ["Cancel lot"] = "Cancelar",
  ["Cancel lot?"] = "Cancelar?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "Cancelar este lote e perder o depósito. Clique de novo para confirmar",
  ["Cancel timed out"] = "O cancelamento expirou",
  ["Cancelling lot…"] = "Cancelando o lote…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "Cancela este leilão ativo. Ele NÃO é reanunciado. O depósito é perdido e os itens voltam pelo correio; anuncie de novo a partir desta linha quando chegarem.",
  ["Cannot post this position"] = "Não dá para anunciar esta posição",
  ["Cannot remove this entry"] = "Não dá para apagar este registro",
  ["Cannot repost this lot"] = "Não dá para reanunciar este lote",
  ["Cap for %s"] = "Teto para %s",
  ["Cap: %d%%"] = "Teto: %d%%",
  ["Capped by how fast this actually sells, not by your wallet."] =
    "Limitado pela velocidade real de venda, não pela sua bolsa.",
  ["Change the cap…"] = "Mudar o teto…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "Ainda há anúncios mais baratos, mas no ritmo deste item eles somem em horas.",
  ["Check"] = "Checar",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "O Checar recalcula pelo livro de ofertas ao vivo antes de qualquer ouro sair, e ainda pode dar menos (ou recusar) se o mercado mudou desde a sua última importação.",
  ["Checked against the live order book a moment ago."] =
    "Verificado agora mesmo contra o livro de ofertas ao vivo.",
  ["Checked: %d of the top %d on screen"] = "Verificadas: %d das %d primeiras na tela",
  ["Checking prices…"] = "Verificando preços…",
  ["Checking prices: waiting for the Auction House…"] = "Verificando preços: esperando a casa de leilões…",
  ["Checking this item's price…"] = "Verificando o preço deste item…",
  ["Checking..."] = "Verificando...",
  ["Clear to buy"] = "Liberado para comprar",
  ["Click Confirm to post"] = "Clique em Confirmar para anunciar",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "Clicar de novo cancela o leilão ativo. Ele não é reanunciado: o depósito é perdido e os itens voltam pelo correio em vez de direto para as bolsas.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "Clicar de novo apaga de vez este custo digitado à mão.",
  ["Close"] = "Fechar",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "O Companion mantém os preços atualizados: /goldcap companion",
  ["Companion sync rejected:"] = "Sincronização do Companion recusada:",
  ["Confirm"] = "Confirmar",
  ["Confirm the cancel"] = "Confirmar o cancelamento",
  ["Confirm the removal"] = "Confirmar a remoção",
  ["Copy vendor list"] = "Copiar lista do vendedor",
  ["Cost per unit"] = "Custo por unidade",
  ["Cost unknown for %d of %d"] = "Custo desconhecido em %d de %d",
  ["Costs more than your per-buy wallet limit allows."] =
    "Custa mais do que o seu limite por compra permite.",
  ["Could not read that amount. Type it like 12g 50s."] = "Não foi possível ler esse valor. Digite assim: 12g 50s.",
  ["Don't skip"] = "Não pular",
  ["Everything here is bought"] = "Tudo aqui está comprado",
  ["From goldcap.gg: manage it there"] = "Do goldcap.gg: gerencie lá",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "O GoldCap agora conta o que cai do que você saqueia, para as taxas de saque no goldcap.gg. Ele guarda os nomes de criaturas, objetos e lugares, nunca os de jogadores. O Companion vai compartilhar quando essa parte for lançada. Digite /gc loot off para parar.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "Com o Companion pareado, suas sessões de farm vão para o goldcap.gg. Onde farmar > Meus farms mostra cada uma com o ouro por hora de cada lugar, e elas contam no ouro por hora de cada lugar para todos. São enviados: tempo, zonas e masmorras, os pontos do mapa onde você saqueou, saque, nível, classe, perícia em mineração e herborismo e tamanho do grupo, nunca o nome do seu personagem. As sessões já guardadas também vão.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "Com o Companion pareado, seus farms aparecem no goldcap.gg, em Onde farmar > Meus farms, com o ouro por hora de cada lugar. Eles também contam no ouro por hora de cada lugar para todos, nunca com o nome do seu personagem.",
  ["Turn it off in %s."] =
    "Desative em %s.",
  ["Share farm sessions"] =
    "Compartilhar sessões de farm",
  ["Sharing off"] =
    "Sem compartilhar",
  ["Farm sessions are no longer shared."] =
    "As sessões de farm não são mais compartilhadas.",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "Itens nas suas bolsas que valem mais na casa de leilões do que no vendedor: %d (%s a mais).",
  ["Items still loading: %d. Open this again in a moment."] =
    "Itens ainda carregando: %d. Abra de novo em um instante.",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "A contagem de saque está desligada. Digite /gc loot clear para remover o que foi registrado.",
  ["Loot counting is on."] = "A contagem de saque está ligada.",
  ["Loot record cleared."] = "Registro de saque removido.",
  ["Market"] = "Mercado",
  ["Mount cost cleared."] = "Custo da montaria apagado.",
  ["Mount cost set to %s."] = "Custo da montaria definido em %s.",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "Ainda não há escaneamento com equipamento. Abra a casa de leilões e deixe o GoldCap escaneá-la.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "Ainda não há pesos de atributos para sua classe. Defina assim: /gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] =
    "Nada na casa de leilões supera o que você usa no seu nível.",
  ["Nothing on this list matches."] = "Nada nesta lista corresponde.",
  ["Over cap"] = "Acima do teto",
  ["PRICE EACH"] = "PREÇO UNITÁRIO",
  ["Play a little longer for an estimate of your pace."] = "Jogue mais um pouco para estimar o seu ritmo.",
  ["RAISE CAP TO %s"] = "TETO PARA %s",
  ["SET CAP TO %s"] = "TETO: %s",
  ["ROAD TO 40"] = "RUMO AO NÍVEL 40",
  ["Raise cap to %s"] = "Subir o teto para %s",
  ["Restore %s"] = "Restaurar %s",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] =
    "Rumo ao nível 40 com o GoldCap: %s de %s para minha montaria (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "Rumo ao nível 40: %s de %s (ouro %s, bolsas %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "Rumo ao nível 40: você tem %s (ouro %s, bolsas %s).",
  ["Runs"] = "Listas",
  ["Set cap"] = "Definir teto",
  ["Skip"] = "Pular",
  ["Skip for now"] = "Pular por enquanto",
  ["Skipped"] = "Pulados",
  ["Split into reagents (craft %d×)"] = "Dividir em reagentes (fabricar %d×)",
  ["Stat weights: %s"] = "Pesos de atributos: %s",
  ["The rest is skipped for now"] = "O resto está pulado por enquanto",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "Este cliente não informa os atributos dos itens, então o GoldCap não consegue comparar equipamentos.",
  ["This lot holds more units than your Max units per buy."] =
    "Este lote tem mais unidades que o seu \"Máx. de unidades por compra\".",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "Não achei o próximo lote da fila para cancelar. Tente de novo",
  ["DISC"] = "DESC",
  ["DONE"] = "PRONTO",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "Apaga um custo digitado à mão em Definir custo, nunca uma compra que o GoldCap capturou ou casou com o seu correio.",
  ["Discount"] = "Desconto",
  ["Discount vs market value from your GoldCap import"] =
    "Desconto em relação ao valor de mercado da sua importação do GoldCap",
  ["Duration"] = "Duração",
  ["Enlarge the window to see details"] = "Aumente a janela para ver os detalhes",
  ["Enter a whole quantity"] = "Digite uma quantidade inteira",
  ["Enter an exact positive cost"] = "Digite um custo exato e positivo",
  ["Entry price (avg fill)"] = "Preço de entrada (execução méd.)",
  ["Entry total"] = "Total de entrada",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "Todo o resto confere. Com mais ouro neste personagem, seria uma compra.",
  ["FIFO allocations"] = "Alocações FIFO",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "Buscando um preço novo para este item. Clique em Anunciar de novo daqui a pouco",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "Buscando um preço novo para este lote. Clique em Cancelar de novo daqui a pouco",
  ["Finish the pending post first"] = "Termine primeiro o anúncio pendente",
  ["Finish the pending post or repost first"] =
    "Termine primeiro o anúncio ou reanúncio pendente",
  ["Full pass over them: %.1fs"] = "Passagem completa: %.1fs",
  ["Full pass over them: measuring..."] = "Passagem completa: medindo...",
  ["Gold tied up"] = "Ouro parado",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] =
    "O GoldCap não consegue identificar qual pilha da bolsa é esta",
  ["GoldCap data age"] = "Idade dos dados GoldCap",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "O GoldCap reconfere os %d linhas contra a casa de leilões ao vivo, a cada %d s. As linhas recusadas ficam ocultas. Comprar continua sendo sempre um clique seu.",
  ["GoldCap value"] = "Valor GoldCap",
  ["GoldCap: Import realm prices"] = "GoldCap: Importar preços do reino",
  ["GoldCap's"] = "do GoldCap",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "A sugestão do GoldCap para este item e o preço que ele usaria.",
  ["Gone"] = "Sumiu",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "Cinza significa que a cotação envelheceu; Anunciar e Repost a atualizam antes de agir.",
  ["HIDDEN 0"] = "OCULTAS 0",
  ["HOLDING %d"] = "SEGURAR %d",
  ["Held back from cancelling"] = "Retido do cancelamento",
  ["Held back from the queue"] = "Retido da fila",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "Quantas horas de vendas normais uma parede abaixo do seu preço de saída pode aguentar antes de a oferta ser recusada.",
  ["ITEM"] = "ITEM",
  ["If it clears"] = "Se vender",
  ["Import"] = "Importar",
  ["Import failed:"] = "Falha na importação:",
  ["Import from goldcap.gg to arm the sniper"] = "Importe do goldcap.gg para ativar o sniper",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "Instale o GoldCap Companion gratuito para manter os preços atualizados sozinho (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "É o preço que você precisa bater para vender rápido, não o que o item vale. Um vendedor com pressa pode colocá-lo bem abaixo do valor, e o GoldCap não vai segui-lo para baixo: veja WHAT TO DO para o preço em que ele anunciaria de fato.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "Ele não vai inventar um custo a partir do preço de mercado, então o lucro fica desconhecido até você informar um.",
  ["Item"] = "Item",
  ["Item %d"] = "Item %d",
  ["Item level %d, below the %d your price is for"] =
    "Nível de item %d, abaixo do %d para o qual vale seu preço",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Items: equipamento, mascotes e receitas precificados contra a referência da região da sua importação. A velocidade de venda nunca é medida, então nunca ficam SEGURO. A compra é sua decisão, e o GoldCap só os verifica enquanto este painel está aberto.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "Flips: equipamento, mascotes e receitas precificados contra a referência da região da sua importação. A velocidade de venda nunca é medida, então nunca ficam SEGURO. A compra é sua decisão, e o GoldCap só os verifica enquanto este painel está aberto.",
  ["LISTED"] = "ANUNCIADO",
  ["Language"] = "Idioma",
  ["Language changed. Type /reload to apply it everywhere."] =
    "Idioma alterado. Digite /reload para aplicá-lo em tudo.",
  ["Skin"] = "Aparência",
  ["Reload now"] = "Recarregar agora",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "não foi possível aplicar a aparência escolhida; esta sessão usa a aparência GoldCap",
  ["Last post may still go up. Wait a minute"] = "Ainda pode ser anunciado. Espere um minuto",
  ["Level 40 reached: %s to go."] = "Nível 40 alcançado: ainda faltam %s.",
  ["Last result: %ds ago"] = "Último resultado: há %ds",
  ["Last result: none yet this visit"] = "Último resultado: nenhum nesta visita",
  ["Listed"] = "Anunciados",
  ["Listed, all versions"] = "Anunciados, todas as versões",
  ["Listed at %s, far below market. Repost."] =
    "Anunciado a %s, bem abaixo do mercado. Reanuncie.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "Anunciado no preço que você definiu no goldcap.gg ou abaixo. Se revende ou não, o julgamento é seu.",
  ["Listings"] = "Anúncios",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "Anuncia este item pelo preço da sua linha: a bolsa inteira para uma mercadoria, uma pilha para um item normal, ou o número em QUANTIDADE.",
  ["Live ask"] = "Preço ao vivo",
  ["Lot cancelled; wait for it to return to bags"] =
    "Lote cancelado; espere ele voltar para as bolsas",
  ["MARKET"] = "MERCADO",
  ["MARKET / UNIT"] = "MERCADO / UNIDADE",
  ["MATCH"] = "IGUALAR",
  ["Market per unit"] = "Mercado por unidade",
  ["Market reference"] = "Referência de mercado",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "Em %s, ignorar uma compra se a compra inteira não render pelo menos esse valor após a taxa da Casa de Leilões. Digite assim: 20c, 5s ou 1g. 0 significa sem mínimo.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "Em %s, ignorar um item se a peça não render pelo menos esse valor após a taxa da Casa de Leilões. Digite assim: 45s, 1g ou 1g 50s. 0 significa sem mínimo.",
  ["%d found under your %s minimum profit."] = "%d achados abaixo do seu lucro mínimo de %s.",
  ["Lower it in Settings to see them."] = "Diminua-o nas Configurações para vê-los.",
  ["%d hidden: under your %s minimum profit"] = "%d ocultos: abaixo do seu lucro mínimo de %s",
  ["Type it with a unit: 50c, 5s or 1g"] = "Digite com a unidade: 50c, 5s ou 1g",
  ["To buy"] = "A comprar",
  ["To craft"] = "A fabricar",
  ["Total: %s"] = "Total: %s",
  ["Unknown stat %s. Use one of: %s"] = "Atributo desconhecido %s. Use um destes: %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "Melhorias para seu equipamento na casa de leilões: %d. Digite /gc upgrades para vê-las.",
  ["Use the default cap"] = "Usar o teto padrão",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "A partir de 5%, uma oportunidade abaixo do preço de vendedor pode usar metade da sua carteira, uma abaixo do mercado um quarto, ou esta parte se for maior.",
  ["Missing cost"] = "Custo faltando",
  ["NO LIVE PRICE YET"] = "AINDA SEM PREÇO AO VIVO",
  ["YOUR LISTS"] = "SUAS LISTAS",
  ["NOTHING TO CANCEL"] = "NADA PARA CANCELAR",
  ["Needs a live price check before it can be bought."] =
    "Precisa de uma verificação de preço ao vivo antes de poder ser comprado.",
  ["Needs gold"] = "Precisa de ouro",
  ["Never spend more than this share of your gold on one purchase."] =
    "Nunca gastar mais que essa fração do seu ouro em uma única compra.",
  ["No answer yet, listening for a minute"] = "Sem resposta ainda. Ouvindo por um minuto",
  ["No deals passed the safety checks right now."] =
    "Agora nenhuma oportunidade passou nas verificações de segurança.",
  ["No deals to show, and no realm prices yet."] =
    "Nenhuma oportunidade para mostrar, e ainda sem preços do reino.",
  ["No deals yet."] = "Ainda sem oportunidades.",
  ["No exact auction key"] = "Sem chave de leilão exata",
  ["No exact bag stack"] = "Sem pilha exata na bolsa",
  ["No exact bag variant"] = "Sem variante exata na bolsa",
  ["No live listings came back for this item."] = "Nenhum anúncio ativo voltou para este item.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "Ainda não há preço de referência da região para este item. Importe de novo quando o goldcap.gg publicar um.",
  ["No safe resale price could be worked out."] =
    "Não foi possível calcular um preço de revenda seguro.",
  ["No sales data for this item."] = "Sem dados de vendas para este item.",
  ["Not enough gold on this character to buy what GoldCap finds"] = "Ouro insuficiente neste personagem para comprar as ofertas",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "Ouro insuficiente para essas ofertas. Suas bolsas valem %s na casa de leilões: anuncie-as em SELL.",
  ["Not enough units on the Auction House to fill that quantity."] =
    "Não há unidades suficientes na casa de leilões para essa quantidade.",
  ["The deposit outweighs the gain and is lost if unsold"] = "O depósito supera o ganho e se perde se não vender",
  ["Nothing is being held back."] = "Nada está sendo retido.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "Depois desta compra não sobra nada contra o que vender, então não há preço de saída.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "Nenhum anúncio alcança o nível de item em que o preço de referência foi medido.",
  ["Nothing listed on the AH right now"] = "Nada anunciado na casa de leilões agora",
  ["Nothing to sell"] = "Nada para vender",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "Não há nada nas suas bolsas para anunciar. Compre na aba Deals ou pegue sua correspondência: tudo o que você pode vender aparece aqui com um preço pronto.",
  ["No auctions up"] = "Nenhum leilão ativo",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "Este personagem não tem leilões ativos. O que você anunciar aparece aqui, com o que cancelar e o que deixar.",
  ["No match"] = "Nenhum resultado",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "Nada nesta aba corresponde a essa busca. Limpe o campo para ver tudo.",
  ["Still pricing"] = "Consultando preços",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "A casa de leilões ainda está respondendo. Os itens aparecem aqui conforme os preços chegam.",
  ["Every cost is known"] = "Todos os custos conhecidos",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "Tudo nas suas bolsas já tem registrado quanto você pagou. Desative NO COST para ver tudo.",
  ["Nothing queued to cancel"] = "Nada na fila para cancelar",
  ["Nothing queued to post"] = "Nada na fila para anunciar",
  ["Nothing to remove"] = "Nada para apagar",
  ["ON THE AUCTION HOUSE"] = "NA CASA DE LEILÕES",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "Uma varredura única de toda a casa de leilões por consultas paginadas. Leva cerca de 15 a 60 segundos em reinos movimentados. Sem recarga: varra de novo quando quiser.",
  ["Open the Auction House first."] = "Abra a casa de leilões primeiro.",
  ["Open the Auction House to begin scanning."] =
    "Abra a casa de leilões para começar a varredura.",
  ["Open the deals board. /gc for commands."] = "Abre o painel de oportunidades. /gc para os comandos.",
  ["POSTING…"] = "ANUNCIANDO…",
  ["PRICE"] = "PREÇO",
  ["PRICE ROSE %.1fx"] = "O PREÇO SUBIU %.1fx",
  ["PRICED TOO LOW %d"] = "BARATO DEMAIS %d",
  ["PRICING…"] = "PREÇOS…",
  ["PROFIT"] = "LUCRO",
  ["PROFIT / UNIT"] = "LUCRO / UNIDADE",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "Vincule ou atualize o GoldCap Companion para ver o lucro do goldcap.gg",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "Cole a string do seu reino do goldcap.gg e clique em Import.",
  ["Per-unit price of this auction"] = "Preço por unidade deste leilão",
  ["Coins"] =
    "Moedas",
  ["Whisper"] =
    "Sussurro",
  ["Map ping"] =
    "Sinal no mapa",
  ["Ready check"] =
    "Verificação de prontidão",
  ["Position scope changed"] = "O escopo da posição mudou",
  ["Post"] = "Anunciar",
  ["Post above the cheapest"] = "Anunciar acima do mais barato",
  ["Post confirmation expired"] = "A confirmação do anúncio expirou",
  ["SELL: post next"] = "SELL: anunciar o próximo",
  ["SELL: next item"] = "SELL: próximo item",
  ["SELL: previous item"] = "SELL: item anterior",
  ["SELL: skip item"] = "SELL: pular item",
  ["Posted"] = "Anunciado",
  ["Posting failed"] = "Falha ao anunciar",
  ["Posting unavailable"] = "Anúncio indisponível",
  ["Posting…"] = "Enviando…",
  ["Press Full Scan to find deals."] = "Clique em Varrer para achar oportunidades.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "Clique em Varrer para varrer a casa de leilões inteira uma vez, ou em Auto para varrer sem parar.",
  ["Previous removal selection cleared"] = "Seleção anterior de remoção descartada",
  ["Previous repost selection cleared"] = "Seleção anterior de reanúncio descartada",
  ["Price"] = "Preço",
  ["Priced from bundled sample data, not from your realm."] =
    "Preço vindo dos dados de amostra embutidos, não do seu reino.",
  ["Prices up to date"] = "Preços atualizados",
  ["Prices up to date · %d did not answer"] = "Preços atualizados · %d não responderam",
  ["Pricing %d/%d…"] = "Consultando preços %d/%d…",
  ["Pricing paused while you use the Auction House"] = "Consulta de preços pausada enquanto você usa a casa de leilões",
  ["Pricing…"] = "Cotando…",
  ["Profit"] = "Lucro",
  ["Profit per unit"] = "Lucro por unidade",
  ["No profit figure for this sale."] = "Sem valor de lucro para esta venda.",
  ["Purchases are turned off in this build."] = "As compras estão desligadas nesta versão.",
  ["Press Buy again to buy this quantity"] = "Pressione Comprar novamente para comprar esta quantidade",
  ["QTY"] = "QTD",
  ["Quantity exceeds missing units"] = "A quantidade passa das unidades que faltam",
  ["Quantity is capped by how fast this item actually sells."] =
    "A quantidade é limitada pela rapidez com que este item realmente vende.",
  ["REFRESH"] = "ATUALIZAR",
  ["Reason"] = "Motivo",
  ["Refresh"] = "Atualizar",
  ["Refresh waiting for prior result"] = "A atualização está esperando o resultado anterior",
  ["Refreshing listings…"] = "Atualizando os anúncios…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "Recusar uma compra se o preço caiu mais que isso nas últimas 24 horas: ele pode continuar caindo.",
  ["Refused so far: %d"] = "Recusadas até agora: %d",
  ["Removal confirmation expired"] = "A confirmação de remoção expirou",
  ["Remove"] = "Apagar",
  ["Remove this cost"] = "Remover este custo",
  ["Remove?"] = "Apagar?",
  ["Removed"] = "Removido",
  ["Removed %d entries"] = "%d entradas removidas",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "Apaga todas as compras digitadas à mão neste grupo. Clique de novo para confirmar",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "Apaga esta compra digitada à mão. Clique de novo para confirmar",
  ["Repost confirmation expired"] = "A confirmação de reanúncio expirou",
  ["SAFE +%s"] = "SEGURO +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "SEGURO = a verificação ao vivo aprovou esta compra, com o lucro mostrado",
  ["SCAN"] = "VARRER",
  ["SCANNING…"] = "VARRENDO…",
  ["Sales are costed from your oldest units first"] =
    "As vendas são custeadas a partir das suas unidades mais antigas",
  ["Search"] = "Buscar",
  ["Sales evidence"] = "Dados de venda",
  ["Sell it on the AH"] = "Venda no leilão",
  ["Sell it on the AH (deposit not counted)"] = "Venda no leilão (depósito não contado)",
  ["Sell it to a vendor"] = "Venda a um vendedor",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "Venda agora: o preço não está abaixo das vendas recentes",
  ["The price is %d%% below recent sales"] = "O preço está %d%% abaixo das vendas recentes",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "Melhoria: %s em comparação com %s",
  ["Upgrade: %s, nothing worn there"] = "Melhoria: %s, nada equipado ali",
  ["%s DPS"] = "%s DPS",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "Velocidade de %s para %s",
  ["You can wear it in %d levels"] = "Você poderá usar daqui a %d níveis",
  ["You can wear it next level"] = "Você poderá usar no próximo nível",
  ["Not an upgrade for your %s: nothing here you use"] = "Não é melhoria para sua classe (%s): nada aqui que você use",
  ["Sell-through"] = "Taxa de venda",
  ["Sellers"] = "Vendedores",
  ["Sells too rarely: you would be holding it for a long time."] =
    "Vende raramente demais: você ficaria com ele por muito tempo.",
  ["Set cost"] = "Custo",
  ["Settings"] = "Configurações",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "Ignorar uma compra se ela não render pelo menos esse valor após a taxa da Casa de Leilões.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "Ignorar uma compra se o lucro não for pelo menos essa fração do que você paga.",
  ["Snapshot value"] = "Valor do snapshot",
  ["Sold per day"] = "Vendas por dia",
  ["Sold in the last 24h"] = "Vendas em 24h",
  ["Sold/day"] = "Vendas/dia",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "Ordene por ele para decidir o que verificar primeiro, não o que comprar.",
  ["Source"] = "Fonte",
  ["Source age"] = "Idade da fonte",
  ["Game language"] = "Idioma do jogo",
  ["Status"] = "Estado",
  ["DEALS: next step"] = "DEALS: próximo passo",
  ["DEALS: next deal"] = "DEALS: próxima oferta",
  ["DEALS: previous deal"] = "DEALS: oferta anterior",
  ["DEALS: hide deal"] = "DEALS: ocultar oferta",
  ["Buy with the mouse wheel"] = "Comprar com a roda do mouse",
  ["To post"] = "A anunciar",
  ["My lots"] = "Meus lotes",
  ["READY"] = "PRONTOS",
  ["NO COST"] = "SEM CUSTO",
  ["WHEEL"] = "RODA",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Aceso: cada giro da roda do mouse em qualquer lugar desta aba compra a oferta com a moldura dourada, quando a marca de raio está visível há meio segundo. Apagado: a roda rola a lista. Ele se apaga sempre que você abre a casa de leilões.",
  ["The wheel buys. Press the button to scroll again"] = "A roda compra. Clique no botão para voltar a rolar",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "Ligado: COMPRAR na lista DEALS compra na hora enquanto mostra um raio, um instante depois que o seu ponteiro chega à linha. Se você apertar antes, o botão mostra “...” até o raio aparecer: aperte de novo para comprar. A janela de compra só se abre se algo mudou. Desligado: COMPRAR sempre abre a janela de compra.",
  ["Buying"] = "Comprando",
  ["Post with the mouse wheel"] = "Anunciar com a roda do mouse",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "Aceso: cada giro da roda do mouse em qualquer lugar desta aba anuncia o item com a moldura dourada, quando ele está ali há meio segundo. Deixe o cursor sobre outro item e a roda anuncia esse. Um item que faria você perder ouro, ou um que o jogo pede para confirmar, é pulado. Apagado: a roda rola a lista. Ele se apaga sempre que você abre a casa de leilões.",
  ["The wheel posts. Press the button to scroll again"] = "A roda anuncia. Clique no botão para voltar a rolar",
  ["Passed over %s: %s"] = "%s pulado: %s",
  ["the game asks you to confirm it"] = "o jogo pede para você confirmar",
  ["Stress exit unit"] = "Preço de saída sob pressão",
  ["Stress profit"] = "Lucro sob pressão",
  ["THE BOOK"] = "O LIVRO DE OFERTAS",
  ["TREND"] = "TENDÊNCIA",
  ["Tell GoldCap what you actually paid for these units."] =
    "Diga ao GoldCap quanto você realmente pagou por estas unidades.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "A casa de leilões não informou o depósito, então o custo é desconhecido.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "O Companion está sincronizando, mas este addon não conseguiu ler o que ele escreveu:",
  ["The auction house did not answer. Try again"] =
    "A casa de leilões não respondeu. Tente de novo",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "O painel classificou isto pelo snapshot importado. O livro ao vivo não confirma.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "O botão espera um instante antes de poder ser pressionado, então um duplo clique acidental nunca basta.",
  ["The cancel did not go through: the lot is still listed"] = "O cancelamento não foi concluído: o lote continua anunciado",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "O anúncio mais barato já não está bem abaixo do preço de referência.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "O mesmo item já está à venda por menos. Anunciado abaixo dele, esta compra rende pouco demais para o risco.",
  ["Waiting for a fresh look at this piece's market."] =
    "Aguardando uma nova olhada no mercado desta peça.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "É o menor preço que OUTRA pessoa está pedindo agora, por uma consulta ao vivo à casa de leilões. Os seus próprios anúncios ficam de fora, então o número nunca persegue a si mesmo para baixo.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "Os dados deste item estão malformados, então o GoldCap se recusa a adivinhar.",
  ["The liquidity data is not reliable enough to act on."] =
    "Os dados de liquidez não são confiáveis o bastante para agir.",
  ["The market value is an estimate, not a measurement."] =
    "O valor de mercado é uma estimativa, não uma medição.",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "O máximo que uma compra pode levar. A velocidade com que o item vende ainda pode reduzir isso.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "Os dados de preço têm mais de três horas. Sincronize o Companion e faça /reload. O addon só lê seus dados quando a interface carrega.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "O preço está conferido. A rapidez de venda não é medida em lugar nenhum, então o julgamento é seu.",
  ["The price is falling; buying into it is how you get stuck."] =
    "O preço está caindo; entrar nisso é como você fica preso.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "O preço é a última cotação, com no máximo dois minutos. Se ele mudar antes de confirmar, o anúncio é abandonado em vez de enviado pelo preço antigo.",
  ["The price moved: part of this quote may be above your price"] =
    "O preço mudou: parte desta cotação pode estar acima do seu preço",
  ["The price moved and the trade is no longer safe."] =
    "O preço se moveu e a operação não é mais segura.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "O lucro não alcança o seu mínimo depois de pagas a comissão de 5 % e o depósito.",
  ["What this buy would make is under your minimum profit."] =
    "O que esta compra renderia está abaixo do seu lucro mínimo.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "Não há como desfazer. O primeiro clique pede um segundo para confirmar.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "Este é um item de reino, e o GoldCap só verifica preços de mercadorias.",
  ["Too few sellers to read a real price."] = "Vendedores de menos para ler um preço real.",
  ["Too little of what is listed actually sells."] =
    "Muito pouco do que está anunciado realmente vende.",
  ["Too little price history to trust the value."] =
    "Histórico de preços insuficiente para confiar no valor.",
  ["Total cost to buy this auction"] = "Custo total para comprar este leilão",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "Digite um preço em ouro, ou limpe o campo para usar o do GoldCap",
  ["UNDERCUT"] = "ABAIXAR",
  ["UNDERCUT %d"] = "SUPERADOS %d",
  ["UNIT"] = "UNIDADE",
  ["Unit price"] = "Preço por unidade",
  ["Unknown"] = "Desconhecido",
  ["Unknown item"] = "Item desconhecido",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "Desconhecido significa que falta parte do custo. Complete com Definir custo.",
  ["VERDICT"] = "VEREDITO",
  ["Verdict"] = "Veredito",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "AGUARDANDO A CASA DE LEILÕES %d",
  ["WATCH"] = "OBSERVAR",
  ["WATCH (computed SAFE)"] = "WATCH (calculado SEGURO)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "OBSERVAR = a verificação ao vivo recusou. Passe o mouse na linha para ver o motivo",
  ["WHAT TO DO"] = "O QUE FAZER",
  ["WHAT YOU PAID"] = "O QUE VOCÊ PAGOU",
  ["Waiting for Auction House…"] = "Esperando a casa de leilões…",
  ["Waiting for a live price"] = "Esperando um preço ao vivo",
  ["Waiting for the Auction House…"] = "Esperando a casa de leilões…",
  ["Waiting for the purchase to finish…"] = "Esperando a compra terminar…",
  ["Watching closely: %d item%s"] = "Acompanhando de perto: %d item%s",
  ["Watching: pinned, but not a deal right now"] =
    "Acompanhando: fixado, mas agora não é uma oportunidade",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "Quanto uma unidade realmente lhe custou, na média das compras ainda em estoque.",
  ["What to do"] = "O que fazer",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "O que sobra numa unidade se ela vender pelo preço de mercado: preço de venda, menos os 5 % de comissão, menos o seu custo.",
  ["Won't buy"] = "Não vou comprar",
  ["Worst case back"] = "Retorno no pior caso",
  ["YOUR LOTS"] = "SEUS LOTES",
  ["YOUR PRICE"] = "SEU PREÇO",
  ["You can pay for it now."] = "Você já pode pagar.",
  ["You get"] = "Você recebe",
  ["You paid"] = "Você pagou",
  ["You pay"] = "Você paga",
  ["You would get"] = "Você receberia",
  ["You would pay"] = "Você pagaria",
  ["Your call"] = "Você decide",
  ["Your cap"] = "Seu teto",
  ["Your gold has not grown lately, so there is no pace to estimate."] =
    "Seu ouro não cresceu ultimamente, então não há ritmo para estimar.",
  ["Your minimum"] = "Seu mínimo",
  ["Your price"] = "Seu preço",
  ["a purchase landed that GoldCap could not attribute"] = "chegou uma compra que o GoldCap não conseguiu atribuir",
  ["a purchase landed that GoldCap could not price"] = "chegou uma compra cujo preço o GoldCap não sabe",
  ["a unit, at or under your price of %s"] = "por unidade, no seu preço de %s ou abaixo",
  ["a vendor sells it"] = "um vendedor vende",
  ["a vendor sells it for %s each"] = "um vendedor vende por %s cada",
  ["a vendor sells it for %s each · the auction house asks %s"] = "um vendedor vende por %s cada · a casa de leilões pede %s",
  ["alert group · %d hits"] = "grupo de alertas · %d achados",
  ["already in your bags and bank"] = "já nas suas bolsas e no banco",
  ["another purchase is in flight"] = "há outra compra em andamento",
  ["at a vendor"] = "no vendedor",
  ["at a vendor · %s each"] = "no vendedor · %s cada",
  ["bought"] = "comprado",
  ["buy %d of %d"] = "comprar %d de %d",
  ["buy %d of %d, have %d in bags and bank"] = "comprar %d de %d, você tem %d nas bolsas e no banco",
  ["buying..."] = "comprando...",
  ["cap: alert target"] = "teto: alvo do alerta",
  ["cheapest seen %s"] = "mais barato visto: %s",
  ["confirming..."] = "confirmando...",
  ["craft"] = "fabricar",
  ["craft it for %s each"] = "fabrique por %s cada",
  ["craft it for %s each · %s here"] = "fabrique por %s cada · aqui %s",
  ["craft it yourself"] = "fabrique você mesmo",
  ["craft it · %s each"] = "fabricar · %s cada",
  ["craft it: %s = %s each"] = "fabricar: %s = %s cada",
  ["deals %s · items %s · filtered %s"] = "oportunidades %s · itens %s · descartadas %s",
  ["done"] = "feito",
  ["from %s"] = "de %s",
  ["deals %s · items %s"] = "oportunidades %s · itens %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "o servidor cortou o escaneamento completo: ofertas só pelos preços mais baixos",
  ["in bags %d · in bank %d"] = "nas bolsas %d · no banco %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "nas bolsas %d · no banco %d · na caixa de correio %d",
  ["includes %d for crafting %s"] = "inclui %d para fabricar %s",
  ["no answer. Check your mail"] = "sem resposta. Confira o correio",
  ["nothing at or under your cap of %s"] = "nada no seu teto de %s ou abaixo",
  ["nothing on offer"] = "nada à venda",
  ["on %s"] = "em %s",
  ["over your cap"] = "acima do teto",
  ["plan updated on goldcap.gg"] = "plano atualizado no goldcap.gg",
  ["price moved to %s"] = "o preço foi para %s",
  ["purchase failed. Try again"] = "a compra falhou. Tente de novo",
  ["right-click to skip or change the cap"] = "clique direito para pular ou mudar o teto",
  ["seen %s ago"] = "visto há %s",
  ["skipped for now"] = "pulado por enquanto",
  ["skipped for this session, it stays on the list"] = "pulado nesta sessão, continua na lista",
  ["still on the list: %d at a vendor · %d to craft"] = "ainda na lista: %d no vendedor · %d a fabricar",
  ["sure profit: a vendor pays %s each"] =
    "lucro garantido: um vendedor paga %s por unidade",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "revenda pelo valor no leilão do escaneamento, %s cada, menos 5%% e depósito; velocidade incerta",
  ["Checked against the live auction house a moment ago."] =
    "Verificado na casa de leilões ao vivo há um instante.",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "acima do mais barato, dentro do quarto barato · %s unidades à frente",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "acima do mais barato, dentro do alcance do dia · %s unidades à frente",
  ["age %ss"] = "há %ss",
  ["another purchase took over: nothing was confirmed"] =
    "outra compra assumiu: nada foi confirmado",
  ["any figure here would be invented out of the very number being refused"] =
    "qualquer valor aqui seria inventado a partir do mesmo número que está sendo recusado",
  ["at or under your price. Click Buy to purchase"] =
    "no seu preço ou abaixo. Clique em Comprar para comprar",
  ["auto off"] = "auto desligado",
  ["auto-synced %dh ago"] = "sincronizado automaticamente há %dh",
  ["auto-synced data for %s loaded (%s old)"] =
    "dados sincronizados de %s carregados (%s de idade)",
  ["auto-synced data stale: /goldcap import"] =
    "os dados sincronizados estão velhos: /goldcap import",
  ["auto: paused"] = "auto: pausado",
  ["auto: browsing gear"] = "auto: rodada de equipamento em andamento",
  ["below the %s breakeven"] = "abaixo do ponto de equilíbrio de %s",
  ["below cost"] = "abaixo do custo",
  ["below the %s you paid"] = "abaixo dos %s que você pagou",
  ["big buy"] = "compra grande",
  ["bought %d"] = "comprados %d",
  ["bought %d x %s"] = "comprados %d x %s",
  ["bought %d after AH close"] = "comprados %d depois que a casa de leilões fechou",
  ["buying commodity..."] = "comprando mercadoria...",
  ["cheapest not yours %s"] = "o mais barato que não é seu %s",
  ["checking live price..."] = "verificando o preço ao vivo...",
  ["checking live safety..."] = "verificando a segurança ao vivo...",
  ["clears in ~%dd"] = "esgota em ~%d d",
  ["clears in ~%dh"] = "esgota em ~%d h",
  ["commodity purchase failed"] = "a compra da mercadoria falhou",
  ["confirmed commodity purchase failed after AH close"] =
    "a compra confirmada de mercadoria falhou depois que a casa de leilões fechou",
  ["confirming purchase..."] = "confirmando a compra...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "base de custo incompleta. Defina os custos para receber conselho de reanúncio",
  ["crafted %s"] = "fabricado %s",
  ["due, will be asked next pass"] = "pendente, será consultado na próxima passagem",
  ["fair"] = "razoáveis",
  ["far below market"] = "bem abaixo do mercado",
  ["finish the pending buy first"] = "termine primeiro a compra pendente",
  ["first in line"] = "primeiro da fila",
  ["tied with %s"] = "empatado com %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "Custa %s. Com o seu limite por compra de %d%% você precisa de %s neste personagem.",
  ["fresh"] = "recente",
  ["full scan already in progress"] = "a varredura completa já está em andamento",
  ["full scan interrupted. Confirm your purchase"] =
    "varredura completa interrompida. Confirme sua compra",
  ["full scan stalled. Press Full Scan to retry"] =
    "a varredura completa travou. Clique em Varrer para tentar de novo",
  ["full scan stalled, retrying shortly"] = "a varredura completa travou, nova tentativa em breve",
  ["full scan stopped. Press %s to run it again"] =
    "varredura completa interrompida. Clique em %s para rodá-la de novo",
  ["gone / price changed"] = "sumiu / preço mudou",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "No WoW: Forever, os preços do goldcap.gg chegam pelo GoldCap Companion, não por um texto colado.",
  ["strong"] = "sólidos",
  ["hold"] = "segurar",
  ["identity unresolved (variant item, not priced by design)"] =
    "identidade não resolvida (item com variantes, sem preço de propósito)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "se você comprar todas as %d e revendê-las pelo preço que está ali agora",
  ["ilvl %d"] = "nv. %d",
  ["import %dh old"] = "importação de %dh atrás",
  ["import stale: /goldcap import or /goldcap companion"] =
    "importação velha: /goldcap import ou /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "importados %d itens para %s (%s). Os preços já estão valendo.",
  ["in the mail"] = "no correio",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "é o que este mercado absorve. Além disso você compra estoque que vai ficar parado",
  ["item %d"] = "item %d",
  ["%s: %s"] = "%s: %s",
  ["item level %d+"] = "nível de item %d+",
  ["item variant unresolved"] = "variante do item não resolvida",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "últimas 24 h: %d vendas, %s bruto, %s de taxa, %d compras, %s gastos",
  ["last live price %s ago"] = "último preço ao vivo, há %s",
  ["leave these alone"] = "deixe estes como estão",
  ["level %d"] = "nível %d",
  ["listing gone: already bought out or price changed"] =
    "o anúncio sumiu: já foi comprado ou o preço mudou",
  ["listing gone: bought out or repriced"] = "o leilão sumiu: comprado ou reprecificado",
  ["live safety confirmed. Click Buy to purchase"] =
    "segurança confirmada ao vivo. Clique em Comprar para comprar",
  ["live verification required"] = "é preciso verificação ao vivo",
  ["the cheapest is %s, your cap is %s"] = "o mais barato: %s, seu teto: %s",
  ["the run changed. Start again"] = "a lista mudou. Comece de novo",
  ["took too long. Try again"] = "demorou demais. Tente de novo",
  ["usually cheapest around %s · %d%%"] = "costuma ser mais barato por volta das %s · %d%%",
  ["vendor"] = "vendedor",
  ["vs %s at the auction house · right-click to buy it whole"] = "contra %s na casa de leilões · clique direito para comprar inteiro",
  ["vs %s at the auction house · right-click to split"] = "contra %s na casa de leilões · clique direito para dividir",
  ["weak"] = "fracos",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "importação manual. O Companion mantém isso atualizado: /goldcap companion",
  ["market %s"] = "mercado %s",
  ["needs %s"] = "exige %s",
  ["needs a fresh price. Press REFRESH"] =
    "precisa de um preço atual. Clique em ATUALIZAR",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "sem confirmação do servidor. A compra ainda pode ter passado, confira seu correio. Fechar isto não desfaz.",
  ["no cost"] = "sem custo",
  ["no cost for %d"] = "sem custo para %d",
  ["no live price yet"] = "ainda sem preço ao vivo",
  ["no live price"] = "sem preço ao vivo",
  ["no live quote yet, pricing…"] = "ainda sem cotação ao vivo, precificando…",
  ["no market figure for caged pets"] = "sem dado de mercado para mascotes engaioladas",
  ["no market figure for this item level"] = "sem dado de mercado para este nível de item",
  ["Makes %s"] = "Cria %s",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "ainda sem preços: /goldcap companion ou /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] =
    "nenhuma confirmação de compra recebida. Clique em Cancelar e tente de novo",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "nenhuma venda registrada ainda. Abra sua caixa de correio com o GoldCap carregado e elas serão lidas das faturas",
  ["no stock in bags or listed, nothing to price for"] =
    "sem estoque nas bolsas e nada anunciado, nada para precificar",
  ["none"] = "nenhum",
  ["not enough gold: total %s, you have %s"] = "ouro insuficiente: total %s, você tem %s",
  ["not enough gold for this quote. Cancel"] = "ouro insuficiente para esta cotação. Cancelar",
  ["not enough gold on this character: you need %s"] = "ouro insuficiente neste personagem: você precisa de %s",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "não restam unidades suficientes para essa quantidade. Verificando de novo o que resta...",
  ["not ready to cancel"] = "ainda não dá para cancelar",
  ["not ready to post"] = "ainda não dá para anunciar",
  ["nothing listed"] = "nada anunciado",
  ["nothing listed: posts at your price"] = "nada anunciado: anuncia pelo seu preço",
  ["of %d"] = "de %d",
  ["off"] = "desativado",
  ["oldest units sell first"] = "as unidades mais antigas vendem primeiro",
  ["on"] = "ativado",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "abra a casa de leilões uma vez para o GoldCap saber como estes vendem",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "ou cole uma string do goldcap.gg com /goldcap import.",
  ["paid sale unresolved"] = "venda paga não resolvida",
  ["placing bid..."] = "dando o lance...",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "compra de mercadoria anterior liquidada. Clique em %s para conferir o preço de novo",
  ["price changed after you closed the buy window: nothing was bought"] =
    "o preço mudou depois que você fechou a janela de compra: nada foi comprado",
  ["price confirmed. Click Buy to purchase"] = "preço confirmado. Clique em Comprar para comprar",
  ["price rose %.1fx, still safe. Confirm"] = "o preço subiu %.1fx, ainda seguro. Confirme",
  ["price stands %d of %d"] = "seu preço: %d de %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "os preços carregados são de %s (%s) mas você joga em %s, então todo desconto e lucro é medido contra outro mercado",
  ["purchase canceled"] = "compra cancelada",
  ["purchase complete"] = "compra concluída",
  ["purchase identity unresolved"] = "identidade da compra não resolvida",
  ["purchase pending exact cost"] = "compra esperando o custo exato",
  ["purchase total unavailable. Check your mail"] =
    "não dá para obter o total da compra. Confira a caixa de correio",
  ["quote %s. Click Confirm to buy"] = "cotação %s. Clique em Confirmar para comprar",
  ["quote %ss ago"] = "cotação de %ss atrás",
  ["quote expired. Refresh to re-check the price"] =
    "cotação expirada. Clique em Atualizar para conferir o preço de novo",
  ["quote expires in %d s. Click Confirm to buy"] =
    "a cotação expira em %d s. Clique em Confirmar para comprar",
  ["re-checking what remains at a safe price..."] =
    "verificando de novo o que resta a um preço seguro...",
  ["recent sales (newest first):"] = "vendas recentes (mais novas primeiro):",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "região %s · inclusos: %d itens (%s), importados: %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "região corrigida em %d registros; %d vendas reassociadas ao seu estoque",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "item identificado em %d vendas registradas sem ele; %d reassociadas ao seu estoque",
  ["relisting now would lock in a loss or a stall. Hold"] =
    "reanunciar agora travaria um prejuízo ou uma parada. Segure",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "apagados %d registros de compra duplicados deixados por uma falha na leitura do correio",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "%d unidades deixaram de contar como estoque: nenhum dos seus personagens as tem mais",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "apagados %d registros de venda duplicados deixados por uma falha na leitura do correio",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "removidas as compras que uma falha na leitura do correio registrou no item errado",
  ["sale name ambiguous"] = "nome da venda ambíguo",
  ["sale proceeds pending"] = "receita da venda pendente",
  ["scanning auction house..."] = "varrendo a casa de leilões...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "vende %s/dia",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "sessão: %d capturas, %s gastos, ~%s de lucro est.",
  ["sniped (listing changed on rescan)"] = "levaram na frente (o anúncio mudou na nova varredura)",
  ["sniped for "] = "arrematado por ",
  ["stack not identified"] = "pilha não identificada",
  ["starting full scan..."] = "iniciando a varredura completa...",
  ["stopped watching %s"] = "parei de acompanhar %s",
  ["the Companion wrote prices this addon could not read:"] =
    "o Companion escreveu preços que este addon não conseguiu ler:",
  ["the auction house has not sent details for these yet"] =
    "a casa de leilões ainda não enviou os detalhes",
  ["the import failed (%s)"] = "a importação falhou (%s)",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "para escoar %d unidades a %s vendas por dia, com %s parado esse tempo todo",
  ["unavailable"] = "indisponível",
  ["under GoldCap's own floor of %s"] = "abaixo do piso do GoldCap, %s",
  ["unknown evidence"] = "evidência desconhecida",
  ["waiting for previous commodity purchase to settle"] =
    "esperando a compra de mercadoria anterior ser liquidada",
  ["waiting for previous search result to settle"] = "esperando o resultado da busca anterior",
  ["waiting..."] = "aguarde...",
  ["wall"] = "muro",
  ["wall %s at %s: match its price to sell first"] =
    "muro de %s a %s: anuncie pelo mesmo preço para vender antes",
  ["wall %s at %s behind you"] = "muro de %s a %s atrás de você",
  ["watching %s closely, re-checked every few seconds"] =
    "acompanhando %s de perto, reconferido a cada poucos segundos",
  ["worst case, selling all %d back into the price standing there now"] =
    "no pior caso, revendendo todas as %d pelo preço que está ali agora",
  ["worth cancelling"] = "vale cancelar",
  ["would sell at a loss"] = "venderia com prejuízo",
  ["you have enough gold for this now. Check again"] = "agora você tem ouro suficiente. Clique em Checar para verificar de novo",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "você ainda não importou os preços do reino. Instale o GoldCap Companion (/goldcap companion) ou cole uma string do goldcap.gg (/goldcap import).",
  ["you take %d"] = "você leva %d",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "seu cliente do jogo não tem fonte para este idioma, então o texto aparecerá como quadrados vazios",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "sua importação tem %d horas e os preços podem estar errados. Cole uma string nova do goldcap.gg (/goldcap import).",
  ["your price is above every level shown"] = "seu preço supera todos os níveis",
  ["your scan, %s ago"] = "sua varredura, há %s",
  ["yours"] = "seu",
  ["yours ×%s"] = "seus ×%s",
  ["~%dd to reach you"] = "~%d d até a sua vez",
  ["~%dh to reach you"] = "~%d h até a sua vez",
  ["×%d in bags"] = "×%d nas bolsas",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "×%d nas suas bolsas · Anunciar publica %d deles, a maior pilha",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "×%d nas suas bolsas · nenhuma pilha que o GoldCap consiga identificar com exatidão",
  ["×%d in your bags, ready to list"] = "×%d nas suas bolsas, prontos para anunciar",
  ["×%d listed"] = "×%d anunciados",
  ["×%d listed at %s each"] = "×%d anunciados a %s cada",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · comprado %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · fabricado %s · %s",
  ["- = nothing is checking this row right now"] = "- = nada está verificando esta linha agora",
  ["… = a live check is queued for this row"] =
    "… = há uma verificação ao vivo na fila para esta linha",
  ["no answer %ds ago, resting"] = "sem resposta há %ds, em pausa",
  ["the last attempt is still settling, checking the price again..."] =
    "a última tentativa ainda está sendo concluída. Verificando o preço de novo...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "Anunciado no preço que você definiu no goldcap.gg ou abaixo (grupo: %s)",
  ["AUTO · PAUSED: BUY WINDOW"] = "AUTO · PAUSADO: JANELA DE COMPRA",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "Pausado enquanto uma janela de compra está aberta. Compre ou feche-a e o Auto continua.",
  ["AUTO · PAUSED: YOUR SEARCH"] = "AUTO · PAUSADO: SUA BUSCA",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "Pausado enquanto você digita na busca da casa de leilões. Continua alguns segundos depois que você sai dela.",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "AUTO · PAUSADO: CORREIO ABERTO",
  ["AUTO · PAUSED: OTHER TAB"] = "AUTO · PAUSADO: OUTRA ABA",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "Pausado enquanto outra aba da casa de leilões está aberta: Vender, Leilões ou a de outro addon, como Selling do Auctionator. Uma varredura substituiria o que essa aba mostra. Clique em Comprar ou na aba GoldCap embaixo na casa de leilões e o Auto continua.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "A varredura começa quando você sai dessa aba: Comprar ou GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "Pausado enquanto a caixa de correio está aberta. Feche-a e o Auto continua.",
  ["AUTO · PAUSED: SELL TAB"] = "AUTO · PAUSADO: ABA VENDER",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "Pausado enquanto a aba Vender está aberta: ela precifica suas bolsas pela mesma busca. Volte às ofertas e o Auto continua.",
  ["AUTO · PAUSED: BUY TAB"] = "AUTO · PAUSADO: ABA BUY",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "Pausado enquanto a aba BUY está aberta: ela consulta preços pela mesma busca. Volte às ofertas e o Auto continua.",
  ["AUTO · WAITING FOR YOU"] = "AUTO · ESPERANDO VOCÊ",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "Espera enquanto você anuncia, compra ou navega nos painéis da casa de leilões. Começa assim que você parar.",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "AUTO · ESPERA: SUA BUSCA NO LEILÃO",
  ["AUTO · WAITING: ANOTHER ADDON"] = "AUTO · ESPERA: OUTRO ADDON",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "Espera para que uma varredura não substitua os resultados da sua própria busca na lista de compra da casa de leilões. Clique em AUTO ou VARRER e ele continua.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Espera enquanto outro addon pesquisa a casa de leilões, como a varredura do Auctionator, para não interromper a busca dele. O Auto continua sozinho alguns segundos depois que ela termina.",
  ["Market %s · unverified until a live Check"] =
    "Mercado %s · não verificado até uma checagem ao vivo",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "dados do mercado inteiro: %d mercadorias, %d com dados de venda, %d itens do reino (idade %s, %d KB)",
  ["whole-market data not in use: %s"] = "dados do mercado inteiro fora de uso: %s",
  ["it is %s old, and the prices you imported are newer"] =
    "eles têm %s de idade e os preços que você importou são mais recentes",
  ["it is for another region than the prices loaded"] = "eles são de outra região que não a dos preços carregados",
  ["its date cannot be right. Check this computer's clock"] =
    "a data deles não pode estar certa. Confira o relógio deste computador",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "eles foram deixados de lado quando outros preços foram carregados nesta sessão. /reload para usá-los de novo",
  ["On the AH now"] = "No leilão",
  ["Cheapest"] = "Mais barato",
  ["%s listed · %d min ago"] = "%s anunciados · há %d min",
  ["%s listed · just now"] = "%s anunciados · agora mesmo",
  ["it could not be read (%s)"] = "não foi possível lê-los (%s)",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "eles são de uma região que esta versão do GoldCap não conhece. Atualize o addon",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "eles estão num formato que esta versão do GoldCap não consegue ler. Atualize o addon",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "eles são maiores do que esta versão do GoldCap consegue ler. Atualize o addon",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "o Companion os gravou vazios. Deixe-o sincronizar e faça /reload",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "o Companion os gravou sem preços. Deixe-o sincronizar e faça /reload",
  ["Scanning the auction house…"] = "Varrendo a casa de leilões…",
  ["do not close the auction house"] = "não feche a casa de leilões",
  ["%s lots scanned and saved"] = "%s lotes varridos e salvos",
  ["%s items scanned and saved"] = "%s itens varridos e salvos",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "A varredura completa está em recarga (%d min restantes). Varrendo por navegação enquanto isso",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "A casa de leilões não respondeu à varredura completa. Varrendo por navegação em vez disso",
  ["reading the auction house: %s of %s lots"] = "lendo a casa de leilões: %s de %s lotes",
  ["receiving the auction house list: %s lots so far"] = "recebendo a lista da casa de leilões: %s lotes até agora",
  ["The scan found nothing to save"] = "A varredura não encontrou nada para salvar",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "Varre toda a casa de leilões em busca de preços: uma lista completa no máximo a cada 15 minutos, navegando enquanto isso. O GoldCap também varre quando você abre a casa de leilões.",
  ["Next full list in %d min."] =
    "Próxima lista completa em %d min.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "A próxima lista completa está pronta: aperte VARRER ou o AUTO a pede sozinho.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "Suas bolsas: %s a um vendedor, %s na CdL após a taxa",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "O botão ANUNCIAR da aba Vender lista tudo que vale mais do que um vendedor paga, um clique por vez.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "Suas bolsas: %s a um vendedor. Escaneie a casa de leilões para ver quanto renderiam lá.",
  ["a vendor pays more: sell it there"] =
    "um vendedor paga mais: venda lá",
  ["vendor pays more"] =
    "vendedor paga mais",
  ["Below vendor"] =
    "Abaixo NPC",
  ["Under market"] =
    "Sob mercado",
  ["stress exit, %s each"] = "saída de emergência, %s cada",
  ["sold at the AH value, %s"] = "vendido pelo valor no leilão, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "Vendidos pelo valor no leilão de %s, os %d rendem %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "Se precisar vender já, um cobre abaixo do próximo anúncio a %s: %s.",
  ["STRESS EXIT"] = "SAÍDA DE EMERGÊNCIA",
  ["This visit"] = "Esta visita",
  ["Bought: %d, spent: %s"] = "Comprados: %d, gasto: %s",
  ["What they should make once sold: %s"] = "Quanto devem render quando vendidos: %s",
  ["1 buy"] = "1 compra",
  ["%d buys"] = "%d compras",
  ["profit once all of it sells"] = "lucro quando tudo vender",
  ["deals sniped"] = "ofertas compradas",
  ["spent"] = "gasto",
  ["return"] = "retorno",
  ["Best finds"] = "Melhores achados",
  ["bought for %s"] = "comprado por %s",
  ["bought %d for %s"] = "%d comprados por %s",
  ["Click for your best finds."] = "Clique para ver seus melhores achados.",
  ["Not looking for deals"] = "Não está procurando oportunidades",
  ["Press AUTO to start"] = "Aperte AUTO para começar",
  ["Waiting for you to buy, %s s"] = "Esperando sua compra, %s s",
  ["Waiting for you, %s s"] = "Esperando você, %s s",
  ["Waiting, %s s"] = "Esperando, %s s",
  ["Scanning the auction house"] = "Escaneando a casa de leilões",
  ["Looking for new listings"] = "Procurando anúncios novos",
  ["Looking through pets"] = "Olhando mascotes",
  ["Looking through armor"] = "Olhando armaduras",
  ["Looking through weapons"] = "Olhando armas",
  ["Next check in %s s"] = "Próxima verificação em %s s",
  ["Checking %s items"] = "Verificando %s itens",
  ["Looking through the auction house"] = "Olhando a casa de leilões",
  ["Looking for deals"] = "Procurando oportunidades",
  ["No deals"] = "Nenhuma oportunidade",
  ["1 deal"] = "1 oportunidade",
  ["%s in the last 5 min"] = "%s nos últimos 5 min",
  ["%s in 5 min"] = "%s em 5 min",
  ["AUTO in the last 5 minutes"] = "AUTO nos últimos 5 minutos",
  ["Looked cheap"] = "Parecia barato",
  ["Checked at the auctioneer"] = "Verificado com o leiloeiro",
  ["Worth buying"] = "Vale comprar",
  ["A full scan is running."] = "Um escaneamento completo está em andamento.",
  ["The next full scan is in %s min."] = "O próximo escaneamento completo é em %s min.",
  ["A full scan can start now."] = "Um escaneamento completo pode começar agora.",
  ["Searching"] = "Procurando",
  ["Scanning"] = "Escaneando",
  ["ALL ON GOLDCAP.GG"] = "TUDO NO GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "compre por %s ou menos, o vendedor paga %s",
  ["buy at %s or less, AH value %s"] = "compre por %s ou menos, valor no leilão %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "Compre a %s ou menos: um vendedor paga %s cada. Esta compra rende %s.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "Compre a %s ou menos: o valor no leilão, o que pede o décimo mais barato das unidades anunciadas, é %s. A velocidade de revenda é desconhecida, o que torna isso mais arriscado que um negócio com o vendedor. Esta compra rende cerca de %s após a taxa de 5%% e o depósito.",
  ["under the vendor price. Click Buy to purchase"] =
    "abaixo do preço do vendedor. Clique em Comprar para comprar",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "bem abaixo do mercado, velocidade de revenda desconhecida. Clique em Comprar para comprar",
  ["No deals in your last scan."] =
    "Nenhuma oferta no seu último escaneamento.",
  ["Full scan of the auction house…"] = "Varredura completa da casa de leilões…",
  ["Deals appear as soon as the scan finds them."] =
    "As ofertas aparecem assim que a varredura as encontrar.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "O GoldCap procura itens anunciados mais baratos do que valem. VARRER escaneia de novo.",
  ["No scan of this auction house yet."] =
    "Ainda nenhum escaneamento desta casa de leilões.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "O GoldCap escaneia quando você abre a casa de leilões; VARRER neste painel escaneia de novo.",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "No WoW: Forever, os preços do GoldCap vêm dos seus próprios escaneamentos da casa de leilões.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "Abra a casa de leilões e o GoldCap escaneia para você; VARRER na aba Ofertas escaneia de novo.",
  ["%ds"] = "%d s",
  ["%dm"] = "%d min",
  ["%dh"] = "%d h",
  ["%dd"] = "%d d",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "1 scanner, há %s",
  ["%d scanners, %s ago"] = "%d scanners, há %s",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "revenda pelo valor no leilão dos escaneamentos dos jogadores, %s cada, menos 5%% e depósito; velocidade incerta",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "revenda pelo preço das vendas recentes, %s cada, menos 5%% e depósito; vendem cerca de %s por dia",
  ["Shared with goldcap.gg on your next /reload"] = "Compartilhado com o goldcap.gg no seu próximo /reload",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "Seus escaneamentos ficam neste computador. O GoldCap Companion os compartilha com o goldcap.gg e traz de volta os preços de todos.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "O GoldCap Companion compartilha seus escaneamentos com o goldcap.gg após cada /reload e traz de volta os preços de todos.",
  ["You opened %s: its first %s prices are yours."] =
    "Você abriu %s: os primeiros %s preços são seus.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "Seu escaneamento atualizou %s preços em %s. %s deles ninguém mais tinha nas últimas 24 horas.",
  ["Your scan updated %s prices on %s."] =
    "Seu escaneamento atualizou %s preços em %s.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d de %d com custo",
  ["%d sales, after the cut"] = "%d vendas, após a taxa",
  ["1 sale, after the cut"] = "1 venda, após a taxa",
  ["set cost"] = "definir custo",
  ["RECEIPT"] = "RECIBO",
  ["AGAINST TODAY'S MARKET"] = "CONTRA O MERCADO DE HOJE",
  ["FINISH THIS SALE"] = "CONCLUIR ESTA VENDA",
  ["%d sold at %s"] = "%d vendidos a %s",
  ["Auction house"] = "Casa de leilões",
  ["Auction house, 5%"] = "Casa de leilões, 5%",
  ["%d%% above"] = "%d%% acima",
  ["%d%% under"] = "%d%% abaixo",
  ["at the market"] = "pelo preço de mercado",
  ["you %s"] = "você %s",
  ["Paid each"] = "Pago por unidade",
  ["SAVE"] = "SALVAR",
  ["%d MORE IN BAGS · SELL"] = "MAIS %d NAS BOLSAS · SELL",
  ["1 MORE IN BAGS · SELL"] = "MAIS 1 NAS BOLSAS · SELL",
  ["sold today at %s"] = "vendido hoje às %s",
  ["sold %s at %s"] = "vendido em %s às %s",
  ["sold, the money is in your mail"] = "vendido, o dinheiro está no correio",
  ["This sale could not be matched to its stock."] = "Não foi possível ligar esta venda ao seu estoque.",
  ["%d DAYS"] = "%d DIAS",
  ["TODAY"] = "HOJE",
  ["YESTERDAY"] = "ONTEM",
  ["SUN"] = "DOM",
  ["MON"] = "SEG",
  ["TUE"] = "TER",
  ["WED"] = "QUA",
  ["THU"] = "QUI",
  ["FRI"] = "SEX",
  ["SAT"] = "SÁB",
  ["YOU GOT"] = "RECEBIDO",
  ["%d here · all on goldcap.gg"] = "%d aqui · todas no goldcap.gg",
  ["cost known for %d of %d"] = "custo conhecido em %d de %d",
  ["%s of %s"] = "%s de %s",
  ["%s · gold %s, bags %s"] = "%s · ouro %s, bolsas %s",
  ["set the riding cost: %s"] = "defina o custo da montaria: %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d DIAS",
  ["profit · synced %s ago"] = "lucro · sincronizado há %s",
  ["after the AH cut · synced %s ago"] = "após a taxa · sincronizado há %s",
  ["BEST SALE"] = "MELHOR VENDA",
  ["%s profit"] = "%s de lucro",
  ["no sale with a known profit yet"] = "ainda nenhuma venda com lucro conhecido",
  ["OPEN SELL"] = "ABRIR SELL",
  ["Find an item"] = "Buscar um item",
  ["JUST SOLD"] = "RECÉM-VENDIDO",
  ["reaches goldcap.gg on /reload or logout"] = "chega ao goldcap.gg com /reload ou ao sair",
  ["ON GOLDCAP.GG"] = "NO GOLDCAP.GG",
  ["latest %d of %d · the rest on goldcap.gg"] = "últimas %d de %d · o resto no goldcap.gg",
  ["last %d days"] = "últimos %d dias",
  ["%d sales · %s"] = "%d vendas · %s",
  ["1 sale · %s"] = "1 venda · %s",
  ["You got"] = "Você recebeu",
  ["You paid (%s)"] = "Você pagou (%s)",
  ["%s each"] = "%s cada",
  ["Sniper"] = "Sniper",
  ["BUY list"] = "lista do BUY",
  ["set by you"] = "informado por você",
  ["the auction house"] = "a casa de leilões",
  ["crafted"] = "fabricado",
  ["The profit is worked out once the money arrives."] = "O lucro é calculado quando o dinheiro chegar.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "O GoldCap nunca viu esta compra, então não há lucro para mostrar. Informe quanto custou em SELL.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "Suas vendas aparecem aqui quando você abrir uma caixa de correio com o GoldCap carregado.",
  ["List something in SELL first."] = "Primeiro anuncie algo em SELL.",
  ["No sales match “%s” today."] = "Nenhuma venda corresponde a “%s” hoje.",
  ["No sales match “%s” in these %d days."] = "Nenhuma venda corresponde a “%s” nestes %d dias.",
  ["No sales today."] = "Nenhuma venda hoje.",
  ["No sales in these %d days."] = "Nenhuma venda nestes %d dias.",
  ["▲%d%% over the alert target"] = "▲%d%% acima do alvo do alerta",
  ["▲%d%% over usual"] = "▲%d%% acima do normal",
  ["▲%d%% over your cap"] = "▲%d%% acima do seu teto",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap: a recompensa na moldura dourada é a que vale mais na casa de leilões (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "1 item nas suas bolsas vale mais na casa de leilões (+%s). Guarde-o para o leilão.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "%d itens nas suas bolsas valem mais na casa de leilões (+%s). Guarde-os para o leilão.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "COMPRAR UM · %s",
  ["not enough gold"] = "ouro insuficiente",
  ["set a cap first"] = "defina um teto primeiro",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d lotes",
  ["%s · 1 lot"] = "%s · 1 lote",
  ["%s · over your cap"] = "%s · acima do seu teto",
  ["no cap for this item. Right-click the line to set one"] =
    "este item não tem teto. Clique com o botão direito na linha para definir um",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "COMPRAR %d · %s",
  ["BUY · %s"] = "COMPRAR · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "Item não encontrado. Shift+clique nele ou digite o ID dele.",
  ["Item to add"] = "Item a adicionar",
  ["Make a list once, buy it here at or under your price."] =
    "Monte uma lista uma vez e compre aqui pelo seu preço ou menos.",
  ["Remove from the list"] = "Tirar da lista",
  ["or plan a whole profession on goldcap.gg"] = "ou planeje uma profissão inteira no goldcap.gg",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "OCULTAR DETALHES ▲",
  ["SHOW DETAILS ▼"] = "MOSTRAR DETALHES ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] =
    "plano atualizado no goldcap.gg · +%d -%d linhas",
  ["~ goldcap.gg market value, no live quote yet"] =
    "~ valor de mercado do goldcap.gg, ainda sem cotação ao vivo",
  ["→ needs price"] = "→ falta preço",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "O jogo ainda não carregou %d itens, que ficaram de fora. Exporte de novo daqui a pouco.",
  ["%s and %d more"] = "%s e mais %d",
  ["+ New"] = "+ Nova",
  ["Add to favourites"] = "Adicionar aos favoritos",
  ["Added %d items to %s."] = "%d itens adicionados a %s.",
  ["%s (%d versions)"] = "%s (%d versões)",
  ["Added %d× %s to %s."] = "%d× %s adicionado a %s.",
  ["Added %d× %s to a new list, %s."] = "%d× %s adicionado a uma nova lista, %s.",
  ["Copy as a TSM item list"] = "Copiar como lista de itens do TSM",
  ["Copy for Auctionator"] = "Copiar para o Auctionator",
  ["Delete"] = "Excluir",
  ["Delete %s? This cannot be undone."] = "Excluir %s? Isso não pode ser desfeito.",
  ["Delete this list…"] = "Excluir esta lista…",
  ["Export"] = "Exportar",
  ["From goldcap.gg: rename or remove it there"] = "Do goldcap.gg: renomeie ou remova lá",
  ["GoldCap: Import a list"] = "GoldCap: Importar uma lista",
  ["Import a list…"] = "Importar uma lista…",
  ["One list per subgroup"] = "Uma lista por subgrupo",
  ["Import into this list…"] = "Importar para esta lista…",
  ["Imported %s with %d items."] = "%s importada com %d itens.",
  ["List %d"] = "Lista %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "As listas vêm do goldcap.gg pelo Companion, ou crie uma aqui com + Nova.",
  ["Lists: click to switch, make, import or export one"] =
    "Listas: clique para trocar, criar, importar ou exportar uma",
  ["Move down"] = "Mover para baixo",
  ["Move up"] = "Mover para cima",
  ["Name this list"] = "Nome da lista",
  ["New list"] = "Nova lista",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "Cole uma lista do goldcap.gg, TSM ou Auctionator e clique em Importar.",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "Cole uma lista do goldcap.gg, TSM ou Auctionator e clique em Importar. Os itens dela vão para %s.",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Pressione Ctrl+C para copiar e depois importe na guia Comprar do Auctionator.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] =
    "Pressione Ctrl+C para copiar e depois importe em um grupo do TSM.",
  ["Remove from favourites"] = "Remover dos favoritos",
  ["Rename…"] = "Renomear…",
  ["Save"] = "Salvar",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "O jogo não conseguiu identificar estes itens: %s. Em vez disso, use Shift+clique para colocá-los na caixa de itens.",
  ["There are no items in this list."] = "Esta lista não tem itens.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "Esta é a exportação compactada de grupo do TSM, que só o TSM consegue abrir. Cole em goldcap.gg/list, clique lá em “Copiar como grupo do TSM” e cole o resultado aqui.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "O GoldCap não consegue ler esta lista. Cole uma lista do goldcap.gg, TSM ou Auctionator.",
  ["in game"] = "no jogo",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "Os reagentes de vendedor da lista. Pressione Ctrl+C para copiar a lista.",
  ["Vendor list"] = "Lista do vendedor",
  ["run imported: %s (%d lines)"] = "lista importada: %s (%d linhas)",
  ["the run string is not valid"] = "o texto da lista não é válido",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "próxima compra: %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "Adicionar",
  ["Added %d items to a new list, %s."] = "%d itens adicionados a uma nova lista, %s.",
  ["Clear"] = "Limpar",
  ["Could not read: %s."] = "Não foi possível ler: %s.",
  ["Items to add: %d (%s)"] = "A adicionar: %d (%s)",
  ["Recent:"] = "Recentes:",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "Shift+clique em itens, digite um nome ou um ID de item com x e a quantidade: 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "DISPONÍVEIS",
  ["Back to %s"] = "Voltar para %s",
  ["Click to buy it here. Right-click to add it to a list."] =
    "Clique para comprar aqui. Clique com o botão direito para adicionar a uma lista.",
  ["Close search"] = "Fechar busca",
  ["How many"] = "Quantos",
  ["Loading more results…"] = "Carregando mais resultados…",
  ["More results"] = "Mais resultados",
  ["Nothing on sale for “%s”."] = "Nada à venda para “%s”.",
  ["On sale for “%s”: %d"] = "À venda para “%s”: %d",
  ["Open the auction house to search what's on sale."] =
    "Abra a casa de leilões para buscar o que está à venda.",
  ["PRICE FROM"] = "A PARTIR DE",
  ["Search again"] = "Buscar de novo",
  ["Searching the auction house for “%s”…"] = "Buscando “%s” na casa de leilões…",
  ["The auction house did not answer. Search again."] =
    "A casa de leilões não respondeu. Busque de novo.",
  ["Waiting for the auction house…"] = "Esperando a casa de leilões…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "esta receita transforma um ingrediente em vários itens diferentes (prospecção, trituração, moagem), então ela não tem custo",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d: nenhuma compra encontrada, nem aqui nem nos seus outros personagens",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d: só %d deles foram comprados, o resto não tem preço",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d: obtido por prospecção, trituração ou moagem, não comprado",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d: comprado em variantes diferentes, então não está claro qual foi usada",
  ["%s: %d at the vendor price, %s each"] =
    "%s: %d pelo preço do vendedor, %s cada",
  ["%s: priced from another character's purchases"] =
    "%s: avaliado pelas compras de outro personagem",
  ["%s: %d at the market price, %s each"] =
    "%s: %d ao preço de mercado, %s cada",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "Parte deste custo é uma estimativa: os reagentes que você não comprou são contados pelo preço atual na casa de leilões",
  ["Vendor"] =
    "Vendedor",
  ["SELLING %d"] = "VENDENDO %d",
  ["NOT SELLING %d"] = "NÃO VENDENDO %d",
  ["POST lists these"] = "ANUNCIAR anuncia estes",
  ["Tick one to have POST list it."] = "Marque um para que ANUNCIAR o anuncie.",
  ["Selling"] = "Vendendo",
  ["Not selling"] = "Não vendendo",
  ["POST lists it, and so does the key for posting the next item."] = "ANUNCIAR anuncia este item, assim como a tecla para anunciar o próximo.",
  ["POST passes it by. Click the item to post it from the bar below."] = "ANUNCIAR pula este item. Clique no item para anunciá-lo pela barra abaixo.",
  ["Marked for you: you bought it on DEALS."] = "Marcado para você: você comprou em DEALS.",
  ["Click to change."] = "Clique para mudar.",
  ["Done for this visit"] = "Feito nesta visita",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "ANUNCIAR pula este item até você fechar a casa de leilões. Clique para que ANUNCIAR volte a anunciá-lo.",
  ["Mark what to sell with the circle"] = "Marque com o círculo o que quer vender",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "Quanto rende tudo o que ANUNCIAR anuncia se vender a estes preços, depois da taxa de 5% da casa de leilões.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "Quanto rendem seus leilões se todos venderem, depois da taxa de 5% da casa de leilões.",
  ["HOW MANY"] = "QUANTIDADE",
  ["MAX"] = "MÁX.",
  ["skipped"] = "pulado",
  ["posted"] = "anunciado",
  ["POST"] = "ANUNCIAR",
  ["SKIP"] = "PULAR",
  ["then %s"] = "depois %s",
  ["need %d"] = "precisa %d",
  ["need %d · have %d"] = "precisa %d · tem %d",
  ["cap %s"] = "teto %s",
  ["no cap"] = "sem teto",
  ["%s under your cap"] = "%s abaixo do teto",
  ["at your cap"] = "bem no teto",
  ["for %d"] = "por %d",
  ["goes into %s"] = "para %s",
  ["market price"] = "preço de mercado",
  ["craft %d× (%d per craft)"] = "fabricar %d× (%d por fabricação)",
  ["%s spent"] = "%s gasto",
  ["No list yet"] = "Ainda sem lista",
  ["Add to %s"] = "Adicionar a %s",
  ["Add to a new list"] = "Adicionar a uma nova lista",
  ["Add %d to a list"] = "Adicionar %d a uma lista",
  ["Checking %d gear, pets and recipes…"] = "Verificando equipamentos, mascotes e receitas (%d)…",
  ["Deals appear here as the auction house answers."] = "As ofertas aparecem aqui conforme a casa de leilões responde.",
  ["checking items %d of %d"] = "verificando itens %d de %d",
  ["deals %s · watching %d items"] = "oportunidades %s · vigiando %d itens",
  ["Flips"] = "Revenda",
  ["Rare finds"] = "Achados raros",
  ["No flips on this realm right now"] = "Nada para revender neste reino agora",
  ["No rare finds on this realm right now"] = "Nenhum achado raro neste reino agora",
  ["Nothing here you lack"] = "Aqui não falta nada para você",
  ["Only what I lack"] = "Só o que me falta",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "Mostra só o que sua conta ainda não coletou: aparências, mascotes, brinquedos e montarias, e receitas que este personagem não conhece.",
  ["Not collected"] = "Não coletado",
  ["Not known by this character"] = "Este personagem não conhece",
  ["Appearance known"] = "Aparência conhecida",
  ["Cheapest of %d realms"] = "O mais barato de %d reinos",
  ["Among the cheapest 10%% of %d realms"] = "Entre os 10%% mais baratos de %d reinos",
  ["Cheaper than 3 in 4 of %d realms"] = "Mais barato que 3 de cada 4 de %d reinos",
  ["Sold %d times in 30 days"] = "Vendido %d vezes em 30 dias",
  ["Sold once in 30 days"] = "Vendido uma vez em 30 dias",
  ["last for %s %s"] = "a última por %s %s",
  ["%d days ago"] = "há %d dias",
  ["1 day ago"] = "há 1 dia",
  ["%d hours ago"] = "há %d horas",
  ["1 hour ago"] = "há 1 hora",
  ["less than an hour ago"] = "há menos de uma hora",
  ["No sale seen in 30 days"] = "Nenhuma venda vista em 30 dias",
  ["Sold %d times in 7 days on %d realms"] = "Vendido %d vezes em 7 dias em %d reinos",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "Achado raro: vende pouco, então o GoldCap não dá preço a ele",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "Boas-vindas ao GoldCap",
  ["Your GoldCap prices"] = "Seus preços do GoldCap",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "O GoldCap mostra os preços dele no tooltip dos itens. Na casa de leilões, a aba GoldCap tem:",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "Encontra itens anunciados abaixo do que costumam vender e confere cada um antes de você comprar.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "Encontra itens anunciados abaixo do que um vendedor paga, ou muito abaixo do preço habitual.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "Dá preço a tudo que está nas suas bolsas. ANUNCIAR anuncia, um item por clique.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "O que você vendeu e o lucro de cada venda cujo preço de compra o GoldCap conhece.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "Listas de compras para profissões: compra cada item até o preço que você definir.",
  ["No prices for your region yet"] = "Ainda não há preços para a sua região",
  ["Only the prices GoldCap came with, from %s ago"] = "Só os preços que vieram com o GoldCap, de %s atrás",
  ["Fresh prices from the Companion, %s ago"] = "Preços recentes do Companion, há %s",
  ["The Companion last sent prices %s ago"] = "O Companion enviou preços pela última vez há %s",
  ["You pasted these prices %s ago"] = "Você colou estes preços há %s",
  ["The Companion's prices could not be read"] = "Não foi possível ler os preços do Companion",
  ["Everyone's prices are in, from %s ago"] = "Os preços de todos os jogadores chegaram, de %s atrás",
  ["The GoldCap Companion brought another auction house's prices."] =
    "O GoldCap Companion trouxe os preços de outra casa de leilões.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "Para ter os desta, deixe uma varredura terminar aqui, digite /reload, espere uns dez segundos e digite /reload de novo.",
  ["No prices from other players for this auction house yet"] =
    "Ainda não há preços de outros jogadores para esta casa de leilões",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "Não há preços recentes do seu reino, então o DEALS não encontra ofertas. O GoldCap Companion traz os preços e os mantém atualizados: %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "Os preços que você colou têm %s. O GoldCap Companion busca preços recentes a cada 30 minutos e traz seus grupos do goldcap.gg: %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "O GoldCap Companion não envia preços há %s. Confira se ele está em execução, o ícone fica ao lado do relógio: %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Não foi possível ler o que o Companion gravou. Atualize o GoldCap e o GoldCap Companion: %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "O GoldCap Companion soma às suas varreduras as de todos os jogadores do GoldCap nesta casa de leilões, para mais itens com preço e preços mais recentes: %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "Ainda não há preços de outros jogadores para esta casa de leilões. Se o GoldCap Companion não estiver em execução, abra-o: %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "Ninguém compartilha uma varredura desta casa de leilões há %s",
  ["Prices from your own scans only"] = "Preços só das suas próprias varreduras",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "Estes preços vieram com o GoldCap e só mudam quando o próprio GoldCap é atualizado. O DEALS precisa de preços recentes do seu reino para achar algo, então até lá ele não encontra nenhuma oferta.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "O GoldCap não veio com preços para a sua região, então o DEALS não encontra ofertas até o GoldCap Companion trazê-los.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "Preços novos chegam ao GoldCap sempre que você entra no jogo ou digita /reload.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "O DEALS e todos os preços seguem o que foi enviado por último. Confira se o GoldCap Companion está em execução (o ícone fica ao lado do relógio) e digite /reload.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Um texto colado fica desatualizado em um dia. O GoldCap Companion busca preços recentes para você a cada 30 minutos.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "Com preços tão antigos, o DEALS pode mostrar ofertas que não existem mais. O GoldCap Companion busca preços recentes para você a cada 30 minutos.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "O GoldCap não conseguiu ler o que o Companion gravou (%s). Atualize o GoldCap e o GoldCap Companion e digite /reload.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "Suas próprias varreduras e as de todos os outros jogadores do GoldCap são combinadas: para cada item, vale o preço mais recente.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "Suas próprias varreduras continuam funcionando. Confira se o GoldCap Companion está em execução (o ícone fica ao lado do relógio) e digite /reload.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "Enquanto isso, suas próprias varreduras funcionam. Se o GoldCap Companion não estiver em execução, abra-o e digite /reload.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "O GoldCap Companion está em execução e traz cada varredura desta casa de leilões que os jogadores do GoldCap compartilham, mas nenhuma chegou recentemente. Suas próprias varreduras continuam funcionando.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "O GoldCap só conhece o que as suas próprias varreduras desta casa de leilões encontraram. Com o GoldCap Companion você também recebe as varreduras de todos os jogadores do GoldCap daqui: mais itens com preço e preços mais recentes.",
  ["Get GoldCap Companion"] = "Baixar o GoldCap Companion",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "Um app pequeno e gratuito para Windows, macOS e Linux. Ele busca os preços do seu reino a cada 30 minutos, sem precisar de conta. O código é aberto no GitHub.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "Um app pequeno e gratuito para Windows, macOS e Linux. A cada 30 minutos ele traz os preços que cada jogador do GoldCap varreu na sua casa de leilões, sem precisar de conta. O código é aberto no GitHub.",
  ["1. Copy this link (%s) and open it in your browser:"] = "1. Copie este link (%s) e abra no navegador:",
  ["2. Install GoldCap Companion and start it."] = "2. Instale o GoldCap Companion e abra-o.",
  ["3. Back in the game, type /reload."] = "3. De volta ao jogo, digite /reload.",
  ["Not installed on this computer? It is here:"] = "Não está instalado neste computador? Ele está aqui:",
  ["The latest version is here:"] = "A versão mais recente está aqui:",
  ["/gc companion opens this window again."] = "/gc companion abre esta janela de novo.",
  ["Got it"] = "Entendi",
  ["Don't remind me"] = "Não lembrar mais",
  ["sells within a day"] = "vende em menos de um dia",
  ["sells in about 1 day"] = "vende em cerca de 1 dia",
  ["sells in about %d days"] = "vende em cerca de %d dias",
  ["Sell here for %s, %s"] = "Venda aqui por %s, %s",
  ["Sell on %s for %s, %s"] = "Venda em %s por %s, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "Paga mais em %s, onde você não tem personagem: %s, %s",
  ["Among the 5 cheapest of %d realms"] = "Entre os 5 mais baratos de %d reinos",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "O preço foi conferido com o que isso vendeu na região. Onde vende melhor está abaixo.",
  ["Sell on"] = "Vender em",
  ["Cheapest realms"] = "Reinos baratos",
  ["Better on"] = "Melhor em",
  ["under a day"] = "menos de um dia",
  ["about 1 day"] = "cerca de 1 dia",
  ["about %d days"] = "cerca de %d dias",
  ["top 5 of %d"] = "top 5 de %d",
  ["this realm"] = "este reino",
  ["Put in the Warband Bank"] = "Guardar no banco do bando de guerra",
  ["Take out to sell here"] = "Retirar para vender aqui",
  ["Can't be sold"] = "Não pode ser vendido",
  ["Warbound until equipped: the auction house refuses it"] = "Vinculado ao bando de guerra até ser equipado: a casa de leilões recusa",
  ["here: %s, %s"] = "aqui: %s, %s",
  ["for %s: %s, %s"] = "para %s: %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "Depois entre com um personagem daquele reino e abra um banco: o GoldCap mostra o que retirar.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "Depois anuncie pela aba Vender do GoldCap na casa de leilões.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "No banco: quais revendas guardar no banco do bando de guerra para outro dos seus reinos e quais retirar e vender aqui. /gc route mostra em qualquer lugar.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "Onde cada revenda vende vem com os dados de região do Companion: ainda não há nada.",
  ["Nothing in your bags sells notably better on another of your realms."] = "Nada nas suas bolsas vende bem melhor em outro dos seus reinos.",
  ["What to take out of the Warband Bank shows at a bank."] = "O que retirar do banco do bando de guerra aparece num banco.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "GRUPO",
  ["Listed at or under the deal price of a group you follow (%s)"] = "Anunciado no preço de oferta de um grupo que você segue ou abaixo (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "1 por vez",
  ["all you have"] = "tudo o que você tem",
  ["%d h"] = "%d h",
  ["not under %d%% of usual"] = "não abaixo de %d%% do preço habitual",
  ["not under the cost to craft"] = "não abaixo do custo de fabricação",
  ["%d%% cheaper each time it comes back"] = "%d%% mais barato cada vez que volta",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "Grupo que você segue: %s",
  ["Marked for you: it is in a group you follow."] = "Marcado para você: está em um grupo que você segue.",
  ["under group floor"] = "abaixo do piso do grupo",
  ["the market is under your group's floor. Type a price to post anyway"] = "o mercado está abaixo do piso do seu grupo. Digite um preço para anunciar mesmo assim",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "diferença pequena",
  ["relisting would go under your group's floor. Hold"] = "reanunciar ficaria abaixo do piso do seu grupo. Segure",
  ["undercut by less than your cancel setting. Hold"] = "diferença menor que sua configuração de cancelamento. Segure",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "Cancelar %d lotes? Você perde %s em depósitos. Um clique por lote, primeiro em CONFIRMAR.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "Cancelar %d lotes? Um clique por lote, primeiro em CONFIRMAR.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "Cancelar 1 lote? Você perde o depósito de %s. Clique em CONFIRMAR.",
  ["Cancel 1 lot? Press CONFIRM."] = "Cancelar 1 lote? Clique em CONFIRMAR.",
  ["CANCEL NEXT (%d)"] = "CANCELAR PRÓXIMO (%d)",
  ["Press again to cancel the next lot"] = "Clique de novo para cancelar o próximo lote",
  ["Stopped: 20 seconds without a press"] = "Parado: 20 segundos sem clicar",
  ["Stop"] = "Parar",
  ["Forget kept items"] = "Esquecer itens mantidos",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "Vender ao vendedor lista itens não vinculados pelos quais um vendedor paga tanto quanto a casa de leilões após a sua comissão, julgados apenas por um preço da casa de leilões das últimas 24 horas, nunca pelos preços que vêm com o addon. Os itens cinza ficam com o botão de vender lixo da própria janela do vendedor.",
  ["Sell to vendor"] = "Vender ao vendedor",
  ["Sell %d for %s"] = "Vender %d por %s",
  ["%d more after this"] = "%d a mais depois desta",
  ["Right click a line to keep that item."] = "Clique com o botão direito em uma linha para manter esse item.",
  ["Never sell this"] = "Nunca vender",
  ["The game sells one stack per press here."] = "O jogo vende aqui uma pilha por clique.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "%d pilhas vendidas por %s. A recompra guarda as 12 últimas vendas.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "1 pilha vendida por %s. A recompra guarda as 12 últimas vendas.",
  ["Reagents cost %s"] = "Os reagentes custam %s",
  ["One craft sells for %s after the auction house cut"] = "Uma fabricação vende por %s após a taxa da casa de leilões",
  ["Profit %s"] = "Lucro %s",
  ["No GoldCap price for %s"] = "Sem preço do GoldCap para %s",
  ["Worth crafting"] = "Vale a pena fabricar",
  ["Sells about %s a day"] = "Vende cerca de %s vezes por dia",
  ["Slow seller"] = "Vende devagar",
  ["Reagents for one craft"] = "Reagentes para uma criação",
  ["Sold a day on your auction house"] = "Vendidos por dia na sua casa de leilões",
  ["under one"] = "menos de um",
  ["Profit a day if you sold them all"] = "Lucro por dia se você vender todos",
  ["up to %s"] = "até %s",
  ["Deposit to post one"] = "Depósito para anunciar um",
  ["%s, back when it sells"] = "%s, devolvido na venda",
  ["Click to open the recipe. Right-click to queue it."] = "Clique para abrir a receita. Clique direito para pôr na fila.",
  ["Not learned yet. Click to see the recipe."] = "Ainda não aprendida. Clique para ver a receita.",
  ["Unlearned recipes too"] = "Receitas não aprendidas também",
  ["Not learned"] = "Não aprendida",
  ["The profession window's own filter hides recipes you have not learned."] = "O filtro da janela de profissão oculta as receitas que você não aprendeu.",
  ["Best profit a craft"] = "Melhor lucro por fabricação",
  ["reagents at their cheapest quality"] = "reagentes na qualidade mais barata",
  ["Costs %s, sells for %s"] = "Custa %s, vende por %s",
  ["%d a craft. Costs %s, sells for %s"] = "%d por fabricação. Custa %s, vende por %s",
  ["about %s a day"] = "cerca de %s por dia",
  ["Add one craft to the queue"] = "Adicionar uma fabricação à fila",
  ["Hide this panel"] = "Ocultar este painel",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "O botão do GoldCap na borda da janela o traz de volta. CONFIGURAÇÕES, EXIBIÇÃO desliga os dois.",
  ["Note at vendors"] = "Nota nos vendedores",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "Mostrar o painel do GoldCap: Vale a pena fabricar e a fila de fabricação.",
  ["1 more recipe makes no profit now."] = "Mais 1 receita não dá lucro agora.",
  ["%d more recipes make no profit now."] = "Mais %d receitas não dão lucro agora.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "1 receita não tem preço do GoldCap para um reagente ou para o que fabrica.",
  ["%d have no GoldCap price for a reagent or what they make."] = "%d receitas não têm preço do GoldCap para um reagente ou para o que fabricam.",
  ["No recipe here has a GoldCap price yet"] = "Nenhuma receita aqui tem preço do GoldCap ainda",
  ["No recipe here makes a profit now"] = "Nenhuma receita aqui dá lucro agora",
  ["This recipe"] = "Esta receita",
  ["In queue: %d"] = "Na fila: %d",
  ["Restock to %d"] = "Repor até %d",
  ["Reagents"] = "Reagentes",
  ["Sells for, after cut"] = "Venda após a taxa",
  ["Profit a craft"] = "Lucro por fabricação",
  ["Add to queue"] = "Adicionar à fila",
  ["Restock to"] = "Repor até",
  ["How many crafts of %s?"] = "Quantas vezes fabricar %s?",
  ["Restock %s to how many? 0 takes it off the queue."] = "Repor %s até quantos? 0 tira da fila.",
  ["Type a whole number"] = "Digite um número inteiro",
  ["Queue"] = "Fila",
  ["%d to craft"] = "%d a fabricar",
  ["%d to craft. Reagents for %d now"] = "%d a fabricar. Reagentes para %d agora",
  ["Restock to %d: you hold %d, %d crafts"] = "Repor até %d: você tem %d, %d fabricações",
  ["Restock to %d: you hold %d, 1 craft"] = "Repor até %d: você tem %d, 1 fabricação",
  ["%d crafted, %d to go"] = "%d produzidos, faltam %d",
  ["Crafting %d one after another. Moving stops it."] = "Produzindo %d, um após o outro. Mover-se interrompe.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "Leilões ainda não contados: abra a aba Vender do GoldCap na casa de leilões",
  ["Remove from queue"] = "Tirar da fila",
  ["The queue is empty. Add a recipe from This recipe."] = "A fila está vazia. Adicione uma receita em “Esta receita”.",
  ["Missing"] = "Faltando",
  ["about %s to buy"] = "cerca de %s para comprar",
  ["%d have no price yet"] = "%d ainda não têm preço",
  ["1 has no price yet"] = "1 ainda não tem preço",
  ["%d in your mailbox"] = "%d na sua caixa de correio",
  ["about %s"] = "cerca de %s",
  ["%s is not sold on the auction house"] = "%s não é vendido na casa de leilões",
  ["Nothing is missing for the queue"] = "Não falta nada para a fila",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "Nada a comprar. Pegue o que está na sua caixa de correio antes de produzir.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "Alguns reagentes estão na sua caixa de correio. Retire-os antes de produzir.",
  ["Make a BUY list"] = "Criar lista do BUY",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "A aba BUY da casa de leilões compra o que falta, e a lista acompanha a fila.",
  ["Craft queue"] = "Fila de fabricação",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "A lista do BUY %s está pronta na aba BUY da casa de leilões",
  ["Currency %d"] = "Moeda %d",
  ["%d in bags, %d in the Warband Bank"] = "%d nas bolsas, %d no banco do bando de guerra",
  ["Keep in bags: %d of each"] = "Manter nas bolsas: %d de cada",
  ["How many of each item in %s to keep in your bags?"] = "Quantos de cada item de %s manter nas bolsas?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "Fica nas bolsas: %s ×%d, ainda pode ser reembolsado",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "Fica nas bolsas: %s ×%d, o banco do bando de guerra não aceita",
  ["%d in bags, %d in your bank"] = "%d nas bolsas, %d no seu banco",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "Fica nas bolsas: %s ×%d, seu banco não aceita",
  ["None of your groups' items are in your bags or this bank."] = "Nenhum item dos seus grupos está nas suas bolsas ou neste banco.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "Nenhum item dos seus grupos está nas suas bolsas ou neste banco. Há alguns em %s: escolha-o no alto.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "Você ainda não segue nenhum grupo. Siga alguns no goldcap.gg, em Grupos, e o GoldCap Companion os traz para cá: o que cada um tem nas suas bolsas e neste banco, para guardar ou retirar com um clique.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "Tesouro",
  ["Bags %d free"] = "Bolsas: %d livres",
  ["Bank %d free"] = "Banco: %d livres",
  ["Your groups"] = "Seus grupos",
  ["bags"] = "bolsas",
  ["bank"] = "banco",
  ["Store all"] = "Guardar tudo",
  ["Take all out"] = "Retirar tudo",
  ["Store"] = "Guardar",
  ["Take out"] = "Retirar",
  ["%s ×%d (%d left)"] = "%s ×%d (faltam %d)",
  ["Nothing to move"] = "Nada a mover",
  ["Gather"] = "Coleta",
  ["Craft"] = "Produção",
  ["Flip"] = "Revenda",
  ["Stock"] = "Estoque",
  ["%d groups"] = "%d grupos",
  ["%d more groups have nothing to move at this bank"] = "Mais %d grupos não têm nada a mover neste banco",
  ["1 more group has nothing to move at this bank"] = "Mais 1 grupo não tem nada a mover neste banco",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "A mover %d",
  ["All %d"] = "Todos %d",
  ["By value"] = "Por valor",
  ["By name"] = "Por nome",
  ["No group or item matches your search."] = "Nenhum grupo ou item corresponde à sua busca.",
  ["%d groups selected"] = "%d grupos selecionados",
  ["1 group selected"] = "1 grupo selecionado",
  ["Clear the selection"] = "Limpar a seleção",
  ["Moving to %s"] = "Movendo para o %s",
  ["Moving to your bags"] = "Movendo para as bolsas",
  ["Tick groups to move several at once"] = "Marque grupos para mover vários de uma vez",
  ["Worth about %s"] = "Valem cerca de %s",
  ["Stop moving"] = "Parar de mover",
  ["%d stacks into %s"] = "%d pilhas para o %s",
  ["1 stack into %s"] = "1 pilha para o %s",
  ["%d stacks into your bags"] = "%d pilhas para as bolsas",
  ["1 stack into your bags"] = "1 pilha para as bolsas",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", %d ocultos",
  ["Ready now"] = "Pronto agora",
  ["Prices are up"] = "Preços em alta",
  ["For your crafts"] = "Para suas fabricações",
  ["Put away"] = "Guardar o resto",
  ["%d items sell above your usual price"] = "%d itens vendem acima do seu preço habitual",
  ["1 item sells above your usual price"] = "1 item vende acima do seu preço habitual",
  ["Nothing sells above your usual price now"] = "Nada vende acima do seu preço habitual agora",
  ["Reagents for the %d crafts in your queue"] = "Reagentes para as %d fabricações da sua fila",
  ["Reagents for the craft in your queue"] = "Reagentes para a fabricação da sua fila",
  ["Your craft queue is empty"] = "Sua fila de fabricação está vazia",
  ["What you are not selling now, keeping what each group keeps"] = "O que você não está vendendo agora; o que cada grupo mantém fica nas bolsas",
  ["Take out %s"] = "Retirar %s",
  ["Take out %d stacks"] = "Retirar %d pilhas",
  ["Take out 1 stack"] = "Retirar 1 pilha",
  ["Store %d stacks"] = "Guardar %d pilhas",
  ["Store 1 stack"] = "Guardar 1 pilha",
  ["%d stacks"] = "%d pilhas",
  ["1 stack"] = "1 pilha",
  ["and %d more"] = "e mais %d",
  ["These sell above the usual price you set for their group."] = "Estes vendem acima do preço habitual que você definiu para o grupo deles.",
  ["Price per unit: now / usual"] = "Preço por unidade: agora / habitual",
  ["Takes them out to your bags, ready for the Sell tab."] = "Retira para as suas bolsas, prontos para a aba Vender.",
  ["What your craft queue needs that your bags lack, from this bank."] = "O que sua fila de fabricação precisa e falta nas suas bolsas, deste banco.",
  ["Per reagent: need / in bags / taken"] = "Por reagente: necessário / nas bolsas / retirado",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "Deixa de fora o que vende acima do preço habitual e o que sua fila de fabricação precisa.",
  ["Carry to another realm"] = "Levar para outro reino",
  ["Put in"] = "Guardar",
  ["Make room"] = "Abrir espaço",
  ["Put back"] = "Devolver",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "Move para o %s cada pilha das suas bolsas que ele aceita, exceto a pedra de regresso, e lembra o que foi para Devolver.",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "Pega de volta do %s o que Abrir espaço colocou lá. Vai para onde as bolsas tiverem espaço, não para os espaços antigos.",
  ["What Make room put away is in %s: switch to it to put it back."] = "O que Abrir espaço guardou está no %s: mude para ele para devolver.",
  ["Make room has put nothing away to bring back."] = "Abrir espaço não guardou nada para devolver.",
  ["Prices from the Companion, %s ago"] = "Preços do Companion, há %s",
  ["What Make room put away is still in %s: put it back first."] = "O que Abrir espaço guardou ainda está no %s: devolva primeiro.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "Uma versão mais nova do GoldCap salvou o que Abrir espaço lembra: atualize o GoldCap para usar.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "O GoldCap ainda não sabe o nome e o reino deste personagem, então Abrir espaço não pode lembrar o que guarda.",
  ["GROUPS"] = "GRUPOS",
  ["ALL %d"] = "TODOS %d",
  ["MY GROUPS %d"] = "MEUS GRUPOS %d",
  ["MY GROUPS"] = "MEUS GRUPOS",
  ["Post goes through your groups only"] = "ANUNCIAR percorre só os seus grupos",
  ["Post goes through %s only"] = "ANUNCIAR percorre só %s",
  ["Nothing left in this group"] = "Não sobrou nada neste grupo",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "Tudo deste grupo que estava nas suas bolsas foi anunciado. Escolha TODOS para ver o resto das bolsas.",
  ["Nothing of this group is listed"] = "Nada deste grupo está anunciado",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "Nenhum item deste grupo tem um leilão ativo. Escolha TODOS para ver todos os leilões.",
  ["Posting your groups: %d of %d done"] = "Anunciando seus grupos: %d de %d feitos",
  ["Posting %s: %d of %d done"] = "Anunciando %s: %d de %d feitos",
  ["your default from Settings"] = "seu padrão das Configurações",
  ["%s never posts under %s"] = "%s nunca é anunciado abaixo de %s",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "Todo item começa neste preço. O piso de um grupo continua valendo, e um preço abaixo do que você pagou continua em vermelho.",
  ["Sells here within a day"] = "Aqui vende em menos de um dia",
  ["Sells here in about 1 day"] = "Aqui vende em cerca de 1 dia",
  ["Sells here in about %d days"] = "Aqui vende em cerca de %d dias",
  ["Sells on %s within a day"] = "Em %s vende em menos de um dia",
  ["Sells on %s in about 1 day"] = "Em %s vende em cerca de 1 dia",
  ["Sells on %s in about %d days"] = "Em %s vende em cerca de %d dias",
  ["Sold once in 7 days"] = "Vendido uma vez em 7 dias",
  ["Sold %d times in 7 days"] = "Vendido %d vezes em 7 dias",
  ["after the 5% cut, if it sells at the region's price"] = "após a taxa de 5%, se vender pelo preço da região",
  ["a unit, at or under the group's price of %s"] = "por unidade, no preço do grupo de %s ou abaixo",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "De um grupo que você segue no goldcap.gg. Se revende, você decide.",
  ["Region price"] = "Preço da região",
  ["Group's price"] = "Preço do grupo",
  ["at or under the group's price. Click Buy to purchase"] = "no preço do grupo ou abaixo. Clique em Comprar para comprar",
  ["price checked a moment ago. Whether it sells is your call"] = "preço conferido agora há pouco. Se vende, é sua decisão",
  ["GoldCap is checking prices here"] = "O GoldCap está conferindo preços aqui",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "A casa de leilões mostra as buscas do GoldCap nesta lista, por isso ela muda sozinha. Para usar a lista você mesmo, faça uma busca, escolha uma categoria ou clique na estrela. O GoldCap deixa a lista com você até você clicar em AUTO ou VARRER.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "Nesta lista, o Auto continua conferindo os itens que acompanha, rodada após rodada. Mude para Mercadorias e ele volta a varrer o mercado de mercadorias.",
  ["Craft %d"] = "Produzir %d",
  ["Crafting"] = "Produzindo",
  ["Crafting %s now. Wait for it to finish."] = "Produzindo %s agora. Espere terminar.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "Produz %d agora, um após o outro, com os reagentes que a janela da profissão usaria. Mover-se interrompe.",
  ["Open %s to craft it here."] = "Abra %s para produzir aqui.",
  ["Open this recipe's profession to craft it here."] =
    "Abra a profissão desta receita para produzir aqui.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "Reagentes insuficientes para uma produção. Abaixo, em Faltando, veja o que conseguir.",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "Enviar para alts",
  ["Postage"] = "Postagem",
  ["Send all"] = "Enviar tudo",
  ["1 mail to 1 of your characters"] = "1 correio para 1 dos seus personagens",
  ["%d mails to 1 of your characters"] = "%d correios para 1 dos seus personagens",
  ["%d mails to %d of your characters"] = "%d correios para %d dos seus personagens",
  ["%s to %s"] = "%s para %s",
  ["%s to %s in one mail"] = "%s para %s em um correio",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s e %s",
  ["%s. %d stacks."] = "%s. %d pilhas.",
  ["%s. 1 stack."] = "%s. 1 pilha.",
  ["Sending 1 mail"] = "Enviando 1 correio",
  ["Sending %d mails"] = "Enviando %d correios",
  ["%s went to %s."] = "%s: enviado para %s.",
  ["%s went to %s in one mail."] = "%s: enviado para %s em um correio.",
  ["Sending %s to %s now."] = "Enviando %s para %s agora.",
  ["Mail %d of %d: %s to %s"] = "Correio %d de %d: %s para %s",
  ["%d sent"] = "Enviados: %d",
  ["Nothing to send now"] = "Nada para enviar agora",
  ["Follow groups on goldcap.gg to send them to your alts here."] =
    "Siga grupos no goldcap.gg para enviá-los aqui para seus alts.",
  ["Your groups have nothing in your bags beyond what they keep."] =
    "Seus grupos não têm nada nas bolsas além do que mantêm.",
  ["Your groups in your bags"] = "Seus grupos nas bolsas",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "Ouro nunca é enviado, e o que um grupo mantém fica nas bolsas. Itens vinculados também ficam. Cada correio leva até 12 pilhas, então um grupo grande vai em alguns correios.",
  ["Keep %d"] = "Manter %d",
  ["Who sells it?"] = "Quem vende?",
  ["This character"] = "Este personagem",
  ["Send"] = "Enviar",
  ["Send to %s? Press again"] = "Enviar para %s? Clique de novo",
  ["Sent"] = "Enviado",
  ["Sending"] = "Enviando",
  ["Next"] = "Próximo",
  ["Choose who it goes to, once. GoldCap remembers."] = "Escolha uma vez para quem vai. O GoldCap lembra.",
  ["This character sells them, so they stay."] = "Este personagem os vende, então ficam.",
  ["Nothing to send beyond what it keeps."] = "Nada para enviar além do que mantém.",
  ["Bound to you: a mail cannot take it."] = "Vinculado a você: um correio não pode levá-lo.",
  ["Can still be refunded: a mail would end that, so it stays."] =
    "Ainda pode ser reembolsado: um correio acabaria com isso, então fica.",
  ["Who sells %s?"] = "Quem vende %s?",
  ["Your characters on this realm"] = "Seus personagens neste reino",
  ["Type a name"] = "Digitar um nome",
  ["Nobody yet"] = "Ninguém ainda",
  ["gets %s"] = "recebe %s",
  ["seen today"] = "visto hoje",
  ["seen yesterday"] = "visto ontem",
  ["seen %d days ago"] = "visto há %d dias",
  ["Name or Name-Realm"] = "Nome ou Nome-Reino",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "Um nome que não é de um dos seus personagens é confirmado uma vez, antes do primeiro correio.",
  ["Type a character name"] = "Digite um nome de personagem",
  ["Mail goes only to a character on this realm or a connected one."] =
    "O correio só vai para personagens deste reino ou de um reino conectado.",
  ["Mail goes only to a character of your faction."] = "O correio só vai para personagens da sua facção.",
  ["Don't send this group"] = "Não enviar este grupo",
  ["Send this group again"] = "Enviar este grupo de novo",
  ["Not sent"] = "Não enviado",
  ["Not sent from this realm."] = "Não enviado deste reino.",
  ["Show 1 group not sent"] = "Mostrar 1 grupo não enviado",
  ["Show %d groups not sent"] = "Mostrar %d grupos não enviados",
  ["Hide the groups not sent"] = "Ocultar os grupos não enviados",
  ["Every group here is set not to be sent."] = "Todos os grupos aqui estão definidos para não serem enviados.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] =
    "A caixa de correio não respondeu. Confira as bolsas e a aba Enviar Correio.",
  ["Stopped: something is on your cursor."] = "Parado: há algo no cursor.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "Sem espaço livre na bolsa para dividir %s, então fica mais do que o mínimo a manter.",
  ["The split did not show up in your bags in time and was put back."] = "A parte dividida não apareceu a tempo nas suas bolsas e foi devolvida ao lugar.",
  ["Stopped: the Send Mail tab already holds items."] = "Parado: a aba Enviar Correio já tem itens.",
  ["Stopped: %s would not go into the mail."] = "Parado: %s não entrou no correio.",
  ["Stopped."] = "Parado.",
  ["The Send Mail tab was closed."] = "A aba Enviar Correio foi fechada.",
  ["Sent 1 mail."] = "1 correio enviado.",
  ["Sent %d mails."] = "%d correios enviados.",
  ["The mail to %s did not go."] = "O correio para %s não saiu.",
  ["Postage is %s and this character has %s."] = "A postagem é de %s e este personagem tem %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "Seus outros personagens aparecem aqui depois que cada um entrar no jogo com o GoldCap.",
  ["Disenchant"] = "Desencantar",
  ["Disenchant next"] = "Desencantar o próximo",
  ["Now"] = "Agora",
  ["Mats pay more: about %s against %s from a vendor."] =
    "Os materiais rendem mais: cerca de %s contra %s do vendedor.",
  ["A vendor pays more: %s against about %s in mats."] = "O vendedor paga mais: %s contra cerca de %s em materiais.",
  ["GoldCap learns what this gives the first time."] = "O GoldCap aprende na primeira vez o que isto dá.",
  ["GoldCap has no price yet for what this gives."] = "O GoldCap ainda não tem preço para o que isto dá.",
  ["The auction house pays more: %s after its cut."] = "A casa de leilões paga mais: %s depois da taxa.",
  ["Disenchanting"] = "Desencantando",
  ["One press, one item. A key works too: %s, GoldCap, %s."] =
    "Um clique, um item. Uma tecla também serve: %s, GoldCap, %s.",
  ["You get about"] = "Você recebe cerca de",
  ["Got so far"] = "Obtido até agora",
  ["GoldCap learns what these give as you disenchant."] = "O GoldCap aprende o que eles dão enquanto você desencanta.",
  ["In this order"] = "Nesta ordem",
  ["Mats"] = "Materiais",
  ["Never disenchant this"] = "Nunca desencantar",
  ["Left out: the auction house pays more"] = "Fora da lista: a casa de leilões paga mais",
  ["Left out: a vendor pays more"] = "Fora da lista: um vendedor paga mais",
  ["Mats: about %s"] = "Materiais: cerca de %s",
  ["Vendor %s, mats about %s"] = "Vendedor %s, materiais cerca de %s",
  ["Disenchant anyway"] = "Desencantar mesmo assim",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "Materiais é o que seus próprios desencantamentos de itens assim deram, a preços de hoje. Nunca na lista: itens de um conjunto de equipamento, itens que você ainda pode devolver ou negociar, itens de um grupo que você segue e itens que você guarda. Clique numa linha para desencantar o item em seguida. Clique com o botão direito numa linha para guardar o item.",
  ["Nothing in your bags to disenchant."] = "Nada para desencantar nas suas bolsas.",
  ["Worth disenchanting: %d"] = "Vale desencantar: %d",
  ["Not learned yet: %d"] = "Ainda não aprendido: %d",
  ["The auction house pays more: %d"] = "A casa de leilões paga mais: %d",
  ["A vendor pays more: %d"] = "Um vendedor paga mais: %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "Painel de oportunidades",
  ["Disenchant (%d)"] = "Desencantar (%d)",
  ["Hide this button"] = "Ocultar este botão",
  ["Click for GoldCap. Drag to move it."] = "Clique para abrir o GoldCap. Arraste para movê-lo.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "O botão do GoldCap junto ao minimapa está oculto. Digite /gc minimap para trazê-lo de volta.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "Nada vale a pena desencantar agora: um vendedor paga mais por tudo abaixo.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "Nada vale a pena desencantar agora: tudo abaixo vende por mais.",
  ["This character does not know Disenchant."] = "Este personagem não conhece Desencantar.",
  ["item level %d"] = "nível de item %d",
  ["%s, next"] = "%s, o próximo",
  ["%s, AH pays more"] = "%s, o leilão paga mais",
  ["%s, vendor pays more"] = "%s, o vendedor paga mais",
  ["kept"] = "guardado",
  ["cannot be disenchanted"] = "não pode ser desencantado",
  ["not learned yet"] = "ainda não aprendido",
  ["no price yet"] = "ainda sem preço",
  ["Kept: 1 item"] = "Mantidos: 1 item",
  ["Kept: %d items"] = "Mantidos: %d itens",
  ["Show"] = "Mostrar",
  ["Never disenchanted"] = "Nunca desencantados",
  ["Disenchant it again"] = "Desencantar de novo",
  ["GoldCap could not disenchant these"] = "O GoldCap não conseguiu desencantar estes",
  ["Try again"] = "Tentar de novo",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] =
    "Cancelar este lote e perder o depósito de %s. Clique de novo para confirmar",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "o depósito perdido ao cancelar pode ser maior do que reanunciar recupera. Segure",
  ["deposit"] = "depósito",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "depósito %s",
  ["deposit outweighs the gain"] = "depósito maior que o ganho",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "Este item só é anunciado em prata inteira. Defina um preço sem cobre",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "Preços da sua varredura, há %s, e do Companion, há %s",
  ["Prices from your scan %s ago"] = "Preços da sua varredura, há %s",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "Um reagente vendido por um vendedor recebe o preço assim que você abre esse vendedor.",
  ["An auction house price needs at least %d listed."] =
    "Um preço da casa de leilões precisa de pelo menos %d unidades à venda.",
  ["Sell for at least %s each to break even."] =
    "Venda por pelo menos %s cada para empatar.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "Já há o bastante",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "Continua voltando",
  ["Earns under %s"] = "Rende menos de %s",
  ["Raise: next price is %d%% higher"] = "Subir: o próximo preço é %d%% maior",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "Seus %d já anunciados cobrem cerca de %d h de vendas. ANUNCIAR coloca mais %d à venda.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "Já há o bastante anunciado. Clique em ANUNCIAR de novo para anunciar os seus mesmo assim",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] = "Vendem cerca de %d aqui em %d h.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "Ninguém comprou isto aqui nos últimos %d dias. Anunciando 1 para testar o preço.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "Ninguém comprou isto aqui no último dia. Anunciando 1 para testar o preço.",
  ["Sells about %s a day here"] = "Vende cerca de %s por dia aqui",
  ["No sales here in %d days"] = "Sem vendas aqui há %d dias",
  ["No sales here in the last day"] = "Sem vendas aqui no último dia",
  ["24 h: about %s sell a day here."] = "24 h: vende cerca de %s por dia aqui.",
  ["24 h: came back unsold %d times at %d h."] = "24 h: voltou sem vender %d vezes em %d h.",
  ["Deposit %s instead of %s, returned when it sells."] = "Depósito %s em vez de %s, devolvido na venda.",
  ["Post slow sellers for 24 h"] = "Anunciar por 24 h o que vende devagar",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "Se você não escolher a duração e nenhum grupo definir uma, o que vende menos de uma vez por anúncio, ou voltou sem vender duas vezes, é anunciado por 24 h.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "Armas e armaduras com sufixo, como \"do Urso\", sempre.",
  ["Came back unsold %d times since its last sale."] = "Voltou sem vender %d vezes desde a última venda.",
  ["Came back unsold once since its last sale."] = "Voltou sem vender uma vez desde a última venda.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "Poder de ataque",
  ["Attack power, crit and dodge"] = "Poder de ataque, crítico e esquiva",
  ["Health while you level"] = "Vida enquanto você sobe de nível",
  ["Mana and spell crit"] = "Mana e crítico mágico",
  ["Health and mana back between fights"] = "Recupera vida e mana entre as lutas",
  ["Less damage from hits"] = "Menos dano dos golpes",
  ["From Equip lines"] = "Das linhas “Equipado:”",
  ["Spell damage and healing"] = "Dano mágico e cura por feitiço",
  ["The weapon's damage per second"] = "O dano por segundo da arma",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "Mão principal: cerca de 14 de poder de ataque. Mão secundária a metade. Arma de fogo, arco ou arma de arremesso conta só pelos atributos",
  ["Main hand, about 14 attack power"] = "Mão principal: cerca de 14 de poder de ataque",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "Arco, arma de fogo ou besta: cerca de 14 de poder de ataque. Armas corpo a corpo quase não contam",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "O dano por segundo da varinha. Um cajado ou uma adaga conta só pelos atributos",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "As formas de felino e de urso não o usam, então não conta",
  ["%s · level %d"] = "%s · nível %d",
  ["Scan %s ago"] = "Escaneado há %s",
  ["Scan again to read each version's own stats."] = "Escaneie de novo para ler os atributos de cada versão.",
  ["Mount at 40"] = "Montaria no nível 40",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] =
    "Escolha do GoldCap: parte da combinação mais forte que o seu ouro paga",
  ["How HERO works"] = "Como o HERO funciona",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "Abra o BUY e compre a lista lá, na casa de leilões. Em \"Escolher atributos\" você define o que o HERO procura.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO: melhorias de equipamento para o seu personagem na casa de leilões",
  ["Open BUY"] = "Abrir BUY",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "Ainda não há nada na casa de leilões que caiba no ouro que você tem.",
  ["What counts for a %s"] = "%s: o que conta",
  ["The list changes as you type"] = "A lista muda enquanto você digita",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "Força, Agilidade, Poder de Ataque e DPS vêm do seu personagem e mudam conforme ele sobe de nível e se equipa. Mude um número e os seus ficam até você redefinir.",
  ["Sword, mace, fist"] = "Espada, maça, arma de punho",
  ["Dagger"] = "Adaga",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "Pela arma na sua mão principal. Punhalada pelas Costas exige uma adaga.",
  ["Reset to %s"] = "Redefinir (%s)",
  ["Gold for your mount"] = "Ouro para sua montaria",
  ["Riding at level 40"] = "Montaria a partir do nível 40",
  ["Gold you carry"] = "Ouro que você tem",
  ["Your bags"] = "Suas bolsas",
  ["Each stack at the better of a vendor and the AH"] = "Cada pilha pelo melhor preço entre vendedor e leilão",
  ["%d items fetch more on the AH"] = "Itens que valem mais no leilão: %d",
  ["%s more than a vendor pays"] = "%s a mais do que o vendedor paga",
  ["The upgrade on your list leaves %s toward it."] = "Com a melhoria da sua lista, sobram %s para a montaria.",
  ["The %d upgrades on your list leave %s toward it."] = "Com as %d melhorias da sua lista, sobram %s para a montaria.",
  ["Riding cost"] = "Custo da montaria",
  ["%s at the trainer. Type your own after a discount."] = "%s no instrutor. Digite o seu se tiver desconto.",
  ["Share in chat"] = "Compartilhar no chat",
  ["Upgrades"] = "Melhorias",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "Escolher atributos",
  ["%d-day median price"] = "Preço mediano de %d dias",
  ["%d min ago"] = "há %d min",
  ["%d h ago"] = "há %d h",
  ["%d of %d sold · %d left"] = "%d de %d vendidos · restam %d",
  ["%d listed · none sold yet"] = "%d anunciados · nada vendido ainda",
  ["SOLD SO FAR"] = "JÁ VENDIDO",
  ["nothing yet"] = "nada ainda",
  ["one sale"] = "uma venda",
  ["%d sales"] = "%d vendas",
  ["SOLD OUT %d"] = "ESGOTADOS %d",
  ["all %d sold · money in your mailbox"] = "todos os %d vendidos · o dinheiro está na sua caixa de correio",
  ["all %d sold · money arrives in %d min"] = "todos os %d vendidos · o dinheiro chega em %d min",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "todos os %d vendidos por %s · pagou %s · o dinheiro está na sua caixa de correio",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "todos os %d vendidos por %s · pagou %s · o dinheiro chega em %d min",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "DESDE A ÚLTIMA OLHADA · 1 VENDA",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "DESDE A ÚLTIMA OLHADA · %d VENDAS",
  ["%s waiting in your mailbox"] = "%s esperando na sua caixa de correio",
  ["%s on its way to your mailbox"] = "%s a caminho da sua caixa de correio",
  ["Waiting in your mailbox"] = "Esperando na sua caixa de correio",
  ["On its way to your mailbox"] = "A caminho da sua caixa de correio",
  ["%s profit on %d of %d sales"] = "%s de lucro em %d de %d vendas",
  ["+%d more"] = "+%d a mais",
  ["STILL ON THE AH %s after the 5%% cut"] = "AINDA NA CASA DE LEILÕES %s após a taxa de 5%%",
  ["Sold-out lots leave once you open the mail"] = "Lotes esgotados somem quando você abre o correio",
  ["%s listed"] = "%s anunciados",
  ["%s too pricey"] = "%s caro demais",
  ["%s · CHECKED %s AGO"] = "%s · VERIFICADO HÁ %s",
  ["%s · CHECKED LIVE %s AGO"] = "%s · VERIFICADO AO VIVO HÁ %s",
  ["AH %s"] = "Leilão %s",
  ["AH VALUE"] = "VALOR NO LEILÃO",
  ["BUY LESS"] = "COMPRE MENOS",
  ["CLICK"] = "CLIQUE",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "PRECISA DE %s NESTE PERSONAGEM",
  ["NEEDS GOLD"] = "FALTA OURO",
  ["NOT CHECKED YET"] = "AINDA NÃO VERIFICADO",
  ["Over your limit by"] = "Acima do seu limite em",
  ["RARE FIND"] = "ACHADO RARO",
  ["RETURN"] = "RETORNO",
  ["RMB"] = "BOTÃO DIR.",
  ["SAFE"] = "SEGURO",
  ["SAFE · LIVE %s AGO"] = "SEGURO · AO VIVO HÁ %s",
  ["SELLS PER DAY"] = "VENDAS POR DIA",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "O mais barato custa %s. Só é uma pechincha abaixo de %s, %d%% do valor no leilão de %s.",
  ["The cheapest costs %s. It's a deal only under %s."] =
    "O mais barato custa %s. Só é uma pechincha abaixo de %s.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "O mais barato custa %s. Só é uma pechincha abaixo de %s; um vendedor paga %s.",
  ["VENDOR PAYS"] = "VENDEDOR PAGA",
  ["WATCHING"] = "OBSERVANDO",
  ["WON'T BUY"] = "NÃO COMPRAR",
  ["YOU PAY"] = "VOCÊ PAGA",
  ["YOUR CALL"] = "VOCÊ DECIDE",
  ["You make"] = "Você ganha",
  ["You make about"] = "Você ganha cerca de",
  ["cheapest %s"] = "mais barato %s",
  ["limit %s"] = "limite %s",
  ["open details"] = "abrir detalhes",
  ["resale speed unknown"] = "velocidade de revenda desconhecida",
  ["stop watching"] = "parar de observar",
  ["try it on"] = "experimentar",
  ["unknown"] = "desconhecido",
  ["vendor %s"] = "vendedor %s",
  ["watch it"] = "observar",
  ["your limit %s"] = "seu limite %s",
  ["your limit %s · nothing under it"] = "seu limite %s · nada abaixo",
  ["ALL"] = "TUDO",
  ["ALL %s"] = "TUDO %s",
  ["CHEAPEST LISTINGS"] = "ANÚNCIOS MAIS BARATOS",
  ["COMMODITY"] = "MERCADORIA",
  ["COMMODITY · %s LISTED"] = "MERCADORIA · %s ANUNCIADOS",
  ["HIDE ITEM"] = "OCULTAR",
  ["HIDE THIS ITEM"] = "OCULTAR ESTE ITEM",
  ["ITEM · %s LISTED"] = "ITEM · %s ANUNCIADOS",
  ["SHOW THIS ITEM AGAIN"] = "MOSTRAR DE NOVO",
  ["STOP WATCHING"] = "PARAR DE OBSERVAR",
  ["WATCH FOR UNDER %s"] = "OBSERVAR ABAIXO DE %s",
  ["WATCH THIS ITEM"] = "OBSERVAR ESTE ITEM",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "Marcar todos",
  ["Untick all"] = "Desmarcar todos",
  ["Tick the flips to buy"] = "Marque o que quer comprar",
  ["ADD %d TO BUY"] =
    "ADICIONAR %d AO BUY",
  ["herbs, ore, potions"] = "ervas, minério, poções",
  ["gear, pets, recipes"] = "equipamento, mascotes, receitas",
  ["buy there, sell here"] = "compre lá, venda aqui",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "CASA DE LEILÕES DE AGUANEGRA · ANGRA DO BUTIM, GERINGONTZAN, VISTETERNA",
  ["Blackwater flips"] =
    "Revendas de Aguanegra",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "Aguanegra: o que a casa de leilões neutra de Angra do Butim, Geringontzan e Visteterna vende mais barato que a da sua facção. Compre lá, anuncie em casa.",
  ["BLACKWATER"] =
    "AGUANEGRA",
  ["SELLS FOR"] =
    "VENDE POR",
  ["now from %s"] =
    "agora a partir de %s",
  ["none listed now"] =
    "nenhum à venda",
  ["home buys about %s a day"] =
    "em casa vendem cerca de %s por dia",
  ["%d ticked"] =
    "Marcados: %d",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "após a taxa de 5%%, ao preço pelo qual cada item realmente vende em casa",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "Preços de Aguanegra das %s. /reload carrega os mais recentes.",
  ["Your scan of Blackwater, %s ago."] =
    "Sua varredura de Aguanegra, há %s.",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "A varredura de Aguanegra foi interrompida e não foi salva. Ela leva cerca de 20 segundos com a janela do GoldCap aberta.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "Sua varredura de Aguanegra, há %s. Novos: %d, esgotados: %d desde as %s.",
  ["Home prices up to %s old"] =
    "Preços de casa com até %s",
  ["for %d, after the 5%% cut"] =
    "por %d, após a taxa de 5%%",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "Só %d: em casa são vendidos cerca de %s por dia, e outros também vendem lá.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "Só %d: o GoldCap não ocupa mais de %d espaços nas bolsas com um mesmo item.",
  ["AT BLACKWATER"] =
    "EM AGUANEGRA",
  ["Pay at most"] =
    "Pague no máximo",
  ["You spend"] =
    "Você gasta",
  ["AT HOME"] =
    "EM CASA",
  ["Cheapest now"] =
    "O mais barato agora",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "Este painel precisa dos preços pelos quais os itens vendem em casa. O goldcap.gg os envia com o GoldCap Companion.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "Ainda não há preços de Aguanegra. O Companion os traz do goldcap.gg: digite /reload depois da próxima sincronização dele.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "Agora nada em Aguanegra vale a pena levar para casa.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "Esta é a Casa de Leilões de Aguanegra, a neutra. O GoldCap a lê para o painel AGUANEGRA e a mantém separada dos preços da sua facção.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "Estes preços têm %s. O Companion traz novos do goldcap.gg.",
  ["to buy it all: %s"] =
    "comprar tudo: %s",
  ["They go to BUY as the list %s"] =
    "Vão para o BUY como a lista %s",
  ["YOU MAKE"] =
    "VOCÊ GANHA",
  ["YOU SPEND"] =
    "VOCÊ GASTA",
  ["Sells from %d%% of listings"] =
    "Vende em %d%% dos anúncios",
  ["%d%% of listings sell"] =
    "%d%% dos anúncios vendem",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS deixa de fora itens abaixo desta qualidade quando estão apenas baratos. Abaixo do que um vendedor paga, seu preço, um grupo que você segue ou um fixado continuam aparecendo.",
  ["Poor"] = "Inferior",
  ["Common"] = "Comum",
  ["Uncommon"] = "Incomum",
  ["Rare"] = "Raro",
  ["Epic"] = "Épico",
  ["You already hold %d"] = "Você já tem %d",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "%s oportunidades",
  ["%s items"] = "%s itens",
  ["Your prices: %s"] = "Seus preços: %s",
  ["batch %s of %s"] = "lote %s de %s",
  ["next round in %s s"] = "próxima rodada em %s s",
  ["Without a proven price too"] =
    "Sem preço comprovado também",
  ["Estimated from other markets"] =
    "Estimado por outros mercados",
  ["No estimate"] =
    "Sem estimativa",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "Cerca de %s de %d vendas: %d aqui, %d %s, %d em outros servidores",
  ["About %s from %d sales: %d here, %d %s"] =
    "Cerca de %s de %d vendas: %d aqui, %d %s",
  ["About %s from %d sales on other servers"] =
    "Cerca de %s de %d vendas em outros servidores",
  ["About %s from %s's sales"] =
    "Cerca de %s pelas vendas da %s",
  ["about +%s"] =
    "cerca de +%s",
  ["%d here at %s"] =
    "%d aqui a %s",
  ["%d listed here, none sold this week"] =
    "%d à venda aqui, nenhum vendido esta semana",
  ["Not seen on your auction house"] =
    "Não visto na sua casa de leilões",
  ["At today's cheapest lot %s: %s"] =
    "No lote mais barato de hoje, %s: %s",
  ["Sold %d times: %s"] =
    "Vendido %d vezes: %s",
  ["Sells for %s in %s"] =
    "Vende por %s em %s",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "Se não vender: desencantar cerca de %s, vendedor %s",
  ["If it does not sell: vendor %s"] =
    "Se não vender: vendedor %s",
  ["Alliance"] =
    "Aliança",
  ["Horde"] =
    "Horda",
  ["Your version (%d) sold %d times this week, about %s"] =
    "Sua versão (%d) vendeu %d vezes esta semana, por cerca de %s",
  ["Your version sold %d times this week, about %s"] =
    "Sua versão vendeu %d vezes esta semana, por cerca de %s",
  ["Your version (%d) did not sell this week"] =
    "Sua versão (%d) não vendeu esta semana",
  ["Your version did not sell this week"] =
    "Sua versão não vendeu esta semana",
  ["The game did not say which version you make"] =
    "O jogo não disse qual versão você fabrica",
  ["No sales this week"] =
    "Nenhuma venda esta semana",
  ["Sale prices by version come with the Companion"] =
    "Os preços de venda por versão vêm com o Companion",
  ["Quality %d (%d) sells for %s"] =
    "Qualidade %d (%d) vende por %s",
  ["Quality %d sells for %s"] =
    "Qualidade %d vende por %s",
  ["Sold %d times this week, item level %d"] =
    "Vendido %d vezes esta semana, nível de item %d",
  ["Sold %d times this week"] =
    "Vendido %d vezes esta semana",
  ["Sold for"] =
    "Vendido por",
  ["%d sales this week, item level %d"] =
    "%d vendas esta semana, nível de item %d",
  ["Sold %d times this week, about %s"] =
    "Vendido %d vezes esta semana, por cerca de %s",
  ["This version (%d) did not sell this week"] =
    "Esta versão (%d) não vendeu esta semana",
  ["Listed across the region, every version"] =
    "À venda na região, todas as versões",
  ["Version %s"] =
    "Versão %s",
  ["Auction house deals, selling and your gold in one window."] =
    "Ofertas da Casa de Leilões, vendas e o seu ouro em uma só janela.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "As configurações ficam na janela do próprio GoldCap, e os botões abaixo a abrem. /gc sniper também a abre e fecha.",
  ["Open GoldCap"] =
    "Abrir o GoldCap",
  ["Not bound"] =
    "Sem tecla",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "Mude-as nas Teclas de Atalho do jogo, na seção GoldCap.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "abaixo do preço habitual, o SELL anuncia por %s. Clique em Comprar para comprar",
  ["buy at %s or less, usual price %s"] = "compre por %s ou menos, preço habitual %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "Compre a %s ou menos: a estratégia “Equipamento azul e roxo” do goldcap.gg compra esta peça abaixo do preço habitual de %s, uma de cada vez, e o SELL a anuncia por 24 horas. Esta compra rende cerca de %s após a taxa de 5%% e o depósito.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "anunciado por %s no SELL por 24 horas, menos 5%% e depósito",
  ["held %d of %d days"] = "guardado há %d de %d dias",
  ["held %d days: sell it at market"] = "guardado há %d dias: venda a preço de mercado",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "NOVO",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "Clique: as linhas mais novas primeiro, pela hora em que cada uma entrou no painel. Outro clique: a ordem de sempre.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "NOVO marca uma linha que entrou no painel depois das primeiras linhas desta visita à casa de leilões, até ela ficar um minuto na sua tela.",
  ["Nothing on the auction house fits %d%% of your gold yet."] =
    "Ainda não há nada na casa de leilões que caiba em %d%% do seu ouro.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "O Forever Leveling BiS define os pesos de atributos para a sua especialização, %s, e o seu nível. Mude a especialização ou os pesos lá: /bis",
  ["%s Forever Leveling BiS score"] = "%s de pontuação no Forever Leveling BiS",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "O Forever Leveling BiS não deu pontuação para o seu equipamento desta vez, então estes são os pesos do GoldCap até que dê.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "Comprar mesmo assim",
  ["%d past your limit, the dearest at %s."] = "%d acima do seu limite, a mais cara a %s.",
  ["Past your limit. Click %s to buy."] = "Acima do seu limite. Clique em %s para comprar.",
  ["Set the amount to every unit up to %s: %s."] = "Definir a quantidade como todas as unidades até %s: %s.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "Depois desta compra, o próximo anúncio fica a %s. Anunciadas um cobre abaixo, as %d rendem %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "VENDAS",
  ["under 1 a day"] = "menos de 1 por dia",
  ["~%s a day"] = "~%s por dia",
  ["%d%% of lots sell"] = "%d%% vendem",
  ["%s up"] = "%s à venda",
  ["THE PRICE"] = "O PREÇO",
  ["HOW IT SELLS"] = "COMO VENDE",
  ["LAST 7 DAYS"] = "ÚLTIMOS 7 DIAS",
  ["your price: above every day"] = "seu preço: acima de todos os dias",
  ["your price: below every day"] = "seu preço: abaixo de todos os dias",
  ["your price: at or below every day"] = "seu preço: nunca acima",
  ["your price: above %d of %d days"] = "seu preço: acima de %d de %d dias",
  ["Green: that day it sold for your price or more."] = "Verde: nesse dia vendeu pelo seu preço ou mais.",
  ["off the scale"] = "fora da escala",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "Muito acima de todos os outros dias: provavelmente lotes que expiraram, não vendas. Fora da linha.",
  ["steady"] = "estável",
  ["up %d%%"] = "subiu %d%%",
  ["down %d%%"] = "caiu %d%%",
  ["sold for %s"] = "vendido por %s",
  ["no sales"] = "sem vendas",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "Verde: o preço desse dia cobre este lote e os 5% da casa de leilões.",
  ["This version sells for"] = "Esta versão vende por",
  ["Sells for"] = "Vende por",
  ["each"] = "cada",
  ["half of its %s sales this week went higher"] = "metade das suas %s vendas da semana foi mais cara",
  ["its one sale this week"] = "sua única venda da semana",
  ["%s (any)"] = "%s (qualquer)",
  ["every version, middle of the week"] = "todas as versões, meio da semana",
  ["A vendor pays"] = "Um vendedor paga",
  ["if it does not sell"] = "se não vender",
  ["Sold this week"] = "Vendidos esta semana",
  ["Sold in %d days"] = "Vendidos em %d dias",
  ["Listings that sell"] = "Anúncios que vendem",
  ["Listed now"] = "À venda agora",
  ["this is the only one"] = "só este",
  ["this one is the cheapest"] = "este é o mais barato",
  ["%s listed across all versions"] = "%s em todas as versões",
  ["requires %d"] = "requer nível %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "O ouro por hora conta as moedas e os itens pelo preço do vendedor.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "O ouro por hora conta as moedas e os itens no leilão após a taxa.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "O ouro por hora conta as moedas e cada item pelo melhor preço entre vendedor e leilão.",
  ["Farming now: %s, %s an hour."] =
    "Farmando: %s, %s por hora.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "Farmando: %s. O ouro por hora aparece após 5 minutos de farm.",
  ["Last farm: %s, %s an hour."] =
    "Último farm: %s, %s por hora.",
  ["Last farm: %s, too short for gold an hour."] =
    "Último farm: %s, curto demais para o ouro por hora.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "Moedas %s. Itens: %s no vendedor, %s no leilão após a taxa.",
  ["%d items have no AH price yet: scan the auction house."] =
    "%d itens ainda não têm preço no leilão: escaneie a casa de leilões.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "Melhor saque: %s.",
  ["Where: %s."] =
    "Onde: %s.",
  ["Type /gc farm reset to start a new session."] =
    "Digite /gc farm reset para começar uma nova sessão.",
  ["The next loot starts a new farm session."] =
    "O próximo saque começa uma nova sessão de farm.",
  ["No farm session yet: your next loot starts one."] =
    "Nenhuma sessão de farm ainda: seu próximo saque começa uma.",
  ["LOOT"] =
    "SAQUE",
  ["On the AH after its cut"] =
    "No leilão após a taxa",
  ["FARMING NOW"] =
    "FARMANDO",
  ["LAST FARM"] =
    "ÚLTIMO FARM",
  ["%s an hour"] =
    "%s por hora",
  ["%s in %s"] =
    "%s em %s",
  ["%s so far: gold an hour after 5 minutes"] =
    "%s até agora: ouro por hora após 5 minutos",
  ["Time farmed"] =
    "Tempo de farm",
  ["Coin"] =
    "Moedas",
  ["Items at a vendor"] =
    "Itens no vendedor",
  ["Items on the AH after its cut"] =
    "Itens no leilão após a taxa",
  ["Gold an hour"] =
    "Ouro por hora",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "O mínimo que uma unidade deve render, no vendedor ou no leilão após a taxa, para um cartão. Digite como 50s ou 1g.",
  ["AH"] =
    "LEILÃO",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "Cada item pelo melhor preço entre vendedor e leilão após a taxa, pelo preço do vendedor, ou no leilão após a taxa. As moedas sempre contam.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "seu farm: a aba FARM, mini para a janela sobre o jogo, reset para recomeçar",
  ["Farm window"] =
    "Janela de farm",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "Uma janela pequena sobre o jogo com o ouro por hora enquanto você farma. Arraste-a para onde quiser; + nela mostra mais. /gc farm mini também a liga ou desliga.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "Janela de farm oculta. /gc farm mini ou o botão do minimapa a traz de volta.",
  ["%s earned"] =
    "%s ganho",
  ["Paused"] =
    "Pausado",
  ["Bags"] =
    "Bolsas",
  ["%d free"] =
    "%d livres",
  ["Bags full"] =
    "Bolsas cheias",
  ["Open FARM"] =
    "Abrir FARM",
  ["Show more"] =
    "Mostrar mais",
  ["Show less"] =
    "Mostrar menos",
  ["Hide"] =
    "Ocultar",
  ["About your usual %s"] =
    "Como de costume (%s)",
  ["%d%% over your usual %s"] =
    "%d%% a mais que o normal (%s)",
  ["%d%% under your usual %s"] =
    "%d%% a menos que o normal (%s)",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "Trazer do TSM",
  ["TSM profile: %s"] =
    "Perfil do TSM: %s",
  ["Change profile"] =
    "Outro perfil",
  ["Groups"] =
    "Grupos",
  ["Items"] =
    "Itens",
  ["Operations"] =
    "Operações",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "Cada grupo vira uma lista do BUY. Cada item vem com a quantidade de reposição de Comprar e com o preço máximo de Comprar ou do Sniper como o máximo que o GoldCap paga por um.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "Listas da sua última transferência: %d. Elas são atualizadas, não criadas de novo.",
  ["Can't be moved: %d"] =
    "Não podem ser trazidos: %d",
  ["Battle pets: %d"] =
    "Mascotes de batalha: %d",
  ["Items GoldCap cannot read: %d"] =
    "Itens que o GoldCap não consegue ler: %d",
  ["Crafting operations: %d"] =
    "Operações de Criação: %d",
  ["Mailing operations: %d"] =
    "Operações de Correio: %d",
  ["Vendoring operations: %d"] =
    "Operações de Venda ao comerciante: %d",
  ["Warehousing operations: %d"] =
    "Operações de Armazenamento: %d",
  ["Other TSM operations: %d"] =
    "Outras operações do TSM: %d",
  ["Auctioning operations after the first in a group: %d"] =
    "Operações de Postagem depois da primeira de um grupo: %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "Preços mínimos de Postagem escritos como fórmula: %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "O GoldCap também guarda uma cópia dos seus grupos e das configurações de Postagem deles para o goldcap.gg. Ela é salva no seu próximo /reload.",
  ["Make BUY lists"] =
    "Criar listas do BUY",
  ["Asking TSM for prices: %d of %d"] =
    "Pedindo preços ao TSM: %d de %d",
  ["BUY lists made: %d"] =
    "Listas do BUY criadas: %d",
  ["BUY lists updated: %d"] =
    "Listas do BUY atualizadas: %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "Itens sem preço no TSM: %d. Para eles o BUY usa o próprio teto de preço.",
  ["TSM is not loaded."] =
    "O TSM não está carregado.",
  ["TSM has not finished loading. Try again in a moment."] =
    "O TSM ainda não terminou de carregar. Tente de novo daqui a pouco.",
  ["This TSM profile has no groups with items."] =
    "Este perfil do TSM não tem grupos com itens.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "Cura dos seus feitiços",
  ["Ranged attack power from Equip lines"] = "Poder de ataque à distância das linhas “Equipado:”",
  ["Attack power in cat and bear forms"] = "Poder de ataque nas formas de felino e de urso",
  ["Chance to crit with melee and ranged attacks"] =
    "Chance de crítico em ataques corpo a corpo e à distância",
  ["Chance to hit with melee and ranged attacks"] = "Chance de acerto em ataques corpo a corpo e à distância",
  ["Chance to crit with spells"] = "Chance de crítico com feitiços",
  ["Chance to hit with spells"] = "Chance de acerto com feitiços",
  ["Mana every 5 seconds, even while casting"] = "Mana a cada 5 segundos, mesmo lançando feitiços",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] =
    "Menos golpes e críticos sofridos, mais esquivas, aparos e bloqueios",
  ["Chance to dodge an attack"] = "Chance de se esquivar de um ataque",
  ["Chance to parry an attack"] = "Chance de aparar um ataque",
  ["Chance to block with a shield"] = "Chance de bloquear com um escudo",
  ["Damage a shield block stops"] = "Dano que um bloqueio com escudo detém",
  ["Damage of spells of this school only"] = "Só o dano de feitiços desta escola",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "corpo a corpo",
  ["ranged"] = "à distância",
  ["caster"] = "conjurador",
  ["healer"] = "curandeiro",
  ["tank"] = "tanque",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Vêm do seu personagem e da especialização dele, %s, como %s. Mudam quando ele sobe de nível, troca o equipamento ou gasta pontos de talento. Se você mudar um número, o seu fica até Redefinir.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "Vêm do seu personagem, como %s. Mudam quando ele sobe de nível, troca o equipamento ou gasta pontos de talento. Se você mudar um número, o seu fica até Redefinir.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "Avaliando equipamento para %s, como %s, por sua escolha.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "Avaliando equipamento para %s, como %s: nenhum ponto de talento gasto ainda.",
  ["Weighing gear for %s, as %s, from your talents."] =
    "Avaliando equipamento para %s, como %s, pelos seus talentos.",
  ["Unknown spec %s. Use one of: %s"] = "Especialização desconhecida: %s. Use uma destas: %s",
  ["Unknown role %s. Use one of: %s"] = "Função desconhecida: %s. Use uma destas: %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "Nenhum peso salvo ainda. Salve estes com /gc weights save <nome>",
  ["Saved weights: %s"] = "Pesos salvos: %s",
  ["Saved these weights as %s."] = "Pesos salvos como %s.",
  ["No saved weights named %s."] = "Nenhum peso salvo com o nome %s.",
  ["Using your weights %s."] = "Usando seus pesos %s.",
  ["%d of %d slots"] = "%d de %d espaços",
  ["%d upgrades for %s"] = "%d melhorias por %s",
  ["%s left of the budget"] = "%s restantes do orçamento",
  ["%s over the budget"] = "%s acima do orçamento",
  ["%s points"] = "%s pontos",
  ["Add %d to BUY list"] = "Adicionar %d à lista BUY",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "Adicionar à lista BUY coloca na lista a combinação mais forte que seu orçamento paga. A porcentagem no topo define quanto do seu ouro ela pode gastar.",
  ["Already yours: equip it, it costs nothing."] = "Já é seu: equipe, não custa nada.",
  ["Best set for your gold"] = "Melhor conjunto para o seu ouro",
  ["Your set"] = "Seu conjunto",
  ["Better ones need level %d: %d levels to go."] = "Os melhores exigem nível %d: faltam %d níveis.",
  ["Better ones need level %d: one level to go."] = "Os melhores exigem nível %d: falta um nível.",
  ["Costs more than your budget."] = "Custa mais que o seu orçamento.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "Cada espaço se preenche quando seu grupo é pesado, alguns milissegundos por quadro. Continue jogando: nada congela, e fechar o HERO o interrompe.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "Todas as melhorias aqui custam mais que o seu orçamento: a mais barata custa %s.",
  ["Fits your budget, but the set spends it on stronger buys."] = "Cabe no seu orçamento, mas o conjunto o gasta em compras mais fortes.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "O GoldCap não pesa efeitos de berloques, camisas e tabardos.",
  ["In the best set for your gold."] = "No melhor conjunto para o seu ouro.",
  ["In your bags:"] = "Nas suas bolsas:",
  ["On your BUY list"] = "Na sua lista BUY",
  ["On your BUY list, not a pick now"] = "Na sua lista BUY, não é mais uma escolha",
  ["One upgrade for %s"] = "Uma melhoria por %s",
  ["Over budget"] = "Acima do orçamento",
  ["Points"] = "Pontos",
  ["Score"] = "Pontuação",
  ["Slot"] = "Espaço",
  ["Still weighing this slot."] = "Este espaço ainda está sendo pesado.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "A faixa mostra o que você usa em cada espaço. Um número sob um espaço: a casa de leilões tem algo melhor para ele. Passe o cursor sobre um espaço para ver por que não tem nada.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "Marque uma linha para colocá-la na sua lista de Melhorias, desmarque para tirá-la. A estrela é a escolha do GoldCap.",
  ["Weighing the auction house"] = "Pesando a casa de leilões",
  ["You wear a two-hander, so the off hand stays empty."] = "Você usa uma arma de duas mãos, então a mão secundária fica vazia.",
  ["You wear → best buy"] = "Você usa → melhor compra",
  ["Your DPS %s → %s (+%d%%)"] = "Seu DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "A escolha para a mão principal é uma arma de duas mãos.",
  ["lvl %d"] = "nv. %d",
  ["up to %s of %s"] = "até %s de %s",
  ["Equip"] = "Equipar",
  ["You cannot change gear in combat."] = "Não é possível trocar de equipamento em combate.",
  ["%d points"] = "%d pontos",
  ["1 point"] = "1 ponto",
  ["HERO looks for"] = "O HERO procura",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "Você usa",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "Substitui %s",
  ["Empty slot"] = "Espaço vazio",
  ["Best set"] = "Melhor conjunto",
  ["Click the row for other choices"] = "Clique na linha para outras opções",
  ["Shift: full tooltips"] = "Shift: dicas completas",
  ["%d more"] = "mais %d",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "Todo o seu equipamento",
  ["Each stat now and with the set on"] = "Cada atributo agora e com o conjunto",
  ["What the gear itself gives, without talents and buffs."] = "O que o equipamento dá por si só, sem talentos nem bônus.",
  ["%d more stats"] = "mais %d atributos",
  ["1 more stat"] = "mais 1 atributo",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "Pronto",
  ["Your pick"] = "Sua escolha",
  ["Level %d"] = "Nível %d",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "Uma peça por espaço vai para sua lista BUY. Clique na marcada para tirar %s.",
  ["All of them on your BUY list"] = "Todas na sua lista BUY",
  ["One of them on your BUY list for %s"] = "Uma delas na sua lista BUY por %s",
  ["%d of them on your BUY list for %s"] = "%d delas na sua lista BUY por %s",
  ["Your choice for this slot."] = "Sua escolha para este espaço.",
  ["For later: the set buys only what you can wear at your level."] = "Para depois: o conjunto só compra o que você pode usar no seu nível.",
  ["Another choice for this slot."] = "Outra opção para este espaço.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "Agora mesmo",
  ["%s ago"] =
    "há %s",
  ["shows after %d min"] =
    "aparece após %d min",
  ["in %d min"] =
    "em %d min",
  ["under %d min"] =
    "menos de %d min",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "Um cartão de saque aparece para um item que vale %s ou mais, ou de qualidade rara ou melhor.",
  ["Loot cards are off."] =
    "Os cartões de saque estão desligados.",
  ["farming for %s"] =
    "farmando há %s",
  ["NOW"] =
    "AGORA",
  ["New session"] =
    "Nova sessão",
  ["looted"] =
    "saqueadas",
  ["if you sell it all there"] =
    "se você vender tudo lá",
  ["Items on the AH"] =
    "Itens no leilão",
  ["after the AH's %d%% cut"] =
    "após a taxa de %d%% do leilão",
  ["Best loot"] =
    "Melhor saque",
  ["Where"] =
    "Onde",
  ["No items with a price yet."] =
    "Ainda não há itens com preço.",
  ["Sells better on the AH"] =
    "Vende melhor no leilão",
  ["Sells better at a vendor"] =
    "Vende melhor no vendedor",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "Ouro por hora, melhor saque e onde você farma aparecem aqui enquanto você farma.",
  ["When"] =
    "Quando",
  ["Time"] =
    "Tempo",
  ["Earned"] =
    "Ganho",
  ["Last sessions"] =
    "Últimas sessões",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "Uma sessão termina após dez minutos sem saque, quando você sai do jogo ou com Nova sessão. As dez últimas ficam guardadas.",
  ["No finished sessions yet."] =
    "Ainda não há sessões encerradas.",
  ["Nothing farmed yet"] =
    "Nada farmado ainda",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "Saqueie qualquer coisa e uma sessão começa sozinha. Aqui você verá o ouro por hora, seu melhor saque, onde farmou e suas dez últimas sessões.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "Já foi: alguém comprou antes, ou a casa de leilões não tem mais",
  ["Weapons"] =
    "Armas",
  ["Cloth"] =
    "Tecido",
  ["Leather"] =
    "Couro",
  ["Mail"] =
    "Malha",
  ["Plate and other armor"] =
    "Placa e outras armaduras",
  ["Recipes"] =
    "Receitas",
  ["Pets"] =
    "Mascotes",
  ["Other items"] =
    "Outros itens",
  ["All items"] =
    "Todos os itens",
  ["%d kinds"] =
    "%d tipos",
  ["Show on ITEMS"] =
    "Mostrar em ITEMS",
  ["Show everything"] =
    "Mostrar tudo",
  ["Min profit per item"] =
    "Lucro mínimo por item",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "O lucro mínimo por item também é escolhido aqui. Agora: %s.",
  ["Show deals from %s"] =
    "Mostrar ofertas a partir de %s",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "Define o lucro mínimo deste quadro como %s. Você pode mudá-lo nas Configurações quando quiser.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "Escolha o que o quadro ITEMS mostra. Entre as varreduras, o sniper lê só as armas e armaduras marcadas, então as ofertas delas aparecem antes. Receitas, mascotes e outros itens continuam vindo da varredura completa a cada 15 minutos: desmarcá-los só os esconde. Itens fixados sempre aparecem.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "Mostre e compre uma oferta só se estiver pelo menos isso abaixo do mercado. O que está abaixo do preço do vendedor, o seu preço, um grupo que você segue e o que está fixado continuam aparecendo. 0 significa qualquer desconto.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "Nunca gaste mais que esse ouro em uma única compra. A tecla do DEALS nunca compra acima disso. 0 significa sem limite.",
  ["%d sold"] = "vendido %d",
  ["%d unsold"] = "sem vender %d",
  ["%d up now"] = "à venda agora %d",
  ["Listed once: %s."] = "Colocado à venda uma vez: %s.",
  ["Listed %d times: %s."] = "Colocado à venda %d vezes: %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "Risco alto: uma compra pode levar até %d%% do seu ouro. Se não vender, esse ouro fica preso.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "Seus atributos: %s",
  ["Your DPS %s → %s (-%d%%)"] = "Seu DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "O que minha especialização pede",
  ["Stats I pick"] = "Os que eu escolher",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "O HERO gasta seu ouro para ter o máximo dos atributos que você escolher. O resto não conta.",
  ["More stats"] = "Mais atributos",
  ["Fewer stats"] = "Menos atributos",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "Escolha pelo menos um. Até lá o HERO procura o que sua especialização pede.",
  ["Your weapon gives way only to one that hits about as hard."] =
    "Sua arma só dá lugar a uma que bata mais ou menos com a mesma força.",
  ["What matters more"] = "O que importa mais",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "Em ×1 todos contam igual. Em ×2 o HERO conta o atributo em dobro.",
  ["The list changes as you click"] = "A lista muda a cada clique",
  ["Not an upgrade: none of the stats you picked"] = "Não é melhoria: nenhum dos atributos que você escolheu",
  ["Your DPS"] = "Seu DPS",
  ["HERO now looks for: %s"] = "O HERO agora procura: %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] =
    "Diga os atributos que você quer, por exemplo /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "Preço reduzido",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "Voltou %d vezes seguidas. Nesta semana os jogadores pagaram cerca de %s por ele, então ANUNCIAR o coloca por %s em vez de %s.",
  ["Type your own price to change it."] = "Digite seu próprio preço para mudar.",
  ["Lower the price of gear that keeps coming back"] = "Baixar o preço de equipamento que sempre volta",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "Quando um equipamento com sufixo, como \"do Urso\", volta sempre sem vender e custa muito mais do que os jogadores pagaram por ele nesta semana, ANUNCIAR o coloca mais barato, nunca abaixo do que custou para você. Requer o GoldCap Companion.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "PAGO",
  ["TIME LEFT"] = "TEMPO",
  ["CHEAPEST"] = "MAIS BARATO",
  ["HELD BACK %d"] = "RETIDOS %d",
  ["POST passes these by. Click one to post it yourself."] = "ANUNCIAR pula estes. Clique em um para anunciar você mesmo.",
  ["How often it sells"] = "Com que frequência vende",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "Dos anúncios deste item que terminaram há pouco, quantos venderam, segundo o goldcap.gg. Um traço quer dizer que poucos terminaram para saber.",
  ["Time left"] = "Tempo restante",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "Quanto falta para o primeiro dos seus lotes deste item expirar. Um lote não vendido volta pelo correio, e o depósito dele se perde.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "VOCÊ RECEBE menos o que você pagou por este estoque. Só aparece enquanto o GoldCap sabe quanto você pagou por tudo.",
  ["%d min"] = "%d min",
  ["YOU GET"] = "VOCÊ RECEBE",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] =
    "Com 0, aparecem todas as ofertas, por menor que seja o desconto.",
  ["A whole stack earns at least"] = "Uma pilha inteira rende pelo menos",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "Assim que COMPRAR mostra um raio. Desligado, primeiro abre uma janela para confirmar.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "Em 0, qualquer diferença conta. Lotes muito abaixo do valor sempre entram na fila.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "No vendedor: os itens pelos quais um vendedor paga tanto quanto a casa de leilões pagaria.",
  ["Auction"] = "Leilão",
  ["BUY buys in one click"] = "COMPRAR compra com um clique",
  ["Beside the game's own windows"] = "Junto às janelas do jogo",
  ["Best"] = "Melhor",
  ["Best takes the vendor or the auction house, whichever pays more."] =
    "Melhor usa o vendedor ou a casa de leilões, o que pagar mais.",
  ["By the stats that matter for you on the HERO tab."] =
    "Pelos atributos que importam para você na aba HERO.",
  ["Cancel when undercut by more than"] = "Cancelar se anunciarem abaixo de você em mais de",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "Anúncios mais baratos que o seu preço, em horas de vendas normais. Acima disso, a oferta é recusada.",
  ["Count what you loot at"] = "Contar o saque pelo",
  ["Deals"] = "Ofertas",
  ["Drag it anywhere on the screen."] = "Arraste-a para qualquer lugar da tela.",
  ["Each item takes"] = "Cada item ocupa",
  ["Each material with its price and its chance."] = "Cada material com o preço e a chance.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "Cada giro da roda sobre a janela de compra aperta o botão principal dela: Checar, Comprar ou Confirmar.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "Para mercadorias vendidas em pilhas. O GoldCap compra menos quando elas vendem devagar.",
  ["For items that have no time of their own."] = "Para itens que não têm duração própria.",
  ["For one item. Rare and better items always show."] = "Por item. Itens raros ou melhores sempre aparecem.",
  ["From 90 to 130."] = "De 90 a 130.",
  ["From this price"] = "A partir deste preço",
  ["Gold"] = "Ouro",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "O GoldCap escolhe um preço que vende. Igualar pega o mais barato, Abaixar fica logo abaixo dele.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "Ajuda o Onde farmar no goldcap.gg. O nome do seu personagem nunca é enviado.",
  ["Herbs, ore, cloth, potions and other goods."] = "Ervas, minério, tecido, poções e outras mercadorias.",
  ["Highest price to pay"] = "Preço máximo a pagar",
  ["Hours a wall may take to sell"] = "Horas que uma parede pode levar para vender",
  ["How GoldCap looks"] = "Visual do GoldCap",
  ["How long"] = "Duração",
  ["How many items in your bags fetch more on the auction house."] =
    "Quantos itens das suas bolsas rendem mais na casa de leilões.",
  ["In 24 hours. The price to sell at is then lowered."] = "Em 24 horas. O preço de venda é então reduzido.",
  ["In a narrow window it is always two lines."] = "Em uma janela estreita, são sempre duas linhas.",
  ["In gold, after the auction house takes its cut."] = "Em ouro, após a taxa da casa de leilões.",
  ["In one buy, take at most"] = "Em uma compra, levar no máximo",
  ["In the last 24 hours. A falling price may keep falling."] =
    "Nas últimas 24 horas. Um preço em queda pode continuar caindo.",
  ["It earns at least"] = "Rende pelo menos",
  ["It is cheaper than usual by"] = "Está mais barata que o normal em",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "Aparece com o preço e toca o seu som de oferta. Clique nele para fechar.",
  ["It then follows the game's master volume."] = "Assim ele segue o volume geral do jogo.",
  ["Items you chose to keep"] = "Itens que você escolheu manter",
  ["Its profit is at least"] = "O lucro é de pelo menos",
  ["Its quality is at least"] = "A qualidade é pelo menos",
  ["Leave it empty for no limit."] = "Deixe vazio para não ter limite.",
  ["Loot and farm"] = "Saque e farm",
  ["Match"] = "Igualar",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "Nunca abaixo do que você pagou. Precisa do GoldCap Companion.",
  ["Nine to choose from. Changes after a reload."] = "Nove para escolher. Muda após recarregar.",
  ["Of the gold on you."] = "Do ouro que você tem em mãos.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "Do preço habitual. Em 130%, uma linha pode custar até 30% a mais, e o resto espera.",
  ["Of what you pay for it."] = "Do que você paga por ela.",
  ["On average, at today's prices."] = "Em média, aos preços de hoje.",
  ["On the BUY tab"] = "Na aba BUY",
  ["On the DEALS list"] = "Na lista DEALS",
  ["One item earns at least"] = "Um item rende pelo menos",
  ["One line"] = "Uma linha",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "Uma linha mostra o dobro de itens. Duas linhas põem os detalhes abaixo do nome.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "Um degrau acima do mais barato, quando a casa de leilões diz que vende tão rápido quanto.",
  ["Open GoldCap too"] = "Abrir o GoldCap também",
  ["Panel at professions"] = "Painel nas profissões",
  ["Part of your gold"] = "Parte do seu ouro",
  ["Pick one to hear it."] = "Escolha um para ouvir.",
  ["Play a sound"] = "Tocar um som",
  ["Play it even when sound effects are off"] = "Tocar mesmo com os efeitos sonoros desligados",
  ["Posting"] = "Anúncios",
  ["Purchases"] = "Compras",
  ["Put it back"] = "Redefinir",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "Coloca um botão RODA ao lado de ATUALIZAR. Acenda-o e cada giro da roda anuncia o próximo item. Ele se apaga a cada visita.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "Coloca um botão RODA ao lado de VARRER. Acenda-o e cada giro da roda compra a próxima oferta. Ele se apaga a cada visita.",
  ["Puts it back in the middle, at its first size."] = "Coloca-a de volta no centro, no tamanho inicial.",
  ["Risk checks"] = "Verificações de risco",
  ["Saved as you change them"] = "Salvas assim que você muda",
  ["Sell to vendor card"] = "Cartão Vender ao vendedor",
  ["Show a card"] = "Mostrar um cartão",
  ["Show a deal only if"] = "Mostrar uma oferta só se",
  ["Show under an item"] = "Mostrar abaixo de um item",
  ["Size and place of the window"] = "Tamanho e posição da janela",
  ["Skip it if the price fell by more than"] = "Ignorar se o preço caiu mais de",
  ["Small window with your gold an hour"] = "Janela pequena com o seu ouro por hora",
  ["So you can look away while AUTO works."] = "Para você poder desviar o olhar enquanto o AUTO trabalha.",
  ["Start and sound"] = "Início e som",
  ["Start looking for deals"] = "Começar a buscar ofertas",
  ["Starting price"] = "Preço inicial",
  ["Stop at your own price"] = "Parar no seu próprio preço",
  ["Text size"] = "Tamanho do texto",
  ["The Sell to vendor card leaves them out."] = "O cartão Vender ao vendedor os deixa de fora.",
  ["The list on SELL"] = "A lista em SELL",
  ["The same as the game, or one of your own."] = "O mesmo do jogo, ou outro à sua escolha.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "O preço habitual em 7 dias e quantos vendem por dia. Precisa do GoldCap Companion.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "Para usar uma tecla, defina “DEALS: próximo passo” em GoldCap, nas Teclas de Atalho.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "Para usar uma tecla, defina “SELL: anunciar o próximo” em GoldCap, nas Teclas de Atalho.",
  ["Tooltips"] = "Dicas de item",
  ["Treat a rise as a spike above"] = "Tratar uma alta como pico acima de",
  ["Turns AUTO on for you."] = "Liga o AUTO para você.",
  ["Two lines"] = "Duas linhas",
  ["Undercut"] = "Abaixar",
  ["Units"] = "Unidades",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "Armas, armaduras, anéis, receitas e mascotes. Após a taxa da casa de leilões.",
  ["What disenchanting it gives"] = "O que o desencantamento dá",
  ["What disenchanting it is worth"] = "Quanto vale desencantar",
  ["What is worth crafting, and your craft queue."] =
    "O que vale a pena fabricar e a sua fila de fabricação.",
  ["What it sold for this week"] = "Por quanto vendeu nesta semana",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "O que vende menos de uma vez por anúncio ou voltou duas vezes, e equipamentos “do Urso” e parecidos.",
  ["When a deal is found"] = "Quando uma oferta é encontrada",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "Quando um anúncio atinge um preço que você definiu no goldcap.gg, a varredura para e a janela de compra dele se abre.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "Desligado, abra pela aba GoldCap na parte de baixo da casa de leilões ou digite /gc sniper.",
  ["When you loot something valuable"] = "Quando você saqueia algo valioso",
  ["When you open the auction house"] = "Ao abrir a casa de leilões",
  ["When you post"] = "Ao anunciar",
  ["Whether it is better than what you wear"] = "Se é melhor do que o que você usa",
  ["Which sound"] = "Qual som",
  ["While you farm"] = "Enquanto você farma",
  ["Window"] = "Janela",
  ["With %s on you, one buy costs up to %s."] = "Com %s em mãos, uma compra custa até %s.",
  ["Worse items still show when a vendor pays more than they cost."] =
    "Itens piores continuam aparecendo quando um vendedor paga mais do que eles custam.",
  ["no limit"] = "sem limite",
  ["Set back to %s"] = "Voltar para %s",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "%d ocultas pelas suas configurações: o desconto que uma oportunidade precisa, ou o ouro que uma compra pode levar.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "Só a parte do seu ouro que uma compra pode levar impede esta compra. Aumente a quantidade para comprar além dela.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "Esta compra leva %s do seu ouro. Uma compra pode levar %s.",
  ["This buy costs %s. One buy may take %s."] = "Esta compra custa %s. Uma compra pode custar %s.",
  ["Costs more than the gold one buy may take."] = "Custa mais do que o ouro que uma compra pode levar.",
  ["price went up"] = "o preço subiu",
  ["bought or repriced"] = "comprado ou reprecificado",
  ["under your minimum profit"] = "abaixo do seu lucro mínimo",
  ["you have enough of it"] = "você já tem o bastante",
  ["cheaper copies are up"] = "há outros mais baratos",
  ["reading its market"] = "lendo o mercado dele",
  ["over your gold for one buy"] = "acima do seu ouro por compra",
  ["You already have as many of these as should sell soon. Sell those first."] =
    "Você já tem tantos quantos devem vender em breve. Venda esses primeiro.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "As ofertas que a verificação recusou também estão na lista, cada uma com o motivo. Clique para ocultá-las de novo.",
  ["Click to see the deals the check refused, each with the reason."] =
    "Clique para ver as ofertas que a verificação recusou, cada uma com o motivo.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "As ofertas recusadas ficam na lista enquanto %s estiver aceso no topo. Clique nele para ocultá-las.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "Sem registro deste personagem há %s: o jogo fechou antes de salvar, ou você jogou em outro computador ou sem o GoldCap. O que você comprou nesse tempo não tem custo em SELL. O jogo só salva quando você sai ou digita /reload, então digite /reload depois de uma rodada de compras.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "O GoldCap não tem registro de uma das últimas sessões deste personagem. Se você o comprou nela, ele não sabe quanto você pagou. Clique no item e depois em %s.",
}
