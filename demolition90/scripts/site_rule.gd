class_name SiteRule
extends Node3D
## 현장마다 하나씩 있는 특별 규칙. data/sites.json 의 "rule" 이름으로 고른다.
## Main이 반출 중인 물리 틱마다 tick()을 부르며, 시각은 항상 RunController의 남은 시간만 쓴다.
## 어떤 규칙도 빈손인 플레이어를 가두지 않는다.

signal notice(text: String)
signal sound(name: String)

const DOOR := Vector2(0.3, 3.3)  # 출입구 x 범위

var kind := ""
var run: RunController
var site: Site
var player: Player

var _hint_at := 0


static func create(p_kind: String) -> SiteRule:
	var rule: SiteRule
	match p_kind:
		"floor":
			rule = RuleFloor.new()
		"shutter":
			rule = RuleShutter.new()
		"flood":
			rule = RuleFlood.new()
		_:
			return null
	rule.kind = p_kind
	return rule


func setup(p_run: RunController, p_site: Site) -> void:
	run = p_run
	site = p_site
	_build()


func _build() -> void:
	pass


func tick(_delta: float) -> void:
	pass


## 화면 위쪽에 보여 줄 한 줄
func status() -> String:
	return ""


func speed_scale(_at: Vector3) -> float:
	return 1.0


func force_crouch(_at: Vector3) -> bool:
	return false


## 갈 수 없는 방향의 속도를 지운다.
func filter(_at: Vector3, velocity: Vector3, _delta: float) -> Vector3:
	return velocity


## 막힌 이유를 너무 자주 띄우지 않는다.
func _hint(key: String) -> void:
	if Time.get_ticks_msec() >= _hint_at:
		_hint_at = Time.get_ticks_msec() + 1800
		notice.emit(GameText.t(key))
		sound.emit("deny")
