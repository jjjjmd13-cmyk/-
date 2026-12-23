extends Node
## 엔진 화면 캡처. 실행: godot --path . --resolution 1920x1080 res://tests/capture.tscn -- 저장폴더

var main: Main
var out := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args:
		out = args[0]
	main = Main.new()
	add_child(main)
	await shot("01_title")
	main.new_run()
	await shot("02_ready")
	main.start_clock()
	await at(78.0, Vector3(-1.9, 0, -0.45), Vector3(-0.3, 0.9, -5))
	main.run.pick(main.run.id_of("manual"))
	main.player.camera.look_at(Vector3(-1.75, 0.95, -1.6))
	await shot("03_counter_78s_target")
	await at(77.0, Vector3(-1.9, 0, -0.45), Vector3(0.3, 1.2, -6))
	await shot("04_counter_78s_view")
	main.run.pick(main.run.id_of("neon_sign"))
	await at(29.0, Vector3(1.8, 0, -5), Vector3(1.8, 1.4, -12))
	await shot("05_carry_30s")
	main.new_run(true)
	await get_tree().physics_frame
	main.start_clock()
	await shot("06_safe_14s")
	main.run.advance(8.5)
	main.player.position = Vector3(1.8, 0, -12.6)
	main.player.rotation.y = PI
	main.player.camera.rotation.x = 0
	await shot("07_run_out")
	main.player.position = Vector3(1.8, 0, 3.2)
	main.player.rotation.y = PI
	await shot("08_van")
	GameText.locale = "en"
	await shot("09_van_en")
	GameText.locale = "ko"
	main.run.advance(10)
	for i in 90:
		await get_tree().physics_frame
	await shot("10_collapse")
	main._show_result()
	await shot("11_result")
	main._clear_run()
	main.queue_free()
	await get_tree().process_frame
	get_tree().quit()


func at(seconds: float, pos: Vector3, look: Vector3) -> void:
	if main.run.remaining() > seconds:
		main.run.advance(main.run.remaining() - seconds)
	main.player.position = pos
	main.player.rotation = Vector3.ZERO
	main.player.camera.rotation = Vector3.ZERO
	await get_tree().physics_frame
	var p := main.player
	var d := look - p.camera.global_position
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation = Vector3(atan2(d.y, Vector2(d.x, d.z).length()), 0, 0)


func shot(file: String) -> void:
	for i in 3:
		await get_tree().physics_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(file + ".png"))
	print("saved ", file)
