class_name Settings
extends RefCounted
## 화면·소리·키 설정. user://settings.cfg 에 저장한다.

const PATH := "user://settings.cfg"

static var reduce_shake := false
static var reduce_flash := false
static var subtitles := true
static var fullscreen := false
static var sensitivity := 0.12
static var fov := 70.0
static var volume_sfx := 0.8
static var volume_alert := 0.8
static var volume_music := 0.5
## 0 낮음, 1 보통, 2 높음
static var quality := 1
static var keys := {}

const FIELDS := ["reduce_shake", "reduce_flash", "subtitles", "fullscreen", "sensitivity", "fov", "volume_sfx", "volume_alert", "volume_music", "quality", "keys"]


static func load_file() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return
	var me: Script = load("res://scripts/settings.gd")
	for field in FIELDS:
		var now = me.get(field)
		var value = file.get_value("settings", field, now)
		if typeof(value) == typeof(now):
			me.set(field, value)
	GameText.locale = file.get_value("settings", "locale", "ko")


static func save_file() -> void:
	var file := ConfigFile.new()
	var me: Script = load("res://scripts/settings.gd")
	for field in FIELDS:
		file.set_value("settings", field, me.get(field))
	file.set_value("settings", "locale", GameText.locale)
	file.save(PATH)


static func apply(viewport: Viewport) -> void:
	for spec in [["SFX", volume_sfx], ["Alert", volume_alert], ["Music", volume_music]]:
		var bus := AudioServer.get_bus_index(spec[0])
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(spec[1], 0.0001)))
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	viewport.scaling_3d_scale = [0.75, 1.0, 1.0][quality]
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != fullscreen:
			DisplayServer.window_set_mode(mode)
