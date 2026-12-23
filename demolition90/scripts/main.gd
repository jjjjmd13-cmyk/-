class_name Main
extends Node3D
## 화면 흐름: 시작 화면 → 사무실 → (답사) → 경매 → 반출 → (붕괴 연출) → 결과 → 사무실.

enum Mode { NONE, PRACTICE, REPRO, SURVEY, CAREER }

var config: RunConfig
var profile: Profile
var run: RunController
var site: Site
var player: Player
var hud := Hud.new()
var menus := Menus.new()
var office := Office.new()
var sounds := SoundBank.new()
var mode := Mode.NONE

var _run_root: Node3D
var _last_second := -1
var _collapse_left := -1.0
var _broken_slot := -1
var _bench: Benchmark
## 규칙 현장을 연습 중이면 그 현장 이름
var _practice_site := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Settings.load_file()
	InputSetup.apply()
	config = RunConfig.load_default()
	sounds.process_mode = Node.PROCESS_MODE_PAUSABLE
	for node in [sounds, hud, office, menus]:
		add_child(node)
	Settings.apply(get_viewport())
	menus.chosen.connect(_on_menu)
	office.sound.connect(sounds.play)
	office.survey_requested.connect(start_survey)
	office.depart_requested.connect(start_career_run)
	office.title_requested.connect(show_title)
	office.ending_requested.connect(show_ending)
	show_title()


# --- 메뉴와 사무실 --------------------------------------------------------------

func show_title() -> void:
	_clear_run()
	profile = null
	hud.hide()
	office.hide()
	_title_backdrop()
	var info := []
	for i in 3:
		var p: Profile = Profile.load_slot(config, i) if Profile.slot_exists(i) else null
		if p:
			info.append({state = "ok", day = p.d.day, cash = p.d.cash})
		else:
			info.append({state = "broken" if Profile.slot_exists(i) else "empty"})
	menus.open("title", info)
	sounds.music("music_office")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## 시작 화면 뒤에 실제 오락실을 보여 준다.
func _title_backdrop() -> void:
	_build(LotGenerator.practice_lot(), config, 0)
	mode = Mode.NONE
	player.position = Vector3(-1.5, 0, -0.6)
	player.rotation.y = -0.22
	player._view.visible = false
	player.flashlight.visible = false


func open_slot(slot: int, fresh := false) -> void:
	if Profile.slot_exists(slot) and not fresh:
		profile = Profile.load_slot(config, slot)
		if profile == null:
			_broken_slot = slot
			menus.open("broken", slot)
			return
	else:
		for ext in ["", ".bak"]:
			if FileAccess.file_exists(Profile.path(slot) + ext):
				DirAccess.rename_absolute(Profile.path(slot) + ext, "%s%s.broken" % [Profile.path(slot), ext])
		profile = Profile.create(config, slot)
		profile.save()
	var note := GameText.t("from_backup") if profile.load_note == "backup" else ""
	# 현장 도중에 꺼졌다면 그때까지 실은 것만 정산한다.
	if profile.d.active and profile.d.active.state == "running":
		var ids := profile.settle(profile.d.active.cargo)
		note += ("\n" if note else "") + GameText.t("resumed") % ids.size()
	enter_office("lots", note)


func enter_office(tab := "lots", note := "") -> void:
	_clear_run()
	hud.hide()
	menus.close()
	office.open(profile, tab, note)
	sounds.music("music_office")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func show_ending() -> void:
	profile.finish_story()  # 이미 결말을 봤다면 아무 일도 하지 않는다.
	_clear_run()
	office.hide()
	menus.open("ending", profile)


func _on_menu(action: String) -> void:
	if action.begins_with("slot"):
		open_slot(int(action.right(1)))
		return
	if action.begins_with("erase"):
		for ext in ["", ".bak"]:
			DirAccess.remove_absolute(Profile.path(int(action.right(1))) + ext)
		show_title()
		return
	if action.begins_with("practice_"):
		practice(action.trim_prefix("practice_"))
		return
	match action:
		"start_over":
			open_slot(_broken_slot, true)
		"new_run":
			new_run()
		"repro":
			new_run(true)
		"again", "restart":
			if _practice_site:
				practice(_practice_site)
			else:
				new_run(mode == Mode.REPRO)
		"to_menu":
			show_title()
		"resume":
			set_paused(false)
		"abandon":
			set_paused(false)
			run.abandon()
		"end_survey":
			set_paused(false)
			enter_office()
		"to_office", "ending_go":
			enter_office("storage" if action == "to_office" else "lots")
		"to_ending":
			show_ending()
		"benchmark":
			start_benchmark()
		"quit":
			get_tree().quit()


# --- 현장 시작 ----------------------------------------------------------------

func new_run(repro := false) -> void:
	_practice_site = ""
	_build(LotGenerator.practice_lot(), config, config.practice_bid, "", repro)
	mode = Mode.REPRO if repro else Mode.PRACTICE
	if repro:
		player.position = Site.SAFE_STAND
		player.rotation.y = PI + 0.45
		player.camera.rotation.x = -0.1
	_enter_site()


## 규칙 현장 연습. 할 때마다 배치가 바뀌고, 본편과 같은 통과 목표를 보여 준다.
func practice(key: String, seed_value := 0) -> void:
	var lot := LotGenerator.make_stage(key, seed_value if seed_value else randi_range(1, 999_999), config, [])
	_build(lot, config, lot.start_price)
	_practice_site = key
	mode = Mode.PRACTICE
	_enter_site()
	hud.goal = lot.goal


func start_survey(lot: Dictionary) -> void:
	_build(lot, profile.run_config(), 0)
	mode = Mode.SURVEY
	player.survey = true
	player.survey_done.connect(func(): enter_office.call_deferred())
	_enter_site()


func start_career_run() -> void:
	var a: Dictionary = profile.d.active
	_build(a.lot, profile.run_config(), a.price, a.run_id)
	mode = Mode.CAREER
	_enter_site()
	hud.goal = a.lot.get("goal", 0)


func _build(lot: Dictionary, cfg: RunConfig, bid: int, run_id := "", repro := false) -> void:
	_clear_run()
	var layout := SiteLayout.for_lot(lot)
	run = RunController.new(cfg, LotGenerator.contents(lot), layout.containers, bid, run_id)
	if repro:
		run.apply_safe_repro()
	_run_root = Node3D.new()
	_run_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_run_root)
	site = Site.create(lot.site)
	_run_root.add_child(site)
	site.setup(run, layout)
	player = Player.new()
	_run_root.add_child(player)
	player.setup(run, site)
	player.position = Site.SPAWN
	player.message.connect(hud.show_message)
	if site.rule:
		site.rule.player = player
		site.rule.notice.connect(hud.show_message)
		site.rule.sound.connect(sounds.play)
	player.sound.connect(sounds.play)
	run.stage_changed.connect(_on_stage)
	run.container_opened.connect(func(_c, _i): sounds.play("open"))
	run.dismantled.connect(func(_c, _i): sounds.play("open"))
	run.item_damaged.connect(_on_damaged)
	run.loaded.connect(_on_loaded)
	run.finished.connect(_on_finished)
	_last_second = -1
	_collapse_left = -1.0


func _enter_site() -> void:
	hud.bind(run, player, site, mode == Mode.SURVEY)
	hud.show()
	office.hide()
	menus.close()
	sounds.music("")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _clear_run() -> void:
	get_tree().paused = false
	sounds.stop_all()
	if _run_root:
		remove_child(_run_root)
		_run_root.queue_free()
		_run_root = null
	run = null
	mode = Mode.NONE


func start_clock() -> void:
	if run and run.phase == RunController.Phase.READY and mode not in [Mode.SURVEY, Mode.NONE]:
		# 준비 확인에 쓴 키가 곧바로 상호작용이 되지 않게 한다.
		player._press_used = true
		if mode == Mode.CAREER:
			profile.begin_run()
		sounds.play("start")
		sounds.music("music_run")
		hud.show_subtitle(GameText.t("stage_0"))
		run.start()


# --- 진행 -------------------------------------------------------------------

func _can_pause() -> bool:
	return run != null and (run.phase == RunController.Phase.RUNNING or mode == Mode.SURVEY)


func set_paused(value: bool) -> void:
	if not _can_pause() or value == get_tree().paused:
		return
	get_tree().paused = value
	if value:
		var actions := {Mode.SURVEY: ["end_survey"], Mode.CAREER: ["abandon"]}
		menus.open("pause", actions.get(mode, ["restart", "to_menu"]))
	else:
		menus.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if value else Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _bench == null:
		set_paused(true)


func _input(event: InputEvent) -> void:
	if run == null or mode == Mode.NONE or event.is_echo() or menus._waiting:
		return
	if _can_pause():
		if event.is_action_pressed("pause"):
			set_paused(not get_tree().paused)
		elif event.is_action_pressed("bag") and not get_tree().paused and mode != Mode.SURVEY:
			hud.toggle_bag()
		else:
			return
	elif run.phase == RunController.Phase.READY:
		if event.is_action_pressed("interact"):
			start_clock()
		elif event.is_action_pressed("pause"):
			if mode == Mode.CAREER:
				enter_office()
			else:
				show_title()
	elif _collapse_left > 0 and _collapse_left < 3.5 and event.is_action_pressed("interact"):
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
	if run.phase != RunController.Phase.RUNNING:
		return
	run.worker_queue = site.handoff_ids()
	run.advance(delta)
	if site.rule and run.phase == RunController.Phase.RUNNING:
		site.rule.tick(delta)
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


func _on_damaged(id: String) -> void:
	sounds.play("break")
	var it: Dictionary = run.items[id]
	hud.show_message(GameText.t("broken") % [it.def.display_name(), roundi(it.condition * 100), GameText.short(run.worth(id))])


func _on_loaded(ids: Array, by_worker: bool) -> void:
	sounds.play("load")
	hud.show_message(GameText.t("worker_loaded" if by_worker else "secured") % ", ".join(ids.map(func(id): return run.items[id].def.display_name())))
	if mode == Mode.CAREER:
		profile.record_cargo(run.cargo_instances())


func _on_finished(result: Dictionary) -> void:
	sounds.stop_all()
	sounds.music("")
	player.shake = 0.0
	hud.hide()
	if mode == Mode.CAREER:
		_settle()
	if result.reason != "timeout":
		site.stop_effects()
		_show_result.call_deferred()
		return
	# 결과는 이미 확정됐다. 아래는 보여 주기만 한다.
	sounds.play("stage_5")
	var cam := Camera3D.new()
	_run_root.add_child(cam)
	cam.look_at_from_position(Vector3(-7.2, 4.6, 9.5), Vector3(0.2, 1.0, -4))
	cam.make_current()
	site.collapse()
	_collapse_left = 4.0


var _haul := {low = 0, high = 0}


func _settle() -> void:
	_haul = {low = 0, high = 0}
	for id in profile.settle(run.cargo_instances()):
		var e := profile.estimate(id)
		_haul.low += e[0]
		_haul.high += e[1]


func _show_result() -> void:
	if run == null:
		return
	_collapse_left = -1.0
	sounds.stop_all()
	menus.open("result", {run = run, career = mode == Mode.CAREER, profile = profile, low = _haul.low, high = _haul.high, goal = hud.goal})
	sounds.music("music_office")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# --- 성능 측정 ----------------------------------------------------------------

func start_benchmark() -> void:
	_bench = Benchmark.new()
	add_child(_bench)
	var text: String = await _bench.measure(self)
	_bench.queue_free()
	_bench = null
	_clear_run()
	hud.hide()
	menus.open("notice", text)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
