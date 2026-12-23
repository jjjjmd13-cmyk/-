class_name Benchmark
extends Node
## 은하오락실과 모델이 많은 백화점·박물관을 각각 세 번 돌며 프레임을 기록한다. 결과: user://benchmark.csv

const RUNS := 3
const SITES := ["arcade", "department", "museum"]
const SEED := 77
const LEFT := [90.0, 75.0, 60.0, 30.0, 14.0, 5.0]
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
	file.store_line("site,run,avg_fps,low1_fps,worst_ms,resolution,quality,gpu,cpu,build")
	var lines := []
	for site_key in SITES:
		var path: Array = PATH if site_key == "arcade" else route(site_key)
		for n in RUNS:
			_open(main, site_key)
			main.hud.show()
			await get_tree().create_timer(0.6).timeout
			main.run.start()
			var frames: Array[float] = []
			for i in path.size():
				var a: Array = path[i]
				var b: Array = path[mini(i + 1, path.size() - 1)]
				if main.run.remaining() > a[0]:
					main.run.advance(main.run.remaining() - a[0])
				var t := 0.0
				while t < seconds_per_leg and main.run and main.run.phase == RunController.Phase.RUNNING:
					var k := smoothstep(0.0, 1.0, t / seconds_per_leg)
					main.player.position = _along(a[3], k) if a.size() > 3 else a[1].lerp(b[1], k)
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
			var row := [site_key, n + 1, "%.1f" % (frames.size() / total), "%.1f" % (tail.size() / tail_total), "%.1f" % (frames[-1] * 1000), "%dx%d" % [real.x, real.y], Settings.quality,
				RenderingServer.get_video_adapter_name(), OS.get_processor_name(), ProjectSettings.get_setting("application/config/version")]
			file.store_line(",".join(row.map(func(v): return '"%s"' % str(v))))
			lines.append("%s %d:  avg %s fps   1%% low %s fps   worst %s ms" % [Catalog.text(Catalog.sites()[site_key], "name"), row[1], row[2], row[3], row[4]])
	file.close()
	return GameText.t("bench_done") % [ProjectSettings.globalize_path("user://benchmark.csv"), "\n".join(lines)]


func _open(main: Main, site_key: String) -> void:
	if site_key == "arcade":
		main.new_run()
		return
	main._build(LotGenerator.make_lot(site_key, SEED), main.config, 0)
	main.mode = Main.Mode.PRACTICE
	main._enter_site()


static func _along(steps: Array, k: float) -> Vector3:
	var at := k * (steps.size() - 1)
	return steps[int(at)].lerp(steps[mini(int(at) + 1, steps.size() - 1)], at - int(at))


## 입구에서 금고까지 걸어갔다 돌아오는 길. 벽을 뚫지 않는다.
static func route(site_key: String) -> Array:
	var layout := SiteLayout.build(site_key, SEED)
	var cells := layout.walkable()
	var start := Vector2i(roundi(SiteLayout.SPAWN.x / SiteLayout.CELL), roundi(SiteLayout.SPAWN.z / SiteLayout.CELL))
	var from := {start: start}
	var queue: Array[Vector2i] = [start]
	var safe: Vector3 = layout.containers.safe.pos
	var goal := start
	var best := INF
	var next := 0
	while next < queue.size():
		var c := queue[next]
		next += 1
		var gap := Vector2(c.x * SiteLayout.CELL - safe.x, c.y * SiteLayout.CELL - safe.z).length()
		if gap < best:
			best = gap
			goal = c
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if cells.has(c + d) and not from.has(c + d):
				from[c + d] = c
				queue.append(c + d)
	var steps: Array[Vector3] = []
	while goal != start:
		steps.push_front(Vector3(goal.x, 0, goal.y) * SiteLayout.CELL)
		goal = from[goal]
	steps.push_front(SiteLayout.SPAWN)
	var out := []
	# 가는 길 네 지점, 금고 앞에서 돌아서기, 돌아오는 길 한 지점
	var marks := [0.0, 0.33, 0.66, 1.0, 1.0, 0.5]
	for i in marks.size():
		var a := roundi(marks[i] * (steps.size() - 1))
		var b := roundi(marks[mini(i + 1, marks.size() - 1)] * (steps.size() - 1))
		var part := steps.slice(mini(a, b), maxi(a, b) + 1)
		if b < a:
			part.reverse()
		out.append([LEFT[i], steps[a], 0.0, part])
	for i in out.size():
		var ahead: Vector3 = out[mini(i + 1, out.size() - 1)][1] - out[i][1]
		if i in [3, 5]:
			ahead = steps[0] - out[i][1]
		out[i][2] = atan2(-ahead.x, -ahead.z) if ahead.length() > 0.1 else out[i - 1][2]
	return out
