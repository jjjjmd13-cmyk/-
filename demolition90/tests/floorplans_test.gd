extends Node
## godot --headless --path demolition90 res://tests/floorplans_test.tscn
## 벽 배치, 문을 열기 전후의 동선과 구버전 매물 호환성 검사.

var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func can_approach(cells: Dictionary, pos: Vector3, meters: float) -> bool:
	for cell in cells:
		if Vector2(cell.x * SiteLayout.CELL - pos.x, cell.y * SiteLayout.CELL - pos.z).length() < meters:
			return true
	return false


func _ready() -> void:
	var structures := {}
	var gate_count := 0
	for key in Catalog.sites():
		var lot := LotGenerator.make_lot(key, 77)
		var layout := SiteLayout.for_lot(lot)
		var previous := lot.duplicate(true)
		previous.erase("plan_version")
		var old := SiteLayout.for_lot(previous)
		check(old.plan.is_empty(), key + " 이전 매물")
		check(var_to_str(old.slots) == var_to_str(SiteLayout.build(key, 77, 0).slots), key + " 이전 배치")
		if key == "arcade":
			check(layout.plan.is_empty() and layout.slots == old.slots, "은하오락실 연습 배치")
			continue
		check(not layout.plan.is_empty(), key + " 도면 누락")
		var signature := JSON.stringify(layout.plan.walls)
		check(not structures.has(signature), key + " 벽 구조 중복")
		structures[signature] = key
		check(layout.plan.gates.size() > 0, key + " 출입문")
		gate_count += layout.plan.gates.size()
		check(layout.plan.gates.filter(func(g): return bool(g[6])).size() == 1, key + " 잠금문 개수")
		check(layout.containers.has("safe") and layout.containers.has("secret"), key + " 금고와 가벽")
		for test_seed in [1, 77, 502]:
			var sample := SiteLayout.build(key, test_seed)
			var opened := sample.walkable()
			var closed := sample.walkable(false)
			check(opened.size() > closed.size() + 12, key + " 잠긴 방이 분리되지 않음")
			var safe_pos: Vector3 = sample.containers.safe.pos
			check(can_approach(opened, safe_pos + Vector3.FORWARD, 0.95), key + " 금고 앞 공간")
			for gate in sample.plan.gates:
				var center := Vector3(gate[0], 0, -gate[1])
				if gate[6]:
					check(can_approach(closed, center, 1.2), key + " 잠금문까지 접근 불가")
				check(can_approach(opened, center, 0.35), key + " 통과 불가 " + gate[4])
			for spot in sample.slots:
				if spot.big:
					check(sample._is_clear(spot.pos), key + " 큰 짐 자리 " + str(spot.pos))
	check(structures.size() == 19, "전용 도면 개수")
	print("plans ", structures.size(), " entrances ", gate_count, " failures ", failures)
	get_tree().quit(0 if failures == 0 else 1)
