class_name ArcadeSite
extends Site
## 은하오락실. 겉모습은 EunhaArt의 모델, 충돌은 보이지 않는 상자다.


func _build_building() -> void:
	var interior := Art.part("Interior")
	add_child(interior)
	for node in interior.find_child("Structure", true, false).get_children() + interior.find_children("Pillar_*", "Node3D", true, false):
		if node.name != "Ground":
			_fall.append(node)
	for bundle in ["Machines", "Fluorescents", "Fixed_Furniture"]:
		var model := Art.part(bundle)
		add_child(model)
		var top := model
		while top.get_child_count() == 1:
			top = top.get_child(0)
		for node in top.get_children():
			_fall.append(node)
	# 바닥, 앞벽(출입구 x 0.3~3.3), 뒷벽(사무실 문 x 1.1~2.5), 옆벽
	for b in [
		[Vector3(10, 0.2, 15.6), Vector3(0, -0.1, -7.8)],
		[Vector3(5.3, H, 0.2), Vector3(-2.35, H / 2, 0)], [Vector3(1.7, H, 0.2), Vector3(4.15, H / 2, 0)], [Vector3(3.0, 0.6, 0.2), Vector3(1.8, 2.9, 0)],
		[Vector3(6.1, H, 0.2), Vector3(-1.95, H / 2, -12)], [Vector3(2.5, H, 0.2), Vector3(3.75, H / 2, -12)], [Vector3(1.4, 1.0, 0.2), Vector3(1.8, 2.7, -12)],
		[Vector3(0.2, H, 15.6), Vector3(5, H / 2, -7.8)], [Vector3(0.2, H, 3.6), Vector3(0.6, H / 2, -13.8)], [Vector3(4.6, H, 0.2), Vector3(2.8, H / 2, -15.6)],
		[Vector3(0.2, 0.9, 12), Vector3(-5, 0.45, -6)], [Vector3(0.2, 0.4, 12), Vector3(-5, 3.0, -6)],
		[Vector3(10.2, 0.16, 15.8), Vector3(0, H + 0.08, -7.8)],
		[Vector3(0.04, 1.9, 2.4), Vector3(-5, 1.85, -4.6)], [Vector3(0.04, 1.9, 2.4), Vector3(-5, 1.85, -7.45)],
		[Vector3(2.5, 0.96, 1.0), Vector3(-2.6, 0.48, -1.55)], [Vector3(0.7, 0.6, 1.4), Vector3(4.25, 0.3, -1.95)],
		[Vector3(0.6, 0.6, 0.6), Vector3(-4.45, 0.3, -11.4)], [Vector3(1.3, 0.75, 0.75), Vector3(3.3, 0.375, -12.5)],
		[Vector3(0.5, 1.0, 1.6), Vector3(4.6, 0.5, -14.6)],
	]:
		_hit_box(b[0], b[1])
	# 첫째와 넷째 창은 열려 있어 짐을 던질 수 있다.
	for z in [-0.3, -3.2, -6.0, -8.9, -11.7]:
		_hit_box(Vector3(0.24, 1.9, 0.5), Vector3(-5, 1.85, z))
	for p in [Vector2(-4.6, -3.2), Vector2(-4.6, -6.0), Vector2(4.6, -3.2), Vector2(4.6, -6.0), Vector2(4.6, -9.7)]:
		_hit_box(Vector3(0.45, H, 0.45), Vector3(p.x, H / 2, p.y))
	for z in [-4.1, -5.0, -6.9, -7.8]:
		_hit_box(Vector3(0.8, 1.85, 0.78), Vector3(-4.16, 0.925, z))
	for z in [-4.1, -5.0, -6.9, -7.8, -8.7]:
		_hit_box(Vector3(0.8, 1.85, 0.78), Vector3(4.16, 0.925, z))
	for x in [-3.3, -2.4, -1.2, -0.3]:
		_hit_box(Vector3(0.78, 1.85, 0.8), Vector3(x, 0.925, -11.41))
	for p in [Vector3(-3.1, 0, -4.1), Vector3(-3.0, 0, -5.1), Vector3(-3.1, 0, -7.0), Vector3(3.2, 0, -4.2), Vector3(3.1, 0, -6.9), Vector3(3.2, 0, -8.6), Vector3(-2.3, 0, -10.4), Vector3(-0.4, 0, -10.5)]:
		_stool(p)
	for spec in [[Vector3(1.8, 2.69, -3), 1.1], [Vector3(1.8, 2.69, -7), 1.1], [Vector3(-2.4, 2.69, -9.5), 0.95], [Vector3(-2.4, 2.69, -4.5), 0.8]]:
		_add_lamp(spec[0], spec[1], 5.2)
	_add_lamp(Vector3(2.8, 2.69, -13.9), 0.95, 3.6, Color(1, 0.82, 0.65))
	# CRT 불빛
	for p in [Vector3(-3.4, 1.4, -5.8), Vector3(3.4, 1.4, -6.8), Vector3(-1.8, 1.4, -10.7)]:
		_add_lamp(p, 0.45, 2.6, Color(0.3, 0.7, 1.0))
