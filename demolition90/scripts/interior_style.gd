extends RefCounted
## 현장 전용 표면과 소품. 원본 메시와 Art의 공용 재질은 수정하지 않는다.
const FINISHES := "res://EunhaArt/Parts/finishes/"
const PROFILES := "res://data/interiors.json"
const FIXTURES := {
	bed = ["Joinery", "bed_linen"], sofa = ["Joinery", "sofa_club"],
	table = ["Joinery", "table_timber"], desk = ["Joinery", "desk_office"],
	case = ["Cabinetry", "case_oak"], pedestal = ["Cabinetry", "plinth"],
	counter = ["Cabinetry", "counter_curved"], crate = ["Equipment", "basket"],
	washer = ["Equipment", "washer_front"], gtable = ["Equipment", "table_card"],
}
const COLOURS := {
	frame = "frame", brass = "metal", soft = "accent", linen = "linen", shade = "linen",
	seat = "seat", wood = "wood", paint = "enamel", piping = "trim", ceramic = "enamel",
}
static var _profiles: Dictionary = {}
var site_key: String
var profile: Dictionary
var _surfaces := {}
var _overrides := {}


func _init(key: String) -> void:
	if _profiles.is_empty():
		_profiles = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))
	site_key = key
	profile = _profiles[key]


## 월드 좌표에서 같은 길이로 반복해 짧은 벽과 긴 벽의 타일 크기를 맞춘다.
func surface(zone: String) -> StandardMaterial3D:
	if _surfaces.has(zone):
		return _surfaces[zone]
	var ceiling := zone == "ceiling"
	var pattern: String = "Lime" if ceiling else profile[zone + "_map"]
	var repeat: float = 0.37 if ceiling else profile[zone + "_scale"]
	var base := FINISHES + pattern
	if pattern in ["rubber", "cloth"]:
		base = Art.PARTS + "maps/" + pattern
	var mat := StandardMaterial3D.new()
	mat.resource_name = "D90_" + site_key + "_" + zone
	mat.albedo_texture = load(base + ".jpg")
	mat.albedo_color = Color(profile.enamel if ceiling else profile[zone])
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * repeat
	mat.normal_enabled = true
	mat.normal_texture = load(base + "_n.jpg")
	mat.normal_scale = 0.47 if zone == "floor" else 0.31
	mat.roughness_texture = load(base + "_r.jpg")
	mat.roughness = 1.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_surfaces[zone] = mat
	return mat


func _part(kit: String, id: String) -> MeshInstance3D:
	var instance := Art.piece(kit, id)
	if instance == null:
		return null
	for i in instance.mesh.get_surface_count():
		var source := instance.mesh.surface_get_material(i) as StandardMaterial3D
		if not source:
			continue
		var tag := source.resource_name.trim_prefix("DW_")
		if not COLOURS.has(tag) and tag != "glow":
			continue
		var cache_key := kit + "/" + tag
		if not _overrides.has(cache_key):
			var mat := source.duplicate() as StandardMaterial3D
			mat.resource_name = source.resource_name
			if tag == "glow":
				mat.emission_enabled = true
				mat.emission = Color(profile.light)
				mat.emission_energy_multiplier = 1.65
			else:
				mat.albedo_color = Color(profile[COLOURS[tag]])
				if tag == "paint" and id == "lamp_cone":
					mat.albedo_color = Color(profile.accent)
			_overrides[cache_key] = mat
		instance.set_surface_override_material(i, _overrides[cache_key])
	return instance


func prop(kind: String) -> MeshInstance3D:
	if kind == "rack" and site_key in ["store", "job_storage"]:
		var shelf := _part("Groceries", "grocery") if site_key == "store" else _part("Workshop", "industrial_rack")
		if shelf:
			shelf.name = "prop_%s_rack" % site_key
			shelf.set_meta("model", "grocery" if site_key == "store" else "industrial_rack")
		return shelf
	if not FIXTURES.has(kind):
		return null
	var kit: String = FIXTURES[kind][0]
	var id: String = FIXTURES[kind][1]
	match kind:
		"bed":
			if site_key == "hospital":
				id = "bed_ward"
		"table":
			if site_key == "diner":
				id = "table_cafe"
			elif site_key in ["hotel", "cruise", "job_villa", "mansion"]:
				id = "table_salon"
			elif site_key == "laundry":
				return null
		"desk":
			if site_key == "school":
				id = "desk_school"
			elif site_key not in ["job_office", "bank"]:
				return null
		"case":
			if site_key in ["department", "museum", "hotel", "job_villa"]:
				id = "case_stone"
			elif site_key in ["hospital", "school", "bank"]:
				return null
		"counter":
			if site_key not in ["bank", "hotel", "motel", "casino", "department", "cruise"]:
				return null
	var model := _part(kit, id)
	if model:
		model.name = "prop_%s_%s" % [site_key, kind]
		model.set_meta("model", id)
	return model


func lamp() -> Node3D:
	var lamp_model := _part("Luminaires", "lamp_" + str(profile.pendant))
	if lamp_model:
		return lamp_model
	return Art.part("Fluorescent")


func desk_detail(view: MeshInstance3D, kind: String) -> void:
	if kind == "pcdesk" and site_key == "pcroom":
		var pair := _part("Workshop", "chair_pair")
		if pair:
			view.add_child(pair)


## 투척용 개구부에서는 유리벽이 생성되지 않는다. 블라인드는 유리벽에만 연결한다.
func closed_window(wall: Node3D, length: float) -> void:
	var fabric := site_key in ["motel", "mansion", "job_villa", "hotel", "job_house"]
	if not fabric and site_key not in ["bank", "hospital", "laundry", "school", "job_office", "store", "pcroom"]:
		return
	var detail := _part("Outlook", "sheer" if fabric else "venetian")
	if detail:
		detail.rotation.y = PI / 2
		detail.scale.x = length - 0.04
		detail.position.x = 0.115
		if site_key == "laundry":
			# 윗단은 창틀에 고정하고 블라인드를 걷어 통로로 햇빛이 들어오게 한다.
			detail.scale.y = 0.24
			detail.position.y = detail.get_aabb().end.y * (1.0 - detail.scale.y)
		wall.add_child(detail)


func windows(wall: Node3D, p: Vector3) -> void:
	if p.z > -1.0 or p.z < -7.6:
		return
	if site_key in ["mansion", "hotel", "motel", "casino", "job_villa"]:
		var curtains := _part("Outlook", "portiere")
		if curtains:
			curtains.position.x = 0.35
			curtains.rotation.y = PI / 2
			wall.add_child(curtains)
	elif site_key in ["country_house", "diner", "job_house", "school", "job_office", "hospital"]:
		var plant := _part("Greenery", "botanical")
		if plant:
			plant.position = Vector3(0.284, -0.54, 0)
			plant.rotation.y = PI / 2
			wall.add_child(plant)


## 모든 추가 배경은 외부 이동 한계(-9 m) 밖에 둔다. 기존 매물은 원래 거리와 배치를 보존한다.
func landscape(site: Node3D, deck: bool) -> void:
	if deck:
		for id in ["swell", "islets"]:
			var ocean := _part("Outlook", id)
			if ocean:
				ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				site.add_child(ocean)
		return
	var garden := site_key in ["country_house", "job_villa", "mansion"]
	if garden:
		for shop in site.find_children("Shop_1_*", "MeshInstance3D", true, false):
			shop.visible = false
		for i in 8:
			var border := _part("Outlook", "courtyard")
			if border:
				border.position = Vector3(-12.0, 0.0, 10.0 - i * 5.0)
				border.rotation.y = PI / 2
				site.add_child(border)
	if garden or site_key in ["hospital", "school", "hotel", "museum", "job_house"]:
		# 시골집은 담장에서 나무를 더 띄워 침대 쪽 창에 볕이 닿게 한다.
		var tree_line := -15.7 if site_key == "country_house" else -13.1
		var count := 9 if garden else 4
		for i in count:
			var tree := _part("Outlook", "canopy")
			if tree:
				var dist := tree_line - 1.5 * sin(i * 8.1)
				tree.position = Vector3(dist, -0.06, 3.3 - i * (3.8 if garden else 5.6))
				tree.rotation.y = i * 1.79
				tree.scale = Vector3.ONE * (1.1 + 0.26 * cos(i * 2.7))
				site.add_child(tree)


func daylight(site: Node3D, lamps: Array) -> void:
	# 왼쪽 창에서 바닥까지 볕이 드는 세 현장은 Site의 원래 태양 각도와 주변광 세기를 유지한다.
	var window_sun := site_key in ["country_house", "laundry", "diner"]
	for child in site.get_children():
		if child is DirectionalLight3D:
			child.light_color = Color(profile.sun)
			child.light_energy = profile.sun_energy
			if not window_sun:
				child.light_angular_distance = 1.45
				var pitch := 0.37 if site_key in ["motel", "mansion", "school"] else 0.59
				child.look_at_from_position(Vector3.ZERO, Vector3(0.92, -pitch, -0.46))
		elif child is WorldEnvironment:
			var env: Environment = child.environment
			env.ambient_light_color = Color(profile.sky)
			if not window_sun:
				env.ambient_light_energy = 0.39 if site_key not in ["pcroom", "casino", "motel"] else 0.27
			env.background_color = Color(profile.sky).lightened(0.21)
			env.ssao_radius = 0.68
			env.ssao_intensity = 2.15
			env.adjustment_contrast = 1.04
			env.adjustment_saturation = 1.0
			env.glow_intensity = 0.29
			if env.volumetric_fog_enabled:
				env.volumetric_fog_albedo = Color(profile.light)
				env.volumetric_fog_density = 0.006
		elif child is ReflectionProbe:
			child.intensity = 0.77
	# 한꺼번에 모든 점광원에서 그림자를 만들지 않는다.
	for i in lamps.size():
		var light: OmniLight3D = lamps[i]
		light.shadow_enabled = i < Settings.quality
		light.shadow_opacity = 0.72
		light.shadow_blur = 1.55
