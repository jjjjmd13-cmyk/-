class_name SoundBank
extends Node
## assets/audio 의 임시음. 같은 이름의 wav로 바꾸면 그대로 교체된다.

const ALERTS := ["stage_1", "stage_2", "stage_3", "stage_4", "stage_5", "tick"]
const MUSIC := ["music_office", "music_run"]
const EFFECTS := ["start", "pick", "drop", "throw", "break", "deny", "step", "load", "open", "work", "cash", "gavel", "bid", "crack", "shutter", "water"]

var _players := {}


func _ready() -> void:
	for bus in ["SFX", "Alert", "Music"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for key in EFFECTS + ALERTS + MUSIC:
		var player := AudioStreamPlayer.new()
		var stream: AudioStreamWAV = load("res://assets/audio/%s.wav" % key)
		if key in MUSIC or key == "stage_3":
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		player.stream = stream
		player.bus = "Music" if key in MUSIC else ("Alert" if key in ALERTS else "SFX")
		add_child(player)
		_players[key] = player


func play(key: String) -> void:
	_players[key].play()


func is_playing(key: String) -> bool:
	return _players[key].playing


func stop(key: String) -> void:
	_players[key].stop()


## 빈 문자열이면 배경음을 끈다.
func music(key: String) -> void:
	for m in MUSIC:
		if m != key:
			_players[m].stop()
	if key and not _players[key].playing:
		_players[key].play()


func stop_all() -> void:
	for key in _players:
		if key not in MUSIC:
			_players[key].stop()
