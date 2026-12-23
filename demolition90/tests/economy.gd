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
	var lost := 0
	var jobs := 0
	var retries := 0
	var at := []
	for n in 600:
		if not p.d.active and p.d.lots and p.d.lots[0].retry > 0:
			p.take_retry()
			retries += 1
		if not p.d.active and p.d.lots:
			var lot: Dictionary = p.d.lots[0]
			# 시작가의 1.4배는 있어야 도전하고, 2.7배까지 따라간다.
			if p.cash() >= lot.start_price * 1.4:
				var a := Auction.new(lot, cfg, randi())
				while a.outcome == "":
					if a.leader != "player" and a.next_price() <= lot.start_price * 2.7:
						a.bid(p.cash())
					a.tick(0.25)
				if a.outcome == "won":
					p.win_lot(lot, a.price)
				else:
					p.lose_lot(lot)
					lost += 1
		if not p.d.active:
			p.take_job(p.jobs()[-1].key)
			jobs += 1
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
		if at.size() < p.d.stage:
			at.append("%d:%s" % [p.d.runs, GameText.short(p.cash())])
		if p.can_end():
			return "결말 %d회 반출 (패찰 %d, 의뢰 %d, 재도전 %d, 누적 %s, 특별 전시 %s)\n      통과 시점 %s" % [p.d.runs, lost, jobs, retries, GameText.short(p.d.total_sales), p.grand_ready(), at]
	return "미완 %d회 (단계 %d, 현금 %s, 의뢰 %d, 재도전 %d) %s" % [p.d.runs, p.d.stage, GameText.short(p.cash()), jobs, retries, at]
