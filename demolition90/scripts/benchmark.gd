class_name Benchmark
extends Node
## 같은 경로를 세 번 돌며 프레임을 기록한다. 결과: user://benchmark.csv

const RUNS := 3
## [남은 시간, 위치, 방향(rad)]
const PATH := [
	[90.0, Vector3(1.8, 0, 1.6), 0.0], [78.0, Vector3(-1.9, 0, -0.45), -0.2], [60.0, Vector3(0, 0, -5), 0.6],
	[30.0, Vector3(1.8, 0, -9), 2.4], [14.0, Vector3(2.2, 0, -14.2), PI + 0.4], [5.0, Vector3(1.8, 0, -8), PI],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func measure(main: Main, seconds_per_leg := 2.6) -> String:
	var size := get_viewport().get_visible_rect().size
	var real := DisplayServer.window_get_size()
	var file := FileAccess.open("user://benchmark.csv", FileAccess.WRITE)
	file.store_line("run,avg_fps,low1_fps,worst_ms,resolution,quality,gpu,cpu,build")
	var lines := []
	for n in RUNS:
		main.new_run()
		main.hud.show()
		await get_tree().create_timer(0.6).timeout
		main.run.start()
		var frames: Array[float] = []
		for i in PATH.size():
			var a: Array = PATH[i]
			var b: Array = PATH[mini(i + 1, PATH.size() - 1)]
			if main.run.remaining() > a[0]:
				main.run.advance(main.run.remaining() - a[0])
			var t := 0.0
			while t < seconds_per_leg and main.run and main.run.phase == RunController.Phase.RUNNING:
				var k := smoothstep(0.0, 1.0, t / seconds_per_leg)
				main.player.position = a[1].lerp(b[1], k)
				main.player.rotation.y = lerp_angle(a[2], b[2], k)
				var before := Time.get_ticks_usec()
				await get_tree().process_frame
				var spent := (Time.get_ticks_usec() - before) / 1e6
				frames.append(spent)
				t += spent
		if main.run.phase == RunController.Phase.RUNNING:
			main.run.advance(10.0)
		var t := 0.0
		while t < 3.0:
			var before := Time.get_ticks_usec()
			await get_tree().process_frame
			var spent := (Time.get_ticks_usec() - before) / 1e6
			frames.append(spent)
			t += spent
		frames.sort()
		var total := 0.0
		for f in frames:
			total += f
		var tail := frames.slice(-maxi(1, frames.size() / 100))
		var tail_total := 0.0
		for f in tail:
			tail_total += f
		var row := [n + 1, "%.1f" % (frames.size() / total), "%.1f" % (tail.size() / tail_total), "%.1f" % (frames[-1] * 1000), "%dx%d" % [real.x, real.y], Settings.quality,
			RenderingServer.get_video_adapter_name(), OS.get_processor_name(), ProjectSettings.get_setting("application/config/version")]
		file.store_line(",".join(row.map(func(v): return '"%s"' % str(v))))
		lines.append("%d:  avg %s fps   1%% low %s fps   worst %s ms" % [row[0], row[1], row[2], row[3]])
	file.close()
	return GameText.t("bench_done") % [ProjectSettings.globalize_path("user://benchmark.csv"), "\n".join(lines)]
