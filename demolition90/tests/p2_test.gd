extends Node
## 저장·경제·경매·현장 배치 검수 (T08~T13, T17~T19). 저장 슬롯 9를 쓰고 끝나면 지운다.
## 실행: godot --headless --fixed-fps 60 --path . res://tests/p2_test.tscn [-- rules | sites | scene]

var SLOT := 9

var cfg: RunConfig
var fails := 0


func _ready() -> void:
	cfg = RunConfig.load_default()
	seed(90)
	var rules := [t08, t10, t11, t12, stages, old_save, t13, t17, t19, repair_and_fakes, cargo_and_damage]
	var sites := [t18, stage_goals, layouts]
	var part := "".join(OS.get_cmdline_user_args())
	if part:
		SLOT = {"rules": 9, "sites": 6, "scene": 5}[part]
	for test in ({"rules": rules, "sites": sites, "scene": [reach_in_scene]}.get(part, rules + sites + [reach_in_scene])):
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
	check(p.d.lots.size() == 1 and lot.site == "arcade" and lot.kind == "main" and lot.goal > 0, "첫 메인 현장은 은하오락실, 목표 %s" % GameText.short(lot.goal))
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
	check(p.d.active.lot == lot and p.d.lots.is_empty(), "낙찰 매물이 준비 단계로 이동")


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
	var p := fresh(0)
	check(p.jobs().size() == 1 and p.take_job("job_house") and not p.take_job("job_house"), "돈이 없어도 작은 의뢰")
	check(p.d.active.price == 0 and p.cash() == 0 and p.run_config().run_seconds == 90.0, "비용 없음, 같은 90초")
	check(LotGenerator.contents(p.d.active.lot).filter(func(i): return i.container == "").size() >= 3, "바로 주울 물건 있음")
	p.settle([inst("f/1", "celadon", 950000)])
	check(p.d.stage == 0 and p.d.last_run.kind == "job" and not p.d.last_run.passed, "의뢰로는 메인 현장이 넘어가지 않음")
	check(p.sell(p.storage_ids()[0]) and p.cash() > 0 and p.d.lots[0].site == "arcade", "판 돈으로 메인 경매 복귀")
	check(p.take_job("job_house"), "의뢰는 횟수 제한 없음")


## 메인 현장: 패찰 후 재도전, 미달 재도전, 통과, 재등장 금지
func stages() -> void:
	var p := fresh(5_000_000_000)
	var lot: Dictionary = p.d.lots[0]
	p.lose_lot(lot)
	check(p.d.lots.is_empty(), "진 날에는 다시 입찰할 수 없음")
	p.skip_day()
	check(p.d.lots[0] == lot, "다음 날 같은 건물로 재도전")
	p.win_lot(lot, 700000)
	p.begin_run()
	var got := int(lot.goal * 0.4)
	p.settle([inst("g/1", "crt", got)])
	var again: Dictionary = p.d.lots[0]
	check(p.d.stage == 0 and again.retry == 1 and again.site == "arcade" and again.goal <= lot.goal - got, "목표 미달이면 남은 금액만 재도전")
	check(again.seed != lot.seed and LotGenerator.contents(again).all(func(i): return i.key != ""), "재도전은 배치가 바뀜")
	var cash := p.cash()
	check(not p.win_lot(again, 0) and p.take_retry() and p.cash() == cash, "재도전은 경매 없이 무료")
	p.begin_run()
	p.settle([inst("g/2", "crt", again.goal - 1)])
	check(p.d.stage == 0 and p.d.lots[0].retry == 2, "1원 모자라도 미달")
	p.take_retry()
	p.settle([inst("g/3", "crt", p.d.active.lot.goal)])
	check(p.d.stage == 1 and p.d.last_run.passed and p.d.lots[0].site == "country_house" and p.d.lots[0].retry == 0, "딱 맞추면 통과, 다음 현장 열림")
	var q := Profile.load_slot(cfg, SLOT)
	check(q.d.stage == 1 and q.d.lots == p.d.lots, "저장 후에도 진행 유지")
	var seen := {"arcade": true}
	var fair := true
	while not p.stage_site().is_empty():
		lot = p.d.lots[0]
		fair = fair and not seen.has(lot.site) and p.d.lots.size() == 1
		seen[lot.site] = true
		p.win_lot(lot, lot.start_price)
		var ids := p.settle([inst("s/%s" % lot.site, "crt", lot.goal)])
		p.sell(ids[0])
	check(fair and seen.size() == 16 and p.d.cleared.size() == 16, "16곳이 한 번씩만, 순서대로")
	check(p.d.lots.is_empty() and p.can_end(), "크루즈 통과 뒤 결말 가능")
	check(p.finish_story() and p.d.lots.size() == 4 and p.d.lots.all(func(l): return l.goal == 0 and l.kind == ""), "결말 뒤 무한 경매에는 16곳이 다시 나옴")


## 모든 현장의 목표가 금고 없이도 가능한지, 재도전도 가능한지 본다.
func stage_goals() -> void:
	var bad := []
	var lot := {}
	for site in Catalog.stages():
		for s in 15:
			lot = LotGenerator.make_stage(site.key, s + 1, cfg, [])
			for n in 4:
				var sum := 0
				for it in LotGenerator.contents(lot):
					if it.container not in ["safe", "secret"]:
						sum += roundi(it.value * it.condition)
				if sum < lot.goal:
					bad.append([site.key, s, n, sum, lot.goal])
				lot = LotGenerator.make_retry(lot, 100 * s + n + 7, int(lot.goal * 0.5), cfg, [])
	check(bad.is_empty(), "16곳×15시드×재도전 3회 모두 금고 없이 목표 달성 가능 %s" % [bad.slice(0, 3)])


## 1.0.0-rc1 저장본에는 메인 현장 정보가 없다.
func old_save() -> void:
	var p := fresh(12_345_678)
	for key in ["stage", "cleared", "main_lot", "last_run", "grand"]:
		p.d.erase(key)
	p.d.lots = [LotGenerator.make_lot("diner", 5)]
	p.save()
	var q := Profile.load_slot(cfg, SLOT)
	check(q.cash() == 12_345_678 and q.d.stage == 0 and q.d.lots.size() == 1 and q.d.lots[0].site == "arcade", "이전 저장본은 돈을 유지하고 첫 현장부터")
	p.d.ending = true
	p.d.ending_day = 1
	p.save()
	q = Profile.load_slot(cfg, SLOT)
	check(q.stage_site().is_empty() and not q.can_end() and q.d.lots.size() == 4, "결말을 본 저장본은 무한 경매 유지")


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
	check(not p.can_end() and p.grand_ready() and not p.open_grand(), "전시만으로는 결말이 나오지 않음")
	p.d.stage = 16
	check(p.can_end() and p.finish_story() and not p.finish_story() and p.d.grand, "모두 통과하면 결말은 한 번, 특별 전시 포함")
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
