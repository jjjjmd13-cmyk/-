class_name SoundBank
extends Node
## 임시 효과음. 외부 음원 없이 코드로 만든다.

const RATE := 22050

var _players := {}


func _ready() -> void:
	_make("start", 0.45, func(t): return _tone(t, 660 if t < 0.2 else 990) * 0.4)
	_make("pick", 0.12, func(t): return _tone(t, 700 + t * 3000) * (1 - t / 0.12) * 0.35)
	_make("drop", 0.18, func(t): return (_noise() * 0.4 + _tone(t, 90)) * exp(-t * 25) * 0.6)
	_make("throw", 0.2, func(t): return _noise() * sin(PI * t / 0.2) * 0.25)
	_make("deny", 0.2, func(t): return signf(_tone(t, 170)) * 0.16)
	_make("step", 0.08, func(t): return _noise() * exp(-t * 60) * 0.18)
	_make("load", 0.5, func(t): return (_tone(t, 110) * exp(-t * 14) + _tone(t, 880 if t > 0.15 else 660) * 0.5 * exp(-t * 4)) * 0.55)
	_make("open", 0.4, func(t): return (_noise() * 0.3 + _tone(t, 240)) * exp(-t * 12) * 0.6)
	_make("stage_1", 1.2, func(t): return _noise() * sin(PI * t / 1.2) * (0.6 + 0.4 * _tone(t, 13)) * 0.12)
	_make("stage_2", 1.2, func(t): return _tone(t, 48) * exp(-t * 2) * 0.6 + (_tone(t, 820) * 0.25 if fmod(t, 0.4) < 0.18 and t < 0.7 else 0.0))
	_make("stage_3", 2.0, func(t): return sin(TAU * 600 * t - 120.0 * cos(TAU * t * 0.5) * 2.0) * 0.16, true)
	_make("stage_4", 1.3, func(t): return (_noise() * 0.6 + _tone(t, 42)) * exp(-t * 3) * 0.7)
	_make("tick", 0.09, func(t): return _tone(t, 1250) * (1 - t / 0.09) * 0.4)
	_make("stage_5", 3.0, func(t): return (_noise() * 0.6 + _tone(t, 36) * 0.6) * minf(1, t * 4) * exp(-t * 1.1) * 0.85)


static func _tone(t: float, hz: float) -> float:
	return sin(TAU * hz * t)


static func _noise() -> float:
	return randf_range(-1, 1)


func _make(key: String, seconds: float, wave: Callable, loop := false) -> void:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(wave.call(float(i) / RATE), -1, 1) * 32000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	_players[key] = player


func play(key: String) -> void:
	_players[key].play()


func is_playing(key: String) -> bool:
	return _players[key].playing


func stop_all() -> void:
	for p in _players.values():
		p.stop()


## 적재 완료음이 들리도록 사이렌은 낮게 깐다.
func _process(_delta: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(GameText.volume, 0.0001)))
