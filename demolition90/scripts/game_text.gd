class_name GameText
extends RefCounted
## 한국어·영어 문구. 각 항목은 [한국어, 영어].

static var locale := "ko"
const TEXT := {
	title = ["철거까지 90초", "90 Seconds to Demolition"],
	repro = ["시험: 14초 금고 선택", "Test: 14-second safe choice"],
	on = ["켬", "On"], off = ["끔", "Off"],
	quit = ["게임 종료", "Quit"],
	resume = ["계속하기", "Resume"],
	restart = ["처음부터 다시", "Restart"],
	paused = ["일시정지", "Paused"],
	bag = ["가방 %d / %d", "Bag %d / %d"],
	bag_title = ["가방  (시간은 계속 흐릅니다)", "Bag  (time keeps running)"],
	bag_empty = ["비어 있음", "Empty"],
	hands = ["양손: %s", "Hands: %s"],
	van = ["차량 %d m", "Van %d m"],
	pick = ["%s 줍기", "Pick up %s"],
	carry = ["%s 들기 (양손)", "Carry %s (both hands)"],
	open_safe = ["금고 열기", "Open safe"],
	load = ["적재", "Load"],
	leave = ["귀환", "Leave"],
	sec = ["%s초", "%ss"],
	hands_full = ["양손에 짐을 들고 있습니다. 먼저 내려놓거나 적재하세요.", "Both hands are full. Drop or load it first."],
	bag_full = ["가방이 가득 찼습니다 (%d / %d)", "The bag is full (%d / %d)"],
	van_full = ["차량에 실을 공간이 부족합니다.", "Not enough room in the van."],
	nothing_to_load = ["실을 짐이 없습니다.", "Nothing to load."],
	load_first = ["미적재 짐이 있습니다. 먼저 적재하세요.", "You still carry items. Load them first."],
	not_at_van = ["차량 짐칸에서만 귀환할 수 있습니다.", "You can only leave from the back of the van."],
	no_space = ["내려놓을 공간이 없습니다.", "No room to put it down."],
	loaded_msg = ["적재 완료: %s", "Loaded: %s"],
	stage_1 = ["[천장에서 석고 가루가 떨어진다]", "[Plaster dust falls from the ceiling]"],
	stage_2 = ["[구조물 균열음 · 경고음 두 번]", "[Structure cracking · two warning beeps]"],
	stage_3 = ["[사이렌] 차량으로 돌아가세요", "[Siren] Get back to the van"],
	stage_4 = ["[천장 붕괴 시작]", "[The ceiling is coming down]"],
	stage_5 = ["[철거]", "[Demolition]"],
	res_leave = ["귀환 완료  ·  남은 시간 %s초", "You made it out  ·  %ss left"],
	res_timeout = ["시간 초과  ·  건물이 철거됐습니다", "Out of time  ·  the building is gone"],
	res_secured = ["확보한 물건", "Secured"],
	none = ["없음", "None"],
	again = ["다시 하기", "Play again"],
	subtitle = ["경매로 따낸 90초. 차에 실은 것만 내 것이 된다.", "You won ninety seconds. Only what's in the van is yours."],
	new_run = ["연습: 은하오락실 90초", "Practice: Galaxy Arcade, 90 s"],
	repro_note = ["연습과 시험은 저장된 사업에 영향을 주지 않습니다", "Practice and test runs never touch your saved business"],
	slot_new = ["슬롯 %d  ·  새로 시작", "Slot %d  ·  New business"],
	slot_go = ["슬롯 %d  ·  %d일째  ·  %s", "Slot %d  ·  Day %d  ·  %s"],
	slot_broken = ["슬롯 %d  ·  저장 파일 손상 (누르면 안내)", "Slot %d  ·  Save damaged (press for details)"],
	broken_info = ["정상본과 백업을 모두 읽을 수 없습니다. 파일은 지우지 않았습니다.\n새로 시작하면 손상된 파일은 이름을 바꿔 보관합니다.\n%s",
		"Neither the save nor its backup can be read. Nothing was deleted.\nStarting over keeps the damaged file under a new name.\n%s"],
	start_over = ["보관하고 새로 시작", "Keep it and start over"],
	delete_slot = ["이 슬롯 지우기", "Erase this slot"],
	delete_sure = ["정말 지우기 (되돌릴 수 없음)", "Erase for good (cannot be undone)"],
	from_backup = ["저장 파일이 손상되어 직전 정상본을 불러왔습니다.", "The save was damaged, so the previous good copy was loaded."],
	settings = ["설정", "Settings"], back = ["뒤로", "Back"], credits = ["만든 자료", "Credits"],
	credits_text = ["Godot Engine 4.3  ·  MIT License\nNoto Sans KR  ·  SIL Open Font License 1.1\n은하오락실 3D 그래픽  ·  Eunha_Arcade_P1 묶음\n효과음과 배경음  ·  tools/gen_audio.py 로 합성",
		"Godot Engine 4.3  ·  MIT License\nNoto Sans KR  ·  SIL Open Font License 1.1\nGalaxy Arcade 3D art  ·  Eunha_Arcade_P1 package\nSound and music  ·  synthesised by tools/gen_audio.py"],
	language = ["언어 / Language: 한국어", "Language / 언어: English"],
	shake = ["흔들림 완화: %s", "Reduce shake: %s"], flash = ["섬광 완화: %s", "Reduce flashing: %s"],
	subtitles = ["소리 자막: %s", "Sound captions: %s"], fullscreen = ["전체 화면: %s", "Fullscreen: %s"],
	quality = ["그래픽 품질: %s", "Graphics quality: %s"],
	quality_0 = ["낮음", "Low"], quality_1 = ["보통", "Medium"], quality_2 = ["높음", "High"],
	quality_note = ["그래픽 품질은 다음 현장부터 모두 적용됩니다", "Graphics quality fully applies from the next site"],
	sens = ["마우스 감도", "Mouse sensitivity"], fov = ["시야각", "Field of view"],
	vol_sfx = ["효과음", "Effects"], vol_alert = ["경고음", "Alerts"], vol_music = ["배경음", "Music"],
	keys = ["키 바꾸기", "Key bindings"], keys_reset = ["기본 키로 되돌리기", "Reset keys"], press_key = ["새 키를 누르세요…", "Press a new key…"],
	benchmark = ["성능 측정 (약 1분)", "Measure performance (about 1 min)"],
	bench_done = ["측정 완료. 결과 파일: %s\n%s", "Done. Results: %s\n%s"],
	k_forward = ["앞으로", "Forward"], k_back = ["뒤로", "Back"], k_left = ["왼쪽", "Left"], k_right = ["오른쪽", "Right"],
	k_run = ["달리기", "Run"], k_crouch = ["웅크리기", "Crouch"], k_interact = ["상호작용", "Interact"], k_drop = ["내려놓기", "Drop"],
	k_flashlight = ["손전등", "Flashlight"], k_tool_1 = ["도구 1", "Tool 1"], k_tool_2 = ["도구 2", "Tool 2"], k_tool_3 = ["빈손", "Empty hands"],
	k_bag = ["가방", "Bag"], k_pause = ["일시정지", "Pause"], k_leave = ["귀환", "Leave"],
	to_menu = ["시작 화면으로", "Back to title"],
	abandon = ["철수하기 (적재한 것만 정산)", "Pull out (keep only what's loaded)"],
	end_survey = ["답사 마치기", "Finish the survey"],
	ready = ["준비되면 [%s] 를 누르세요\n누르는 순간부터 90초가 흐릅니다", "Press [%s] when ready\nThe 90 seconds start immediately"],
	survey_info = ["답사 중  ·  시간이 흐르지 않습니다\n[%s] 살펴보기   [%s] 답사 마치기", "Survey  ·  the clock is stopped\n[%s] Look closer   [%s] Finish"],
	controls = ["이동 %s%s%s%s   달리기 %s   웅크리기 %s   상호작용 %s   내려놓기 %s   던지기·분해 마우스 왼쪽\n손전등 %s   도구 1~3   가방 %s   귀환 %s   일시정지 %s",
		"Move %s%s%s%s   Run %s   Crouch %s   Interact %s   Drop %s   Throw / dismantle LMB\nFlashlight %s   Tools 1-3   Bag %s   Leave %s   Pause %s"],
	dismantle = ["분해", "Dismantle"], lmb = ["마우스 왼쪽", "LMB"],
	open_drawer = ["서랍 열기", "Open drawer"], open_register = ["금전등록기 열기", "Open cash drawer"], open_door = ["잠긴 문 부수기", "Break the locked door"], open_secret = ["가벽 뜯기", "Tear down the false wall"],
	look_at = ["살펴보기", "Look"],
	repress = ["[%s] 를 떼고 다시 눌러 줍기", "Release [%s], then press again to grab"],
	next_drop = ["[%s] %s 내려놓기", "[%s] Drop %s"],
	secured = ["확보!  %s", "Secured!  %s"], worker_loaded = ["직원이 실었습니다: %s", "Loader stowed: %s"],
	broken = ["%s 손상  ·  상태 %d%%  ·  추정 %s", "%s damaged  ·  condition %d%%  ·  est. %s"],
	van_units = ["짐칸 %d / %d", "Cargo %d / %d"],
	survey_only = ["답사 중에는 물건에 손댈 수 없습니다.", "You can only look during a survey."],
	clue_safe = ["잠긴 금고. 다이얼에 최근 손때가 있다.", "A locked safe. The dial has been used recently."],
	clue_drawer = ["서랍. 안에 무언가 들어 있을지도 모른다.", "A drawer. There may be something inside."],
	clue_door = ["잠긴 문. 부수는 데 몇 초 걸리겠다.", "A locked door. It will take a few seconds to break."],
	clue_secret = ["기둥치고는 이음새가 이상하다. 두드리면 빈 소리가 난다.", "Odd seams for a pillar. It sounds hollow."],
	clue_item = ["%s  ·  %s", "%s  ·  %s"],
	look_0 = ["많이 상했다", "in poor shape"], look_1 = ["많이 상했다", "in poor shape"], look_2 = ["사용감이 있다", "worn"], look_3 = ["상태가 좋다", "in good shape"],
	stage_0 = ["[출발 신호]", "[Start signal]"],
	res_abandon = ["철수  ·  적재한 물건만 챙겼습니다", "Pulled out  ·  only loaded items were kept"],
	res_lost = ["잃은 물건 (미적재)", "Lost (not loaded)"],
	res_money = ["전량 판매 가정 (연습)\n판매 합계  %s\n낙찰가  −%s\n순이익  %s\n판매 후 잔액  %s", "Assuming everything sells (practice)\nSales  %s\nWinning bid  −%s\nProfit  %s\nBalance after sales  %s"],
	res_career = ["낙찰가 %s   ·   확보품 추정 %s ~ %s\n감정하고 팔아야 손익이 확정됩니다.", "Paid %s   ·   haul estimated at %s – %s\nAppraise and sell to realise the result."],
	to_office = ["사무실로", "To the office"],
	day = ["%d일째", "Day %d"], cash = ["보유 현금", "Cash"], sales_total = ["누적 판매", "Total sales"],
	tab_lots = ["매물", "Lots"], tab_storage = ["창고·감정", "Storage"], tab_museum = ["전시관", "Museum"], tab_gear = ["장비·사업", "Equipment"], tab_codex = ["도감", "Collection"], tab_ledger = ["장부", "Ledger"],
	lot_price = ["시작가 %s", "Starts at %s"], lot_range = ["참고 가치 %s ~ %s", "Reference value %s – %s"], lot_unknown = ["참고 가치 미확인", "Reference value unknown"],
	lot_look = ["살펴볼 곳: %s", "Where to look: %s"], tier = ["%d단계 현장", "Tier %d site"],
	survey = ["답사하기", "Survey"], go_bid = ["경매 참가", "Join auction"], no_lots = ["오늘 남은 매물이 없습니다.", "No lots left today."],
	skip_day = ["다음 날로 (새 매물)", "Next day (new lots)"],
	next_tier = ["누적 판매 %s 이상이면 더 큰 현장이 열립니다.", "Bigger sites open at %s total sales."],
	free_job = ["무료 소형 정리 의뢰 받기 (90초)", "Take a free clean-out job (90 s)"],
	free_note = ["자금이 바닥났습니다. 동네 이웃이 집 정리를 부탁합니다. 비용은 없습니다.", "You're out of money. A neighbour asks you to clear a house, free of charge."],
	won_title = ["낙찰!  %s", "Won!  %s"], won_info = ["낙찰가 %s   ·   남은 현금 %s\n가방 %d칸  ·  차량 용량 %d", "Paid %s   ·   cash left %s\nBag %d slots  ·  van capacity %d"],
	depart = ["현장으로 출발", "Head to the site"], resumed = ["지난 현장이 중간에 끝나 적재한 물건 %d개만 창고에 넣었습니다.", "The last run was cut short. %d loaded items were stored."],
	auction = ["%s 반출권 경매", "Auction: %s"], bid_now = ["현재가", "Current bid"], bid_none = ["아직 입찰 없음", "No bids yet"],
	bid_next = ["%s 에 입찰", "Bid %s"], bid_after = ["낙찰 시 남는 현금 %s", "Cash left if you win: %s"], fold = ["포기", "Walk away"],
	bid_timer = ["마감까지 %.1f초", "Closing in %.1f s"], you = ["나", "You"],
	npc_antique = ["골동품 전문가", "Antiques expert"], npc_tech = ["전자제품 상인", "Electronics dealer"], npc_rich = ["공격적인 부자", "Aggressive tycoon"], npc_rookie = ["초보 수집가", "Rookie collector"], npc_teaser = ["가격 올리는 꾼", "Price pusher"],
	not_enough_cash = ["현금이 부족해 입찰할 수 없습니다.", "Not enough cash for this bid."], already_leading = ["현재 최고 입찰자입니다.", "You are the highest bidder."],
	out_won = ["낙찰되었습니다. 대금을 결제했습니다.", "Sold to you. Payment taken."], out_lost = ["패찰. 다른 참가자가 가져갔습니다. 비용은 없습니다.", "Outbid. Another bidder took it. No cost to you."], out_unsold = ["유찰. 아무도 사지 않았습니다. 비용은 없습니다.", "No sale. Nobody bought it. No cost to you."],
	go_on = ["계속", "Continue"],
	storage_count = ["창고 %d / %d", "Storage %d / %d"], storage_empty = ["창고가 비어 있습니다.", "Storage is empty."], storage_over = ["창고가 가득 찼습니다. 먼저 물건을 처분해야 다음 현장에 갈 수 있습니다.", "Storage is full. Clear some items before the next site."],
	unknown = ["미감정", "Not appraised"], fake = ["위작", "Fake"], genuine = ["진품", "Genuine"],
	cond = ["상태 %d%%", "Condition %d%%"], est = ["추정 %s ~ %s", "Est. %s – %s"], worth = ["감정가 %s", "Valued at %s"],
	do_appraise = ["감정 %s", "Appraise %s"], free = ["무료", "free"], do_repair = ["복원 −%s → %d%% (+%s)", "Restore −%s → %d%% (+%s)"],
	do_sell = ["판매 %s", "Sell %s"], do_list = ["경매 출품", "List online"], do_exhibit = ["전시", "Exhibit"], do_unexhibit = ["회수", "Take back"],
	listed = ["출품 중  ·  %d일째 결과", "Listed  ·  result on day %d"], appraise_all = ["무료 감정 모두 하기", "Appraise all free items"], sell_junk = ["감정한 일반·고급품 모두 판매", "Sell all appraised common items"],
	rep_sold = ["온라인 경매 낙찰: %s  +%s", "Sold online: %s  +%s"], rep_unsold = ["온라인 경매 유찰: %s 이(가) 창고로 돌아왔습니다", "Unsold online: %s returned to storage"], rep_exhibit = ["전시관 입장 수익  +%s", "Museum income  +%s"],
	last_run = ["지난 현장 낙찰가 %s", "Last site cost %s"],
	museum_empty = ["전시품이 없습니다. 감정한 진품을 창고에서 전시하세요.", "Nothing on display. Exhibit genuine appraised items from storage."],
	museum_income = ["현장을 마칠 때마다 입장 수익 %s", "Earns %s after every site"],
	goal = ["목표: 자체 경매장을 열고 전설·유일 등급 %d점을 전시한다  (%d / %d, 경매장 %s)", "Goal: open your own auction house and exhibit %d Legendary or Unique pieces  (%d / %d, house %s)"],
	open_museum = ["개인 박물관 개관하기", "Open your museum"], endless = ["무한 경매 진행 중  ·  시세 ×%.2f", "Endless auctions  ·  market ×%.2f"],
	ending_title = ["은하 박물관, 개관", "The Galaxy Museum opens"],
	ending_text = ["첫 전시실 한가운데에는 가장 비싼 물건이 아니라\n은하오락실에서 들고나온 물건의 이름이 적혀 있다.\n\n90초 안에 무엇을 들고 나올지, 무엇을 두고 돌아설지.\n당신은 %d곳의 현장에서 그 답을 골랐다.\n\n누적 판매 %s   ·   발견한 물건 %d종",
		"At the centre of the first room hangs not the priciest piece\nbut the name of the arcade where it all began.\n\nWhat to carry out in ninety seconds, and what to leave behind:\nyou answered that at %d sites.\n\nTotal sales %s   ·   %d kinds of items found"],
	ending_go = ["무한 경매 계속하기", "Continue to endless auctions"],
	max_level = ["최고 단계", "Max level"], buy = ["구매 %s", "Buy %s"], now = ["현재", "Now"], next = ["다음", "Next"],
	codex_count = ["발견 %d / %d", "Found %d / %d"], codex_best = ["최고 감정가 %s", "Best value %s"],
	r_0 = ["일반", "Common"], r_1 = ["고급", "Fine"], r_2 = ["희귀", "Rare"], r_3 = ["영웅", "Epic"], r_4 = ["전설", "Legendary"], r_5 = ["유일", "Unique"],
	l_bid = ["낙찰", "Winning bid"], l_sell = ["판매", "Sale"], l_auction = ["온라인 경매", "Online auction"], l_repair = ["복원", "Restoration"], l_appraise = ["감정", "Appraisal"], l_upgrade = ["장비", "Equipment"], l_exhibit = ["전시 수익", "Museum income"],
	help = ["1. 매물을 고르고 답사한 뒤 경매에 참가합니다.\n2. 90초 안에 물건을 차에 싣고 돌아옵니다.\n3. 창고에서 감정하고 팔거나 전시합니다.", "1. Pick a lot, survey it, then join the auction.\n2. Load the van and leave within 90 seconds.\n3. Appraise, then sell or exhibit in storage."],
}


## 큰 금액은 억·만 단위로 짧게 쓴다.
static func short(amount: int) -> String:
	if locale == "en":
		if amount >= 1_000_000:
			return "₩%sM" % _trim(amount / 1e6)
		return won(amount)
	if amount >= 100_000_000:
		var man := (amount % 100_000_000) / 10_000
		return "%d억" % (amount / 100_000_000) + (" %d만" % man if man else "") + "원"
	return "%d만원" % (amount / 10_000) if amount >= 10_000 else won(amount)


static func _trim(value: float) -> String:
	return ("%.2f" % value).trim_suffix("0").trim_suffix("0").trim_suffix(".")


static func t(key: String) -> String:
	return TEXT[key][1 if locale == "en" else 0]


static func on_off(value: bool) -> String:
	return t("on" if value else "off")


static func won(amount: int) -> String:
	var digits := str(absi(amount))
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return ("−" if amount < 0 else "") + ("₩" + out if locale == "en" else out + "원")


## 안내 문구에는 항상 현재 지정된 키를 쓴다.
static func key(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var text := OS.get_keycode_string(event.physical_keycode)
			return {"Escape": "Esc", "": "?"}.get(text, text)
	return "?"
