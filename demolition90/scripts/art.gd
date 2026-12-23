class_name Art
extends RefCounted
## 모델과 재질. EunhaArt/Parts 의 모델이 있으면 쓰고, 없으면 재질을 입힌 임시 도형을 만든다.

const PARTS := "res://EunhaArt/Parts/"

const COLORS := {
	wall = "d9d4c7", concrete = "8c867d", frame = "5c4433", glass = "ccdfe62e", black = "17171a",
	wood = "8a5a3a", metal = "8f9396", white = "e6e6e0", brick = "80543f", yellow = "e09e1f",
	cloth = "7a2e33", linen = "d6cfc2", screen = "0d1a22", lamp = "ffffff", dust = "ccc4b380", green = "3d6156",
	tile = "e0e0d9", dark = "33363d", marble = "e8e4dc", carpet = "7a3b36",
}
## 재질 이름 -> maps의 텍스처, 1m당 반복
const MAPS := {
	wall = ["wall", 0.35], concrete = ["wall", 0.3], frame = ["wood", 0.8], wood = ["wood", 0.7], metal = ["iron", 0.9],
	white = ["paint", 0.6], tile = ["floor", 0.55], dark = ["rubber", 0.6], marble = ["plastic", 0.25], carpet = ["cloth", 1.6],
	cloth = ["cloth", 2.0], linen = ["cloth", 1.8], green = ["paint", 0.6],
}

static var _mats := {}
static var _kits := {}


## 묶음 안의 각 모델은 단일 메시다. 원본 장면은 한 번만 풀고 인스턴스끼리 메시와 재질을 공유한다.
static func piece(kit: String, id: String) -> MeshInstance3D:
	if kit.is_empty():
		return null
	if not _kits.has(kit):
		var meshes := {}
		if has_part(kit):
			var source := part(kit)
			for node in source.find_children("*", "MeshInstance3D", true, false):
				meshes[String(node.name)] = node.mesh
			source.free()
		_kits[kit] = meshes
	var mesh: Mesh = _kits[kit].get(id)
	if mesh == null:
		return null
	var view := MeshInstance3D.new()
	view.name = id
	view.mesh = mesh
	return view


static func has_part(name: String) -> bool:
	return ResourceLoader.exists(PARTS + name + ".gltf")


static func part(name: String) -> Node3D:
	return (load(PARTS + name + ".gltf") as PackedScene).instantiate()


## tint가 있으면 텍스처 위에 색을 입힌다.
static func mat(key: String, tint := "") -> StandardMaterial3D:
	var id := key + tint
	if _mats.has(id):
		return _mats[id]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(tint if tint else COLORS.get(key, "808080"))
	m.roughness = 0.8
	if MAPS.has(key):
		var base: String = PARTS + "maps/" + MAPS[key][0]
		m.albedo_texture = load(base + ".jpg")
		m.normal_enabled = true
		m.normal_texture = load(base + "_n.jpg")
		m.normal_scale = 0.6
		m.roughness_texture = load(base + "_r.jpg")
		m.roughness = 1.0 if key != "marble" else 0.45
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * MAPS[key][1]
	if key == "metal":
		m.metallic = 0.6
	if m.albedo_color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if key in ["screen", "lamp"]:
		m.roughness = 0.2
		m.emission_enabled = true
		m.emission = Color(0.08, 0.3, 0.42) if key == "screen" else Color(0.8, 0.92, 1)
	_mats[id] = m
	return m


static func plain(color: Color, metallic := 0.0, roughness := 0.6) -> StandardMaterial3D:
	var id := "plain%s%.1f%.1f" % [color.to_html(), metallic, roughness]
	if not _mats.has(id):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.metallic = metallic
		m.roughness = roughness
		_mats[id] = m
	return _mats[id]


static func box(size: Vector3, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _node(mesh, material, pos)


static func cylinder(bottom: float, top: float, height: float, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = 20
	mesh.rings = 1
	return _node(mesh, material, pos)


static func ball(radius: float, material: Material, pos := Vector3.ZERO, squash := 1.0) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2 * squash
	mesh.radial_segments = 18
	mesh.rings = 9
	return _node(mesh, material, pos)


static func ring(inner: float, outer: float, material: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20
	mesh.ring_segments = 8
	return _node(mesh, material, pos)


static func _node(mesh: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = pos
	return node


static func shape(size: Vector3, pos := Vector3.ZERO) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = size
	node.shape = form
	node.position = pos
	return node


## 물건 모델. 원점은 크기 상자의 중심이다.
static func item(def: ItemDef) -> Node3D:
	if has_part(def.key):
		return part(def.key)
	for kit in ["Finds", "Curios", "Treasures"]:
		var view := piece(kit, "loot_" + def.key)
		if view != null:
			return view
	var root := Node3D.new()
	var s := def.size
	var c := def.color
	var body := plain(c)
	var dark := plain(c.darkened(0.55))
	var gold := plain(Color("d9ad40"), 0.8, 0.3)
	var steel := plain(Color("b3b8bd"), 0.8, 0.3)
	var paper := plain(Color("e6dfca"))
	match def.look:
		"book":
			root.add_child(box(s, body))
			root.add_child(box(Vector3(s.x * 0.96, s.y * 0.7, s.z * 0.98), paper, Vector3(s.x * 0.03, 0, 0)))
			root.add_child(box(Vector3(s.x * 0.5, 0.003, s.z * 0.3), gold, Vector3(0, s.y / 2, 0)))
		"roll":
			var tube := cylinder(s.y / 2, s.y / 2, s.x, body)
			tube.rotation.z = PI / 2
			root.add_child(tube)
			for x in [-0.32, 0.32]:
				var band := cylinder(s.y / 2 * 1.04, s.y / 2 * 1.04, s.x * 0.05, dark, Vector3(s.x * x, 0, 0))
				band.rotation.z = PI / 2
				root.add_child(band)
		"vase":
			var r := s.x / 2
			root.add_child(cylinder(r * 0.55, r, s.y * 0.45, body, Vector3(0, -s.y * 0.275, 0)))
			root.add_child(cylinder(r, r * 0.45, s.y * 0.35, body, Vector3(0, s.y * 0.125, 0)))
			root.add_child(cylinder(r * 0.45, r * 0.6, s.y * 0.2, body, Vector3(0, s.y * 0.4, 0)))
			root.add_child(cylinder(r * 1.01, r * 1.01, s.y * 0.03, dark, Vector3(0, -s.y * 0.05, 0)))
		"bottle":
			var r := s.x / 2
			root.add_child(cylinder(r, r, s.y * 0.6, body, Vector3(0, -s.y * 0.2, 0)))
			root.add_child(cylinder(r, r * 0.35, s.y * 0.15, body, Vector3(0, s.y * 0.175, 0)))
			root.add_child(cylinder(r * 0.35, r * 0.35, s.y * 0.25, dark, Vector3(0, s.y * 0.375, 0)))
			root.add_child(cylinder(r * 1.02, r * 1.02, s.y * 0.25, paper, Vector3(0, -s.y * 0.2, 0)))
		"jewel":
			var r := minf(s.x, s.z) / 2
			root.add_child(ring(r * 0.72, r, gold if c.get_luminance() > 0.45 else steel, Vector3(0, -s.y * 0.25, 0)))
			root.add_child(ball(r * 0.4, plain(c, 0.2, 0.08), Vector3(0, s.y * 0.1, r * 0.8)))
			for a in 5:
				root.add_child(ball(r * 0.14, plain(c.lightened(0.3), 0.2, 0.1), Vector3(sin(a * TAU / 5), 0, cos(a * TAU / 5)) * r * 0.85))
		"watch":
			root.add_child(cylinder(s.x / 2, s.x / 2, s.y * 0.35, steel if c.b > 0.6 else gold))
			root.add_child(cylinder(s.x * 0.42, s.x * 0.42, s.y * 0.37, paper))
			root.add_child(box(Vector3(0.004, s.y * 0.4, s.x * 0.3), dark, Vector3(0, 0, s.x * 0.12)))
			root.add_child(ring(s.x * 0.08, s.x * 0.14, steel, Vector3(0, 0, -s.x * 0.55)))
		"bar":
			root.add_child(box(s, plain(c, 0.8, 0.25)))
			root.add_child(box(Vector3(s.x * 0.5, 0.003, s.z * 0.4), dark, Vector3(0, s.y / 2, 0)))
		"statue":
			root.add_child(box(Vector3(s.x, s.y * 0.14, s.z), dark, Vector3(0, -s.y * 0.43, 0)))
			root.add_child(cylinder(s.x * 0.38, s.x * 0.22, s.y * 0.42, plain(c, 0.4, 0.4), Vector3(0, -s.y * 0.15, 0)))
			root.add_child(ball(s.x * 0.3, plain(c, 0.4, 0.4), Vector3(0, s.y * 0.1, 0), 0.8))
			root.add_child(ball(s.x * 0.2, plain(c, 0.4, 0.4), Vector3(0, s.y * 0.34, 0), 1.1))
		"frame":
			root.add_child(box(s, gold))
			root.add_child(box(Vector3(s.x * 0.84, s.y * 0.82, s.z * 1.06), body))
			root.add_child(box(Vector3(s.x * 0.84, s.y * 0.3, s.z * 1.1), dark, Vector3(0, -s.y * 0.26, 0)))
			root.add_child(ball(s.y * 0.09, plain(Color("f2d9a1")), Vector3(s.x * 0.18, s.y * 0.18, s.z * 0.5), 0.9))
		"globe":
			root.add_child(cylinder(s.x * 0.4, s.x * 0.15, s.y * 0.25, dark, Vector3(0, -s.y * 0.375, 0)))
			root.add_child(ball(s.x * 0.46, plain(c, 0.2, 0.3), Vector3(0, s.y * 0.08, 0), 0.85))
			root.add_child(ring(s.x * 0.45, s.x * 0.5, gold, Vector3(0, s.y * 0.08, 0)))
		"rock":
			for p in [[0, 0, 0, 0.5], [0.22, -0.1, 0.1, 0.32], [-0.2, -0.12, -0.12, 0.34], [0.05, 0.18, -0.1, 0.3]]:
				var lump := ball(s.x * p[3] * 0.95, body, Vector3(p[0] * s.x, p[1] * s.y, p[2] * s.z), 0.85)
				(lump.mesh as SphereMesh).radial_segments = 7
				(lump.mesh as SphereMesh).rings = 4
				root.add_child(lump)
		"cyl":
			root.add_child(cylinder(s.x / 2, s.x / 2, s.y * 0.8, plain(c, 0.4, 0.4)))
			root.add_child(cylinder(s.x * 0.4, s.x * 0.4, s.y, dark))
			root.add_child(cylinder(s.x * 0.1, s.x * 0.1, s.y * 1.05, gold))
		"gadget":
			root.add_child(box(Vector3(s.x, s.y * 0.8, s.z), body, Vector3(0, -s.y * 0.1, 0)))
			root.add_child(box(Vector3(s.x * 0.55, s.y * 0.25, s.z * 0.5), dark, Vector3(-s.x * 0.12, s.y * 0.37, 0)))
			for i in 3:
				root.add_child(cylinder(s.z * 0.06, s.z * 0.06, s.y * 0.12, gold, Vector3(s.x * 0.33, s.y * 0.34, s.z * (i * 0.25 - 0.25))))
		_:
			root.add_child(box(s, body))
			root.add_child(box(Vector3(s.x * 0.8, s.y * 0.5, s.z * 1.02), dark, Vector3(0, s.y * 0.12, 0)))
			for x in [-0.42, 0.42]:
				root.add_child(box(Vector3(s.x * 0.05, s.y * 1.01, s.z * 1.03), steel, Vector3(s.x * x, 0, 0)))
	return root
