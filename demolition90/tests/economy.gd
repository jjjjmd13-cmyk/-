extends Node
## 가상 플레이어로 경제를 돌려 본다. 사람 플레이의 대체가 아니라 막힘과 폭주를 찾는 용도다.

func _ready() -> void:
	var cfg := RunConfig.load_default()
	for skill in [0.45, 0.65, 0.85]:
		for s in 4:
			seed(s + 1)
			print("숙련 %.2f  시드 %d  →  %s" % [skill, s, play(cfg, skill)])
	for ext in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(Profile.path(8) + ext)
	get_tree().quit()


func play(cfg: RunConfig, skill: float) -> String:
	var p := Profile.create(cfg, 8)
	p.d.seed = randi()
	p.d.lots.clear()
	p.skip_day()
	var free := 0
	var lost := 0
	var tier_at := {1: 0}
	for n in 400:
		if not p.d.active and p.free_job_open():
			p.take_free_job()
			free += 1
		if not p.d.active:
			var best := {}
			var best_v := 0.0
			for lot in p.d.lots:
				var guess: float = (lot.range_low + lot.range_high) * 0.4 * skill
				if lot.start_price <= p.cash() * 0.7 and guess - lot.start_price > best_v:
					best_v = guess - lot.start_price
					best = lot
			if best.is_empty():
				p.skip_day()
				continue
			var a := Auction.new(best, cfg, randi())
			var cap: float = min((best.range_low + best.range_high) * 0.4 * skill, p.cash() * 0.8)
			while a.outcome == "":
				if a.leader != "player" and a.next_price() <= cap:
					a.bid(p.cash())
				a.tick(0.25)
			if a.outcome != "won":
				p.lose_lot(best)
				lost += 1
				continue
			p.win_lot(best, a.price)
		var c := p.run_config()
		var time := 90.0 * skill
		var list := LotGenerator.contents(p.d.active.lot)
		list.sort_custom(func(x, y): return x.value > y.value)
		var got := []
		var units := 0
		var k := 0
		for it in list:
			var def := Catalog.item(it.key)
			var cost := 14.0 if def.two_handed else 6.0
			if it.container == "safe" or it.container == "secret":
				cost += 9.0 * c.tool_factor
			if time < cost or units + def.van_units > c.van_capacity:
				continue
			time -= cost
			units += def.van_units
			k += 1
			got.append({id = "s/%d/%d" % [n, k], key = it.key, value = it.value, condition = it.condition, authentic = it.authentic})
		p.begin_run()
		for id in p.settle(got):
			if p.appraise_fee(id) == 0 or p.appraise_fee(id) < p.cash() * 0.2:
				p.appraise(id)
			var it: Dictionary = p.d.items[id]
			if it.appraised and it.authentic and Catalog.item(it.key).rarity >= 4 and p.exhibit_ids().size() < cfg.ending_exhibits:
				p.exhibit(id)
			else:
				p.sell(id)
		for key in Catalog.upgrades():
			var next := p.next_level(key)
			if next and next.price < p.cash() * 0.35:
				p.buy_upgrade(key)
		if not tier_at.has(p.tier()):
			tier_at[p.tier()] = p.d.runs
		if p.can_end():
			return "결말 %d회 반출 (패찰 %d, 무료 의뢰 %d, 단계 해금 %s, 누적 %s)" % [p.d.runs, lost, free, tier_at, GameText.short(p.d.total_sales)]
	return "미완 %d회 (현금 %s, 누적 %s, 패찰 %d, 무료 %d, 해금 %s, 전시 %d)" % [p.d.runs, GameText.short(p.cash()), GameText.short(p.d.total_sales), lost, free, tier_at, p.exhibit_ids().size()]
