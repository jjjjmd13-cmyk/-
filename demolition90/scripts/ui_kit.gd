class_name UiKit
extends RefCounted
## 메뉴와 사무실이 함께 쓰는 모양.

const AMBER := Color(1, 0.74, 0.2)
const DIM := Color(0.68, 0.68, 0.66)
const GOOD := Color(0.62, 0.88, 0.6)
const BAD := Color(1, 0.46, 0.38)
const RARITY := [Color("b8b8b0"), Color("8fc98f"), Color("6fb0ee"), Color("c58cf0"), Color("ffb03b"), Color("ff6b6b")]


static func theme() -> Theme:
	var t := Theme.new()
	for state in [["normal", "2a2a2c", "45443f"], ["hover", "3b372c", "ffbd33"], ["pressed", "54451f", "ffbd33"], ["disabled", "1c1c1e", "2b2b2c"], ["focus", "00000000", "ffbd33"]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(state[1])
		box.border_color = Color(state[2])
		box.set_border_width_all(2)
		box.set_corner_radius_all(5)
		box.content_margin_left = 16
		box.content_margin_right = 16
		box.content_margin_top = 7
		box.content_margin_bottom = 8
		t.set_stylebox(state[0], "Button", box)
	t.set_font_size("font_size", "Button", 23)
	t.set_font_size("font_size", "Label", 23)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.45, 0.44))
	return t


static func label(parent: Node, text: String, size := 23, color := Color.WHITE, center := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


static func button(parent: Node, text: String, action: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = not enabled
	b.pressed.connect(action)
	parent.add_child(b)
	return b


static func row(parent: Node, gap := 10) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	parent.add_child(r)
	return r


static func column(parent: Node, gap := 10) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(c)
	return c


static func card(parent: Node, edge := Color("3a3935")) -> VBoxContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("1d1d1f")
	box.border_color = edge
	box.border_width_left = 5
	box.set_corner_radius_all(5)
	box.content_margin_left = 20
	box.content_margin_right = 16
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", box)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	return column(panel, 6)


static func clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


static func focus_first(node: Node) -> void:
	for b in node.find_children("*", "Button", true, false):
		if not b.disabled:
			b.grab_focus()
			return
