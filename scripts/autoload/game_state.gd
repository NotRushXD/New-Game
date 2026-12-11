extends Node

signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"

var world_config: Dictionary = {}
var graphics_presets: Dictionary = {}

var world_seed: int = 421907
var quality_preset: String = "medium"
var target_fps: int = 60
var shadows_enabled: bool = true
var effects_enabled: bool = true
var joystick_scale: float = 1.0

var player_world_position: Vector3 = Vector3(-160.0, 2.0, -100.0)
var current_continent: String = "Verdania"
var current_country: String = "Blossom Vale"
var current_biome: String = "temperate"

func _ready() -> void:
	world_config = _load_json("res://data/world_config.json")
	graphics_presets = _load_json("res://data/graphics_presets.json")
	if world_config.has("default_seed"):
		world_seed = int(world_config["default_seed"])
	load_settings()
	apply_graphics_settings()

func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Missing JSON file: " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}

func apply_preset(preset_key: String) -> void:
	var presets: Dictionary = graphics_presets.get("presets", {})
	if not presets.has(preset_key):
		return
	quality_preset = preset_key
	var p: Dictionary = presets[preset_key]
	shadows_enabled = bool(p.get("shadows", true))
	effects_enabled = bool(p.get("effects", true))
	apply_graphics_settings()
	save_settings()

func apply_graphics_settings() -> void:
	Engine.max_fps = target_fps
	var vp := get_viewport()
	if vp != null:
		var presets: Dictionary = graphics_presets.get("presets", {})
		var p: Dictionary = presets.get(quality_preset, {})
		vp.scaling_3d_scale = float(p.get("render_scale", 0.9))
		var msaa_val := int(p.get("msaa", 0))
		vp.msaa_3d = Viewport.MSAA_2X if msaa_val == 1 else Viewport.MSAA_DISABLED
	settings_changed.emit()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("graphics", "preset", quality_preset)
	cfg.set_value("graphics", "target_fps", target_fps)
	cfg.set_value("graphics", "shadows", shadows_enabled)
	cfg.set_value("graphics", "effects", effects_enabled)
	cfg.set_value("controls", "joystick_scale", joystick_scale)
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	quality_preset = str(cfg.get_value("graphics", "preset", "medium"))
	target_fps = int(cfg.get_value("graphics", "target_fps", 60))
	shadows_enabled = bool(cfg.get_value("graphics", "shadows", true))
	effects_enabled = bool(cfg.get_value("graphics", "effects", true))
	joystick_scale = float(cfg.get_value("controls", "joystick_scale", 1.0))
