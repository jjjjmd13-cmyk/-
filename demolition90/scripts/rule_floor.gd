class_name RuleFloor
extends SiteRule
## 시골집: 양손 짐을 들고 지나간 마루가 꺼진다.
## 꺼진 칸은 빈손이나 가방만으로는 천천히 건널 수 있고, 큰 짐을 들고는 다시 지나갈 수 없다.

const CELL := 1.0
const ORIGIN := 0.3  # 출입구(폭 3 m)가 정확히 세 칸이 되게 맞춘다.
## 모서리만 스친 칸은 꺼지지 않는다.
const STRAIN := 0.45
const NONE := Vector2i(999, 999)

var broken := {}

var _cell := NONE
var _walked := 0.0
var _last := Vector3.ZERO
var _warned := false


func cell_of(p: Vector3) -> Vector2i:
	if p.z >= 0.0 or p.z <= -site.layout.depth or absf(p.x) >= 5.0:
		return NONE
	return Vector2i(floori((p.x - ORIGIN) / CELL), floori(p.z / CELL))


func tick(_delta: float) -> void:
	var at := player.position
	var cell := cell_of(at)
	if cell != _cell:
		if _walked >= STRAIN:
			_break(_cell)
		_cell = cell
		_walked = 0.0
	elif run.hands_item() and cell != NONE:
		_walked += Vector2(at.x - _last.x, at.z - _last.z).length()
		if not _warned:
			_warned = true
			notice.emit(GameText.t("floor_warn"))
	_last = at


func speed_scale(at: Vector3) -> float:
	return run.config.broken_floor_speed if broken.has(cell_of(at)) else 1.0


func filter(at: Vector3, velocity: Vector3, delta: float) -> Vector3:
	if not run.hands_item() or broken.is_empty():
		return velocity
	var out := velocity
	if _closed(at, Vector3(out.x, 0, 0) * delta):
		out.x = 0.0
	if _closed(at, Vector3(0, 0, out.z) * delta):
		out.z = 0.0
	if _closed(at, Vector3(out.x, 0, out.z) * delta):
		out.x = 0.0
	if out != velocity:
		_hint("floor_block")
	return out


func _closed(at: Vector3, move: Vector3) -> bool:
	var next := cell_of(at + move)
	return next != cell_of(at) and broken.has(next)


func status() -> String:
	return GameText.t("floor_status") % broken.size()


func _break(cell: Vector2i) -> void:
	if cell == NONE or broken.has(cell):
		return
	broken[cell] = true
	sound.emit("crack")
	player.shake = maxf(player.shake, 0.3)
	var hole := Node3D.new()
	hole.position = Vector3(ORIGIN + (cell.x + 0.5) * CELL, 0, (cell.y + 0.5) * CELL)
	add_child(hole)
	hole.add_child(Art.box(Vector3(0.9, 0.012, 0.92), Art.plain(Color(0.015, 0.012, 0.01), 0.0, 1.0), Vector3(0, 0.012, 0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	# 부러진 널빤지: 바깥 끝은 들리고 가운데가 내려앉는다. 충돌은 없다.
	for i in 4:
		for side in [-1, 1]:
			var length := rng.randf_range(0.26, 0.42)
			var tilt := rng.randf_range(0.1, 0.26)
			var plank := Art.box(Vector3(0.19, 0.022, length), Art.mat("wood", "8a5a38"), Vector3(-0.34 + i * 0.225, 0.02 + sin(tilt) * length / 2, side * (0.47 - length / 2)))
			plank.rotation = Vector3(-side * tilt, rng.randf_range(-0.1, 0.1), rng.randf_range(-0.08, 0.08))
			hole.add_child(plank)
