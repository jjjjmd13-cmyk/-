class_name InputSetup
extends RefCounted
## 기본 키 배치. 같은 이름의 입력이 이미 있으면 그대로 둔다.

const KEYS := {
	forward = KEY_W, back = KEY_S, left = KEY_A, right = KEY_D,
	run = KEY_SHIFT, crouch = KEY_CTRL, interact = KEY_E, drop = KEY_Q,
	flashlight = KEY_F, tool_1 = KEY_1, tool_2 = KEY_2, tool_3 = KEY_3,
	bag = KEY_TAB, pause = KEY_ESCAPE, leave = KEY_R,
}


static func apply() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		var event := InputEventKey.new()
		event.physical_keycode = KEYS[action]
		InputMap.action_add_event(action, event)
	if not InputMap.has_action("throw"):
		InputMap.add_action("throw")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("throw", click)
