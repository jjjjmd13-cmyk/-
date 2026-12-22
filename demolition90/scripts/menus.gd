class_name Menus
extends CanvasLayer
## 시작·일시정지·결과 화면. 결과 화면은 확정된 결과를 표시만 한다.

signal chosen(action: String)

var current := ""
var _root := ColorRect.new()
var _column: VBoxContainer
var _data: Variant


func _init() -> void:
	layer = 10
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	hide()


func open(menu: String, data: Variant = null) -> void:
	current = menu
	_data = data
	_rebuild()
	show()


func close() -> void:
	current = ""
	hide()


func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	_root.color = Color(0.06, 0.06, 0.07, 1.0 if current == "title" else 0.86)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_column = VBoxContainer.new()
	_column.custom_minimum_size.x = 700
	_column.add_theme_constant_override("separation", 12)
	center.add_child(_column)
	match current:
		"title":
			_title()
		"pause":
			_text(GameText.t("paused"), 52)
			_button("resume")
			_button("restart")
			_button("to_menu")
			_options()
		"result":
			_result()
	for c in _column.get_children():
		if c is Button:
			c.grab_focus()
			break


func _title() -> void:
	var cfg: RunConfig = _data
	_text(GameText.t("title"), 72, Color(1, 0.76, 0.2))
	_text(GameText.t("subtitle"), 26)
	_text(GameText.t("menu_info") % [GameText.won(cfg.start_cash), GameText.won(cfg.bid_price)], 26)
	_button("new_run")
	_button("repro")
	_text(GameText.t("repro_note"), 20, Color(0.7, 0.7, 0.7))
	_options()
	_button("quit")


func _options() -> void:
	_toggle(GameText.t("language"), func(): GameText.locale = "ko" if GameText.locale == "en" else "en")
	_toggle(GameText.t("shake") % GameText.on_off(GameText.reduce_shake), func(): GameText.reduce_shake = not GameText.reduce_shake)
	_toggle(GameText.t("flash") % GameText.on_off(GameText.reduce_flash), func(): GameText.reduce_flash = not GameText.reduce_flash)
	_slider("sens", 0.02, 0.4, GameText.sensitivity, func(v): GameText.sensitivity = v)
	_slider("vol", 0.0, 1.0, GameText.volume, func(v): GameText.volume = v)


func _result() -> void:
	var run: RunController = _data
	var r := run.result
	var ok: bool = r.reason == "leave"
	_text(GameText.t("res_leave") % ("%.2f" % r.remaining) if ok else GameText.t("res_timeout"), 40, Color(0.6, 0.9, 0.6) if ok else Color(1, 0.4, 0.3))
	_text("%s\n%s" % [GameText.t("res_secured"), _names(run, r.secured)], 26)
	_text("%s\n%s" % [GameText.t("res_lost"), _names(run, r.lost)], 26, Color(0.8, 0.6, 0.55))
	_text(GameText.t("res_money") % [r.sales, r.bid, r.profit, r.balance].map(GameText.won), 30, Color(1, 0.85, 0.5))
	_button("again")
	_button("to_menu")


func _names(run: RunController, ids: Array) -> String:
	if ids.is_empty():
		return GameText.t("none")
	return ",  ".join(ids.map(func(id): return "%s %s" % [run.items[id].def.display_name(), GameText.won(run.items[id].value)]))


func _text(text: String, font_size: int, color := Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 900
	label.add_theme_font_size_override("font_size", font_size)
	label.modulate = color
	_column.add_child(label)


func _button(action: String) -> void:
	_toggle(GameText.t(action), func(): chosen.emit(action), false)


func _toggle(text: String, callback: Callable, refresh := true) -> void:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", 28 if not refresh else 22)
	button.pressed.connect(func():
		callback.call()
		if refresh:
			_rebuild())
	_column.add_child(button)


func _slider(key: String, low: float, high: float, value: float, callback: Callable) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = GameText.t(key)
	label.custom_minimum_size.x = 300
	label.add_theme_font_size_override("font_size", 22)
	row.add_child(label)
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.01
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(callback)
	row.add_child(slider)
	_column.add_child(row)
