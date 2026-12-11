class_name IsometricCamera
extends Node3D

@export var target_path: NodePath
@export var follow_speed: float = 8.0
@export var distance: float = 20.0
@export var pitch_degrees: float = 48.0
@export var yaw_degrees: float = 45.0

var _target: Node3D = null
var _camera: Camera3D

func _ready() -> void:
	_camera = Camera3D.new()
	_camera.fov = 38.0
	_camera.far = 160.0
	add_child(_camera)

	rotation_degrees = Vector3(-pitch_degrees, yaw_degrees, 0.0)
	_camera.position = Vector3(0.0, 0.0, distance)

	if target_path != NodePath():
		_target = get_node_or_null(target_path)
	if _target != null:
		global_position = _target.global_position
		if _target is PlayerController:
			_target.camera_yaw_rad = deg_to_rad(yaw_degrees)

func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var desired := _target.global_position + Vector3(0.0, 0.8, 0.0)
	if _target is CharacterBody3D:
		desired += Vector3(_target.velocity.x, 0.0, _target.velocity.z) * 0.14
	global_position = global_position.lerp(desired, follow_speed * delta)
