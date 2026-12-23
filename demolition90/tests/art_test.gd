extends Node
## godot --headless --fixed-fps 60 --path demolition90 res://tests/art_test.tscn
## 모델 누락, 크기·중심점, 시드 배치와 여닫이 연결을 검사한다.

var failures := 0


func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		push_error(detail)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var count := 0
	for key in Catalog.items():
		if key == "dummy" or Art.has_part(key):
			continue
		var def := Catalog.item(key)
		var model := Art.item(def) as MeshInstance3D
		check(model != null, "누락된 반출품 " + key)
		if model != null:
			var bounds := model.get_aabb()
			check(bounds.size.distance_to(def.size) < 0.002, "크기 불일치 " + key)
			check(bounds.get_center().length() < 0.001, "중심 불일치 " + key)
			model.free()
			count += 1
	print("items ", count)
	check(count == 78, "반출품 수")
	for kind in SiteLayout.PROPS:
		var prop := Art.piece("Furniture", "prop_" + kind)
		check(prop != null, "기본 가구 " + kind)
		if prop != null:
			prop.free()

	var main := Main.new()
	add_child(main)
	await get_tree().process_frame
	var places := 0
	var props := 0
	var moving := 0
	for key in Catalog.sites():
		if key == "arcade":
			continue
		places += 1
		main._build(LotGenerator.make_lot(key, 77), main.config, 0)
		main.mode = Main.Mode.PRACTICE
		main._enter_site()
		await get_tree().physics_frame
		var site := main.site
		var sections := ["entry", "focus", "office", "floor", "ceiling", "east", "west"]
		if site.layout.plan.get("deck", false):
			sections.append("harbor")
		if site.layout.site.template == "rooms" or not site.layout.plan.is_empty():
			sections.append("rooms")
		for section in sections:
			var name_in_scene: String = section + "_" + key
			var models := site.find_children(name_in_scene, "MeshInstance3D", true, false)
			check(models.size() == 1, name_in_scene)
			if models.size() == 1:
				check(models[0].global_position.length() < 0.001, "원점 " + name_in_scene)
		var furniture := site.find_children("prop_*", "MeshInstance3D", true, false)
		check(furniture.size() == site.layout.props.size(), "가구 수 " + key)
		for i in mini(furniture.size(), site.layout.props.size()):
			var model: Node3D = furniture[i]
			var spec: Dictionary = site.layout.props[i]
			check(model.global_position.distance_to(spec.pos) < 0.001, "가구 위치 " + key)
			check(model.global_basis.is_equal_approx(Basis(Vector3.UP, spec.yaw)), "가구 방향 " + key)
			props += 1

		for id in site.containers:
			var kind: String = site.layout.containers[id].kind
			var mover: Node3D = site._movers[id]
			if kind != "safe":
				var prefix := "panel" if kind == "secret" else kind
				check(mover.find_child(prefix + "_*", true, false) != null, "여닫이 " + key + "/" + id)
			site._on_container_opened(id, [])
			moving += 1
		await get_tree().create_timer(0.46).timeout
		for id in site.containers:
			var mover: Node3D = site._movers[id]
			var opened := false
			match site.layout.containers[id].kind:
				"door": opened = is_equal_approx(mover.rotation.y, deg_to_rad(100))
				"drawer": opened = is_equal_approx(mover.position.z, 0.2)
				"secret": opened = is_equal_approx(mover.rotation.x, PI / 2) and is_equal_approx(mover.position.y, 0.05)
				"safe": opened = is_equal_approx(mover.rotation.y, deg_to_rad(-115))
			check(opened, "작동 확인 " + key + "/" + id)
		main._clear_run()
		await get_tree().process_frame
	check(places == 19, "현장 수")
	print("sites ", places, " props ", props, " moving ", moving, " failures ", failures)
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if failures == 0 else 1)
