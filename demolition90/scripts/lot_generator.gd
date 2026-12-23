class_name LotGenerator
extends RefCounted
## 매물과 내용물. 진위·상태·가격은 매물의 시드로 발견 전에 고정된다.

const ARCADE_ORDER := ["cartridge", "manual", "neon_sign", "handheld", "poster", "joystick", "board", "trophy", "crt", "coins", "rare_pack"]


static func make_lot(site_key: String, seed_value: int, scale := 1.0, free := false, taken_uniques: Array = []) -> Dictionary:
	var site: Dictionary = Catalog.sites()[site_key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lot/%s/%d" % [site_key, seed_value])
	var lot := {id = "LOT-%s-%d" % [site_key, seed_value], site = site_key, seed = seed_value, scale = scale, free = free, unique = "", kind = "", goal = 0, retry = 0, spent = 0}
	lot.plan_version = SiteLayout.PLAN_VERSION
	lot.start_price = 0 if free else int(site.start_price * scale / 10000) * 10000
	if not free and rng.randf() < [0, 0.08, 0.12, 0.25, 0.4][site.tier]:
		for def: ItemDef in Catalog.items().values():
			if def.unique_site == site_key and def.key not in taken_uniques:
				lot.unique = def.key
	_set_range(lot, rng)
	return lot


## 메인 현장. 통과 목표가 붙는다.
static func make_stage(site_key: String, seed_value: int, config: RunConfig, taken_uniques: Array) -> Dictionary:
	var lot := make_lot(site_key, seed_value, 1.0, false, taken_uniques)
	lot.kind = "main"
	lot.goal = _reach_goal(lot, config)
	return lot


## 통과하지 못한 현장의 무료 재도전. 배치가 바뀌고 이미 가져온 만큼 물건이 줄며, 남은 금액만 채우면 된다.
static func make_retry(old: Dictionary, seed_value: int, got: int, config: RunConfig, taken_uniques: Array) -> Dictionary:
	var lot := make_lot(old.site, seed_value, 1.0, false, taken_uniques)
	lot.kind = "main"
	lot.free = true
	lot.start_price = 0
	lot.retry = old.retry + 1
	lot.spent = old.spent + got
	lot.floor = int((old.goal - got) / _goal_ratio(lot, config) * 1.15)
	lot.goal = clampi(old.goal - got, 10_000, maxi(10_000, _reach_goal(lot, config)))
	return lot


static func _look(it: Dictionary) -> int:
	return roundi(it.value * it.condition)


static func _goal_ratio(lot: Dictionary, config: RunConfig) -> float:
	return config.first_goal_ratio if lot.site == Catalog.stages()[0].key else config.goal_ratio


static func _reach_goal(lot: Dictionary, config: RunConfig) -> int:
	var open := contents(lot).filter(func(i): return i.container not in ["safe", "secret"])
	open.sort_custom(func(a, b): return _look(a) > _look(b))
	var units := 0
	var total := 0
	var count := 0
	for it in open:
		var need: int = Catalog.item(it.key).van_units
		if count < config.goal_items and units + need <= config.van_capacity:
			units += need
			count += 1
			total += _look(it)
	return maxi(10_000, int(total * _goal_ratio(lot, config) / 10_000) * 10_000)


static func _set_range(lot: Dictionary, rng: RandomNumberGenerator) -> void:
	var total := 0
	for it in contents(lot):
		total += it.value if it.authentic else roundi(it.value * Profile.FAKE_RATIO)
	# 공개 정보: 실제 합계를 넓게 흐린 참고 범위
	lot.range_low = int(total * rng.randf_range(0.15, 0.4) / 10000) * 10000
	lot.range_high = int(total * rng.randf_range(1.0, 1.7) / 10000) * 10000


## 연습용: 시드 0의 은하오락실. 모든 물건이 기준 시세, 최상 상태다.
static func practice_lot() -> Dictionary:
	return {id = "PRACTICE", site = "arcade", seed = 0, scale = 1.0, free = false, unique = "", start_price = 700000, kind = "", goal = 0, retry = 0, spent = 0, range_low = 0, range_high = 0}


static func contents(lot: Dictionary) -> Array:
	var layout := SiteLayout.for_lot(lot)
	var out := []
	if lot.seed == 0:
		for i in ARCADE_ORDER.size():
			out.append(_instance(Catalog.item(ARCADE_ORDER[i]), layout.slots[i], 1.0, 1.0, true))
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("items/%s/%d" % [lot.site, lot.seed])
	var site: Dictionary = Catalog.sites()[lot.site]
	var base: float = site.start_price
	var small := []
	var big := []
	for def: ItemDef in Catalog.items().values():
		for pool in site.pools:
			if pool in def.pools:
				(big if def.two_handed else small).append(def)
				break
	var hidden_unique: bool = lot.unique != ""
	for slot in _shuffled(layout.slots, rng):
		var def: ItemDef
		if slot.prize and slot.container and hidden_unique and not Catalog.item(lot.unique).two_handed:
			def = Catalog.item(lot.unique)
			hidden_unique = false
		elif slot.big:
			if hidden_unique and Catalog.item(lot.unique).two_handed:
				def = Catalog.item(lot.unique)
				hidden_unique = false
			elif big and rng.randf() < 0.75:
				def = _near(big, base * rng.randf_range(0.3, 1.4), rng)
		elif slot.container and slot.prize:
			def = _near(small, base * rng.randf_range(0.9, 4.0), rng)
		elif slot.prize:
			def = _near(small, base * rng.randf_range(0.2, 1.2), rng) if rng.randf() < 0.85 else null
		elif rng.randf() < 0.62:
			def = _near(small, base * rng.randf_range(0.03, 0.45), rng)
		if def == null:
			continue
		var authentic: bool = rng.randf() >= def.fake_chance
		out.append(_instance(def, slot, rng.randf_range(0.8, 1.25) * lot.scale, snappedf(rng.randf_range(0.55, 1.0), 0.01), authentic))
	# 재도전: 지난번에 가져온 금액만큼 비싼 것부터 빠져 있다. 남은 목표를 채울 물건은 남긴다.
	var gone: int = lot.get("spent", 0)
	if gone > 0:
		var open := 0
		for it in out:
			if it.container not in ["safe", "secret"]:
				open += _look(it)
		var by_value := out.duplicate()
		by_value.sort_custom(func(a, b): return _look(a) > _look(b))
		for it in by_value:
			var easy: int = 0 if it.container in ["safe", "secret"] else _look(it)
			if _look(it) <= gone and it.key != lot.unique and (easy == 0 or open - easy >= lot.floor):
				gone -= _look(it)
				open -= easy
				out.erase(it)
	return out


static func _instance(def: ItemDef, slot: Dictionary, scale: float, condition: float, authentic: bool) -> Dictionary:
	return {key = def.key, value = roundi(def.value * scale / 1000) * 1000, condition = condition, authentic = authentic,
		container = slot.container, pos = slot.pos + Vector3.UP * (def.size.y / 2 + 0.004), yaw = slot.yaw}


## 목표 금액에 가까운 후보 몇 개 중에서 고른다.
static func _near(pool: Array, target: float, rng: RandomNumberGenerator) -> ItemDef:
	var sorted := pool.duplicate()
	sorted.sort_custom(func(a, b): return absf(log(a.value / target)) < absf(log(b.value / target)))
	return sorted[rng.randi_range(0, mini(3, sorted.size()) - 1)]


static func _shuffled(source: Array, rng: RandomNumberGenerator) -> Array:
	var out := source.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var keep = out[i]
		out[i] = out[j]
		out[j] = keep
	return out
