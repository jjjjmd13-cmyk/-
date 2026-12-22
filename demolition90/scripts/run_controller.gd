class_name RunController
extends RefCounted
## 한 회차의 유일한 판정 기준: 남은 시간, 길게 누르기, 물건 위치, 최종 결과.
## 화면·소리·3D 물체는 여기서 나온 신호만 받아 표시한다.
## 시간은 정수 마이크로초로 계산해 프레임 사이에서 끝난 작업과 마감의 선후를 정확히 가린다.

signal stage_changed(stage: int)
signal item_moved(id: String, from: Loc, to: Loc)
signal container_opened(container: String, item_ids: Array)
signal loaded(item_ids: Array)
signal finished(result: Dictionary)

enum Phase { READY, RUNNING, FINISHED }
enum Loc { WORLD, CONTAINED, BAG, HANDS, CARGO, LOST }

const US := 1_000_000.0

static var _run_counter := 0

var config: RunConfig
var run_id: String
var phase := Phase.READY
var cash: int
var remaining_us: int
var stage := 0
## id -> { key, def, value, loc, container }
var items := {}
var opened := {}
## 비어 있거나 { kind, target, duration, elapsed } (us)
var hold := {}
var result := {}
var settle_count := 0

var _residue := 0.0


func _init(p_config: RunConfig, contents: Dictionary = {}) -> void:
	config = p_config
	_run_counter += 1
	run_id = "RUN-%d-%d" % [int(Time.get_unix_time_from_system()), _run_counter]
	cash = config.start_cash - config.bid_price
	remaining_us = _us(config.run_seconds)
	for def in config.items:
		var inside: String = contents.get(def.key, "")
		_add_item(def.key, def, Loc.CONTAINED if inside else Loc.WORLD, inside)


## T04~T06: 간판은 적재됨, 가방에 게임팩과 0원 물건 3개, 14초 남음, 희귀팩 3억 원 고정.
func apply_safe_repro() -> void:
	assert(phase == Phase.READY)
	remaining_us = _us(config.repro_seconds)
	items[id_of("neon_sign")].loc = Loc.CARGO
	items[id_of("cartridge")].loc = Loc.BAG
	items[id_of("rare_pack")].value = config.repro_rare_value
	for i in 3:
		_add_item("dummy%d" % (i + 1), config.dummy_item, Loc.BAG, "")


func _add_item(key: String, def: ItemDef, loc: Loc, container: String) -> void:
	items[id_of(key)] = {key = key, def = def, value = def.value, loc = loc, container = container}


func id_of(key: String) -> String:
	return run_id + "/" + key


static func _us(seconds: float) -> int:
	return roundi(seconds * US)


func remaining() -> float:
	return remaining_us / US


## 남은 소수 초는 올림해 표시한다.
func display_seconds() -> int:
	return ceili(remaining_us / US)


func start() -> void:
	if phase != Phase.READY:
		return
	phase = Phase.RUNNING
	_update_stage()


func advance(delta: float) -> void:
	if phase != Phase.RUNNING:
		return
	var exact := delta * US + _residue
	var step := roundi(exact)
	_residue = exact - step
	while step > 0 and phase == Phase.RUNNING:
		var to_hold: int = hold.duration - hold.elapsed if hold else -1
		# 마감보다 엄격히 앞선 완료만 인정한다. 같은 시각이면 마감이 우선이다.
		if hold and to_hold <= step and to_hold < remaining_us:
			remaining_us -= to_hold
			step -= to_hold
			_complete_hold()
		elif remaining_us <= step:
			remaining_us = 0
			hold = {}
			_update_stage()
			_finish("timeout")
		else:
			remaining_us -= step
			if hold:
				hold.elapsed += step
			step = 0
	if phase == Phase.RUNNING:
		_update_stage()


## 여러 경계를 한 번에 지나도 신호는 최종 단계로 한 번만 보낸다.
func _update_stage() -> void:
	var now := 0
	for limit in config.stage_seconds:
		if remaining_us <= _us(limit):
			now += 1
	if now != stage:
		stage = now
		stage_changed.emit(stage)


# --- 길게 누르기 -----------------------------------------------------------

func hold_block_reason(kind: String, target: String = "") -> String:
	match kind:
		"open":
			if hands_item():
				return "hands_full"
			if opened.has(target):
				return "already_open"
		"load":
			var carried := carried_ids()
			if carried.is_empty():
				return "nothing_to_load"
			var units := cargo_units()
			for id in carried:
				units += items[id].def.van_units
			if units > config.van_capacity:
				return "van_full"
		"leave":
			if not carried_ids().is_empty():
				return "load_first"
	return ""


func hold_seconds(kind: String, target: String = "") -> float:
	match kind:
		"open":
			return config.safe_seconds if target == "safe" else config.drawer_seconds
		"load":
			return config.load_seconds
	return config.leave_seconds


func begin_hold(kind: String, target: String = "") -> bool:
	if phase != Phase.RUNNING or hold or hold_block_reason(kind, target):
		return false
	hold = {kind = kind, target = target, duration = _us(hold_seconds(kind, target)), elapsed = 0}
	return true


func cancel_hold() -> void:
	hold = {}


func hold_progress() -> float:
	return float(hold.elapsed) / hold.duration if hold else 0.0


func _complete_hold() -> void:
	var done := hold
	hold = {}
	if hold_block_reason(done.kind, done.target):
		return
	match done.kind:
		"open":
			opened[done.target] = true
			var out := []
			for id in items:
				if items[id].loc == Loc.CONTAINED and items[id].container == done.target:
					out.append(id)
			for id in out:
				_move(id, Loc.WORLD)
			container_opened.emit(done.target, out)
		"load":
			var ids := carried_ids()
			for id in ids:
				_move(id, Loc.CARGO)
			loaded.emit(ids)
		"leave":
			_finish("leave")


# --- 물건 ------------------------------------------------------------------

func _move(id: String, to: Loc) -> void:
	var from: Loc = items[id].loc
	items[id].loc = to
	item_moved.emit(id, from, to)


func ids_at(loc: Loc) -> Array:
	return items.keys().filter(func(id): return items[id].loc == loc)


func hands_item() -> String:
	var ids := ids_at(Loc.HANDS)
	return ids[0] if ids else ""


func carried_ids() -> Array:
	return ids_at(Loc.HANDS) + ids_at(Loc.BAG)


func bag_used() -> int:
	return _sum(Loc.BAG, "bag_slots")


func cargo_units() -> int:
	return _sum(Loc.CARGO, "van_units")


func _sum(loc: Loc, field: String) -> int:
	var total := 0
	for id in ids_at(loc):
		total += items[id].def.get(field)
	return total


func pick_block_reason(id: String) -> String:
	if phase != Phase.RUNNING or items[id].loc != Loc.WORLD:
		return "unavailable"
	if hands_item():
		return "hands_full"
	if not items[id].def.two_handed and bag_used() + items[id].def.bag_slots > config.bag_slots:
		return "bag_full"
	return ""


func pick(id: String) -> bool:
	if pick_block_reason(id):
		return false
	_move(id, Loc.HANDS if items[id].def.two_handed else Loc.BAG)
	return true


## 손에 든 것, 없으면 가방에 마지막으로 넣은 순서의 물건.
func next_drop() -> String:
	var ids := carried_ids()
	return "" if ids.is_empty() else (hands_item() if hands_item() else ids[-1])


func drop(id: String) -> bool:
	if phase != Phase.RUNNING or items[id].loc not in [Loc.BAG, Loc.HANDS]:
		return false
	cancel_hold()
	_move(id, Loc.WORLD)
	return true


# --- 정산 ------------------------------------------------------------------

func _finish(reason: String) -> void:
	if phase == Phase.FINISHED:
		return
	phase = Phase.FINISHED
	hold = {}
	settle_count += 1
	var secured := []
	var lost := []
	var sales := 0
	for id in items:
		var it: Dictionary = items[id]
		match it.loc:
			Loc.CARGO:
				secured.append(id)
				sales += it.value
			Loc.BAG, Loc.HANDS:
				lost.append(id)
				it.loc = Loc.LOST
	result = {
		transaction_id = "SETTLE-" + run_id, reason = reason, remaining = remaining(),
		secured = secured, lost = lost, bid = config.bid_price, sales = sales,
		profit = sales - config.bid_price, balance = cash + sales,
	}
	finished.emit(result)
