class_name Menus
extends CanvasLayer
## 시작·설정·일시정지·결과 화면. 결과 화면은 확정된 결과를 표시만 한다.

signal chosen(action: String)

var current := ""
var _root := ColorRect.new()
var _column: VBoxContainer
var _data: Variant
var _back := ""
var _back_data: Variant
var _waiting := ""
var _erase := -1


func _init() -> void:
	layer = 10
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiKit.theme()
	add_child(_root)
	hide()


func open(menu: String, data: Variant = null) -> void:
	current = menu
	_data = data
	_waiting = ""
	_rebuild()
	show()


func close() -> void:
	current = ""
	hide()


func _open_sub(menu: String) -> void:
	_back = current
	_back_data = _data
	open(menu)


func _rebuild() -> void:
	UiKit.clear(_root)
	_root.color = Color(0.06, 0.06, 0.07, 0.72 if current in ["title", "ending"] else 0.88)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	_column = UiKit.column(center, 10)
	_column.custom_minimum_size.x = 860
	match current:
		"title":
			_title()
		"pause":
			_text(GameText.t("paused"), 52)
			_button("resume")
			for action in _data:
				_button(action)
			_sub("settings")
		"settings":
			_settings()
		"keys":
			_keys()
		"credits":
			_text(GameText.t("credits"), 44)
			_text(GameText.t("credits_text"), 26)
			_go_back()
		"broken":
			_text(GameText.t("broken_info") % ProjectSettings.globalize_path(Profile.path(_data)), 26, UiKit.BAD)
			_button("start_over")
			_button("to_menu")
		"notice":
			_text(_data, 26)
			_button("to_menu")
		"result":
			_result()
		"ending":
			var p: Profile = _data
			_text(GameText.t("ending_title"), 64, UiKit.AMBER)
			_text(GameText.t("ending_text") % [p.d.runs, GameText.short(p.d.total_sales), p.d.codex.size()], 28)
			if p.d.grand:
				_text(GameText.t("grand_text"), 28, UiKit.AMBER)
			_button("ending_go")
	UiKit.focus_first(_column)


func _title() -> void:
	_text(GameText.t("title"), 76, UiKit.AMBER)
	_text(GameText.t("subtitle"), 26)
	for i in 3:
		var row := UiKit.row(_column)
		var info: Dictionary = _data[i]
		var text := GameText.t("slot_new") % (i + 1)
		if info.state == "ok":
			text = GameText.t("slot_go") % [i + 1, info.day, GameText.short(info.cash)]
		elif info.state == "broken":
			text = GameText.t("slot_broken") % (i + 1)
		var b := UiKit.button(row, text, func(): chosen.emit("slot%d" % i))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if info.state == "ok":
			UiKit.button(row, GameText.t("delete_sure" if _erase == i else "delete_slot"), func():
				if _erase == i:
					_erase = -1
					chosen.emit("erase%d" % i)
				else:
					_erase = i
					_rebuild())
	_button("new_run")
	_text(GameText.t("practice_rules"), 22, UiKit.AMBER)
	var rules := UiKit.row(_column)
	for site in Catalog.stages():
		if site.has("rule"):
			var b := UiKit.button(rules, Catalog.text(site, "name"), func(): chosen.emit("practice_" + site.key))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button("repro")
	_text(GameText.t("repro_note"), 19, UiKit.DIM)
	_sub("settings")
	_sub("credits")
	_button("quit")


func _settings() -> void:
	_text(GameText.t("settings"), 44)
	_option(GameText.t("language"), func(): GameText.locale = "ko" if GameText.locale == "en" else "en")
	_option(GameText.t("fullscreen") % GameText.on_off(Settings.fullscreen), func(): Settings.fullscreen = not Settings.fullscreen)
	_option(GameText.t("quality") % GameText.t("quality_%d" % Settings.quality), func(): Settings.quality = (Settings.quality + 1) % 3)
	_text(GameText.t("quality_note"), 18, UiKit.DIM)
	_option(GameText.t("shake") % GameText.on_off(Settings.reduce_shake), func(): Settings.reduce_shake = not Settings.reduce_shake)
	_option(GameText.t("flash") % GameText.on_off(Settings.reduce_flash), func(): Settings.reduce_flash = not Settings.reduce_flash)
	_option(GameText.t("subtitles") % GameText.on_off(Settings.subtitles), func(): Settings.subtitles = not Settings.subtitles)
	_slider("sens", 0.02, 0.4, Settings.sensitivity, func(v): Settings.sensitivity = v)
	_slider("fov", 60, 95, Settings.fov, func(v): Settings.fov = v, 1.0)
	_slider("vol_sfx", 0.0, 1.0, Settings.volume_sfx, func(v): Settings.volume_sfx = v)
	_slider("vol_alert", 0.0, 1.0, Settings.volume_alert, func(v): Settings.volume_alert = v)
	_slider("vol_music", 0.0, 1.0, Settings.volume_music, func(v): Settings.volume_music = v)
	UiKit.button(_column, GameText.t("keys"), func(): _swap("keys"))
	if _back == "title":
		_button("benchmark")
	_go_back()


## 설정과 키 화면은 같은 '뒤로' 목적지를 나눠 쓴다.
func _swap(menu: String) -> void:
	current = menu
	_waiting = ""
	_rebuild()


func _keys() -> void:
	_text(GameText.t("keys"), 44)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	_column.add_child(grid)
	for action in InputSetup.KEYS:
		var l := UiKit.label(grid, GameText.t("k_" + action))
		l.custom_minimum_size.x = 170
		var b := UiKit.button(grid, GameText.t("press_key") if _waiting == action else GameText.key(action), func():
			_waiting = action
			_rebuild())
		b.custom_minimum_size.x = 240
	UiKit.button(_column, GameText.t("keys_reset"), func():
		InputSetup.reset()
		Settings.save_file()
		_rebuild())
	UiKit.button(_column, GameText.t("back"), func(): _swap("settings"))


func _input(event: InputEvent) -> void:
	if _waiting and event is InputEventKey and event.pressed:
		InputSetup.rebind(_waiting, event.physical_keycode if event.physical_keycode else event.keycode)
		Settings.save_file()
		_waiting = ""
		get_viewport().set_input_as_handled()
		_rebuild()


func _result() -> void:
	var run: RunController = _data.run
	var r := run.result
	var ok: bool = r.reason == "leave"
	var head := GameText.t("res_" + r.reason)
	_text(head % ("%.2f" % r.remaining) if ok else head, 40, UiKit.GOOD if ok else UiKit.BAD)
	_text("%s\n%s" % [GameText.t("res_secured"), _names(run, r.secured, _data.career)], 25)
	_text("%s\n%s" % [GameText.t("res_lost"), _names(run, r.lost, _data.career)], 25, Color(0.85, 0.62, 0.56))
	if _data.career:
		var last: Dictionary = _data.profile.d.last_run
		if last.kind == "main":
			_text(GameText.t("res_pass" if last.passed else "res_fail") % [GameText.short(last.got), GameText.short(last.goal)], 34 if last.passed else 26, UiKit.GOOD if last.passed else UiKit.BAD)
			if last.passed:
				var next: Dictionary = _data.profile.stage_site()
				_text(GameText.t("res_next") % Catalog.text(next, "name") if next else GameText.t("res_last"), 28)
		_text(GameText.t("res_career") % [GameText.short(r.bid), GameText.short(_data.low), GameText.short(_data.high)], 28, UiKit.AMBER)
		if _data.profile.can_end():
			_button("to_ending")
		_button("to_office")
	else:
		if _data.goal > 0:
			var passed: bool = r.sales >= _data.goal
			_text(GameText.t("res_goal_ok" if passed else "res_goal_short") % [GameText.short(r.sales), GameText.short(_data.goal)], 32, UiKit.GOOD if passed else UiKit.BAD)
		_text(GameText.t("res_money") % [r.sales, r.bid, r.profit, r.balance].map(GameText.won), 30, UiKit.AMBER)
		_button("again")
		_button("to_menu")


func _names(run: RunController, ids: Array, career: bool) -> String:
	if ids.is_empty():
		return GameText.t("none")
	return ",  ".join(ids.map(func(id): return run.items[id].def.display_name() + ("" if career else " " + GameText.won(run.worth(id)))))


func _text(text: String, font_size: int, color := Color.WHITE) -> void:
	UiKit.label(_column, text, font_size, color, true)


func _button(action: String) -> void:
	UiKit.button(_column, GameText.t(action), func(): chosen.emit(action))


func _sub(menu: String) -> void:
	UiKit.button(_column, GameText.t(menu), func(): _open_sub(menu))


func _go_back() -> void:
	UiKit.button(_column, GameText.t("back"), func(): open(_back, _back_data))


func _changed() -> void:
	Settings.apply(get_viewport())
	Settings.save_file()


func _option(text: String, change: Callable) -> void:
	UiKit.button(_column, text, func():
		change.call()
		_changed()
		_rebuild())


func _slider(key: String, low: float, high: float, value: float, change: Callable, step := 0.01) -> void:
	var row := UiKit.row(_column)
	var label := UiKit.label(row, GameText.t(key))
	label.custom_minimum_size.x = 260
	label.size_flags_horizontal = Control.SIZE_FILL
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = value
	slider.custom_minimum_size.y = 34
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v):
		change.call(v)
		_changed())
	row.add_child(slider)
