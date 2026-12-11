class_name SettingsMenu
extends Control

var _shadows_check: CheckButton
var _effects_check: CheckButton
var _joy_slider: HSlider
var _joy_val_label: Label
var _preset_buttons: Dictionary = {}
var _fps_buttons: Dictionary = {}

func _ready() -> void:
	visible = false
	_build_ui()
	_sync_from_state()

func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.04, 0.06, 0.1, 0.72)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 420)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.15, 0.22, 0.96)
	style.border_color = Color(0.32, 0.45, 0.65, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 24
	style.content_margin_right = 24
	style.content_margin_top = 20
	style.content_margin_bottom = 20
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Graphics & Controls"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	vbox.add_child(title)

	# Quality Presets
	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 10)
	vbox.add_child(preset_row)
	var preset_lbl := Label.new()
	preset_lbl.text = "Quality Preset:"
	preset_lbl.custom_minimum_size = Vector2(180, 0)
	preset_lbl.add_theme_font_size_override("font_size", 18)
	preset_row.add_child(preset_lbl)
	for key in ["low", "medium", "high"]:
		var b := Button.new()
		b.text = key.capitalize()
		b.custom_minimum_size = Vector2(100, 42)
		b.pressed.connect(_on_preset_pressed.bind(key))
		preset_row.add_child(b)
		_preset_buttons[key] = b

	# FPS Target
	var fps_row := HBoxContainer.new()
	fps_row.add_theme_constant_override("separation", 10)
	vbox.add_child(fps_row)
	var fps_lbl := Label.new()
	fps_lbl.text = "Target FPS:"
	fps_lbl.custom_minimum_size = Vector2(180, 0)
	fps_lbl.add_theme_font_size_override("font_size", 18)
	fps_row.add_child(fps_lbl)
	for fps in [60, 90, 120]:
		var b := Button.new()
		b.text = "%d FPS" % fps
		b.custom_minimum_size = Vector2(100, 42)
		b.pressed.connect(_on_fps_pressed.bind(fps))
		fps_row.add_child(b)
		_fps_buttons[fps] = b

	# Shadows & Effects
	_shadows_check = CheckButton.new()
	_shadows_check.text = "Dynamic Shadows"
	_shadows_check.add_theme_font_size_override("font_size", 18)
	_shadows_check.toggled.connect(_on_shadows_toggled)
	vbox.add_child(_shadows_check)

	_effects_check = CheckButton.new()
	_effects_check.text = "Atmospheric Effects"
	_effects_check.add_theme_font_size_override("font_size", 18)
	_effects_check.toggled.connect(_on_effects_toggled)
	vbox.add_child(_effects_check)

	# Joystick Size
	var joy_row := HBoxContainer.new()
	joy_row.add_theme_constant_override("separation", 10)
	vbox.add_child(joy_row)
	var joy_lbl := Label.new()
	joy_lbl.text = "Joystick Size:"
	joy_lbl.custom_minimum_size = Vector2(180, 0)
	joy_lbl.add_theme_font_size_override("font_size", 18)
	joy_row.add_child(joy_lbl)

	_joy_slider = HSlider.new()
	_joy_slider.min_value = 0.7
	_joy_slider.max_value = 1.4
	_joy_slider.step = 0.05
	_joy_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_joy_slider.value_changed.connect(_on_joy_changed)
	joy_row.add_child(_joy_slider)

	_joy_val_label = Label.new()
	_joy_val_label.custom_minimum_size = Vector2(60, 0)
	_joy_val_label.add_theme_font_size_override("font_size", 16)
	joy_row.add_child(_joy_val_label)

	# Close Button
	var close_btn := Button.new()
	close_btn.text = "Resume Game"
	close_btn.custom_minimum_size = Vector2(200, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.pressed.connect(_on_close_pressed)
	vbox.add_child(close_btn)

func _sync_from_state() -> void:
	_shadows_check.set_pressed_no_signal(GameState.shadows_enabled)
	_effects_check.set_pressed_no_signal(GameState.effects_enabled)
	_joy_slider.set_value_no_signal(GameState.joystick_scale)
	_joy_val_label.text = "%.2fx" % GameState.joystick_scale
	for k in _preset_buttons.keys():
		(_preset_buttons[k] as Button).disabled = (k == GameState.quality_preset)
	for f in _fps_buttons.keys():
		(_fps_buttons[f] as Button).disabled = (f == GameState.target_fps)

func _on_preset_pressed(key: String) -> void:
	AudioManager.play_sfx("ui_click")
	GameState.apply_preset(key)
	_sync_from_state()

func _on_fps_pressed(fps: int) -> void:
	AudioManager.play_sfx("ui_click")
	GameState.target_fps = fps
	GameState.apply_graphics_settings()
	GameState.save_settings()
	_sync_from_state()

func _on_shadows_toggled(pressed: bool) -> void:
	AudioManager.play_sfx("ui_click")
	GameState.shadows_enabled = pressed
	GameState.apply_graphics_settings()
	GameState.save_settings()

func _on_effects_toggled(pressed: bool) -> void:
	AudioManager.play_sfx("ui_click")
	GameState.effects_enabled = pressed
	GameState.apply_graphics_settings()
	GameState.save_settings()

func _on_joy_changed(val: float) -> void:
	GameState.joystick_scale = val
	_joy_val_label.text = "%.2fx" % val
	GameState.apply_graphics_settings()
	GameState.save_settings()

func _on_close_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	visible = false
