extends Node
## P1 검수 T01~T07. 실제 게임 장면에 키 입력과 시점만 넣어 플레이한다.
## 실행: godot --headless --fixed-fps 60 --path . res://tests/p1_test.tscn

const Loc := RunController.Loc
const Phase := RunController.Phase

var main: Main
var fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = Main.new()
	add_child(main)
	await frames(2)
	for test in [t01, t02, t03, t04, t05, t06, t07_logic, t07_scene, extra]:
		print("\n== ", test.get_method())
		await test.call()
		release_all()
	print("\nP1 TEST ", "OK" if fails == 0 else "FAILED (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func practice_run() -> RunController:
	var lot := LotGenerator.practice_lot()
	return RunController.new(main.config, LotGenerator.contents(lot), SiteLayout.build(lot.site, 0).containers, 700000)


func check(ok: bool, what: String) -> void:
	print("  ", "통과" if ok else "실패", "  ", what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(a: String) -> void:
	Input.action_press(a)


func release(a: String) -> void:
	Input.action_release(a)


func release_all() -> void:
	for a in InputMap.get_actions():
		if not a.begins_with("ui_"):
			Input.action_release(a)


func tap(a: String) -> void:
	press(a)
	await frames(2)
	release(a)
	await frames(2)


func key(a: String) -> void:
	var ev := InputEventAction.new()
	ev.action = a
	ev.pressed = true
	Input.parse_input_event(ev)
	await frames(2)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await frames(2)


func begin(repro := false) -> void:
	release_all()
	main.new_run(repro)
	await frames(3)
	main.start_clock()
	await frames(1)


func aim(at: Vector3) -> void:
	var p := main.player
	var d := at - p.camera.global_position
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


## 실제로 걸어서 이동. 못 가면 false.
func go(x: float, z: float, run_key := true, limit := 900) -> bool:
	if run_key:
		press("run")
	press("forward")
	var ok := false
	for i in limit:
		var p := main.player.global_position
		if Vector2(x - p.x, z - p.z).length() < 0.12:
			ok = true
			break
		main.player.rotation.y = atan2(-(x - p.x), -(z - p.z))
		await frames(1)
		if main.run.phase != Phase.RUNNING:
			break
	release("forward")
	release("run")
	return ok


func item(k: String) -> Dictionary:
	return main.run.items[main.run.id_of(k)]


func grab(k: String) -> bool:
	while main.player.velocity.length() > 0.05:
		await frames(1)
	aim(main.site.bodies[main.run.id_of(k)].global_position)
	await frames(3)
	await tap("interact")
	return item(k).loc in [Loc.BAG, Loc.HANDS]


func hold_e(seconds: float) -> void:
	press("interact")
	await frames(roundi(seconds * 60))
	release("interact")
	await frames(2)


func body_count(k: String) -> int:
	var n := 0
	for b in main.site.find_children("*", "RigidBody3D", true, false):
		if b is LootBody and b.item_id == main.run.id_of(k) and not b.is_queued_for_deletion():
			n += 1
	return n


func t01() -> void:
	main.new_run()
	await frames(180)
	check(main.run.remaining() == 90.0 and main.run.phase == Phase.READY, "준비 화면에서 3초 기다려도 90초 유지")
	await key("interact")
	check(main.run.phase == Phase.RUNNING and main.hud.timer_label.text == "01:30", "E로 출발, 표시 %s" % main.hud.timer_label.text)
	var pos := main.player.global_position
	press("forward")
	await frames(30)
	release("forward")
	check(main.player.global_position.distance_to(pos) > 1.0, "출발 직후 이동 가능")
	await go(-1.6, -0.55)
	aim(Vector3(-3.0, 1.2, -1.45))
	await go(-2.9, -0.55)
	aim(Vector3(-3.0, 1.2, -1.45))
	await frames(2)
	press("interact")
	await frames(20)
	var t := main.run.remaining_us
	var h := main.run.hold_progress()
	await key("pause")
	var t2 := main.run.remaining_us
	await frames(120)
	check(get_tree().paused and main.run.remaining_us == t2 and h > 0 and main.run.hold, "일시정지 2초 동안 시간과 작업(%.0f%%)이 멈춤" % (h * 100))
	check(t - t2 < 100000, "일시정지 이전 시간 손실 없음")
	await key("pause")
	release("interact")
	await key("bag")
	t = main.run.remaining_us
	await frames(60)
	check(main.hud._bag_panel.visible and absi(t - main.run.remaining_us - 1000000) < 100, "가방을 연 1초 동안 시간이 흐름")


func t02() -> void:
	await begin()
	await go(0.2, -0.55)
	await go(-1.9, -0.55)
	check(await grab("cartridge"), "게임팩 줍기")
	check(await grab("manual"), "설명서 줍기")
	await go(-2.9, -0.55)
	aim(Vector3(-3.0, 1.2, -1.45))
	await frames(2)
	await hold_e(1.1)
	check(main.run.opened.has("register") and item("coins").loc == Loc.WORLD, "금전등록기 1초에 열림")
	check(await grab("coins"), "동전 줍기")
	await go(-0.2, -0.6)
	await go(3.0, -1.9)
	for k in ["handheld", "poster", "joystick"]:
		check(await grab(k), k + " 줍기")
	check(main.run.bag_used() == 6, "가방 6 / 6")
	await go(1.8, -11)
	await go(1.8, -13.5)
	await go(3.6, -14.4)
	check(not await grab("trophy") and item("trophy").loc == Loc.WORLD, "7번째 물건은 줍지 못함")
	check("6 / 6" in main.hud.message_label.text, "이유 표시: " + main.hud.message_label.text)
	check(body_count("trophy") == 1 and main.run.bag_used() == 6, "복제 없음")
	await begin()
	await go(0.0, -0.6)
	await go(-0.8, -2.8)
	await go(-3.6, -2.8)
	check(await grab("neon_sign") and item("neon_sign").loc == Loc.HANDS, "간판을 양손에 듦")
	check(await go(-0.8, -2.8) and await go(1.8, -4) and await go(1.8, -13) and await go(2.2, -14.2), "간판을 들고 통로와 사무실 문 통과")
	aim(Vector3(3.25, 1.15, -12.9))
	await frames(2)
	await hold_e(1.0)
	check(not main.run.opened.has("safe") and main.hud.message_label.text == GameText.t("hands_full"), "양손일 때 금고 차단: " + main.hud.message_label.text)


func t03() -> void:
	await begin()
	await go(1.8, -11)
	await go(2.2, -14.2)
	var face := Vector3(3.25, 1.15, -12.9)
	aim(face)
	await frames(2)
	await hold_e(7.0)
	check(not main.run.opened.has("safe") and main.run.hold.is_empty(), "7초에서 놓으면 초기화")
	press("interact")
	await frames(120)
	check(main.run.hold_progress() > 0.2, "다시 0부터 진행 중 (%.0f%%)" % (main.run.hold_progress() * 100))
	press("back")
	await frames(50)
	release("back")
	check(main.run.hold.is_empty(), "뒤로 물러나면 취소")
	release("interact")
	await go(2.2, -14.2)
	aim(face)
	await frames(2)
	var t := main.run.remaining()
	press("interact")
	while not main.run.opened.has("safe") and main.run.remaining() > t - 9:
		await frames(1)
	release("interact")
	check(absf(t - main.run.remaining() - 8.0) < 0.06, "금고 개방 %.2f초" % (t - main.run.remaining()))
	await frames(3)
	await hold_e(1.0)
	check(body_count("rare_pack") + int(item("rare_pack").loc == Loc.BAG) == 1, "내용물은 한 번만 나옴")
	await begin()
	await go(2.9, -11.2)
	aim(Vector3(3.25, 1.15, -12.5))
	await frames(2)
	press("interact")
	await frames(30)
	check(main.run.hold.is_empty() and main.player.target.is_empty(), "벽 뒤(%.1fm)에서는 금고를 잡을 수 없음" % main.player.camera.global_position.distance_to(Vector3(3.25, 1.15, -12.5)))


func to_van_and_load() -> float:
	var t := main.run.remaining()
	await go(1.8, 3.0)
	var arrive := main.run.remaining()
	print("  측정  이동 %.2f초, 도착 시 남은 시간 %.2f초" % [t - arrive, arrive])
	await hold_e(1.05)
	return main.run.remaining()


func t04() -> void:
	await begin(true)
	check(main.run.bag_used() == 4 and main.hud.timer_label.text == "00:14", "재현 시작: 가방 4 / 6, " + main.hud.timer_label.text)
	print("  측정  금고 앞에서 적재 구역까지 %.2fm" % main.site.van_distance(Site.SAFE_STAND))
	await to_van_and_load()
	await hold_leave()
	var r := main.run.result
	check(r.get("reason") == "leave" and r.sales == 1200000 and r.profit == 500000 and r.balance == 2500000, "즉시 귀환 " + str([r.get("sales"), r.get("profit"), r.get("balance")]))


func hold_leave() -> void:
	press("leave")
	await frames(70)
	release("leave")


func t05() -> void:
	await begin(true)
	aim(Vector3(3.25, 1.15, -12.9))
	await frames(1)
	press("interact")
	while not main.run.opened.has("safe") and main.run.phase == Phase.RUNNING:
		await frames(1)
	release("interact")
	await frames(2)
	check(await grab("rare_pack"), "희귀팩 줍기, 남은 시간 %.2f초" % main.run.remaining())
	var left := await to_van_and_load()
	check(item("rare_pack").loc == Loc.CARGO, "적재 완료 후 남은 시간 %.2f초" % left)
	while main.run.phase == Phase.RUNNING:
		await frames(1)
	var r := main.run.result
	check(r.sales == 301200000 and r.balance == 302500000 and r.profit == 300500000, "금고 성공 " + str([r.sales, r.profit, r.balance]))


func t06() -> void:
	await begin(true)
	aim(Vector3(3.25, 1.15, -12.9))
	await frames(1)
	press("interact")
	while not main.run.opened.has("safe"):
		await frames(1)
	release("interact")
	await frames(2)
	await grab("rare_pack")
	await go(1.8, -3)
	while main.run.phase == Phase.RUNNING:
		await frames(1)
	var r := main.run.result
	check(r.reason == "timeout" and r.secured == [main.run.id_of("neon_sign")] and r.lost.size() == 5, "간판만 남고 가방 5개를 잃음")
	check(r.balance == 2100000 and r.profit == 100000, "시간 초과 " + str([r.sales, r.profit, r.balance]))
	# 손에 든 채 마감
	await begin()
	main.run.pick(main.run.id_of("crt"))
	main.run.advance(89.99)
	await frames(3)
	check(main.run.result.lost == [main.run.id_of("crt")] and main.run.result.sales == 0, "손에 든 짐도 잃음")


func t07_logic() -> void:
	for spec in [[1010000, true, "마감 0.01초 전"], [1000000, false, "정확히 마감"], [990000, false, "마감 0.01초 후"]]:
		for step in [0.001, 1.0 / 60.0, 0.5, 5.0]:
			var run := practice_run()
			var signals := [0]
			run.finished.connect(func(_r): signals[0] += 1)
			run.start()
			run.pick(run.id_of("cartridge"))
			run.remaining_us = spec[0]
			run.begin_hold("load")
			for i in 2000:
				run.advance(step)
			check((run.items[run.id_of("cartridge")].loc == Loc.CARGO) == spec[1] and signals[0] == 1 and run.settle_count == 1 and run.result.sales == (400000 if spec[1] else 0),
				"%s, 프레임 간격 %.4f초: %s, 정산 1회" % [spec[2], step, "인정" if spec[1] else "불인정"])


func t07_scene() -> void:
	await begin(true)
	await frames(60 * 15)
	check(main.run.phase == Phase.FINISHED and main.run.stage == 5, "마감 도달")
	var old := main.run.run_id
	main.new_run()
	await frames(3)
	var r := main.run
	check(r.run_id != old and r.remaining() == 90.0 and r.stage == 0 and r.settle_count == 0 and r.bid == 700000, "붕괴 연출 중 재시작: 시간·경고·정산 초기화")
	check(not main.sounds.is_playing("stage_3") and not main.sounds.is_playing("stage_5") and not main.site._beacon.visible, "이전 회차 경고음과 경광등 없음")
	await frames(300)
	check(main.menus.current == "" and r.phase == Phase.READY, "이전 회차 결과 화면이 뒤늦게 뜨지 않음")
	main.start_clock()
	await frames(3)
	check(main.site.bodies.size() == 9 and body_count("neon_sign") == 1, "물건이 원래 개수로 배치")


func extra() -> void:
	# Q는 가장 최근에 주운 물건부터 내려놓는다.
	var order := practice_run()
	order.start()
	for k in ["manual", "cartridge"]:
		order.pick(order.id_of(k))
	check(order.next_drop() == order.id_of("cartridge"), "설명서→게임팩 순서면 게임팩부터 내려놓음")
	order.drop(order.id_of("cartridge"))
	check(order.next_drop() == order.id_of("manual"), "다음은 설명서")
	order.pick(order.id_of("cartridge"))
	order.pick(order.id_of("poster"))
	order.drop(order.id_of("poster"))
	check(order.next_drop() == order.id_of("cartridge"), "다시 주운 물건이 가장 최근으로 기록됨")
	order.pick(order.id_of("crt"))
	check(order.next_drop() == order.id_of("crt"), "양손 짐이 우선")
	# 여러 경계를 한 번에 넘음
	var run := practice_run()
	var stages := []
	run.stage_changed.connect(func(s): stages.append(s))
	run.start()
	run.advance(76.0)
	check(stages == [3], "경고 경계 3개를 한 번에 지나면 마지막 단계만 알림")
	# 던지기: 열린 창 밖으로
	await begin()
	await go(0.0, -0.6)
	await go(-0.8, -2.8)
	await go(-3.6, -2.6)
	await grab("neon_sign")
	aim(Vector3(-5, 1.9, -1.75))
	await frames(2)
	await tap("throw")
	await frames(120)
	var body: LootBody = main.site.bodies.get(main.run.id_of("neon_sign"))
	check(body != null and body.global_position.x < -5.1 and body.global_position.y < 1.0, "열린 창으로 던진 간판이 밖에 떨어짐 %s" % (body.global_position if body else "-"))
	check(await go(-0.8, -2.8) and await go(1.8, 1.2) and await go(-6.0, 1.2) and await go(body.global_position.x, body.global_position.z + 1.2), "입구로 돌아 나와 간판까지 이동")
	check(await grab("neon_sign"), "밖에서 다시 주움")
	press("leave")
	await frames(5)
	release("leave")
	check(main.hud.message_label.text == GameText.t("not_at_van"), "차량 밖에서는 귀환 불가")
	check(await go(-6.0, 3.3) and await go(1.8, 3.3), "차량까지 운반")
	press("leave")
	await frames(70)
	release("leave")
	check(main.run.phase == Phase.RUNNING and main.hud.message_label.text == GameText.t("load_first"), "미적재 짐이 있으면 귀환 대신 안내")
	await hold_e(1.05)
	check(item("neon_sign").loc == Loc.CARGO, "적재 확정")
	check(await go(1.8, -2), "적재 뒤 현장 재진입")
	await go(1.8, 3.3)
	await hold_leave()
	print("  측정  던진 간판의 가치 ", main.run.result.get("sales"))
	check(main.run.result.get("sales") == main.run.worth(main.run.id_of("neon_sign")) and main.run.result.sales < 800000 and main.menus.current == "result", "귀환 후 결과 화면")
