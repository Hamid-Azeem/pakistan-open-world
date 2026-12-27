extends Node
## Offline Audio Manager: Pakistani horns, dynamic RPM engine loops,
## Karachi/Islamabad city ambience, monsoon rain, and gameplay SFX pool.

var _streams: Dictionary = {}
var _ambient_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _engine_player: AudioStreamPlayer
var _horn_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_idx: int = 0
var _active_engine_type: String = ""

const AUDIO_FILES := {
	"horn_car": "res://assets/audio/horn_car.wav",
	"horn_bus": "res://assets/audio/horn_bus.wav",
	"horn_rickshaw": "res://assets/audio/horn_rickshaw.wav",
	"engine_car": "res://assets/audio/engine_car.wav",
	"engine_bike": "res://assets/audio/engine_bike.wav",
	"ambient_karachi": "res://assets/audio/ambient_karachi.wav",
	"ambient_islamabad": "res://assets/audio/ambient_islamabad.wav",
	"ambient_rain": "res://assets/audio/ambient_rain.wav",
	"step": "res://assets/audio/sfx_step.wav",
	"door": "res://assets/audio/sfx_door.wav",
	"crash": "res://assets/audio/sfx_crash.wav",
	"cash": "res://assets/audio/sfx_cash.wav",
	"mission_start": "res://assets/audio/sfx_mission_start.wav",
	"mission_complete": "res://assets/audio/sfx_mission_complete.wav",
	"ui_click": "res://assets/audio/sfx_ui_click.wav",
	"interact": "res://assets/audio/sfx_interact.wav",
	"refuel": "res://assets/audio/sfx_refuel.wav",
}

const LOOP_KEYS := ["engine_car", "engine_bike", "ambient_karachi", "ambient_islamabad", "ambient_rain"]


func _ready() -> void:
	for key in AUDIO_FILES:
		var path: String = AUDIO_FILES[key]
		if ResourceLoader.exists(path):
			var st: AudioStream = load(path)
			if st is AudioStreamWAV and LOOP_KEYS.has(key):
				var wav := st.duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = int(wav.data.size() / 2)
				_streams[key] = wav
			else:
				_streams[key] = st

	_ambient_player = AudioStreamPlayer.new()
	add_child(_ambient_player)

	_rain_player = AudioStreamPlayer.new()
	add_child(_rain_player)

	_engine_player = AudioStreamPlayer.new()
	add_child(_engine_player)

	_horn_player = AudioStreamPlayer.new()
	add_child(_horn_player)

	for i in range(6):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_pool.append(p)

	apply_volumes()


func apply_volumes() -> void:
	var sfx_v := float(GameState.settings.get("sfx_volume", 0.85))
	var amb_v := float(GameState.settings.get("ambient_volume", 0.65))
	var sfx_db := linear_to_db(maxf(0.001, sfx_v))
	var amb_db := linear_to_db(maxf(0.001, amb_v * 0.55))
	if _ambient_player:
		_ambient_player.volume_db = amb_db
	if _rain_player:
		_rain_player.volume_db = amb_db - 2.0
	if _engine_player:
		_engine_player.volume_db = linear_to_db(maxf(0.001, sfx_v * 0.45))
	if _horn_player:
		_horn_player.volume_db = sfx_db
	for p in _sfx_pool:
		p.volume_db = sfx_db


func play_city_ambient(city_id: String) -> void:
	var key := "ambient_karachi" if city_id == "karachi" else "ambient_islamabad"
	if not _streams.has(key):
		return
	if _ambient_player.stream != _streams[key]:
		_ambient_player.stream = _streams[key]
	if not _ambient_player.playing:
		_ambient_player.play()


func stop_all_world_audio() -> void:
	if _ambient_player:
		_ambient_player.stop()
	if _rain_player:
		_rain_player.stop()
	stop_engine()


func set_rain_active(active: bool) -> void:
	if not _streams.has("ambient_rain"):
		return
	if active:
		if _rain_player.stream != _streams["ambient_rain"]:
			_rain_player.stream = _streams["ambient_rain"]
		if not _rain_player.playing:
			_rain_player.play()
	else:
		if _rain_player.playing:
			_rain_player.stop()


func update_engine(engine_type: String, speed_ratio: float) -> void:
	var key := "engine_bike" if engine_type == "bike" else "engine_car"
	if not _streams.has(key):
		return
	if _active_engine_type != key or not _engine_player.playing:
		_active_engine_type = key
		_engine_player.stream = _streams[key]
		_engine_player.play()
	_engine_player.pitch_scale = clampf(0.78 + absf(speed_ratio) * 1.25, 0.72, 2.2)


func stop_engine() -> void:
	_active_engine_type = ""
	if _engine_player and _engine_player.playing:
		_engine_player.stop()


func play_horn(horn_type: String = "car") -> void:
	var key := "horn_car"
	if horn_type == "bus":
		key = "horn_bus"
	elif horn_type == "rickshaw" or horn_type == "bike":
		key = "horn_rickshaw"
	if _streams.has(key):
		_horn_player.stream = _streams[key]
		_horn_player.pitch_scale = randf_range(0.96, 1.04)
		_horn_player.play()


func play_sfx(key: String, pitch_jitter: float = 0.04) -> void:
	if not _streams.has(key) or _sfx_pool.is_empty():
		return
	var p := _sfx_pool[_sfx_idx]
	_sfx_idx = (_sfx_idx + 1) % _sfx_pool.size()
	p.stream = _streams[key]
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()
