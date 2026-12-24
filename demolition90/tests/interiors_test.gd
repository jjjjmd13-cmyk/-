extends SceneTree
## godot --headless --path demolition90 --script res://tests/interiors_test.gd
## 은하오락실 제외, 재질 누락, 추가 충돌체, 창문, 가구 회전, 구형 매물과 재진입을 검사한다.
const Style := preload("res://scripts/interior_style.gd")
var failures := 0
var props := 0
var lots := 0
var variants := {}
var palette := {}
var lamps := {}


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)


## 창으로 드는 햇빛이 실내등이나 주변광에 묻히지 않는지 구형 배치에서도 확인한다.
func _check_daylight(place: GenericSite, key: String) -> void:
	var suns := place.find_children("*", "DirectionalLight3D", true, false)
	_check(suns.size() == 1, key + " 태양 개수")
	if suns.size() != 1:
		return
	var sun := suns[0] as DirectionalLight3D
	var direction := Vector3(0.88, -0.5, -0.2).normalized()
	_check((-sun.global_basis.z).is_equal_approx(direction), key + " 창가 햇빛 방향")
	_check(sun.shadow_enabled and sun.light_angular_distance <= 1.0, key + " 창틀 그림자")
	var envs := place.find_children("*", "WorldEnvironment", true, false)
	_check(envs.size() == 1, key + " 주변광")
	if envs.size() == 1:
		var env: Environment = envs[0].environment
		_check(is_equal_approx(env.ambient_light_energy, 0.3), key + " 주변광 세기")


func _run() -> void:
	var profiles: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Style.PROFILES))
	_check(profiles.size() == 19 and not profiles.has("arcade"), "은하오락실 제외")
	for key in Catalog.sites():
		if key == "arcade":
			var arcade := Site.create(key)
			_check(arcade is ArcadeSite, "기존 오락실 현장 유지")
			var practice := LotGenerator.practice_lot()
			var arcade_layout := SiteLayout.for_lot(practice)
			var arcade_run := RunController.new(RunConfig.load_default(), LotGenerator.contents(practice), arcade_layout.containers, 0, "")
			root.add_child(arcade)
			arcade.setup(arcade_run, arcade_layout)
			_check(arcade.find_children("lamp_*", "MeshInstance3D", true, false).is_empty(), "은하오락실 전용 등 유지")
			arcade.free()
			continue
		_check(profiles.has(key), key + " 구성 누락")
		var style := Style.new(key)
		var spec := style.profile
		palette[spec.wall + spec.floor + spec.trim] = true
		lamps[spec.pendant] = true
		for zone in ["floor", "wall", "ceiling"]:
			var tex := style.surface(zone)
			_check(tex.albedo_texture and tex.normal_texture and tex.roughness_texture, key + " / " + zone)
		for sample in [1, 77, 502, -1]:
			var lot := LotGenerator.make_lot(key, absi(sample))
			if sample < 0:
				lot.erase("plan_version")
			var layout := SiteLayout.for_lot(lot)
			var run := RunController.new(RunConfig.load_default(), LotGenerator.contents(lot), layout.containers, 0, "")
			var place := Site.create(key) as GenericSite
			root.add_child(place)
			place.setup(run, layout)
			if key in ["country_house", "laundry", "diner"]:
				_check_daylight(place, key)
			_check(place._lamps.size() == layout.lamps.size(), key + " 등 개수")
			var visible_props := place.find_children("prop_*", "MeshInstance3D", true, false)
			_check(visible_props.size() == layout.props.size(), key + " 가구 수")
			for i in mini(visible_props.size(), layout.props.size()):
				var model: MeshInstance3D = visible_props[i]
				var fixture: Dictionary = layout.props[i]
				props += 1
				_check(model.global_position.distance_to(fixture.pos) < 0.002, key + " 위치")
				_check(model.global_basis.is_equal_approx(Basis(Vector3.UP, fixture.yaw)), key + " 회전")
				if model.has_meta("model"):
					var id: String = model.get_meta("model")
					var bounds := model.get_aabb()
					var footprint: Vector3 = fixture.size
					_check(bounds.size.x <= footprint.x + 0.10 and bounds.size.z <= footprint.z + 0.10, key + " / " + id + " 가구 폭")
					variants[id] = true
			var windows := 0
			var lamps_seen := 0
			for node in place.find_children("*", "MeshInstance3D", true, false):
				var mesh := node as MeshInstance3D
				if not mesh.mesh or not mesh.mesh.get_surface_count():
					continue
				var mat := mesh.get_active_material(0)
				if not mat or not mat.resource_name.begins_with("DW_"):
					continue
				_check(mesh.find_children("*", "CollisionShape3D", true, false).is_empty(), key + " 장식 충돌체")
				if is_equal_approx(mesh.global_position.y, SiteLayout.H):
					lamps_seen += 1
				if is_equal_approx(mesh.global_position.x, -4.885):
					windows += 1
					if key == "laundry":
						var blind := mesh.global_transform * mesh.get_aabb()
						_check(blind.position.y > 2.45 and blind.end.y <= 2.8, "세탁소 블라인드 높이")
					var covered := false
					for w in layout.walls:
						if w.mat == "glass" and is_equal_approx(w.pos.z, mesh.global_position.z):
							covered = true
							break
					_check(covered, key + " 열린 창에 블라인드")
			_check(lamps_seen == layout.lamps.size(), key + " 조명 모델 누락")
			if key in ["bank", "hospital", "laundry", "school", "job_office", "store", "pcroom", "motel", "mansion", "job_villa", "hotel", "job_house"]:
				_check(windows == layout.walls.filter(func(w): return w.mat == "glass").size(), key + " 창문 덮개")
			place.free()
			lots += 1
	_check(palette.size() == 19 and lamps.size() == 12, "마감과 조명 종류")
	_check(variants.size() == 17, "가구 모델 미사용 " + str(variants.keys()))
	print("interiors: ", palette.size(), " | layouts: ", lots, " | props: ", props, " | furniture: ", variants.size(), " | lamps: ", lamps.size(), " | failures: ", failures)
	quit(0 if failures == 0 else 1)
