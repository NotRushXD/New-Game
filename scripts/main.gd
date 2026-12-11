extends Node3D

@onready var _sun: DirectionalLight3D = $DirectionalLight3D
@onready var _world_env: WorldEnvironment = $WorldEnvironment

func _ready() -> void:
	GameState.settings_changed.connect(_apply_scene_graphics)
	_apply_scene_graphics()

func _apply_scene_graphics() -> void:
	if _sun != null:
		_sun.shadow_enabled = GameState.shadows_enabled
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.fog_enabled = GameState.effects_enabled
