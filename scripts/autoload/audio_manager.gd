extends Node

const POOL_SIZE := 6

var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0
var _streams: Dictionary = {}

func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_preload_sfx("ui_click", "res://assets/audio/ui_click.wav")
	_preload_sfx("footstep", "res://assets/audio/footstep.wav")
	_preload_sfx("dash", "res://assets/audio/dash.wav")

func _preload_sfx(key: String, path: String) -> void:
	if ResourceLoader.exists(path):
		_streams[key] = load(path)

func play_sfx(key: String, volume_db: float = -6.0, pitch_variance: float = 0.08) -> void:
	if not _streams.has(key):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stream = _streams[key]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	p.play()
