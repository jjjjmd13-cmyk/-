class_name Profile
extends RefCounted
## 저장 슬롯 하나의 사업 전체: 현금, 창고, 장비, 매물, 거래 내역.
## 돈과 소유권을 바꾸는 일은 모두 여기서 한 번만 일어나고 바로 저장한다.

const VERSION := 1
const FAKE_RATIO := 0.06
const RARITIES := 6

var config: RunConfig
var slot := -1
## 저장되는 모든 상태. 기본형만 담는다.
var d := {}
## 마지막 불러오기 결과: "", "backup", "broken"
var load_note := ""


static func create(p_config: RunConfig, p_slot := -1) -> Profile:
	var p := Profile.new()
	p.config = p_config
	p.slot = p_slot
	p.d = {
		version = VERSION, cash = p_config.start_cash, day = 1, seed = randi(), next_id = 1,
		items = {}, levels = {}, lots = [], active = {}, ledger = [], settled = {},
		codex = {}, uniques = [], total_sales = 0, runs = 0, best_profit = 0,
		ending = false, tutorial = false, last_report = [],
		stage = 0, cleared = [], main_lot = {}, last_run = {}, grand = false,
	}
	for key in Catalog.upgrades():
		p.d.levels[key] = 0
	p.new_day_lots()
	return p


# --- 저장 -------------------------------------------------------------------

static func path(p_slot: int) -> String:
	return "user://slot%d.sav" % p_slot


static func slot_exists(p_slot: int) -> bool:
	return FileAccess.file_exists(path(p_slot)) or FileAccess.file_exists(path(p_slot) + ".bak")


## 임시 파일에 쓰고 다시 읽어 확인한 뒤에만 정상본을 바꾼다. 직전 정상본은 .bak 으로 남는다.
func save() -> bool:
	if slot < 0:
		return true
	var target := path(slot)
	var payload := var_to_bytes(d)
	var file := FileAccess.open(target + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	file.store_line("D90SAVE %d %s" % [VERSION, _digest(payload)])
	file.store_buffer(payload)
	file.close()
	if _read(target + ".tmp").is_empty():
		return false
	var dir := DirAccess.open("user://")
	if not _read(target).is_empty():
		if FileAccess.file_exists(target + ".bak"):
			dir.remove(target + ".bak")
		dir.rename(target, target + ".bak")
	elif FileAccess.file_exists(target):
		dir.rename(target, target + ".broken")
	return dir.rename(target + ".tmp", target) == OK


static func _digest(bytes: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(bytes)
	return ctx.finish().hex_encode()


## 검증에 실패하면 빈 사전
static func _read(file_path: String) -> Dictionary:
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return {}
	var head := file.get_line().split(" ")
	if head.size() != 3 or head[0] != "D90SAVE" or int(head[1]) > VERSION:
		return {}
	var payload := file.get_buffer(file.get_length() - file.get_position())
	if _digest(payload) != head[2]:
		return {}
	var data = bytes_to_var(payload)
	return data if data is Dictionary else {}


## 정상본이 깨졌으면 직전 정상본을 쓴다. 둘 다 안 되면 null이며 파일은 그대로 둔다.
static func load_slot(p_config: RunConfig, p_slot: int) -> Profile:
	var note := ""
	var data := _read(path(p_slot))
	if data.is_empty():
		data = _read(path(p_slot) + ".bak")
		note = "backup"
	if data.is_empty():
		return null
	var p := create(p_config)
	for key in data:
		p.d[key] = data[key]
	p.slot = p_slot
	p.load_note = note
	if not data.has("stage"):
		# 1.0.0-rc1 저장본. 돈·물건·장비는 그대로 두고 메인 현장만 처음부터 시작한다.
		if p.d.ending:
			p.d.stage = Catalog.stages().size()
			p.d.grand = true
		p.new_day_lots()
	return p


# --- 돈 --------------------------------------------------------------------

func cash() -> int:
	return d.cash


## 같은 거래 ID는 한 번만 적용한다.
func _transact(id: String, kind: String, amount: int, item := "") -> bool:
	if d.settled.has(id) or d.cash + amount < 0:
		return false
	d.settled[id] = true
	d.cash += amount
	d.ledger.append({id = id, kind = kind, amount = amount, item = item, day = d.day, balance = d.cash})
	if d.ledger.size() > 200:
		d.ledger.pop_front()
	return true


func _next_id(prefix: String) -> String:
	d.next_id += 1
	return "%s-%d" % [prefix, d.next_id]


# --- 매물 -------------------------------------------------------------------

## 지금 도전할 메인 현장. 모두 통과했으면 빈 사전.
func stage_site() -> Dictionary:
	var all := Catalog.stages()
	return all[d.stage] if d.stage < all.size() else {}


## 결말 뒤 무한 모드에서는 날이 갈수록 매물이 비싸지고 값진 물건이 나온다.
func market_scale() -> float:
	return 1.0 if not d.ending else 1.0 + 0.05 * (d.day - d.get("ending_day", d.day))


## 결말 전에는 메인 현장 하나, 결말 뒤에는 열여섯 곳에서 뽑은 매물.
func new_day_lots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%d" % [d.seed, d.day])
	d.lots = []
	if not d.ending:
		var site := stage_site()
		if site.is_empty():
			return
		# 경매에서 져도 같은 건물이 남아 있어 답사한 내용이 그대로 쓸모 있다.
		if d.main_lot.get("site") != site.key:
			d.main_lot = LotGenerator.make_stage(site.key, rng.randi_range(1, 1 << 30), config, d.uniques)
		d.lots.append(d.main_lot)
		return
	var open := Catalog.stages()
	var picked := []
	# 낼 수 있는 매물을 최소 하나는 넣는다.
	var cheap := open.filter(func(s): return s.start_price * market_scale() <= d.cash)
	if cheap:
		cheap.sort_custom(func(a, b): return a.start_price > b.start_price)
		picked.append(cheap[rng.randi_range(0, mini(3, cheap.size()) - 1)])
	while picked.size() < mini(config.lots_per_day, open.size()):
		var site: Dictionary = open[rng.randi_range(0, open.size() - 1)]
		if site not in picked:
			picked.append(site)
	picked.sort_custom(func(a, b): return a.start_price < b.start_price)
	var taken: Array = d.uniques.duplicate()
	for site in picked:
		var lot := LotGenerator.make_lot(site.key, rng.randi_range(1, 1 << 30), market_scale(), false, taken)
		if lot.unique:
			taken.append(lot.unique)
		d.lots.append(lot)


## 언제든 받을 수 있는 작은 의뢰. 입찰금이 없고 벌이도 작다.
func jobs() -> Array:
	var limit: int = 4 if stage_site().is_empty() else stage_site().tier
	var open := Catalog.jobs().filter(func(s): return s.tier <= limit)
	return open.slice(-2)


func take_job(key: String) -> bool:
	if d.active or storage_full() or not jobs().any(func(s): return s.key == key):
		return false
	var lot := LotGenerator.make_lot(key, 1 + (hash("job/%d/%d" % [d.seed, d.next_id]) & 0x3fffffff), 1.0, true)
	lot.kind = "job"
	d.active = {lot = lot, price = 0, state = "won", cargo = [], run_id = _next_id("RUN")}
	save()
	return true


## 통과하지 못한 메인 현장에 무료로 다시 들어간다.
func take_retry() -> bool:
	if d.active or storage_full() or d.lots.is_empty() or d.lots[0].get("retry", 0) == 0:
		return false
	d.active = {lot = d.lots[0], price = 0, state = "won", cargo = [], run_id = _next_id("RUN")}
	d.lots = []
	save()
	return true


func win_lot(lot: Dictionary, price: int) -> bool:
	if d.active or lot not in d.lots or lot.get("retry", 0) > 0 or not _transact("BID-%s-%d" % [lot.id, d.day], "bid", -price, lot.site):
		return false
	d.lots.erase(lot)
	d.active = {lot = lot, price = price, state = "won", cargo = [], run_id = _next_id("RUN")}
	save()
	return true


func lose_lot(lot: Dictionary) -> void:
	d.lots.erase(lot)
	save()


func begin_run() -> void:
	d.active.state = "running"
	save()


## 적재가 확정될 때마다 기록해, 게임이 꺼져도 실은 물건은 남는다.
func record_cargo(instances: Array) -> void:
	if d.active:
		d.active.cargo = instances
		save()


## 반출 종료. 같은 회차는 한 번만 정산한다. 새로 얻은 물건 ID 목록을 돌려준다.
func settle(instances: Array) -> Array:
	if d.active.is_empty() or d.settled.has("SETTLE-" + d.active.run_id):
		return []
	d.settled["SETTLE-" + d.active.run_id] = true
	var ids := []
	for inst in instances:
		var id: String = inst.id
		if d.items.has(id):
			continue
		var noise := RandomNumberGenerator.new()
		noise.seed = hash(id)
		d.items[id] = {key = inst.key, value = inst.value, condition = inst.condition, authentic = inst.authentic,
			low = noise.randf_range(0.45, 0.8), high = noise.randf_range(1.15, 1.7),
			appraised = false, repaired = false, state = "storage", due = 0, cost = 0}
		ids.append(id)
		var def := Catalog.item(inst.key)
		if def.rarity == 5 and inst.key not in d.uniques:
			d.uniques.append(inst.key)
	d.runs += 1
	d.last_price = d.active.price
	_judge_stage(instances)
	d.active = {}
	_advance_day(true)
	save()
	return ids


## 메인 현장의 통과 여부. 감정 전 겉보기 시세로 판정하므로 위작 여부를 미리 알려 주지 않는다.
func _judge_stage(instances: Array) -> void:
	var lot: Dictionary = d.active.lot
	var got := 0
	for inst in instances:
		got += roundi(inst.value * inst.condition)
	d.last_run = {kind = lot.get("kind", ""), site = lot.site, goal = lot.get("goal", 0), got = got, passed = false}
	if d.last_run.kind != "main":
		return
	if got >= lot.goal:
		d.last_run.passed = true
		d.cleared.append({site = lot.site, day = d.day, haul = lot.spent + got, tries = lot.retry + 1})
		d.stage += 1
		d.main_lot = {}
	else:
		d.main_lot = LotGenerator.make_retry(lot, 1 + (hash("retry/" + d.active.run_id) & 0x3fffffff), got, config, d.uniques)


func skip_day() -> void:
	if d.active.is_empty():
		_advance_day(false)
		save()


func _advance_day(worked: bool) -> void:
	d.day += 1
	d.last_report = []
	for id in d.items.keys():
		if d.items[id].state == "listed" and d.day >= d.items[id].due:
			_resolve_listing(id)
	if worked:
		var income := exhibit_income()
		if income > 0 and _transact("SHOW-%d" % d.day, "exhibit", income):
			d.last_report.append({kind = "exhibit", item = "", amount = income})
	new_day_lots()


# --- 창고 -------------------------------------------------------------------

func level(key: String) -> int:
	return d.levels[key]


func level_value(key: String) -> float:
	return Catalog.upgrades()[key].levels[level(key)].value


func storage_ids() -> Array:
	return d.items.keys().filter(func(id): return d.items[id].state == "storage")


func exhibit_ids() -> Array:
	return d.items.keys().filter(func(id): return d.items[id].state == "exhibit")


func storage_full() -> bool:
	return d.items.size() >= int(level_value("business"))


## 겉으로 보이는 값
func look_value(id: String) -> int:
	return roundi(d.items[id].value * d.items[id].condition)


func true_value(id: String) -> int:
	return roundi(look_value(id) * (1.0 if d.items[id].authentic else FAKE_RATIO))


## 감정 전에는 범위의 아래쪽 값만 받는다.
func offer(id: String) -> int:
	if d.items[id].appraised:
		return true_value(id)
	return mini(roundi(look_value(id) * d.items[id].low), roundi(true_value(id) * 0.8))


func estimate(id: String) -> Array:
	return [roundi(look_value(id) * d.items[id].low), roundi(look_value(id) * d.items[id].high)]


func appraise_fee(id: String) -> int:
	if Catalog.item(d.items[id].key).rarity <= int(level_value("appraise")):
		return 0
	return maxi(1000, roundi(look_value(id) * config.appraise_fee_ratio / 1000) * 1000)


## 정보만 드러낸다. 진위와 가치는 이미 정해져 있어 다시 해도 같다.
func appraise(id: String) -> bool:
	var it: Dictionary = d.items[id]
	if it.appraised or it.state != "storage":
		return false
	var fee := appraise_fee(id)
	if fee > 0 and not _transact("APP-" + id, "appraise", -fee, it.key):
		return false
	it.cost += fee
	it.appraised = true
	if it.authentic:
		d.codex[it.key] = maxi(d.codex.get(it.key, 0), true_value(id))
	save()
	return true


func repair_target(id: String) -> float:
	return minf(0.98, d.items[id].condition + 0.35)


func repair_cost(id: String) -> int:
	return maxi(1000, roundi(d.items[id].value * (repair_target(id) - d.items[id].condition) * config.repair_cost_ratio / 1000) * 1000)


func can_repair(id: String) -> bool:
	var it: Dictionary = d.items[id]
	return it.state == "storage" and it.appraised and not it.repaired and it.condition < 0.95


func repair(id: String) -> bool:
	if not can_repair(id):
		return false
	var cost := repair_cost(id)
	if not _transact("FIX-" + id, "repair", -cost, d.items[id].key):
		return false
	d.items[id].condition = repair_target(id)
	d.items[id].repaired = true
	d.items[id].cost += cost
	if d.items[id].authentic:
		d.codex[d.items[id].key] = maxi(d.codex.get(d.items[id].key, 0), true_value(id))
	save()
	return true


func sell(id: String) -> bool:
	if not d.items.has(id) or d.items[id].state != "storage":
		return false
	var price := offer(id)
	if not _transact("SELL-" + id, "sell", price, d.items[id].key):
		return false
	d.items.erase(id)
	d.total_sales += price
	save()
	return true


## 온라인 경매. 결과가 나올 때까지 판매와 전시가 잠긴다.
func list_item(id: String) -> bool:
	if not d.items.has(id) or d.items[id].state != "storage" or not d.items[id].appraised or not d.items[id].authentic:
		return false
	if Catalog.item(d.items[id].key).rarity < 2:
		return false
	d.items[id].state = "listed"
	d.items[id].due = d.day + config.listing_days
	d.items[id].listing = _next_id("LIST")
	save()
	return true


func listing_fee() -> float:
	return 0.05 if level("business") >= 2 else config.listing_fee_ratio


func _resolve_listing(id: String) -> void:
	var it: Dictionary = d.items[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(it.listing + id)
	if rng.randf() < 0.22:
		it.state = "storage"
		d.last_report.append({kind = "unsold", item = it.key, amount = 0})
		return
	var gross := roundi(true_value(id) * rng.randf_range(1.0, 1.6))
	var net := gross - roundi(gross * listing_fee())
	if _transact("SELL-" + id, "auction", net, it.key):
		d.items.erase(id)
		d.total_sales += net
		d.last_report.append({kind = "sold", item = it.key, amount = net})


func exhibit(id: String) -> bool:
	if not d.items.has(id) or d.items[id].state != "storage" or not d.items[id].appraised or not d.items[id].authentic:
		return false
	d.items[id].state = "exhibit"
	save()
	return true


func unexhibit(id: String) -> bool:
	if not d.items.has(id) or d.items[id].state != "exhibit":
		return false
	d.items[id].state = "storage"
	save()
	return true


func exhibit_income() -> int:
	var total := 0
	for id in exhibit_ids():
		total += true_value(id)
	return roundi(total * config.exhibit_income_ratio / 1000) * 1000


# --- 성장과 결말 ---------------------------------------------------------------

func next_level(key: String) -> Dictionary:
	var levels: Array = Catalog.upgrades()[key].levels
	return levels[level(key) + 1] if level(key) + 1 < levels.size() else {}


func buy_upgrade(key: String) -> bool:
	var next := next_level(key)
	if next.is_empty() or not _transact("UP-%s-%d" % [key, level(key) + 1], "upgrade", -next.price, key):
		return false
	d.levels[key] += 1
	save()
	return true


## 현재 장비를 반영한 회차 규칙. 제한 시간은 바꾸지 않는다.
func run_config() -> RunConfig:
	var c: RunConfig = config.duplicate()
	c.bag_slots = int(level_value("bag"))
	c.van_capacity = int(level_value("vehicle"))
	c.tool_factor = level_value("tool")
	c.light_level = level("light")
	c.worker = level("business") >= 1
	if level("bag") >= 2:
		c.carry_speed *= 1.3
	return c


func can_end() -> bool:
	return not d.ending and stage_site().is_empty()


func finish_story() -> bool:
	if not can_end():
		return false
	d.ending = true
	d.ending_day = d.day
	d.grand = grand_ready()
	new_day_lots()
	save()
	return true


## 선택 목표: 자체 경매장과 전설·유일 진품 전시. 이루면 결말에 특별 전시가 더해진다.
func grand_progress() -> Dictionary:
	var count := 0
	for id in exhibit_ids():
		if Catalog.item(d.items[id].key).rarity >= 4:
			count += 1
	return {exhibits = count, need = config.ending_exhibits, house = level("business") >= 2}


func grand_ready() -> bool:
	var p := grand_progress()
	return p.house and p.exhibits >= p.need


## 결말 뒤에 조건을 채운 경우
func open_grand() -> bool:
	if d.grand or not d.ending or not grand_ready():
		return false
	d.grand = true
	save()
	return true
