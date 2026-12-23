class_name Site
extends Node3D
## 모든 현장의 공통 부분: 충돌, 물건, 여는 곳, 차량, 경고와 붕괴 연출.
## 건물의 겉모습만 ArcadeSite / GenericSite가 만든다. 판정은 RunController에 맡긴다.

const L_WORLD := 1
const L_PROP := 2
const L_LOOT := 4
const L_PLAYER := 8

const SPAWN := SiteLayout.SPAWN
const SAFE_STAND := Vector3(2.2, 0, -14.2)
const VAN_ZONE := Rect2(0.5, 2.8, 2.6, 1.2)  # x, z
## 상차 직원이 집어 가는 앞마당
const HANDOFF := Rect2(-0.6, 0.5, 4.8, 3.6)
const VAN_MARK := Vector3(1.8, 1.7, 4.2)
const VAN_FLOOR := 0.6
const H := SiteLayout.H

signal item_broken(id: String)

var bodies := {}  # item id -> LootBody
var containers := {}  # name -> StaticBody3D
var stools: Array[RigidBody3D] = []
var layout: SiteLayout
## 특별 규칙이 없는 현장은 null
var rule: SiteRule

var _run: RunController
var _fall: Array[Node3D] = []
var _lamps: Array[OmniLight3D] = []
var _dust: Array[CPUParticles3D] = []
var _cracks := Node3D.new()
var _beacon := OmniLight3D.new()
var _beacon_mat: StandardMaterial3D
var _movers := {}  # 여는 곳의 움직이는 부분
var _heat := {}  # 열화상 표시
var _zone_mat: StandardMaterial3D
var _stage := 0
var _time := 0.0
var _big := 0
var _small := 0


static func create(site_key: String) -> Site:
	return ArcadeSite.new() if Catalog.sites()[site_key].template == "arcade" else GenericSite.new()


func setup(run: RunController, p_layout: SiteLayout) -> void:
	_run = run
	layout = p_layout
	_build_building()
	_build_containers()
	_build_outside()
	_build_effects()
	for id in run.items:
		match run.items[id].loc:
			RunController.Loc.WORLD:
				_spawn_placed(id)
			RunController.Loc.CARGO:
				_show_cargo(id)
	rule = SiteRule.create(layout.site.get("rule", ""))
	if rule:
		add_child(rule)
		rule.setup(run, self)
	run.item_moved.connect(_on_item_moved)
	run.container_opened.connect(_on_container_opened)
	run.dismantled.connect(_on_dismantled)


## 하위 클래스가 건물을 만든다.
func _build_building() -> void:
	pass


# --- 물건 ------------------------------------------------------------------

func _spawn_placed(id: String) -> LootBody:
	return spawn_item(id, Transform3D(Basis(Vector3.UP, _run.items[id].yaw), _run.items[id].pos), true)


func spawn_item(id: String, xform: Transform3D, resting := false) -> LootBody:
	var body := LootBody.new()
	add_child(body)
	body.setup(id, _run.items[id].def)
	body.global_transform = xform
	body.freeze = resting
	body.landed.connect(func(speed): _run.hit(id, speed))
	bodies[id] = body
	return body


func _on_item_moved(id: String, from: RunController.Loc, to: RunController.Loc) -> void:
	if from == RunController.Loc.WORLD and bodies.has(id):
		bodies[id].queue_free()
		bodies.erase(id)
	if to == RunController.Loc.CARGO:
		_show_cargo(id)


## 큰 짐은 안쪽 전용 칸, 작은 짐은 앞쪽 4열에 따로 센다. 바닥 높이에서 겹치지 않게 쌓는다.
func _show_cargo(id: String) -> void:
	var def: ItemDef = _run.items[id].def
	var model := Art.item(def)
	add_child(model)
	if def.two_handed:
		model.position = Vector3(1.8, VAN_FLOOR + 0.005 + def.size.y / 2 + (_big / 2) * 0.72, 5.95 + (_big % 2) * 0.62)
		model.rotation.y = PI
		model.visible = _big < 4
		_big += 1
	else:
		var cell := _small % 12
		model.position = Vector3(1.17 + (cell % 4) * 0.42, VAN_FLOOR + 0.005 + def.size.y / 2 + (_small / 12) * 0.34, 4.55 + (cell / 4) * 0.36)
		if def.size.x > 0.4:
			model.rotation.y = PI / 2
		_small += 1


func _on_container_opened(container: String, ids: Array) -> void:
	var body: StaticBody3D = containers[container]
	var mover: Node3D = _movers.get(container)
	match layout.containers[container].kind:
		"safe":
			mover.create_tween().tween_property(mover, "rotation:y", deg_to_rad(-115), 0.25)
		"drawer":
			mover.create_tween().tween_property(mover, "position:z", mover.position.z + 0.2, 0.15)
		"door":
			mover.create_tween().tween_property(mover, "rotation:y", deg_to_rad(100), 0.2)
		"secret":
			var tw := mover.create_tween().set_parallel()
			tw.tween_property(mover, "rotation:x", PI / 2, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(mover, "position:y", 0.05, 0.35)
	for col in body.get_children():
		if col is CollisionShape3D and col.name != "keep":
			col.set_deferred("disabled", col.name == "closed")
	if _heat.has(container):
		_heat[container].queue_free()
		_heat.erase(container)
	for id in ids:
		_spawn_placed(id).gleam = container in ["safe", "secret"]


func _on_dismantled(id: String, part_ids: Array) -> void:
	var at := Transform3D(Basis.IDENTITY, _run.items[id].pos)
	if bodies.has(id):
		at = bodies[id].global_transform
		bodies[id].queue_free()
		bodies.erase(id)
	for i in part_ids.size():
		var angle := i * TAU / part_ids.size()
		spawn_item(part_ids[i], Transform3D(at.basis, at.origin + Vector3(cos(angle), 0.1 + i * 0.16, sin(angle)) * Vector3(0.14, 1, 0.14)))


## 앞마당 바닥에 멈춰 있는 물건. 직원이 하나씩 싣는다.
func handoff_ids() -> Array:
	if not _run.config.worker:
		return []
	return bodies.keys().filter(func(id):
		var p: Vector3 = bodies[id].global_position
		return HANDOFF.has_point(Vector2(p.x, p.z)) and p.y < 0.8 and bodies[id].linear_velocity.length() < 0.5)


# --- 위치 질문 --------------------------------------------------------------

func in_van_zone(p: Vector3) -> bool:
	return VAN_ZONE.has_point(Vector2(p.x, p.z))


## 적재 구역 경계까지의 수평 거리
func van_distance(p: Vector3) -> float:
	var flat := Vector2(p.x, p.z)
	return flat.distance_to(flat.clamp(VAN_ZONE.position, VAN_ZONE.end))


# --- 여는 곳 -----------------------------------------------------------------

func _build_containers() -> void:
	for id in layout.containers:
		var spec: Dictionary = layout.containers[id]
		var body := StaticBody3D.new()
		body.collision_layer = L_WORLD
		body.position = spec.pos
		body.rotation.y = spec.yaw
		body.set_meta("container", id)
		add_child(body)
		containers[id] = body
		var s: Vector3 = spec.size
		match spec.kind:
			"safe":
				var model := Art.part("Safe")
				body.add_child(model)
				_movers[id] = model.find_child("Safe_DoorPivot", true, false)
				_col(body, "closed", s, Vector3(0, s.y / 2, -0.03))
				_col(body, "back", Vector3(s.x, s.y, 0.08), Vector3(0, s.y / 2, 0.31))
				_col(body, "base", Vector3(s.x, 0.3, 0.7), Vector3(0, 0.15, 0))
			"drawer":
				if id == "register":
					var till := Art.part("Till_Set")
					body.add_child(till)
					_movers[id] = till.find_child("Register_Drawer", true, false)
					_col(body, "keep", s, Vector3(0, s.y / 2, 0))
				else:
					_build_chest(id, body, s)
			"door":
				var hinge := Node3D.new()
				hinge.position = Vector3(-s.x / 2, 0, 0)
				body.add_child(hinge)
				var leaf := _fixture("door")
				if leaf != null:
					leaf.position.x = s.x / 2
					leaf.scale.x = s.x / 1.1
					hinge.add_child(leaf)
				else:
					hinge.add_child(Art.box(Vector3(s.x, s.y, 0.06), Art.mat("green"), Vector3(s.x / 2, s.y / 2, 0)))
					hinge.add_child(Art.box(Vector3(s.x * 0.5, 0.5, 0.07), Art.mat("dark"), Vector3(s.x / 2, 1.6, 0)))
					for z in [-0.06, 0.06]:
						hinge.add_child(Art.ball(0.04, Art.mat("metal"), Vector3(s.x * 0.9, 1.0, z)))
						hinge.add_child(Art.box(Vector3(0.12, 0.16, 0.03), Art.mat("yellow"), Vector3(s.x * 0.86, 1.18, z * 0.8)))
				_movers[id] = hinge
				_col(body, "closed", s, Vector3(0, s.y / 2, 0))
			"secret":
				_build_niche(id, body, s)
		_fall.append(body)


func _col(body: Node3D, part: String, size: Vector3, pos: Vector3) -> void:
	var col := Art.shape(size, pos)
	col.name = part
	col.disabled = part in ["back", "base"]
	body.add_child(col)


## 장식은 각 여닫이의 로컬 원점을 사용한다. 판정과 트윈은 기존 부모에 남는다.
func _fixture(kind: String) -> MeshInstance3D:
	var style := "wood"
	if layout.site.key in ["store", "laundry", "pcroom", "hospital", "bank", "job_storage", "job_office"]:
		style = "steel"
	elif layout.site.key in ["department", "hotel", "casino", "mansion", "museum", "cruise", "job_villa"]:
		style = "luxe"
	return Art.piece("Fixtures", kind + "_" + style)


func _build_chest(id: String, body: Node3D, s: Vector3) -> void:
	var drawer := Node3D.new()
	body.add_child(drawer)
	var cabinet := _fixture("chest")
	var front := _fixture("drawer")
	if cabinet != null and front != null:
		body.add_child(cabinet)
		drawer.add_child(front)
	else:
		if cabinet != null:
			cabinet.free()
		if front != null:
			front.free()
		var wood := Art.mat("wood", "9c6b42")
		body.add_child(Art.box(Vector3(s.x, 0.52, s.z), wood, Vector3(0, 0.26, 0)))
		body.add_child(Art.box(Vector3(s.x + 0.04, 0.04, s.z + 0.04), Art.mat("wood"), Vector3(0, s.y - 0.02, 0)))
		for x in [-0.5, 0.5]:
			body.add_child(Art.box(Vector3(0.04, 0.3, s.z), wood, Vector3(x * (s.x - 0.04), 0.67, 0)))
		body.add_child(Art.box(Vector3(s.x, 0.3, 0.03), wood, Vector3(0, 0.67, -s.z / 2 + 0.015)))
		drawer.add_child(Art.box(Vector3(s.x - 0.1, 0.24, 0.03), Art.mat("wood", "b5814f"), Vector3(0, 0.68, s.z / 2)))
		drawer.add_child(Art.box(Vector3(0.2, 0.03, 0.04), Art.mat("metal"), Vector3(0, 0.7, s.z / 2 + 0.03)))
		body.add_child(Art.box(Vector3(s.x - 0.1, 0.2, 0.02), Art.mat("wood", "b5814f"), Vector3(0, 0.3, s.z / 2 + 0.005)))
	_movers[id] = drawer
	_col(body, "closed", s, Vector3(0, s.y / 2, 0))
	_col(body, "base", Vector3(s.x, 0.55, s.z), Vector3(0, 0.275, 0))


## 닫혔을 때는 벽의 튀어나온 기둥처럼 보이고, 가는 이음새만 남는다.
func _build_niche(id: String, body: Node3D, s: Vector3) -> void:
	var wall := _wall_mat("wall")
	body.add_child(Art.box(Vector3(s.x, 0.88, s.z - 0.06), wall, Vector3(0, 0.44, -0.03)))
	body.add_child(Art.box(Vector3(s.x, H - s.y, s.z), wall, Vector3(0, (H + s.y) / 2, 0)))
	for x in [-0.5, 0.5]:
		body.add_child(Art.box(Vector3(0.06, s.y, s.z), wall, Vector3(x * (s.x - 0.06), s.y / 2, 0)))
	body.add_child(Art.box(Vector3(s.x, s.y, 0.04), Art.mat("dark"), Vector3(0, s.y / 2, -s.z / 2 + 0.02)))
	var panel := Node3D.new()
	panel.position.z = s.z / 2
	body.add_child(panel)
	panel.add_child(Art.box(Vector3(s.x - 0.02, s.y - 0.02, 0.03), wall, Vector3(0, s.y / 2, 0)))
	for x in [-0.5, 0.5]:
		panel.add_child(Art.box(Vector3(0.012, s.y, 0.034), Art.mat("black"), Vector3(x * (s.x - 0.02), s.y / 2, 0)))
	var molding := _fixture("panel")
	if molding != null:
		panel.add_child(molding)
	_movers[id] = panel
	_col(body, "closed", s, Vector3(0, s.y / 2, 0))
	_col(body, "back", Vector3(s.x, s.y, 0.06), Vector3(0, s.y / 2, -s.z / 2 + 0.03))
	_col(body, "base", Vector3(s.x, 0.9, s.z), Vector3(0, 0.45, 0))
	if _run.config.light_level >= 2:
		var mark := Label3D.new()
		mark.text = "◎"
		mark.font_size = 96
		mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		mark.no_depth_test = true
		mark.modulate = Color(1, 0.45, 0.1)
		mark.position = Vector3(0, 1.4, 0.3)
		mark.visible = false
		body.add_child(mark)
		_heat[id] = mark


func _wall_mat(kind: String) -> Material:
	return Art.mat(kind, layout.site.wall) if kind == "wall" else Art.mat(kind)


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
	_beacon_mat.emission_enabled = false
	for d in _dust:
		d.emitting = false


## 정해 둔 위치에만 떨어진다. 중앙 귀환로(x 1.1~2.5)는 비우고 플레이어를 막지 않는다.
func _drop_debris() -> void:
	for p in [Vector3(-2.2, 0, -3.4), Vector3(-1.6, 0, -6.5), Vector3(-2.4, 0, -9.5), Vector3(4.0, 0, layout.back_z - 1.8)]:
		for i in 3:
			var piece := RigidBody3D.new()
			piece.collision_layer = 0
			piece.collision_mask = L_WORLD
			var size := Vector3(0.5 - i * 0.1, 0.12, 0.4)
			piece.add_child(Art.box(size, Art.mat("concrete")))
			piece.add_child(Art.shape(size))
			add_child(piece)
			piece.position = p + Vector3(i * 0.35 - 0.35, H - 0.4, (i % 2) * 0.4)
			piece.rotation = Vector3(0.3 * i, i, 0.2)


func collapse() -> void:
	stop_effects()
	for lamp in _lamps:
		lamp.visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for node in _fall:
		if not is_instance_valid(node):
			continue
		var tw := node.create_tween().set_parallel()
		var wait := rng.randf_range(0.2, 1.2)
		var turn := node.rotation + Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.5, 0.5))
		tw.tween_property(node, "position:y", node.position.y * 0.12 - 0.4, 1.0).set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(node, "rotation", turn, 1.0).set_delay(wait)
	for body in bodies.values():
		body.visible = false
	for i in 8:
		var cloud := _particles(Vector3(-4 + (i % 2) * 7, 0.6, -1.5 - (i / 2) * layout.depth * 0.3), 60, 3.5)
		cloud.mesh = _puff()
		cloud.direction = Vector3.UP
		cloud.spread = 80
		cloud.gravity = Vector3(0, 0.35, 0)
		cloud.initial_velocity_max = 3.0
		cloud.scale_amount_min = 2.5
		cloud.scale_amount_max = 6.0
		cloud.explosiveness = 0.7
		cloud.one_shot = true
		cloud.emitting = true


func _process(delta: float) -> void:
	_time += delta
	var reduced := Settings.reduce_flash
	for i in _lamps.size():
		var energy := 1.0
		if _stage >= 2:
			energy = 0.6
			if i % 2 == 0 and not reduced:
				energy = 0.25 if fmod(_time * 2.3 + i, 1.7) < 0.12 else 0.75
		_lamps[i].light_energy = energy * _lamps[i].get_meta("energy", 1.0)
	if _beacon.visible:
		_beacon.light_energy = 0.55 if reduced else 0.5 + 0.4 * sin(_time * 5.0)
	_zone_mat.emission_energy_multiplier = 2.0 if _stage >= 3 else 1.0
	if _heat:
		var cam := get_viewport().get_camera_3d()
		for id in _heat:
			_heat[id].visible = cam and cam.global_position.distance_to(_heat[id].global_position) < 6.0


# --- 바깥과 효과 ---------------------------------------------------------------

func _build_outside() -> void:
	_hit_box(Vector3(40, 0.2, 40), Vector3(0, -0.13, 0))
	for b in [[Vector3(0.2, 8, 34), Vector3(-9, 4, -5)], [Vector3(0.2, 8, 12), Vector3(8, 4, 5)], [Vector3(18, 8, 0.2), Vector3(-0.5, 4, 10.5)], [Vector3(4, 8, 0.2), Vector3(-7, 4, -layout.depth)], [Vector3(3, 8, 0.2), Vector3(6.5, 4, 0)]]:
		_hit_box(b[0], b[1])
	if layout.plan.get("deck", false):
		add_child(Art.piece("RoutesB", "harbor_cruise"))
	else:
		var street := Art.part("Street")
		add_child(street)
		var awning := street.find_child("Roof_Awning", true, false) as Node3D
		if self is ArcadeSite:
			_fall.append(awning)
		else:
			awning.visible = false
	# 승합차: 뒷문이 건물 쪽으로 열려 있다.
	var van := Art.part("Van_Open")
	van.position = Vector3(1.8, 0, 6.3)
	add_child(van)
	for part in [
		[Vector3(2.0, 0.6, 4.2), Vector3(1.8, 0.3, 6.3)], [Vector3(0.08, 1.7, 4.2), Vector3(0.8, 1.4, 6.3)],
		[Vector3(0.08, 1.7, 4.2), Vector3(2.8, 1.4, 6.3)], [Vector3(2.08, 0.08, 4.2), Vector3(1.8, 2.25, 6.3)],
	]:
		_hit_box(part[0], part[1])
	_zone_mat = StandardMaterial3D.new()
	_zone_mat.albedo_color = Color(1, 0.7, 0.1)
	_zone_mat.emission_enabled = true
	_zone_mat.emission = Color(1, 0.65, 0.1)
	var c := VAN_ZONE.get_center()
	for s in [-1, 1]:
		add_child(Art.box(Vector3(VAN_ZONE.size.x, 0.02, 0.06), _zone_mat, Vector3(c.x, 0.0, c.y + s * VAN_ZONE.size.y / 2)))
		add_child(Art.box(Vector3(0.06, 0.02, VAN_ZONE.size.y), _zone_mat, Vector3(c.x + s * VAN_ZONE.size.x / 2, 0.0, c.y)))
	_build_light()


func _build_light() -> void:
	var sun := DirectionalLight3D.new()
	sun.look_at_from_position(Vector3.ZERO, Vector3(0.88, -0.5, -0.2))
	sun.light_color = Color(1, 0.8, 0.56)
	sun.light_energy = 2.4
	sun.light_angular_distance = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 32
	sun.shadow_blur = 1.4
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.74, 0.79, 0.84)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.72, 0.84)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.ssao_enabled = Settings.quality >= 1
	env.ssao_radius = 1.1
	env.ssao_intensity = 2.6
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	if Settings.quality >= 2:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.012
		env.volumetric_fog_albedo = Color(1, 0.93, 0.82)
		env.volumetric_fog_length = 24
		env.volumetric_fog_ambient_inject = 0.3
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(10, H, layout.depth)
	probe.position = Vector3(0, H / 2, -layout.depth / 2)
	probe.box_projection = true
	probe.interior = true
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	probe.intensity = 0.6
	probe.visible = Settings.quality >= 1
	add_child(probe)


func _add_lamp(pos: Vector3, energy := 1.0, reach := 6.0, color := Color(0.82, 0.91, 1.0)) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = pos
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.set_meta("energy", energy)
	add_child(lamp)
	_lamps.append(lamp)


func _build_effects() -> void:
	var z := layout.back_z if layout.plan.is_empty() else -layout.depth + 3.8
	for p in [Vector3(-2, H - 0.1, -3), Vector3(1.5, H - 0.1, -6), Vector3(-1, H - 0.1, z + 2), Vector3(3, H - 0.1, z - 1.6)]:
		var dust := _particles(p, 40, 2.6)
		_dust.append(dust)
	# 창가의 떠다니는 먼지
	var motes := _particles(Vector3(-3.2, 1.7, -5.5), 46, 9.0)
	motes.emission_box_extents = Vector3(1.6, 1.2, 5)
	motes.gravity = Vector3(0.01, -0.01, 0)
	motes.initial_velocity_max = 0.05
	motes.scale_amount_min = 0.15
	motes.scale_amount_max = 0.35
	motes.preprocess = 9
	motes.emitting = true
	add_child(_cracks)
	_cracks.visible = false
	var rear := z if layout.plan.is_empty() else -layout.depth
	var front := z if layout.plan.is_empty() else 0.0
	for spec in [[Vector3(0.75, 3.05, rear + 0.115), 0.0], [Vector3(4.88, 3.05, -2.6), -PI / 2], [Vector3(4.3, 3.05, front - 0.115), PI], [Vector3(-2.2, 3.05, -0.115), PI]]:
		var crack := Art.part("Wall_Fracture")
		crack.position = spec[0]
		crack.rotation.y = spec[1]
		_cracks.add_child(crack)
	var beacon := Art.part("Beacon")
	beacon.position = Vector3(3.9, 2.45, z - 0.2)
	if not layout.plan.is_empty():
		beacon.position = Vector3(2.94, 2.91, -0.21)
	add_child(beacon)
	_fall.append(beacon)
	for mesh: MeshInstance3D in beacon.find_children("*", "MeshInstance3D", true, false) + ([beacon] if beacon is MeshInstance3D else []):
		for i in mesh.mesh.get_surface_count():
			var m := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if m and "ruby" in m.resource_name:
				_beacon_mat = m.duplicate()
				_beacon_mat.emission = Color(1, 0.1, 0.05)
				_beacon_mat.emission_energy_multiplier = 3
				_beacon_mat.emission_enabled = false
				mesh.set_surface_override_material(i, _beacon_mat)
	_beacon.position = beacon.position + Vector3(0, -0.05, -0.25)
	_beacon.light_color = Color(1, 0.04, 0.02)
	_beacon.omni_range = 6
	_beacon.visible = false
	add_child(_beacon)


static func _puff() -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1, 1)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.62, 0.56, 0.48, 0.55)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = fade
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	m.albedo_texture = tex
	mesh.material = m
	return mesh


func _particles(pos: Vector3, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := _puff()
	mesh.size = Vector2(0.06, 0.06)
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


## 보이지 않는 충돌체
func _hit_box(size: Vector3, pos: Vector3, yaw := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = L_WORLD
	body.position = pos
	body.rotation.y = yaw
	body.add_child(Art.shape(size))
	add_child(body)
	return body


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


func _stool(pos: Vector3) -> void:
	var stool := RigidBody3D.new()
	stool.collision_layer = L_PROP
	stool.collision_mask = L_WORLD | L_PROP | L_PLAYER
	stool.mass = 4.0
	stool.axis_lock_angular_x = true
	stool.axis_lock_angular_z = true
	stool.linear_damp = 3.0
	stool.position = pos
	stool.add_child(Art.part("Stool"))
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.19
	shape.height = 0.64
	col.shape = shape
	col.position.y = 0.33
	stool.add_child(col)
	add_child(stool)
	stools.append(stool)
