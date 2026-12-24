class_name GenericSite
extends Site
## 시드별 벽과 물건 자리는 SiteLayout이 정한다. 장식에는 별도 충돌체가 없다.
const InteriorStyle := preload("res://scripts/interior_style.gd")
## 원래 건물과 현장별 소품 묶음
const FINISH := {
	country_house = ["MainStreet", "Shops"],
	store = ["MainStreet", "Shops"],
	laundry = ["MainStreet", "Shops"],
	diner = ["MainStreet", "Shops"],
	pcroom = ["MainStreet", "Shops"],
	motel = ["City", "Shops"],
	school = ["City", "Shops"],
	hospital = ["City", "Shops"],
	department = ["City", "Shops"],
	hotel = ["City", "Shops"],
	casino = ["Grand", "Suites"],
	bank = ["Grand", "Suites"],
	mansion = ["Grand", "Suites"],
	museum = ["Grand", "Suites"],
	cruise = ["Grand", "Suites"],
	job_house = ["Jobs", "Suites"],
	job_storage = ["Jobs", "Suites"],
	job_office = ["Jobs", "Suites"],
	job_villa = ["Jobs", "Suites"],
}

var _finish: Array
var _style: InteriorStyle


## 건물 장식은 현장 좌표로 제작했다. 붕괴할 때 원래 벽을 따라 움직이도록 붙인다.
func _dress(parent: Node3D, section: String) -> bool:
	var kit: String = _finish[0]
	if not layout.plan.is_empty():
		if section in ["floor", "focus", "rooms"] or (layout.plan.get("deck", false) and section in ["west", "ceiling"]):
			kit = "RoutesA" if kit in ["MainStreet", "City"] else "RoutesB"
	var model := Art.piece(kit, section + "_" + str(layout.site.key))
	if model == null:
		return false
	model.position = -parent.position
	parent.add_child(model)
	return true


func _build_building() -> void:
	_finish = FINISH[layout.site.key]
	_style = InteriorStyle.new(layout.site.key)
	var d := layout.depth
	var floor_box := _solid(Vector3(10, 0.2, d), Vector3(0, -0.1, -d / 2), _style.surface("floor"), false)
	floor_box.name = "Floor"
	_dress(floor_box, "floor")
	var decorated := false
	var deck: bool = layout.plan.get("deck", false)
	for w in layout.walls:
		var wall := _solid(w.size, w.pos, _wall_mat(w.mat))
		var p: Vector3 = w.pos
		if w.mat == "frame":
			_style.windows(wall, p)
		elif w.mat == "glass":
			_style.closed_window(wall, w.size.z)
		if is_equal_approx(p.z, 0.0) and p.y > 2.6:
			_dress(wall, "entry")
		elif is_equal_approx(p.z, -d) and w.size.x > 9.0:
			_dress(wall, "office")
			if not layout.plan.is_empty():
				_dress(wall, "rooms")
				_dress(wall, "focus")
		elif is_equal_approx(p.x, 5.0):
			_dress(wall, "east")
		elif is_equal_approx(p.x, -5.0) and is_equal_approx(p.y, 0.45 if deck else 3.0):
			_dress(wall, "west")
		elif not layout.plan.is_empty():
			continue
		elif is_equal_approx(p.z, layout.back_z) and is_equal_approx(p.x, 1.8) and p.y > 2.2:
			decorated = _dress(wall, "focus")
		elif layout.site.template == "rooms" and is_equal_approx(p.x, 0.6) and is_zero_approx(p.z + w.size.z * 0.5):
			_dress(wall, "rooms")
	# 크루즈 산책 갑판은 난간만 두고 실내 선실 위까지만 지붕으로 덮는다.
	var roof_start := -2.22 if deck else -5.1
	var pieces := 4
	for i in pieces:
		var ceiling := _solid(Vector3(5.1 - roof_start, 0.16, d / pieces), Vector3((5.1 + roof_start) * 0.5, H + 0.08, -d * (i + 0.5) / pieces), _style.surface("ceiling"))
		if i == 1:
			_dress(ceiling, "ceiling")
	var trim := Art.mat("wood", _style.profile.trim)
	for w in layout.walls:
		if w.mat == "wall" and w.pos.y - w.size.y / 2 < 0.05 and w.size.y > 1:
			_fall.append(_deco(Vector3(w.size.x + 0.03, 0.12, w.size.z + 0.03), Vector3(w.pos.x, 0.06, w.pos.z), trim))
	for p in layout.props:
		_build_prop(p)
	_build_safe_stand()
	for p in layout.lamps:
		var tube := _style.lamp()
		tube.position = p
		add_child(tube)
		_fall.append(tube)
		var drop := 0.68 if _style.profile.pendant in ["paper", "weave", "lantern", "globe", "cone", "industrial"] else 0.44
		_add_lamp(p + Vector3.DOWN * drop, _style.profile.lamp_energy, 5.6, Color(_style.profile.light))
	_label(Catalog.text(layout.site, "name"), Vector3(1.8, 2.99, 0.28), 0, 74, Color(0.95, 0.85, 0.55))
	if not layout.plan.is_empty():
		for gate in layout.plan.gates:
			var sign_text: String = gate[5] if GameText.locale == "en" else gate[4]
			var pos := Vector3(gate[0], 2.465, -gate[1])
			var yaw: float = gate[2] * PI * 0.5
			var normal := Basis(Vector3.UP, yaw).z * 0.176
			var color := Color("ffe19e") if gate[6] else Color("f3f6ed")
			var font_size := 31 if sign_text.length() > 8 else 38
			_label(sign_text, pos + normal, yaw, font_size, color)
			_label(sign_text, pos - normal, yaw + PI, font_size, color)
		return
	_label("OFFICE" if GameText.locale == "en" else "관리실", Vector3(1.8, 2.43, layout.back_z + 0.212), 0, 40, Color(0.95, 0.9, 0.75))
	if decorated:
		return
	_fall.append(_deco(Vector3(0.75, 0.28, 0.03), Vector3(1.8, 2.42, layout.back_z + 0.1), Art.mat("dark")))
	for x in [1.03, 2.57]:
		for i in 11:
			_fall.append(_deco(Vector3(0.1, 0.2, 0.2), Vector3(x, 0.1 + i * 0.2, layout.back_z), Art.mat("yellow" if i % 2 == 0 else "black")))


func _wall_mat(kind: String) -> Material:
	if kind == "wall":
		return _style.surface("wall")
	if kind == "frame":
		return Art.mat("wood", _style.profile.trim)
	return super._wall_mat(kind)


func _build_light() -> void:
	super._build_light()
	_style.daylight(self, _lamps)
	if not layout.plan.is_empty():
		_style.landscape(self, layout.plan.get("deck", false))


func _solid(size: Vector3, pos: Vector3, material: Material, falls := true) -> StaticBody3D:
	var body := _hit_box(size, pos)
	body.add_child(Art.box(size, material))
	if falls:
		_fall.append(body)
	return body


func _deco(size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
	var node := Art.box(size, material, pos)
	add_child(node)
	return node


func _build_safe_stand() -> void:
	var at: Vector3 = layout.containers.safe.pos
	var stand := Art.part("Safe_Stand")
	stand.position = Vector3(at.x + 0.05, 0, at.z + 0.05)
	add_child(stand)
	_fall.append(stand)
	_hit_box(Vector3(1.3, 0.75, 0.75), stand.position + Vector3.UP * 0.375)


## 소품. 앞면은 로컬 +z.
func _build_prop(p: Dictionary) -> void:
	var s: Vector3 = p.size
	var body := _hit_box(s, p.pos + Vector3.UP * s.y / 2, p.yaw)
	_fall.append(body)
	var view := _style.prop(p.kind)
	if view == null:
		view = Art.piece(_finish[1], "prop_%s_%s" % [layout.site.key, p.kind])
	if view == null:
		view = Art.piece("Furniture", "prop_" + str(p.kind))
	if view != null:
		_style.desk_detail(view, p.kind)
		view.position.y = -s.y / 2
		body.add_child(view)
		return
	# 빠진 묶음이나 미등록 가구는 기존 대체 모델을 사용한다.
	var root := Node3D.new()
	root.position.y = -s.y / 2
	body.add_child(root)
	var wood := Art.mat("wood")
	var pale := Art.mat("wood", "b58a5c")
	var metal := Art.mat("metal")
	var add := func(size: Vector3, pos: Vector3, m: Material): root.add_child(Art.box(size, m, pos))
	match p.kind:
		"table", "desk", "gtable", "pcdesk":
			var top: Material = Art.mat("cloth", "1f6b45") if p.kind == "gtable" else pale
			add.call(Vector3(s.x, 0.06, s.z), Vector3(0, s.y - 0.03, 0), top)
			if p.kind == "gtable":
				add.call(Vector3(s.x * 0.7, s.y - 0.06, s.z * 0.5), Vector3(0, s.y / 2 - 0.03, 0), wood)
			for x in [-1, 1]:
				for z in [-1, 1]:
					add.call(Vector3(0.06, s.y - 0.06, 0.06), Vector3(x * (s.x / 2 - 0.05), s.y / 2 - 0.03, z * (s.z / 2 - 0.05)), metal if p.kind != "table" else wood)
			if p.kind == "pcdesk":
				for x in [-0.35, 0.35]:
					add.call(Vector3(0.5, 0.32, 0.03), Vector3(x, s.y + 0.27, -s.z / 2 + 0.1), Art.mat("black"))
					add.call(Vector3(0.46, 0.28, 0.01), Vector3(x, s.y + 0.27, -s.z / 2 + 0.122), Art.mat("screen"))
					add.call(Vector3(0.05, 0.12, 0.05), Vector3(x, s.y + 0.06, -s.z / 2 + 0.08), metal)
		"shelf", "rack", "bookshelf":
			var frame: Material = metal if p.kind == "rack" else wood
			for level in 4:
				add.call(Vector3(s.x, 0.04, s.z), Vector3(0, 0.05 + level * (s.y - 0.07) / 3, 0), frame)
			for x in [-1, 1]:
				add.call(Vector3(0.05, s.y, s.z), Vector3(x * (s.x / 2 - 0.025), s.y / 2, 0), frame)
			add.call(Vector3(s.x, s.y, 0.02), Vector3(0, s.y / 2, -s.z / 2 + 0.01), frame)
			var hues := ["6b2e2e", "2e4a6b", "8a7a4a"]
			for i in 14:
				var h := 0.16 + (i * 7 % 5) * 0.02
				add.call(Vector3(0.06, h, s.z * 0.6), Vector3(-s.x / 2 + 0.12 + (i % 7) * (s.x - 0.24) / 6, 0.07 + (1 + i / 7) * (s.y - 0.07) / 3 - (s.y - 0.07) / 3 + h / 2, 0), Art.plain(Color(hues[i % 5])))
		"bed", "sofa":
			var cloth := Art.mat("cloth", "7a3038") if p.kind == "sofa" else Art.mat("linen")
			add.call(Vector3(s.x, s.y * 0.5, s.z), Vector3(0, s.y * 0.25, 0), wood)
			add.call(Vector3(s.x - 0.04, s.y * 0.5, s.z - 0.04), Vector3(0, s.y * 0.75, 0), cloth)
			add.call(Vector3(s.x, 0.4, 0.12), Vector3(0, s.y + 0.18, -s.z / 2 + 0.06), wood if p.kind == "bed" else cloth)
			if p.kind == "bed":
				add.call(Vector3(s.x * 0.6, 0.1, 0.3), Vector3(0, s.y + 0.04, -s.z / 2 + 0.3), Art.mat("white"))
		"washer":
			add.call(s, Vector3(0, s.y / 2, 0), Art.mat("white"))
			var door := Art.cylinder(0.24, 0.24, 0.05, metal, Vector3(0, s.y * 0.48, s.z / 2))
			door.rotation.x = PI / 2
			root.add_child(door)
			var glass := Art.cylinder(0.18, 0.18, 0.06, Art.mat("screen"), Vector3(0, s.y * 0.48, s.z / 2))
			glass.rotation.x = PI / 2
			root.add_child(glass)
			add.call(Vector3(s.x * 0.9, 0.1, 0.02), Vector3(0, s.y * 0.9, s.z / 2 + 0.01), Art.mat("dark"))
		"case", "pedestal":
			add.call(Vector3(s.x, s.y - 0.05, s.z), Vector3(0, (s.y - 0.05) / 2, 0), Art.mat("marble", "f0ebe0") if p.kind == "pedestal" else wood)
			add.call(Vector3(s.x + 0.06, 0.05, s.z + 0.06), Vector3(0, s.y - 0.025, 0), Art.mat("dark") if p.kind == "case" else Art.mat("marble", "f0ebe0"))
			add.call(Vector3(s.x * 0.9, 0.3, 0.02), Vector3(0, s.y * 0.6, s.z / 2 + 0.005), Art.mat("screen") if p.kind == "case" else Art.plain(Color("b8912e"), 0.7, 0.3))
		"counter":
			add.call(Vector3(s.x - 0.08, s.y - 0.05, s.z - 0.08), Vector3(0, s.y / 2, 0), Art.mat("green"))
			add.call(Vector3(s.x, 0.05, s.z), Vector3(0, s.y - 0.025, 0), pale)
		"slots":
			add.call(Vector3(s.x, s.y, s.z), Vector3(0, s.y / 2, 0), Art.mat("cloth", "8a1f2e"))
			add.call(Vector3(s.x * 0.8, 0.35, 0.03), Vector3(0, s.y * 0.72, s.z / 2), Art.mat("screen"))
			add.call(Vector3(s.x * 0.9, 0.06, 0.05), Vector3(0, s.y * 0.45, s.z / 2), Art.plain(Color("d9ad40"), 0.8, 0.3))
		"tv":
			add.call(s, Vector3(0, s.y / 2, 0), wood)
			add.call(Vector3(s.x * 0.8, 0.05, 0.02), Vector3(0, s.y * 0.6, s.z / 2 + 0.01), metal)
		_:
			add.call(s, Vector3(0, s.y / 2, 0), pale)
			for y in [0.1, 0.9]:
				add.call(Vector3(s.x + 0.02, 0.05, s.z + 0.02), Vector3(0, s.y * y, 0), wood)
