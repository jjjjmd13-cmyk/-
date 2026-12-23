class_name RuleShutter
extends SiteRule
## 편의점: 출입구 셔터가 내려온다. 머리 높이 아래로 내려오면 큰 짐은 들고 나갈 수 없고, 사람은 몸을 낮춰 천천히 지난다.
## 끝까지 내려와도 사람은 지날 수 있다. 큰 짐은 셔터 밑이나 열린 창으로 던질 수 있다.

const TOP := 2.6
const SLAT := 0.12
## 큰 짐과 선 자세가 지날 수 있는 가장 낮은 높이
const TALL := 1.8

var gap := TOP

var _body: StaticBody3D
var _box := BoxShape3D.new()
var _col := CollisionShape3D.new()
var _slats: Array[MeshInstance3D] = []
var _phase := 0


func _build() -> void:
	_body = StaticBody3D.new()
	_body.collision_layer = Site.L_WORLD
	add_child(_body)
	_col.shape = _box
	_body.add_child(_col)
	var width := DOOR.y - DOOR.x
	var middle := (DOOR.x + DOOR.y) / 2
	for i in ceili((TOP - run.config.shutter_low) / SLAT) + 1:
		var slat := Art.box(Vector3(width, SLAT - 0.012, 0.045), Art.mat("yellow") if i == 0 else Art.mat("metal"), Vector3(middle, 0, 0))
		add_child(slat)
		_slats.append(slat)
	for x in [DOOR.x + 0.03, DOOR.y - 0.03]:
		add_child(Art.box(Vector3(0.06, TOP, 0.1), Art.mat("dark"), Vector3(x, TOP / 2, 0)))
	_place()


func gap_at(left: float) -> float:
	var c := run.config
	return lerpf(TOP, c.shutter_low, clampf((c.shutter_from - left) / (c.shutter_from - c.shutter_to), 0.0, 1.0))


func tick(_delta: float) -> void:
	gap = gap_at(run.remaining())
	_place()
	if _phase == 0 and gap < TOP:
		_phase = 1
		sound.emit("shutter")
		notice.emit(GameText.t("shutter_start"))
	elif _phase == 1 and gap < TALL:
		_phase = 2
		sound.emit("shutter")
		notice.emit(GameText.t("shutter_low"))


func _place() -> void:
	var height := maxf(0.02, TOP - gap)
	_box.size = Vector3(DOOR.y - DOOR.x, height, 0.06)
	_col.position = Vector3((DOOR.x + DOOR.y) / 2, TOP - height / 2, 0)
	_col.disabled = gap >= TOP
	for i in _slats.size():
		_slats[i].position.y = gap + SLAT * (i + 0.5)
		_slats[i].visible = _slats[i].position.y < TOP


func _under(at: Vector3, reach: float) -> bool:
	return absf(at.z) < reach and at.x > DOOR.x - 0.3 and at.x < DOOR.y + 0.3


## 낮은 셔터에 다가가거나 밑에 서 있으면 저절로 몸을 낮춘다.
func force_crouch(at: Vector3) -> bool:
	return gap < TALL and _under(at, 0.36)


func filter(at: Vector3, velocity: Vector3, delta: float) -> Vector3:
	if gap >= TALL or not run.hands_item() or _under(at, 0.36) or not _under(at + velocity * delta, 0.36):
		return velocity
	_hint("shutter_block")
	return Vector3(velocity.x, velocity.y, 0)


func status() -> String:
	return GameText.t("shutter_open" if gap >= TALL else "shutter_shut") % ("%.1f" % gap)
