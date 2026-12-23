class_name SiteLayout
extends RefCounted
## 시드로 현장 구조를 정하는 순수 데이터. 같은 현장과 시드는 항상 같은 배치다.
## 공통 좌표: 입구 z=0, 안쪽 -z, 건물 폭 x -5~5, 출입구 x 0.3~3.3, 차량은 모든 현장에서 같은 자리.
## 신규 매물은 현장별 도면을 사용한다. 기존 매물은 예전 생성 순서를 그대로 재현한다.

const H := 3.2
const SPAWN := Vector3(1.8, 0, 1.6)
const CELL := 0.2

## 소품: 크기, 윗면에 물건을 놓을 자리
const PROPS := {
	table = [Vector3(1.2, 0.75, 0.8)], shelf = [Vector3(1.2, 1.0, 0.45)], rack = [Vector3(1.6, 1.05, 0.5)],
	bed = [Vector3(1.2, 0.5, 1.9)], desk = [Vector3(1.1, 0.72, 0.6)], pcdesk = [Vector3(1.4, 0.74, 0.7)],
	washer = [Vector3(0.8, 0.95, 0.75)], case = [Vector3(1.3, 0.95, 0.6)], counter = [Vector3(1.7, 0.95, 0.6)],
	gtable = [Vector3(1.7, 0.8, 1.0)], slots = [Vector3(0.8, 0.9, 0.6)], sofa = [Vector3(1.6, 0.45, 0.75)],
	pedestal = [Vector3(0.6, 1.0, 0.6)], bookshelf = [Vector3(1.4, 1.1, 0.4)], tv = [Vector3(1.2, 0.6, 0.45)],
	crate = [Vector3(0.7, 0.55, 0.6)],
}

const PLAN_VERSION := 1
static var _plans := {}
var plan := {}
var site: Dictionary
var walls: Array = []  # { size, pos, mat }
var props: Array = []  # { kind, pos, yaw, size }
var slots: Array = []  # { pos, yaw, big, container, prize }
var containers := {}  # 이름 -> { kind, seconds, pos, yaw, size, clue }
var lamps: Array = []
var depth := 12.0
var back_z := -12.0
var has_windows := true

var _rng := RandomNumberGenerator.new()


## 이미 길 찾기를 마친 배치의 시도 번호. 같은 배치를 다시 만들 때 검사를 건너뛴다.
static var _known := {}


static func for_lot(lot: Dictionary) -> SiteLayout:
	return build(lot.site, lot.seed, int(lot.get("plan_version", 0)))


static func build(site_key: String, seed_value: int, version := PLAN_VERSION) -> SiteLayout:
	if version == PLAN_VERSION and site_key != "arcade":
		if _plans.is_empty():
			_plans = JSON.parse_string(FileAccess.get_file_as_string("res://data/floorplans.json"))
		var current := SiteLayout.new()
		current.plan = _plans[site_key]
		current.site = Catalog.sites()[site_key]
		current.depth = current.site.depth
		current._rng.seed = hash("%s/%d" % [site_key, seed_value])
		current._shell()
		current._build_plan()
		return current

	var id := "%s/%d" % [site_key, seed_value]
	if _known.has(id):
		return _attempt(site_key, seed_value + _known[id] * 7_000_003)
	var layout: SiteLayout
	for attempt in 12:
		_known[id] = attempt
		layout = _attempt(site_key, seed_value + attempt * 7_000_003)
		if site_key == "arcade" or layout.unreachable().is_empty():
			break
	return layout


static func _attempt(site_key: String, seed_value: int) -> SiteLayout:
	var layout := SiteLayout.new()
	layout.site = Catalog.sites()[site_key]
	layout._rng.seed = hash("%s/%d" % [site_key, seed_value])
	layout.depth = layout.site.depth
	match layout.site.template:
		"arcade":
			layout._arcade()
		"hall":
			layout._shell()
			layout._hall()
		"rooms":
			layout._shell()
			layout._rooms()
		"house":
			layout._shell()
			layout._house()
	if site_key != "arcade":
		layout.slots = layout.slots.filter(func(s): return not s.big or layout._is_clear(s.pos))
	return layout


## 큰 짐이 벽이나 다른 가구 속에 묻히지 않는 자리인지 확인한다.
func _is_clear(pos: Vector3) -> bool:
	var boxes := []
	for w in walls:
		if w.pos.y - w.size.y / 2 < 1.0:
			boxes.append([w.pos, w.size])
	for p in props:
		boxes.append([p.pos, footprint(p.size, p.yaw)])
	for c in containers.values():
		boxes.append([c.pos, footprint(c.size, c.yaw)])
	return boxes.all(func(b): return absf(pos.x - b[0].x) > b[1].x / 2 + 0.28 or absf(pos.z - b[0].z) > b[1].z / 2 + 0.28)


# --- 은하오락실 (고정 구조, 모델은 EunhaArt) ---------------------------------

func _arcade() -> void:
	depth = 15.6
	containers = {
		register = {kind = "drawer", seconds = 1.0, pos = Vector3(-3.0, 0.96, -1.65), yaw = 0.0, size = Vector3(0.58, 0.5, 0.48), clue = "clue_drawer"},
		safe = {kind = "safe", seconds = 8.0, pos = Vector3(3.25, 0.75, -12.55), yaw = 0.0, size = Vector3(0.95, 0.9, 0.78), clue = "clue_safe"},
	}
	# 시드 0의 물건 순서와 맞춘 자리
	for s in [
		[Vector3(-1.85, 0.96, -1.55), 0, false, ""], [Vector3(-2.45, 0.96, -1.3), 0, false, ""],
		[Vector3(-4.55, 0.0, -2.7), PI / 2, true, ""], [Vector3(4.2, 0.6, -1.5), 0, false, ""],
		[Vector3(4.2, 0.6, -1.95), PI / 2, false, ""], [Vector3(4.2, 0.6, -2.35), 0, false, ""],
		[Vector3(-4.45, 0.6, -11.4), 0, false, ""], [Vector3(4.55, 1.0, -14.6), 0, false, ""],
		[Vector3(4.2, 0.0, -10.9), -PI / 2, true, ""], [Vector3(-3.0, 0.99, -1.30), 0, false, "register"],
		[Vector3(3.25, 1.07, -12.72), 0, false, "safe"],
	]:
		slots.append({pos = s[0], yaw = float(s[1]), big = s[2], container = s[3], prize = s[3] == "safe"})


# --- 공통 외벽 ---------------------------------------------------------------

func _wall(x0: float, x1: float, z0: float, z1: float, y0 := 0.0, y1 := H, mat := "wall") -> void:
	walls.append({size = Vector3(x1 - x0, y1 - y0, absf(z1 - z0)), pos = Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), mat = mat})


func _shell() -> void:
	_wall(-5, 0.3, -0.1, 0.1)
	_wall(3.3, 5, -0.1, 0.1)
	_wall(0.3, 3.3, -0.1, 0.1, 2.6, H)
	_wall(4.9, 5.1, -depth, 0)
	_wall(-5, 5, -depth - 0.1, -depth + 0.1)
	# 왼쪽 창벽: 창 두 곳은 열려 있어 짐을 던질 수 있다.
	_wall(-5.1, -4.9, -depth, 0, 0, 0.9)
	if plan.get("deck", false):
		return
	_wall(-5.1, -4.9, -depth, 0, 2.8, H)
	var bays := int(depth / 3.0)
	var open_bay := _rng.randi_range(1, bays - 1)
	for i in bays + 1:
		_wall(-5.12, -4.88, -depth * i / bays - 0.25, -depth * i / bays + 0.25, 0.9, 2.8, "frame")
	for i in bays:
		if i != 0 and i != open_bay:
			_wall(-5.02, -4.98, -depth * (i + 1) / bays + 0.25, -depth * i / bays - 0.25, 0.9, 2.8, "glass")


## 도면의 두 번째 축은 입구에서 안쪽으로 잰 거리(m), 방향은 90도 단위다.
func _build_plan() -> void:
	for w in plan.walls:
		if w[0] == w[2]:
			_wall(w[0] - 0.08, w[0] + 0.08, -w[1], -w[3], 0.0, w[4])
		else:
			_wall(minf(w[0], w[2]), maxf(w[0], w[2]), -w[1] - 0.08, -w[1] + 0.08, 0.0, w[4])
	for g in plan.gates:
		var span := footprint(Vector3(g[3], 0, 0.16), g[2] * PI / 2) * 0.5
		_wall(g[0] - span.x, g[0] + span.x, -g[1] - span.z, -g[1] + span.z, 2.2)
		if g[6]:
			_locked_door("store", Vector3(g[0], 0, -g[1]), g[2] * PI / 2, g[3])
	back_z = -plan.safe[1] + 0.55
	_safe(plan.safe[0], back_z)
	_niche(Vector3(plan.secret[0], 0, -plan.secret[1]), 0.0)
	for f in plan.props:
		var kinds: PackedStringArray = f[0].split("/")
		var kind := kinds[_rng.randi_range(0, kinds.size() - 1)]
		_prop(kind, Vector3(f[1], 0, -f[2]), f[3] * PI / 2, f.size() > 4 and bool(f[4]))
	# 통로와 문을 비운 큰 짐 전용 자리. 실제 배정은 LotGenerator에서 시드로 결정한다.
	for point in plan.freight:
		slots.append({pos = Vector3(point[0], 0, -point[1]), yaw = point[2] * PI / 2, big = true, container = "", prize = false})
	for light in plan.lamps:
		lamps.append(Vector3(light[0], H, -light[1]))


## z 위치의 가로 벽. doors: [[x0, x1], ...]
func _cross_wall(z: float, x0: float, x1: float, doors: Array) -> void:
	var x := x0
	for d in doors:
		_wall(x, d[0], z - 0.08, z + 0.08)
		_wall(d[0], d[1], z - 0.08, z + 0.08, 2.2, H)
		x = d[1]
	_wall(x, x1, z - 0.08, z + 0.08)


## x 위치의 세로 벽. doors: [[z_front, z_back], ...] 앞에서 뒤로
func _long_wall(x: float, z0: float, z1: float, doors: Array) -> void:
	var z := z0
	for d in doors:
		_wall(x - 0.08, x + 0.08, d[0], z)
		_wall(x - 0.08, x + 0.08, d[1], d[0], 2.2, H)
		z = d[1]
	_wall(x - 0.08, x + 0.08, z1, z)


# --- 구조 세 가지 --------------------------------------------------------------

func _hall() -> void:
	back_z = -(depth - 3.8)
	_cross_wall(back_z, -5, 5, [[1.1, 2.5]])
	_long_wall(0.4, back_z, -depth, [[back_z - 1.2, back_z - 2.3]])
	_locked_door("storeroom", Vector3(0.4, 0, back_z - 1.75), PI / 2, 1.1)
	var rows := int((-back_z - 3.4) / 1.9)
	_prop("counter", Vector3(-2.8, 0, -1.7), 0.0)
	for i in rows:
		var z := -3.5 - i * 1.9
		for x in [-4.1, -1.7]:
			_prop(_kind(), Vector3(x, 0, z), PI / 2 if x < -4 else 0.0)
		_prop(_kind(), Vector3(4.35, 0, z), -PI / 2)
	_back_room(3.25, back_z)
	_prop("shelf", Vector3(-4.3, 0, -depth + 0.6), 0.0, true)
	_prop("crate", Vector3(-2.2, 0, -depth + 0.7), 0.0, true)
	_niche(Vector3(-1.0, 0, -depth + 0.42), 0.0)
	_lamps([Vector3(1.8, H, -3), Vector3(-2.5, H, -5), Vector3(1.8, H, back_z + 2.2), Vector3(2.8, H, back_z - 1.9), Vector3(-2.5, H, back_z - 1.9)])


func _rooms() -> void:
	back_z = -(depth - 3.8)
	_cross_wall(back_z, -5, 5, [[1.1, 2.5]])
	var span := -back_z / 2
	var locked := _rng.randi_range(0, 1)
	_long_wall(0.6, 0, back_z, [[-span + 2.4, -span + 1.3], [back_z + 2.4, back_z + 1.3]])
	_cross_wall(-span, -5, 0.6, [])
	for i in 2:
		var top := -span * i
		if i == locked:
			_locked_door("room%d" % (i + 1), Vector3(0.6, 0, top - span + 1.85), PI / 2, 1.1)
		_prop(site.props[0], Vector3(-4.2, 0, top - 1.3), 0.0)
		_prop(_kind(), Vector3(-2.2, 0, top - 0.6), 0.0, i == locked)
		_prop(_kind(), Vector3(-3.4, 0, top - span + 0.6), PI, i == locked)
		_chest("drawer%d" % (i + 1), Vector3(-0.7, 0, top - 0.45), 0.0)
	_prop(_kind(), Vector3(4.4, 0, -3.2), -PI / 2)
	_prop(_kind(), Vector3(4.4, 0, back_z + 2.0), -PI / 2)
	_back_room(3.25, back_z)
	_long_wall(-1.2, back_z, -depth, [])
	_niche(Vector3(-0.4, 0, -depth + 0.42), 0.0)
	_lamps([Vector3(1.8, H, -2.5), Vector3(-2.3, H, -span / 2), Vector3(-2.3, H, -span * 1.5), Vector3(1.8, H, back_z + 2.2), Vector3(2.4, H, back_z - 1.9)])


func _house() -> void:
	back_z = -(depth * 0.55)
	_cross_wall(back_z, -5, 5, [[-3.4, -2.2], [1.1, 2.5]])
	_long_wall(-0.6, back_z, -depth, [])
	_locked_door("bedroom", Vector3(-2.8, 0, back_z), 0.0, 1.2)
	_prop(_kind(), Vector3(-2.6, 0, -2.6), 0.0)
	_prop(_kind(), Vector3(-4.3, 0, -1.4), PI / 2)
	_prop(_kind(), Vector3(4.35, 0, -2.2), -PI / 2)
	_prop(_kind(), Vector3(4.35, 0, back_z + 1.4), -PI / 2)
	_prop(_kind(), Vector3(-0.6, 0, back_z + 0.5), PI)
	_chest("drawer1", Vector3(-4.2, 0, back_z + 0.5), PI)
	_back_room(3.25, back_z)
	_prop(site.props[0], Vector3(-4.2, 0, -depth + 0.7), 0.0, true)
	_prop(_kind(), Vector3(-1.3, 0, back_z - 1.6), -PI / 2, true)
	_niche(Vector3(-2.2, 0, -depth + 0.42), 0.0)
	_lamps([Vector3(1.8, H, -2.5), Vector3(-2.6, H, -3), Vector3(2.2, H, back_z - 2), Vector3(-2.6, H, back_z - 2)])


## 금고방. 금고는 문 옆 벽에 붙어 있어 열면서 출구를 볼 수 있다.
func _safe(x: float, wall_z: float) -> void:
	containers.safe = {kind = "safe", seconds = [8.0, 8.0, 10.0, 12.0, 15.0][site.tier], pos = Vector3(x, 0.75, wall_z - 0.55), yaw = 0.0, size = Vector3(0.95, 0.9, 0.78), clue = "clue_safe"}
	slots.append({pos = Vector3(x, 1.07, wall_z - 0.72), yaw = 0.0, big = false, container = "safe", prize = true})


func _back_room(x: float, wall_z: float) -> void:
	_safe(x, wall_z)
	_prop(_kind(), Vector3(4.3, 0, -depth + 0.55), 0.0, true)
	if depth + wall_z > 3.5:
		_chest("desk", Vector3(2.5, 0, -depth + 0.45), 0.0)


func _kind() -> String:
	return site.props[_rng.randi_range(0, site.props.size() - 1)] if site.props else "table"


func _lamps(at: Array) -> void:
	lamps = at


## 회전한 뒤의 바닥 크기
static func footprint(size: Vector3, yaw: float) -> Vector3:
	return Vector3(size.z, size.y, size.x) if absf(sin(yaw)) > 0.5 else size


func _prop(kind: String, pos: Vector3, yaw: float, prize := false) -> void:
	if kind == "chest":
		_chest("chest%d" % containers.size(), pos, yaw)
		return
	var size: Vector3 = PROPS[kind][0]
	props.append({kind = kind, pos = pos, yaw = yaw, size = size})
	var side := Basis(Vector3.UP, yaw).x
	var many := size.x > 1.1
	for s in ([-0.3, 0.3] if many else [0.0]):
		slots.append({pos = pos + side * s * size.x * 0.8 + Vector3.UP * size.y, yaw = yaw, big = false, container = "", prize = prize})
	# 큰 짐은 바닥의 소품 옆이 아니라 앞에 놓아 길을 막지 않게 충돌이 없는 자리로 둔다.
	if plan.is_empty() and kind in ["table", "bed", "case", "washer", "pcdesk", "sofa", "gtable", "pedestal", "bookshelf", "rack"] and _rng.randf() < 0.45:
		slots.append({pos = pos + Basis(Vector3.UP, yaw).z * (size.z / 2 + 0.35), yaw = yaw, big = true, container = "", prize = prize})


func _chest(id: String, pos: Vector3, yaw: float) -> void:
	containers[id] = {kind = "drawer", seconds = 1.0, pos = pos, yaw = yaw, size = Vector3(0.8, 0.85, 0.5), clue = "clue_drawer"}
	slots.append({pos = pos + Vector3.UP * 0.62 + Basis(Vector3.UP, yaw).z * 0.12, yaw = yaw, big = false, container = id, prize = false})


## 벽처럼 보이는 가벽 안의 비밀 공간
func _niche(pos: Vector3, yaw: float) -> void:
	containers.secret = {kind = "secret", seconds = 10.0, pos = pos, yaw = yaw, size = Vector3(1.0, 2.2, 0.64), clue = "clue_secret"}
	slots.append({pos = pos + Vector3(0, 0.95, 0.1), yaw = yaw, big = false, container = "secret", prize = true})


func _locked_door(id: String, pos: Vector3, yaw: float, width: float) -> void:
	containers["door_" + id] = {kind = "door", seconds = 3.0, pos = pos, yaw = yaw, size = Vector3(width, 2.2, 0.12), clue = "clue_door"}


## 현장 규칙이 배치와 같은 시드에서 갈라져 나온 무작위를 쓰게 한다.
func seed_of() -> int:
	return _rng.seed


# --- 막힘 검사 ----------------------------------------------------------------

## 걸어가서 닿을 수 없는 물건 자리. 잠긴 문은 열 수 있으므로 통과로 본다.
func unreachable() -> Array:
	var seen := walkable()
	return slots.filter(func(s):
		for c in seen:
			if Vector2(c.x * CELL - s.pos.x, c.y * CELL - s.pos.z).length() < 1.35:
				return false
		return true)


## 출발점에서 걸어갈 수 있는 칸 (CELL 간격)
func walkable(doors_open := true) -> Dictionary:
	var blocked := {}
	var boxes := []
	for w in walls:
		if w.pos.y - w.size.y / 2 < 1.7:
			boxes.append([w.pos, w.size])
	for p in props:
		boxes.append([p.pos, footprint(p.size, p.yaw)])
	for c in containers.values():
		if c.kind != "door" or not doors_open:
			boxes.append([c.pos, footprint(c.size, c.yaw)])
		if c.kind == "safe" and not plan.is_empty():
			boxes.append([c.pos + Vector3(0.05, 0, 0.05), Vector3(1.3, 0.75, 0.75)])
	for b in boxes:
		var half: Vector3 = b[1] / 2 + Vector3.ONE * 0.3
		for x in range(ceili((b[0].x - half.x) / CELL), floori((b[0].x + half.x) / CELL) + 1):
			for z in range(ceili((b[0].z - half.z) / CELL), floori((b[0].z + half.z) / CELL) + 1):
				blocked[Vector2i(x, z)] = true
	var start := Vector2i(roundi(SPAWN.x / CELL), roundi(SPAWN.z / CELL))
	var seen := {start: true}
	var queue: Array[Vector2i] = [start]
	while queue:
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if not seen.has(n) and not blocked.has(n) and absf(n.x * CELL) < 4.9 and n.y * CELL < 2.0 and n.y * CELL > -depth:
				seen[n] = true
				queue.append(n)
	return seen
