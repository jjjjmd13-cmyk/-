extends Node
## 새 도면의 실제 걷는 거리로 통과 목표에 걸리는 시간을 어림한다. 길과 물건 값을 모두 아는 플레이라서 사람보다 빠르다.
## 특별 규칙은 셔터 마감, 젖는 시각, 꺼진 마루의 지연만 어림해 넣었다.
const C := 0.2
var cells := {}
func dist(from: Vector2i) -> Dictionary:
	var d := {from: 0.0}; var buckets := {0: [from]}; var k := 0; var top := 0
	while k <= top:
		for c in buckets.get(k, []):
			if ceili(d[c] * 10) < k: continue
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					if dx == 0 and dz == 0: continue
					var n: Vector2i = c + Vector2i(dx, dz)
					if not cells.has(n) or (dx and dz and not (cells.has(c + Vector2i(dx, 0)) and cells.has(c + Vector2i(0, dz)))): continue
					var v: float = d[c] + (1.4142 if dx and dz else 1.0)
					if v < d.get(n, INF) - 0.001:
						d[n] = v; var b := ceili(v * 10); top = maxi(top, b)
						if not buckets.has(b): buckets[b] = []
						buckets[b].append(n)
		k += 1
	return d
func stand(p: Vector3) -> Vector2i:
	var best := Vector2i.ZERO; var bd := INF
	for c in cells:
		var q := Vector2(c.x * C - p.x, c.y * C - p.z).length()
		if q < bd: bd = q; best = c
	return best
func _ready() -> void:
	var cfg = load("res://data/run_config.tres")
	var over := 0
	var speed := 4.25 * 0.85
	for site in Catalog.stages() + Catalog.jobs():
		if site.key == "arcade": continue
		var times := []; var back := 0.0; var fail := 0
		for s in 8:
			var lot = LotGenerator.make_stage(site.key, 300 + s, cfg, [])
			var layout = SiteLayout.for_lot(lot)
			cells = layout.walkable()
			var van := stand(Vector3(1.8, 0, 2.0))
			var from_van := dist(van)
			back = (from_van[stand(layout.containers.safe.pos + Vector3(0, 0, -0.8))] * C + 0.8)
			var closed: Dictionary = layout.walkable(false)
			var left := []
			var zones := RuleFlood.plan_zones(layout, cfg.flood_bursts) if site.get("rule") == "flood" else []
			for it in LotGenerator.contents(lot):
				if it.container in ["safe", "secret"]: continue
				var at := stand(it.pos)
				# 젖기 시작하는 시각(출발 후 초). 바닥의 물건은 물이 차면, 나머지는 위의 배관이 터지면 젖는다.
				var wet := INF
				for z in zones:
					if z.has("at") and z.area.has_point(Vector2(it.pos.x, -it.pos.z)): wet = 90.0 - z.at
				if zones and it.pos.y < 0.4: wet = minf(wet, 90.0 - 63.0)
				left.append({wet = wet, v = it.value * it.condition, at = at, big = Catalog.item(it.key).two_handed, slots = Catalog.item(it.key).bag_slots, extra = (1.0 if it.container else 0.0), door = not closed.has(at)})
			var slow := 0.0; var t := 0.0; var got := 0.0; var bag := 0; var held := 0.0; var pos := van; var door := false; var maps := {van: from_van}
			while got < lot.goal and t < 300 and (left or held > 0):
				var d: Dictionary = maps.get(pos, {})
				if d.is_empty(): d = dist(pos); maps[pos] = d
				var best = null; var score := 0.0; var worth := 0.0
				for it in left:
					if it.big and bag > 0 or bag + it.slots > 6: continue
					if it.big and site.get("rule") == "shutter" and t + d[it.at] * C / speed + from_van[it.at] * C / 2.3 > 42: continue
					var cost: float = d[it.at] * C / speed + 0.8 + it.extra + (3.0 if it.door and not door else 0.0)
					if it.big: cost += from_van[it.at] * C / 2.3 + 1
					else: cost += from_van[it.at] * C / speed * 0.4
					var v: float = it.v * maxf(cfg.soak_floor, 1.0 - cfg.soak_rate * maxf(0, t + d[it.at] * C / speed - it.wet)) if it.wet < INF else it.v
					if v / cost > score: score = v / cost; best = it; worth = v
				if best == null or got + held >= lot.goal:
					t += (from_van[pos] * C + 0.8) / speed + 1.0; got += held; held = 0; bag = 0; pos = van
					if best == null and not left: break
					continue
				left.erase(best)
				t += d[best.at] * C / speed + 0.8 + best.extra + (3.0 if best.door and not door else 0.0)
				door = door or best.door
				if best.big: t += from_van[best.at] * C / 2.3 + 1.0 + slow; got += worth; pos = van; slow = 1.0 if site.get("rule") == "floor" else 0.0
				else: held += worth; bag += best.slots; pos = best.at
			t += 1.0
			times.append(roundi(t))
			if t > 90 or got < lot.goal: fail += 1
		times.sort()
		over += fail
		print("%s\t귀환 %.1fm %.1fs\t목표까지 %s초\t초과 %d" % [site.name_ko, back, back / 4.25, times, fail])
	get_tree().quit(1 if over else 0)
