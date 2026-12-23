class_name RuleFlood
extends SiteRule
## 세탁소: 바닥에 물이 차올라 바닥의 물건부터 젖고, 이어서 천장 배관이 차례로 터져 그 아래 물건도 젖는다.
## 터지기 전에는 물방울이 먼저 떨어진다. 네 구역 중 한 곳은 끝까지 마른다. 서랍과 금고 안은 열기 전까지 안전하다.

const DRIP := 12.0  # 터지기 몇 초 전부터 물방울이 떨어지는지

## 터지는 순서대로 { area: Rect2(x, 입구에서 안쪽으로 잰 거리), at: 남은 시간, state, name }
var zones: Array = []
var level := 0.0

var _water: MeshInstance3D
var _started := false


## 터질 구역을 순서대로, 마지막에 끝까지 마르는 구역을 담아 돌려준다.
static func plan_zones(layout: SiteLayout, bursts: Array) -> Array:
	var d := layout.depth
	var split := d * 0.64
	var all := [
		{area = Rect2(-4.9, 0.1, 3.7, split - 0.1), name = "zone_window"},
		{area = Rect2(-1.2, 0.1, 2.8, split - 0.1), name = "zone_middle"},
		{area = Rect2(1.6, 0.1, 3.3, split - 0.1), name = "zone_counter"},
		{area = Rect2(-4.9, split, 9.8, d - split - 0.1), name = "zone_back"},
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("rule/%d" % layout.seed_of())
	var out := []
	for left in bursts:
		var zone: Dictionary = all.pop_at(rng.randi_range(0, all.size() - 1))
		zone.at = left
		zone.state = 0
		out.append(zone)
	return out + all


func _build() -> void:
	var all := plan_zones(site.layout, run.config.flood_bursts)
	for zone in all:
		_pipe(zone)
	zones = all.filter(func(z): return z.has("at"))
	var d := site.layout.depth
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.48, 0.52, 0.6)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.06
	m.metallic = 0.25
	_water = Art.box(Vector3(9.8, 0.01, d - 0.1), m, Vector3(0, 0, -d / 2))
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_water.visible = false
	add_child(_water)
	# 물이 새어 나가지 않게 문턱에 쌓은 모래주머니. 넘어 다닐 수 있다.
	for i in 6:
		var bag := Art.ball(0.27, Art.mat("linen", "9a8a68"), Vector3(DOOR.x + 0.25 + i * 0.5, 0.07, 0.02), 0.42)
		add_child(bag)


func _pipe(zone: Dictionary) -> void:
	var a: Rect2 = zone.area
	var c := a.get_center()
	var along_x := a.size.x > a.size.y
	var length := maxf(a.size.x, a.size.y) - 0.4
	var pipe := Art.cylinder(0.05, 0.05, length, Art.mat("metal"), Vector3(c.x, 2.98, -c.y))
	pipe.rotation = Vector3(0, 0, PI / 2) if along_x else Vector3(PI / 2, 0, 0)
	add_child(pipe)
	for k in [-0.3, 0.0, 0.3]:
		var joint := Art.box(Vector3(0.15, 0.15, 0.15), Art.mat("dark"), Vector3(c.x, 2.98, -c.y) + (Vector3.RIGHT if along_x else Vector3.BACK) * length * k)
		add_child(joint)
	zone.rain = _spray(zone, 260, a.size / 2 - Vector2(0.25, 0.25))
	zone.drip = _spray(zone, 14, Vector2(length / 2, 0.05) if along_x else Vector2(0.05, length / 2))


func _spray(zone: Dictionary, amount: int, half: Vector2) -> CPUParticles3D:
	var c: Vector2 = zone.area.get_center()
	var p := CPUParticles3D.new()
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.16, 0.012)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.88, 0.95, 0.65)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = m
	p.mesh = drop
	p.amount = amount
	p.lifetime = 0.72
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(half.x, 0.02, half.y)
	p.direction = Vector3.DOWN
	p.spread = 4
	p.gravity = Vector3(0, -9.8, 0)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.position = Vector3(c.x, 2.9, -c.y)
	p.emitting = false
	add_child(p)
	return p


func level_at(left: float) -> float:
	var c := run.config
	return c.flood_depth * clampf((c.flood_from - left) / (c.flood_from - c.flood_to), 0.0, 1.0)


func tick(delta: float) -> void:
	var left := run.remaining()
	level = level_at(left)
	_water.visible = level > 0.0
	_water.position.y = level
	if level > 0.0 and not _started:
		_started = true
		sound.emit("water")
		notice.emit(GameText.t("flood_start"))
	for zone in zones:
		if zone.state == 0 and left <= zone.at + DRIP:
			zone.state = 1
			zone.drip.emitting = true
			notice.emit(GameText.t("flood_drip") % GameText.t(zone.name))
		if zone.state == 1 and left <= zone.at:
			zone.state = 2
			zone.drip.emitting = false
			zone.rain.emitting = true
			sound.emit("water")
			notice.emit(GameText.t("flood_burst") % GameText.t(zone.name))
	for id in site.bodies:
		if wet(site.bodies[id].global_position, run.items[id].def.size.y):
			run.soak(id, run.config.soak_rate * delta)


func wet(at: Vector3, height: float) -> bool:
	if at.z > 0.0 or absf(at.x) > 5.0:
		return false
	if level > 0.02 and at.y - height / 2 < level - 0.02:
		return true
	return zones.any(func(z): return z.state == 2 and z.area.has_point(Vector2(at.x, -at.z)))


func speed_scale(at: Vector3) -> float:
	return run.config.water_speed if level > 0.08 and at.z < 0.0 else 1.0


func status() -> String:
	for zone in zones:
		if zone.state < 2:
			var text := GameText.t("flood_next") % [GameText.t(zone.name) if zone.state == 1 else "?", ceili(maxf(0.0, run.remaining() - zone.at))]
			return (GameText.t("flood_level") % roundi(level * 100) if level > 0.0 else GameText.t("flood_dry")) + "   ·   " + text
	return GameText.t("flood_level") % roundi(level * 100)
