class_name RunController
extends RefCounted
## 한 회차의 유일한 판정 기준: 남은 시간, 길게 누르기, 물건 위치, 최종 결과.
## 화면·소리·3D 물체는 여기서 나온 신호만 받아 표시한다.
## 시간은 정수 마이크로초로 계산해 프레임 사이에서 끝난 작업과 마감의 선후를 정확히 가린다.

signal stage_changed(stage: int)
signal item_moved(id: String, from: Loc, to: Loc)
signal item_damaged(id: String)
signal container_opened(container: String, item_ids: Array)
signal dismantled(id: String, part_ids: Array)
signal loaded(item_ids: Array, by_worker: bool)
signal finished(result: Dictionary)

enum Phase { READY, RUNNING, FINISHED }
enum Loc { WORLD, CONTAINED, BAG, HANDS, CARGO, LOST, DISMANTLED }

const US := 1_000_000.0

static var _run_counter := 0

var config: RunConfig
var run_id: String
var bid: int
var phase := Phase.READY
var remaining_us: int
var stage := 0
## id -> { key, def, value, condition, authentic, loc, container, pos, yaw }
var items := {}
## 이름 -> { kind, seconds, ... } (SiteLayout이 만든다)
var containers := {}
var opened := {}
## 비어 있거나 { kind, target, duration, elapsed } (us)
var hold := {}
## 직원이 옮기는 중인 물건 { id, elapsed }
var worker_job := {}
## 상차 직원이 집어 갈 수 있는 자리에 놓인 물건. 현장 장면이 매 틱 알려 준다.
var worker_queue: Array = []
var result := {}
var settle_count := 0

var _residue := 0.0
## 짐을 든 순서
var _carry_order: Array = []


func _init(p_config: RunConfig, contents: Array, p_containers: Dictionary, p_bid: int, p_run_id := "") -> void:
	config = p_config
	bid = p_bid
	containers = p_containers
	_run_counter += 1
	run_id = p_run_id if p_run_id else "RUN-%d-%d" % [int(Time.get_unix_time_from_system()), _run_counter]
	remaining_us = _us(config.run_seconds)
	for i in contents.size():
		var it: Dictionary = contents[i].duplicate()
		var key: String = it.key
		if items.has(id_of(key)):
			key += "#%d" % i
		it.def = Catalog.item(it.key)
		it.loc = Loc.CONTAINED if it.get("container") else Loc.WORLD
		items[id_of(key)] = it


## T04~T06: 간판은 적재됨, 가방에 게임팩과 0원 물건 3개, 14초 남음, 희귀팩 3억 원 고정.
func apply_safe_repro() -> void:
	assert(phase == Phase.READY)
	remaining_us = _us(config.repro_seconds)
	items[id_of("neon_sign")].loc = Loc.CARGO
	items[id_of("rare_pack")].value = config.repro_rare_value
	for i in 3:
		items[id_of("dummy%d" % (i + 1))] = {key = "dummy", def = Catalog.item("dummy"), value = 0, condition = 1.0, authentic = true, loc = Loc.WORLD, container = "", pos = Vector3.ZERO, yaw = 0.0}
		_move(id_of("dummy%d" % (i + 1)), Loc.BAG)
	_move(id_of("cartridge"), Loc.BAG)


func id_of(key: String) -> String:
	return run_id + "/" + key


static func _us(seconds: float) -> int:
	return roundi(seconds * US)


func remaining() -> float:
	return remaining_us / US


## 남은 소수 초는 올림해 표시한다.
func display_seconds() -> int:
	return ceili(remaining_us / US)


## 상태를 반영한 현재 가치
func worth(id: String) -> int:
	return roundi(items[id].value * items[id].condition)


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
	_pick_worker_job()
	while step > 0 and phase == Phase.RUNNING:
		var to_hold: int = hold.duration - hold.elapsed if hold else -1
		var to_worker: int = _us(config.worker_seconds) - worker_job.elapsed if worker_job else -1
		var worker_first := not worker_job.is_empty() and (not hold or to_worker < to_hold)
		var next := to_worker if worker_first else to_hold
		# 마감보다 엄격히 앞선 완료만 인정한다. 같은 시각이면 마감이 우선이다.
		if next >= 0 and next <= step and next < remaining_us:
			_spend(next)
			step -= next
			if worker_first:
				_complete_worker()
			else:
				_complete_hold()
		elif remaining_us <= step:
			remaining_us = 0
			hold = {}
			_update_stage()
			_finish("timeout")
		else:
			_spend(step)
			step = 0
	if phase == Phase.RUNNING:
		_update_stage()


func _spend(us: int) -> void:
	remaining_us -= us
	if hold:
		hold.elapsed += us
	if worker_job:
		worker_job.elapsed += us


## 여러 경계를 한 번에 지나도 신호는 최종 단계로 한 번만 보낸다.
func _update_stage() -> void:
	var now := 0
	for limit in config.stage_seconds:
		if remaining_us <= _us(limit):
			now += 1
	if now != stage:
		stage = now
		stage_changed.emit(stage)


# --- 상차 직원 ---------------------------------------------------------------

func _pick_worker_job() -> void:
	if worker_job and not (worker_job.id in worker_queue and items[worker_job.id].loc == Loc.WORLD):
		worker_job = {}
	if config.worker and not worker_job:
		for id in worker_queue:
			if items[id].loc == Loc.WORLD and cargo_units() + items[id].def.van_units <= config.van_capacity:
				worker_job = {id = id, elapsed = 0}
				return


func _complete_worker() -> void:
	var id: String = worker_job.id
	worker_job = {}
	if items[id].loc == Loc.WORLD and cargo_units() + items[id].def.van_units <= config.van_capacity:
		_move(id, Loc.CARGO)
		loaded.emit([id], true)


# --- 길게 누르기 -----------------------------------------------------------

func hold_block_reason(kind: String, target: String = "") -> String:
	match kind:
		"open":
			if hands_item():
				return "hands_full"
			if opened.has(target):
				return "already_open"
		"dismantle":
			if hands_item():
				return "hands_full"
			if items[target].loc != Loc.WORLD or items[target].def.parts.is_empty():
				return "unavailable"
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
			var box: Dictionary = containers[target]
			return box.seconds * (1.0 if box.kind == "drawer" else config.tool_factor)
		"dismantle":
			return config.dismantle_seconds * config.tool_factor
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
		"dismantle":
			_dismantle(done.target)
		"load":
			var ids := carried_ids()
			for id in ids:
				_move(id, Loc.CARGO)
			loaded.emit(ids, false)
		"leave":
			_finish("leave")


## 본체는 사라지고 부품만 남는다. 둘을 함께 가질 수 없다.
func _dismantle(id: String) -> void:
	var source: Dictionary = items[id]
	var ids := []
	for i in source.def.parts.size():
		var def := Catalog.item(source.def.parts[i])
		var part_id := "%s/%s%d" % [id, def.key, i]
		var value: int = roundi(def.value * float(source.value) / maxf(1, source.def.value))
		items[part_id] = {key = def.key, def = def, value = value, condition = source.condition, authentic = true, loc = Loc.WORLD, container = "", pos = source.pos, yaw = 0.0}
		ids.append(part_id)
	_move(id, Loc.DISMANTLED)
	dismantled.emit(id, ids)


# --- 물건 ------------------------------------------------------------------

func _move(id: String, to: Loc) -> void:
	var from: Loc = items[id].loc
	items[id].loc = to
	_carry_order.erase(id)
	if to in [Loc.BAG, Loc.HANDS]:
		_carry_order.append(id)
	item_moved.emit(id, from, to)


func ids_at(loc: Loc) -> Array:
	return items.keys().filter(func(id): return items[id].loc == loc)


func hands_item() -> String:
	for id in _carry_order:
		if items[id].loc == Loc.HANDS:
			return id
	return ""


## 든 순서대로. 마지막이 가장 최근에 든 물건이다.
func carried_ids() -> Array:
	return _carry_order.duplicate()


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


## 손에 든 것, 없으면 가방에 가장 최근에 넣은 물건.
func next_drop() -> String:
	if hands_item():
		return hands_item()
	return _carry_order[-1] if _carry_order else ""


func drop(id: String) -> bool:
	if phase != Phase.RUNNING or items[id].loc not in [Loc.BAG, Loc.HANDS]:
		return false
	cancel_hold()
	_move(id, Loc.WORLD)
	return true


## 부딪힌 속도와 물건의 약함으로 상태를 깎는다.
func hit(id: String, speed: float) -> void:
	if phase != Phase.RUNNING or items[id].loc != Loc.WORLD or speed <= config.damage_speed:
		return
	var loss: float = (speed - config.damage_speed) * config.damage_scale * items[id].def.fragile
	if loss < 0.01:
		return
	items[id].condition = maxf(0.05, items[id].condition - loss)
	item_damaged.emit(id)


## 젖은 물건의 상태를 조금씩 깎는다. 젖기 전 상태의 일정 비율 아래로는 내려가지 않는다.
func soak(id: String, loss: float) -> void:
	var it: Dictionary = items[id]
	if phase != Phase.RUNNING or it.loc != Loc.WORLD:
		return
	if not it.has("dry"):
		it.dry = it.condition
	it.condition = minf(it.condition, maxf(it.dry * config.soak_floor, it.condition - loss))


# --- 정산 ------------------------------------------------------------------

## 적재를 마친 물건을 창고로 넘길 형태로 돌려준다.
func cargo_instances() -> Array:
	return ids_at(Loc.CARGO).map(func(id):
		var it: Dictionary = items[id]
		return {id = id, key = it.key, value = it.value, condition = it.condition, authentic = it.authentic})


## 그때까지 적재한 것만 챙기고 끝낸다.
func abandon() -> void:
	if phase == Phase.RUNNING:
		_finish("abandon")


func _finish(reason: String) -> void:
	if phase == Phase.FINISHED:
		return
	phase = Phase.FINISHED
	hold = {}
	worker_job = {}
	settle_count += 1
	var secured := []
	var lost := []
	var sales := 0
	for id in items:
		match items[id].loc:
			Loc.CARGO:
				secured.append(id)
				sales += worth(id)
			Loc.BAG, Loc.HANDS:
				lost.append(id)
				items[id].loc = Loc.LOST
	_carry_order.clear()
	result = {
		transaction_id = "SETTLE-" + run_id, reason = reason, remaining = remaining(),
		secured = secured, lost = lost, bid = bid, sales = sales,
		profit = sales - bid, balance = config.start_cash - bid + sales,
	}
	finished.emit(result)
