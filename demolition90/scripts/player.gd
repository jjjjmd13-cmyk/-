class_name Player
extends CharacterBody3D
## 이동·시점·손에 보이는 물건과 상호작용 대상 찾기. 판정은 모두 RunController에 맡긴다.

signal message(text: String)
signal sound(name: String)
signal survey_done

const STAND := 1.75
const CROUCH := 1.05

var run: RunController
var site: Site
## 답사 중에는 시간이 흐르지 않고 보기만 한다.
var survey := false
var camera := Camera3D.new()
var flashlight := SpotLight3D.new()
## 비어 있거나 { kind = "item"/"open"/"van", id, node }
var target := {}
var shake := 0.0

var _shape := CollisionShape3D.new()
var _capsule := CapsuleShape3D.new()
var _view := Node3D.new()
var _tools := {}
var _tool := 1
var _held: Node3D
var _outlined: Array[MeshInstance3D] = []
var _outline_node: Node = null
var _outline := _outline_mat(Color(1, 0.72, 0.1), 0.007)
var _gleam := _outline_mat(Color(1, 0.9, 0.25), 0.012)
## 한 번 누를 때 작업 하나만 시작한다.
var _press_used := false
var _leave_used := false
var _throw_used := false
var _step := 0.0
var _work := 0.0
var _swing := 0.0


static func _outline_mat(color: Color, width: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.grow = true
	m.grow_amount = width
	return m


func setup(p_run: RunController, p_site: Site) -> void:
	run = p_run
	site = p_site
	collision_layer = Site.L_PLAYER
	collision_mask = Site.L_WORLD | Site.L_PROP
	_capsule.radius = 0.28
	_capsule.height = STAND
	_shape.shape = _capsule
	_shape.position.y = STAND / 2
	add_child(_shape)
	camera.position.y = 1.62
	camera.near = 0.03
	add_child(camera)
	camera.make_current()
	var strong := run.config.light_level >= 1
	flashlight.spot_range = 20 if strong else 14
	flashlight.spot_angle = 38 if strong else 27
	flashlight.light_energy = 5.0 if strong else 2.5
	flashlight.light_color = Color(1, 0.94, 0.8)
	flashlight.position = Vector3(0.25, -0.2, -0.3)
	flashlight.shadow_enabled = Settings.quality >= 2
	camera.add_child(flashlight)
	camera.add_child(_view)
	_view.position = Vector3(0.3, -0.27, -0.5)
	_tools = {1: Art.part("FP_Flashlight"), 2: Art.part("FP_Hammer"), 3: Node3D.new()}
	for t in _tools.values():
		_view.add_child(t)
		for m in t.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_select_tool(1)
	run.item_moved.connect(_on_item_moved)
	run.dismantled.connect(func(_a, _b): _clear_target())


func _select_tool(n: int) -> void:
	_tool = n
	for k in _tools:
		_tools[k].visible = k == n


func _active() -> bool:
	return run.phase == RunController.Phase.RUNNING or survey


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _active():
		look(-event.relative.x * Settings.sensitivity, -event.relative.y * Settings.sensitivity)


func look(yaw_deg: float, pitch_deg: float) -> void:
	rotate_y(deg_to_rad(yaw_deg))
	camera.rotation.x = clampf(camera.rotation.x + deg_to_rad(pitch_deg), -1.5, 1.5)


func _process(delta: float) -> void:
	camera.fov = Settings.fov
	shake = maxf(0.0, shake - delta * 0.7)
	var amount := 0.0 if Settings.reduce_shake else shake * 0.05
	camera.h_offset = randf_range(-amount, amount)
	camera.v_offset = randf_range(-amount, amount)
	var working: bool = run.hold and run.hold.kind in ["open", "dismantle"]
	_swing = lerpf(_swing, 1.0 if working else 0.0, minf(1, delta * 10))
	var sway := sin(_step * TAU / 1.5) * 0.006
	_view.position = Vector3(0.3 + sway, -0.27 + absf(sway) - _swing * 0.02, -0.5 - _swing * 0.05 * (1 + sin(_work * 24)))


func _physics_process(delta: float) -> void:
	if not _active():
		return
	_move(delta)
	_find_target()
	if survey:
		_survey_interact()
	else:
		_interact(delta)


func _move(delta: float) -> void:
	var cfg := run.config
	var carrying := run.hands_item() != ""
	var crouched := _update_crouch()
	var speed := cfg.walk_speed
	if crouched:
		speed = cfg.crouch_speed
	elif carrying:
		speed = cfg.carry_speed
	elif Input.is_action_pressed("run"):
		speed = cfg.run_speed
	if site.rule:
		speed *= site.rule.speed_scale(position)
	var dir := Input.get_vector("left", "right", "forward", "back")
	var wish := global_basis * Vector3(dir.x, 0, dir.y) * speed
	velocity.x = move_toward(velocity.x, wish.x, cfg.acceleration * delta)
	velocity.z = move_toward(velocity.z, wish.z, cfg.acceleration * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	if site.rule and not survey:
		velocity = site.rule.filter(position, velocity, delta)
	var wanted := velocity
	move_and_slide()
	for i in get_slide_collision_count():
		var hit := get_slide_collision(i)
		var body := hit.get_collider() as RigidBody3D
		if body:
			var push := -hit.get_normal()
			push.y = 0
			body.apply_central_impulse(push * maxf(0, wanted.dot(push)) * body.mass * 0.6)
	_step += Vector2(velocity.x, velocity.z).length() * delta
	if _step > 1.5:
		_step = 0.0
		sound.emit("step")


## 웅크린 상태면 true. 머리 위가 막혀 있으면 일어서지 않는다.
func _update_crouch() -> bool:
	var want := Input.is_action_pressed("crouch")
	var low := _capsule.height < STAND - 0.01
	if low and not want:
		var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.5, global_position + Vector3.UP * (STAND + 0.05), Site.L_WORLD)
		want = not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
	if site.rule and site.rule.force_crouch(position):
		want = true
	_capsule.height = CROUCH if want else STAND
	_shape.position.y = _capsule.height / 2
	camera.position.y = _capsule.height - 0.13
	return want


func _find_target() -> void:
	target = {}
	var from := camera.global_position
	var to := from - camera.global_basis.z * run.config.reach
	# 벽·가구까지 함께 검사하므로 가려진 대상은 잡히지 않는다.
	var ray := PhysicsRayQueryParameters3D.create(from, to, Site.L_WORLD | Site.L_PROP | Site.L_LOOT, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit:
		if hit.collider is LootBody:
			target = {kind = "item", id = hit.collider.item_id, node = hit.collider}
		elif hit.collider.has_meta("container") and not run.opened.has(hit.collider.get_meta("container")):
			target = {kind = "open", id = hit.collider.get_meta("container"), node = hit.collider}
		if target.is_empty():
			target = _nearby_item(from, hit.position)
	if target.is_empty() and site.in_van_zone(global_position):
		target = {kind = "van", id = "", node = null}
	_update_outline()


## 얇은 물건을 살짝 빗겨 봐도 잡히게 한다. 가려지지 않은 가장 가까운 물건만 고른다.
func _nearby_item(from: Vector3, point: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.14
	query.shape = ball
	query.transform.origin = point
	query.collision_mask = Site.L_LOOT
	var best := {}
	var best_distance := INF
	for found in space.intersect_shape(query, 8):
		var body := found.collider as LootBody
		var distance := body.global_position.distance_to(point)
		var ray := PhysicsRayQueryParameters3D.create(from, body.global_position, Site.L_WORLD | Site.L_PROP | Site.L_LOOT, [get_rid()])
		var seen := space.intersect_ray(ray)
		if distance < best_distance and seen and seen.collider == body:
			best = {kind = "item", id = body.item_id, node = body}
			best_distance = distance
	return best


## 대상이 바뀔 때만 윤곽을 다시 만든다.
func _update_outline() -> void:
	var node: Node = target.node if target else null
	if node == _outline_node and is_instance_valid(_outline_node):
		return
	for m in _outlined:
		if is_instance_valid(m):
			m.material_overlay = null
	_outlined.clear()
	_outline_node = node
	if node:
		var mat := _gleam if node is LootBody and node.gleam else _outline
		for m in node.find_children("*", "MeshInstance3D", true, false):
			m.material_overlay = mat
			_outlined.append(m)


func _clear_target() -> void:
	target = {}  # 사라진 물체를 화면 표시가 참조하지 않게 한다.
	_update_outline()


func _survey_interact() -> void:
	var e := Input.is_action_pressed("interact")
	var r := Input.is_action_pressed("leave")
	if e and not _press_used and target:
		match target.kind:
			"open":
				message.emit(GameText.t(run.containers[target.id].clue))
			"item":
				var def: ItemDef = run.items[target.id].def
				message.emit(GameText.t("clue_item") % [def.display_name(), GameText.t("look_%d" % clampi(int(run.items[target.id].condition * 4), 0, 3))])
			"van":
				message.emit(GameText.t("survey_only"))
	_press_used = e
	if r and not _leave_used:
		survey_done.emit()
	_leave_used = r


func _interact(delta: float) -> void:
	var e := Input.is_action_pressed("interact")
	var r := Input.is_action_pressed("leave")
	var lmb := Input.is_action_pressed("throw")
	_press_used = _press_used and e
	_leave_used = _leave_used and r
	_throw_used = _throw_used and lmb

	if run.hold:
		var ok := false
		match run.hold.kind:
			"open":
				ok = e and target.get("kind") == "open" and target.id == run.hold.target
			"dismantle":
				ok = lmb and target.get("kind") == "item" and target.id == run.hold.target
			"load":
				ok = e and site.in_van_zone(global_position)
			"leave":
				ok = r and site.in_van_zone(global_position)
		if ok:
			_work += delta
			if run.hold.kind in ["open", "dismantle"] and fmod(_work, 0.5) < delta:
				sound.emit("work")
			return
		run.cancel_hold()

	if e and not _press_used and target:
		_press_used = true
		match target.kind:
			"item":
				var reason := run.pick_block_reason(target.id)
				if reason:
					_refuse(reason)
				elif run.pick(target.id):
					sound.emit("pick")
			"open":
				_begin("open", target.id)
			"van":
				_begin("load")
	elif r and not _leave_used:
		_leave_used = true
		if site.in_van_zone(global_position):
			_begin("leave")
		else:
			_refuse("not_at_van")
	elif Input.is_action_just_pressed("drop"):
		_release(run.next_drop(), 0.0)
	elif lmb and not _throw_used:
		_throw_used = true
		if run.hands_item():
			_release(run.hands_item(), run.config.throw_speed)
		elif target.get("kind") == "item" and run.items[target.id].def.parts:
			_begin("dismantle", target.id)

	if Input.is_action_just_pressed("flashlight"):
		flashlight.visible = not flashlight.visible
	for n in [1, 2, 3]:
		if Input.is_action_just_pressed("tool_%d" % n):
			if run.hands_item():
				_refuse("hands_full")
			else:
				_select_tool(n)


## 금고를 연 뒤 E를 계속 누른 채 새 물건을 보고 있으면 true. HUD가 다시 누르라고 알려 준다.
func needs_repress() -> bool:
	return _press_used and run.hold.is_empty() and target.get("kind") == "item" and target.node.gleam


func _begin(kind: String, id := "") -> void:
	var reason := run.hold_block_reason(kind, id)
	if reason:
		_refuse(reason)
	else:
		if kind in ["open", "dismantle"] and run.containers.get(id, {}).get("kind") != "drawer":
			_select_tool(2 if run.containers.get(id, {}).get("kind") != "safe" else _tool)
		run.begin_hold(kind, id)


func _refuse(reason: String) -> void:
	sound.emit("deny")
	if reason == "bag_full":
		message.emit(GameText.t(reason) % [run.bag_used(), run.config.bag_slots])
	elif GameText.TEXT.has(reason):
		message.emit(GameText.t(reason))


func _release(id: String, speed: float) -> void:
	if not id:
		return
	var def: ItemDef = run.items[id].def
	var basis_flat := Basis(Vector3.UP, rotation.y)
	var forward := -camera.global_basis.z if speed > 0 else -global_basis.z
	var from := camera.global_position - Vector3.UP * (0.15 if speed > 0 else 0.5)
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = def.size
	query.shape = box
	query.collision_mask = Site.L_WORLD | Site.L_LOOT
	for distance in [0.9, 0.65, 0.4]:
		var at: Vector3 = from + forward * distance
		query.transform = Transform3D(basis_flat, at)
		var ray := PhysicsRayQueryParameters3D.create(from, at, Site.L_WORLD)
		if space.intersect_shape(query, 1).is_empty() and space.intersect_ray(ray).is_empty():
			if run.drop(id):
				var body := site.spawn_item(id, query.transform)
				body.linear_velocity = forward * speed + (Vector3.UP * 1.5 if speed > 0 else Vector3.ZERO)
				if speed > 0:
					body.arm()
				sound.emit("throw" if speed > 0 else "drop")
			return
	_refuse("no_space")


func _on_item_moved(_id: String, _from: RunController.Loc, _to: RunController.Loc) -> void:
	_clear_target()
	var id := run.hands_item()
	if _held:
		_held.queue_free()
		_held = null
	_view.visible = id == ""
	if id:
		var def: ItemDef = run.items[id].def
		_held = Art.item(def)
		_held.position = Vector3(0, -0.5 - def.size.y / 2, -0.7 - def.size.z / 2)
		camera.add_child(_held)
