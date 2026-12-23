extends Node
## 특별 규칙 검수: 시골집 마루, 편의점 셔터, 세탁소 물난리. 실제 현장에서 키 입력으로 걸어 확인한다. 저장은 쓰지 않는다.

var main: Main
var fails := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = Main.new()
	add_child(main)
	await frames(2)
	GameText.locale = "ko"
	for test in [floor_boards, shutter, flood, flow]:
		print("\n== ", test.get_method())
		await test.call()
		for a in ["forward", "back", "crouch", "run"]:
			Input.action_release(a)
	main._clear_run()
	main.queue_free()
	await frames(2)
	print("\nRULES TEST ", "OK" if fails == 0 else "FAILED (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func check(ok: bool, what: String) -> void:
	print("  ", "통과" if ok else "실패", "  ", what)
	if not ok:
		fails += 1


func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## 지정한 곳에서 z 방향으로 걸어 도착 지점과 걸린 시간을 돌려준다.
func walk(from: Vector3, out: bool, n: int, extra := "") -> Vector3:
	main.player.position = from
	main.player.velocity = Vector3.ZERO
	main.player.rotation.y = PI if out else 0.0
	if extra:
		Input.action_press(extra)
	await frames(2)
	Input.action_press("forward")
	await frames(n)
	Input.action_release("forward")
	if extra:
		Input.action_release(extra)
	await frames(2)
	return main.player.position


func big_item() -> String:
	for id in main.run.items:
		if main.run.items[id].def.two_handed and main.run.items[id].loc == RunController.Loc.WORLD:
			return id
	return ""


func to(left: float) -> void:
	if main.run.remaining() > left:
		main.run.advance(main.run.remaining() - left)
	await frames(2)


func start(key: String) -> void:
	main.practice(key, 77)
	await frames(3)
	main.start_clock()
	await frames(2)


func floor_boards() -> void:
	await start("country_house")
	var run := main.run
	var rule: RuleFloor = main.site.rule
	var a := await walk(Vector3(1.8, 0, -3.3), true, 100)
	check(rule.broken.is_empty() and a.z > 0.5, "가방만 들고 걸으면 마루가 멀쩡하다")
	var id := big_item()
	check(run.pick(id), "큰 짐 들기: " + run.items[id].def.display_name())
	a = await walk(Vector3(1.8, 0, -3.3), true, 130)
	check(a.z > 0.5 and rule.broken.size() == 3, "큰 짐을 들고 나오면 지나온 %d칸이 꺼진다 (%.1f)" % [rule.broken.size(), a.z])
	a = await walk(Vector3(1.8, 0, 0.6), false, 90)
	check(a.z > -0.1, "큰 짐을 들고는 꺼진 칸에 못 들어간다 (z %.2f)" % a.z)
	a = await walk(Vector3(0.8, 0, 0.6), false, 90)
	check(a.z < -1.5, "옆 칸으로는 들어갈 수 있다 (z %.2f)" % a.z)
	run.drop(id)
	main.site.spawn_item(id, Transform3D(Basis.IDENTITY, Vector3(4.2, 0.4, -4)))
	a = await walk(Vector3(1.8, 0, 0.6), false, 110)
	check(a.z < -1.0, "맨몸은 꺼진 칸을 건넌다 (z %.2f)" % a.z)
	var slow := absf((await walk(Vector3(1.8, 0, -0.2), false, 30)).z + 0.2)
	var fast := absf((await walk(Vector3(2.8, 0, -0.2), false, 30)).z + 0.2)
	check(slow < fast * 0.6, "꺼진 칸에서는 느리다 (%.2f m / %.2f m)" % [slow, fast])
	# 사방이 꺼진 칸 한가운데서 큰 짐을 들어도 내려놓고 나올 수 있다.
	for x in range(-3, 5):
		for z in range(-6, 0):
			rule._break(Vector2i(x, z))
	main.player.position = Vector3(1.8, 0, -2.5)
	await frames(2)
	run.pick(id)
	a = await walk(Vector3(1.8, 0, -2.5), true, 60)
	check(a.z < -1.9, "전부 꺼지면 큰 짐은 그 칸을 못 벗어난다")
	run.drop(id)
	main.site.spawn_item(id, Transform3D(Basis.IDENTITY, Vector3(4.2, 0.4, -4)))
	a = await walk(Vector3(1.8, 0, -2.5), true, 200)
	check(a.z > 0.3, "짐을 놓으면 언제나 걸어 나온다")


func shutter() -> void:
	await start("store")
	var run := main.run
	var rule: RuleShutter = main.site.rule
	check(is_equal_approx(rule.gap, RuleShutter.TOP), "처음에는 다 열려 있다")
	var id := big_item()
	run.pick(id)
	await to(60)
	var a := await walk(Vector3(1.8, 0, -1.2), true, 80)
	check(a.z > 0.5, "60초: 큰 짐을 들고 나갈 수 있다 (높이 %.2f)" % rule.gap)
	await to(43)
	a = await walk(Vector3(1.8, 0, -1.2), true, 80)
	check(a.z < -0.2, "43초: 큰 짐은 막힌다 (높이 %.2f, z %.2f)" % [rule.gap, a.z])
	a = await walk(Vector3(1.8, 0, -1.2), true, 100, "crouch")
	check(a.z < -0.2, "웅크려도 큰 짐은 막힌다 (z %.2f)" % a.z)
	# 웅크려 셔터 밑으로 던지기
	main.player.position = Vector3(1.8, 0, -0.9)
	main.player.camera.rotation.x = -0.25
	Input.action_press("crouch")
	await frames(3)
	main.player._release(id, run.config.throw_speed)
	await frames(70)
	Input.action_release("crouch")
	check(main.site.bodies.has(id) and main.site.bodies[id].global_position.z > 0.3, "큰 짐을 셔터 밑으로 던져 낼 수 있다 (z %.2f)" % (main.site.bodies[id].global_position.z if main.site.bodies.has(id) else -9.0))
	main.player.camera.rotation.x = 0
	await to(38)
	a = await walk(Vector3(2.6, 0, -1.2), true, 90)
	check(a.z > 0.4, "빈손이면 저절로 몸을 낮춰 지난다 (높이 %.2f)" % rule.gap)
	# 밑에 서 있는 동안 내려와도 끼이지 않는다.
	main.practice("store", 77)
	await frames(2)
	main.start_clock()
	run = main.run
	rule = main.site.rule
	await to(49)
	main.player.position = Vector3(1.8, 0, 0)
	await frames(60 * 8)
	check(rule.gap < RuleShutter.TALL and main.player._capsule.height < 1.1 and absf(main.player.position.y) < 0.05, "밑에 서 있으면 저절로 웅크린다 (높이 %.2f)" % rule.gap)
	await to(5)
	a = await walk(Vector3(1.8, 0, -1.2), true, 110, "crouch")
	check(a.z > 0.4 and is_equal_approx(rule.gap, run.config.shutter_low), "끝까지 내려와도 웅크리면 나간다 (높이 %.2f, z %.2f)" % [rule.gap, a.z])


func flood() -> void:
	await start("laundry")
	var run := main.run
	var rule: RuleFlood = main.site.rule
	main.player.position = Vector3(1.8, 0, 1.6)
	var dry := {}
	for id in main.site.bodies:
		dry[id] = run.items[id].condition
	var held := big_item()
	await to(66)
	await frames(60 * 11)
	var low := []
	var high := []
	for id in main.site.bodies:
		(low if main.site.bodies[id].global_position.y - run.items[id].def.size.y / 2 < 0.1 else high).append(id)
	check(not low.is_empty() and low.all(func(id): return run.items[id].condition < dry[id] - 0.05), "바닥의 물건 %d개부터 젖는다 (물 %.0f cm)" % [low.size(), rule.level * 100])
	check(high.all(func(id): return run.items[id].condition == dry[id]), "가구 위 물건 %d개는 아직 멀쩡하다" % high.size())
	run.pick(held)
	var kept: float = run.items[held].condition
	await frames(60)
	check(run.items[held].condition == kept, "들고 있는 물건은 젖지 않는다")
	await to(20)
	await frames(60 * 14)
	var burst := rule.zones.filter(func(z): return z.state == 2)
	check(burst.size() == 3, "배관 세 곳이 터졌다")
	var wet := 0
	var fine := 0
	var ok := true
	for id in high:
		var p: Vector3 = main.site.bodies[id].global_position
		var under := burst.any(func(z): return z.area.has_point(Vector2(p.x, -p.z)))
		wet += int(under)
		fine += int(not under)
		ok = ok and (run.items[id].condition < dry[id] - 0.05) == under
		ok = ok and run.items[id].condition >= dry[id] * run.config.soak_floor - 0.001
	check(ok and wet > 0, "터진 곳 아래 %d개만 젖고 마른 구역 %d개는 멀쩡하다. 하한 유지" % [wet, fine])
	check(run.items.values().filter(func(i): return i.loc == RunController.Loc.CONTAINED).all(func(i): return not i.has("dry")), "서랍과 금고 안은 젖지 않는다")
	var again := RuleFlood.new()
	again.setup(run, main.site)
	check(again.zones.map(func(z): return z.name) == rule.zones.map(func(z): return z.name), "같은 매물은 터지는 순서가 같다")
	again.free()
	var orders := {}
	for i in 12:
		main.practice("laundry", 100 + i)
		orders[str(main.site.rule.zones.map(func(z): return z.name))] = true
	check(orders.size() > 4, "매물이 바뀌면 순서도 바뀐다 (%d가지)" % orders.size())
	await frames(2)


func flow() -> void:
	main.new_run()
	await frames(2)
	check(main.site.rule == null and main.hud.goal == 0, "은하오락실에는 규칙이 없다")
	main._on_menu("practice_laundry")
	await frames(3)
	check(main.hud.goal > 0 and "물난리" in main.hud._rule.text, "시작 전에 규칙 설명이 보인다")
	main.start_clock()
	await frames(3)
	check("파열" in main.hud._rule.text, "반출 중에는 상태가 보인다: " + main.hud._rule.text)
	main.run.abandon()
	await frames(3)
	check(main.menus.current == "result", "연습 결과 화면")
	main._on_menu("again")
	await frames(3)
	check(main.site.layout.site.key == "laundry" and main.run.phase == RunController.Phase.READY, "다시 하기는 같은 현장을 새 배치로 연다")
	# 예전 구조로 저장된 매물에도 규칙이 붙는다.
	for key in ["country_house", "store", "laundry"]:
		var lot := LotGenerator.make_lot(key, 5)
		lot.erase("plan_version")
		main._build(lot, main.config, 0)
		main.mode = Main.Mode.PRACTICE
		main._enter_site()
		main.start_clock()
		await frames(20)
		check(main.site.rule != null and main.run.phase == RunController.Phase.RUNNING, "예전 구조의 매물: " + key)
	for key in GameText.TEXT:
		if key.begins_with("rule_") or key.begins_with("flood_") or key.begins_with("shutter_") or key.begins_with("floor_"):
			if GameText.TEXT[key][0].count("%") != GameText.TEXT[key][1].count("%"):
				check(false, "한·영 자리 수: " + key)
