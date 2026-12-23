extends Node
## 실제 화면 흐름 검수: 답사→경매→반출→정산, 중단 복구, 자막·키·접근성 (T08·T09·T11·T13·T15·T19). 저장 슬롯 7 사용.

const SLOT := 7

var main: Main
var fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var keep := FileAccess.get_file_as_string("user://settings.cfg") if FileAccess.file_exists("user://settings.cfg") else ""
	wipe()
	main = Main.new()
	add_child(main)
	await frames(2)
	Settings.reduce_flash = false
	GameText.locale = "ko"
	for test in [career, interrupted, warnings, thrown, repress, language_and_keys, broken_save, ending]:
		print("\n== ", test.get_method())
		await test.call()
	InputSetup.reset()
	main._clear_run()
	main.queue_free()
	await frames(2)
	wipe()
	if keep:
		FileAccess.open("user://settings.cfg", FileAccess.WRITE).store_string(keep)
	elif FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute("user://settings.cfg")
	print("\nP3 TEST ", "OK" if fails == 0 else "FAILED (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func check(ok: bool, what: String) -> void:
	print("  ", "통과" if ok else "실패", "  ", what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func wipe() -> void:
	for ext in ["", ".bak", ".tmp", ".broken", ".bak.broken"]:
		if FileAccess.file_exists(Profile.path(SLOT) + ext):
			DirAccess.remove_absolute(Profile.path(SLOT) + ext)


func win_first() -> void:
	var p := main.profile
	main.office.start_auction(p.d.lots[0])
	main.office.auction.npcs = []
	main.office.auction.bid(p.cash())
	for i in 40:
		if main.office.auction:
			main.office._process(0.1)
	await frames(3)


func press(action: String, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)


func career() -> void:
	main.open_slot(SLOT)
	await frames(3)
	var p := main.profile
	check(main.office.visible and p.d.lots.size() == 1, "새 사업 시작, 메인 현장 %s" % p.d.lots[0].site)
	var cash := p.cash()
	main.office.survey_requested.emit(p.d.lots[0])
	await frames(5)
	var before := main.run.items.size()
	main.player.position = Vector3(1.8, 0, 3.4)
	press("interact", true)
	await frames(90)
	press("interact", false)
	check(main.run.phase == RunController.Phase.READY and main.run.remaining() == 90.0 and main.run.ids_at(RunController.Loc.WORLD).size() + main.run.items.values().filter(func(i): return i.container != "").size() >= before, "답사 중 시간과 물건이 변하지 않음")
	press("leave", true)
	await frames(3)
	press("leave", false)
	check(main.office.visible and main.run == null and p.cash() == cash, "답사 뒤 사무실로 복귀, 비용 없음")
	var lot: Dictionary = p.d.lots[0]
	await win_first()
	check(p.d.active.get("state") == "won" and p.cash() == cash - lot.start_price, "낙찰 화면, 대금 1회 차감")
	main.office.depart_requested.emit()
	await frames(3)
	check(main.run.bid == lot.start_price and main.run.phase == RunController.Phase.READY, "현장 준비 화면")
	main.start_clock()
	var id: String = main.run.ids_at(RunController.Loc.WORLD).filter(func(i): return not main.run.items[i].def.two_handed)[0]
	main.run.pick(id)
	main.player.position = Vector3(1.8, 0, 3.4)
	await frames(3)
	press("interact", true)
	await frames(70)
	press("interact", false)
	check(Profile.load_slot(main.config, SLOT).d.active.cargo.size() == 1, "적재 순간 저장됨")
	await frames(2)
	press("leave", true)
	await frames(70)
	press("leave", false)
	await frames(3)
	check(main.menus.current == "result" and p.storage_ids().size() == 1 and p.d.active.is_empty() and p.d.runs == 1, "귀환 후 1개 입고, 결과 화면")
	check(p.d.last_run.kind == "main" and p.d.last_run.got > 0, "통과 판정 기록 (%s)" % [p.d.last_run])
	main._on_menu("to_office")
	await frames(3)
	var item: String = p.storage_ids()[0]
	p.appraise(item)
	var had := p.cash()
	var price := p.offer(item)
	check(p.sell(item) and p.cash() == had + price, "감정 후 판매")


func interrupted() -> void:
	main.profile.d.main_lot = {}
	main.profile.new_day_lots()
	await win_first()
	main.start_career_run()
	main.start_clock()
	var id: String = main.run.ids_at(RunController.Loc.WORLD).filter(func(i): return not main.run.items[i].def.two_handed)[0]
	main.run.pick(id)
	main.run.begin_hold("load")
	main.run.advance(1.1)
	main.show_title()  # 정산하지 않고 꺼진 상황
	main.open_slot(SLOT)
	await frames(3)
	check(main.profile.storage_ids().size() == 1 and main.profile.d.active.is_empty() and "1" in main.office.note, "중간에 꺼져도 실은 1개만 정산")


func warnings() -> void:
	main.new_run()
	main.start_clock()
	main.run.advance(75.5)
	await frames(30)
	check(main.site._beacon.visible and main.sounds.is_playing("stage_3"), "15초 전 경광등과 사이렌")
	main.set_paused(true)
	var left := main.run.remaining()
	await get_tree().create_timer(0.3, true).timeout
	check(main.run.remaining() == left, "일시정지 중 시간 정지")
	main.set_paused(false)
	Settings.reduce_flash = true
	await frames(3)
	var a := main.site._beacon.light_energy
	await frames(20)
	check(is_equal_approx(a, main.site._beacon.light_energy), "섬광 완화 때 경광등 깜박임 없음")
	Settings.reduce_flash = false
	main.run.begin_hold("leave")
	main.player.position = Vector3(1.8, 0, 3.4)
	main.run.advance(1.1)
	await frames(4)
	check(not main.sounds.is_playing("stage_3") and main.player.shake == 0.0 and not main.site._beacon.visible, "귀환 뒤 경고음·흔들림·경광등 없음")
	main.new_run()
	await frames(2)
	check(not main.site._beacon.visible and main.site._stage == 0, "다시 시작하면 처음 상태")


func thrown() -> void:
	main.new_run()
	main.start_clock()
	var id := main.run.id_of("handheld")
	main.run.pick(id)
	main.player.position = Vector3(1.8, 0, 1.4)
	main.player.rotation.y = PI
	await frames(3)
	main.player._release(id, 9.0)
	await frames(120)
	var value := main.run.worth(id)
	check(main.run.items[id].condition < 1.0, "던진 물건 손상 (상태 %d%%, %d원)" % [roundi(main.run.items[id].condition * 100), value])
	main.run.pick(id)
	main.run.begin_hold("load")
	main.run.advance(1.0)
	check(main.run.cargo_instances()[0].condition == main.run.items[id].condition, "손상된 상태 그대로 적재")
	main.run.advance(100)
	await frames(2)
	check(main.run.result.sales == value, "정산에 손상 가치 반영")


func repress() -> void:
	main.new_run(true)
	main.start_clock()
	var p := main.player
	p.position = Vector3(3.0, 0, -14.0)
	p.rotation = Vector3.ZERO
	var d := Vector3(3.25, 1.1, -12.7) - Vector3(3.0, 1.62, -14.0)
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	await frames(3)
	press("interact", true)
	await frames(8 * 60 + 40)
	check(main.run.opened.has("safe") and p.needs_repress() and "떼고" in main.hud.prompt_label.text, "E를 누른 채면 다시 누르라는 안내")
	press("interact", false)
	await frames(2)
	press("interact", true)
	await frames(2)
	press("interact", false)
	check(main.run.ids_at(RunController.Loc.BAG).any(func(i): return main.run.items[i].key == "rare_pack"), "떼고 다시 누르면 확보")


func language_and_keys() -> void:
	InputSetup.rebind("interact", KEY_G)
	main.new_run()
	await frames(3)
	check("[G]" in main.hud._center.text, "바꾼 키가 안내 문구에 반영")
	GameText.locale = "en"
	await frames(3)
	check("Press [G]" in main.hud._center.text, "실행 중 영어 전환")
	GameText.locale = "ko"
	InputSetup.rebind("drop", KEY_G)
	check(InputSetup.code_of("drop") == KEY_G and InputSetup.code_of("interact") != KEY_G, "겹친 키는 자동으로 풀림")
	InputSetup.reset()
	var missing := []
	for key in GameText.TEXT:
		var pair: Array = GameText.TEXT[key]
		if pair.size() != 2 or pair[0] == "" or pair[1] == "" or pair[0].count("%") != pair[1].count("%"):
			missing.append(key)
	check(missing.is_empty(), "한·영 문구 %d개 모두 짝이 맞음 %s" % [GameText.TEXT.size(), missing])


func broken_save() -> void:
	for ext in ["", ".bak"]:
		FileAccess.open(Profile.path(SLOT) + ext, FileAccess.WRITE).store_string("x")
	main.open_slot(SLOT)
	check(main.menus.current == "broken", "손상된 저장은 안내 화면")
	main._on_menu("start_over")
	await frames(2)
	check(main.office.visible and FileAccess.file_exists(Profile.path(SLOT) + ".broken"), "새로 시작해도 손상 파일 보관")


func ending() -> void:
	var p := main.profile
	p.d.cash = 5_000_000_000
	for key in Catalog.upgrades():
		while p.buy_upgrade(key):
			pass
	p.d.active = {lot = LotGenerator.practice_lot(), price = 0, state = "running", cargo = [], run_id = "RUN-E"}
	var list := []
	for k in ["necklace", "violin", "goldcrown", "buddha", "tiara"]:
		list.append({id = "e/" + k, key = k, value = Catalog.item(k).value, condition = 1.0, authentic = true})
	for id in p.settle(list):
		p.appraise(id)
		p.exhibit(id)
	# 마지막 크루즈를 실제 화면으로 통과한다.
	p.d.stage = 15
	p.d.main_lot = {}
	p.new_day_lots()
	await win_first()
	main.start_career_run()
	main.start_clock()
	await frames(2)
	check(main.run.items.size() > 0 and "목표" in main.hud.bag_label.text, "HUD에 통과 목표 표시")
	for id in main.run.items:
		if main.run.items[id].container == "":
			main.run._move(id, RunController.Loc.CARGO)
	await frames(3)
	check("목표 달성" in main.hud.bag_label.text, "HUD 목표 달성 표시")
	main.run.abandon()
	await frames(4)
	check(main.menus.current == "result" and p.can_end(), "크루즈 통과")
	main._on_menu("to_ending")
	check(p.d.ending and p.d.grand, "결말 확정")
	check(main.menus.current == "ending" and main.menus.visible, "결말 화면")
	main._on_menu("ending_go")
	await frames(3)
	check(main.office.visible and p.d.lots.size() > 0, "무한 경매로 이어짐")
	await win_first()
	main.start_career_run()
	check(main.run.config.run_seconds == 90.0 and main.run.config.van_capacity == 70, "최고 장비로도 90초")
	main.start_clock()
	main.run.abandon()
	await frames(4)
	check(main.menus.current == "result" and p.d.active.is_empty(), "철수도 정산됨")
