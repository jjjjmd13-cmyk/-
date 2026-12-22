class_name Main
extends Node3D
## 화면 흐름: 시작 화면 → 준비 → 반출 → (붕괴 연출) → 결과 → 재시작.

var config: RunConfig
var run: RunController
var site: ArcadeSite
var player: Player
var hud := Hud.new()
var menus := Menus.new()
var sounds := SoundBank.new()

var _run_root: Node3D
var _repro := false
var _last_second := -1
var _collapse_left := -1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputSetup.apply()
	config = RunConfig.load_default()
	sounds.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(sounds)
	add_child(hud)
	add_child(menus)
	menus.chosen.connect(_on_menu)
	show_title()


func show_title() -> void:
	_clear_run()
	hud.hide()
	menus.open("title", config)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func new_run(repro := false) -> void:
	_clear_run()
	_repro = repro
	run = RunController.new(config, ArcadeSite.CONTENTS)
	if repro:
		run.apply_safe_repro()
	_run_root = Node3D.new()
	_run_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_run_root)
	site = ArcadeSite.new()
	_run_root.add_child(site)
	site.setup(run)
	player = Player.new()
	_run_root.add_child(player)
	player.setup(run, site)
	player.position = ArcadeSite.SPAWN
	if repro:
		player.position = ArcadeSite.SAFE_STAND
		player.rotation.y = PI + 0.45
		player.camera.rotation.x = -0.1
	player.message.connect(hud.show_message)
	player.sound.connect(sounds.play)
	run.stage_changed.connect(_on_stage)
	run.container_opened.connect(func(_c, _i): sounds.play("open"))
	run.loaded.connect(_on_loaded)
	run.finished.connect(_on_finished)
	hud.bind(run, player, site)
	hud.show()
	menus.close()
	_last_second = -1
	_collapse_left = -1.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _clear_run() -> void:
	get_tree().paused = false
	sounds.stop_all()
	if _run_root:
		remove_child(_run_root)
		_run_root.queue_free()
		_run_root = null
	run = null


func start_clock() -> void:
	if run and run.phase == RunController.Phase.READY:
		# 준비 확인에 쓴 키가 곧바로 상호작용이 되지 않게 한다.
		player._press_used = true
		sounds.play("start")
		hud.show_subtitle(GameText.t("stage_0"))
		run.start()


func set_paused(value: bool) -> void:
	if run == null or run.phase != RunController.Phase.RUNNING or value == get_tree().paused:
		return
	get_tree().paused = value
	if value:
		menus.open("pause")
	else:
		menus.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_paused(true)


func _input(event: InputEvent) -> void:
	if run == null or event.is_echo():
		return
	match run.phase:
		RunController.Phase.READY:
			if event.is_action_pressed("interact"):
				start_clock()
			elif event.is_action_pressed("pause"):
				show_title()
		RunController.Phase.RUNNING:
			if event.is_action_pressed("pause"):
				set_paused(not get_tree().paused)
			elif event.is_action_pressed("bag") and not get_tree().paused:
				hud.toggle_bag()
			else:
				return
		RunController.Phase.FINISHED:
			if _collapse_left > 0 and _collapse_left < 3.5 and event.is_action_pressed("interact"):
				_show_result()
			else:
				return
	get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	if run == null or get_tree().paused:
		return
	if run.phase == RunController.Phase.FINISHED:
		if _collapse_left > 0:
			_collapse_left -= delta
			if _collapse_left <= 0:
				_show_result()
		return
	run.advance(delta)
	if run.phase == RunController.Phase.RUNNING and run.stage >= 4 and run.display_seconds() != _last_second:
		_last_second = run.display_seconds()
		sounds.play("tick")


func _on_stage(stage: int) -> void:
	site.apply_stage(stage)
	if stage == 5:
		return
	sounds.play("stage_%d" % stage)
	hud.show_subtitle(GameText.t("stage_%d" % stage))
	if stage == 4:
		player.shake = 1.0


func _on_loaded(ids: Array) -> void:
	sounds.play("load")
	hud.show_message(GameText.t("loaded_msg") % ", ".join(ids.map(func(id): return run.items[id].def.display_name())))


func _on_finished(result: Dictionary) -> void:
	sounds.stop_all()
	player.shake = 0.0
	hud.hide()
	if result.reason == "leave":
		site.stop_effects()
		_show_result()
		return
	# 결과는 이미 확정됐다. 아래는 보여 주기만 한다.
	sounds.play("stage_5")
	var cam := Camera3D.new()
	_run_root.add_child(cam)
	cam.look_at_from_position(Vector3(-7.5, 5.5, 9), Vector3(-0.5, 0.5, -5))
	cam.make_current()
	site.collapse()
	_collapse_left = 4.0


func _show_result() -> void:
	_collapse_left = -1.0
	sounds.stop_all()
	menus.open("result", run)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_menu(action: String) -> void:
	match action:
		"new_run":
			new_run()
		"repro":
			new_run(true)
		"again", "restart":
			new_run(_repro)
		"to_menu":
			show_title()
		"resume":
			set_paused(false)
		"quit":
			get_tree().quit()
