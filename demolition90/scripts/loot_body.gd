class_name LootBody
extends RigidBody3D
## 바닥이나 선반에 놓인 물건. 소유 상태는 RunController에만 있다.

signal landed(speed: float)

var item_id := ""
## 금고와 가벽에서 막 나온 물건은 금색으로 강조한다.
var gleam := false

## 놓거나 던진 뒤 첫 충돌 한 번만 파손을 계산한다.
var _armed := false
var _last_speed := 0.0


func setup(id: String, def: ItemDef) -> void:
	item_id = id
	collision_layer = Site.L_LOOT
	collision_mask = Site.L_WORLD | Site.L_LOOT
	continuous_cd = true
	mass = 8.0 if def.two_handed else 0.5
	contact_monitor = true
	max_contacts_reported = 2
	add_child(Art.item(def))
	add_child(Art.shape(def.size))
	body_entered.connect(_on_hit)


func arm() -> void:
	_armed = true


func _physics_process(_delta: float) -> void:
	_last_speed = maxf(linear_velocity.length(), _last_speed * 0.8)


func _on_hit(_other: Node) -> void:
	if _armed:
		_armed = false
		landed.emit(_last_speed)
