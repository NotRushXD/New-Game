class_name PlayerController
extends CharacterBody3D

@export var move_speed: float = 8.5
@export var dash_speed: float = 19.0
@export var dash_duration: float = 0.22
@export var dash_cooldown: float = 1.1
@export var gravity: float = 26.0
@export var rotation_speed: float = 14.0

var touch_move_input: Vector2 = Vector2.ZERO
var camera_yaw_rad: float = deg_to_rad(45.0)

var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _walk_cycle: float = 0.0
var _step_accum: float = 0.0

var _visual_root: Node3D
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _torso: MeshInstance3D

func _ready() -> void:
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.45
	_build_procedural_character()

func _build_procedural_character() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	var armor_mat := StandardMaterial3D.new()
	armor_mat.albedo_color = Color("#3b82f6")
	armor_mat.roughness = 0.55

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color("#f59e0b")
	trim_mat.roughness = 0.4

	var skin_mat := StandardMaterial3D.new()
	skin_mat.albedo_color = Color("#f3c6a5")
	skin_mat.roughness = 0.7

	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("#1f2937")
	dark_mat.roughness = 0.8

	# Torso
	_torso = MeshInstance3D.new()
	var torso_box := BoxMesh.new()
	torso_box.size = Vector3(0.62, 0.72, 0.38)
	_torso.mesh = torso_box
	_torso.material_override = armor_mat
	_torso.position = Vector3(0.0, 0.98, 0.0)
	_visual_root.add_child(_torso)

	# Shoulder crest / cloak accent
	var crest := MeshInstance3D.new()
	var crest_box := BoxMesh.new()
	crest_box.size = Vector3(0.74, 0.16, 0.44)
	crest.mesh = crest_box
	crest.material_override = trim_mat
	crest.position = Vector3(0.0, 0.28, 0.0)
	_torso.add_child(crest)

	# Head
	var head := MeshInstance3D.new()
	var head_box := BoxMesh.new()
	head_box.size = Vector3(0.46, 0.46, 0.46)
	head.mesh = head_box
	head.material_override = skin_mat
	head.position = Vector3(0.0, 0.62, 0.0)
	_torso.add_child(head)

	# Hood/Helm
	var helm := MeshInstance3D.new()
	var helm_box := BoxMesh.new()
	helm_box.size = Vector3(0.5, 0.22, 0.5)
	helm.mesh = helm_box
	helm.material_override = armor_mat
	helm.position = Vector3(0.0, 0.18, 0.0)
	head.add_child(helm)

	# Arms
	var arm_box := BoxMesh.new()
	arm_box.size = Vector3(0.2, 0.56, 0.2)
	_left_arm = MeshInstance3D.new()
	_left_arm.mesh = arm_box
	_left_arm.material_override = armor_mat
	_left_arm.position = Vector3(-0.44, 0.04, 0.0)
	_torso.add_child(_left_arm)

	_right_arm = MeshInstance3D.new()
	_right_arm.mesh = arm_box
	_right_arm.material_override = armor_mat
	_right_arm.position = Vector3(0.44, 0.04, 0.0)
	_torso.add_child(_right_arm)

	# Legs
	var leg_box := BoxMesh.new()
	leg_box.size = Vector3(0.22, 0.56, 0.24)
	_left_leg = MeshInstance3D.new()
	_left_leg.mesh = leg_box
	_left_leg.material_override = dark_mat
	_left_leg.position = Vector3(-0.17, 0.34, 0.0)
	_visual_root.add_child(_left_leg)

	_right_leg = MeshInstance3D.new()
	_right_leg.mesh = leg_box
	_right_leg.material_override = dark_mat
	_right_leg.position = Vector3(0.17, 0.34, 0.0)
	_visual_root.add_child(_right_leg)

func request_dash() -> void:
	if _dash_timer > 0.0 or _dash_cooldown_timer > 0.0:
		return
	var input_vec := _get_combined_input()
	if input_vec.length() > 0.1:
		_dash_dir = _input_to_world_dir(input_vec)
	else:
		_dash_dir = -_visual_root.global_transform.basis.z.normalized()
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	AudioManager.play_sfx("dash", -4.0, 0.06)

func get_dash_cooldown_ratio() -> float:
	if dash_cooldown <= 0.0:
		return 0.0
	return clampf(_dash_cooldown_timer / dash_cooldown, 0.0, 1.0)

func _physics_process(delta: float) -> void:
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)

	if Input.is_action_just_pressed("dash"):
		request_dash()

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.5

	var world_dir := Vector3.ZERO
	if _dash_timer > 0.0:
		_dash_timer -= delta
		world_dir = _dash_dir
		velocity.x = world_dir.x * dash_speed
		velocity.z = world_dir.z * dash_speed
	else:
		var input_vec := _get_combined_input()
		if input_vec.length() > 0.08:
			world_dir = _input_to_world_dir(input_vec)
			var speed := move_speed * minf(1.0, input_vec.length())
			velocity.x = lerpf(velocity.x, world_dir.x * speed, 14.0 * delta)
			velocity.z = lerpf(velocity.z, world_dir.z * speed, 14.0 * delta)
		else:
			velocity.x = lerpf(velocity.x, 0.0, 16.0 * delta)
			velocity.z = lerpf(velocity.z, 0.0, 16.0 * delta)

	move_and_slide()
	_update_visual_animation(delta, world_dir)

func _get_combined_input() -> Vector2:
	if touch_move_input.length() > 0.05:
		return touch_move_input
	var kb := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return kb

func _input_to_world_dir(input_vec: Vector2) -> Vector3:
	var forward := Vector3(-sin(camera_yaw_rad), 0.0, -cos(camera_yaw_rad)).normalized()
	var right := Vector3(cos(camera_yaw_rad), 0.0, -sin(camera_yaw_rad)).normalized()
	var dir := (right * input_vec.x) + (forward * -input_vec.y)
	if dir.length_squared() > 0.0001:
		return dir.normalized()
	return Vector3.ZERO

func _update_visual_animation(delta: float, move_dir: Vector3) -> void:
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if move_dir.length_squared() > 0.01:
		var target_angle := atan2(-move_dir.x, -move_dir.z)
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, target_angle, rotation_speed * delta)

	if _dash_timer > 0.0:
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.32, 18.0 * delta)
		_left_arm.rotation.x = 0.8
		_right_arm.rotation.x = 0.8
		_left_leg.rotation.x = -0.6
		_right_leg.rotation.x = -0.6
	elif horiz_speed > 0.4:
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, -0.08, 10.0 * delta)
		_walk_cycle += delta * horiz_speed * 1.45
		var swing := sin(_walk_cycle) * 0.65
		_left_leg.rotation.x = swing
		_right_leg.rotation.x = -swing
		_left_arm.rotation.x = -swing * 0.85
		_right_arm.rotation.x = swing * 0.85
		_torso.position.y = 0.98 + absf(sin(_walk_cycle)) * 0.06

		_step_accum += delta * horiz_speed
		if _step_accum >= 3.2 and is_on_floor():
			_step_accum = 0.0
			AudioManager.play_sfx("footstep", -14.0, 0.14)
	else:
		_visual_root.rotation.x = lerpf(_visual_root.rotation.x, 0.0, 10.0 * delta)
		_walk_cycle += delta * 2.2
		_left_leg.rotation.x = lerpf(_left_leg.rotation.x, 0.0, 12.0 * delta)
		_right_leg.rotation.x = lerpf(_right_leg.rotation.x, 0.0, 12.0 * delta)
		_left_arm.rotation.x = lerpf(_left_arm.rotation.x, 0.0, 12.0 * delta)
		_right_arm.rotation.x = lerpf(_right_arm.rotation.x, 0.0, 12.0 * delta)
		_torso.position.y = 0.98 + sin(_walk_cycle) * 0.025
