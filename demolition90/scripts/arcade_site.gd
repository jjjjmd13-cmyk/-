class_name ArcadeSite
extends Node3D
## 은하오락실 회색 상자. 모든 형태는 임시 도형이다. 입구가 z=0, 안쪽이 -z.
## 금고 앞(SAFE_STAND)에서 적재 구역 앞쪽 경계까지 직선 17m.

const L_WORLD := 1
const L_PROP := 2
const L_LOOT := 4

const SPAWN := Vector3(1.8, 0, 1.6)
const SAFE_STAND := Vector3(2.2, 0, -14.2)
const VAN_ZONE := Rect2(0.5, 2.8, 2.6, 1.2)  # x, z
const VAN_MARK := Vector3(1.8, 1.7, 4.2)
const H := 3.2

## 숨겨진 물건이 들어 있는 곳
const CONTENTS := {coins = "register", rare_pack = "safe"}
const PLACES := {
	cartridge = Vector3(-1.85, 0.985, -1.55),
	manual = Vector3(-2.45, 0.975, -1.3),
	neon_sign = Vector3(-4.55, 0.31, -2.7),
	handheld = Vector3(4.2, 0.64, -1.5),
	poster = Vector3(4.2, 0.645, -1.95),
	joystick = Vector3(4.2, 0.68, -2.35),
	board = Vector3(-4.45, 0.63, -11.4),
	trophy = Vector3(4.55, 1.15, -14.6),
	crt = Vector3(4.2, 0.26, -10.9),
	coins = Vector3(-3.0, 1.0, -1.2),
	rare_pack = Vector3(3.25, 1.13, -12.85),
}

var bodies := {}  # item id -> LootBody
var containers := {}  # name -> StaticBody3D
var stools: Array[RigidBody3D] = []

var _run: RunController
var _mats := {}
var _fall: Array[Node3D] = []
var _lamps: Array[OmniLight3D] = []
var _dust: Array[CPUParticles3D] = []
var _cracks := Node3D.new()
var _beacon := OmniLight3D.new()
var _beacon_mat: StandardMaterial3D
var _safe_door := Node3D.new()
var _drawer: Node3D
var _zone_mat: StandardMaterial3D
var _stage := 0
var _time := 0.0


func setup(run: RunController) -> void:
	_run = run
	_build_shell()
	_build_furniture()
	_build_office()
	_build_outside()
	_build_effects()
	for id in run.items:
		if run.items[id].loc == RunController.Loc.WORLD:
			spawn_item(id, Transform3D(_place_basis(run.items[id].key), PLACES[run.items[id].key]), true)
		elif run.items[id].loc == RunController.Loc.CARGO:
			_show_cargo(id)
	run.item_moved.connect(_on_item_moved)
	run.container_opened.connect(_on_container_opened)


func _place_basis(key: String) -> Basis:
	return Basis(Vector3.UP, PI / 2) if key in ["neon_sign", "poster"] else Basis.IDENTITY


# --- 물건 ------------------------------------------------------------------

func spawn_item(id: String, xform: Transform3D, resting := false) -> LootBody:
	var body := LootBody.new()
	add_child(body)
	body.setup(id, _run.items[id].def)
	body.global_transform = xform
	body.freeze = resting
	bodies[id] = body
	return body


func _on_item_moved(id: String, from: RunController.Loc, to: RunController.Loc) -> void:
	if from == RunController.Loc.WORLD and bodies.has(id):
		bodies[id].queue_free()
		bodies.erase(id)
	if to == RunController.Loc.CARGO:
		_show_cargo(id)


func _show_cargo(id: String) -> void:
	var n := _run.ids_at(RunController.Loc.CARGO).size() - 1
	var def: ItemDef = _run.items[id].def
	var mesh := LootBody.make_mesh(def)
	add_child(mesh)
	if def.two_handed:
		mesh.position = Vector3(1.8, 0.62 + def.size.y / 2, 6.4 - n * 0.1)
	else:
		mesh.position = Vector3(1.15 + (n % 5) * 0.32, 0.68, 4.75 + (n / 5) * 0.3)


func _on_container_opened(container: String, ids: Array) -> void:
	if container == "safe":
		_safe_door.create_tween().tween_property(_safe_door, "rotation:y", deg_to_rad(-115), 0.25)
		containers.safe.get_node("closed").set_deferred("disabled", true)
		for part in ["back", "base"]:
			containers.safe.get_node(part).set_deferred("disabled", false)
	else:
		_drawer.create_tween().tween_property(_drawer, "position:z", _drawer.position.z + 0.2, 0.15)
	for id in ids:
		spawn_item(id, Transform3D(Basis.IDENTITY, PLACES[_run.items[id].key]), true)


# --- 위치 질문 --------------------------------------------------------------

func in_van_zone(p: Vector3) -> bool:
	return VAN_ZONE.has_point(Vector2(p.x, p.z))


## 적재 구역 경계까지의 수평 거리
func van_distance(p: Vector3) -> float:
	var flat := Vector2(p.x, p.z)
	return flat.distance_to(flat.clamp(VAN_ZONE.position, VAN_ZONE.end))


# --- 경고 단계 ---------------------------------------------------------------

func apply_stage(stage: int) -> void:
	for passed in range(_stage + 1, stage + 1):
		match passed:
			1:
				for d in _dust:
					d.emitting = true
			2:
				_cracks.visible = true
			3:
				_beacon.visible = true
				_beacon_mat.emission_enabled = true
			4:
				_drop_debris()
	_stage = stage


func stop_effects() -> void:
	_stage = 0
	_beacon.visible = false
	for d in _dust:
		d.emitting = false


## 정해 둔 위치에만 떨어진다. 중앙 귀환로(x 1.1~2.5)는 비우고 플레이어를 막지 않는다.
func _drop_debris() -> void:
	for p in [Vector3(-2.2, 0, -3.4), Vector3(-1.6, 0, -6.5), Vector3(-2.4, 0, -9.5), Vector3(4.0, 0, -14.9)]:
		for i in 3:
			var piece := RigidBody3D.new()
			piece.collision_layer = 0
			piece.collision_mask = L_WORLD
			var size := Vector3(0.5 - i * 0.1, 0.12, 0.4)
			piece.add_child(_mesh(size, _mat("concrete")))
			piece.add_child(_shape(size))
			add_child(piece)
			piece.position = p + Vector3(i * 0.35 - 0.35, H - 0.3, (i % 2) * 0.4)
			piece.rotation = Vector3(0.3 * i, i, 0.2)


func collapse() -> void:
	stop_effects()
	for lamp in _lamps:
		lamp.visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for node in _fall:
		var tw := node.create_tween().set_parallel()
		var wait := rng.randf_range(0.2, 1.2)
		tw.tween_property(node, "position:y", node.position.y * 0.12 - 0.4, 1.0).set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "rotation", Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.6, 0.6)), 1.0).set_delay(wait)
	for i in 6:
		var cloud := _particles(Vector3(-4 + (i % 3) * 4, 0.6, -2 - (i / 3) * 7), 70, 3.0)
		cloud.direction = Vector3.UP
		cloud.gravity = Vector3(0, 0.4, 0)
		cloud.initial_velocity_max = 3.5
		cloud.scale_amount_min = 12
		cloud.scale_amount_max = 30
		cloud.explosiveness = 0.6
		cloud.one_shot = true
		cloud.emitting = true


func _process(delta: float) -> void:
	_time += delta
	var reduced := GameText.reduce_flash
	for i in _lamps.size():
		var energy := 1.0
		if _stage >= 2:
			energy = 0.6
			if i % 2 == 0 and not reduced:
				energy = 0.25 if fmod(_time * 2.3 + i, 1.7) < 0.12 else 0.75
		_lamps[i].light_energy = energy
	if _beacon.visible:
		_beacon.light_energy = 1.3 if reduced else 1.1 + 0.8 * sin(_time * 5.0)
	_zone_mat.emission_energy_multiplier = 2.0 if _stage >= 3 else 1.0


# --- 만들기 ----------------------------------------------------------------

func _build_shell() -> void:
	var wall := _mat("wall")
	# 바닥(실내 체크 타일)
	_solid(Vector3(10, 0.2, 15.6), Vector3(0, -0.1, -7.8), _checker(), false)
	# 앞벽: 출입구 x 0.3~3.3
	_solid(Vector3(5.3, H, 0.2), Vector3(-2.35, H / 2, 0), wall)
	_solid(Vector3(1.7, H, 0.2), Vector3(4.15, H / 2, 0), wall)
	_solid(Vector3(3.0, 0.6, 0.2), Vector3(1.8, 2.9, 0), wall)
	# 뒷벽: 사무실 문 x 1.1~2.5
	_solid(Vector3(6.1, H, 0.2), Vector3(-1.95, H / 2, -12), wall)
	_solid(Vector3(2.5, H, 0.2), Vector3(3.75, H / 2, -12), wall)
	_solid(Vector3(1.4, 1.0, 0.2), Vector3(1.8, 2.7, -12), wall)
	# 오른쪽 벽, 사무실 벽
	_solid(Vector3(0.2, H, 15.6), Vector3(5, H / 2, -7.8), wall)
	_solid(Vector3(0.2, H, 3.6), Vector3(0.6, H / 2, -13.8), wall)
	_solid(Vector3(4.6, H, 0.2), Vector3(2.8, H / 2, -15.6), wall)
	# 왼쪽 창벽: 첫째와 넷째 창은 열려 있어 짐을 던질 수 있다.
	_solid(Vector3(0.2, 0.9, 12), Vector3(-5, 0.45, -6), wall)
	_solid(Vector3(0.2, 0.4, 12), Vector3(-5, 3.0, -6), wall)
	for z in [-0.3, -3.2, -6.0, -8.9, -11.7]:
		_solid(Vector3(0.24, 1.9, 0.5), Vector3(-5, 1.85, z), _mat("frame"))
	for z in [-4.6, -7.45]:
		_solid(Vector3(0.04, 1.9, 2.4), Vector3(-5, 1.85, z), _mat("glass"))
	# 천장 조각과 형광등
	for i in 4:
		_solid(Vector3(10.2, 0.16, 3.95), Vector3(0, H + 0.08, -2 - i * 4.0), _mat("concrete"))
	for p in [Vector3(1.8, 0, -3), Vector3(1.8, 0, -7), Vector3(-2.4, 0, -9.5), Vector3(-2.4, 0, -4.5), Vector3(2.8, 0, -13.9)]:
		_fall.append(_deco(Vector3(1.5, 0.06, 0.16), p + Vector3(0, H - 0.35, 0), _mat("lamp")))
		var lamp := OmniLight3D.new()
		lamp.position = p + Vector3(0, H - 0.5, 0)
		lamp.light_color = Color(0.82, 0.92, 1.0)
		lamp.omni_range = 6.5
		add_child(lamp)
		_lamps.append(lamp)
	# 기둥
	for x in [-4.6, 4.6]:
		for z in [-3.2, -6.0, -9.7]:
			if x < 0 and z == -9.7:
				continue
			_solid(Vector3(0.45, H, 0.45), Vector3(x, H / 2, z), _mat("mint"))
			_fall.append(_deco(Vector3(0.47, 0.12, 0.47), Vector3(x, 2.3, z), _mat("yellow")))
	# 뒷벽의 대형 상호는 배경이다. 들고 갈 네온 간판과 구분한다.
	_deco(Vector3(3.6, 0.8, 0.06), Vector3(-1.7, 2.55, -11.87), _mat("paper"))
	_label("★ 은하오락실", Vector3(-1.7, 2.55, -11.83), 0, 110, Color(0.62, 0.12, 0.1))
	_label("사무실", Vector3(1.8, 2.45, -11.88), 0, 44, Color(0.1, 0.1, 0.1))
	for x in [1.02, 2.58]:
		_stripes(x, -11.88)


func _stripes(x: float, z: float) -> void:
	for i in 11:
		_deco(Vector3(0.14, 0.2, 0.03), Vector3(x, 0.1 + i * 0.2, z), _mat("yellow" if i % 2 == 0 else "black"))


func _build_furniture() -> void:
	# 계산대
	_solid(Vector3(2.4, 0.9, 0.9), Vector3(-2.6, 0.45, -1.55), _mat("wood"))
	_solid(Vector3(2.5, 0.06, 1.0), Vector3(-2.6, 0.93, -1.55), _mat("green"))
	# 금전등록기 (서랍 1초)
	var register := StaticBody3D.new()
	register.collision_layer = L_WORLD
	register.position = Vector3(-3.0, 0.96, -1.65)
	register.set_meta("container", "register")
	add_child(register)
	containers.register = register
	register.add_child(_offset(_mesh(Vector3(0.55, 0.22, 0.45), _mat("cream")), Vector3(0, 0.28, 0)))
	register.add_child(_offset(_mesh(Vector3(0.4, 0.14, 0.06), _mat("black")), Vector3(0, 0.45, -0.1)))
	_drawer = _offset(_mesh(Vector3(0.58, 0.16, 0.46), _mat("metal")), Vector3(0, 0.08, 0.01))
	register.add_child(_drawer)
	register.add_child(_offset(_shape(Vector3(0.58, 0.5, 0.48)), Vector3(0, 0.25, 0)))
	# 간판 받침, 상자
	_solid(Vector3(0.7, 0.6, 1.4), Vector3(4.25, 0.3, -1.95), _mat("wood"))
	_solid(Vector3(0.6, 0.6, 0.6), Vector3(-4.45, 0.3, -11.4), _mat("wood"))
	# 오락기와 의자
	for z in [-4.1, -5.0, -6.9, -7.8]:
		_cabinet(Vector3(-4.2, 0, z), PI / 2)
	for z in [-4.1, -5.0, -6.9, -7.8, -8.7]:
		_cabinet(Vector3(4.2, 0, z), -PI / 2)
	for x in [-3.3, -2.4, -1.2, -0.3]:
		_cabinet(Vector3(x, 0, -11.45), 0)
	for p in [Vector3(-3.1, 0, -4.1), Vector3(-3.0, 0, -5.1), Vector3(-3.1, 0, -7.0), Vector3(3.2, 0, -4.2), Vector3(3.1, 0, -6.9), Vector3(3.2, 0, -8.6), Vector3(-2.3, 0, -10.4), Vector3(-0.4, 0, -10.5)]:
		_stool(p)


## 정면이 +z를 보는 오락기
func _cabinet(pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
	var n := containers.size() + get_child_count()
	for part in [
		[Vector3(0.78, 0.85, 0.75), Vector3(0, 0.425, 0), "cream"],
		[Vector3(0.78, 0.1, 0.4), Vector3(0, 0.88, 0.32), "black"],
		[Vector3(0.78, 1.0, 0.4), Vector3(0, 1.3, -0.17), "cream"],
		[Vector3(0.78, 0.2, 0.6), Vector3(0, 1.75, -0.06), "purple"],
		[Vector3(0.8, 0.12, 0.76), Vector3(0, 0.6, 0), "purple"],
		[Vector3(0.05, 0.16, 0.05), Vector3(-0.2, 1.0, 0.32), "red"],
		[Vector3(0.25, 0.03, 0.12), Vector3(0.15, 0.94, 0.32), "blue"],
	]:
		body.add_child(_offset(_mesh(part[0], _mat(part[2])), part[1]))
	body.add_child(_offset(_mesh(Vector3(0.6, 0.5, 0.02), _mat("screen" if n % 3 else "screen_off")), Vector3(0, 1.32, 0.04)))
	body.add_child(_offset(_shape(Vector3(0.78, 1.85, 0.8)), Vector3(0, 0.925, 0.04)))


func _stool(pos: Vector3) -> void:
	var stool := RigidBody3D.new()
	stool.collision_layer = L_PROP
	stool.collision_mask = L_WORLD | L_PROP | 8
	stool.mass = 4.0
	stool.axis_lock_angular_x = true
	stool.axis_lock_angular_z = true
	stool.linear_damp = 3.0
	stool.position = pos
	var seat := CylinderMesh.new()
	seat.top_radius = 0.19
	seat.bottom_radius = 0.19
	seat.height = 0.1
	var seat_node := MeshInstance3D.new()
	seat_node.mesh = seat
	seat_node.material_override = _mat("red")
	stool.add_child(_offset(seat_node, Vector3(0, 0.6, 0)))
	for x in [-0.12, 0.12]:
		for z in [-0.12, 0.12]:
			stool.add_child(_offset(_mesh(Vector3(0.03, 0.55, 0.03), _mat("metal")), Vector3(x, 0.28, z)))
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.19
	shape.height = 0.64
	col.shape = shape
	stool.add_child(_offset(col, Vector3(0, 0.33, 0)))
	add_child(stool)
	stools.append(stool)


func _build_office() -> void:
	# 금고 받침장. 금고는 문 옆 벽에 붙어 있어 출구를 등지지 않는다.
	_solid(Vector3(1.3, 0.75, 0.75), Vector3(3.3, 0.375, -12.5), _mat("wood"))
	var safe := StaticBody3D.new()
	safe.collision_layer = L_WORLD
	safe.position = Vector3(3.25, 0.75, -12.55)
	safe.set_meta("container", "safe")
	add_child(safe)
	containers.safe = safe
	var m := _mat("safe")
	for part in [
		[Vector3(0.95, 0.9, 0.08), Vector3(0, 0.45, 0.31)],
		[Vector3(0.95, 0.08, 0.7), Vector3(0, 0.04, 0)],
		[Vector3(0.95, 0.08, 0.7), Vector3(0, 0.86, 0)],
		[Vector3(0.08, 0.9, 0.7), Vector3(-0.435, 0.45, 0)],
		[Vector3(0.08, 0.9, 0.7), Vector3(0.435, 0.45, 0)],
		[Vector3(0.8, 0.24, 0.4), Vector3(0, 0.2, 0.05)],
	]:
		safe.add_child(_offset(_mesh(part[0], m), part[1]))
	# 귀환 시야를 가리지 않도록 출구 반대쪽(+x)에 경첩을 둔다.
	_safe_door.position = Vector3(0.44, 0.45, -0.38)
	safe.add_child(_safe_door)
	_safe_door.add_child(_offset(_mesh(Vector3(0.86, 0.8, 0.07), _mat("safe_door")), Vector3(-0.44, 0, 0)))
	var dial := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.14
	disc.bottom_radius = 0.14
	disc.height = 0.05
	dial.mesh = disc
	dial.material_override = _mat("black")
	dial.rotation.x = PI / 2
	_safe_door.add_child(_offset(dial, Vector3(-0.55, 0.02, -0.05)))
	_safe_door.add_child(_offset(_mesh(Vector3(0.05, 0.28, 0.05), _mat("metal")), Vector3(-0.2, 0.02, -0.06)))
	for spec in [["closed", Vector3(0.95, 0.9, 0.78), Vector3(0, 0.45, -0.03)], ["back", Vector3(0.95, 0.9, 0.08), Vector3(0, 0.45, 0.31)], ["base", Vector3(0.95, 0.3, 0.7), Vector3(0, 0.15, 0)]]:
		var col := _offset(_shape(spec[1]), spec[2]) as CollisionShape3D
		col.name = spec[0]
		col.disabled = spec[0] != "closed"
		safe.add_child(col)
	# 선반
	_solid(Vector3(0.5, 1.0, 1.6), Vector3(4.6, 0.5, -14.6), _mat("metal"))
	for i in 6:
		_deco(Vector3(0.3, 0.32, 0.08), Vector3(4.65, 1.16, -14.2 + i * 0.1), _mat("blue" if i % 2 else "purple"))
	_beacon.position = Vector3(3.9, 2.5, -12.4)
	_beacon.light_color = Color(1, 0.1, 0.05)
	_beacon.omni_range = 7
	_beacon.visible = false
	add_child(_beacon)
	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color(0.6, 0.05, 0.03)
	_beacon_mat.emission = Color(1, 0.1, 0.05)
	_beacon_mat.emission_energy_multiplier = 3
	_deco(Vector3(0.18, 0.28, 0.18), Vector3(3.9, 2.45, -12.2), _beacon_mat)


func _build_outside() -> void:
	_solid(Vector3(40, 0.2, 40), Vector3(0, -0.13, 0), _mat("asphalt"), false)
	# 보이지 않는 경계
	for b in [[Vector3(0.2, 8, 26), Vector3(-9, 4, -1)], [Vector3(0.2, 8, 12), Vector3(8, 4, 5)], [Vector3(18, 8, 0.2), Vector3(-0.5, 4, 10.5)], [Vector3(4, 8, 0.2), Vector3(-7, 4, -12)], [Vector3(3, 8, 0.2), Vector3(6.5, 4, 0)]]:
		var wall := StaticBody3D.new()
		wall.collision_layer = L_WORLD
		wall.position = b[1]
		wall.add_child(_shape(b[0]))
		add_child(wall)
	# 승합차: 뒷문이 건물 쪽으로 열려 있다.
	var white := _mat("white")
	for part in [
		[Vector3(2.0, 0.12, 4.2), Vector3(1.8, 0.54, 6.3), "metal"],
		[Vector3(0.08, 1.7, 4.2), Vector3(0.8, 1.4, 6.3), "white"],
		[Vector3(0.08, 1.7, 4.2), Vector3(2.8, 1.4, 6.3), "white"],
		[Vector3(2.08, 0.08, 4.2), Vector3(1.8, 2.25, 6.3), "white"],
		[Vector3(2.0, 1.7, 0.1), Vector3(1.8, 1.4, 7.2), "metal"],
	]:
		_solid(part[0], part[1], _mat(part[2]), false)
	for x in [0.55, 3.05]:
		_deco(Vector3(0.5, 1.6, 0.06), Vector3(x, 1.4, 4.2), white)
	for x in [0.85, 2.75]:
		for z in [5.0, 7.7]:
			_deco(Vector3(0.22, 0.6, 0.6), Vector3(x, 0.3, z), _mat("black"))
	# 적재 구역 테두리
	_zone_mat = StandardMaterial3D.new()
	_zone_mat.albedo_color = Color(1, 0.7, 0.1)
	_zone_mat.emission_enabled = true
	_zone_mat.emission = Color(1, 0.65, 0.1)
	var c := VAN_ZONE.get_center()
	for s in [-1, 1]:
		_deco(Vector3(VAN_ZONE.size.x, 0.02, 0.06), Vector3(c.x, 0.0, c.y + s * VAN_ZONE.size.y / 2), _zone_mat)
		_deco(Vector3(0.06, 0.02, VAN_ZONE.size.y), Vector3(c.x + s * VAN_ZONE.size.x / 2, 0.0, c.y), _zone_mat)
	_label("적재 · LOAD", Vector3(1.8, 2.42, 4.18), PI, 48, Color(1, 0.75, 0.2))
	# 길 건너 배경 건물
	for i in 5:
		_deco(Vector3(6, 6 + (i % 3) * 2, 3), Vector3(-14 + i * 7, 3, 17), _mat("brick"))
		_deco(Vector3(3, 6 + (i % 2) * 2, 5), Vector3(-15, 3, -18 + i * 6), _mat("brick"))
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.8, -0.62, -0.3))
	sun.light_color = Color(1, 0.83, 0.6)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.72, 0.72, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.85)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.4
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)


func _build_effects() -> void:
	for p in [Vector3(-2, H - 0.1, -3), Vector3(1.5, H - 0.1, -6), Vector3(-1, H - 0.1, -9.5), Vector3(3, H - 0.1, -13.6)]:
		_dust.append(_particles(p, 24, 2.5))
	add_child(_cracks)
	_cracks.visible = false
	for spec in [[Vector3(0.4, 0, -11.88), 0.0], [Vector3(4.88, 0, -3.0), PI / 2], [Vector3(4.3, 0, -12.12), 0.0], [Vector3(-2.2, 0, -0.12), 0.0]]:
		var y := 3.1
		var x := 0.0
		for i in 7:
			var lean := 0.5 if i % 2 else -0.6
			var seg := _mesh(Vector3(0.035, 0.34, 0.03), _mat("black"))
			seg.position = spec[0] + Basis(Vector3.UP, spec[1]) * Vector3(x, 0, 0) + Vector3(0, y, 0)
			seg.rotation = Vector3(0, spec[1], lean)
			_cracks.add_child(seg)
			x += 0.04 if i % 3 else -0.1
			y -= 0.26


func _particles(pos: Vector3, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.02
	mesh.height = 0.04
	mesh.radial_segments = 6
	mesh.rings = 3
	mesh.material = _mat("dust")
	p.mesh = mesh
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.6, 0.05, 0.6)
	p.direction = Vector3.DOWN
	p.gravity = Vector3(0, -0.8, 0)
	p.initial_velocity_max = 0.4
	p.position = pos
	p.emitting = false
	add_child(p)
	return p


func _solid(size: Vector3, pos: Vector3, mat: Material, falls := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD
	body.position = pos
	body.add_child(_mesh(size, mat))
	body.add_child(_shape(size))
	add_child(body)
	if falls:
		_fall.append(body)
	return body


func _deco(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var node := _mesh(size, mat)
	node.position = pos
	add_child(node)
	return node


func _label(text: String, pos: Vector3, yaw: float, font_size: int, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.005
	label.modulate = color
	label.outline_size = 0
	label.position = pos
	label.rotation.y = yaw
	add_child(label)
	_fall.append(label)


static func _mesh(size: Vector3, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.material_override = mat
	return node


static func _shape(size: Vector3) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	return node


static func _offset(node: Node3D, pos: Vector3) -> Node3D:
	node.position = pos
	return node


const COLORS := {
	wall = Color(0.62, 0.6, 0.54), concrete = Color(0.5, 0.48, 0.45), frame = Color(0.35, 0.25, 0.18),
	mint = Color(0.45, 0.62, 0.55), yellow = Color(0.88, 0.62, 0.12), black = Color(0.07, 0.07, 0.08),
	paper = Color(0.85, 0.8, 0.68), wood = Color(0.4, 0.25, 0.16), green = Color(0.2, 0.32, 0.29),
	cream = Color(0.8, 0.73, 0.58), purple = Color(0.27, 0.16, 0.33), red = Color(0.6, 0.1, 0.09),
	blue = Color(0.15, 0.35, 0.6), metal = Color(0.42, 0.43, 0.45), safe = Color(0.28, 0.32, 0.27),
	safe_door = Color(0.34, 0.38, 0.32), asphalt = Color(0.3, 0.3, 0.31), white = Color(0.88, 0.88, 0.86),
	brick = Color(0.5, 0.33, 0.27), dust = Color(0.8, 0.77, 0.7, 0.5), glass = Color(0.8, 0.88, 0.9, 0.18),
	screen_off = Color(0.05, 0.06, 0.07), screen = Color(0.03, 0.08, 0.12), lamp = Color.WHITE,
}


func _mat(key: String) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = COLORS[key]
		m.roughness = 0.3 if key in ["metal", "screen", "screen_off"] else 0.8
		if COLORS[key].a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if key in ["screen", "lamp"]:
			m.emission_enabled = true
			m.emission = Color(0.1, 0.45, 0.6) if key == "screen" else Color(0.8, 0.92, 1)
		_mats[key] = m
	return _mats[key]


func _checker() -> StandardMaterial3D:
	var image := Image.create(2, 2, false, Image.FORMAT_RGB8)
	image.fill(Color(0.58, 0.56, 0.52))
	image.set_pixel(0, 0, Color(0.2, 0.21, 0.22))
	image.set_pixel(1, 1, Color(0.2, 0.21, 0.22))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(image)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.85
	m.roughness = 0.45
	return m
