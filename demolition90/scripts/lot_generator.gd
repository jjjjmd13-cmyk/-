class_name LotGenerator
extends RefCounted
## 매물과 내용물. 진위·상태·가격은 매물의 시드로 발견 전에 고정된다.

const ARCADE_ORDER := ["cartridge", "manual", "neon_sign", "handheld", "poster", "joystick", "board", "trophy", "crt", "coins", "rare_pack"]


static func make_lot(site_key: String, seed_value: int, scale := 1.0, free := false, taken_uniques: Array = []) -> Dictionary:
	var site: Dictionary = Catalog.sites()[site_key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("lot/%s/%d" % [site_key, seed_value])
	var lot := {id = "LOT-%s-%d" % [site_key, seed_value], site = site_key, seed = seed_value, scale = scale, free = free, unique = ""}
	lot.start_price = 0 if free else int(site.start_price * scale / 10000) * 10000
	if not free and rng.randf() < [0, 0.08, 0.12, 0.25, 0.4][site.tier]:
		for def: ItemDef in Catalog.items().values():
			if def.unique_site == site_key and def.key not in taken_uniques:
				lot.unique = def.key
	var total := 0
	for it in contents(lot):
		total += it.value if it.authentic else roundi(it.value * Profile.FAKE_RATIO)
	# 공개 정보: 실제 합계를 넓게 흐린 참고 범위
	lot.range_low = int(total * rng.randf_range(0.15, 0.4) / 10000) * 10000
	lot.range_high = int(total * rng.randf_range(1.0, 1.7) / 10000) * 10000
	return lot


## 연습용: 시드 0의 은하오락실. 모든 물건이 기준 시세, 최상 상태다.
static func practice_lot() -> Dictionary:
	return {id = "PRACTICE", site = "arcade", seed = 0, scale = 1.0, free = false, unique = "", start_price = 700000, range_low = 0, range_high = 0}


static func contents(lot: Dictionary) -> Array:
	var layout := SiteLayout.build(lot.site, lot.seed)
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
