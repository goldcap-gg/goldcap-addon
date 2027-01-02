local _, GC = ...

-- Korean. Terminology follows apps/web/messages/ko.json where the site has the same concept.
-- On this locale the kit draws in one of Blizzard's own faces for the script, taken from the
-- client's data rather than from the client's active font (Theme.RefreshFonts / CJK_FACES):
-- the bundled monospace face has no CJK coverage at all.
-- Format specifiers must stay in the key's order: Lua 5.1 has no positional %1$s.
GC.Locales.koKR = {
  ["  %s · need %d · have %d · buy %d · %s"] = "  %s · 필요 %d · 보유 %d · 구매 %d · %s",
  [" %s  %s  x%d at %s each  (%s total, %s cut)%s"] =
    " %s  %s  x%d개, 개당 %s  (총 %s, 수수료 %s)%s",
  [" Companion keeps this fresh: /goldcap companion."] =
    " Companion이 자동으로 갱신합니다: /goldcap companion.",
  [" · %d keys"] = " · 키 %d개",
  [" · below cost"] = " · 원가 미만",
  [" · identity unresolved"] = " · 대상 미확정",
  [" · stale %ds"] = " · %d초 지남",
  [". Check again"] = ". 다시 확인하세요",
  ["%s · commands (/goldcap works too):"] =
    "%s · 명령어 (/goldcap도 됩니다):",
  ["open or close the GoldCap window"] =
    "GoldCap 창 열기 또는 닫기",
  ["scan the auction house now"] =
    "지금 경매장 검색",
  ["find gear upgrades on the auction house"] =
    "경매장에서 장비 업그레이드 찾기",
  ["your stat weights for upgrades, like /gc weights STR 1 STA 0.5"] =
    "업그레이드용 능력치 가중치, 예: /gc weights STR 1 STA 0.5",
  ["what your bags fetch at a vendor and on the auction house"] =
    "가방 물건을 상인과 경매장에서 팔면 얼마인지",
  ["gold for your mount: set the cost, like /gc mount 100g, or clear, share"] =
    "탈것 비용 모으기: 가격 설정, 예: /gc mount 100g, 또는 clear, share",
  ["count what you loot: on, off or clear"] =
    "전리품 집계: on, off 또는 clear",
  ["disenchant your gear one press at a time"] =
    "장비를 한 번에 하나씩 마력 추출",
  ["what to put in and take out of the Warband Bank"] =
    "전투부대 은행에 넣을 것과 꺼낼 것",
  ["your recent auction house sales"] =
    "최근 경매장 판매 내역",
  ["sales and buys over the last 24 hours"] =
    "최근 24시간 판매와 구매",
  ["keep prices fresh with GoldCap Companion"] =
    "GoldCap Companion으로 가격을 최신으로 유지",
  ["paste prices copied from goldcap.gg"] =
    "goldcap.gg에서 복사한 가격 붙여넣기",
  ["which prices GoldCap has and how old they are"] =
    "GoldCap에 있는 가격과 얼마나 오래됐는지",
  ["what GoldCap does, and how fresh your prices are"] =
    "GoldCap 소개와 가격이 얼마나 최신인지",
  ["show or hide the GoldCap button by the minimap"] =
    "미니맵 옆 GoldCap 버튼 표시 또는 숨기기",
  ["move the window back to the middle of the screen"] =
    "창을 화면 가운데로 되돌리기",
  ["%d (whole lot)"] = "%d (전체 물량)",
  ["%d ahead of you"] = "내 앞에 %d개",
  ["%d at %s"] = "%d개 %s",
  ["%d caps · %s"] = "가격 상한 %d개 · %s",
  ["%d days"] = "%d일",
  ["%d deals from your last scan. Full Scan to refresh"] =
    "지난 검색의 거래 %d건. 갱신하려면 검색",
  ["%d filtered out: hard to resell, or under your Min profit per buy"] = "재판매가 어렵거나 1회 구매 최소 수익 미만이라 %d건 제외",
  ["%d held back"] = "%d건 보류",
  ["%d hidden: the live check refused them"] = "%d개 숨김. 실시간 확인에서 거부됨",
  ["%d hits"] = "%d건 발견",
  ["%d lines"] = "%d줄",
  ["%d lots, %s asked"] = "물량 %d건, 요청가 %s",
  ["%d of %d"] = "%d/%d",
  ["%d of %d at or under your cap"] = "%d/%d개가 상한 이하",
  ["%d of %d done"] = "%d/%d 완료",
  ["%d prices in one request · books still loading"] = "요청 한 번으로 시세 %d개 · 호가창 불러오는 중",
  ["%d refused by live checks. Press %s above to review them"] =
    "실시간 확인에서 %d건 거부. 위의 %s를 눌러 확인하세요",
  ["%d units"] = "%d개",
  ["1 unit"] = "1개",
  ["%d units · %d prices"] = "%d개 · 가격 %d단",
  ["%d · %d/%d covered"] = "%d · %d/%d 확인됨",
  ["%d/%d covered"] = "%d/%d 확인됨",
  ["%d× %s"] = "%d× %s",
  ["%d× %s · %s each · %s"] = "%d× %s · 개당 %s · %s",
  ["%s -> %s per unit    total %s -> %s"] = "%s -> %s 개당    총 %s -> %s",
  ["%s ahead"] = "앞에 %s",
  ["%s needs a number, for example /gc weights %s 1.5"] = "%s 뒤에 숫자가 필요합니다. 예: /gc weights %s 1.5",
  ["%s units in %d prices"] = "%s개 · 가격대 %d개",
  ["%s · %s under market"] = "%s · 시세보다 %s 저렴",
  ["%s · at market price"] = "%s · 시세와 같음",
  ["%s: %d unit%s without a cost"] = "%s: 원가 없는 %d개%s",
  ["%s+ ahead"] = "앞에 %s+",
  ["%s+, %d prices read"] = "%s+, 가격 %d개 읽음",
  ["..."] = "...",
  ["1 lot, %s asked"] = "물량 1건, 요청가 %s",
  ["24h trend"] = "24시간 추세",
  ["A dash means GoldCap does not know the cost of every unit yet. It will never guess one from the market price."] =
    "대시는 아직 모든 수량의 매입가를 모른다는 뜻입니다. 시세로 추측하는 일은 없습니다.",
  ["A lead, not a promise: resale at 95% of the imported market value, for the quantity Check itself would approve."] =
    "약속이 아니라 실마리입니다: 가져온 시세의 95%로 재판매할 때, 확인이 승인할 수량 기준입니다.",
  ["A run of several purchases collapsed onto one line removes every one of them."] =
    "여러 건의 구매가 한 줄로 합쳐져 있으면 그 전부가 삭제됩니다.",
  ["AH answered empty %ds ago"] = "%d초 전 경매장이 빈 응답을 보냈습니다",
  ["AH value"] = "경매장 시세",
  ["AH, cheapest version"] = "경매장, 최저가 버전",
  ["AUTO"] = "자동",
  ["AUTO · SCANNING"] = "자동 · 검색 중",
  ["AUTO · FULL SCAN"] = "자동 · 전체 검색",
  ["AVOID"] = "회피",
  ["Above this 24-hour rise the market value is treated as a spike and deflated."] =
    "24시간 동안 이 상승폭을 넘으면 시세를 급등으로 간주해 낮춰서 반영합니다.",
  ["Above your price: quoted %s, your price %s"] = "설정 가격 초과. 견적 %s, 내 가격 %s",
  ["Alert target"] = "알림 목표가",
  ["Alerts"] = "알림",
  ["All"] = "전체",
  ["Archive this run"] = "이 목록 보관",
  ["Archived"] = "보관됨",
  ["Asks for a second click to confirm."] = "확인을 위해 한 번 더 눌러야 합니다.",
  ["At a vendor"] = "상인 판매",
  ["At your pace you reach it at level %d."] = "지금 속도라면 %d레벨에 모읍니다.",
  ["At your pace you will be %s short at level 40."] = "지금 속도라면 40레벨에 %s 부족합니다.",
  ["At your price"] = "내 가격 도달",
  ["The auction house did not answer. GoldCap asks again on its own."] =
    "경매장이 응답하지 않았습니다. GoldCap이 알아서 다시 요청합니다.",
  ["Auction House is not open"] = "경매장이 열려 있지 않습니다",
  ["Auto: keeps Full Scan running continuously, yielding instantly whenever you buy, search the Auction House yourself, or check your mail. Click to toggle."] =
    "자동: 전체 검색을 계속 돌리고, 구매할 때는 즉시 양보합니다. 경매장을 직접 검색하거나 우편함을 확인하세요. 클릭하면 전환됩니다.",
  ["Avoid"] = "회피",
  ["BUY %d"] = "%d개 구매",
  ["BUY (unverified)"] = "구매 (미검증)",
  ["Background check"] = "백그라운드 확인",
  ["Blizzard has not published the riding cost yet. Type /gc mount and the cost you expect."] =
    "블리자드가 아직 탈것 비용을 발표하지 않았습니다. /gc mount 뒤에 예상 비용을 입력하세요.",
  ["Blizzard's price: %s"] = "블리자드 가격: %s",
  ["Blizzard's price: %s · %d s left"] = "블리자드 가격: %s · %d초 남음",
  ["Bought"] = "구매함",
  ["Breakeven is the lowest price that still returns your cost after the Auction House cut. Selling under it loses money."] =
    "손익분기점은 수수료를 내고도 매입가를 회수하는 최저 가격입니다. 그 아래로 팔면 손해입니다.",
  ["Bundled %s data"] = "내장된 %s 데이터",
  ["Bundled data"] = "내장된 데이터",
  ["Buy"] = "구매",
  ["Buy it whole instead"] = "통째로 구매하기",
  ["Buy less"] = "적게 사기",
  ["Buy: %s · %d lines · %d to buy · %d at the vendor · spent %s · left ~%s"] = "구매: %s · %d줄 · 구매 %d · 상인 %d · 지출 %s · 남음 ~%s",
  ["Buy: no run selected."] = "구매: 선택한 목록 없음.",
  ["CANCEL %d"] = "취소 %d",
  ["CANCEL LOT?"] = "물량 취소?",
  ["CANCELLING…"] = "취소 중…",
  ["CONFIRM"] = "확인",
  ["COST"] = "원가",
  ["Can't price this"] = "가격을 낼 수 없음",
  ["Cancel"] = "취소",
  ["Cancel lot"] = "물량 취소",
  ["Cancel lot?"] = "물량 취소?",
  ["Cancel this lot and lose its deposit. Click again to confirm"] =
    "이 물량을 취소하고 등록비를 잃습니다. 다시 클릭하면 확정됩니다",
  ["Cancel timed out"] = "취소 시간이 초과되었습니다",
  ["Cancelling lot…"] = "물량 취소 중…",
  ["Cancels this live auction. It does NOT relist it. The deposit is forfeit and the items come back by mail; list them again from this row once they arrive."] =
    "진행 중인 이 경매를 취소합니다. 다시 등록하지는 않습니다. 등록비는 돌려받지 못하고 물품은 우편으로 돌아옵니다; 도착하면 이 줄에서 다시 등록하세요.",
  ["Cannot post this position"] = "이 항목은 등록할 수 없습니다",
  ["Cannot remove this entry"] = "이 기록은 삭제할 수 없습니다",
  ["Cannot repost this lot"] = "이 물량은 다시 등록할 수 없습니다",
  ["Cap for %s"] = "%s 가격 상한",
  ["Cap: %d%%"] = "상한: %d%%",
  ["Capped by how fast this actually sells, not by your wallet."] = "지갑이 아니라 실제 판매 속도가 수량을 제한합니다.",
  ["Change the cap…"] = "상한 변경…",
  ["Cheaper listings remain, but at this item's pace they sell through within hours."] =
    "더 싼 매물이 남아 있지만, 이 아이템의 속도라면 몇 시간 안에 소진됩니다.",
  ["Check"] = "확인",
  ["Check re-derives it against the live order book before any gold moves, and can still land lower (or refuse) if the market has moved since your last import."] =
    "확인은 골드가 움직이기 전에 실시간 호가로 다시 계산하며, 마지막 가져오기 이후 시장이 바뀌었다면 더 낮게 나오거나 거부할 수 있습니다.",
  ["Checked against the live order book a moment ago."] = "방금 실시간 호가창과 대조했습니다.",
  ["Checked: %d of the top %d on screen"] = "확인: %d개 (화면 상위 %d개 중)",
  ["Checking prices…"] = "가격 확인 중…",
  ["Checking prices: waiting for the Auction House…"] = "가격 확인 중: 경매장을 기다리는 중…",
  ["Checking this item's price…"] = "이 아이템의 가격을 확인하는 중…",
  ["Checking..."] = "확인 중...",
  ["Clear to buy"] = "구매해도 좋음",
  ["Click Confirm to post"] = "확인을 눌러 등록하세요",
  ["Clicking again cancels the live auction. It does not relist it: the deposit is forfeit, and the items return by mail rather than straight into your bags."] =
    "한 번 더 누르면 진행 중인 경매가 취소됩니다. 다시 등록되지는 않습니다: 등록비는 돌려받지 못하고, 물품은 가방이 아니라 우편으로 돌아옵니다.",
  ["Clicking again deletes this hand-entered cost for good."] =
    "한 번 더 누르면 직접 입력한 이 매입가가 영구히 삭제됩니다.",
  ["Close"] = "닫기",
  ["Companion keeps prices fresh: /goldcap companion"] =
    "Companion이 시세를 자동으로 갱신합니다. /goldcap companion",
  ["Companion sync rejected:"] = "Companion 동기화가 거부됨:",
  ["Confirm"] = "확인",
  ["Confirm the cancel"] = "취소 확인",
  ["Confirm the removal"] = "삭제 확인",
  ["Copy vendor list"] = "상인 목록 복사",
  ["Cost per unit"] = "개당 매입가",
  ["Cost unknown for %d of %d"] = "원가 모름: %d개 / 전체 %d개",
  ["Costs more than your per-buy wallet limit allows."] = "1회 구매 한도보다 비쌉니다.",
  ["Could not read that amount. Type it like 12g 50s."] = "금액을 읽을 수 없습니다. 12g 50s처럼 입력하세요.",
  ["Don't skip"] = "건너뛰지 않기",
  ["Everything here is bought"] = "여기서는 모두 구매함",
  ["From goldcap.gg: manage it there"] = "goldcap.gg 목록: 거기서 관리하세요",
  ["GoldCap now counts what drops from what you loot, for drop rates on goldcap.gg. It keeps the names of creatures, objects and places, never the names of players. The Companion shares it once that part is released. Type /gc loot off to stop."] =
    "이제 GoldCap이 전리품에서 무엇이 나오는지 세어 goldcap.gg의 드롭률에 씁니다. 생물, 사물, 장소의 이름은 저장하지만 플레이어의 이름은 절대 저장하지 않습니다. 해당 기능이 공개되면 Companion이 공유합니다. 멈추려면 /gc loot off를 입력하세요.",
  ["With the Companion paired, your farm sessions go to goldcap.gg. Where to farm > My farms shows them with gold an hour by place, and they count in gold an hour by place for everyone. Sent: time, zones and dungeons, the spots on the map where you looted, loot, level, class, mining and herbalism skill and group size, never your character's name. The sessions already kept go too."] =
    "Companion이 연결되어 있으면 파밍 기록이 goldcap.gg로 전송됩니다. 파밍 장소 > 내 파밍에서 장소별 시간당 골드와 함께 볼 수 있으며, 모두가 보는 장소별 시간당 골드에도 반영됩니다. 보내는 정보는 시간, 지역과 던전, 지도에서 전리품을 얻은 위치, 전리품, 레벨, 직업, 채광과 약초채집 숙련도, 파티 인원이며 캐릭터 이름은 절대 보내지 않습니다. 이미 저장된 기록도 전송됩니다.",
  ["With the Companion paired, your farms show on goldcap.gg, in Where to farm > My farms, with gold an hour by place. They also count in everyone's gold an hour by place, never with your character's name."] =
    "Companion이 연결되어 있으면 내 파밍이 goldcap.gg의 파밍 장소 > 내 파밍에 장소별 시간당 골드와 함께 표시됩니다. 모두가 보는 장소별 시간당 골드에도 반영되며, 캐릭터 이름은 절대 보내지 않습니다.",
  ["Turn it off in %s."] =
    "%s에서 끌 수 있습니다.",
  ["Share farm sessions"] =
    "파밍 기록 공유",
  ["Sharing off"] =
    "공유 꺼짐",
  ["Farm sessions are no longer shared."] =
    "파밍 기록을 더 이상 공유하지 않습니다.",
  ["Items in your bags that fetch more on the auction house than at a vendor: %d (%s more)."] =
    "상인보다 경매장에서 더 비싼 가방 속 아이템: %d개 (%s 더).",
  ["Items still loading: %d. Open this again in a moment."] = "아직 불러오는 아이템: %d개. 잠시 후 다시 여세요.",
  ["Loot counting is off. Type /gc loot clear to remove what was recorded."] =
    "전리품 집계가 꺼져 있습니다. 기록된 내용을 지우려면 /gc loot clear를 입력하세요.",
  ["Loot counting is on."] = "전리품 집계가 켜져 있습니다.",
  ["Loot record cleared."] = "전리품 기록을 지웠습니다.",
  ["Market"] = "시세",
  ["Mount cost cleared."] = "탈것 비용을 지웠습니다.",
  ["Mount cost set to %s."] = "탈것 비용을 %s(으)로 설정했습니다.",
  ["No scan with gear in it yet. Open the auction house and let GoldCap scan it."] =
    "아직 장비가 담긴 스캔이 없습니다. 경매장을 열어 GoldCap이 스캔하게 하세요.",
  ["No stat weights for your class yet. Set them like this: /gc weights STR 1 STA 0.5"] =
    "직업의 능력치 가중치가 아직 없습니다. 이렇게 설정하세요: /gc weights STR 1 STA 0.5",
  ["Nothing on the auction house beats what you wear at your level."] = "경매장에 현재 레벨에서 착용 장비보다 나은 것이 없습니다.",
  ["Nothing on this list matches."] = "이 목록에 맞는 항목이 없습니다.",
  ["Over cap"] = "상한 초과",
  ["PRICE EACH"] = "개당 가격",
  ["Play a little longer for an estimate of your pace."] = "속도를 추정하려면 조금 더 플레이하세요.",
  ["RAISE CAP TO %s"] = "상한 올리기: %s",
  ["SET CAP TO %s"] = "상한 설정: %s",
  ["ROAD TO 40"] = "40레벨까지",
  ["Raise cap to %s"] = "상한을 %s(으)로 올리기",
  ["Restore %s"] = "%s 복원",
  ["Road to 40 with GoldCap: %s of %s for my mount (%d%%)."] = "GoldCap과 함께 40레벨까지: 내 탈것 %s / %s (%d%%).",
  ["Road to 40: %s of %s (gold %s, bags %s)."] = "40레벨까지: %s / %s (골드 %s, 가방 %s).",
  ["Road to 40: you have %s (gold %s, bags %s)."] = "40레벨까지: 보유 %s (골드 %s, 가방 %s).",
  ["Runs"] = "목록",
  ["Set cap"] = "상한 설정",
  ["Skip"] = "건너뛰기",
  ["Skip for now"] = "잠시 건너뛰기",
  ["Skipped"] = "건너뜀",
  ["Split into reagents (craft %d×)"] = "재료로 나누기 (%d회 제작)",
  ["Stat weights: %s"] = "능력치 가중치: %s",
  ["The rest is skipped for now"] = "나머지는 잠시 건너뜀",
  ["This client does not report item stats, so GoldCap cannot compare gear."] =
    "이 클라이언트는 아이템 능력치를 알려주지 않아 GoldCap이 장비를 비교할 수 없습니다.",
  ["This lot holds more units than your Max units per buy."] =
    "이 묶음은 '1회 구매 최대 수량'보다 많습니다.",
  ["Could not find the queue's next lot to cancel. Try again"] =
    "취소 대기열의 다음 물량을 찾지 못했습니다. 다시 시도하세요",
  ["DISC"] = "할인",
  ["DONE"] = "완료",
  ["Deletes a hand-entered cost you typed into Set cost, never a purchase GoldCap itself captured or matched to your mail."] =
    "매입가 입력에 직접 적은 값만 삭제합니다. GoldCap이 스스로 잡았거나 우편과 대조한 구매는 지우지 않습니다.",
  ["Discount"] = "할인",
  ["Discount vs market value from your GoldCap import"] = "GoldCap 가져오기의 시세 대비 할인율",
  ["Duration"] = "기간",
  ["Enlarge the window to see details"] = "세부 정보를 보려면 창을 키우세요",
  ["Enter a whole quantity"] = "정수 수량을 입력하세요",
  ["Enter an exact positive cost"] = "정확한 양수 원가를 입력하세요",
  ["Entry price (avg fill)"] = "진입가 (평균 체결)",
  ["Entry total"] = "진입 총액",
  ["Everything else checks out. With more gold on this character, this is a buy."] = "나머지는 모두 통과했습니다. 이 캐릭터에 골드가 더 있으면 살 만한 매물입니다.",
  ["FIFO allocations"] = "선입선출 배분",
  ["Fetching a fresh price for this item. Press Post again in a moment"] =
    "이 아이템의 최신 가격을 가져오는 중. 잠시 후 등록을 다시 누르세요",
  ["Fetching a fresh price for this lot. Press Cancel lot again in a moment"] =
    "이 물량의 최신 가격을 가져오는 중. 잠시 후 물량 취소를 다시 누르세요",
  ["Finish the pending post first"] = "진행 중인 등록을 먼저 끝내세요",
  ["Finish the pending post or repost first"] = "진행 중인 등록 또는 재등록을 먼저 끝내세요",
  ["Full pass over them: %.1fs"] = "전체 순회: %.1f초",
  ["Full pass over them: measuring..."] = "전체 순회: 측정 중...",
  ["Gold tied up"] = "묶이는 골드",
  ["GoldCap Sniper"] = "GoldCap Sniper",
  ["GoldCap can't pin down which bag stack this is"] =
    "GoldCap이 가방의 어느 묶음인지 특정하지 못했습니다",
  ["GoldCap data age"] = "GoldCap 데이터 경과",
  ["GoldCap re-checks the top %d rows against the live auction house about every %ds. Rows it refuses are hidden. Buying always stays a click you make."] =
    "GoldCap이 다시 확인하는 상위 %d 줄을 실시간 경매장과 대조합니다. 주기는 약 %d초입니다. 거부된 줄은 숨겨집니다. 구매는 언제나 직접 누르는 클릭입니다.",
  ["GoldCap value"] = "GoldCap 시세",
  ["GoldCap: Import realm prices"] = "GoldCap: 서버 시세 가져오기",
  ["GoldCap's"] = "GoldCap 가격",
  ["GoldCap's suggestion for this item, and the price it would use."] =
    "이 아이템에 대한 GoldCap의 제안과, 그때 쓸 가격.",
  ["Gone"] = "사라짐",
  ["Greyed out means the quote has aged; Post and Repost refresh it before they act."] =
    "회색이면 시세가 오래된 것입니다. 등록과 Repost는 실행 전에 시세를 갱신합니다.",
  ["HIDDEN 0"] = "숨김 0",
  ["HOLDING %d"] = "보류 %d",
  ["Held back from cancelling"] = "취소에서 보류됨",
  ["Held back from the queue"] = "대기열에서 보류됨",
  ["How many hours of normal sales a wall under your exit may hold before the deal is refused."] =
    "청산가 아래 매물벽이 평소 판매량으로 몇 시간 분량까지 버틸 수 있는지, 넘으면 거래를 거부합니다.",
  ["ITEM"] = "아이템",
  ["If it clears"] = "팔린다면",
  ["Import"] = "가져오기",
  ["Import failed:"] = "가져오기 실패:",
  ["Import from goldcap.gg to arm the sniper"] = "goldcap.gg에서 가져와 스나이퍼를 활성화하세요",
  ["Install the free GoldCap Companion to keep prices fresh automatically (/goldcap companion),"] =
    "무료 GoldCap Companion을 설치하면 시세가 자동으로 갱신됩니다 (/goldcap companion),",
  ["It is what you must beat to sell quickly, not what the item is worth. One seller in a hurry can put it far below value, and GoldCap will refuse to follow them down: see WHAT TO DO for the price it would actually post at."] =
    "이것은 빨리 팔려면 이겨야 할 가격이지, 아이템의 가치가 아닙니다. 급한 판매자 한 명이 가치보다 훨씬 낮게 내놓을 수 있으며 GoldCap은 그 아래로 따라가지 않습니다. 실제 등록 가격은 WHAT TO DO를 보세요.",
  ["It will not invent a cost from the market price, so profit stays unknown until you enter one."] =
    "시세로 매입가를 지어내지 않으므로, 입력하기 전까지 수익은 알 수 없음으로 남습니다.",
  ["Item"] = "아이템",
  ["Item %d"] = "아이템 %d",
  ["Item level %d, below the %d your price is for"] = "아이템 레벨 %d. 내 가격의 기준 %d보다 낮음",
  ["Items: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "아이템: 장비, 펫, 제작법을 가져온 지역 기준가와 비교해 가격을 매깁니다. 판매 속도는 절대 측정되지 않으므로 안전 판정을 받는 일이 없습니다. 구매는 당신 몫이며, GoldCap은 이 목록이 열려 있는 동안만 확인합니다.",
  ["Flips: gear, pets and recipes priced against the region reference from your import. Sale speed goes unmeasured, so these never clear SAFE. The buy is your call, and GoldCap only checks them while this board is open."] =
    "되팔기: 장비, 펫, 제작법을 가져온 지역 기준가와 비교해 가격을 매깁니다. 판매 속도는 절대 측정되지 않으므로 안전 판정을 받는 일이 없습니다. 구매는 당신 몫이며, GoldCap은 이 목록이 열려 있는 동안만 확인합니다.",
  ["LISTED"] = "등록됨",
  ["Language"] = "언어",
  ["Language changed. Type /reload to apply it everywhere."] =
    "언어를 바꿨습니다. 모든 곳에 적용하려면 /reload를 입력하세요.",
  ["Skin"] = "스킨",
  ["Reload now"] = "지금 다시 불러오기",
  ["the chosen skin could not be applied, so this session uses the GoldCap skin"] =
    "선택한 스킨을 적용하지 못해 이번 세션에는 GoldCap 스킨을 사용합니다",
  ["Last post may still go up. Wait a minute"] = "아직 등록될 수 있습니다. 1분 기다리세요",
  ["Level 40 reached: %s to go."] = "40레벨 도달: %s 부족합니다.",
  ["Last result: %ds ago"] = "마지막 결과: %d초 전",
  ["Last result: none yet this visit"] = "마지막 결과: 이번 방문에는 아직 없음",
  ["Listed"] = "등록 수량",
  ["Listed, all versions"] = "등록 수량, 모든 버전",
  ["Listed at %s, far below market. Repost."] = "%s에 등록됨. 시세보다 훨씬 낮습니다. 다시 등록하세요.",
  ["Listed at or under the price you set on goldcap.gg. Whether it resells is yours to judge."] =
    "goldcap.gg에서 정한 내 가격 이하로 등록되어 있습니다. 되팔 수 있을지는 직접 판단하세요.",
  ["Listings"] = "등록 수",
  ["Lists this item at the price on its row: the whole bag for a commodity, one stack for a regular item, or the number under HOW MANY."] =
    "이 아이템을 해당 줄의 가격으로 등록합니다: 상품은 가방 전체 수량을, 일반 아이템은 묶음 하나를, 또는 수량에 적은 개수를.",
  ["Live ask"] = "현재 호가",
  ["Lot cancelled; wait for it to return to bags"] = "물량을 취소했습니다. 가방으로 돌아올 때까지 기다리세요",
  ["MARKET"] = "시세",
  ["MARKET / UNIT"] = "시세 / 개",
  ["MATCH"] = "맞추기",
  ["Market per unit"] = "개당 시세",
  ["Market reference"] = "시세 기준",
  ["On %s, skip a buy unless the whole buy clears at least this much after the AH cut. Type it like 20c, 5s or 1g. 0 means no minimum."] =
    "%s에서 경매장 수수료를 뗀 후 구매 전체가 이 금액 이상 남지 않으면 구매를 건너뜁니다. 20c, 5s, 1g처럼 입력하세요. 0은 최소 없음입니다.",
  ["On %s, skip an item unless the one piece clears at least this much after the AH cut. Type it like 45s, 1g or 1g 50s. 0 means no minimum."] =
    "%s에서 경매장 수수료를 뗀 후 한 개가 이 금액 이상 남지 않으면 아이템을 건너뜁니다. 45s, 1g, 1g 50s처럼 입력하세요. 0은 최소 없음입니다.",
  ["%d found under your %s minimum profit."] = "%d개가 최소 수익 %s 미만입니다.",
  ["Lower it in Settings to see them."] = "설정에서 낮추면 볼 수 있습니다.",
  ["%d hidden: under your %s minimum profit"] = "%d개 숨김. 최소 수익 %s 미만",
  ["Type it with a unit: 50c, 5s or 1g"] = "단위와 함께 입력하세요: 50c, 5s, 1g",
  ["To buy"] = "구매할 것",
  ["To craft"] = "제작할 것",
  ["Total: %s"] = "합계: %s",
  ["Unknown stat %s. Use one of: %s"] = "알 수 없는 능력치 %s. 다음 중 하나를 쓰세요: %s",
  ["Upgrades for your gear on the auction house: %d. Type /gc upgrades to see them."] =
    "경매장의 장비 업그레이드: %d개. /gc upgrades를 입력해 확인하세요.",
  ["Use the default cap"] = "기본 상한 사용",
  ["At 5% or more, a lead under the vendor price may spend half your wallet, one under the market a quarter, or this share if larger."] =
    "5% 이상일 때 상인 가격보다 싼 매물은 지갑의 절반, 시세보다 싼 매물은 4분의 1까지 쓸 수 있고, 이 비율이 더 크면 이 비율까지 씁니다.",
  ["Missing cost"] = "매입가 없음",
  ["NO LIVE PRICE YET"] = "아직 실시간 가격 없음",
  ["YOUR LISTS"] = "내 목록",
  ["NOTHING TO CANCEL"] = "취소할 것 없음",
  ["Needs a live price check before it can be bought."] = "구매하려면 먼저 실시간 시세 확인이 필요합니다.",
  ["Needs gold"] = "골드 필요",
  ["Never spend more than this share of your gold on one purchase."] = "한 번의 구매에 소지금의 이 비율을 넘게 쓰지 않습니다.",
  ["No answer yet, listening for a minute"] = "아직 응답 없음. 1분 더 기다립니다",
  ["No deals passed the safety checks right now."] = "지금은 안전 확인을 통과한 거래가 없습니다.",
  ["No deals to show, and no realm prices yet."] = "표시할 거래가 없습니다. 서버 시세도 아직 없습니다.",
  ["No deals yet."] = "아직 거래가 없습니다.",
  ["No exact auction key"] = "정확한 경매 키가 없습니다",
  ["No exact bag stack"] = "정확한 가방 묶음이 없습니다",
  ["No exact bag variant"] = "정확한 가방 변형이 없습니다",
  ["No live listings came back for this item."] = "이 아이템의 실시간 매물이 하나도 오지 않았습니다.",
  ["No region reference for this item yet. Import again once goldcap.gg publishes one."] =
    "이 아이템의 지역 기준가가 아직 없습니다. goldcap.gg에 기준가가 올라오면 다시 가져오세요.",
  ["No safe resale price could be worked out."] = "안전한 재판매 가격을 산출할 수 없었습니다.",
  ["No sales data for this item."] = "이 아이템의 판매 데이터가 없습니다.",
  ["Not enough gold on this character to buy what GoldCap finds"] = "이 캐릭터의 골드로는 GoldCap이 찾은 매물을 살 수 없음",
  ["Not enough gold for these finds. Your bags fetch %s on the auction house: post them on SELL."] = "찾은 매물을 살 골드가 부족합니다. 가방의 물건은 경매장에서 %s에 팔립니다. SELL에서 등록하세요.",
  ["Not enough units on the Auction House to fill that quantity."] = "경매장에 그 수량을 채울 만큼의 물량이 없습니다.",
  ["The deposit outweighs the gain and is lost if unsold"] = "등록비가 이익보다 크고, 팔리지 않으면 잃습니다",
  ["Nothing is being held back."] = "보류된 것이 없습니다.",
  ["Nothing left to sell against after this buy, so there is no exit price."] =
    "이번 구매 뒤에는 되팔 상대 물량이 남지 않아 매도 기준가가 없습니다.",
  ["Nothing listed matches the item level the reference price was measured on."] =
    "기준 가격을 측정한 아이템 레벨에 맞는 매물이 없습니다.",
  ["Nothing listed on the AH right now"] = "지금 경매장에 등록된 것이 없습니다",
  ["Nothing to sell"] = "판매할 것 없음",
  ["Nothing in your bags to list. Buy on the Deals tab or pick up your mail: anything you can sell shows up here with a price ready."] =
    "가방에 등록할 물건이 없습니다. Deals 탭에서 구매하거나 우편을 받으세요. 판매할 수 있는 물건은 가격과 함께 여기에 표시됩니다.",
  ["No auctions up"] = "등록된 경매 없음",
  ["No live auctions on this character. What you post shows up here, with what to cancel and what to leave."] =
    "이 캐릭터에는 진행 중인 경매가 없습니다. 등록한 물건이 여기에 표시되며, 취소할 것과 둘 것을 알려 드립니다.",
  ["No match"] = "결과 없음",
  ["Nothing on this deck matches that search. Clear the box to see everything."] =
    "이 탭에는 검색과 일치하는 항목이 없습니다. 검색창을 비우면 모두 볼 수 있습니다.",
  ["Still pricing"] = "가격 조회 중",
  ["The auction house is still answering. Items show up here as their prices arrive."] =
    "경매장이 아직 응답하는 중입니다. 가격이 도착하는 대로 물건이 여기에 표시됩니다.",
  ["Every cost is known"] = "모든 원가 확인됨",
  ["Every item in your bags already has what you paid on record. Turn off NO COST to see them all."] =
    "가방의 모든 물건에 구매 가격이 이미 기록되어 있습니다. 모두 보려면 NO COST를 끄세요.",
  ["Nothing queued to cancel"] = "취소 대기열이 비었습니다",
  ["Nothing queued to post"] = "등록 대기열이 비었습니다",
  ["Nothing to remove"] = "삭제할 것이 없습니다",
  ["ON THE AUCTION HOUSE"] = "경매장에 올린 것",
  ["One-shot scan of the entire Auction House via paged browse queries. Takes roughly 15-60 seconds on busy realms. No cooldown: rescan anytime."] =
    "페이지 단위 조회로 경매장 전체를 한 번 검색합니다. 소요 시간은 붐비는 서버에서 약 15~60초입니다. 대기시간 없음: 언제든 다시 검색하세요.",
  ["Open the Auction House first."] = "먼저 경매장을 여세요.",
  ["Open the Auction House to begin scanning."] = "검색을 시작하려면 경매장을 여세요.",
  ["Open the deals board. /gc for commands."] = "거래 목록을 엽니다. 명령어는 /gc.",
  ["POSTING…"] = "등록 중…",
  ["PRICE"] = "가격",
  ["PRICE ROSE %.1fx"] = "가격이 %.1f배 올랐습니다",
  ["PRICED TOO LOW %d"] = "너무 낮은 가격 %d",
  ["PRICING…"] = "시세 확인 중…",
  ["PROFIT"] = "수익",
  ["PROFIT / UNIT"] = "수익 / 개",
  ["Pair or update the GoldCap Companion to see profit from goldcap.gg"] =
    "goldcap.gg의 수익을 보려면 GoldCap Companion을 연결하거나 갱신하세요",
  ["Paste your realm string from goldcap.gg and press Import."] =
    "goldcap.gg의 서버 문자열을 붙여넣고 Import를 누르세요.",
  ["Per-unit price of this auction"] = "이 경매의 개당 가격",
  ["Coins"] =
    "동전",
  ["Whisper"] =
    "귓속말",
  ["Map ping"] =
    "지도 신호",
  ["Ready check"] =
    "전투 준비 확인",
  ["Position scope changed"] = "항목 범위가 바뀌었습니다",
  ["Post"] = "등록",
  ["Post above the cheapest"] = "최저가보다 높게 등록",
  ["Post confirmation expired"] = "등록 확인이 만료되었습니다",
  ["SELL: post next"] = "SELL: 다음 아이템 등록",
  ["SELL: next item"] = "SELL: 다음 아이템",
  ["SELL: previous item"] = "SELL: 이전 아이템",
  ["SELL: skip item"] = "SELL: 아이템 건너뛰기",
  ["Posted"] = "등록됨",
  ["Posting failed"] = "등록에 실패했습니다",
  ["Posting unavailable"] = "등록할 수 없습니다",
  ["Posting…"] = "등록 중…",
  ["Press Full Scan to find deals."] = "거래를 찾으려면 검색을 누르세요.",
  ["Press Scan to search the whole auction house once, or Auto to keep scanning."] =
    "경매장 전체를 한 번 검색하려면 검색을, 계속 검색하려면 자동을 누르세요.",
  ["Previous removal selection cleared"] = "이전 삭제 선택을 해제했습니다",
  ["Previous repost selection cleared"] = "이전 재등록 선택을 해제했습니다",
  ["Price"] = "가격",
  ["Priced from bundled sample data, not from your realm."] =
    "함께 포함된 샘플 데이터 기준이며, 당신의 서버 시세가 아닙니다.",
  ["Prices up to date"] = "시세가 최신입니다",
  ["Prices up to date · %d did not answer"] = "시세가 최신입니다 · %d건은 응답 없음",
  ["Pricing %d/%d…"] = "가격 조회 %d/%d…",
  ["Pricing paused while you use the Auction House"] = "경매장을 사용하는 동안 가격 조회 일시 중지",
  ["Pricing…"] = "조회 중…",
  ["Profit"] = "수익",
  ["Profit per unit"] = "개당 수익",
  ["No profit figure for this sale."] = "이 판매에는 수익 수치가 없습니다.",
  ["Purchases are turned off in this build."] = "이 빌드에서는 구매가 꺼져 있습니다.",
  ["Press Buy again to buy this quantity"] = "이 수량을 구매하려면 구매를 다시 누르세요",
  ["QTY"] = "수량",
  ["Quantity exceeds missing units"] = "수량이 부족분을 초과합니다",
  ["Quantity is capped by how fast this item actually sells."] = "수량은 이 아이템이 실제로 팔리는 속도에 의해 제한됩니다.",
  ["REFRESH"] = "새로고침",
  ["Reason"] = "이유",
  ["Refresh"] = "새로고침",
  ["Refresh waiting for prior result"] = "이전 결과를 기다리는 중입니다",
  ["Refreshing listings…"] = "등록 목록 갱신 중…",
  ["Refuse a buy when the price fell more than this in the last 24 hours: it may keep falling."] =
    "최근 24시간 동안 가격이 이보다 더 떨어졌으면 구매를 거부합니다. 계속 떨어질 수 있습니다.",
  ["Refused so far: %d"] = "지금까지 거부: %d건",
  ["Removal confirmation expired"] = "삭제 확인이 만료되었습니다",
  ["Remove"] = "삭제",
  ["Remove this cost"] = "이 매입가 삭제",
  ["Remove?"] = "삭제할까요?",
  ["Removed"] = "삭제됨",
  ["Removed %d entries"] = "%d개 항목 삭제됨",
  ["Removes every entered-by-hand purchase in this run. Click again to confirm"] =
    "이 묶음에서 직접 입력한 구매를 모두 삭제합니다. 다시 클릭하면 확정됩니다",
  ["Removes this entered-by-hand purchase. Click again to confirm"] =
    "직접 입력한 이 구매를 삭제합니다. 다시 클릭하면 확정됩니다",
  ["Repost confirmation expired"] = "재등록 확인이 만료되었습니다",
  ["SAFE +%s"] = "안전 +%s",
  ["SAFE = the live check approved this buy, at the profit shown"] =
    "안전 = 실시간 확인이 이 구매를 승인했습니다, 표시된 수익 기준",
  ["SCAN"] = "검색",
  ["SCANNING…"] = "검색 중…",
  ["Sales are costed from your oldest units first"] = "판매 원가는 가장 오래된 물량부터 차감됩니다",
  ["Search"] = "검색",
  ["Sales evidence"] = "판매 신뢰도",
  ["Sell it on the AH"] = "경매장에 판매하세요",
  ["Sell it on the AH (deposit not counted)"] = "경매장에 판매하세요 (등록비 미포함)",
  ["Sell it to a vendor"] = "상인에게 파세요",
  -- Tooltip (WoW: Forever), under "Sell it on the AH": the cheapest lot is not under what the item
  -- sold for lately, or it is this many percent under it (a fact, not a forecast).
  ["Sell now: the price is not below recent sales"] = "지금 파세요: 가격이 최근 판매가보다 낮지 않습니다",
  ["The price is %d%% below recent sales"] = "가격이 최근 판매가보다 %d%% 낮습니다",
  -- Tooltip (WoW: Forever): whether a piece is an upgrade for the character looking. The first %s
  -- is what changes ("+3 Agility, -1 Stamina"), the second the worn piece's name.
  ["Upgrade: %s over your %s"] = "업그레이드: %s (착용 중인 %s 대비)",
  ["Upgrade: %s, nothing worn there"] = "업그레이드: %s, 해당 부위에 착용한 장비 없음",
  ["%s DPS"] = "초당 공격력 %s",
  ["%s (%s)"] = "%s (%s)",
  ["Speed %s to %s"] = "공격 속도 %s에서 %s로",
  ["You can wear it in %d levels"] = "%d레벨 후 착용 가능",
  ["You can wear it next level"] = "다음 레벨에 착용 가능",
  ["Not an upgrade for your %s: nothing here you use"] = "%s에게는 업그레이드가 아님: 사용하는 능력치가 없습니다",
  ["Sell-through"] = "판매 소진율",
  ["Sellers"] = "판매자",
  ["Sells too rarely: you would be holding it for a long time."] = "너무 드물게 팔립니다. 오래 들고 있게 됩니다.",
  ["Set cost"] = "원가 입력",
  ["Settings"] = "설정",
  ["Skip a buy unless it clears at least this much after the AH cut."] =
    "경매장 수수료를 뗀 후에도 이 금액 이상 남지 않으면 구매를 건너뜁니다.",
  ["Skip a buy unless the profit is at least this share of what you pay."] =
    "수익이 지불액의 이 비율 이상이 아니면 구매를 건너뜁니다.",
  ["Snapshot value"] = "스냅숏 가치",
  ["Sold per day"] = "일일 판매량",
  ["Sold in the last 24h"] = "24시간 판매량",
  ["Sold/day"] = "일일 판매량",
  ["Sort by it to decide what to Check first, not to decide what to buy."] =
    "무엇을 살지가 아니라, 무엇을 먼저 확인할지 정할 때 이 기준으로 정렬하세요.",
  ["Source"] = "출처",
  ["Source age"] = "자료 경과 시간",
  ["Game language"] = "게임 언어",
  ["Status"] = "상태",
  ["DEALS: next step"] = "DEALS: 다음 단계",
  ["DEALS: next deal"] = "DEALS: 다음 거래",
  ["DEALS: previous deal"] = "DEALS: 이전 거래",
  ["DEALS: hide deal"] = "DEALS: 거래 숨기기",
  ["Buy with the mouse wheel"] = "마우스 휠로 구매",
  ["To post"] = "등록 대상",
  ["My lots"] = "내 물량",
  ["READY"] = "준비됨",
  ["NO COST"] = "원가 없음",
  ["WHEEL"] = "휠",
  ["Lit: each turn of the mouse wheel anywhere on this tab buys the deal framed in gold, once its lightning mark has been up for half a second. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "켜짐: 이 탭 어디서든 마우스 휠을 돌리면 금색 테두리의 거래를 구매합니다. 번개 표시가 0.5초 동안 보인 뒤에 구매됩니다. 꺼짐: 휠로 목록을 스크롤합니다. 경매장을 열 때마다 다시 꺼집니다.",
  ["The wheel buys. Press the button to scroll again"] = "휠로 구매합니다. 버튼을 누르면 다시 스크롤합니다",
  ["On: BUY in the DEALS list buys at once while it shows a lightning mark, a moment after your pointer comes onto the row. If you press sooner, the button reads “...” until the mark comes up: press again to buy. The buy window opens only if something changed. When off, BUY always opens the buy window."] =
    "켜면 DEALS 목록의 구매 버튼에 번개 표시가 있는 동안 바로 구매합니다. 표시는 마우스 포인터를 줄에 올리고 잠시 뒤에 나타납니다. 그 전에 누르면 표시가 나타날 때까지 버튼에 “...”이 보이고, 다시 누르면 구매합니다. 구매 창은 무언가 바뀌었을 때만 열립니다. 끄면 구매 버튼은 항상 구매 창을 엽니다.",
  ["Buying"] = "구매 중",
  ["Post with the mouse wheel"] = "마우스 휠로 등록",
  ["Lit: each turn of the mouse wheel anywhere on this tab posts the item framed in gold, once it has been there for half a second. Rest the cursor on another item and the wheel posts that one. An item that would lose you money, or one the game asks you to confirm, is passed over. Dark: the wheel scrolls the list. It is dark again each time you open the auction house."] =
    "켜짐: 이 탭 어디서든 마우스 휠을 돌리면 금색 테두리의 아이템을 등록합니다. 아이템이 0.5초 동안 보인 뒤에 등록됩니다. 다른 아이템 위에 커서를 올려 두면 휠이 그 아이템을 등록합니다. 팔면 손해를 보는 아이템이나 게임이 확인을 요청하는 아이템은 건너뜁니다. 꺼짐: 휠로 목록을 스크롤합니다. 경매장을 열 때마다 다시 꺼집니다.",
  ["The wheel posts. Press the button to scroll again"] = "휠로 등록합니다. 버튼을 누르면 다시 스크롤합니다",
  ["Passed over %s: %s"] = "%s 건너뜀: %s",
  ["the game asks you to confirm it"] = "게임이 확인을 요청합니다",
  ["Stress exit unit"] = "스트레스 청산 단가",
  ["Stress profit"] = "스트레스 수익",
  ["THE BOOK"] = "호가창",
  ["TREND"] = "추세",
  ["Tell GoldCap what you actually paid for these units."] = "이 물량을 실제로 얼마에 샀는지 GoldCap에 알려 주세요.",
  ["The Auction House would not quote a deposit, so the cost is unknown."] =
    "경매장이 등록비를 알려주지 않아 비용을 알 수 없습니다.",
  ["The Companion is syncing, but this addon could not read what it wrote:"] =
    "Companion은 동기화 중이지만, 이 애드온이 기록된 내용을 읽지 못했습니다:",
  ["The auction house did not answer. Try again"] = "경매장이 응답하지 않았습니다. 다시 시도하세요",
  ["The board tiered this off the imported snapshot. The live book does not back it."] =
    "목록은 가져온 스냅숏으로 등급을 매겼습니다. 실시간 호가창은 이를 뒷받침하지 않습니다.",
  ["The button waits a moment before it can be pressed, so this is never an accidental double-click."] =
    "버튼은 잠시 뒤에야 눌립니다. 실수로 두 번 클릭해도 실행되지 않습니다.",
  ["The cancel did not go through: the lot is still listed"] = "취소가 처리되지 않았습니다. 물량이 아직 등록되어 있습니다",
  ["The cheapest listing is no longer far enough under the reference price."] =
    "가장 싼 매물이 더 이상 기준 가격보다 충분히 낮지 않습니다.",
  ["Another copy of this item is already up for less. Posted under it, this buy makes too little for the risk."] =
    "같은 아이템이 이미 더 싸게 올라와 있습니다. 그보다 싸게 올리면 위험에 비해 이익이 너무 적습니다.",
  ["Waiting for a fresh look at this piece's market."] =
    "이 아이템의 시세를 새로 확인하는 중입니다.",
  ["The cheapest price somebody ELSE is currently asking, from a live Auction House query. Your own listings are excluded, so the number never chases itself downwards."] =
    "실시간 경매장 조회에서 다른 사람이 부르는 가장 싼 가격입니다. 본인 등록분은 제외되므로 이 숫자가 스스로를 따라 내려가지 않습니다.",
  ["The data for this item is malformed, so GoldCap refuses to guess."] =
    "이 아이템의 데이터가 손상되어 GoldCap이 추측하지 않습니다.",
  ["The liquidity data is not reliable enough to act on."] = "유동성 데이터가 판단 근거로 삼기엔 신뢰도가 낮습니다.",
  ["The market value is an estimate, not a measurement."] = "시세는 측정값이 아니라 추정값입니다.",
  ["The most units one purchase may take. How fast the item sells can still make it fewer."] =
    "한 번의 구매로 살 수 있는 최대 수량입니다. 아이템이 팔리는 속도에 따라 더 적어질 수 있습니다.",
  ["The price data is over three hours old. Sync the Companion, then /reload. The addon only reads its data when the UI loads."] =
    "시세 데이터가 세 시간이 넘었습니다. Companion을 동기화한 뒤 /reload 하세요. 애드온은 UI를 불러올 때만 데이터를 읽습니다.",
  ["The price is checked. How fast this sells is not measured anywhere, so this one is yours to judge."] =
    "가격은 확인했습니다. 얼마나 빨리 팔리는지는 어디에서도 측정되지 않으니 직접 판단하세요.",
  ["The price is falling; buying into it is how you get stuck."] =
    "가격이 내려가는 중입니다. 여기서 사면 물리기 딱 좋습니다.",
  ["The price is the last quote, up to two minutes old. If it moves before you confirm, the post is dropped rather than sent at the old price."] =
    "가격은 마지막으로 받아온 값으로, 최대 2분 전의 것입니다. 확인하기 전에 값이 바뀌면 옛 가격으로 보내지 않고 등록을 포기합니다.",
  ["The price moved: part of this quote may be above your price"] =
    "가격이 바뀌었습니다. 이 견적의 일부가 내 가격보다 비쌀 수 있습니다",
  ["The price moved and the trade is no longer safe."] = "가격이 움직여 더 이상 안전한 거래가 아닙니다.",
  ["The profit does not clear your minimum once the 5% cut and deposit are paid."] =
    "5% 수수료와 등록비를 내고 나면 설정한 최소 수익에 미치지 못합니다.",
  ["What this buy would make is under your minimum profit."] =
    "이 구매로 얻는 수익이 설정한 최소 수익보다 적습니다.",
  ["There is no undo. Clicking asks for a second click to confirm."] =
    "되돌릴 수 없습니다. 한 번 누르면 확인을 위해 한 번 더 눌러야 합니다.",
  ["This is a realm item, and GoldCap only verifies commodity prices."] =
    "서버 전용 아이템이며, GoldCap은 상품(commodity) 시세만 검증합니다.",
  ["Too few sellers to read a real price."] = "판매자가 너무 적어 실제 시세를 읽을 수 없습니다.",
  ["Too little of what is listed actually sells."] = "등록된 물량 중 실제로 팔리는 비율이 너무 낮습니다.",
  ["Too little price history to trust the value."] = "가격 기록이 너무 적어 이 값을 믿을 수 없습니다.",
  ["Total cost to buy this auction"] = "이 경매를 사는 총 비용",
  ["Type a price in gold, or clear the box to use GoldCap's"] =
    "골드 단위로 가격을 입력하거나, 칸을 비우면 GoldCap 가격을 씁니다",
  ["UNDERCUT"] = "한 단계 밑",
  ["UNDERCUT %d"] = "밀린 물량 %d",
  ["UNIT"] = "단가",
  ["Unit price"] = "단가",
  ["Unknown"] = "알 수 없음",
  ["Unknown item"] = "알 수 없는 아이템",
  ["Unknown means the cost side is incomplete. Fill it in with Set cost."] =
    "알 수 없음은 매입가가 다 채워지지 않았다는 뜻입니다. 매입가 입력으로 채우세요.",
  ["VERDICT"] = "판정",
  ["Verdict"] = "판정",
  ["WAITING FOR THE AUCTION HOUSE %d"] = "경매장 대기 중 %d",
  ["WATCH"] = "관찰",
  ["WATCH (computed SAFE)"] = "WATCH (계산상 안전)",
  ["WATCH = the live check refused it. Hover the row for the reason"] =
    "관찰 = 실시간 확인이 거절했습니다. 줄에 마우스를 올리면 이유가 나옵니다",
  ["WHAT TO DO"] = "할 일",
  ["WHAT YOU PAID"] = "내가 지불한 값",
  ["Waiting for Auction House…"] = "경매장을 기다리는 중…",
  ["Waiting for a live price"] = "실시간 가격을 기다리는 중",
  ["Waiting for the Auction House…"] = "경매장을 기다리는 중…",
  ["Waiting for the purchase to finish…"] = "구매가 끝나기를 기다리는 중…",
  ["Watching closely: %d item%s"] = "자세히 주시 중: 아이템 %d개%s",
  ["Watching: pinned, but not a deal right now"] = "주시 중: 고정했지만 지금은 거래가 아닙니다",
  ["What one of these actually cost you, averaged over the purchases still on hand."] =
    "아직 보유 중인 매입 건들을 평균해서, 한 개가 실제로 얼마였는지.",
  ["What to do"] = "무엇을 할지",
  ["What you clear on one unit if it sells at the market price: sale price, minus the 5% Auction House cut, minus your cost."] =
    "시세에 팔렸을 때 한 개로 남는 돈: 판매가에서 경매장 수수료 5%와 매입가를 뺀 값.",
  ["Won't buy"] = "사지 않음",
  ["Worst case back"] = "최악의 경우 회수",
  ["YOUR LOTS"] = "내 물량",
  ["YOUR PRICE"] = "내 가격",
  ["You can pay for it now."] = "지금 바로 낼 수 있습니다.",
  ["You get"] = "받는 금액",
  ["You paid"] = "구매가",
  ["You pay"] = "지불 금액",
  ["You would get"] = "받게 될 금액",
  ["You would pay"] = "지불할 금액",
  ["Your call"] = "당신의 판단",
  ["Your cap"] = "내 상한",
  ["Your gold has not grown lately, so there is no pace to estimate."] = "최근 골드가 늘지 않아 속도를 추정할 수 없습니다.",
  ["Your minimum"] = "내 최소 기준",
  ["Your price"] = "내 가격",
  ["a purchase landed that GoldCap could not attribute"] = "GoldCap이 어느 줄인지 알 수 없는 구매가 들어옴",
  ["a purchase landed that GoldCap could not price"] = "GoldCap이 가격을 알 수 없는 구매가 들어옴",
  ["a unit, at or under your price of %s"] = "개당 가격, 내 가격 %s 이하",
  ["a vendor sells it"] = "상인이 판매",
  ["a vendor sells it for %s each"] = "상인이 개당 %s에 판매",
  ["a vendor sells it for %s each · the auction house asks %s"] = "상인이 개당 %s에 판매 · 경매장은 %s",
  ["alert group · %d hits"] = "알림 그룹 · %d건 발견",
  ["already in your bags and bank"] = "이미 가방과 은행에 있음",
  ["another purchase is in flight"] = "다른 구매가 진행 중입니다",
  ["at a vendor"] = "상인 판매",
  ["at a vendor · %s each"] = "상인 판매 · 개당 %s",
  ["bought"] = "구매함",
  ["buy %d of %d"] = "%d/%d개 구매",
  ["buy %d of %d, have %d in bags and bank"] = "%d/%d개 구매, 가방과 은행에 %d개",
  ["buying..."] = "구매 중...",
  ["cap: alert target"] = "상한: 알림 목표가",
  ["cheapest seen %s"] = "최저가 %s",
  ["confirming..."] = "확인 중...",
  ["craft"] = "제작",
  ["craft it for %s each"] = "개당 %s에 제작",
  ["craft it for %s each · %s here"] = "개당 %s에 제작 · 여기서는 %s",
  ["craft it yourself"] = "직접 제작하세요",
  ["craft it · %s each"] = "제작 · 개당 %s",
  ["craft it: %s = %s each"] = "제작: %s = 개당 %s",
  ["deals %s · items %s · filtered %s"] = "거래 %s · 아이템 %s · 제외 %s",
  ["deals %s · items %s"] = "거래 %s · 아이템 %s",
  ["the server cut the full scan short: deals from lowest prices only"] =
    "서버가 전체 스캔을 잘랐습니다: 최저가만으로 찾은 거래",
  ["done"] = "완료",
  ["from %s"] = "%s의 목록",
  ["in bags %d · in bank %d"] = "가방 %d · 은행 %d",
  ["in bags %d · in bank %d · in the mailbox %d"] = "가방 %d · 은행 %d · 우편함 %d",
  ["includes %d for crafting %s"] = "%d개는 %s 제작용",
  ["no answer. Check your mail"] = "응답 없음. 우편함을 확인하세요",
  ["nothing at or under your cap of %s"] = "상한 %s 이하 매물 없음",
  ["nothing on offer"] = "매물 없음",
  ["on %s"] = "%s 서버",
  ["over your cap"] = "상한 초과",
  ["plan updated on goldcap.gg"] = "goldcap.gg에서 계획이 갱신됨",
  ["price moved to %s"] = "가격이 %s(으)로 바뀜",
  ["purchase failed. Try again"] = "구매 실패. 다시 시도하세요",
  ["right-click to skip or change the cap"] = "우클릭: 건너뛰기 또는 상한 변경",
  ["seen %s ago"] = "%s 전에 확인",
  ["skipped for now"] = "잠시 건너뜀",
  ["skipped for this session, it stays on the list"] = "이번 접속 동안 건너뜀, 목록에는 남음",
  ["still on the list: %d at a vendor · %d to craft"] = "남은 항목: 상인 %d개 · 제작 %d개",
  ["sure profit: a vendor pays %s each"] =
    "확실한 이익: 상인이 개당 %s 지급",
  ["resale at your scan's AH value, %s each, after the 5%% cut and deposit; speed unknown"] =
    "스캔 경매장 시세 개당 %s에 재판매 시, 5%% 수수료와 등록비 제외; 판매 속도 알 수 없음",
  ["Checked against the live auction house a moment ago."] =
    "방금 실시간 경매장과 대조했습니다.",
  ["above the cheapest, inside the cheap quarter · %s units ahead of you"] =
    "최저가보다 높게, 저가 구간 안 · 앞에 %s개",
  ["above the cheapest, within the day's reach · %s units ahead of you"] =
    "최저가보다 높게, 하루 도달 범위 안 · 앞에 %s개",
  ["age %ss"] = "%s초 전",
  ["another purchase took over: nothing was confirmed"] = "다른 구매가 대신 진행 중입니다. 아무것도 확정하지 않았습니다",
  ["any figure here would be invented out of the very number being refused"] =
    "여기 어떤 숫자든 지금 거부당한 바로 그 값에서 지어낸 것이 됩니다",
  ["at or under your price. Click Buy to purchase"] = "내 가격 이하. Buy를 눌러 구매하세요",
  ["auto off"] = "자동 꺼짐",
  ["auto-synced %dh ago"] = "%d시간 전 자동 동기화",
  ["auto-synced data for %s loaded (%s old)"] = "%s의 자동 동기화 자료를 불러왔습니다 (%s 경과)",
  ["auto-synced data stale: /goldcap import"] = "자동 동기화 자료가 오래됨. /goldcap import",
  ["auto: paused"] = "자동: 일시중지",
  ["auto: browsing gear"] = "자동: 장비 순회 중",
  ["below the %s breakeven"] = "손익분기점 %s보다 낮음",
  ["below cost"] = "원가 미만",
  ["below the %s you paid"] = "지불한 %s보다 낮음",
  ["big buy"] = "대량 구매",
  ["bought %d"] = "%d개 구매",
  ["bought %d x %s"] = "%d개 구매 · %s",
  ["bought %d after AH close"] = "경매장 종료 후 %d개 구매",
  ["buying commodity..."] = "상품 구매 중...",
  ["cheapest not yours %s"] = "내 것이 아닌 최저가 %s",
  ["checking live price..."] = "실시간 가격 확인 중...",
  ["checking live safety..."] = "실시간 안전성 확인 중...",
  ["clears in ~%dd"] = "~%d일 후 소진",
  ["clears in ~%dh"] = "~%d시간 후 소진",
  ["commodity purchase failed"] = "상품 구매에 실패했습니다",
  ["confirmed commodity purchase failed after AH close"] =
    "경매장 종료 후 확정된 상품 구매가 실패했습니다",
  ["confirming purchase..."] = "구매 확정 중...",
  ["cost basis incomplete. Set costs to get repost advice"] =
    "원가 정보가 불완전합니다. 재등록 조언을 받으려면 원가를 입력하세요",
  ["crafted %s"] = "제작 %s",
  ["due, will be asked next pass"] = "차례, 다음 순회에 조회합니다",
  ["fair"] = "보통",
  ["far below market"] = "시세보다 훨씬 낮음",
  ["finish the pending buy first"] = "진행 중인 구매를 먼저 끝내세요",
  ["first in line"] = "맨 앞 순서",
  ["tied with %s"] = "같은 가격 %s",
  ["Costs %s. With your %d%% per-buy limit you need %s on this character."] = "가격은 %s입니다. 1회 구매 한도 %d%% 기준으로 이 캐릭터에 %s 이상 있어야 합니다.",
  ["fresh"] = "최신",
  ["full scan already in progress"] = "전체 검색이 이미 진행 중입니다",
  ["full scan interrupted. Confirm your purchase"] = "전체 검색이 중단됨. 구매를 확정하세요",
  ["full scan stalled. Press Full Scan to retry"] =
    "전체 검색이 멈췄습니다. 검색을 눌러 다시 시도하세요",
  ["full scan stalled, retrying shortly"] = "전체 검색이 멈췄습니다. 곧 다시 시도합니다",
  ["full scan stopped. Press %s to run it again"] = "전체 검색이 중단됐습니다. %s 버튼을 눌러 다시 실행하세요",
  ["gone / price changed"] = "사라짐 / 가격 변경",
  ["On WoW: Forever, goldcap.gg prices come through GoldCap Companion, not a pasted string."] =
    "WoW: Forever에서는 goldcap.gg 가격이 붙여 넣은 문자열이 아니라 GoldCap Companion으로 들어옵니다.",
  ["strong"] = "높음",
  ["hold"] = "보류",
  ["identity unresolved (variant item, not priced by design)"] =
    "식별 실패 (변형 아이템, 의도적으로 가격을 매기지 않음)",
  ["if you buy all %d and sell them back at the price standing there now"] =
    "%d개를 모두 사서 지금 걸려 있는 가격에 되판다면",
  ["ilvl %d"] = "아이템 레벨 %d",
  ["import %dh old"] = "가져오기 %d시간 경과",
  ["import stale: /goldcap import or /goldcap companion"] =
    "가져온 자료가 오래됨. /goldcap import 또는 /goldcap companion",
  ["imported %d items for %s (%s). Prices are live now."] =
    "아이템 %d개를 가져왔습니다 · %s (%s). 이제 시세가 반영됩니다.",
  ["in the mail"] = "우편함에 있음",
  ["is what this market absorbs. Past that you are buying stock you will sit on"] =
    "가 이 시장이 소화하는 양입니다. 그 이상은 떠안게 될 재고입니다",
  ["item %d"] = "아이템 %d",
  ["%s: %s"] = "%s: %s",
  ["item level %d+"] = "아이템 레벨 %d+",
  ["item variant unresolved"] = "아이템 변형 미확정",
  ["item=%d computed=%s public=%s buyable=%s reasons=%s"] =
    "item=%d computed=%s public=%s buyable=%s reasons=%s",
  ["last 24h: %d sales, %s gross, %s AH cut, %d buys, %s spent"] =
    "최근 24시간: 판매 %d건, 총액 %s, 수수료 %s, 구매 %d건, 지출 %s",
  ["last live price %s ago"] = "마지막 실시간 가격, %s 전",
  ["leave these alone"] = "그대로 두세요",
  ["level %d"] = "레벨 %d",
  ["listing gone: already bought out or price changed"] =
    "등록이 사라짐. 이미 팔렸거나 가격이 바뀌었습니다",
  ["listing gone: bought out or repriced"] = "매물이 사라졌습니다. 팔렸거나 가격이 바뀜",
  ["live safety confirmed. Click Buy to purchase"] = "실시간 안전 확인 완료. Buy를 눌러 구매하세요",
  ["live verification required"] = "실시간 확인이 필요합니다",
  ["the cheapest is %s, your cap is %s"] = "최저가 %s, 내 상한 %s",
  ["the run changed. Start again"] = "목록이 바뀜. 다시 시작하세요",
  ["took too long. Try again"] = "시간 초과. 다시 시도하세요",
  ["usually cheapest around %s · %d%%"] = "보통 %s 무렵 가장 저렴 · %d%%",
  ["vendor"] = "상인",
  ["vs %s at the auction house · right-click to buy it whole"] = "경매장 %s 대비 · 우클릭하면 통째로 구매",
  ["vs %s at the auction house · right-click to split"] = "경매장 %s 대비 · 우클릭하면 재료로 나누기",
  ["weak"] = "낮음",
  ["manual import. Companion keeps this fresh: /goldcap companion"] =
    "수동 가져오기. Companion이 자동 갱신합니다: /goldcap companion",
  ["market %s"] = "시세 %s",
  ["needs %s"] = "%s 필요",
  ["needs a fresh price. Press REFRESH"] =
    "최신 가격이 필요합니다. 새로고침을 누르세요",
  ["no confirmation from the server. The buy may still have gone through, check your mail. Closing this will not undo it."] =
    "서버 확인이 없습니다. 구매는 성사되었을 수 있으니 우편함을 확인하세요. 이 창을 닫아도 취소되지 않습니다.",
  ["no cost"] = "원가 없음",
  ["no cost for %d"] = "%d개 원가 없음",
  ["no live price yet"] = "아직 실시간 가격 없음",
  ["no live price"] = "실시간 가격 없음",
  ["no live quote yet, pricing…"] = "아직 실시간 시세가 없습니다. 가격 확인 중…",
  ["no market figure for caged pets"] = "우리에 든 애완동물은 시장 수치 없음",
  ["no market figure for this item level"] = "이 아이템 레벨의 시장 수치 없음",
  ["Makes %s"] = "%s 제작",
  ["no prices yet: /goldcap companion or /goldcap import"] =
    "아직 시세가 없습니다. /goldcap companion 또는 /goldcap import",
  ["no purchase confirmation received. Cancel and retry"] =
    "구매 확인을 받지 못했습니다. 취소 후 다시 시도하세요",
  ["no sales recorded yet. Open your mailbox with GoldCap loaded and they will be read from the invoices"] =
    "기록된 판매가 없습니다. GoldCap을 켠 채 우편함을 열면 청구서에서 읽어옵니다",
  ["no stock in bags or listed, nothing to price for"] =
    "가방에도 없고 등록도 없습니다. 가격을 매길 대상이 없습니다",
  ["none"] = "없음",
  ["not enough gold: total %s, you have %s"] = "골드가 부족합니다. 총 %s, 보유 %s",
  ["not enough gold for this quote. Cancel"] = "이 가격에 필요한 골드가 부족합니다. 취소",
  ["not enough gold on this character: you need %s"] = "이 캐릭터의 골드가 부족합니다. %s 필요",
  ["not enough units left for that quantity, re-checking what remains..."] =
    "해당 수량만큼 남아 있지 않습니다. 남은 물량을 다시 확인하는 중...",
  ["not ready to cancel"] = "취소할 준비가 되지 않았습니다",
  ["not ready to post"] = "등록할 준비가 되지 않았습니다",
  ["nothing listed"] = "등록된 것이 없습니다",
  ["nothing listed: posts at your price"] = "등록된 것이 없음: 내 가격으로 등록",
  ["of %d"] = "/ %d",
  ["off"] = "꺼짐",
  ["oldest units sell first"] = "오래된 것부터 먼저 팔립니다",
  ["on"] = "켜짐",
  ["open the auction house once so GoldCap can tell how these sell"] =
    "경매장을 한 번 열면 GoldCap이 판매 방식을 알 수 있습니다",
  ["or paste a string from goldcap.gg with /goldcap import."] =
    "또는 /goldcap import로 goldcap.gg의 문자열을 붙여넣으세요.",
  ["paid sale unresolved"] = "정산된 판매 미확정",
  ["placing bid..."] = "입찰 중...",
  ["previous commodity purchase settled. %s to re-check the price"] =
    "이전 상품 구매가 끝남. %s 버튼으로 가격을 다시 확인하세요",
  ["price changed after you closed the buy window: nothing was bought"] =
    "구매 창을 닫은 뒤 가격이 바뀌었습니다. 아무것도 구매하지 않았습니다",
  ["price confirmed. Click Buy to purchase"] = "가격 확인됨. Buy를 눌러 구매하세요",
  ["price rose %.1fx, still safe. Confirm"] = "가격이 %.1f배 올랐습니다. 여전히 안전합니다, 확정하세요",
  ["price stands %d of %d"] = "가격 순위 %d / %d",
  ["prices loaded are %s (%s) but you are playing in %s, so every discount and profit figure is measured against another market"] =
    "불러온 시세는 %s(%s)인데 접속 지역은 %s입니다. 모든 할인율과 수익이 다른 시장 기준으로 계산됩니다",
  ["purchase canceled"] = "구매를 취소했습니다",
  ["purchase complete"] = "구매 완료",
  ["purchase identity unresolved"] = "구매 대상 미확정",
  ["purchase pending exact cost"] = "정확한 원가를 기다리는 구매",
  ["purchase total unavailable. Check your mail"] = "구매 총액을 알 수 없습니다. 우편함을 확인하세요",
  ["quote %s. Click Confirm to buy"] = "시세 %s. 확인을 눌러 구매하세요",
  ["quote %ss ago"] = "시세 %s초 전",
  ["quote expired. Refresh to re-check the price"] =
    "시세가 만료됨. 새로고침으로 가격을 다시 확인하세요",
  ["quote expires in %d s. Click Confirm to buy"] = "시세가 %d초 후 만료됨. 확인을 눌러 구매하세요",
  ["re-checking what remains at a safe price..."] = "안전한 가격에 남은 물량을 다시 확인하는 중...",
  ["recent sales (newest first):"] = "최근 판매 (최신순):",
  ["region %s · bundled: %d items (%s), imported: %s"] =
    "지역 %s · 내장: 아이템 %d개 (%s), 가져옴: %s",
  ["region corrected on %d ledger rows; %d sales matched back to their stock"] =
    "장부 %d줄의 지역을 바로잡고, 판매 %d건을 재고와 다시 연결했습니다",
  ["named the item of %d sales recorded without it; %d matched back to their stock"] = "아이템 없이 기록된 판매 %d건에 아이템을 찾아 넣고, %d건을 재고와 다시 연결했습니다",
  ["relisting now would lock in a loss or a stall. Hold"] =
    "지금 재등록하면 손실이나 정체가 확정됩니다. 보류하세요",
  ["removed %d duplicate purchase records left by a mail-scan bug"] =
    "우편 검사 오류로 남은 중복 구매 기록 %d건을 삭제했습니다",
  ["stopped counting %d units as stock: no character of yours holds them any more"] =
    "어느 캐릭터에도 더 이상 없는 %d개를 재고에서 뺐습니다",
  ["removed %d duplicate sale records left by a mail-scan bug"] =
    "우편 검사 오류로 남은 중복 판매 기록 %d건을 삭제했습니다",
  ["took out purchases a mail-scan bug had filed under the wrong item"] =
    "우편 검사 오류로 다른 아이템에 기록된 구매 내역을 제외했습니다",
  ["sale name ambiguous"] = "판매 항목 이름이 모호함",
  ["sale proceeds pending"] = "판매 대금 대기 중",
  ["scanning auction house..."] = "경매장 검색 중...",
  ["sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s"] =
    "sell walk: phase=%s queue=%d index=%d skipped=%d progress %ds ago%s",
  ["sells %s/day"] = "하루 %s개 판매",
  ["session: %d snipes, spent %s, ~%s est. profit"] =
    "세션: 저격 %d건, 지출 %s, 예상 수익 약 %s",
  ["sniped (listing changed on rescan)"] = "저격됨 (재검색에서 등록이 바뀜)",
  ["sniped for "] = "낚아챈 금액 ",
  ["stack not identified"] = "묶음 식별 불가",
  ["starting full scan..."] = "전체 검색을 시작합니다...",
  ["stopped watching %s"] = "%s 주시를 멈췄습니다",
  ["the Companion wrote prices this addon could not read:"] =
    "Companion이 기록한 시세를 이 애드온이 읽지 못했습니다:",
  ["the auction house has not sent details for these yet"] = "경매장이 아직 이 아이템들의 정보를 보내지 않았습니다",
  ["the import failed (%s)"] = "가져오기에 실패했습니다 (%s)",
  ["throttle ready=%s · sniper busy=%s · empty answers resting=%d"] =
    "throttle ready=%s · sniper busy=%s · empty answers resting=%d",
  ["to clear %d units at %s sold a day, with %s tied up the whole time"] =
    "%d개를 하루 %s개 속도로 파는 동안 %s이(가) 계속 묶입니다",
  ["unavailable"] = "없음",
  ["under GoldCap's own floor of %s"] = "GoldCap 자체 하한 %s보다 낮음",
  ["unknown evidence"] = "알 수 없는 근거",
  ["waiting for previous commodity purchase to settle"] = "이전 상품 구매가 끝나기를 기다리는 중",
  ["waiting for previous search result to settle"] = "이전 검색 결과를 기다리는 중",
  ["waiting..."] = "대기 중...",
  ["wall"] = "벽",
  ["wall %s at %s: match its price to sell first"] =
    "%s개 벽 (%s): 같은 가격에 올리면 먼저 팔립니다",
  ["wall %s at %s behind you"] = "%s개 벽 (%s): 내 뒤",
  ["watching %s closely, re-checked every few seconds"] =
    "%s을(를) 자세히 주시 중. 몇 초마다 다시 확인합니다",
  ["worst case, selling all %d back into the price standing there now"] =
    "최악의 경우, %d개를 지금 걸려 있는 가격에 모두 되판다면",
  ["worth cancelling"] = "취소할 만함",
  ["would sell at a loss"] = "손해를 보고 팔게 됩니다",
  ["you have enough gold for this now. Check again"] = "이제 골드가 충분합니다. 확인을 눌러 다시 확인하세요",
  ["you haven't imported realm prices yet. Install GoldCap Companion (/goldcap companion) or paste a string from goldcap.gg (/goldcap import)."] =
    "아직 서버 시세를 가져오지 않았습니다. GoldCap Companion을 설치하거나(/goldcap companion) goldcap.gg의 문자열을 붙여넣으세요(/goldcap import).",
  ["you take %d"] = "%d개 가져감",
  ["your game client has no font for this language, so the text will show as empty boxes"] =
    "이 게임 클라이언트에는 해당 언어의 글꼴이 없습니다. 글자가 빈 네모로 보입니다",
  ["your import is %d hours old and prices may be off. Paste a fresh string from goldcap.gg (/goldcap import)."] =
    "가져온 자료가 %d시간 지났습니다. 시세가 어긋날 수 있습니다. goldcap.gg에서 새 문자열을 붙여넣으세요 (/goldcap import).",
  ["your price is above every level shown"] = "내 가격이 표시된 모든 단계보다 높음",
  ["your scan, %s ago"] = "내 검색, %s 전",
  ["yours"] = "내 가격",
  ["yours ×%s"] = "내 것 ×%s",
  ["~%dd to reach you"] = "내 차례까지 ~%d일",
  ["~%dh to reach you"] = "내 차례까지 ~%d시간",
  ["×%d in bags"] = "가방에 ×%d",
  ["×%d in your bags · Post lists %d of them, the largest stack"] =
    "가방에 ×%d · 등록하면 그중 가장 큰 묶음 %d개가 등록됩니다",
  ["×%d in your bags · no stack GoldCap can identify exactly"] =
    "가방에 ×%d · GoldCap이 정확히 식별할 수 있는 묶음이 없습니다",
  ["×%d in your bags, ready to list"] = "가방에 ×%d, 등록 준비됨",
  ["×%d listed"] = "×%d 등록됨",
  ["×%d listed at %s each"] = "×%d, 개당 %s에 등록됨",
  ["×%d%s · bought %s · %s · %s"] = "×%d%s · 구매 %s · %s · %s",
  ["×%d%s · made %s · %s"] = "×%d%s · 제작 %s · %s",
  ["- = nothing is checking this row right now"] = "- = 지금 이 줄을 확인하는 것은 없습니다",
  ["… = a live check is queued for this row"] = "… = 이 줄의 실시간 확인이 대기 중입니다",
  ["no answer %ds ago, resting"] = "%d초 전 응답 없음. 대기 중",
  ["the last attempt is still settling, checking the price again..."] =
    "이전 시도가 아직 정리되는 중. 가격을 다시 확인하는 중...",
  ["Listed at or under the price you set on goldcap.gg (group: %s)"] =
    "goldcap.gg에서 정한 내 가격 이하로 등록됨 (그룹: %s)",
  ["AUTO · PAUSED: BUY WINDOW"] = "자동 · 일시중지: 구매 창",
  ["Paused while a buy window is open. Buy or close it and Auto carries on."] =
    "구매 창이 열려 있는 동안 일시중지됩니다. 구매하거나 창을 닫으면 자동이 이어집니다.",
  ["AUTO · PAUSED: YOUR SEARCH"] = "자동 · 일시중지: 내 검색",
  ["Paused while you type in the auction house search box. It carries on a few seconds after you leave it."] =
    "경매장 검색창에 입력하는 동안 일시중지됩니다. 검색창을 벗어나고 몇 초 뒤에 이어집니다.",
  ["AUTO · PAUSED: MAILBOX OPEN"] = "자동 · 일시중지: 우편함 열림",
  ["AUTO · PAUSED: OTHER TAB"] = "자동 · 일시중지: 다른 탭",
  ["Paused while another auction house tab is open: Sell, Auctions, or another addon's, such as Auctionator's Selling. A scan would replace what that tab shows. Click Buy or the GoldCap tab at the bottom of the auction house and Auto carries on."] =
    "경매장의 다른 탭이 열려 있는 동안 일시중지됩니다: 판매, 경매, 또는 Auctionator의 Selling 같은 다른 애드온의 탭. 검색하면 그 탭에 표시된 내용을 덮어씁니다. 경매장 아래쪽의 구매 탭이나 GoldCap 탭을 누르면 자동이 이어집니다.",
  ["Scan starts when you leave that tab: click Buy or GoldCap"] =
    "그 탭을 떠나면 검색이 시작됩니다: 구매 또는 GoldCap",
  ["Paused while the mailbox is open. Close it and Auto carries on."] =
    "우편함이 열려 있는 동안 일시중지됩니다. 닫으면 자동이 이어집니다.",
  ["AUTO · PAUSED: SELL TAB"] = "자동 · 일시중지: 판매 탭",
  ["Paused while the Sell tab is open: it prices your bags through the same search. Go back to Deals and Auto carries on."] =
    "판매 탭이 열려 있는 동안 일시중지됩니다. 같은 검색으로 가방 시세를 매기기 때문입니다. 딜로 돌아가면 자동이 이어집니다.",
  ["AUTO · PAUSED: BUY TAB"] = "자동 · 일시중지: BUY 탭",
  ["Paused while the BUY tab is open: it looks up prices through the same search. Go back to Deals and Auto carries on."] =
    "BUY 탭이 열려 있는 동안 일시중지됩니다. 같은 검색으로 가격을 조회하기 때문입니다. 딜로 돌아가면 자동이 이어집니다.",
  ["AUTO · WAITING FOR YOU"] = "자동 · 사용자 대기 중",
  ["Waiting while you post, buy or browse on the auction house's own panes. It starts as soon as you stop."] =
    "경매장 자체 창에서 등록, 구매, 둘러보기를 하는 동안 기다립니다. 멈추는 즉시 시작합니다.",
  ["AUTO · WAITING: YOUR AH SEARCH"] = "자동 · 대기: 경매장 내 검색",
  ["AUTO · WAITING: ANOTHER ADDON"] = "자동 · 대기: 다른 애드온",
  ["Waiting so that a scan does not replace the results of your own search on the auction house's Buy list. Click AUTO or SCAN and it carries on."] =
    "검색하면 경매장 구매 목록의 내 검색 결과를 덮어쓰므로 기다립니다. 자동이나 검색 버튼을 누르면 이어집니다.",
  ["Waiting while another addon searches the auction house, such as Auctionator's scan, so as not to break its search. Auto carries on by itself a few seconds after it ends."] =
    "Auctionator의 스캔처럼 다른 애드온이 경매장을 검색하는 동안, 그 검색이 끊기지 않도록 기다립니다. 검색이 끝나고 몇 초 뒤 자동이 스스로 이어집니다.",
  ["Market %s · unverified until a live Check"] = "시세 %s · 실시간 확인 전까지는 미검증",
  ["whole-market data: %d commodities, %d with sale facts, %d realm items (%s old, %d KB)"] =
    "지역 전체 시세: 거래 물품 %d개, 판매 정보 %d개, 서버 아이템 %d개 (경과 %s, %d KB)",
  ["whole-market data not in use: %s"] = "지역 전체 시세 사용 안 함: %s",
  ["it is %s old, and the prices you imported are newer"] = "%s 지난 자료이며, 가져온 시세가 더 최신입니다",
  ["it is for another region than the prices loaded"] = "불러온 시세와 다른 지역의 자료입니다",
  ["its date cannot be right. Check this computer's clock"] = "날짜가 올바를 수 없습니다. 이 컴퓨터의 시계를 확인하세요",
  ["it was set aside when other prices were loaded this session. /reload to use it again"] =
    "이번 세션에서 다른 시세를 불러오면서 보류되었습니다. 다시 쓰려면 /reload",
  ["On the AH now"] = "지금 경매장",
  ["Cheapest"] = "최저가",
  ["%s listed · %d min ago"] = "%s개 등록 · %d분 전",
  ["%s listed · just now"] = "%s개 등록 · 방금",
  ["it could not be read (%s)"] = "읽을 수 없었습니다 (%s)",
  ["it is for a region this build of GoldCap does not know. Update the addon"] =
    "이 버전의 GoldCap이 지원하지 않는 지역의 자료입니다. 애드온을 업데이트하세요",
  ["it is in a format this build of GoldCap cannot read. Update the addon"] =
    "이 버전의 GoldCap이 읽을 수 없는 형식입니다. 애드온을 업데이트하세요",
  ["it is larger than this build of GoldCap can read. Update the addon"] =
    "이 버전의 GoldCap이 읽을 수 있는 크기보다 큽니다. 애드온을 업데이트하세요",
  ["the Companion wrote an empty copy. Let it sync, then /reload"] =
    "Companion이 빈 자료를 기록했습니다. 다시 동기화될 때까지 기다린 뒤 /reload 하세요",
  ["the Companion wrote it with no prices. Let it sync, then /reload"] =
    "Companion이 시세 없는 자료를 기록했습니다. 다시 동기화될 때까지 기다린 뒤 /reload 하세요",
  ["Scanning the auction house…"] = "경매장을 검색하는 중…",
  ["do not close the auction house"] = "경매장을 닫지 마세요",
  ["%s lots scanned and saved"] = "%s개 경매 항목 검색되어 저장됨",
  ["%s items scanned and saved"] = "%s개 아이템 검색되어 저장됨",
  ["The full scan is cooling down (%d min left). Scanning by browsing instead"] =
    "전체 검색이 쿨다운 중입니다 (%d분 남음). 대신 둘러보기로 검색합니다",
  ["The auction house did not answer the full scan. Scanning by browsing instead"] =
    "경매장이 전체 검색에 응답하지 않았습니다. 대신 둘러보기로 검색합니다",
  ["reading the auction house: %s of %s lots"] = "경매장 읽는 중: %s / %s 경매 항목",
  ["receiving the auction house list: %s lots so far"] = "경매장 목록 받는 중: 지금까지 %s 경매 항목",
  ["The scan found nothing to save"] = "저장할 검색 결과가 없습니다",
  ["Scans the whole auction house for prices: a full list at most once every 15 minutes, browsing in between. GoldCap also scans when you open the auction house."] =
    "경매장 전체를 검색해 가격을 확인합니다: 전체 목록은 최대 15분에 한 번, 그 사이에는 둘러보기로 검색합니다. 경매장을 열면 GoldCap도 자동으로 검색합니다.",
  ["Next full list in %d min."] =
    "다음 전체 목록까지 %d분.",
  ["The next full list is ready: press SCAN, or Auto asks for it on its own."] =
    "다음 전체 목록을 받을 수 있습니다: 검색을 누르거나 자동이 알아서 요청합니다.",
  -- Core/ForeverValue.lua's PrintBags/BagTotals and Core/PostQueue.lua's below_vendor: the
  -- POST queue holding back what a vendor pays at least as much for.
  ["Your bags: %s at a vendor, %s on the AH after its cut"] =
    "가방: 상인에게 %s, 경매장에서는 수수료 제외 %s",
  ["The Sell tab's POST button lists everything worth more than a vendor pays, one click each."] =
    "매도 탭의 등록 버튼은 상인이 주는 값보다 비싼 모든 것을 나열하며, 클릭 한 번에 하나씩 등록합니다.",
  ["Your bags: %s at a vendor. Scan the auction house to see what they would fetch there."] =
    "가방: 상인에게 %s. 경매장을 검색하면 그곳에서 받을 수 있는 값을 알 수 있습니다.",
  ["a vendor pays more: sell it there"] =
    "상인이 더 쳐줍니다: 거기서 파세요",
  ["vendor pays more"] =
    "상인이 더 쳐줌",
  ["Below vendor"] =
    "상인가 이하",
  ["Under market"] =
    "시세 이하",
  ["stress exit, %s each"] = "급처분, 개당 %s",
  ["sold at the AH value, %s"] = "경매장 가치로 판매, %s",
  ["Sold at the AH value of %s, the %d make %s."] = "경매장 가치 %s에 팔면 %d개로 %s.",
  ["If it must sell now, a copper under the next listing at %s: %s."] = "지금 팔아야 한다면 다음 매물보다 1동 싸게 %s: %s.",
  ["STRESS EXIT"] = "급처분",
  ["This visit"] = "이번 방문",
  ["Bought: %d, spent: %s"] = "구매: %d, 지출: %s",
  ["What they should make once sold: %s"] = "판매되면 얻을 예상 수익: %s",
  ["1 buy"] = "1회 구매",
  ["%d buys"] = "%d회 구매",
  ["profit once all of it sells"] = "모두 팔리면 얻는 수익",
  ["deals sniped"] = "구매한 거래",
  ["spent"] = "지출",
  ["return"] = "수익률",
  ["Best finds"] = "최고의 거래",
  ["bought for %s"] = "%s에 구매",
  ["bought %d for %s"] = "%d개 구매, %s",
  ["Click for your best finds."] = "클릭하면 최고의 거래를 봅니다.",
  ["Not looking for deals"] = "거래를 찾지 않음",
  ["Press AUTO to start"] = "자동을 눌러 시작",
  ["Waiting for you to buy, %s s"] = "구매를 기다리는 중, %s초",
  ["Waiting for you, %s s"] = "기다리는 중, %s초",
  ["Waiting, %s s"] = "대기 중, %s초",
  ["Scanning the auction house"] = "경매장 스캔 중",
  ["Looking for new listings"] = "새 매물 찾는 중",
  ["Looking through pets"] = "애완동물 살펴보는 중",
  ["Looking through armor"] = "방어구 살펴보는 중",
  ["Looking through weapons"] = "무기 살펴보는 중",
  ["Next check in %s s"] = "%s초 후 다음 확인",
  ["Checking %s items"] = "아이템 %s개 확인 중",
  ["Looking through the auction house"] = "경매장 살펴보는 중",
  ["Looking for deals"] = "거래 찾는 중",
  ["No deals"] = "거래 없음",
  ["1 deal"] = "거래 1건",
  ["%s in the last 5 min"] = "최근 5분 동안 %s",
  ["%s in 5 min"] = "5분 동안 %s",
  ["AUTO in the last 5 minutes"] = "최근 5분간 자동",
  ["Looked cheap"] = "싸 보임",
  ["Checked at the auctioneer"] = "경매인에게 확인함",
  ["Worth buying"] = "살 만함",
  ["A full scan is running."] = "전체 스캔 진행 중입니다.",
  ["The next full scan is in %s min."] = "다음 전체 스캔은 %s분 후입니다.",
  ["A full scan can start now."] = "지금 전체 스캔을 시작할 수 있습니다.",
  ["Searching"] = "찾는 중",
  ["Scanning"] = "스캔 중",
  ["ALL ON GOLDCAP.GG"] = "전체 기록: GOLDCAP.GG",
  ["buy at %s or less, vendor pays %s"] = "%s 이하에 구매, 상인 매입가 %s",
  ["buy at %s or less, AH value %s"] = "%s 이하에 구매, 경매장 가치 %s",
  ["Buy at or under %s: a vendor pays %s each. This buy makes %s."] =
    "%s 이하로 구매: 상인이 개당 %s를 쳐줍니다. 이 구매로 %s의 이익이 납니다.",
  ["Buy at or under %s: the AH value, what the cheapest tenth of the units listed ask, is %s. Resale speed is unknown, so this is riskier than a vendor deal. This buy makes about %s after the 5%% cut and the deposit."] =
    "%s 이하로 구매: 경매장 시세(등록된 물량 중 가장 싼 10분의 1이 요구하는 가격)는 %s입니다. 재판매 속도를 알 수 없어 상인 거래보다 위험합니다. 이 구매로 수수료와 등록비를 제한 뒤 약 %s의 이익이 납니다(수수료 5%%).",
  ["under the vendor price. Click Buy to purchase"] =
    "상인가 미만. Buy를 눌러 구매하세요",
  ["far under the market, resale speed unknown. Click Buy to purchase"] =
    "시세보다 훨씬 낮음, 재판매 속도는 알 수 없음. Buy를 눌러 구매하세요",
  ["No deals in your last scan."] =
    "최근 스캔에 거래가 없습니다.",
  ["Full scan of the auction house…"] = "경매장 전체를 검색하는 중…",
  ["Deals appear as soon as the scan finds them."] =
    "스캔에서 찾는 즉시 거래가 표시됩니다.",
  ["GoldCap looks for items listed cheaper than they are worth. SCAN looks again."] =
    "GoldCap은 가치보다 싸게 등록된 아이템을 찾습니다. 검색을 누르면 다시 검색합니다.",
  ["No scan of this auction house yet."] =
    "이 경매장은 아직 스캔되지 않았습니다.",
  ["GoldCap scans when you open the auction house; SCAN on this board scans again."] =
    "경매장을 열면 GoldCap이 스캔합니다; 이 보드의 검색을 누르면 다시 스캔합니다.",
  ["In WoW: Forever, GoldCap's prices come from your own auction house scans."] =
    "WoW: Forever에서는 GoldCap의 시세가 당신이 직접 검색한 경매장 결과에서 나옵니다.",
  ["Open the auction house and GoldCap scans it for you; SCAN on the Deals tab scans again."] =
    "경매장을 열면 GoldCap이 자동으로 검색합니다. 딜 탭의 검색 버튼을 누르면 다시 검색합니다.",
  ["%ds"] = "%d초",
  ["%dm"] = "%d분",
  ["%dh"] = "%d시간",
  ["%dd"] = "%d일",
  -- WoW: Forever crowd prices (UI/Tooltip.lua, plan 3d).
  ["1 scanner, %s ago"] = "스캐너 1명, %s 전",
  ["%d scanners, %s ago"] = "스캐너 %d명, %s 전",
  ["resale at the AH value of players' scans, %s each, after the 5%% cut and deposit; speed unknown"] = "플레이어 검색 경매장 시세 개당 %s에 재판매 시, 5%% 수수료와 등록비 제외; 판매 속도 알 수 없음",
  ["resale at what it sold for lately, %s each, after the 5%% cut and deposit; about %s sell a day"] =
    "최근 판매가 개당 %s에 재판매 시, 5%% 수수료와 등록비 제외; 하루 약 %s개 판매",
  ["Shared with goldcap.gg on your next /reload"] = "다음 /reload 때 goldcap.gg와 공유됩니다",
  ["Your scans stay on this computer. The GoldCap Companion shares them with goldcap.gg and brings everyone's prices back."] = "검색 결과는 이 컴퓨터에만 저장됩니다. GoldCap Companion이 goldcap.gg와 공유하고 모두의 시세를 가져옵니다.",
  ["The GoldCap Companion shares your scans with goldcap.gg after each /reload and brings everyone's prices back."] = "GoldCap Companion이 /reload할 때마다 검색 결과를 goldcap.gg와 공유하고 모두의 시세를 가져옵니다.",
  ["You opened %s: its first %s prices are yours."] =
    "%s 경매장을 처음 열었습니다. 처음 %s개의 시세는 당신 몫입니다.",
  ["Your scan updated %s prices on %s. %s of them nobody else had in the last 24 hours."] =
    "이번 검색으로 시세 %s개를 %s에서 갱신했습니다. 그중 %s개는 최근 24시간 동안 다른 누구도 갖고 있지 않았습니다.",
  ["Your scan updated %s prices on %s."] =
    "이번 검색으로 시세 %s개를 %s에서 갱신했습니다.",
  -- Sold tab: cards, period switch, search, day groups and the sale's receipt.
  ["%d of %d have a cost"] = "%d/%d건 원가 있음",
  ["%d sales, after the cut"] = "판매 %d건, 수수료 제외",
  ["1 sale, after the cut"] = "판매 1건, 수수료 제외",
  ["set cost"] = "원가 입력",
  ["RECEIPT"] = "영수증",
  ["AGAINST TODAY'S MARKET"] = "오늘 시세 대비",
  ["FINISH THIS SALE"] = "이 판매 마무리",
  ["%d sold at %s"] = "%d개 개당 %s 판매",
  ["Auction house"] = "경매장",
  ["Auction house, 5%"] = "경매장 5%",
  ["%d%% above"] = "%d%% 비싸게",
  ["%d%% under"] = "%d%% 싸게",
  ["at the market"] = "시세대로",
  ["you %s"] = "내 가격 %s",
  ["Paid each"] = "개당 지불액",
  ["SAVE"] = "저장",
  ["%d MORE IN BAGS · SELL"] = "가방에 %d개 더 · SELL",
  ["1 MORE IN BAGS · SELL"] = "가방에 1개 더 · SELL",
  ["sold today at %s"] = "오늘 %s 판매",
  ["sold %s at %s"] = "%s %s 판매",
  ["sold, the money is in your mail"] = "판매됨, 대금은 우편함에",
  ["This sale could not be matched to its stock."] = "이 판매를 보유 재고와 연결할 수 없습니다.",
  ["%d DAYS"] = "%d일",
  ["TODAY"] = "오늘",
  ["YESTERDAY"] = "어제",
  ["SUN"] = "일요일",
  ["MON"] = "월요일",
  ["TUE"] = "화요일",
  ["WED"] = "수요일",
  ["THU"] = "목요일",
  ["FRI"] = "금요일",
  ["SAT"] = "토요일",
  ["YOU GOT"] = "받은 금액",
  ["%d here · all on goldcap.gg"] = "여기 %d건 · 전체는 goldcap.gg",
  ["cost known for %d of %d"] = "원가 확인 %d/%d",
  ["%s of %s"] = "%s / %s",
  ["%s · gold %s, bags %s"] = "%s · 골드 %s, 가방 %s",
  ["set the riding cost: %s"] = "탈것 비용을 설정하세요: %s",
  ["GOLDCAP.GG · %d DAYS"] = "GOLDCAP.GG · %d일",
  ["profit · synced %s ago"] = "수익 · %s 전 동기화",
  ["after the AH cut · synced %s ago"] = "수수료 제외 · %s 전 동기화",
  ["BEST SALE"] = "최고 판매",
  ["%s profit"] = "수익 %s",
  ["no sale with a known profit yet"] = "아직 수익을 아는 판매가 없습니다",
  ["OPEN SELL"] = "SELL 열기",
  ["Find an item"] = "아이템 찾기",
  ["JUST SOLD"] = "방금 판매됨",
  ["reaches goldcap.gg on /reload or logout"] = "/reload 또는 로그아웃 때 goldcap.gg에 반영",
  ["ON GOLDCAP.GG"] = "GOLDCAP.GG 기록",
  ["latest %d of %d · the rest on goldcap.gg"] = "최근 %d건 / 전체 %d건 · 나머지는 goldcap.gg",
  ["last %d days"] = "최근 %d일",
  ["%d sales · %s"] = "판매 %d건 · %s",
  ["1 sale · %s"] = "판매 1건 · %s",
  ["You got"] = "받은 금액",
  ["You paid (%s)"] = "구매가 (%s)",
  ["%s each"] = "개당 %s",
  ["Sniper"] = "스나이퍼",
  ["BUY list"] = "BUY 목록",
  ["set by you"] = "직접 입력",
  ["the auction house"] = "경매장",
  ["crafted"] = "제작",
  ["The profit is worked out once the money arrives."] = "수익은 대금이 도착하면 계산됩니다.",
  ["GoldCap never saw this bought, so there is no profit to show. Set what it cost you in SELL."] =
    "GoldCap이 이 구매를 보지 못해 수익을 표시할 수 없습니다. SELL 탭에서 구매 비용을 입력하세요.",
  ["Your sales show up here once you open a mailbox with GoldCap loaded."] =
    "GoldCap을 켠 상태로 우편함을 열면 판매 내역이 여기에 표시됩니다.",
  ["List something in SELL first."] = "먼저 SELL 탭에서 무언가를 등록하세요.",
  ["No sales match “%s” today."] = "“%s”: 오늘 일치하는 판매가 없습니다.",
  ["No sales match “%s” in these %d days."] = "“%s”: 이 %d일 동안 일치하는 판매가 없습니다.",
  ["No sales today."] = "오늘은 판매가 없습니다.",
  ["No sales in these %d days."] = "이 %d일 동안 판매가 없습니다.",
  ["▲%d%% over the alert target"] = "▲알림 목표가보다 %d%% 높음",
  ["▲%d%% over usual"] = "▲평소보다 %d%% 높음",
  ["▲%d%% over your cap"] = "▲내 상한보다 %d%% 높음",
  -- The quest reward mark (UI/QuestRewardMark.lua).
  ["GoldCap: the reward in the gold frame is worth the most on the auction house (%s)."] =
    "GoldCap: 금색 테두리의 보상이 경매장에서 가장 비쌉니다 (%s).",
  -- The vendor note (UI/MerchantNote.lua).
  ["1 item in your bags fetches more on the auction house (+%s). Keep it for the AH."] =
    "가방 속 아이템 1개가 경매장에서 더 비쌉니다 (+%s). 경매장용으로 남겨 두세요.",
  ["%d items in your bags fetch more on the auction house (+%s). Keep them for the AH."] =
    "가방 속 아이템 %d개가 경매장에서 더 비쌉니다 (+%s). 경매장용으로 남겨 두세요.",
  -- BUY 2.0 week 2: a gear line is bought one lot per press (UI/BuyFrame.lua).
  ["BUY ONE · %s"] = "1개 구매 · %s",
  ["not enough gold"] = "골드가 부족합니다",
  ["set a cap first"] = "먼저 상한을 설정하세요",
  -- BUY 2.0 week 2: a gear line's lots on the dock (UI/BuyFrame.lua).
  ["%s · %d lots"] = "%s · %d개 경매",
  ["%s · 1 lot"] = "%s · 경매 1개",
  ["%s · over your cap"] = "%s · 상한 초과",
  ["no cap for this item. Right-click the line to set one"] = "이 아이템은 상한이 없습니다. 줄을 우클릭해 설정하세요",
  -- BUY 2.0 week 2: the vendor panel beside the merchant (UI/BuyVendorPanel.lua).
  ["BUY %d · %s"] = "%d개 구매 · %s",
  ["BUY · %s"] = "구매 · %s",
  -- BUY 2.0: the item box and the quick list (UI/BuyFrame.lua).
  ["Could not find that item. Shift-click it, or type its item id."] =
    "아이템을 찾을 수 없습니다. Shift+클릭하거나 아이템 ID를 입력하세요.",
  ["Item to add"] = "추가할 아이템",
  ["Make a list once, buy it here at or under your price."] = "목록을 한 번 만들고, 여기서 내 가격 이하로 구매하세요.",
  ["Remove from the list"] = "목록에서 제거",
  ["or plan a whole profession on goldcap.gg"] = "또는 goldcap.gg에서 전문 기술 전체를 계획하세요",
  -- BUY 2.0: the item box's hint, with the x count (UI/BuyFrame.lua).
  -- Glyphs every face that draws them has (spec/client_text_spec.lua's glyph inventory).
  ["HIDE DETAILS ▲"] = "세부 정보 숨기기 ▲",
  ["SHOW DETAILS ▼"] = "세부 정보 보기 ▼",
  ["plan updated on goldcap.gg · +%d -%d lines"] = "goldcap.gg에서 계획이 갱신됨 · 줄 +%d -%d",
  ["~ goldcap.gg market value, no live quote yet"] = "~ goldcap.gg 시세, 아직 실시간 시세가 없습니다",
  ["→ needs price"] = "→ 가격 필요",
  -- BUY 2.0: lists made in the game -- New, Import, Export, Rename, favourites, order, Delete
  ["Items the game has not loaded yet are left out: %d. Export again in a moment."] =
    "게임이 아직 불러오지 않은 아이템 %d개는 빠졌습니다. 잠시 후 다시 내보내세요.",
  ["%s and %d more"] = "%s 외 %d개",
  ["+ New"] = "+ 새 목록",
  ["Add to favourites"] = "즐겨찾기에 추가",
  ["Added %d items to %s."] = "아이템 %d개를 %s에 추가했습니다.",
  ["%s (%d versions)"] = "%s (버전 %d개)",
  ["Added %d× %s to %s."] = "%d× %s을(를) %s에 추가함.",
  ["Added %d× %s to a new list, %s."] = "%d× %s을(를) 새 목록 %s에 추가함.",
  ["Copy as a TSM item list"] = "TSM 아이템 목록으로 복사",
  ["Copy for Auctionator"] = "Auctionator용으로 복사",
  ["Delete"] = "삭제",
  ["Delete %s? This cannot be undone."] = "%s 목록을 삭제할까요? 되돌릴 수 없습니다.",
  ["Delete this list…"] = "이 목록 삭제…",
  ["Export"] = "내보내기",
  ["From goldcap.gg: rename or remove it there"] = "goldcap.gg 목록: 이름 변경과 삭제는 거기서 하세요",
  ["GoldCap: Import a list"] = "GoldCap: 목록 가져오기",
  ["Import a list…"] = "목록 가져오기…",
  ["One list per subgroup"] = "하위 그룹별 목록",
  ["Import into this list…"] = "이 목록으로 가져오기…",
  ["Imported %s with %d items."] = "%s 목록을 가져왔습니다. 아이템 %d개.",
  ["List %d"] = "목록 %d",
  ["Lists come from goldcap.gg through the companion, or make one here with + New."] =
    "목록은 goldcap.gg에서 Companion을 통해 오고, 여기서 + 새 목록으로 직접 만들 수도 있습니다.",
  ["Lists: click to switch, make, import or export one"] = "목록: 클릭해서 바꾸기, 만들기, 가져오기, 내보내기",
  ["Move down"] = "아래로 이동",
  ["Move up"] = "위로 이동",
  ["Name this list"] = "목록 이름",
  ["New list"] = "새 목록",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import."] =
    "goldcap.gg, TSM 또는 Auctionator의 목록을 붙여넣고 가져오기를 누르세요.",
  ["Paste a list from goldcap.gg, TSM or Auctionator and press Import. Its items are added to %s."] =
    "goldcap.gg, TSM 또는 Auctionator의 목록을 붙여넣고 가져오기를 누르세요. 아이템은 %s에 추가됩니다.",
  ["Press Ctrl+C to copy, then import it in Auctionator's Shopping tab."] =
    "Ctrl+C로 복사한 뒤 Auctionator의 구매 탭에서 가져오세요.",
  ["Press Ctrl+C to copy, then import it into a TSM group."] = "Ctrl+C로 복사한 뒤 TSM 그룹으로 가져오세요.",
  ["Remove from favourites"] = "즐겨찾기에서 제거",
  ["Rename…"] = "이름 바꾸기…",
  ["Save"] = "저장",
  ["The game could not tell which items these are: %s. Shift-click them into the item box instead."] =
    "게임이 어떤 아이템인지 알 수 없었습니다: %s. 대신 Shift+클릭으로 아이템 칸에 넣으세요.",
  ["There are no items in this list."] = "이 목록에는 아이템이 없습니다.",
  ["This is TSM's packed group export, which only TSM can unpack. Paste it into goldcap.gg/list, press Copy as TSM group there, and paste that here."] =
    "TSM의 압축된 그룹 내보내기라서 TSM만 풀 수 있습니다. goldcap.gg/list에 붙여넣고 거기서 'TSM 그룹으로 복사'를 누른 뒤 그 결과를 여기에 붙여넣으세요.",
  ["This is not a list GoldCap can read. Paste a list from goldcap.gg, TSM or Auctionator."] =
    "GoldCap이 읽을 수 있는 목록이 아닙니다. goldcap.gg, TSM 또는 Auctionator의 목록을 붙여넣으세요.",
  ["in game"] = "게임 내",
  -- Buy runs: the import result and the vendor list, now that the BUY tab's lists use them.
  ["The run's vendor reagents. Press Ctrl+C to copy the list."] =
    "목록의 상인 재료입니다. Ctrl+C로 목록을 복사하세요.",
  ["Vendor list"] = "상인 목록",
  ["run imported: %s (%d lines)"] = "목록 가져옴: %s (%d줄)",
  ["the run string is not valid"] = "목록 문자열이 올바르지 않습니다",
  -- BUY: a gear line's tooltip names the lot it buys next (UI/BuyFrame.lua).
  ["next to buy: %s"] = "다음 구매: %s",
  -- BUY: the item box at the top -- several items at once, typed names, recents (UI/BuyAddBox.lua).
  ["Add"] = "추가",
  ["Added %d items to a new list, %s."] = "아이템 %d개를 새 목록 %s에 추가했습니다.",
  ["Clear"] = "지우기",
  ["Could not read: %s."] = "읽을 수 없음: %s.",
  ["Items to add: %d (%s)"] = "추가할 아이템: %d개 (%s)",
  ["Recent:"] = "최근:",
  ["Shift-click items, type a name, or an item id with x and a count: 2589 x20."] =
    "아이템을 Shift+클릭하거나, 이름을 입력하거나, 아이템 ID와 x, 수량을 입력하세요: 2589 x20.",
  -- BUY search: what is on sale, the results, opening one and adding it to a list (UI/BuySearch.lua).
  ["AVAILABLE"] = "수량",
  ["Back to %s"] = "%s(으)로 돌아가기",
  ["Click to buy it here. Right-click to add it to a list."] =
    "클릭하면 여기서 구매합니다. 오른쪽 클릭하면 목록에 추가합니다.",
  ["Close search"] = "검색 닫기",
  ["How many"] = "수량",
  ["Loading more results…"] = "결과를 더 불러오는 중…",
  ["More results"] = "결과 더 보기",
  ["Nothing on sale for “%s”."] = "“%s” 판매 중인 물건이 없습니다.",
  ["On sale for “%s”: %d"] = "“%s” 판매 중: %d",
  ["Open the auction house to search what's on sale."] = "판매 중인 물건을 검색하려면 경매장을 여세요.",
  ["PRICE FROM"] = "최저가",
  ["Search again"] = "다시 검색",
  ["Searching the auction house for “%s”…"] = "경매장에서 “%s” 검색 중…",
  ["The auction house did not answer. Search again."] = "경매장이 응답하지 않았습니다. 다시 검색하세요.",
  ["Waiting for the auction house…"] = "경매장을 기다리는 중…",
  -- Craft costs: which reagent had no price and why, and the merchant as a source of cost
  -- (Core/CraftCapture.lua, Core/VendorBuys.lua).
  ["this recipe turns one input into several different items (prospecting, crushing, milling), so it is not costed"] =
    "이 조합법은 재료 하나로 서로 다른 여러 아이템을 만들기 때문에 원가를 계산하지 않습니다 (원석 감정, 분쇄, 제분)",
  ["%s ×%d: no purchase of it found, here or on your other characters"] =
    "%s ×%d: 구매 기록을 찾을 수 없음, 이 캐릭터와 다른 캐릭터 모두",
  ["%s ×%d: only %d of them were bought, the rest has no price"] =
    "%s ×%d: %d개만 구매했고 나머지는 가격이 없음",
  ["%s ×%d: made by prospecting, crushing or milling, not bought"] =
    "%s ×%d: 원석 감정, 분쇄 또는 제분으로 얻은 것이며 구매하지 않음",
  ["%s ×%d: bought as different variants, so which one was used is unclear"] =
    "%s ×%d: 서로 다른 종류로 구매해서 어느 것을 썼는지 알 수 없음",
  ["%s: %d at the vendor price, %s each"] =
    "%s: %d개는 상점 가격 개당 %s",
  ["%s: priced from another character's purchases"] =
    "%s: 다른 캐릭터의 구매 기록으로 가격 산정",
  ["%s: %d at the market price, %s each"] =
    "%s: %d개 시장 가격 기준, 개당 %s",
  ["Part of this cost is an estimate: reagents you did not buy are counted at their current auction house price"] =
    "이 비용의 일부는 추정치입니다. 직접 구매하지 않은 재료는 현재 경매장 가격으로 계산됩니다",
  ["Vendor"] =
    "상점",
  ["SELLING %d"] = "판매 %d",
  ["NOT SELLING %d"] = "판매 안 함 %d",
  ["POST lists these"] = "등록 버튼으로 등록",
  ["Tick one to have POST list it."] = "체크하면 등록 버튼으로 등록됩니다.",
  ["Selling"] = "판매",
  ["Not selling"] = "판매 안 함",
  ["POST lists it, and so does the key for posting the next item."] = "등록 버튼과 다음 아이템 등록 단축키로 등록됩니다.",
  ["POST passes it by. Click the item to post it from the bar below."] = "등록은 이 아이템을 건너뜁니다. 아이템을 클릭하면 아래 막대에서 등록할 수 있습니다.",
  ["Marked for you: you bought it on DEALS."] = "자동 표시: DEALS에서 구입한 아이템입니다.",
  ["Click to change."] = "클릭하여 변경합니다.",
  ["Done for this visit"] = "이번 방문에서는 완료",
  ["POST passes it by until you close the auction house. Click to have POST list it again."] =
    "경매장을 닫을 때까지 등록은 이 아이템을 건너뜁니다. 클릭하면 등록이 다시 이 아이템을 등록합니다.",
  ["Mark what to sell with the circle"] = "판매할 아이템을 동그라미로 표시하세요",
  ["What everything POST lists brings in if it sells at these prices, after the auction house's 5% cut."] = "등록 버튼으로 등록할 모든 아이템이 이 가격에 팔렸을 때 경매장 수수료 5%를 빼고 받는 금액입니다.",
  ["What your lots bring in if they all sell, after the auction house's 5% cut."] = "내 경매가 모두 팔렸을 때 경매장 수수료 5%를 빼고 받는 금액입니다.",
  ["HOW MANY"] = "수량",
  ["MAX"] = "최대",
  ["skipped"] = "건너뜀",
  ["posted"] = "등록함",
  ["POST"] = "등록",
  ["SKIP"] = "건너뛰기",
  ["then %s"] = "다음: %s",
  ["need %d"] = "필요 %d",
  ["need %d · have %d"] = "필요 %d · 보유 %d",
  ["cap %s"] = "상한 %s",
  ["no cap"] = "상한 없음",
  ["%s under your cap"] = "상한보다 %s 낮음",
  ["at your cap"] = "상한과 같음",
  ["for %d"] = "%d개",
  ["goes into %s"] = "%s 재료",
  ["market price"] = "시세",
  ["craft %d× (%d per craft)"] = "%d회 제작 (제작당 %d개)",
  ["%s spent"] = "%s 지출",
  ["No list yet"] = "아직 목록 없음",
  ["Add to %s"] = "%s에 추가",
  ["Add to a new list"] = "새 목록에 추가",
  ["Add %d to a list"] = "목록에 %d개 추가",
  ["Checking %d gear, pets and recipes…"] = "장비, 애완동물, 제조법 확인 중 (%d)…",
  ["Deals appear here as the auction house answers."] = "경매장이 응답하는 대로 여기에 거래가 표시됩니다.",
  ["checking items %d of %d"] = "아이템 확인 중 %d / %d",
  ["deals %s · watching %d items"] = "거래 %s · 아이템 %d개 감시 중",
  ["Flips"] = "되팔기",
  ["Rare finds"] = "희귀 매물",
  ["No flips on this realm right now"] = "지금 이 서버에는 되팔 물건이 없습니다",
  ["No rare finds on this realm right now"] = "지금 이 서버에는 희귀 매물이 없습니다",
  ["Nothing here you lack"] = "부족한 항목 없음",
  ["Only what I lack"] = "미보유만",
  ["Shows only what your account has not collected yet: appearances, pets, toys and mounts, and recipes this character does not know."] =
    "계정에서 아직 수집하지 않은 것만 표시합니다: 외형, 애완동물, 장난감, 탈것, 그리고 이 캐릭터가 모르는 제조법.",
  ["Not collected"] = "미수집",
  ["Not known by this character"] = "이 캐릭터는 모름",
  ["Appearance known"] = "외형 보유",
  ["Cheapest of %d realms"] = "%d개 서버 중 최저가",
  ["Among the cheapest 10%% of %d realms"] = "%d개 서버 중 최저가 상위 10%%",
  ["Cheaper than 3 in 4 of %d realms"] = "%d개 서버의 4분의 3보다 저렴",
  ["Sold %d times in 30 days"] = "30일간 %d회 판매",
  ["Sold once in 30 days"] = "30일간 1회 판매",
  ["last for %s %s"] = "마지막 판매 %s, %s",
  ["%d days ago"] = "%d일 전",
  ["1 day ago"] = "1일 전",
  ["%d hours ago"] = "%d시간 전",
  ["1 hour ago"] = "1시간 전",
  ["less than an hour ago"] = "1시간 이내",
  ["No sale seen in 30 days"] = "30일간 판매 기록 없음",
  ["Sold %d times in 7 days on %d realms"] = "7일간 %d회 판매, 서버 %d개",
  ["Rare find: seldom sold, so GoldCap puts no price on it"] =
    "희귀 매물: 거의 팔리지 않아 GoldCap이 가격을 매기지 않습니다",
  -- The welcome window (UI/WelcomeFrame.lua): what GoldCap does, the state of the prices, GoldCap Companion.
  ["Welcome to GoldCap"] = "GoldCap에 오신 것을 환영합니다",
  ["Your GoldCap prices"] = "내 GoldCap 가격",
  ["GoldCap puts its prices in item tooltips. At the auction house, the GoldCap tab has:"] =
    "GoldCap은 아이템 툴팁에 가격을 표시합니다. 경매장의 GoldCap 탭에는 다음이 있습니다.",
  ["Finds items listed below what they usually sell for, and checks each one before you buy."] =
    "평소 판매가보다 낮게 올라온 아이템을 찾고, 구매하기 전에 하나씩 확인합니다.",
  ["Finds items listed below what a vendor pays, or far below their usual price."] =
    "상인 판매가보다 낮게, 또는 평소 가격보다 훨씬 낮게 올라온 아이템을 찾습니다.",
  ["Prices everything in your bags. POST lists it, one item per click."] =
    "가방에 있는 모든 아이템의 가격을 매깁니다. 등록을 누르면 클릭 한 번에 아이템 하나씩 등록합니다.",
  ["What you sold, and the profit on each sale where GoldCap knows what you paid."] =
    "판매한 아이템과, GoldCap이 구매 가격을 아는 판매마다의 수익을 보여 줍니다.",
  ["Shopping lists for crafting: buys each item up to the price you set."] =
    "제작용 쇼핑 목록: 정해 둔 가격까지 각 아이템을 구매합니다.",
  ["No prices for your region yet"] = "아직 내 지역의 가격이 없습니다",
  ["Only the prices GoldCap came with, from %s ago"] = "GoldCap에 포함된 가격만 있음, %s 전 기준",
  ["Fresh prices from the Companion, %s ago"] = "Companion의 최신 가격, %s 전",
  ["The Companion last sent prices %s ago"] = "Companion이 마지막으로 가격을 보낸 때: %s 전",
  ["You pasted these prices %s ago"] = "이 가격을 붙여넣은 때: %s 전",
  ["The Companion's prices could not be read"] = "Companion의 가격을 읽을 수 없습니다",
  ["Everyone's prices are in, from %s ago"] = "모두의 가격이 반영됨, %s 전 기준",
  ["The GoldCap Companion brought another auction house's prices."] =
    "GoldCap Companion이 다른 경매장의 가격을 가져왔습니다.",
  ["To get this one's, let a scan here finish, type /reload, wait about ten seconds and type /reload again."] =
    "이 경매장의 가격을 받으려면 여기서 스캔이 끝날 때까지 기다린 뒤 /reload를 입력하고, 10초쯤 기다렸다가 /reload를 다시 입력하세요.",
  ["No prices from other players for this auction house yet"] = "이 경매장에는 아직 다른 플레이어의 가격이 없습니다",
  ["No fresh prices for your realm, so DEALS finds no deals. GoldCap Companion brings them and keeps them fresh: %s"] =
    "이 서버의 최신 가격이 없어 DEALS가 특가를 찾지 못합니다. GoldCap Companion이 가격을 가져와 늘 최신으로 유지합니다: %s",
  ["Your pasted prices are %s old. GoldCap Companion fetches fresh ones every 30 minutes and brings your groups from goldcap.gg: %s"] =
    "붙여넣은 가격은 %s 전 것입니다. GoldCap Companion이 30분마다 최신 가격을 가져오고 goldcap.gg의 그룹도 가져옵니다: %s",
  ["GoldCap Companion has not sent prices for %s. Check that it is running, its icon sits next to the clock: %s"] =
    "GoldCap Companion이 %s 동안 가격을 보내지 않았습니다. 실행 중인지 확인하세요. 아이콘은 시계 옆에 있습니다: %s",
  ["Could not read what the Companion wrote. Update GoldCap and GoldCap Companion: %s"] =
    "Companion이 기록한 내용을 읽지 못했습니다. GoldCap과 GoldCap Companion을 업데이트하세요: %s",
  ["GoldCap Companion adds every GoldCap player's scans of this auction house to yours, for more items with a price and newer prices: %s"] =
    "GoldCap Companion이 이 경매장에 대한 모든 GoldCap 플레이어의 검색을 내 검색에 더해 줘서, 가격이 있는 아이템이 늘고 가격도 더 최신이 됩니다: %s",
  ["No prices from other players for this auction house yet. If GoldCap Companion is not running, start it: %s"] =
    "이 경매장에는 아직 다른 플레이어의 가격이 없습니다. GoldCap Companion이 실행 중이 아니라면 실행하세요: %s",
  ["Nobody has shared a scan of this auction house for %s"] =
    "%s 동안 아무도 이 경매장의 스캔을 공유하지 않았습니다",
  ["Prices from your own scans only"] = "내 스캔으로 얻은 가격만 있음",
  ["These prices came with GoldCap and change only when GoldCap itself updates. DEALS needs fresh prices from your realm to find anything, so until then it finds no deals."] =
    "이 가격은 GoldCap에 포함된 것이며 GoldCap 자체가 업데이트될 때만 바뀝니다. DEALS는 무언가를 찾으려면 내 서버의 최신 가격이 필요하므로, 그때까지는 특가를 찾지 못합니다.",
  ["GoldCap came with no prices for your region, so DEALS finds no deals until GoldCap Companion brings them."] =
    "GoldCap에는 내 지역의 가격이 포함되어 있지 않으므로, GoldCap Companion이 가격을 가져올 때까지 DEALS는 특가를 찾지 못합니다.",
  ["New prices reach GoldCap every time you log in or type /reload."] =
    "새 가격은 접속할 때마다, 또는 /reload를 입력할 때 GoldCap에 반영됩니다.",
  ["DEALS and every price go by what it sent last. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "DEALS와 모든 가격은 Companion이 마지막으로 보낸 내용을 따릅니다. GoldCap Companion이 실행 중인지 확인하고(아이콘이 시계 옆에 있습니다) /reload를 입력하세요.",
  ["A pasted string goes stale within a day. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "붙여넣은 문자열은 하루 안에 오래됩니다. GoldCap Companion이 30분마다 최신 가격을 가져옵니다.",
  ["With prices this old, DEALS can show deals that are no longer there. GoldCap Companion fetches fresh prices for you every 30 minutes."] =
    "가격이 이렇게 오래되면 DEALS가 이미 없어진 특가를 보여 줄 수 있습니다. GoldCap Companion이 30분마다 최신 가격을 가져옵니다.",
  ["GoldCap could not read what the Companion wrote (%s). Update GoldCap and GoldCap Companion, then type /reload."] =
    "GoldCap이 Companion이 기록한 내용을 읽지 못했습니다(%s). GoldCap과 GoldCap Companion을 업데이트한 뒤 /reload를 입력하세요.",
  ["Your own scans and every other GoldCap player's are combined: for each item, the newer price wins."] =
    "내 스캔과 다른 모든 GoldCap 플레이어의 스캔이 합쳐집니다. 아이템마다 더 최신 가격이 적용됩니다.",
  ["Your own scans still work. Check that GoldCap Companion is running (its icon sits next to the clock), then type /reload."] =
    "내 스캔은 계속 작동합니다. GoldCap Companion이 실행 중인지 확인하고(아이콘이 시계 옆에 있습니다) /reload를 입력하세요.",
  ["Your own scans work meanwhile. If GoldCap Companion is not running, start it and type /reload."] =
    "그동안 내 스캔은 작동합니다. GoldCap Companion이 실행 중이 아니면 실행한 뒤 /reload를 입력하세요.",
  ["GoldCap Companion is running and brings every scan of this auction house that GoldCap players share, but none has come in lately. Your own scans still work."] =
    "GoldCap Companion이 실행 중이며 GoldCap 플레이어가 공유하는 이 경매장의 스캔을 모두 가져오지만, 최근에는 들어온 스캔이 없습니다. 내 스캔은 계속 작동합니다.",
  ["GoldCap knows only what your own scans of this auction house found. With GoldCap Companion you also get the scans of every GoldCap player here: more items with a price, and newer prices."] =
    "GoldCap은 내가 이 경매장을 스캔해서 찾은 내용만 압니다. GoldCap Companion을 쓰면 이곳 모든 GoldCap 플레이어의 스캔도 받아 가격이 있는 아이템이 늘고 가격도 더 최신이 됩니다.",
  ["Get GoldCap Companion"] = "GoldCap Companion 받기",
  ["A small free app for Windows, macOS and Linux. It fetches your realm's prices every 30 minutes, with no account needed. Its code is open on GitHub."] =
    "Windows, macOS, Linux용 작은 무료 앱입니다. 30분마다 내 서버의 가격을 가져오며 계정이 필요 없습니다. 코드는 GitHub에 공개되어 있습니다.",
  ["A small free app for Windows, macOS and Linux. Every 30 minutes it brings the prices every GoldCap player scanned on your auction house, with no account needed. Its code is open on GitHub."] =
    "Windows, macOS, Linux용 작은 무료 앱입니다. 30분마다 모든 GoldCap 플레이어가 내 경매장에서 스캔한 가격을 가져오며 계정이 필요 없습니다. 코드는 GitHub에 공개되어 있습니다.",
  ["1. Copy this link (%s) and open it in your browser:"] = "1. 이 링크(%s)를 복사해 브라우저에서 여세요.",
  ["2. Install GoldCap Companion and start it."] = "2. GoldCap Companion을 설치하고 실행하세요.",
  ["3. Back in the game, type /reload."] = "3. 게임으로 돌아와 /reload를 입력하세요.",
  ["Not installed on this computer? It is here:"] = "이 컴퓨터에 설치되어 있지 않나요? 여기 있습니다.",
  ["The latest version is here:"] = "최신 버전은 여기 있습니다.",
  ["/gc companion opens this window again."] = "/gc companion을 입력하면 이 창이 다시 열립니다.",
  ["Got it"] = "확인",
  ["Don't remind me"] = "다시 알리지 않기",
  ["sells within a day"] = "하루 안에 팔림",
  ["sells in about 1 day"] = "약 1일 뒤 팔림",
  ["sells in about %d days"] = "약 %d일 뒤 팔림",
  ["Sell here for %s, %s"] = "여기서 %s에 판매, %s",
  ["Sell on %s for %s, %s"] = "%s 서버에서 %s에 판매, %s",
  ["Pays more on %s, where you have no character: %s, %s"] = "캐릭터가 없는 %s 서버에서 더 비쌈: %s, %s",
  ["Among the 5 cheapest of %d realms"] = "%d개 서버 중 가장 싼 5곳",
  ["The price is checked against what this sold for across the region. Where it sells best is below."] = "가격은 지역 전체의 실제 판매가와 비교했습니다. 가장 잘 팔리는 서버는 아래에 있습니다.",
  ["Sell on"] = "판매 서버",
  ["Cheapest realms"] = "최저가 서버",
  ["Better on"] = "더 비싼 서버",
  ["under a day"] = "하루 이내",
  ["about 1 day"] = "약 1일",
  ["about %d days"] = "약 %d일",
  ["top 5 of %d"] = "%d곳 중 상위 5",
  ["this realm"] = "이 서버",
  ["Put in the Warband Bank"] = "전투부대 은행에 넣기",
  ["Take out to sell here"] = "꺼내서 여기서 판매",
  ["Can't be sold"] = "판매 불가",
  ["Warbound until equipped: the auction house refuses it"] = "착용 전까지 전투부대 귀속: 경매장에서 받지 않음",
  ["here: %s, %s"] = "여기: %s, %s",
  ["for %s: %s, %s"] = "%s 서버용: %s, %s",
  ["Then log in a character on that realm and open a bank: GoldCap lists what to take out."] = "그다음 그 서버의 캐릭터로 접속해 은행을 열면 GoldCap이 꺼낼 물건을 알려 줍니다.",
  ["Then list it from GoldCap's Sell tab at the auction house."] = "그다음 경매장에서 GoldCap 판매 탭으로 등록하세요.",
  ["At a bank: which flips to put in the Warband Bank for another of your realms, and which to take out and sell here. /gc route lists them anywhere."] = "은행에서: 다른 서버용으로 전투부대 은행에 넣을 되팔기 물건과 꺼내서 여기서 팔 물건을 알려 줍니다. /gc route로 어디서나 볼 수 있습니다.",
  ["Where each flip sells comes with the Companion's region data: nothing to go on yet."] = "되팔기 물건이 어디서 팔리는지는 Companion의 지역 데이터로 옵니다. 아직 없습니다.",
  ["Nothing in your bags sells notably better on another of your realms."] = "가방에 다른 서버에서 훨씬 비싸게 팔리는 물건이 없습니다.",
  ["What to take out of the Warband Bank shows at a bank."] = "전투부대 은행에서 꺼낼 물건은 은행에서 보입니다.",
  -- Followed groups: the DEALS chip and its tooltip.
  ["GROUP"] = "그룹",
  ["Listed at or under the deal price of a group you follow (%s)"] = "팔로우 중인 그룹의 딜 가격 이하로 등록됨 (%s)",
  -- Followed groups: a group's selling rule in words (Core/GroupRules.lua).
  ["1 at a time"] = "한 번에 1개",
  ["all you have"] = "가진 것 전부",
  ["%d h"] = "%d시간",
  ["not under %d%% of usual"] = "평소 가격의 %d%% 미만 금지",
  ["not under the cost to craft"] = "제작 비용 미만 금지",
  ["%d%% cheaper each time it comes back"] = "돌아올 때마다 %d%% 더 싸게",
  -- Followed groups: SELL's row, its mark and the dock.
  ["Group you follow: %s"] = "팔로우 중인 그룹: %s",
  ["Marked for you: it is in a group you follow."] = "자동 표시: 팔로우 중인 그룹의 아이템입니다.",
  ["under group floor"] = "그룹 하한 미만",
  ["the market is under your group's floor. Type a price to post anyway"] = "시세가 그룹 하한보다 낮습니다. 그래도 올리려면 가격을 입력하세요",
  -- Followed groups: cancel by a group's floor, and the cancel threshold.
  ["small undercut"] = "작은 가격 차",
  ["relisting would go under your group's floor. Hold"] = "재등록하면 그룹 하한보다 낮아집니다. 보류하세요",
  ["undercut by less than your cancel setting. Hold"] = "가격 차가 취소 설정보다 작습니다. 보류하세요",
  -- the cancel run (groups in the addon, task 13)
  ["Cancel %d lots? You lose %s in deposits. One press per lot, CONFIRM first."] = "물량 %d개를 취소할까요? 등록비 %s을(를) 잃습니다. 물량마다 한 번씩 누르고, 처음은 확인입니다.",
  ["Cancel %d lots? One press per lot, CONFIRM first."] = "물량 %d개를 취소할까요? 물량마다 한 번씩 누르고, 처음은 확인입니다.",
  ["Cancel 1 lot? You lose its %s deposit. Press CONFIRM."] = "물량 1개를 취소할까요? 등록비 %s을(를) 잃습니다. 확인을 누르세요.",
  ["Cancel 1 lot? Press CONFIRM."] = "물량 1개를 취소할까요? 확인을 누르세요.",
  ["CANCEL NEXT (%d)"] = "다음 취소 (%d)",
  ["Press again to cancel the next lot"] = "다시 누르면 다음 물량을 취소합니다",
  ["Stopped: 20 seconds without a press"] = "중지됨: 20초 동안 누르지 않음",
  ["Stop"] = "중지",
  ["Forget kept items"] = "보관 목록 비우기",
  ["Sell to vendor lists unbound items a vendor pays as much for as the auction house would after its cut, judged only by an auction house price from the last 24 hours, never by the prices built into the addon. Grey items are left to the vendor window's own Sell All Junk button."] = "상인에게 판매는 경매장에서 수수료를 뗀 뒤 받을 금액과 상인이 쳐주는 금액이 같거나 더 많은, 귀속되지 않은 아이템을 목록에 올립니다. 최근 24시간 안의 경매장 가격으로만 판단하며, 애드온에 내장된 가격은 쓰지 않습니다. 회색 아이템은 상인 창의 잡템 판매 버튼에 맡깁니다.",
  ["Sell to vendor"] = "상인에게 판매",
  ["Sell %d for %s"] = "%d개 판매: %s",
  ["%d more after this"] = "이후 %d개 더",
  ["Right click a line to keep that item."] = "줄을 우클릭하면 그 아이템을 보관합니다.",
  ["Never sell this"] = "절대 판매하지 않기",
  ["The game sells one stack per press here."] = "이곳에서는 한 번 누를 때마다 한 묶음씩 판매됩니다.",
  ["Sold %d stacks for %s. Buyback keeps the last 12 you sold."] = "%d묶음을 %s에 판매했습니다. 되사기에는 최근 판매한 12개가 남습니다.",
  ["Sold 1 stack for %s. Buyback keeps the last 12 you sold."] = "1묶음을 %s에 판매했습니다. 되사기에는 최근 판매한 12개가 남습니다.",
  ["Reagents cost %s"] = "재료 비용 %s",
  ["One craft sells for %s after the auction house cut"] = "1회 제작품 판매가 %s (경매장 수수료 제외)",
  ["Profit %s"] = "수익 %s",
  ["No GoldCap price for %s"] = "GoldCap 가격 없음: %s",
  ["Worth crafting"] = "제작할 만한 것",
  ["Sells about %s a day"] = "하루 약 %s회 판매",
  ["Slow seller"] = "잘 안 팔림",
  ["Reagents for one craft"] = "제작 1회 재료",
  ["Sold a day on your auction house"] = "내 경매장 하루 판매량",
  ["under one"] = "1개 미만",
  ["Profit a day if you sold them all"] = "모두 팔면 하루 수익",
  ["up to %s"] = "최대 %s",
  ["Deposit to post one"] = "1개 등록 보증금",
  ["%s, back when it sells"] = "%s, 판매되면 돌려받음",
  ["Click to open the recipe. Right-click to queue it."] = "클릭하면 제조법이 열립니다. 우클릭하면 대기열에 넣습니다.",
  ["Not learned yet. Click to see the recipe."] = "아직 배우지 않음. 클릭하면 제조법을 봅니다.",
  ["Unlearned recipes too"] = "배우지 않은 제조법도",
  ["Not learned"] = "배우지 않음",
  ["The profession window's own filter hides recipes you have not learned."] = "전문 기술 창의 필터가 배우지 않은 제조법을 숨기고 있습니다.",
  ["Best profit a craft"] = "1회 제작당 최고 수익",
  ["reagents at their cheapest quality"] = "재료는 가장 싼 품질 기준",
  ["Costs %s, sells for %s"] = "비용 %s, 판매가 %s",
  ["%d a craft. Costs %s, sells for %s"] = "1회 제작에 %d개. 비용 %s, 판매가 %s",
  ["about %s a day"] = "하루 약 %s개",
  ["Add one craft to the queue"] = "대기열에 제작 1회 추가",
  ["Hide this panel"] = "이 패널 숨기기",
  ["The GoldCap button at the window's edge brings it back. SETTINGS, DISPLAY turns both off."] =
    "창 가장자리의 GoldCap 버튼을 누르면 다시 표시됩니다. 설정의 표시에서 둘 다 끌 수 있습니다.",
  ["Note at vendors"] = "상인 창 알림",
  ["Show the GoldCap panel: Worth crafting and your craft queue."] = "GoldCap 패널 표시: 제작할 만한 것과 제작 대기열.",
  ["1 more recipe makes no profit now."] = "지금 수익이 없는 레시피가 1개 더 있습니다.",
  ["%d more recipes make no profit now."] = "지금 수익이 없는 레시피가 %d개 더 있습니다.",
  ["1 has no GoldCap price for a reagent or what it makes."] = "레시피 1개는 재료나 결과물의 GoldCap 가격이 없습니다.",
  ["%d have no GoldCap price for a reagent or what they make."] = "레시피 %d개는 재료나 결과물의 GoldCap 가격이 없습니다.",
  ["No recipe here has a GoldCap price yet"] = "아직 GoldCap 가격이 있는 레시피가 없습니다",
  ["No recipe here makes a profit now"] = "지금 수익이 나는 레시피가 여기에는 없습니다",
  ["This recipe"] = "이 레시피",
  ["In queue: %d"] = "대기열: %d",
  ["Restock to %d"] = "목표 %d개",
  ["Reagents"] = "재료",
  ["Sells for, after cut"] = "수수료 제외 판매가",
  ["Profit a craft"] = "1회 제작 수익",
  ["Add to queue"] = "대기열에 추가",
  ["Restock to"] = "목표 수량까지",
  ["How many crafts of %s?"] = "%s을(를) 몇 번 제작할까요?",
  ["Restock %s to how many? 0 takes it off the queue."] = "%s을(를) 몇 개까지 채울까요? 0이면 대기열에서 뺍니다.",
  ["Type a whole number"] = "정수를 입력하세요",
  ["Queue"] = "대기열",
  ["%d to craft"] = "제작할 수량 %d",
  ["%d to craft. Reagents for %d now"] = "제작할 수량 %d. 지금 재료로 %d개",
  ["Restock to %d: you hold %d, %d crafts"] = "목표 %d개: 보유 %d개, 제작 %d회",
  ["Restock to %d: you hold %d, 1 craft"] = "목표 %d개: 보유 %d개, 제작 1회",
  ["%d crafted, %d to go"] = "%d개 제작, %d개 남음",
  ["Crafting %d one after another. Moving stops it."] = "%d개를 차례로 제작하는 중입니다. 움직이면 멈춥니다.",
  ["Auctions not counted yet: open GoldCap's Sell tab at the auction house"] = "경매 물품은 아직 세지 않았습니다. 경매장에서 GoldCap 판매 탭을 여세요",
  ["Remove from queue"] = "대기열에서 빼기",
  ["The queue is empty. Add a recipe from This recipe."] = "대기열이 비어 있습니다. '이 레시피'에서 레시피를 추가하세요.",
  ["Missing"] = "부족",
  ["about %s to buy"] = "구매 비용 약 %s",
  ["%d have no price yet"] = "%d개는 아직 가격이 없습니다",
  ["1 has no price yet"] = "1개는 아직 가격이 없습니다",
  ["%d in your mailbox"] = "우편함에 %d개",
  ["about %s"] = "약 %s",
  ["%s is not sold on the auction house"] = "%s은(는) 경매장에서 팔지 않습니다",
  ["Nothing is missing for the queue"] = "대기열에 부족한 재료가 없습니다",
  ["Nothing to buy. Take what waits in your mailbox before you craft."] =
    "구매할 것이 없습니다. 제작하기 전에 우편함에 있는 것을 꺼내세요.",
  ["Some reagents wait in your mailbox. Take them out before you craft."] =
    "일부 재료가 우편함에 있습니다. 제작하기 전에 꺼내세요.",
  ["Make a BUY list"] = "BUY 목록 만들기",
  ["The BUY tab at the auction house buys what is missing, and the list follows the queue."] =
    "경매장 BUY 탭이 부족한 것을 사며, 목록은 대기열을 따라갑니다.",
  ["Craft queue"] = "제작 대기열",
  ["BUY list %s is ready in the BUY tab at the auction house"] = "BUY 목록 %s이(가) 경매장 BUY 탭에 준비되었습니다",
  ["Currency %d"] = "화폐 %d",
  ["%d in bags, %d in the Warband Bank"] = "가방에 %d, 전투부대 은행에 %d",
  ["Keep in bags: %d of each"] = "가방에 남길 수: 각 %d개",
  ["How many of each item in %s to keep in your bags?"] = "%s의 각 아이템을 가방에 몇 개 남길까요?",
  ["Stays in bags: %s ×%d, can still be refunded"] = "가방에 남음: %s ×%d, 아직 환불할 수 있음",
  ["Stays in bags: %s ×%d, the Warband Bank does not take it"] = "가방에 남음: %s ×%d, 전투부대 은행에 넣을 수 없음",
  ["%d in bags, %d in your bank"] = "가방에 %d, 캐릭터 은행에 %d",
  ["Stays in bags: %s ×%d, your bank does not take it"] = "가방에 남음: %s ×%d, 캐릭터 은행에 넣을 수 없음",
  ["None of your groups' items are in your bags or this bank."] = "그룹의 아이템이 가방이나 이 은행에 없습니다.",
  ["None of your groups' items are in your bags or this bank. %s holds some of them: pick it at the top."] =
    "그룹의 아이템이 가방이나 이 은행에 없습니다. 일부가 %s에 있습니다. 위에서 선택하세요.",
  ["You follow no groups yet. Follow some on goldcap.gg under Groups, and the GoldCap Companion brings them here: what each holds in your bags and this bank, to store or take out in one press."] =
    "아직 팔로우한 그룹이 없습니다. goldcap.gg의 그룹에서 팔로우하면 GoldCap Companion이 여기로 가져옵니다. 각 그룹이 가방과 이 은행에 가진 것을 한 번에 보관하거나 꺼낼 수 있습니다.",
  -- GoldCap Hoard, the window beside the bank (UI/HoardFrame.lua, UI/HoardRow.lua).
  ["Hoard"] = "보물창고",
  ["Bags %d free"] = "가방 빈칸 %d",
  ["Bank %d free"] = "은행 빈칸 %d",
  ["Your groups"] = "내 그룹",
  ["bags"] = "가방",
  ["bank"] = "은행",
  ["Store all"] = "모두 넣기",
  ["Take all out"] = "모두 꺼내기",
  ["Store"] = "넣기",
  ["Take out"] = "꺼내기",
  ["%s ×%d (%d left)"] = "%s ×%d (%d개 남음)",
  ["Nothing to move"] = "옮길 것 없음",
  ["Gather"] = "채집",
  ["Craft"] = "제작",
  ["Flip"] = "되팔기",
  ["Stock"] = "비축",
  ["%d groups"] = "그룹 %d개",
  ["%d more groups have nothing to move at this bank"] = "이 은행에서 옮길 것이 없는 그룹 %d개 더",
  ["1 more group has nothing to move at this bank"] = "이 은행에서 옮길 것이 없는 그룹 1개 더",
  -- Its search row, the selection bar and a run's cast bar (UI/HoardList.lua).
  ["To move here %d"] = "옮길 것 %d",
  ["All %d"] = "전체 %d",
  ["By value"] = "가치순",
  ["By name"] = "이름순",
  ["No group or item matches your search."] = "검색과 일치하는 그룹이나 아이템이 없습니다.",
  ["%d groups selected"] = "그룹 %d개 선택됨",
  ["1 group selected"] = "그룹 1개 선택됨",
  ["Clear the selection"] = "선택 해제",
  ["Moving to %s"] = "%s으로 옮기는 중",
  ["Moving to your bags"] = "가방으로 옮기는 중",
  ["Tick groups to move several at once"] = "여러 그룹을 한 번에 옮기려면 체크하세요",
  ["Worth about %s"] = "약 %s 가치",
  ["Stop moving"] = "옮기기 중지",
  ["%d stacks into %s"] = "%d묶음을 %s으로",
  ["1 stack into %s"] = "1묶음을 %s으로",
  ["%d stacks into your bags"] = "%d묶음을 가방으로",
  ["1 stack into your bags"] = "1묶음을 가방으로",
  -- GoldCap Hoard: its tiles (UI/HoardTiles.lua), carry cards (UI/HoardCarry.lua) and footer (UI/HoardFooter.lua).
  [", %d not shown"] = ", %d개 숨김",
  ["Ready now"] = "지금 준비됨",
  ["Prices are up"] = "가격 상승",
  ["For your crafts"] = "제작용",
  ["Put away"] = "정리해 넣기",
  ["%d items sell above your usual price"] = "아이템 %d개가 평소 가격보다 비싸게 팔립니다",
  ["1 item sells above your usual price"] = "아이템 1개가 평소 가격보다 비싸게 팔립니다",
  ["Nothing sells above your usual price now"] = "지금은 평소 가격보다 비싸게 팔리는 것이 없습니다",
  ["Reagents for the %d crafts in your queue"] = "대기열의 제작 %d회에 필요한 재료",
  ["Reagents for the craft in your queue"] = "대기열의 제작 1회에 필요한 재료",
  ["Your craft queue is empty"] = "제작 대기열이 비어 있습니다",
  ["What you are not selling now, keeping what each group keeps"] = "지금 팔지 않는 것, 그룹별 보관 수량은 가방에 남깁니다",
  ["Take out %s"] = "%s 꺼내기",
  ["Take out %d stacks"] = "%d묶음 꺼내기",
  ["Take out 1 stack"] = "1묶음 꺼내기",
  ["Store %d stacks"] = "%d묶음 넣기",
  ["Store 1 stack"] = "1묶음 넣기",
  ["%d stacks"] = "%d묶음",
  ["1 stack"] = "1묶음",
  ["and %d more"] = "외 %d개",
  ["These sell above the usual price you set for their group."] = "그룹에 정한 평소 가격보다 비싸게 팔리는 아이템입니다.",
  ["Price per unit: now / usual"] = "개당 가격: 현재 / 평소",
  ["Takes them out to your bags, ready for the Sell tab."] = "가방으로 꺼내 판매 탭에서 바로 등록할 수 있게 합니다.",
  ["What your craft queue needs that your bags lack, from this bank."] = "제작 대기열에 필요하지만 가방에 없는 것을 이 은행에서 꺼냅니다.",
  ["Per reagent: need / in bags / taken"] = "재료별: 필요 / 가방 / 꺼냄",
  ["Leaves out what sells above its usual price and what your craft queue needs."] = "평소 가격보다 비싸게 팔리는 것과 제작 대기열에 필요한 것은 빼고 넣습니다.",
  ["Carry to another realm"] = "다른 서버로 옮기기",
  ["Put in"] = "넣기",
  ["Make room"] = "공간 만들기",
  ["Put back"] = "되돌리기",
  ["Moves every stack in your bags that %s takes, except a hearthstone, and remembers what went for Put back."] = "귀환석을 빼고, 가방에서 %s에 넣을 수 있는 묶음을 모두 옮기고, 되돌리기를 위해 기억합니다.",
  ["Takes back from %s what Make room put there. It lands wherever your bags have room, not in its old slots."] = "공간 만들기로 %s에 넣은 것을 되찾아옵니다. 원래 칸이 아니라 가방의 빈칸으로 들어갑니다.",
  ["What Make room put away is in %s: switch to it to put it back."] = "공간 만들기로 넣은 것은 %s에 있습니다. 되돌리려면 그쪽으로 전환하세요.",
  ["Make room has put nothing away to bring back."] = "공간 만들기로 넣어 둔 것이 없어 되돌릴 것이 없습니다.",
  ["Prices from the Companion, %s ago"] = "Companion 가격, %s 전",
  ["What Make room put away is still in %s: put it back first."] = "공간 만들기로 넣은 것이 아직 %s에 있습니다. 먼저 되돌리세요.",
  ["A newer version of GoldCap saved what Make room remembers: update GoldCap to use it."] = "더 새로운 버전의 GoldCap이 공간 만들기의 기록을 저장했습니다. 사용하려면 GoldCap을 업데이트하세요.",
  ["GoldCap does not know this character's name and realm yet, so Make room cannot remember what it puts away."] = "GoldCap이 아직 이 캐릭터의 이름과 서버를 알지 못해 공간 만들기가 넣은 것을 기억할 수 없습니다.",
  ["GROUPS"] = "그룹",
  ["ALL %d"] = "전체 %d",
  ["MY GROUPS %d"] = "내 그룹 %d",
  ["MY GROUPS"] = "내 그룹",
  ["Post goes through your groups only"] = "등록은 내 그룹만 차례로 진행합니다",
  ["Post goes through %s only"] = "등록은 %s만 차례로 진행합니다",
  ["Nothing left in this group"] = "이 그룹에 남은 것이 없음",
  ["Everything from this group in your bags is posted. Pick ALL to see the rest of your bags."] = "가방에 있던 이 그룹의 아이템은 모두 등록했습니다. 나머지 가방을 보려면 전체를 고르세요.",
  ["Nothing of this group is listed"] = "이 그룹은 등록된 경매가 없음",
  ["None of this group's items has a live lot. Pick ALL to see every lot."] =
    "이 그룹의 아이템 중 진행 중인 경매가 없습니다. 모든 경매를 보려면 전체를 고르세요.",
  ["Posting your groups: %d of %d done"] = "내 그룹 등록 중: %d/%d 완료",
  ["Posting %s: %d of %d done"] = "%s 등록 중: %d/%d 완료",
  ["your default from Settings"] = "설정의 기본 가격",
  ["%s never posts under %s"] = "%s은(는) %s 미만으로 등록하지 않습니다",
  ["Every item opens at this price. A group's floor still holds, and a price under what you paid still shows in red."] = "모든 아이템이 이 가격으로 시작합니다. 그룹 하한은 그대로 지켜지고, 산 가격보다 낮은 가격은 계속 빨간색으로 표시됩니다.",
  ["Sells here within a day"] = "이 서버에서 하루 안에 팔림",
  ["Sells here in about 1 day"] = "이 서버에서 약 1일 뒤 팔림",
  ["Sells here in about %d days"] = "이 서버에서 약 %d일 뒤 팔림",
  ["Sells on %s within a day"] = "%s 서버에서 하루 안에 팔림",
  ["Sells on %s in about 1 day"] = "%s 서버에서 약 1일 뒤 팔림",
  ["Sells on %s in about %d days"] = "%s 서버에서 약 %d일 뒤 팔림",
  ["Sold once in 7 days"] = "7일간 1회 판매",
  ["Sold %d times in 7 days"] = "7일간 %d회 판매",
  ["after the 5% cut, if it sells at the region's price"] = "수수료 5% 제외, 지역 가격에 팔린다면",
  ["a unit, at or under the group's price of %s"] = "개당 가격, 그룹 가격 %s 이하",
  ["From a group you follow on goldcap.gg. Whether it resells is yours to judge."] = "goldcap.gg에서 팔로우 중인 그룹의 아이템입니다. 되팔릴지는 직접 판단하세요.",
  ["Region price"] = "지역 가격",
  ["Group's price"] = "그룹 가격",
  ["at or under the group's price. Click Buy to purchase"] = "그룹 가격 이하. Buy를 눌러 구매하세요",
  ["price checked a moment ago. Whether it sells is your call"] = "방금 가격을 확인했습니다. 팔릴지는 직접 판단하세요",
  ["GoldCap is checking prices here"] = "GoldCap이 여기서 가격을 확인하는 중입니다",
  ["The auction house shows GoldCap's searches in this list, so it changes on its own. To use the list yourself, search, pick a category or click the star. GoldCap then leaves it to you until you click AUTO or SCAN."] =
    "경매장이 GoldCap의 검색 결과를 이 목록에 보여 주므로 목록이 저절로 바뀝니다. 직접 쓰려면 검색하거나, 분류를 고르거나, 별을 누르세요. 그러면 자동이나 검색 버튼을 누를 때까지 GoldCap이 목록을 건드리지 않습니다.",
  ["On this board, Auto keeps checking the items it watches, round after round. Switch to Commodities and it scans the commodity market again."] =
    "이 목록에서는 자동이 지켜보는 아이템을 계속 차례로 확인합니다. 재료로 전환하면 다시 재료 시장을 검색합니다.",
  ["Craft %d"] = "%d개 제작",
  ["Crafting"] = "제작 중",
  ["Crafting %s now. Wait for it to finish."] = "%s 제작 중입니다. 끝날 때까지 기다리세요.",
  ["Crafts %d now, one after another, with the reagents the profession window would use. Moving stops it."] =
    "지금 %d개를 차례로 제작합니다. 전문 기술 창이 고를 재료를 씁니다. 움직이면 멈춥니다.",
  ["Open %s to craft it here."] = "여기서 제작하려면 %s 창을 여세요.",
  ["Open this recipe's profession to craft it here."] = "여기서 제작하려면 이 제조법의 전문 기술 창을 여세요.",
  ["Not enough reagents for one craft. Missing below says what to get."] =
    "한 번 제작할 재료가 부족합니다. 아래 부족 항목에서 필요한 것을 확인하세요.",
  -- Send to alts: the window beside the mailbox (UI/MailAltsFrame.lua).
  ["Send to alts"] = "부캐에게 보내기",
  ["Postage"] = "우편 요금",
  ["Send all"] = "모두 보내기",
  ["1 mail to 1 of your characters"] = "우편 1통, 내 캐릭터 1명에게",
  ["%d mails to 1 of your characters"] = "우편 %d통, 내 캐릭터 1명에게",
  ["%d mails to %d of your characters"] = "우편 %d통, 내 캐릭터 %d명에게",
  ["%s to %s"] = "%s: %s에게",
  ["%s to %s in one mail"] = "%s: %s에게 우편 한 통으로",
  ["%s, %s"] = "%s, %s",
  ["%s and %s"] = "%s 및 %s",
  ["%s. %d stacks."] = "%s. %d묶음.",
  ["%s. 1 stack."] = "%s. 1묶음.",
  ["Sending 1 mail"] = "우편 1통 보내는 중",
  ["Sending %d mails"] = "우편 %d통 보내는 중",
  ["%s went to %s."] = "%s: %s에게 보냄.",
  ["%s went to %s in one mail."] = "%s: %s에게 우편 한 통으로 보냄.",
  ["Sending %s to %s now."] = "지금 %s을(를) %s에게 보내는 중.",
  ["Mail %d of %d: %s to %s"] = "우편 %d/%d: %s, %s에게",
  ["%d sent"] = "%d통 보냄",
  ["Nothing to send now"] = "지금 보낼 것이 없습니다",
  ["Follow groups on goldcap.gg to send them to your alts here."] = "goldcap.gg에서 그룹을 팔로우하면 여기서 부캐에게 보낼 수 있습니다.",
  ["Your groups have nothing in your bags beyond what they keep."] = "가방에 있는 그룹 아이템은 남길 수량뿐입니다.",
  ["Your groups in your bags"] = "가방 속 내 그룹",
  ["Gold is never sent, and what a group keeps stays in your bags. Soulbound items stay too. Each mail holds up to 12 stacks, so a big group goes in a few mails."] =
    "골드는 보내지 않으며, 그룹이 남기는 수량은 가방에 남습니다. 귀속 아이템도 남습니다. 우편 한 통에 최대 12묶음이 들어가므로 큰 그룹은 여러 통으로 나뉩니다.",
  ["Keep %d"] = "남길 수 %d",
  ["Who sells it?"] = "누가 판매하나요?",
  ["This character"] = "이 캐릭터",
  ["Send"] = "보내기",
  ["Send to %s? Press again"] = "%s에게 보낼까요? 다시 누르세요",
  ["Sent"] = "보냄",
  ["Sending"] = "보내는 중",
  ["Next"] = "다음",
  ["Choose who it goes to, once. GoldCap remembers."] = "받을 캐릭터를 한 번만 고르세요. GoldCap이 기억합니다.",
  ["This character sells them, so they stay."] = "이 캐릭터가 판매하므로 남겨 둡니다.",
  ["Nothing to send beyond what it keeps."] = "남길 수량 외에 보낼 것이 없습니다.",
  ["Bound to you: a mail cannot take it."] = "귀속 아이템: 우편으로 보낼 수 없습니다.",
  ["Can still be refunded: a mail would end that, so it stays."] = "아직 환불 가능: 우편으로 보내면 환불할 수 없으므로 남겨 둡니다.",
  ["Who sells %s?"] = "%s은(는) 누가 판매하나요?",
  ["Your characters on this realm"] = "이 서버의 내 캐릭터",
  ["Type a name"] = "이름 입력",
  ["Nobody yet"] = "아직 없음",
  ["gets %s"] = "%s 받음",
  ["seen today"] = "오늘 접속",
  ["seen yesterday"] = "어제 접속",
  ["seen %d days ago"] = "%d일 전 접속",
  ["Name or Name-Realm"] = "이름 또는 이름-서버",
  ["A name that is not one of your characters is asked about once, before the first mail goes."] =
    "내 캐릭터가 아닌 이름은 첫 우편을 보내기 전에 한 번 확인합니다.",
  ["Type a character name"] = "캐릭터 이름을 입력하세요",
  ["Mail goes only to a character on this realm or a connected one."] = "우편은 이 서버나 연결된 서버의 캐릭터에게만 보낼 수 있습니다.",
  ["Mail goes only to a character of your faction."] = "우편은 같은 진영의 캐릭터에게만 보낼 수 있습니다.",
  ["Don't send this group"] = "이 그룹은 보내지 않기",
  ["Send this group again"] = "이 그룹 다시 보내기",
  ["Not sent"] = "보내지 않음",
  ["Not sent from this realm."] = "이 서버에서는 보내지 않습니다.",
  ["Show 1 group not sent"] = "보내지 않는 그룹 1개 보기",
  ["Show %d groups not sent"] = "보내지 않는 그룹 %d개 보기",
  ["Hide the groups not sent"] = "보내지 않는 그룹 숨기기",
  ["Every group here is set not to be sent."] = "여기 있는 모든 그룹이 보내지 않도록 설정되어 있습니다.",
  ["The mailbox did not answer. Check your bags and the Send Mail tab."] = "우편함이 응답하지 않았습니다. 가방과 우편 보내기 탭을 확인하세요.",
  ["Stopped: something is on your cursor."] = "중지됨: 커서에 무언가 들려 있습니다.",
  ["No free bag slot to split %s, so more of it stays than its keep."] = "%s을(를) 나눌 빈 가방 칸이 없어 보관 수량보다 더 많이 남습니다.",
  ["The split did not show up in your bags in time and was put back."] = "나눈 수량이 제때 가방에 나타나지 않아 원래 자리로 돌려놓았습니다.",
  ["Stopped: the Send Mail tab already holds items."] = "중지됨: 우편 보내기 탭에 이미 아이템이 있습니다.",
  ["Stopped: %s would not go into the mail."] = "중지됨: %s을(를) 우편에 넣을 수 없었습니다.",
  ["Stopped."] = "중지됨.",
  ["The Send Mail tab was closed."] = "우편 보내기 탭이 닫혔습니다.",
  ["Sent 1 mail."] = "우편 1통을 보냈습니다.",
  ["Sent %d mails."] = "우편 %d통을 보냈습니다.",
  ["The mail to %s did not go."] = "%s에게 보낸 우편은 발송되지 않았습니다.",
  ["Postage is %s and this character has %s."] = "우편 요금: %s, 이 캐릭터의 소지금: %s.",
  ["Your other characters show here once each has logged in with GoldCap."] =
    "다른 캐릭터는 각자 GoldCap을 켜고 한 번 접속하면 여기에 표시됩니다.",
  ["Disenchant"] = "마력 추출",
  ["Disenchant next"] = "다음 아이템 마력 추출",
  ["Now"] = "지금",
  ["Mats pay more: about %s against %s from a vendor."] = "재료가 더 이득입니다: 약 %s, 상점 판매는 %s.",
  ["A vendor pays more: %s against about %s in mats."] = "상점이 더 이득입니다: %s, 재료는 약 %s.",
  ["GoldCap learns what this gives the first time."] = "GoldCap은 처음 추출할 때 무엇이 나오는지 배웁니다.",
  ["GoldCap has no price yet for what this gives."] = "GoldCap에 아직 나오는 재료의 가격이 없습니다.",
  ["The auction house pays more: %s after its cut."] = "경매장이 더 이득입니다: 수수료 후 %s.",
  ["Disenchanting"] = "마력 추출 중",
  ["One press, one item. A key works too: %s, GoldCap, %s."] = "한 번 누르면 아이템 하나. 단축키도 됩니다: %s, GoldCap, %s.",
  ["You get about"] = "예상 획득량",
  ["Got so far"] = "지금까지 획득",
  ["GoldCap learns what these give as you disenchant."] = "마력 추출을 할수록 GoldCap이 무엇이 나오는지 배웁니다.",
  ["In this order"] = "이 순서로",
  ["Mats"] = "재료",
  ["Never disenchant this"] = "마력 추출하지 않기",
  ["Left out: the auction house pays more"] = "제외: 경매장이 더 이득",
  ["Left out: a vendor pays more"] = "제외: 상점이 더 이득",
  ["Mats: about %s"] = "재료: 약 %s",
  ["Vendor %s, mats about %s"] = "상점 %s, 재료 약 %s",
  ["Disenchant anyway"] = "그래도 추출",
  ["Mats is what your own disenchants of such items gave, at today's prices. Never on the list: items in an equipment set, items you can still return or trade, items in a group you follow, and items you keep. Click a line to disenchant it next. Right-click a line to keep an item."] =
    "재료는 이런 아이템을 직접 마력 추출해서 얻은 것을 오늘 가격으로 계산한 값입니다. 목록에 넣지 않는 것: 장비 구성에 든 아이템, 아직 환불하거나 거래할 수 있는 아이템, 팔로우 중인 그룹의 아이템, 보관하는 아이템. 줄을 클릭하면 그 아이템을 다음에 추출합니다. 줄을 우클릭하면 그 아이템을 보관합니다.",
  ["Nothing in your bags to disenchant."] = "가방에 마력 추출할 것이 없습니다.",
  ["Worth disenchanting: %d"] = "마력 추출이 이득: %d",
  ["Not learned yet: %d"] = "아직 배우지 않음: %d",
  ["The auction house pays more: %d"] = "경매장이 더 이득: %d",
  ["A vendor pays more: %d"] = "상점이 더 이득: %d",
  -- GoldCap's button on the minimap (UI/MinimapButton.lua).
  ["Deals board"] = "거래 목록",
  ["Disenchant (%d)"] = "마력 추출 (%d)",
  ["Hide this button"] = "이 버튼 숨기기",
  ["Click for GoldCap. Drag to move it."] = "클릭하면 GoldCap이 열립니다. 끌어서 옮길 수 있습니다.",
  ["The GoldCap button by the minimap is hidden. Type /gc minimap to bring it back."] =
    "미니맵 옆 GoldCap 버튼을 숨겼습니다. 다시 표시하려면 /gc minimap을 입력하세요.",
  ["Nothing worth disenchanting now: a vendor pays more for everything below."] =
    "지금은 마력 추출할 만한 것이 없습니다: 아래는 모두 상점이 더 이득입니다.",
  ["Nothing worth disenchanting now: everything below sells for more."] =
    "지금은 마력 추출할 만한 것이 없습니다: 아래는 모두 파는 편이 더 이득입니다.",
  ["This character does not know Disenchant."] = "이 캐릭터는 마력 추출을 모릅니다.",
  ["item level %d"] = "아이템 레벨 %d",
  ["%s, next"] = "%s, 다음",
  ["%s, AH pays more"] = "%s, 경매장이 더 이득",
  ["%s, vendor pays more"] = "%s, 상점이 더 이득",
  ["kept"] = "보관",
  ["cannot be disenchanted"] = "마력 추출 불가",
  ["not learned yet"] = "아직 배우지 않음",
  ["no price yet"] = "아직 가격 없음",
  ["Kept: 1 item"] = "보관: 1개",
  ["Kept: %d items"] = "보관: %d개",
  ["Show"] = "보기",
  ["Never disenchanted"] = "마력 추출하지 않음",
  ["Disenchant it again"] = "다시 마력 추출",
  ["GoldCap could not disenchant these"] = "GoldCap이 추출하지 못한 아이템",
  ["Try again"] = "다시 시도",
  -- WoW: Forever's cancel and its deposit (Services/Sell/Cancel.lua, Core/SellPositions.lua, 2026-11-06)
  ["Cancel this lot and lose its %s deposit. Click again to confirm"] = "이 물량을 취소하고 등록비 %s을(를) 잃습니다. 다시 클릭하면 확정됩니다",
  ["the deposit a cancel loses may be more than relisting wins back. Hold"] =
    "취소로 잃는 등록비가 재등록으로 되찾는 금액보다 클 수 있습니다. 보류하세요",
  ["deposit"] = "등록비",
  -- WoW: Forever: a post's deposit (UI/Sell/PostPanel.lua) and below_deposit (Core/PostQueue.lua), 2026-11-06
  ["deposit %s"] = "등록비 %s",
  ["deposit outweighs the gain"] = "등록비가 이익보다 큼",
  -- WoW: Forever: an item's price is whole silver, the Post click's net (Services/Sell/Post.lua), 2026-11-06
  ["This item posts at whole silver only. Set a price without copper"] =
    "이 아이템은 은 단위로만 등록됩니다. 동 없이 가격을 정하세요",
  -- WoW: Forever's crafting panel (UI/CraftPanel_Camelot.lua): where its prices come from, and a
  -- vendor's reagent priced at the merchant (Core/VendorPrices.lua), 2026-11-07
  ["Prices from your scan %s ago and the Companion %s ago"] =
    "내 검색(%s 전)과 Companion(%s 전)의 가격",
  ["Prices from your scan %s ago"] = "내 검색 가격, %s 전",
  ["A reagent a vendor sells gets its price once you open that vendor."] =
    "상인이 판매하는 재료는 그 상인 창을 열면 가격이 생깁니다.",
  ["An auction house price needs at least %d listed."] =
    "경매장 가격은 최소 %d개가 등록되어 있어야 합니다.",
  ["Sell for at least %s each to break even."] =
    "본전을 찾으려면 개당 최소 %s에 파세요.",
  -- SELL: a post held because what is already up covers the sale pace (WoW: Forever).
  ["Enough listed"] = "충분히 올림",
  -- SELL: holds and the raise offer on WoW: Forever.
  ["Keeps coming back"] = "계속 돌아옴",
  ["Earns under %s"] = "%s 미만 수익",
  ["Raise: next price is %d%% higher"] = "올리기: 다음 가격이 %d%% 높음",
  ["Your %d already up cover about %d h of sales. POST lists %d more."] =
    "이미 올린 %d개로 약 %d시간 판매량을 채웁니다. 등록을 누르면 %d개를 더 올립니다.",
  ["Enough of these are up already. Press POST again to list yours anyway"] =
    "이미 충분히 올렸습니다. 그래도 올리려면 등록을 다시 누르세요",
  -- SELL: sale pace, duration and returns on WoW: Forever.
  ["About %d sell in %d h on this auction house."] = "여기서 약 %d개가 %d시간 안에 팔립니다.",
  ["Nobody bought this here in the last %d days. Posting 1 to test the price."] =
    "최근 %d일 동안 여기서 아무도 사지 않았습니다. 가격을 시험하려고 1개만 올립니다.",
  ["Nobody bought this here in the last day. Posting 1 to test the price."] =
    "최근 하루 동안 여기서 아무도 사지 않았습니다. 가격을 시험하려고 1개만 올립니다.",
  ["Sells about %s a day here"] = "여기서 하루 약 %s개 팔림",
  ["No sales here in %d days"] = "%d일 동안 여기서 판매 없음",
  ["No sales here in the last day"] = "최근 하루 동안 여기서 판매 없음",
  ["24 h: about %s sell a day here."] = "24시간: 여기서 하루 약 %s개 팔립니다.",
  ["24 h: came back unsold %d times at %d h."] = "24시간: %d번 팔리지 않고 돌아옴(%d시간 등록).",
  ["Deposit %s instead of %s, returned when it sells."] = "등록비 %s(기존 %s), 팔리면 돌려받습니다.",
  ["Post slow sellers for 24 h"] = "잘 안 팔리는 물건은 24시간 등록",
  ["When you pick no duration and no group sets one, an item that sells under one per post, or came back unsold twice, goes up for 24 h."] =
    "기간을 고르지 않았고 그룹 규칙도 없으면, 한 번 등록에 하나도 안 팔릴 물건이나 두 번 팔리지 않고 돌아온 물건은 24시간으로 올립니다.",
  ["Weapons and armor with a suffix, as in \"of the Bear\", always do."] =
    "“곰의”처럼 접미사가 붙은 무기와 방어구는 항상 24시간입니다.",
  ["Came back unsold %d times since its last sale."] = "마지막 판매 후 %d번 팔리지 않고 돌아왔습니다.",
  ["Came back unsold once since its last sale."] = "마지막 판매 후 한 번 팔리지 않고 돌아왔습니다.",
  -- WoW: Forever's HERO tab (UI/HeroFrame.lua).
  ["Attack power"] = "전투력",
  ["Attack power, crit and dodge"] = "전투력, 치명타, 회피",
  ["Health while you level"] = "레벨업하는 동안 생명력",
  ["Mana and spell crit"] = "마나와 주문 극대화",
  ["Health and mana back between fights"] = "전투 사이 생명력과 마나 회복",
  ["Less damage from hits"] = "받는 공격 피해 감소",
  ["From Equip lines"] = "착용 효과에서",
  ["Spell damage and healing"] = "주문 공격력과 주문 치유",
  ["The weapon's damage per second"] = "무기의 초당 공격력",
  ["Main hand, about 14 attack power. Off hand half. A gun, bow or thrown weapon counts for its stats only"] =
    "주장비: 전투력 약 14. 보조장비는 절반. 총, 활, 투척 무기는 능력치만 반영됨",
  ["Main hand, about 14 attack power"] = "주장비: 전투력 약 14",
  ["The bow, gun or crossbow: about 14 attack power. Melee weapons hardly count"] =
    "활, 총, 석궁: 전투력 약 14. 근접 무기는 거의 반영되지 않음",
  ["The wand's damage per second. A staff or dagger counts for its stats only"] =
    "마법봉의 초당 공격력. 지팡이나 단검은 능력치만 반영됨",
  ["Cat and bear forms do not use it, so it counts for nothing"] =
    "표범 변신과 곰 변신은 무기 공격력을 쓰지 않아 반영되지 않음",
  ["%s · level %d"] = "%s · %d레벨",
  ["Scan %s ago"] = "%s 전 스캔",
  ["Scan again to read each version's own stats."] = "다시 스캔하면 버전마다 고유한 능력치를 읽습니다.",
  ["Mount at 40"] = "40레벨 탈것",
  ["GoldCap's pick: part of the strongest mix your gold pays for"] = "GoldCap 추천: 보유 골드로 살 수 있는 가장 강한 조합의 일부",
  ["How HERO works"] = "HERO 사용법",
  ["Open BUY and buy the list there, at the auction house. Choose stats sets what HERO looks for."] =
    "BUY를 열어 경매장에서 목록을 구매하세요. 능력치 선택에서 HERO가 찾을 능력치를 정할 수 있습니다.",
  ["HERO: gear upgrades for your character from the auction house"] =
    "HERO: 경매장에서 찾는 내 캐릭터의 장비 업그레이드",
  ["Open BUY"] = "BUY 열기",
  ["Nothing on the auction house fits the gold you carry yet."] =
    "아직 경매장에 가진 골드로 살 수 있는 것이 없습니다.",
  ["What counts for a %s"] = "%s에게 중요한 능력치",
  ["The list changes as you type"] = "입력하는 대로 목록이 바뀝니다",
  ["Strength, Agility, Attack Power and DPS come from your character and change as it levels and gears up. Change a number and yours stay until Reset."] =
    "힘, 민첩성, 전투력, 초당 공격력은 캐릭터에서 가져오며 레벨이 오르고 장비를 갖출수록 바뀝니다. 숫자를 바꾸면 초기화할 때까지 직접 정한 값이 유지됩니다.",
  ["Sword, mace, fist"] = "도검, 둔기, 장착 무기",
  ["Dagger"] = "단검",
  ["From the weapon in your main hand. Backstab needs a dagger."] =
    "주장비 무기에 따라 정해집니다. 기습은 단검이 필요합니다.",
  ["Reset to %s"] = "%s 기본값으로 초기화",
  ["Gold for your mount"] = "탈것을 위한 골드",
  ["Riding at level 40"] = "40레벨부터 탈것 타기",
  ["Gold you carry"] = "보유 골드",
  ["Your bags"] = "내 가방",
  ["Each stack at the better of a vendor and the AH"] = "묶음마다 상인 판매가와 경매장 가격 중 높은 쪽",
  ["%d items fetch more on the AH"] = "경매장에서 더 비싼 아이템: %d개",
  ["%s more than a vendor pays"] = "상인보다 %s 더 받음",
  ["The upgrade on your list leaves %s toward it."] = "목록의 업그레이드를 사면 탈것 자금으로 %s 남습니다.",
  ["The %d upgrades on your list leave %s toward it."] = "목록의 업그레이드 %d개를 사면 탈것 자금으로 %s 남습니다.",
  ["Riding cost"] = "탈것 비용",
  ["%s at the trainer. Type your own after a discount."] = "기본 비용 %s. 할인을 받았다면 직접 입력하세요.",
  ["Share in chat"] = "대화창에 공유",
  ["Upgrades"] = "업그레이드",
  -- The HERO tab as the character sheet: the doll, the slot panel and the bar.
  ["Choose stats"] = "능력치 선택",
  ["%d-day median price"] = "%d일 중간값",
  ["%d min ago"] = "%d분 전",
  ["%d h ago"] = "%d시간 전",
  ["%d of %d sold · %d left"] = "%d/%d 판매 · %d 남음",
  ["%d listed · none sold yet"] = "%d개 등록 · 아직 판매 없음",
  ["SOLD SO FAR"] = "지금까지 판매",
  ["nothing yet"] = "아직 없음",
  ["one sale"] = "판매 1건",
  ["%d sales"] = "판매 %d건",
  ["SOLD OUT %d"] = "매진 %d",
  ["all %d sold · money in your mailbox"] = "%d개 모두 판매 · 우편함에 골드 도착",
  ["all %d sold · money arrives in %d min"] = "%d개 모두 판매 · %d분 후 골드 도착",
  ["all %d sold for %s · paid %s · money in your mailbox"] = "%d개 모두 %s에 판매 · 구매가 %s · 우편함에 골드 도착",
  ["all %d sold for %s · paid %s · money arrives in %d min"] = "%d개 모두 %s에 판매 · 구매가 %s · %d분 후 골드 도착",
  ["SINCE YOU LAST LOOKED · 1 SALE"] = "마지막 확인 이후 · 판매 1건",
  ["SINCE YOU LAST LOOKED · %d SALES"] = "마지막 확인 이후 · 판매 %d건",
  ["%s waiting in your mailbox"] = "우편함에서 %s 대기 중",
  ["%s on its way to your mailbox"] = "우편함으로 %s 오는 중",
  ["Waiting in your mailbox"] = "우편함에서 대기 중",
  ["On its way to your mailbox"] = "우편함으로 오는 중",
  ["%s profit on %d of %d sales"] = "수익 %s (%d/%d건 원가 있음)",
  ["+%d more"] = "+%d개 더",
  ["STILL ON THE AH %s after the 5%% cut"] = "경매장에 남은 금액 %s (수수료 5%% 제외)",
  ["Sold-out lots leave once you open the mail"] = "매진된 물품은 우편을 열면 사라집니다",
  ["%s listed"] = "%s개 등록됨",
  ["%s too pricey"] = "%s 비쌈",
  ["%s · CHECKED %s AGO"] = "%s · %s 전 확인",
  ["%s · CHECKED LIVE %s AGO"] = "%s · %s 전 실시간 확인",
  ["AH %s"] = "경매장 %s",
  ["AH VALUE"] = "경매장 가치",
  ["BUY LESS"] = "적게 구매",
  ["CLICK"] = "클릭",
  ["CTRL"] = "CTRL",
  ["NEEDS %s ON THIS CHARACTER"] = "이 캐릭터에 %s 필요",
  ["NEEDS GOLD"] = "골드 부족",
  ["NOT CHECKED YET"] = "아직 확인 안 됨",
  ["Over your limit by"] = "한도 초과액",
  ["RARE FIND"] = "희귀 발견",
  ["RETURN"] = "수익률",
  ["RMB"] = "우클릭",
  ["SAFE"] = "안전",
  ["SAFE · LIVE %s AGO"] = "안전 · %s 전 실시간",
  ["SELLS PER DAY"] = "일일 판매량",
  ["The cheapest costs %s. It's a deal only under %s, %d%% of the AH value of %s."] =
    "최저가는 %s입니다. %s 미만이어야 이득이며, 이는 경매장 가치의 %d%%(%s 기준)입니다.",
  ["The cheapest costs %s. It's a deal only under %s."] = "최저가는 %s입니다. %s 미만일 때만 이득입니다.",
  ["The cheapest costs %s. It's a deal only under %s; a vendor pays %s."] =
    "최저가는 %s입니다. %s 미만일 때만 이득이며, 상인은 %s에 삽니다.",
  ["VENDOR PAYS"] = "상인 매입가",
  ["WATCHING"] = "주시 중",
  ["WON'T BUY"] = "구매 안 함",
  ["YOU PAY"] = "지불액",
  ["YOUR CALL"] = "직접 판단",
  ["You make"] = "수익",
  ["You make about"] = "예상 수익",
  ["cheapest %s"] = "최저가 %s",
  ["limit %s"] = "한도 %s",
  ["open details"] = "상세 열기",
  ["resale speed unknown"] = "재판매 속도 알 수 없음",
  ["stop watching"] = "주시 해제",
  ["try it on"] = "착용해 보기",
  ["unknown"] = "알 수 없음",
  ["vendor %s"] = "상인 %s",
  ["watch it"] = "주시하기",
  ["your limit %s"] = "내 한도 %s",
  ["your limit %s · nothing under it"] = "내 한도 %s · 그 아래 없음",
  ["ALL"] = "전부",
  ["ALL %s"] = "전부 %s",
  ["CHEAPEST LISTINGS"] = "최저가 등록",
  ["COMMODITY"] = "거래 물품",
  ["COMMODITY · %s LISTED"] = "거래 물품 · %s개 등록됨",
  ["HIDE ITEM"] = "숨기기",
  ["HIDE THIS ITEM"] = "이 아이템 숨기기",
  ["ITEM · %s LISTED"] = "아이템 · %s개 등록됨",
  ["SHOW THIS ITEM AGAIN"] = "다시 표시",
  ["STOP WATCHING"] = "주시 해제",
  ["WATCH FOR UNDER %s"] = "%s 미만 주시",
  ["WATCH THIS ITEM"] = "이 아이템 주시",
  -- WoW: Forever, DEALS' Blackwater board (UI/SniperBlackwater_Camelot.lua).
  ["Tick all"] = "모두 선택",
  ["Untick all"] = "모두 해제",
  ["Tick the flips to buy"] = "살 항목을 선택하세요",
  ["ADD %d TO BUY"] =
    "BUY에 %d종 추가",
  ["herbs, ore, potions"] = "약초, 광석, 물약",
  ["gear, pets, recipes"] = "장비, 애완동물, 제조법",
  ["buy there, sell here"] = "거기서 사서 여기서 팔기",
  ["BLACKWATER AUCTION HOUSE · BOOTY BAY, GADGETZAN, EVERLOOK"] =
    "검은바다 경매장 · 무법항, 가젯잔, 눈망루 마을",
  ["Blackwater flips"] =
    "검은바다 되팔기",
  ["Blackwater: what the neutral auction house in Booty Bay, Gadgetzan and Everlook sells for less than your faction's auction house. Buy there, post at home."] =
    "검은바다: 무법항, 가젯잔, 눈망루 마을의 중립 경매장이 내 진영 경매장보다 싸게 파는 물품입니다. 거기서 사서 진영 경매장에 올리세요.",
  ["BLACKWATER"] =
    "검은바다",
  ["SELLS FOR"] =
    "실거래가",
  ["now from %s"] =
    "현재 %s부터",
  ["none listed now"] =
    "현재 매물 없음",
  ["home buys about %s a day"] =
    "진영 경매장 하루 약 %s개 판매",
  ["%d ticked"] =
    "%d종 선택",
  ["after the 5%% cut, at the price each item really sells for at home"] =
    "수수료 5%% 제외 후, 진영 경매장에서 실제로 팔리는 가격 기준",
  ["Blackwater prices as of %s. /reload loads the newest."] =
    "검은바다 가격: %s 기준. /reload를 입력하면 최신 가격을 불러옵니다.",
  ["Your scan of Blackwater, %s ago."] =
    "내 검은바다 검색, %s 전.",
  ["The scan of Blackwater was cut short and is not saved. It takes about 20 seconds with GoldCap's window open."] =
    "검은바다 검색이 중단되어 저장되지 않았습니다. GoldCap 창을 열어 둔 채로 약 20초가 걸립니다.",
  ["Your scan of Blackwater, %s ago: %d new, %d bought out since %s."] =
    "내 검은바다 검색, %s 전: 신규 %d종, 품절 %d종 (%s 이후).",
  ["Home prices up to %s old"] =
    "진영 가격은 최대 %s 전",
  ["for %d, after the 5%% cut"] =
    "%d개 기준, 수수료 5%% 제외 후",
  ["Only %d: home buys about %s a day, and others sell there too."] =
    "%d개만 사세요. 진영 경매장에서는 하루 약 %s개가 팔리고, 다른 판매자도 있습니다.",
  ["Only %d: GoldCap stops at %d bag slots of one item."] =
    "%d개만 사세요. GoldCap은 한 물품에 가방 칸을 %d칸까지만 씁니다.",
  ["AT BLACKWATER"] =
    "검은바다에서",
  ["Pay at most"] =
    "구매가 상한",
  ["You spend"] =
    "지출",
  ["AT HOME"] =
    "진영 경매장에서",
  ["Cheapest now"] =
    "현재 최저가",
  ["This board needs what items sell for at home. goldcap.gg sends it with the GoldCap Companion."] =
    "이 목록에는 물품이 진영 경매장에서 실제로 팔리는 가격이 필요합니다. goldcap.gg가 GoldCap Companion으로 보냅니다.",
  ["No Blackwater prices yet. The Companion brings them from goldcap.gg: type /reload after its next sync."] =
    "아직 검은바다 가격이 없습니다. Companion이 goldcap.gg에서 가져옵니다. 다음 동기화 후 /reload를 입력하세요.",
  ["Nothing at Blackwater is worth carrying home right now."] =
    "지금 검은바다에는 진영 경매장으로 가져가 팔 만한 물품이 없습니다.",
  ["This is Blackwater, the neutral auction house. GoldCap reads it for the BLACKWATER board and keeps it apart from your faction's prices."] =
    "여기는 중립 경매장인 검은바다 경매장입니다. GoldCap은 검은바다 목록을 위해 이곳을 읽고, 내 진영의 가격과 따로 보관합니다.",
  ["These prices are %s old. The Companion brings new ones from goldcap.gg."] =
    "이 가격은 %s 전 가격입니다. Companion이 goldcap.gg에서 새 가격을 가져옵니다.",
  ["to buy it all: %s"] =
    "모두 구매: %s",
  ["They go to BUY as the list %s"] =
    "BUY에 %s 목록으로 들어갑니다",
  ["YOU MAKE"] =
    "수익",
  ["YOU SPEND"] =
    "지출",
  ["Sells from %d%% of listings"] =
    "등록의 %d%%가 판매됨",
  ["%d%% of listings sell"] =
    "등록 %d%% 판매",
  ["DEALS leaves out items under this quality when they are only cheap. Under what a vendor pays, your price, a group you follow or a pin still show."] =
    "DEALS는 이 등급보다 낮은 아이템이 단지 싸기만 할 때 제외합니다. 상점 판매가 미만, 내 가격, 팔로우한 그룹, 고정한 아이템은 계속 표시됩니다.",
  ["Poor"] = "하급",
  ["Common"] = "일반",
  ["Uncommon"] = "고급",
  ["Rare"] = "희귀",
  ["Epic"] = "영웅",
  ["You already hold %d"] = "이미 %d개 보유",
  -- DEALS' AUTO readout and tooltip (Core/AutoReadout.lua).
  ["%s deals"] = "거래 %s",
  ["%s items"] = "아이템 %s",
  ["Your prices: %s"] = "내 가격: %s",
  ["batch %s of %s"] = "묶음 %s/%s",
  ["next round in %s s"] = "%s초 후 다음 회차",
  ["Without a proven price too"] =
    "검증된 가격이 없는 것도",
  ["Estimated from other markets"] =
    "다른 시장에서 추정",
  ["No estimate"] =
    "추정 없음",
  ["About %s from %d sales: %d here, %d %s, %d on other servers"] =
    "약 %s, 판매 %d건: 여기 %d, %d %s, 다른 서버 %d",
  ["About %s from %d sales: %d here, %d %s"] =
    "약 %s, 판매 %d건: 여기 %d, %d %s",
  ["About %s from %d sales on other servers"] =
    "약 %s, 다른 서버 판매 %d건",
  ["About %s from %s's sales"] =
    "약 %s, %s 판매 기준",
  ["about +%s"] =
    "약 +%s",
  ["%d here at %s"] =
    "여기 %d건, %s",
  ["%d listed here, none sold this week"] =
    "여기 %d개 등록, 이번 주 판매 없음",
  ["Not seen on your auction house"] =
    "내 경매장에서 본 적 없음",
  ["At today's cheapest lot %s: %s"] =
    "오늘 최저가 매물 %s: %s",
  ["Sold %d times: %s"] =
    "%d회 판매: %s",
  ["Sells for %s in %s"] =
    "%s에 판매, %s 지역",
  ["If it does not sell: disenchant about %s, vendor %s"] =
    "팔리지 않으면: 마력 추출 약 %s, 상인 %s",
  ["If it does not sell: vendor %s"] =
    "팔리지 않으면: 상인 %s",
  ["Alliance"] =
    "얼라이언스",
  ["Horde"] =
    "호드",
  ["Your version (%d) sold %d times this week, about %s"] =
    "내 버전(%d)은 이번 주 %d회 판매, 약 %s",
  ["Your version sold %d times this week, about %s"] =
    "내 버전은 이번 주 %d회 판매, 약 %s",
  ["Your version (%d) did not sell this week"] =
    "내 버전(%d)은 이번 주 판매되지 않음",
  ["Your version did not sell this week"] =
    "내 버전은 이번 주 판매되지 않음",
  ["The game did not say which version you make"] =
    "게임이 제작할 버전을 알려 주지 않았습니다",
  ["No sales this week"] =
    "이번 주 판매 없음",
  ["Sale prices by version come with the Companion"] =
    "버전별 판매가는 Companion으로 받을 수 있습니다",
  ["Quality %d (%d) sells for %s"] =
    "품질 %d (%d): %s에 판매",
  ["Quality %d sells for %s"] =
    "품질 %d: %s에 판매",
  ["Sold %d times this week, item level %d"] =
    "이번 주 %d회 판매, 아이템 레벨 %d",
  ["Sold %d times this week"] =
    "이번 주 %d회 판매",
  ["Sold for"] =
    "판매가",
  ["%d sales this week, item level %d"] =
    "이번 주 %d회 판매, 아이템 레벨 %d",
  ["Sold %d times this week, about %s"] =
    "이번 주 %d회 판매, 약 %s",
  ["This version (%d) did not sell this week"] =
    "이 버전(%d)은 이번 주 판매되지 않음",
  ["Listed across the region, every version"] =
    "지역 전체 등록가, 모든 버전",
  ["Version %s"] =
    "버전 %s",
  ["Auction house deals, selling and your gold in one window."] =
    "경매장 특가와 판매, 내 골드를 한 창에서 다룹니다.",
  ["Its settings are in its own window, and the buttons below open it. /gc sniper opens and closes it too."] =
    "설정은 GoldCap 창 안에 있으며, 아래 버튼으로 그 창을 엽니다. /gc sniper로도 창을 열고 닫을 수 있습니다.",
  ["Open GoldCap"] =
    "GoldCap 열기",
  ["Not bound"] =
    "지정 안 됨",
  ["Change them in the game's Key Bindings, in the GoldCap section."] =
    "게임의 단축키 설정에 있는 GoldCap 항목에서 바꿀 수 있습니다.",
  ["under its usual price, SELL posts it at %s. Click Buy to purchase"] =
    "평소 가격보다 낮음, SELL에서 %s에 등록. Buy를 눌러 구매하세요",
  ["buy at %s or less, usual price %s"] = "%s 이하에 구매, 평소 가격 %s",
  ["Buy at or under %s: goldcap.gg's strategy Blue and purple gear buys this piece under its usual price of %s, one at a time, and SELL posts it for 24 hours. This buy makes about %s after the 5%% cut and the deposit."] =
    "%s 이하로 구매: goldcap.gg의 전략 “파란색과 보라색 장비”는 이 아이템을 평소 가격 %s보다 싸게 한 번에 하나씩 사고, SELL에서 24시간 동안 등록합니다. 이 구매로 5%% 수수료와 등록비를 빼고 약 %s의 이익이 납니다.",
  ["posted at %s on SELL for 24 hours, after the 5%% cut and the deposit"] =
    "SELL에서 %s에 24시간 등록, 5%% 수수료와 등록비 제외",
  ["held %d of %d days"] = "보유 %d/%d일",
  ["held %d days: sell it at market"] = "%d일 보유: 시세에 판매하세요",
  ["%s x%d"] = "%s x%d",
  ["NEW"] = "신규",
  ["Click: the newest rows first, by when each came onto the board. Click again: the usual order."] =
    "클릭: 목록에 들어온 시점 기준으로 가장 새로운 줄부터 표시합니다. 다시 클릭: 원래 순서.",
  ["NEW marks a row that came onto the board after its first rows of this visit to the auction house, until it has been on your screen for a minute."] =
    "신규는 이번 경매장 방문에서 목록의 첫 줄들 이후에 들어온 줄에 붙으며, 화면에 1분 동안 표시되면 사라집니다.",
  ["Nothing on the auction house fits %d%% of your gold yet."] = "아직 경매장에 보유 골드의 %d%%로 살 수 있는 것이 없습니다.",
  -- HERO weighed by Forever Leveling BiS.
  ["Forever Leveling BiS sets the weights for your spec, %s, and your level. Change the spec or its weights there: /bis"] =
    "Forever Leveling BiS가 내 전문화(%s)와 레벨에 맞는 능력치 가중치를 정합니다. 전문화와 가중치는 그곳에서 바꾸세요: /bis",
  ["%s Forever Leveling BiS score"] = "Forever Leveling BiS 점수 %s",
  ["Forever Leveling BiS gave no score for your gear this time, so these are GoldCap's weights until it does."] =
    "이번에는 Forever Leveling BiS가 장비 점수를 주지 않아, 점수를 줄 때까지 GoldCap 가중치를 사용합니다.",
  -- 0.42.0: DEALS' Buy anyway, past your limit or your wallet share.
  ["Buy anyway"] = "그래도 구매",
  ["%d past your limit, the dearest at %s."] = "내 한도를 넘는 %d개, 가장 비싼 것은 %s.",
  ["Past your limit. Click %s to buy."] = "내 한도를 넘었습니다. 구매하려면 %s를 누르세요.",
  ["Set the amount to every unit up to %s: %s."] = "%s 이하 전부로 수량 설정: %s개.",
  ["After this buy the next listing is %s. Posted a copper under it, the %d make %s."] =
    "이 구매 후 다음 매물은 %s입니다. 1동 싸게 올리면 %d개로 %s.",
  -- 0.42.0: the buy window and SELLS on WoW: Forever.
  ["SELLS"] = "판매",
  ["under 1 a day"] = "하루 1개 미만",
  ["~%s a day"] = "하루 ~%s개",
  ["%d%% of lots sell"] = "매물의 %d%% 판매",
  ["%s up"] = "%s개 등록",
  ["THE PRICE"] = "가격",
  ["HOW IT SELLS"] = "판매 현황",
  ["LAST 7 DAYS"] = "최근 7일",
  ["your price: above every day"] = "내 가격: 모든 날보다 높음",
  ["your price: below every day"] = "내 가격: 모든 날보다 낮음",
  ["your price: at or below every day"] = "내 가격: 어느 날보다도 높지 않음",
  ["your price: above %d of %d days"] = "내 가격: %d/%d일보다 높음",
  ["Green: that day it sold for your price or more."] = "초록색: 그날 내 가격 이상으로 팔렸습니다.",
  ["off the scale"] = "범위 밖",
  ["Far above every other day: most likely lots that ran out their time, not sales. Left off the line."] = "다른 날보다 훨씬 높음: 판매가 아니라 기간이 끝난 매물일 가능성이 큽니다. 선에서 제외합니다.",
  ["steady"] = "변동 거의 없음",
  ["up %d%%"] = "%d%% 상승",
  ["down %d%%"] = "%d%% 하락",
  ["sold for %s"] = "%s에 판매",
  ["no sales"] = "판매 없음",
  ["Green: that day's price covers this lot and the auction house's 5%."] = "초록색: 그날 가격이 이 매물 가격과 경매장 수수료 5%를 넘습니다.",
  ["This version sells for"] = "이 버전 판매가",
  ["Sells for"] = "판매가",
  ["each"] = "개당",
  ["half of its %s sales this week went higher"] = "이번 주 판매 %s건 중 절반이 더 비쌌음",
  ["its one sale this week"] = "이번 주 유일한 판매",
  ["%s (any)"] = "%s (전체)",
  ["every version, middle of the week"] = "모든 버전, 이번 주 중간값",
  ["A vendor pays"] = "상인 매입가",
  ["if it does not sell"] = "팔리지 않을 경우",
  ["Sold this week"] = "이번 주 판매",
  ["Sold in %d days"] = "%d일간 판매",
  ["Listings that sell"] = "판매되는 매물",
  ["Listed now"] = "현재 등록",
  ["this is the only one"] = "이것 하나뿐",
  ["this one is the cheapest"] = "이것이 최저가",
  ["%s listed across all versions"] = "모든 버전 %s개",
  ["requires %d"] = "요구 레벨 %d",
  ["Gold an hour counts the coin and the items at a vendor."] =
    "시간당 골드는 동전과 아이템을 상인 가격으로 계산합니다.",
  ["Gold an hour counts the coin and the items on the AH after its cut."] =
    "시간당 골드는 동전과 아이템을 수수료 뺀 경매장 가격으로 계산합니다.",
  ["Gold an hour counts the coin and each item at the better of a vendor and the AH."] =
    "시간당 골드는 동전과 각 아이템을 상인과 경매장 중 더 나은 가격으로 계산합니다.",
  ["Farming now: %s, %s an hour."] =
    "파밍 중: %s, 시간당 %s.",
  ["Farming now: %s. Gold an hour shows after 5 minutes of farming."] =
    "파밍 중: %s. 시간당 골드는 5분 파밍 후에 표시됩니다.",
  ["Last farm: %s, %s an hour."] =
    "지난 파밍: %s, 시간당 %s.",
  ["Last farm: %s, too short for gold an hour."] =
    "지난 파밍: %s, 시간당 골드를 내기에는 너무 짧습니다.",
  ["Coin %s. Items: %s at a vendor, %s on the AH after its cut."] =
    "동전 %s. 아이템: 상인 %s, 수수료 뺀 경매장 %s.",
  ["%d items have no AH price yet: scan the auction house."] =
    "경매장 가격이 아직 없는 아이템 %d개: 경매장을 스캔하세요.",
  ["%s x%d (%s)"] =
    "%s x%d (%s)",
  ["Best loot: %s."] =
    "최고 전리품: %s.",
  ["Where: %s."] =
    "장소: %s.",
  ["Type /gc farm reset to start a new session."] =
    "/gc farm reset을 입력하면 새 세션을 시작합니다.",
  ["The next loot starts a new farm session."] =
    "다음 전리품부터 새 파밍 세션이 시작됩니다.",
  ["No farm session yet: your next loot starts one."] =
    "아직 파밍 세션이 없습니다: 다음 전리품부터 시작됩니다.",
  ["LOOT"] =
    "전리품",
  ["On the AH after its cut"] =
    "수수료 뺀 경매장",
  ["FARMING NOW"] =
    "파밍 중",
  ["LAST FARM"] =
    "지난 파밍",
  ["%s an hour"] =
    "시간당 %s",
  ["%s in %s"] =
    "%s, %s 동안",
  ["%s so far: gold an hour after 5 minutes"] =
    "지금까지 %s: 시간당 골드는 5분 후",
  ["Time farmed"] =
    "파밍 시간",
  ["Coin"] =
    "동전",
  ["Items at a vendor"] =
    "상인 가격 아이템",
  ["Items on the AH after its cut"] =
    "수수료 뺀 경매장 가격 아이템",
  ["Gold an hour"] =
    "시간당 골드",
  ["The least one unit must fetch, at a vendor or on the AH after its cut, for a card. Type it like 50s or 1g."] =
    "카드를 띄우려면 한 개가 상인이나 수수료 뺀 경매장에서 받아야 할 최소 금액입니다. 50s나 1g처럼 입력하세요.",
  ["AH"] =
    "경매장",
  ["Each item at the better of a vendor and the AH after its cut, at a vendor, or on the AH after its cut. Coin always counts."] =
    "각 아이템을 상인과 수수료 뺀 경매장 중 더 나은 가격, 상인 가격, 또는 수수료 뺀 경매장 가격으로 계산합니다. 동전은 항상 포함됩니다.",
  ["your farming: the FARM tab, mini for the window over the game, reset to start anew"] =
    "내 파밍: FARM 탭, mini로 게임 위 창, reset으로 새로 시작",
  ["Farm window"] =
    "파밍 창",
  ["A small window over the game with gold an hour while you farm. Drag it anywhere; + on it shows more. /gc farm mini turns it on or off too."] =
    "파밍하는 동안 게임 위에 시간당 골드를 보여 주는 작은 창입니다. 원하는 곳으로 끌어 옮기고, 창의 +를 누르면 더 보입니다. /gc farm mini로도 켜고 끌 수 있습니다.",
  ["Farm window hidden. /gc farm mini or the minimap button brings it back."] =
    "파밍 창을 숨겼습니다. /gc farm mini 또는 미니맵 버튼으로 다시 열 수 있습니다.",
  ["%s earned"] =
    "%s 벌었음",
  ["Paused"] =
    "일시 정지",
  ["Bags"] =
    "가방",
  ["%d free"] =
    "%d칸 비어 있음",
  ["Bags full"] =
    "가방 가득 참",
  ["Open FARM"] =
    "FARM 열기",
  ["Show more"] =
    "더 보기",
  ["Show less"] =
    "간단히 보기",
  ["Hide"] =
    "숨기기",
  ["About your usual %s"] =
    "평소와 비슷 (%s)",
  ["%d%% over your usual %s"] =
    "평소보다 %d%% 많음 (%s)",
  ["%d%% under your usual %s"] =
    "평소보다 %d%% 적음 (%s)",
  -- Moving from TSM (UI/TsmMoveDialog.lua, UI/ImportDialog.lua).
  ["Move from TSM"] =
    "TSM에서 옮기기",
  ["TSM profile: %s"] =
    "TSM 프로필: %s",
  ["Change profile"] =
    "다른 프로필",
  ["Groups"] =
    "그룹",
  ["Items"] =
    "아이템",
  ["Operations"] =
    "작업",
  ["Each group becomes a BUY list. Each item comes with its Shopping restock quantity, and with its Shopping or Sniper maximum price as the most GoldCap pays for one."] =
    "각 그룹이 BUY 목록이 됩니다. 각 아이템은 쇼핑의 재입고 수량과, 쇼핑 또는 스나이퍼의 최대 가격을 GoldCap이 하나에 지불하는 최고가로 가져옵니다.",
  ["Lists from your last move: %d. They are updated, not made again."] =
    "지난번에 옮긴 목록: %d. 새로 만들지 않고 갱신합니다.",
  ["Can't be moved: %d"] =
    "옮길 수 없음: %d",
  ["Battle pets: %d"] =
    "전투 애완동물: %d",
  ["Items GoldCap cannot read: %d"] =
    "GoldCap이 읽을 수 없는 아이템: %d",
  ["Crafting operations: %d"] =
    "제작 작업: %d",
  ["Mailing operations: %d"] =
    "우편 작업: %d",
  ["Vendoring operations: %d"] =
    "상인 판매 작업: %d",
  ["Warehousing operations: %d"] =
    "창고 작업: %d",
  ["Other TSM operations: %d"] =
    "기타 TSM 작업: %d",
  ["Auctioning operations after the first in a group: %d"] =
    "그룹에서 첫 번째 다음의 경매 작업: %d",
  ["Auctioning minimum prices that are formulas: %d"] =
    "공식으로 된 경매 최소 가격: %d",
  ["GoldCap also keeps a copy of your groups and their Auctioning settings for goldcap.gg. It is saved at your next /reload."] =
    "GoldCap은 그룹과 그 경매 설정의 사본도 goldcap.gg를 위해 보관합니다. 다음 /reload 때 저장됩니다.",
  ["Make BUY lists"] =
    "BUY 목록 만들기",
  ["Asking TSM for prices: %d of %d"] =
    "TSM에 가격 문의 중: %d / %d",
  ["BUY lists made: %d"] =
    "만든 BUY 목록: %d",
  ["BUY lists updated: %d"] =
    "갱신한 BUY 목록: %d",
  ["Items TSM has no price for: %d. BUY uses its own price limit for them."] =
    "TSM 가격이 없는 아이템: %d. 이 아이템에는 BUY 자체의 가격 상한이 적용됩니다.",
  ["TSM is not loaded."] =
    "TSM이 로드되지 않았습니다.",
  ["TSM has not finished loading. Try again in a moment."] =
    "TSM이 아직 로드 중입니다. 잠시 후 다시 시도하세요.",
  ["This TSM profile has no groups with items."] =
    "이 TSM 프로필에는 아이템이 든 그룹이 없습니다.",
  -- 0.49.0: HERO's stats for every role, in the stat weights panel.
  ["Healing done by your spells"] = "주문 치유량",
  ["Ranged attack power from Equip lines"] = "착용 효과의 원거리 전투력",
  ["Attack power in cat and bear forms"] = "표범 및 곰 변신 상태의 전투력",
  ["Chance to crit with melee and ranged attacks"] = "근접 및 원거리 공격의 치명타 확률",
  ["Chance to hit with melee and ranged attacks"] = "근접 및 원거리 공격의 적중률",
  ["Chance to crit with spells"] = "주문 극대화 확률",
  ["Chance to hit with spells"] = "주문 적중률",
  ["Mana every 5 seconds, even while casting"] = "5초마다 마나 회복, 주문 시전 중에도",
  ["Fewer hits and crits taken, more dodges, parries and blocks"] = "받는 공격과 치명타 감소, 회피, 무기 막기, 방패 막기 증가",
  ["Chance to dodge an attack"] = "공격을 회피할 확률",
  ["Chance to parry an attack"] = "공격을 무기 막기할 확률",
  ["Chance to block with a shield"] = "방패로 막을 확률",
  ["Damage a shield block stops"] = "방패 막기가 막는 피해량",
  ["Damage of spells of this school only"] = "이 계열 주문의 피해량만",
  -- 0.49.0: HERO weighs for the character's spec and role.
  ["melee"] = "근접 공격",
  ["ranged"] = "원거리 공격",
  ["caster"] = "주문 공격",
  ["healer"] = "치유 전담",
  ["tank"] = "방어 전담",
  ["These come from your character and its spec, %s, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "이 값은 캐릭터와 전문화 %s에서 %s 역할로 나옵니다. 레벨이 오르거나 장비를 바꾸거나 특성 점수를 쓰면 바뀝니다. 숫자를 바꾸면 초기화할 때까지 직접 정한 값이 유지됩니다.",
  ["These come from your character, as %s. They change as it levels, gears up or spends talent points. Change a number and yours stay until Reset."] =
    "이 값은 캐릭터에서 %s 역할로 나옵니다. 레벨이 오르거나 장비를 바꾸거나 특성 점수를 쓰면 바뀝니다. 숫자를 바꾸면 초기화할 때까지 직접 정한 값이 유지됩니다.",
  -- 0.49.0: /gc weights names the spec and role, and keeps named sets.
  ["Weighing gear for %s, as %s, your choice."] = "%s 전문화, %s 역할로 장비를 평가합니다. 직접 고른 설정입니다.",
  ["Weighing gear for %s, as %s: no talent points spent yet."] =
    "%s 전문화, %s 역할로 장비를 평가합니다. 아직 특성 점수를 쓰지 않았습니다.",
  ["Weighing gear for %s, as %s, from your talents."] = "특성에 따라 %s 전문화, %s 역할로 장비를 평가합니다.",
  ["Unknown spec %s. Use one of: %s"] = "알 수 없는 전문화: %s. 다음 중 하나를 쓰세요: %s",
  ["Unknown role %s. Use one of: %s"] = "알 수 없는 역할: %s. 다음 중 하나를 쓰세요: %s",
  ["No saved weights yet. Save these with /gc weights save <name>"] =
    "저장한 가중치가 없습니다. /gc weights save <이름> 으로 저장하세요",
  ["Saved weights: %s"] = "저장한 가중치: %s",
  ["Saved these weights as %s."] = "이 가중치를 %s(으)로 저장했습니다.",
  ["No saved weights named %s."] = "%s(이)라는 이름으로 저장한 가중치가 없습니다.",
  ["Using your weights %s."] = "저장한 가중치 %s을(를) 사용합니다.",
  ["%d of %d slots"] = "%d/%d 슬롯",
  ["%d upgrades for %s"] = "업그레이드 %d개, %s",
  ["%s left of the budget"] = "예산 중 %s 남음",
  ["%s over the budget"] = "예산보다 %s 초과",
  ["%s points"] = "%s점",
  ["Add %d to BUY list"] = "BUY 목록에 %d개 추가",
  ["Add to BUY list puts the strongest mix your budget pays for on the list. The percent at the top sets how much of your gold it may spend."] = "BUY 목록에 추가는 예산으로 살 수 있는 가장 강한 조합을 목록에 넣습니다. 위쪽의 퍼센트로 골드 중 얼마를 쓸지 정합니다.",
  ["Already yours: equip it, it costs nothing."] = "이미 가진 장비: 착용하세요, 비용이 들지 않습니다.",
  ["Best set for your gold"] = "내 골드로 살 수 있는 최고 세트",
  ["Your set"] = "내 세트",
  ["Better ones need level %d: %d levels to go."] = "더 나은 장비는 %d레벨 필요: %d레벨 남음.",
  ["Better ones need level %d: one level to go."] = "더 나은 장비는 %d레벨 필요: 1레벨 남음.",
  ["Costs more than your budget."] = "예산보다 비쌉니다.",
  ["DPS"] = "DPS",
  ["Each slot fills in as its group is weighed, a few milliseconds a frame. Keep playing: nothing freezes, and closing HERO stops it."] = "각 슬롯은 그룹이 평가되는 대로 채워지며, 프레임당 몇 밀리초만 씁니다. 계속 플레이하세요: 아무것도 멈추지 않고, HERO를 닫으면 중단됩니다.",
  ["Every upgrade here costs more than your budget: the cheapest is %s."] = "이 슬롯의 모든 업그레이드가 예산보다 비쌉니다: 가장 싼 것은 %s입니다.",
  ["Fits your budget, but the set spends it on stronger buys."] = "예산 안이지만, 세트가 더 강한 구매에 예산을 씁니다.",
  ["GoldCap does not weigh trinket, shirt and tabard effects."] = "GoldCap은 장신구, 속옷, 휘장의 효과를 평가하지 않습니다.",
  ["In the best set for your gold."] = "내 골드로 살 수 있는 최고 세트에 포함.",
  ["In your bags:"] = "가방 안:",
  ["On your BUY list"] = "BUY 목록에 있음",
  ["On your BUY list, not a pick now"] = "BUY 목록에 있지만 지금은 추천 아님",
  ["One upgrade for %s"] = "업그레이드 1개, %s",
  ["Over budget"] = "예산 초과",
  ["Points"] = "점수",
  ["Score"] = "평가",
  ["Slot"] = "슬롯",
  ["Still weighing this slot."] = "이 슬롯은 아직 평가 중입니다.",
  ["The strip shows what you wear in every slot. A figure under a slot: the auction house has something better for it. Hover a slot to see why it has none."] = "스트립은 각 슬롯에 착용한 장비를 보여줍니다. 슬롯 아래 숫자: 경매장에 더 나은 것이 있습니다. 슬롯에 마우스를 올리면 없는 이유를 볼 수 있습니다.",
  ["Tick a row to put it on your Upgrades list, untick it to take it off. The star is GoldCap's pick."] = "행을 체크하면 업그레이드 목록에 넣고, 체크를 풀면 뺍니다. 별은 GoldCap 추천입니다.",
  ["Weighing the auction house"] = "경매장 평가 중",
  ["You wear a two-hander, so the off hand stays empty."] = "양손 무기를 착용 중이라 보조장비 슬롯은 비어 있습니다.",
  ["You wear → best buy"] = "착용 → 최고의 구매",
  ["Your DPS %s → %s (+%d%%)"] = "내 DPS %s → %s (+%d%%)",
  ["Your main hand's pick is a two-hander."] = "주장비 추천이 양손 무기입니다.",
  ["lvl %d"] = "%d레벨",
  ["up to %s of %s"] = "%s까지 (보유 %s)",
  ["Equip"] = "착용",
  ["You cannot change gear in combat."] = "전투 중에는 장비를 바꿀 수 없습니다.",
  ["%d points"] = "%d점",
  ["1 point"] = "1점",
  ["HERO looks for"] = "HERO가 찾는 것",
  -- HERO: the label over what you wear, beside a hovered piece.
  ["You wear"] = "착용",
  -- HERO's card for a hovered piece.
  ["Replaces %s"] = "%s 대체",
  ["Empty slot"] = "빈 슬롯",
  ["Best set"] = "최고 세트",
  ["Click the row for other choices"] = "행을 클릭하면 다른 선택지",
  ["Shift: full tooltips"] = "Shift: 전체 툴팁",
  ["%d more"] = "%d개 더",
  -- HERO: what the set changes in all, on its plate, and the card under the cursor there.
  ["All your gear"] = "착용 장비 전체",
  ["Each stat now and with the set on"] = "능력치별 현재 수치와 세트 착용 시 수치",
  ["What the gear itself gives, without talents and buffs."] = "특성과 강화 효과를 제외한 장비 자체의 수치입니다.",
  ["%d more stats"] = "능력치 %d개 더",
  ["1 more stat"] = "능력치 1개 더",
  -- HERO: a slot's other choices under its row.
  ["Done"] = "완료",
  ["Your pick"] = "내 선택",
  ["Level %d"] = "%d레벨",
  ["One piece per slot goes on your BUY list. Click the filled one to take %s off."] = "부위마다 한 개만 BUY 목록에 들어갑니다. 채워진 항목을 클릭하면 %s 부위를 뺍니다.",
  ["All of them on your BUY list"] = "모두 BUY 목록에 있음",
  ["One of them on your BUY list for %s"] = "그중 1개는 BUY 목록에 있음, %s",
  ["%d of them on your BUY list for %s"] = "그중 %d개는 BUY 목록에 있음, %s",
  ["Your choice for this slot."] = "이 슬롯에 고른 장비입니다.",
  ["For later: the set buys only what you can wear at your level."] = "나중을 위한 장비: 세트는 지금 레벨에서 착용할 수 있는 것만 삽니다.",
  ["Another choice for this slot."] = "이 슬롯의 다른 선택지입니다.",
  -- The FARM tab (WoW: Forever).
  ["Just now"] =
    "방금",
  ["%s ago"] =
    "%s 전",
  ["shows after %d min"] =
    "%d분 후 표시",
  ["in %d min"] =
    "%d분 남음",
  ["under %d min"] =
    "%d분 미만",
  ["A loot card pops up for an item worth %s or more, or of rare quality or better."] =
    "%s 이상 가치가 있거나 희귀 등급 이상인 아이템을 얻으면 전리품 카드가 나타납니다.",
  ["Loot cards are off."] =
    "전리품 카드가 꺼져 있습니다.",
  ["farming for %s"] =
    "%s째 파밍 중",
  ["NOW"] =
    "지금",
  ["New session"] =
    "새 세션",
  ["looted"] =
    "획득함",
  ["if you sell it all there"] =
    "모두 상점에 팔면",
  ["Items on the AH"] =
    "경매장 가격 아이템",
  ["after the AH's %d%% cut"] =
    "경매장 수수료 %d%% 제외",
  ["Best loot"] =
    "최고의 전리품",
  ["Where"] =
    "장소",
  ["No items with a price yet."] =
    "아직 가격이 있는 아이템이 없습니다.",
  ["Sells better on the AH"] =
    "경매장에서 더 비싸게 팔립니다",
  ["Sells better at a vendor"] =
    "상점에서 더 비싸게 팔립니다",
  ["Gold an hour, best loot and where you farm show here while you farm."] =
    "파밍하는 동안 시간당 골드, 최고의 전리품, 파밍 장소가 여기에 표시됩니다.",
  ["When"] =
    "언제",
  ["Time"] =
    "시간",
  ["Earned"] =
    "번 금액",
  ["Last sessions"] =
    "최근 세션",
  ["A session ends after ten minutes without loot, when you log out, or with New session. The last ten are kept."] =
    "전리품 없이 10분이 지나거나, 로그아웃하거나, 새 세션을 누르면 세션이 끝납니다. 최근 10개가 저장됩니다.",
  ["No finished sessions yet."] =
    "아직 끝난 세션이 없습니다.",
  ["Nothing farmed yet"] =
    "아직 파밍 기록이 없습니다",
  ["Loot anything and a session starts on its own. Here you will see gold an hour, your best loot, where you farmed, and your last ten sessions."] =
    "무엇이든 전리품을 얻으면 세션이 저절로 시작됩니다. 여기에서 시간당 골드, 최고의 전리품, 파밍한 장소, 최근 10개 세션을 볼 수 있습니다.",
  ["Already gone: someone bought it first, or the auction house no longer has it"] =
    "이미 사라짐. 누군가 먼저 샀거나 경매장에 더 이상 없습니다",
  ["Weapons"] =
    "무기",
  ["Cloth"] =
    "천",
  ["Leather"] =
    "가죽",
  ["Mail"] =
    "사슬",
  ["Plate and other armor"] =
    "판금 및 기타 방어구",
  ["Recipes"] =
    "제조법",
  ["Pets"] =
    "애완동물",
  ["Other items"] =
    "기타 아이템",
  ["All items"] =
    "모든 아이템",
  ["%d kinds"] =
    "%d종류",
  ["Show on ITEMS"] =
    "ITEMS에 표시",
  ["Show everything"] =
    "모두 표시",
  ["Min profit per item"] =
    "아이템당 최소 수익",
  ["The least profit a piece has to make is picked here too. Now: %s."] =
    "아이템당 최소 수익도 여기서 고를 수 있습니다. 현재: %s.",
  ["Show deals from %s"] =
    "%s부터 거래 표시",
  ["Sets this board's minimum profit to %s. You can change it in Settings at any time."] =
    "이 보드의 최소 수익을 %s(으)로 설정합니다. 설정에서 언제든지 바꿀 수 있습니다.",
  ["Pick what the ITEMS board shows. Between scans the sniper reads only the weapons and armor you tick, so their deals turn up sooner. Recipes, pets and other items still come from the full scan every 15 minutes: unticking them only hides them. Pinned items always show."] =
    "ITEMS 보드에 표시할 것을 고르세요. 스캔 사이에 스나이퍼는 선택한 무기와 방어구만 읽으므로 그 거래가 더 빨리 나타납니다. 제조법, 애완동물, 기타 아이템은 계속 15분마다 전체 스캔에서 옵니다. 선택을 해제하면 숨기기만 합니다. 고정한 아이템은 항상 표시됩니다.",
  ["Show and buy a deal only this far under the market. Under what a vendor pays, your price, a group you follow and a pin still show. 0 means any discount."] =
    "시세보다 이만큼 이상 싼 거래만 보여 주고 삽니다. 상인 판매가보다 싼 것, 내 가격, 따르는 그룹, 고정한 항목은 계속 보입니다. 0이면 할인율과 상관없이 보입니다.",
  ["Never spend more than this much gold on one purchase. The DEALS key never buys past it. 0 means no limit."] =
    "한 번의 구매에 이 금액보다 많은 골드를 쓰지 않습니다. DEALS 키는 이 한도를 넘겨 사지 않습니다. 0이면 제한이 없습니다.",
  ["%d sold"] = "판매 %d",
  ["%d unsold"] = "미판매 %d",
  ["%d up now"] = "현재 등록 %d",
  ["Listed once: %s."] = "1번 등록: %s.",
  ["Listed %d times: %s."] = "%d번 등록: %s.",
  ["Big risk: one purchase may take up to %d%% of your gold. If it does not sell, that gold is stuck."] =
    "큰 위험: 한 번의 구매에 보유 골드의 최대 %d%%까지 쓸 수 있습니다. 팔리지 않으면 그 골드가 묶입니다.",
  -- HERO: the stats the player picks (Core/ForeverUpgrades.lua's Picks), and what they gain.
  ["Your stats: %s"] = "내 능력치: %s",
  ["Your DPS %s → %s (-%d%%)"] = "내 DPS %s → %s (-%d%%)",
  ["What my spec wants"] = "내 전문화에 맞는 능력치",
  ["Stats I pick"] = "내가 고른 능력치",
  ["HERO spends your gold on the most of the stats you pick. Nothing else counts."] =
    "HERO가 고른 능력치를 가장 많이 얻도록 골드를 씁니다. 다른 능력치는 계산하지 않습니다.",
  ["More stats"] = "능력치 더 보기",
  ["Fewer stats"] = "능력치 간단히 보기",
  ["Pick at least one. Until then HERO looks for what your spec wants."] =
    "하나 이상 고르세요. 그전까지 HERO는 전문화에 맞는 능력치를 찾습니다.",
  ["Your weapon gives way only to one that hits about as hard."] = "무기는 비슷한 위력의 무기로만 바뀝니다.",
  ["What matters more"] = "더 중요한 능력치",
  ["At ×1 your picks count alike. At ×2 HERO counts a stat twice as much."] =
    "×1이면 고른 능력치를 똑같이 봅니다. ×2면 HERO가 그 능력치를 두 배로 칩니다.",
  ["The list changes as you click"] = "클릭하는 대로 목록이 바뀝니다",
  ["Not an upgrade: none of the stats you picked"] = "업그레이드가 아님: 고른 능력치가 없습니다",
  ["Your DPS"] = "내 DPS",
  ["HERO now looks for: %s"] = "이제 HERO가 찾는 능력치: %s",
  ["Name the stats you want, for example /gc weights only STA SPI"] = "원하는 능력치를 입력하세요. 예: /gc weights only STA SPI",
  -- SELL lowers the price of gear that keeps coming back (Core/ForeverLowered.lua): the mark, its
  -- reason, and the switch.
  ["Price lowered"] = "가격을 낮췄습니다",
  ["It came back %d times in a row. Players paid about %s for it this week, so POST lists it for %s instead of %s."] =
    "%d번 연속으로 돌아왔습니다. 이번 주에 플레이어들이 낸 가격은 약 %s이므로, 등록은 %s에 올립니다. 원래 가격: %s.",
  ["Type your own price to change it."] = "직접 가격을 입력하면 바뀝니다.",
  ["Lower the price of gear that keeps coming back"] = "자꾸 돌아오는 장비의 가격 낮추기",
  ["When gear with a suffix, as in \"of the Bear\", keeps coming back unsold and is priced far over what players paid for it this week, POST lists it for less, never under what it cost you. Needs the GoldCap Companion."] =
    "“곰의”처럼 접미사가 붙은 장비가 자꾸 팔리지 않고 돌아오고, 가격이 이번 주에 플레이어들이 낸 가격보다 훨씬 높으면 등록이 더 싸게 올립니다. 구입한 가격 아래로는 내려가지 않습니다. GoldCap Companion이 필요합니다.",
  -- SELL's list, an item in one line or two, and what stands over it (UI/Sell/Look.lua, Toolbar.lua).
  ["PAID"] = "구입가",
  ["TIME LEFT"] = "남은 시간",
  ["CHEAPEST"] = "최저가",
  ["HELD BACK %d"] = "보류 %d",
  ["POST passes these by. Click one to post it yourself."] = "등록 버튼은 이것들을 건너뜁니다. 직접 등록하려면 클릭하세요.",
  ["How often it sells"] = "얼마나 자주 팔리는지",
  ["Of the listings of this item that ended lately, how many sold, from goldcap.gg. A dash means too few have ended to say."] =
    "최근 끝난 이 아이템의 등록 중 판매된 비율입니다. goldcap.gg 자료입니다. 줄표는 끝난 등록이 너무 적어 알 수 없다는 뜻입니다.",
  ["Time left"] = "남은 시간",
  ["How long until the first of your lots of this item runs out. An unsold lot comes back by mail, and its deposit is lost."] =
    "이 아이템의 내 경매 중 가장 먼저 끝나는 것까지 남은 시간입니다. 팔리지 않은 경매는 우편으로 돌아오고 보증금은 사라집니다.",
  ["YOU GET less what you paid for this stock. Shown only while GoldCap knows what you paid for all of it."] =
    "받을 금액에서 이 아이템들을 사는 데 쓴 금액을 뺀 값입니다. GoldCap이 전부의 구입가를 알 때만 표시됩니다.",
  ["%d min"] = "%d분",
  ["YOU GET"] = "받을 금액",
  -- Settings, laid out anew (0.69.0): sections, names, the sentence under each, and the words that name them elsewhere.
  ["0 shows every deal, however small the discount."] = "0이면 할인이 아무리 작아도 모든 거래를 보여 줍니다.",
  ["A whole stack earns at least"] = "묶음 전체 최소 수익",
  ["As soon as BUY shows a lightning mark. When off, it opens a window to confirm first."] =
    "구매 버튼에 번개 표시가 뜨면 바로 삽니다. 끄면 먼저 확인 창이 열립니다.",
  ["At 0 any undercut counts. Lots far below their value are always queued."] =
    "0이면 조금만 낮아도 해당됩니다. 가치보다 훨씬 싼 매물은 항상 취소 대기열에 들어갑니다.",
  ["At a vendor: the items a vendor pays as much for as the auction house would."] =
    "상인 창에서: 상인이 경매장만큼 값을 쳐주는 아이템을 보여 줍니다.",
  ["Auction"] = "경매장",
  ["BUY buys in one click"] = "원클릭 구매",
  ["Beside the game's own windows"] = "게임 기본 창 옆",
  ["Best"] = "높은 쪽",
  ["Best takes the vendor or the auction house, whichever pays more."] = "높은 쪽은 상점과 경매장 중 더 많이 주는 값으로 계산합니다.",
  ["By the stats that matter for you on the HERO tab."] = "HERO 탭에서 정한 내 능력치 기준으로 판단합니다.",
  ["Cancel when undercut by more than"] = "가격 차가 이보다 크면 취소",
  ["Cheaper listings than your price, in hours of normal sales. Past it the deal is refused."] =
    "내 가격보다 싼 매물을 평소 판매량 기준 시간으로 잽니다. 이를 넘으면 거래를 거부합니다.",
  ["Count what you loot at"] = "전리품 계산 기준",
  ["Deals"] = "거래",
  ["Drag it anywhere on the screen."] = "화면 어디로든 끌어 옮길 수 있습니다.",
  ["Each item takes"] = "아이템당 줄 수",
  ["Each material with its price and its chance."] = "재료마다 가격과 확률을 보여 줍니다.",
  ["Each turn of the wheel over the buy window presses its main button: Check, Buy or Confirm."] =
    "구매 창 위에서 휠을 돌릴 때마다 주 버튼을 누릅니다: 확인, 구매 또는 확인.",
  ["For goods sold in stacks. GoldCap buys fewer when they sell slowly."] =
    "묶음으로 파는 물품에 적용됩니다. 느리게 팔리면 GoldCap이 더 적게 삽니다.",
  ["For items that have no time of their own."] = "따로 정한 기간이 없는 아이템에 적용됩니다.",
  ["For one item. Rare and better items always show."] = "아이템 1개 기준입니다. 희귀 이상은 항상 표시됩니다.",
  ["From 90 to 130."] = "90에서 130까지.",
  ["From this price"] = "최소 가격",
  ["Gold"] = "골드",
  ["GoldCap picks a price that sells. Match takes the cheapest one, Undercut goes just under it."] =
    "GoldCap은 팔리는 가격을 고릅니다. 맞추기는 최저가에 맞추고, 한 단계 밑은 그보다 살짝 낮게 정합니다.",
  ["Helps Where to farm on goldcap.gg. Your character's name is never sent."] =
    "goldcap.gg의 파밍 장소에 도움이 됩니다. 캐릭터 이름은 절대 보내지 않습니다.",
  ["Herbs, ore, cloth, potions and other goods."] = "약초, 광석, 옷감, 물약 같은 물품입니다.",
  ["Highest price to pay"] = "최대 지불 가격",
  ["Hours a wall may take to sell"] = "매물벽 최대 소화 시간",
  ["How GoldCap looks"] = "GoldCap 모습",
  ["How long"] = "등록 기간",
  ["How many items in your bags fetch more on the auction house."] = "가방 속 아이템 중 경매장에서 더 비싸게 팔리는 수를 보여 줍니다.",
  ["In 24 hours. The price to sell at is then lowered."] = "24시간 기준입니다. 넘으면 판매 가격을 낮춰 잡습니다.",
  ["In a narrow window it is always two lines."] = "창이 좁으면 항상 두 줄입니다.",
  ["In gold, after the auction house takes its cut."] = "골드 단위, 경매장 수수료를 뗀 뒤 기준입니다.",
  ["In one buy, take at most"] = "한 번 구매에 최대",
  ["In the last 24 hours. A falling price may keep falling."] = "최근 24시간 기준입니다. 떨어지는 가격은 계속 떨어질 수 있습니다.",
  ["It earns at least"] = "최소 수익",
  ["It is cheaper than usual by"] = "평소보다 싼 비율",
  ["It pops up with the price and plays your deal sound. Click it to close it."] =
    "가격과 함께 나타나고 거래 알림음이 울립니다. 클릭하면 닫힙니다.",
  ["It then follows the game's master volume."] = "이때는 게임의 주 음량을 따릅니다.",
  ["Items you chose to keep"] = "보관하기로 한 아이템",
  ["Its profit is at least"] = "최소 수익률",
  ["Its quality is at least"] = "최소 등급",
  ["Leave it empty for no limit."] = "비워 두면 제한이 없습니다.",
  ["Loot and farm"] = "전리품과 파밍",
  ["Match"] = "맞추기",
  ["Never under what you paid for it. Needs the GoldCap Companion."] =
    "산 가격 아래로는 내리지 않습니다. GoldCap Companion이 필요합니다.",
  ["Nine to choose from. Changes after a reload."] = "9가지 중에서 고릅니다. 다시 불러온 뒤 바뀝니다.",
  ["Of the gold on you."] = "지금 가진 골드 기준입니다.",
  ["Of the usual price. At 130% a line may cost up to 30% more, and the rest waits."] =
    "평소 가격 대비입니다. 130%면 한 줄이 최대 30% 더 비쌀 수 있고, 나머지는 기다립니다.",
  ["Of what you pay for it."] = "지불하는 금액 대비입니다.",
  ["On average, at today's prices."] = "오늘 가격 기준 평균입니다.",
  ["On the BUY tab"] = "BUY 탭",
  ["On the DEALS list"] = "DEALS 목록",
  ["One item earns at least"] = "아이템 1개 최소 수익",
  ["One line"] = "한 줄",
  ["One line shows twice as many items. Two lines put the details under the name."] =
    "한 줄은 아이템을 두 배로 보여 줍니다. 두 줄은 이름 아래에 세부 정보를 넣습니다.",
  ["One step above the cheapest, when the auction house says it sells just as fast."] =
    "경매장 기준으로 똑같이 빨리 팔릴 때 최저가보다 한 단계 위에 올립니다.",
  ["Open GoldCap too"] = "GoldCap도 열기",
  ["Panel at professions"] = "전문 기술 창 패널",
  ["Part of your gold"] = "소지 골드 비율",
  ["Pick one to hear it."] = "고르면 들어 볼 수 있습니다.",
  ["Play a sound"] = "알림음 재생",
  ["Play it even when sound effects are off"] = "효과음을 꺼도 재생",
  ["Posting"] = "등록",
  ["Purchases"] = "구매",
  ["Put it back"] = "되돌리기",
  ["Puts a WHEEL button beside REFRESH. Light it, and each turn of the wheel posts the next item. It is off again at every visit."] =
    "새로고침 옆에 휠 버튼이 생깁니다. 켜면 휠을 돌릴 때마다 다음 아이템을 등록합니다. 경매장을 열 때마다 다시 꺼집니다.",
  ["Puts a WHEEL button beside SCAN. Light it, and each turn of the wheel buys the next deal. It is off again at every visit."] =
    "검색 옆에 휠 버튼이 생깁니다. 켜면 휠을 돌릴 때마다 다음 거래를 구매합니다. 경매장을 열 때마다 다시 꺼집니다.",
  ["Puts it back in the middle, at its first size."] = "화면 가운데에 처음 크기로 되돌립니다.",
  ["Risk checks"] = "위험 점검",
  ["Saved as you change them"] = "바꾸는 즉시 저장됩니다",
  ["Sell to vendor card"] = "상인에게 판매 카드",
  ["Show a card"] = "카드 표시",
  ["Show a deal only if"] = "이럴 때만 거래 표시",
  ["Show under an item"] = "아이템 툴팁에 표시",
  ["Size and place of the window"] = "창 크기와 위치",
  ["Skip it if the price fell by more than"] = "하락폭이 이보다 크면 건너뛰기",
  ["Small window with your gold an hour"] = "시간당 골드 작은 창",
  ["So you can look away while AUTO works."] = "자동이 도는 동안 다른 곳을 봐도 됩니다.",
  ["Start and sound"] = "시작과 소리",
  ["Start looking for deals"] = "바로 거래 찾기",
  ["Starting price"] = "시작 가격",
  ["Stop at your own price"] = "내 가격에서 멈추기",
  ["Text size"] = "글자 크기",
  ["The Sell to vendor card leaves them out."] = "상인에게 판매 카드에 나오지 않습니다.",
  ["The list on SELL"] = "SELL 목록",
  ["The same as the game, or one of your own."] = "게임과 같은 언어 또는 원하는 언어.",
  ["The usual price over 7 days, and how many sell a day. Needs the GoldCap Companion."] =
    "7일간의 평소 가격과 하루 판매량. GoldCap Companion이 필요합니다.",
  ["To use a key instead, set “DEALS: next step” under GoldCap in Key Bindings."] =
    "키를 쓰려면 단축키 설정의 GoldCap에서 “DEALS: 다음 단계”를 지정하세요.",
  ["To use a key instead, set “SELL: post next” under GoldCap in Key Bindings."] =
    "키를 쓰려면 단축키 설정의 GoldCap에서 “SELL: 다음 아이템 등록”을 지정하세요.",
  ["Tooltips"] = "툴팁",
  ["Treat a rise as a spike above"] = "상승폭이 이보다 크면 급등으로 보기",
  ["Turns AUTO on for you."] = "자동을 대신 켜 줍니다.",
  ["Two lines"] = "두 줄",
  ["Undercut"] = "한 단계 밑",
  ["Units"] = "수량",
  ["Weapons, armor, rings, recipes and pets. After the auction house takes its cut."] =
    "무기, 방어구, 반지, 제조법, 애완동물. 경매장 수수료를 뗀 뒤 기준입니다.",
  ["What disenchanting it gives"] = "마력 추출 결과물",
  ["What disenchanting it is worth"] = "마력 추출 가치",
  ["What is worth crafting, and your craft queue."] = "제작할 만한 것과 제작 대기열.",
  ["What it sold for this week"] = "이번 주 판매 가격",
  ["What sells less than once per post or came back twice, and gear “of the Bear” and the like."] =
    "한 번 등록에 한 번도 안 팔리거나 두 번 돌아온 물건, 그리고 “곰의” 같은 접미사 장비.",
  ["When a deal is found"] = "거래를 찾으면",
  ["When a listing meets a price you set on goldcap.gg, scanning stops and its buy window opens."] =
    "goldcap.gg에서 정한 가격에 맞는 매물이 나오면 검색을 멈추고 구매 창을 엽니다.",
  ["When off, open it from the GoldCap tab at the bottom of the auction house, or type /gc sniper."] =
    "끄면 경매장 아래쪽의 GoldCap 탭을 누르거나 /gc sniper를 입력해 여세요.",
  ["When you loot something valuable"] = "값진 전리품을 얻으면",
  ["When you open the auction house"] = "경매장을 열 때",
  ["When you post"] = "등록할 때",
  ["Whether it is better than what you wear"] = "착용 장비보다 나은지",
  ["Which sound"] = "알림음 종류",
  ["While you farm"] = "파밍하는 동안",
  ["Window"] = "창",
  ["With %s on you, one buy costs up to %s."] = "소지금 %s 기준, 한 번 구매에 최대 %s까지 씁니다.",
  ["Worse items still show when a vendor pays more than they cost."] = "등급이 낮아도 상인이 가격보다 더 쳐주면 표시됩니다.",
  ["no limit"] = "제한 없음",
  ["Set back to %s"] = "%s(으)로 되돌리기",
  ["%d hidden by your Settings: the discount a deal needs, or the gold one buy may take."] =
    "설정 때문에 %d건이 숨겨졌습니다: 거래에 필요한 할인율 또는 한 번 구매에 쓸 수 있는 골드.",
  ["Only the share of your gold one buy may take stops this buy. Raise the amount to buy past it."] =
    "이 구매를 막는 것은 한 번 구매에 쓸 수 있는 골드 비율뿐입니다. 수량을 올려 한도를 넘겨 구매하세요.",
  ["This buy spends %s of your gold. One buy may take %s of it."] =
    "이 구매는 골드의 %s를 씁니다. 한 번 구매에 쓸 수 있는 비율은 %s입니다.",
  ["This buy costs %s. One buy may take %s."] = "이 구매는 %s입니다. 한 번 구매에 쓸 수 있는 골드는 %s입니다.",
  ["Costs more than the gold one buy may take."] = "한 번 구매에 쓸 수 있는 골드보다 비쌉니다.",
  ["price went up"] = "가격이 올랐음",
  ["bought or repriced"] = "팔렸거나 가격이 바뀜",
  ["under your minimum profit"] = "설정한 최소 수익보다 적음",
  ["you have enough of it"] = "이미 충분히 보유 중",
  ["cheaper copies are up"] = "더 싼 매물이 있음",
  ["reading its market"] = "시세 확인 중",
  ["over your gold for one buy"] = "한 번 구매 한도 초과",
  ["You already have as many of these as should sell soon. Sell those first."] = "곧 팔릴 만한 수량을 이미 갖고 있습니다. 가진 것부터 파세요.",
  ["The deals the check refused are on the list too, each with the reason. Click to hide them again."] =
    "확인에서 거부된 거래도 이유와 함께 목록에 표시됩니다. 클릭하면 다시 숨깁니다.",
  ["Click to see the deals the check refused, each with the reason."] = "클릭하면 확인에서 거부된 거래를 이유와 함께 봅니다.",
  ["Refused deals stay on the list while %s at the top is lit. Click it to hide them."] =
    "위쪽의 %s 아이콘이 켜져 있는 동안에는 거부된 거래가 목록에 남습니다. 클릭하면 숨깁니다.",
  ["No record of the last %s on this character: the game closed before it saved, or you played on another computer or without GoldCap. What you bought then has no cost in SELL. The game saves only when you log out or type /reload, so type /reload after a buying run."] =
    "이 캐릭터의 최근 %s 기록이 없습니다. 게임이 저장 전에 종료되었거나, 다른 컴퓨터에서 또는 GoldCap 없이 플레이했기 때문입니다. 그때 산 물건은 SELL에 원가가 없습니다. 게임은 로그아웃하거나 /reload를 입력할 때만 저장하므로, 구매를 마치면 /reload를 입력하세요.",
  ["GoldCap has no record of one of this character's last sessions. If you bought it then, it does not know what you paid. Click the item, then %s."] =
    "이 캐릭터의 최근 세션 하나가 GoldCap에 기록되지 않았습니다. 그때 산 물건이라면 얼마에 샀는지 알 수 없습니다. 아이템을 클릭한 다음 %s 버튼을 누르세요.",
}
