class_name InputSetup
extends RefCounted
## 기본 키 배치와 키 재지정. 버튼은 키보드의 실제 위치로 저장한다.

const KEYS := {
	forward = KEY_W, back = KEY_S, left = KEY_A, right = KEY_D,
	run = KEY_SHIFT, crouch = KEY_CTRL, interact = KEY_E, drop = KEY_Q,
	flashlight = KEY_F, tool_1 = KEY_1, tool_2 = KEY_2, tool_3 = KEY_3,
	bag = KEY_TAB, pause = KEY_ESCAPE, leave = KEY_R,
}


static func apply() -> void:
	for action in KEYS:
		_bind(action, Settings.keys.get(action, KEYS[action]))
	if not InputMap.has_action("throw"):
		InputMap.add_action("throw")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("throw", click)


static func _bind(action: String, code: int) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action, event)


static func code_of(action: String) -> int:
	return Settings.keys.get(action, KEYS[action])


## 이미 쓰는 키라면 두 행동의 키를 맞바꾼다.
static func rebind(action: String, code: int) -> void:
	var old := code_of(action)
	for other in KEYS:
		if other != action and code_of(other) == code:
			Settings.keys[other] = old
	Settings.keys[action] = code
	apply()


static func reset() -> void:
	Settings.keys = {}
	apply()
