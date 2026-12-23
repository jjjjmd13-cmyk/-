class_name Hud
extends CanvasLayer
## 상태를 읽어 표시만 한다. 자체 타이머나 소유권을 두지 않는다.

const AMBER := Color(1, 0.72, 0.12)
const RED := Color(1, 0.25, 0.2)

var run: RunController
var player: Player
var site: Site
var survey := false
## 메인 현장의 통과 목표. 0이면 표시하지 않는다.
var goal := 0
var _goal_met := false

var timer_label: Label
var prompt_label: Label
var bag_label: Label
var message_label: Label
var subtitle_label: Label
var _timer_box: PanelContainer
var _timer_style: StyleBoxFlat
var _icon: WarningIcon
var _prompt_box: PanelContainer
var _bar: ProgressBar
var _marker: Label
var _rule: Label
var _bag_panel: PanelContainer
var _bag_list: Label
var _center: Label
var _cross: Label
var _message_until := 0
var _subtitle_until := 0


class WarningIcon extends Control:
	var color := Color.WHITE
	func _draw() -> void:
		draw_colored_polygon([Vector2(22, 4), Vector2(42, 40), Vector2(2, 40)], color)
		draw_line(Vector2(22, 15), Vector2(22, 28), Color.BLACK, 4)
		draw_circle(Vector2(22, 34), 2.5, Color.BLACK)


func _init() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_timer_box = _box(root)
	_timer_style = _timer_box.get_theme_stylebox("panel")
	_timer_style.border_width_bottom = 5
	_timer_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_timer_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_timer_box.offset_top = 20
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_timer_box.add_child(row)
	_icon = WarningIcon.new()
	_icon.custom_minimum_size = Vector2(44, 44)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	timer_label = _label(row, 56)
	timer_label.custom_minimum_size.x = 170
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_rule = _label(_box(root), 24)
	_rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rule.add_theme_color_override("font_color", AMBER)

	bag_label = _label(_anchored(_box(root), Control.PRESET_BOTTOM_LEFT, Vector2(24, -24)), 32)
	_marker = _label(root, 30)
	_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cross = _label(root, 26)
	_cross.text = "·"
	_cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)

	_prompt_box = _box(root)
	var col := VBoxContainer.new()
	_prompt_box.add_child(col)
	prompt_label = _label(col, 28)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(260, 12)
	var fill := StyleBoxFlat.new()
	fill.bg_color = AMBER
	_bar.add_theme_stylebox_override("fill", fill)
	col.add_child(_bar)

	message_label = _label(_anchored(_box(root), Control.PRESET_CENTER_BOTTOM, Vector2(0, -150)), 28)
	subtitle_label = _label(_anchored(_box(root), Control.PRESET_CENTER_BOTTOM, Vector2(0, -80)), 26)
	_bag_panel = _anchored(_box(root), Control.PRESET_CENTER_LEFT, Vector2(24, 0))
	_bag_list = _label(_bag_panel, 26)
	_center = _label(_anchored(_box(root), Control.PRESET_CENTER, Vector2(0, 190)), 30)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bag_panel.visible = false


func bind(p_run: RunController, p_player: Player, p_site: Site, p_survey := false) -> void:
	survey = p_survey
	goal = 0
	_goal_met = false
	run = p_run
	player = p_player
	site = p_site
	_message_until = 0
	_subtitle_until = 0
	_bag_panel.visible = false


func _box(parent: Node) -> PanelContainer:
	var box := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.03, 0.04, 0.8)
	style.set_corner_radius_all(6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	box.add_theme_stylebox_override("panel", style)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	return box


func _anchored(box: PanelContainer, preset: Control.LayoutPreset, offset: Vector2) -> PanelContainer:
	box.set_anchors_and_offsets_preset(preset)
	box.offset_left += offset.x
	box.offset_right += offset.x
	box.offset_top += offset.y
	box.offset_bottom += offset.y
	match preset:
		Control.PRESET_BOTTOM_LEFT:
			box.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER_BOTTOM:
			box.grow_horizontal = Control.GROW_DIRECTION_BOTH
			box.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER:
			box.grow_horizontal = Control.GROW_DIRECTION_BOTH
			box.grow_vertical = Control.GROW_DIRECTION_BOTH
		Control.PRESET_CENTER_LEFT:
			box.grow_vertical = Control.GROW_DIRECTION_BOTH
	return box


func _label(parent: Node, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label


func show_message(text: String) -> void:
	message_label.text = text
	_message_until = Time.get_ticks_msec() + 2200


func show_subtitle(text: String) -> void:
	subtitle_label.text = text
	_subtitle_until = Time.get_ticks_msec() + 3500


func toggle_bag() -> void:
	_bag_panel.visible = not _bag_panel.visible


func _process(_delta: float) -> void:
	if not visible or run == null or not is_instance_valid(player):
		return
	var now := Time.get_ticks_msec()
	message_label.get_parent().visible = now < _message_until
	subtitle_label.get_parent().visible = now < _subtitle_until and Settings.subtitles
	_timer_box.visible = not survey

	var s := run.display_seconds()
	timer_label.text = "%02d:%02d" % [s / 60, s % 60]
	var color := RED if run.stage >= 3 else (AMBER if run.stage >= 1 else Color.WHITE)
	timer_label.modulate = color
	_timer_style.border_color = color
	_icon.visible = run.stage >= 1
	if _icon.color != color:
		_icon.color = color
		_icon.queue_redraw()

	var metres := roundi(site.van_distance(player.global_position))
	bag_label.text = GameText.t("bag") % [run.bag_used(), run.config.bag_slots] + "     " + GameText.t("van") % metres + "     " + GameText.t("van_units") % [run.cargo_units(), run.config.van_capacity]
	if run.hands_item():
		bag_label.text += "\n" + GameText.t("hands") % run.items[run.hands_item()].def.display_name()
	var drop := run.next_drop()
	if drop:
		bag_label.text += "\n" + GameText.t("next_drop") % [GameText.key("drop"), run.items[drop].def.display_name()]
	if goal > 0:
		var loaded := 0
		for id in run.ids_at(RunController.Loc.CARGO):
			loaded += run.worth(id)
		var met := loaded >= goal
		if met and not _goal_met:
			show_message(GameText.t("goal_met"))
		_goal_met = met
		bag_label.text = (GameText.t("hud_goal_ok") % GameText.short(loaded) if met else GameText.t("hud_goal") % [GameText.short(loaded), GameText.short(goal)]) + "\n" + bag_label.text
	bag_label.get_parent().visible = not survey
	# 줄 수가 바뀌어도 아래쪽 여백을 유지한다.
	var bag_box := bag_label.get_parent() as Control
	bag_box.reset_size()
	bag_box.position = Vector2(24, bag_box.get_parent_control().size.y - 24 - bag_box.size.y)
	_update_marker(metres)
	_update_prompt()
	_update_rule()
	_update_bag()

	var ready := run.phase == RunController.Phase.READY
	_center.get_parent().visible = ready
	if survey:
		_center.get_parent().visible = false
		subtitle_label.get_parent().visible = true
		subtitle_label.text = GameText.t("survey_info") % [GameText.key("interact"), GameText.key("leave")]
	elif ready:
		_center.text = GameText.t("ready") % GameText.key("interact") + "\n\n" + GameText.t("controls") % ["forward", "left", "back", "right", "run", "crouch", "interact", "drop", "flashlight", "bag", "leave", "pause"].map(GameText.key)


func _update_marker(metres: int) -> void:
	var cam := player.camera
	var view := cam.get_viewport().get_visible_rect().size
	_marker.text = "%d m\n◇" % metres
	_marker.modulate = Color(1, 0.4, 0.3) if run.stage >= 3 else Color(1, 1, 1, 0.75)
	_marker.add_theme_font_size_override("font_size", 38 if run.stage >= 3 else 26)
	_marker.reset_size()
	var pos := cam.unproject_position(Site.VAN_MARK)
	if cam.is_position_behind(Site.VAN_MARK):
		# 등 뒤에 있으면 가까운 쪽 화면 가장자리에 붙인다.
		var side := (cam.global_transform.affine_inverse() * Site.VAN_MARK).x
		pos = Vector2(view.x if side > 0 else 0.0, view.y / 2)
	_marker.position = (pos - Vector2(_marker.size.x / 2, _marker.size.y)).clamp(Vector2(20, 130), view - _marker.size - Vector2(20, 160))
	_marker.visible = metres > 0


## 시작 전과 답사 중에는 규칙 설명, 반출 중에는 지금 상태를 보여 준다.
func _update_rule() -> void:
	var box := _rule.get_parent() as Control
	box.visible = site.rule != null
	if not box.visible:
		return
	var text := site.rule.status() if run.phase == RunController.Phase.RUNNING else GameText.t("rule_" + site.rule.kind)
	if _rule.text != text:
		_rule.text = text
	box.reset_size()
	box.position = Vector2((box.get_parent_control().size.x - box.size.x) / 2, 24 if survey else 112)


static func _num(value: float) -> String:
	return str(int(value)) if is_equal_approx(value, roundf(value)) else "%.1f" % value


func _update_prompt() -> void:
	var text := ""
	var e := "[%s]  " % GameText.key("interact")
	var t := player.target
	_prompt_box.visible = not t.is_empty() and (survey or run.phase == RunController.Phase.RUNNING)
	if not _prompt_box.visible:
		return
	if survey:
		text = e + GameText.t("look_at") + ("  " + run.items[t.id].def.display_name() if t.kind == "item" else "")
	else:
		match t.kind:
			"item":
				var def: ItemDef = run.items[t.id].def
				text = e + GameText.t("carry" if def.two_handed else "pick") % def.display_name()
				if player.needs_repress():
					text = GameText.t("repress") % GameText.key("interact")
				elif def.parts:
					text += "     [%s]  %s  %s" % [GameText.t("lmb"), GameText.t("dismantle"), GameText.t("sec") % _num(run.hold_seconds("dismantle", t.id))]
				if run.items[t.id].has("dry"):
					text += "   ·   " + GameText.t("soaked") % roundi(run.items[t.id].condition * 100)
			"open":
				text = e + _open_name(t.id) + "  " + GameText.t("sec") % _num(run.hold_seconds("open", t.id))
			"van":
				text = "%s%s  %s     [%s]  %s  %s" % [e, GameText.t("load"), GameText.t("sec") % _num(run.config.load_seconds),
					GameText.key("leave"), GameText.t("leave"), GameText.t("sec") % _num(run.config.leave_seconds)]
	_bar.visible = not run.hold.is_empty()
	if run.hold:
		_bar.value = run.hold_progress()
		text = {leave = "[%s]  " % GameText.key("leave"), dismantle = "[%s]  " % GameText.t("lmb")}.get(run.hold.kind, e)
		text += _open_name(run.hold.target) if run.hold.kind == "open" else GameText.t(run.hold.kind)
		text += "  " + GameText.t("sec") % ("%.1f" % ((run.hold.duration - run.hold.elapsed) / RunController.US))
	prompt_label.text = text
	_prompt_box.reset_size()
	var view := player.camera.get_viewport().get_visible_rect().size
	var pos := Vector2(view.x / 2, view.y * 0.62)
	if t.node and not player.camera.is_position_behind(t.node.global_position):
		pos = player.camera.unproject_position(t.node.global_position) + Vector2(0, 50)
	_prompt_box.position = (pos - Vector2(_prompt_box.size.x / 2, 0)).clamp(Vector2(20, 140), view - _prompt_box.size - Vector2(20, 250))


func _open_name(id: String) -> String:
	return GameText.t("open_register" if id == "register" else "open_" + run.containers[id].kind)


func _update_bag() -> void:
	if not _bag_panel.visible:
		return
	var lines := [GameText.t("bag_title")]
	for id in run.carried_ids():
		lines.append("· %s   %s" % [run.items[id].def.display_name(), GameText.won(run.worth(id))])
	if lines.size() == 1:
		lines.append(GameText.t("bag_empty"))
	_bag_list.text = "\n".join(lines)
