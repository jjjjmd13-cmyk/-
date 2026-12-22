class_name LootBody
extends RigidBody3D
## 바닥이나 선반에 놓인 물건. 소유 상태는 RunController에만 있다.

var item_id := ""
var mesh_node: MeshInstance3D


func setup(id: String, def: ItemDef) -> void:
	item_id = id
	collision_layer = ArcadeSite.L_LOOT
	collision_mask = ArcadeSite.L_WORLD | ArcadeSite.L_LOOT
	continuous_cd = true
	mass = 8.0 if def.two_handed else 0.5
	mesh_node = make_mesh(def)
	add_child(mesh_node)
	add_child(ArcadeSite._shape(def.size))


static func make_mesh(def: ItemDef) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = def.color
	mat.roughness = 0.6
	var node := ArcadeSite._mesh(def.size, mat)
	if def.key == "neon_sign":
		mat.emission_enabled = true
		mat.emission = def.color * 0.5
		for side in [1, -1]:
			var label := Label3D.new()
			label.text = "★ GAME"
			label.font_size = 64
			label.pixel_size = 0.0035
			label.outline_size = 0
			label.position.z = side * (def.size.z / 2 + 0.004)
			label.rotation.y = 0.0 if side > 0 else PI
			node.add_child(label)
	elif def.key in ["cartridge", "rare_pack"]:
		var paper := StandardMaterial3D.new()
		paper.albedo_color = Color(0.9, 0.85, 0.7)
		node.add_child(ArcadeSite._offset(ArcadeSite._mesh(Vector3(0.17, 0.004, 0.1), paper), Vector3(0, def.size.y / 2, 0)))
		var star := Label3D.new()
		star.text = "★"
		star.font_size = 48
		star.pixel_size = 0.0015
		star.outline_size = 0
		star.modulate = Color(0.1, 0.1, 0.1)
		star.position.y = def.size.y / 2 + 0.005
		star.rotation.x = -PI / 2
		node.add_child(star)
	return node
