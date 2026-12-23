extends Node
## 저장·경제·경매·현장 배치 검수 (T08~T13, T17~T19). 저장 슬롯 9를 쓰고 끝나면 지운다.
## 실행: godot --headless --fixed-fps 60 --path . res://tests/p2_test.tscn

const SLOT := 9

var cfg: RunConfig
var fails := 0


func _ready() -> void:
	cfg = RunConfig.load_default()
	seed(90)
	for test in [t08, t10, t11, t12, t13, t17, t18, t19, repair_and_fakes, layouts, cargo_and_damage, reach_in_scene]:
		print("\n== ", test.get_method())
		wipe()
		await test.call()
	wipe()
	print("\nP2 TEST ", "OK" if fails == 0 else "FAILED (%d)" % fails)
	get_tree().quit(0 if fails == 0 else 1)


func check(ok: bool, what: String) -> void:
	print("  ", "통과" if ok else "실패", "  ", what)
	if not ok:
		fails += 1


func wipe() -> void:
	for ext in ["", ".bak", ".tmp", ".broken", ".bak.broken"]:
		if FileAccess.file_exists(Profile.path(SLOT) + ext):
			DirAccess.remove_absolute(Profile.path(SLOT) + ext)


func fresh(cash := 2_000_000) -> Profile:
	var p := Profile.create(cfg, SLOT)
	p.d.cash = cash
	p.save()
	return p


func inst(id: String, key: String, value := -1, condition := 1.0, authentic := true) -> Dictionary:
	return {id = id, key = key, value = value if value >= 0 else Catalog.item(key).value, condition = condition, authentic = authentic}


func haul(p: Profile, list: Array) -> Array:
	p.d.active = {lot = LotGenerator.practice_lot(), price = 0, state = "running", cargo = [], run_id = p._next_id("RUN")}
	return p.settle(list)


func ledger_ok(p: Profile, start: int) -> bool:
	var total := start
	for e in p.d.ledger:
		total += e.amount
	return total == p.d.cash


func t08() -> void:
	var p := fresh(800000)
	var lot: Dictionary = p.d.lots[0]
	for l in p.d.lots:
		if l.site == "arcade":
			lot = l
	# 현금 초과
	var a := Auction.new(lot, cfg, 1)
	a.npcs = []
	check(not a.bid(100000) and a.block_reason(100000) == "not_enough_cash", "현금 초과 입찰은 막힘")
	# 유찰
	a.tick(cfg.bid_open_seconds + 0.1)
	check(a.outcome == "unsold" and p.cash() == 800000, "아무도 입찰하지 않으면 유찰, 비용 없음")
	# 패찰
	a = Auction.new(lot, cfg, 2)
	a.npcs = [{key = "rich", limit = 10_000_000, pace = [0.1, 0.1], wait = 0.1}]
	a.bid(800000)
	for i in 100:
		a.tick(0.05)
	check(a.outcome == "lost" and a.leader == "rich" and p.cash() == 800000, "더 높은 NPC가 있으면 패찰, 비용 없음")
	# 낙찰
	a = Auction.new(lot, cfg, 3)
	a.npcs = []
	check(a.bid(p.cash()) and not a.bid(p.cash()), "최고 입찰자의 연속 클릭은 무시")
	a.tick(2.99)
	check(a.outcome == "", "마지막 입찰 후 3초 전에는 끝나지 않음")
	a.tick(0.02)
	check(a.outcome == "won" and a.price == lot.start_price, "3초 뒤 낙찰")
	check(p.win_lot(lot, a.price) and not p.win_lot(lot, a.price) and p.cash() == 800000 - a.price, "대금은 정확히 한 번만 차감")
	check(p.d.active.lot == lot and p.d.lots.size() == 3, "낙찰 매물이 준비 단계로 이동")


func t10() -> void:
	var run := RunController.new(cfg, [{key = "crt", value = 250000, condition = 0.8, authentic = true, container = "", pos = Vector3.ZERO, yaw = 0.0}], {}, 0)
	run.start()
	var id := run.id_of("crt")
	check(run.begin_hold("dismantle", id), "분해 시작")
	run.advance(4.9)
	run.cancel_hold()
	check(run.items[id].loc == RunController.Loc.WORLD, "중간에 놓으면 본체 유지")
	run.begin_hold("dismantle", id)
	run.advance(5.0)
	check(run.items[id].loc == RunController.Loc.DISMANTLED and not run.pick(id), "5초 뒤 본체는 사라짐")
	for k in run.ids_at(RunController.Loc.WORLD):
		run.pick(k)
	run.begin_hold("load")
	run.advance(1.0)
	run.begin_hold("leave")
	run.advance(1.0)
	var p := fresh()
	p.d.active = {lot = LotGenerator.practice_lot(), price = 0, state = "running", cargo = [], run_id = "RUN-X"}
	var ids := p.settle(run.cargo_instances())
	check(ids.size() == 2 and p.settle(run.cargo_instances()).is_empty(), "부품 2개만 입고, 두 번째 정산은 무시")
	var before := p.cash()
	var expect := p.offer(ids[0])
	check(p.sell(ids[0]) and not p.sell(ids[0]) and not p.sell(ids[0]), "연속 판매는 한 번만 처리")
	check(p.cash() == before + expect and p.d.items.size() == 1 and ledger_ok(p, 2_000_000), "잔액·창고·장부 일치")


func t11() -> void:
	var p := fresh()
	var lot: Dictionary = p.d.lots[0]
	p.win_lot(lot, lot.start_price)
	var q := Profile.load_slot(cfg, SLOT)
	check(q.cash() == p.cash() and q.d.active.lot == lot and q.load_note == "", "낙찰 직후 다시 불러오면 같은 상태")
	p.begin_run()
	p.record_cargo([inst("RUN/a", "cartridge")])
	q = Profile.load_slot(cfg, SLOT)
	check(q.d.active.state == "running" and q.d.active.cargo.size() == 1, "현장 도중 종료해도 적재분이 남음")
	var ids := p.settle(p.d.active.cargo)
	q = Profile.load_slot(cfg, SLOT)
	check(q.d.items.keys() == ids and q.d.active.is_empty(), "정산 직후 상태 일치")
	p.sell(ids[0])
	var last := p.cash()
	var file := FileAccess.open(Profile.path(SLOT), FileAccess.READ_WRITE)
	file.seek(120)
	file.store_string("망가진 데이터")
	file.close()
	q = Profile.load_slot(cfg, SLOT)
	check(q != null and q.load_note == "backup" and q.d.items.size() == 1 and q.cash() < last, "정본이 깨지면 직전 정상본을 불러옴")
	q.save()
	check(Profile.load_slot(cfg, SLOT).load_note == "" and FileAccess.file_exists(Profile.path(SLOT) + ".broken"), "복구 뒤 저장해도 깨진 원본은 따로 보관")
	for ext in ["", ".bak"]:
		FileAccess.open(Profile.path(SLOT) + ext, FileAccess.WRITE).store_string("x")
	check(Profile.load_slot(cfg, SLOT) == null and Profile.slot_exists(SLOT) and FileAccess.get_file_as_string(Profile.path(SLOT)) == "x", "둘 다 깨지면 덮어쓰지 않고 알림")


func t12() -> void:
	var p := fresh(50000)
	check(p.free_job_open() and p.take_free_job(), "돈과 물건이 없으면 무료 의뢰")
	check(p.d.active.price == 0 and p.cash() == 50000 and p.run_config().run_seconds == 90.0, "비용 없음, 같은 90초")
	var good := LotGenerator.contents(p.d.active.lot).filter(func(i): return i.container == "")
	check(good.size() >= 3, "의뢰 현장에 바로 주울 물건 %d개" % good.size())
	p.settle([inst("f/1", "celadon", 950000)])
	check(not p.free_job_open(), "팔 물건이 있으면 의뢰를 닫음")
	check(p.sell(p.storage_ids()[0]) and p.cash() >= p.min_start_price(), "판매 후 다시 경매 참가 가능")


func t13() -> void:
	var stages := []
	var run := RunController.new(cfg, [], {}, 0)
	run.stage_changed.connect(func(s): stages.append(s))
	run.start()
	for i in 90 * 60 + 5:
		run.advance(1.0 / 60)
	check(stages == [1, 2, 3, 4, 5], "단계가 순서대로 한 번씩")
	run = RunController.new(cfg, [], {}, 0)
	stages.clear()
	run.stage_changed.connect(func(s): stages.append(s))
	run.start()
	run.advance(20)
	run.begin_hold("leave")
	run.advance(1.0)
	run.advance(80)
	check(stages.is_empty() and run.result.reason == "leave", "조기 귀환 뒤에는 경고가 더 오지 않음")


func t17() -> void:
	var sold := 0
	var back := 0
	for n in 12:
		wipe()
		var p := fresh(5_000_000)
		var id: String = haul(p, [inst("u/%d" % n, "u_galaxy")])[0]
		check(p.d.uniques == ["u_galaxy"], "유일품 소유 기록") if n == 0 else null
		p.appraise(id)
		p.list_item(id)
		var q := Profile.load_slot(cfg, SLOT)
		if n == 0:
			check(q.d.items[id].state == "listed" and not q.sell(id) and not q.exhibit(id) and not q.list_item(id), "출품 중 재접속해도 이중 처분 차단")
		q.skip_day()
		q.skip_day()
		if q.d.items.has(id):
			back += 1
			if back == 1:
				check(q.d.items[id].state == "storage" and q.cash() == p.cash(), "유찰되면 돌려받음")
				check(q.exhibit(id) and not q.sell(id) and q.unexhibit(id) and q.sell(id), "전시 중 판매 차단, 회수 후 판매")
		else:
			sold += 1
			if sold == 1:
				check(q.cash() > p.cash() and ledger_ok(q, 5_000_000) and q.d.codex.has("u_galaxy") and "u_galaxy" in q.d.uniques, "낙찰되면 현금 입금, 도감 기록 유지")
	check(sold > 0 and back > 0, "12회 중 낙찰 %d, 유찰 %d" % [sold, back])
	var again := false
	for s in 400:
		again = again or LotGenerator.make_lot("arcade", s + 1, 1.0, false, ["u_galaxy"]).unique == "u_galaxy"
	check(not again, "보유했던 유일품은 다시 나오지 않음 (400개 시드)")


func t18() -> void:
	for site in Catalog.sites():
		var lot := LotGenerator.make_lot(site, 1234)
		var same := var_to_str(LotGenerator.contents(lot)) == var_to_str(LotGenerator.contents(lot)) and var_to_str(SiteLayout.build(site, 1234).props) == var_to_str(SiteLayout.build(site, 1234).props)
		var other := var_to_str(LotGenerator.contents(LotGenerator.make_lot(site, 99))) != var_to_str(LotGenerator.contents(lot))
		if not (same and other):
			check(false, site + " 시드 재현")
	check(true, "16곳 모두 같은 시드는 같고 다른 시드는 다름")


## 모든 현장, 여러 시드에서 닿을 수 없는 물건이나 서로 겹친 물건이 없어야 한다.
func layouts() -> void:
	for site in Catalog.sites():
		if site == "arcade":
			continue
		var bad := 0
		var counts := 0
		for s in 25:
			var layout := SiteLayout.build(site, s + 1)
			var lost := layout.unreachable()
			bad += lost.size()
			if lost and bad == lost.size():
				print("    ", site, " seed ", s + 1, " ", lost[0].pos)
			counts += LotGenerator.contents(LotGenerator.make_lot(site, s + 1)).size()
		check(bad == 0, "%s: 25개 시드 모두 접근 가능, 평균 물건 %.1f개" % [site, counts / 25.0])


func t19() -> void:
	var p := fresh(5_000_000_000)
	for key in Catalog.upgrades():
		while p.buy_upgrade(key):
			pass
	var c := p.run_config()
	check(c.bag_slots == 12 and c.van_capacity == 70 and is_equal_approx(c.tool_factor, 0.55) and c.worker and c.light_level == 2, "모든 장비 최고 단계 반영")
	check(c.run_seconds == 90.0 and cfg.bag_slots == 6, "반출 시간은 90초 그대로, 원본 설정 보존")
	var keys := ["necklace", "violin", "goldcrown", "buddha", "tiara"]
	var list := []
	for k in keys:
		list.append(inst("end/" + k, k))
	for id in haul(p, list):
		p.appraise(id)
		check(p.exhibit(id), "전시") if not p.d.items[id].state == "exhibit" else null
	check(p.can_end() and p.finish_story() and not p.finish_story(), "조건을 채우면 결말은 한 번")
	var q := Profile.load_slot(cfg, SLOT)
	check(q.d.ending and q.exhibit_ids().size() == 5 and q.d.codex.size() == 5 and q.level("tool") == 2, "결말 뒤 전시품·도감·장비 유지")
	for i in 10:
		q.skip_day()
	check(q.market_scale() > 1.4 and q.d.lots.size() == 4 and q.d.lots[0].scale > 1.4, "무한 모드에서 시세 상승")


func repair_and_fakes() -> void:
	var p := fresh(1_000_000)
	var ids := haul(p, [inst("r/1", "celadon", 1_000_000, 0.6), inst("r/2", "celadon", 1_000_000, 0.9, false)])
	check(not p.repair(ids[0]), "감정 전에는 복원 불가")
	var before := p.offer(ids[0])
	p.appraise(ids[0])
	p.appraise(ids[1])
	check(not p.appraise(ids[0]) and p.true_value(ids[0]) == 600000 and p.offer(ids[0]) > before, "감정은 한 번, 가치는 고정")
	check(p.true_value(ids[1]) == 54000 and not p.exhibit(ids[1]) and not p.list_item(ids[1]), "위작은 값이 떨어지고 전시·출품 불가")
	var cost := p.repair_cost(ids[0])
	var cash := p.cash()
	check(p.repair(ids[0]) and not p.repair(ids[0]) and p.cash() == cash - cost and p.true_value(ids[0]) == 950000, "복원 비용 %d, 가치 60만→95만" % cost)


func cargo_and_damage() -> void:
	var c: RunConfig = cfg.duplicate()
	c.worker = true
	var items := [
		{key = "celadon", value = 100, condition = 1.0, authentic = true, container = "", pos = Vector3.ZERO, yaw = 0.0},
		{key = "goldbar", value = 100, condition = 1.0, authentic = true, container = "", pos = Vector3.ZERO, yaw = 0.0},
	]
	var run := RunController.new(c, items, {}, 0)
	run.start()
	run.hit(run.id_of("celadon"), 7.0)
	run.hit(run.id_of("goldbar"), 7.0)
	run.hit(run.id_of("celadon"), 1.0)
	check(run.items[run.id_of("celadon")].condition < 0.6 and run.items[run.id_of("goldbar")].condition == 1.0, "청자는 깨지고 금괴는 멀쩡함, 약한 충격은 무시")
	run.worker_queue = [run.id_of("goldbar")]
	run.advance(3.9)
	check(run.items[run.id_of("goldbar")].loc == RunController.Loc.WORLD, "직원 상차 4초 전")
	run.advance(0.2)
	check(run.items[run.id_of("goldbar")].loc == RunController.Loc.CARGO, "4초에 상차")
	run.remaining_us = 4_000_000
	run.worker_queue = [run.id_of("celadon")]
	run.advance(10)
	check(run.items[run.id_of("celadon")].loc == RunController.Loc.WORLD and run.settle_count == 1, "마감과 동시에 끝난 상차는 불인정")


## 실제 3D 현장에서 모든 물건을 눈으로 보고 잡을 수 있는지 물리 광선으로 확인한다.
func reach_in_scene() -> void:
	for key in Catalog.sites():
		var missed := []
		var total := 0
		for s in 3:
			var lot := LotGenerator.make_lot(key, 500 + s)
			var layout := SiteLayout.build(key, lot.seed)
			var run := RunController.new(cfg, LotGenerator.contents(lot), layout.containers, 0)
			var site := Site.create(key)
			add_child(site)
			site.setup(run, layout)
			await get_tree().physics_frame
			# 여는 곳은 먼저 보이는지 확인하고 연다.
			run.start()
			var cells: Dictionary = layout.walkable() if key != "arcade" else {}
			if key == "arcade":
				for x in range(-24, 25):
					for z in range(-77, 9):
						cells[Vector2i(x, z)] = true
			for id in layout.containers:
				total += 1
				var c: Dictionary = layout.containers[id]
				if not _seen(site, cells, site.containers[id], c.pos + Vector3.UP * minf(c.size.y * 0.6, 1.2)):
					missed.append(id)
				run.opened[id] = true
				var out := run.items.keys().filter(func(i): return run.items[i].container == id)
				for i in out:
					run._move(i, RunController.Loc.WORLD)
				run.container_opened.emit(id, out)
			await get_tree().physics_frame
			await get_tree().physics_frame
			for id in site.bodies:
				total += 1
				if not _seen(site, cells, site.bodies[id], site.bodies[id].global_position):
					missed.append(run.items[id].key + str(site.bodies[id].global_position))
			site.queue_free()
			await get_tree().physics_frame
		check(missed.is_empty(), "%s: 3개 시드, 대상 %d개 모두 잡을 수 있음 %s" % [key, total, missed.slice(0, 3) if missed else ""])


func _seen(site: Site, cells: Dictionary, body: Object, at: Vector3) -> bool:
	var space := site.get_world_3d().direct_space_state
	for c in cells:
		var eye := Vector3(c.x * SiteLayout.CELL, 1.62, c.y * SiteLayout.CELL)
		if eye.distance_to(at) < 2.2:
			var free := PhysicsPointQueryParameters3D.new()
			free.position = eye - Vector3.UP * 0.6
			if not space.intersect_point(free, 1).is_empty():
				continue
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + (at - eye) * 1.05, Site.L_WORLD | Site.L_LOOT))
			if hit and hit.collider == body:
				return true
	return false
