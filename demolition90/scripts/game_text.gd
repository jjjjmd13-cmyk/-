class_name GameText
extends RefCounted
## 한국어·영어 문구와 화면 설정. (P1: 저장하지 않음)

static var locale := "ko"
static var reduce_shake := false
static var reduce_flash := false
static var sensitivity := 0.12
static var volume := 0.8

const TEXT := {
	title = ["철거까지 90초", "90 Seconds to Demolition"],
	subtitle = ["은하오락실  ·  P1 기능 시험판 (임시 도형)", "Galaxy Arcade  ·  P1 graybox test build"],
	menu_info = ["보유 현금 %s  −  낙찰가 %s (고정 예시값)\n차에 실은 물건만 내 것이 됩니다.",
		"Cash %s  −  winning bid %s (fixed sample)\nOnly what you load into the van is yours."],
	new_run = ["은하오락실 반출 시작", "Start the arcade run"],
	repro = ["시험: 14초 금고 선택", "Test: 14-second safe choice"],
	repro_note = ["간판 적재 완료, 가방 4 / 6, 희귀팩 3억 원 고정", "Sign loaded, bag 4 / 6, rare cartridge fixed at 300M won"],
	language = ["Language: English", "언어: 한국어"],
	shake = ["흔들림 완화: %s", "Reduce shake: %s"],
	flash = ["섬광 완화: %s", "Reduce flashing: %s"],
	sens = ["마우스 감도", "Mouse sensitivity"],
	vol = ["소리 크기", "Volume"],
	on = ["켬", "On"], off = ["끔", "Off"],
	quit = ["게임 종료", "Quit"],
	resume = ["계속하기", "Resume"],
	restart = ["처음부터 다시", "Restart"],
	to_menu = ["시작 화면으로", "Back to title"],
	paused = ["일시정지", "Paused"],
	ready = ["준비되면 [%s] 를 누르세요\n누르는 순간부터 시간이 흐릅니다", "Press [%s] when ready\nThe clock starts immediately"],
	controls = ["이동 WASD   달리기 %s   웅크리기 %s   상호작용 %s   내려놓기 %s   던지기 마우스 왼쪽\n손전등 %s   도구 1~3   가방 %s   귀환 %s   일시정지 %s",
		"Move WASD   Run %s   Crouch %s   Interact %s   Drop %s   Throw LMB\nFlashlight %s   Tools 1-3   Bag %s   Leave %s   Pause %s"],
	bag = ["가방 %d / %d", "Bag %d / %d"],
	bag_title = ["가방  (시간은 계속 흐릅니다)", "Bag  (time keeps running)"],
	bag_empty = ["비어 있음", "Empty"],
	hands = ["양손: %s", "Hands: %s"],
	van = ["차량 %d m", "Van %d m"],
	pick = ["%s 줍기", "Pick up %s"],
	carry = ["%s 들기 (양손)", "Carry %s (both hands)"],
	open_safe = ["금고 열기", "Open safe"],
	open_drawer = ["금전등록기 열기", "Open cash drawer"],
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
	tool_1 = ["손전등", "Flashlight"],
	tool_2 = ["망치 (철거 기능은 P2에서 연결)", "Hammer (breaking comes in P2)"],
	tool_3 = ["빈손", "Empty hands"],
	stage_0 = ["[출발 신호]", "[Start signal]"],
	stage_1 = ["[천장에서 석고 가루가 떨어진다]", "[Plaster dust falls from the ceiling]"],
	stage_2 = ["[구조물 균열음 · 경고음 두 번]", "[Structure cracking · two warning beeps]"],
	stage_3 = ["[사이렌] 차량으로 돌아가세요", "[Siren] Get back to the van"],
	stage_4 = ["[천장 붕괴 시작]", "[The ceiling is coming down]"],
	stage_5 = ["[철거]", "[Demolition]"],
	res_leave = ["귀환 완료  ·  남은 시간 %s초", "You made it out  ·  %ss left"],
	res_timeout = ["시간 초과  ·  건물이 철거됐습니다", "Out of time  ·  the building is gone"],
	res_secured = ["확보한 물건", "Secured"],
	res_lost = ["잃은 물건 (미적재)", "Lost (not loaded)"],
	none = ["없음", "None"],
	res_money = ["전량 판매 가정 (P1 고정가)\n판매 합계  %s\n낙찰가  −%s\n순이익  %s\n판매 후 잔액  %s",
		"Assuming everything sells (fixed P1 prices)\nSales  %s\nWinning bid  −%s\nProfit  %s\nBalance after sales  %s"],
	again = ["다시 하기", "Play again"],
}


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
			return "Esc" if text == "Escape" else text
	return "?"
