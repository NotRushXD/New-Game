class_name TouchControls
extends Control

@export var player_path: NodePath

var _player: PlayerController = null
var _joystick_touch_id: int = -1
var _joystick_center: Vector2 = Vector2.ZERO
var _joystick_knob: Vector2 = Vector2.ZERO
var _base_radius: float = 78.0
var _knob_radius: float = 32.0

var _dash_btn: Button
var _dash_label: Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if player_path != NodePath():
		_player = get_node_or_null(player_path) as PlayerController

	_create_dash_button()
	_reset_joystick_rest_pos()
	GameState.settings_changed.connect(_on_settings_changed)
	_on_settings_changed()

func _create_dash_button() -> void:
	_dash_btn = Button.new()
	_dash_btn.text = "DASH"
	_dash_btn.custom_minimum_size = Vector2(116, 116)
	_dash_btn.anchor_left = 1.0
	_dash_btn.anchor_top = 1.0
	_dash_btn.anchor_right = 1.0
	_dash_btn.anchor_bottom = 1.0
	_dash_btn.offset_left = -164
	_dash_btn.offset_top = -164
	_dash_btn.offset_right = -48
	_dash_btn.offset_bottom = -48

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.16, 0.45, 0.85, 0.78)
	style.border_color = Color(0.75, 0.88, 1.0, 0.9)
	style.set_border_width_all(3)
	style.set_corner_radius_all(58)
	_dash_btn.add_theme_stylebox_override("normal", style)
	_dash_btn.add_theme_stylebox_override("hover", style)

	var pressed_style := style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = Color(0.25, 0.62, 1.0, 0.92)
	_dash_btn.add_theme_stylebox_override("pressed", pressed_style)
	_dash_btn.add_theme_font_size_override("font_size", 22)

	_dash_btn.pressed.connect(_on_dash_pressed)
	add_child(_dash_btn)

	_dash_label = Label.new()
	_dash_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dash_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dash_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dash_label.add_theme_font_size_override("font_size", 18)
	_dash_btn.add_child(_dash_label)

func _on_settings_changed() -> void:
	_base_radius = 78.0 * GameState.joystick_scale
	_knob_radius = 32.0 * GameState.joystick_scale
	_reset_joystick_rest_pos()
	queue_redraw()

func _reset_joystick_rest_pos() -> void:
	var vp_size := get_viewport_rect().size
	_joystick_center = Vector2(140.0 * GameState.joystick_scale, vp_size.y - 135.0 * GameState.joystick_scale)
	_joystick_knob = _joystick_center

func _process(_delta: float) -> void:
	if _player != null and _dash_btn != null:
		var ratio := _player.get_dash_cooldown_ratio()
		if ratio > 0.01:
			_dash_btn.modulate = Color(0.6, 0.6, 0.6, 0.8)
			_dash_label.text = "%.1f" % (ratio * _player.dash_cooldown)
		else:
			_dash_btn.modulate = Color(1, 1, 1, 1)
			_dash_label.text = ""

func _on_dash_pressed() -> void:
	if _player != null:
		_player.request_dash()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _joystick_touch_id == -1 and touch.position.x < get_viewport_rect().size.x * 0.5:
				_joystick_touch_id = touch.index
				_joystick_center = touch.position
				_joystick_knob = touch.position
				_update_player_input()
				queue_redraw()
		elif touch.index == _joystick_touch_id:
			_joystick_touch_id = -1
			_reset_joystick_rest_pos()
			_update_player_input()
			queue_redraw()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joystick_touch_id:
			var offset := drag.position - _joystick_center
			if offset.length() > _base_radius:
				offset = offset.normalized() * _base_radius
			_joystick_knob = _joystick_center + offset
			_update_player_input()
			queue_redraw()

func _update_player_input() -> void:
	if _player == null:
		return
	if _joystick_touch_id == -1:
		_player.touch_move_input = Vector2.ZERO
	else:
		var delta_vec := (_joystick_knob - _joystick_center) / maxf(1.0, _base_radius)
		_player.touch_move_input = delta_vec

func _draw() -> void:
	draw_circle(_joystick_center, _base_radius, Color(0.08, 0.12, 0.18, 0.42))
	draw_arc(_joystick_center, _base_radius, 0.0, TAU, 36, Color(0.85, 0.92, 1.0, 0.65), 3.0)
	draw_circle(_joystick_knob, _knob_radius, Color(0.88, 0.94, 1.0, 0.78))
