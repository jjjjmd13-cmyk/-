class_name Auction
extends RefCounted
## NPC 경쟁 입찰. NPC는 공개된 참고 범위와 자기 성향만 본다. 플레이어의 현금과 실제 내용물은 모른다.

signal bid_placed(who: String, price: int)
signal ended(outcome: String)

const PERSONAS := [
	{key = "antique", likes = ["home", "antique", "museum", "mansion", "library"], limit = [1.0, 2.1], pace = [0.9, 2.0]},
	{key = "tech", likes = ["tech", "arcade", "medical", "cloth"], limit = [1.0, 2.1], pace = [0.8, 1.8]},
	{key = "rich", likes = ["luxury", "casino", "hotel", "cruise", "bank"], limit = [1.3, 2.4], pace = [0.4, 1.1]},
	{key = "rookie", likes = [], limit = [0.9, 1.5], pace = [1.2, 2.6]},
	{key = "teaser", likes = [], limit = [1.1, 1.8], pace = [0.5, 1.3]},
]

var lot: Dictionary
var config: RunConfig
var step: int
var price := 0
## "" 없음, "player", NPC 성향 이름
var leader := ""
var outcome := ""  # won / lost / unsold
var idle := 0.0
var npcs: Array = []
var folded := false

var _rng := RandomNumberGenerator.new()


func _init(p_lot: Dictionary, p_config: RunConfig, seed_value: int) -> void:
	lot = p_lot
	config = p_config
	_rng.seed = seed_value
	step = maxi(config.bid_step_min, int(lot.start_price * config.bid_step_ratio / 10000) * 10000)
	var site: Dictionary = Catalog.sites()[lot.site]
	var pool := PERSONAS.duplicate()
	for i in 2 + int(site.tier >= 2) + int(site.tier >= 4):
		var persona: Dictionary = pool.pop_at(_rng.randi_range(0, pool.size() - 1))
		var keen := 1.0
		for like in persona.likes:
			if like in site.pools:
				keen = 1.25
		npcs.append({key = persona.key, limit = int(lot.start_price * _rng.randf_range(persona.limit[0], persona.limit[1]) * keen), pace = persona.pace, wait = _rng.randf_range(1.0, 3.0)})


func next_price() -> int:
	return price + step if leader else lot.start_price


func block_reason(cash: int) -> String:
	if outcome:
		return "auction_over"
	if folded or leader == "player":
		return "already_leading"
	if next_price() > cash:
		return "not_enough_cash"
	return ""


func bid(cash: int) -> bool:
	if block_reason(cash):
		return false
	_place("player")
	return true


## 플레이어가 물러난다. 이미 최고가라면 물러날 수 없다.
func fold() -> bool:
	if outcome or leader == "player":
		return false
	folded = true
	_end("lost" if leader else "unsold")
	return true


func _place(who: String) -> void:
	price = next_price()
	leader = who
	idle = 0.0
	for npc in npcs:
		npc.wait = _rng.randf_range(npc.pace[0], npc.pace[1])
	bid_placed.emit(who, price)


func tick(delta: float) -> void:
	if outcome:
		return
	idle += delta
	if leader and idle >= config.bid_close_seconds:
		_end("won" if leader == "player" else "lost")
		return
	if not leader and idle >= config.bid_open_seconds:
		_end("unsold")
		return
	for npc in npcs:
		npc.wait -= delta
		if npc.wait <= 0 and leader != npc.key and next_price() <= npc.limit:
			_place(npc.key)
			return


func _end(result: String) -> void:
	outcome = result
	ended.emit(result)
