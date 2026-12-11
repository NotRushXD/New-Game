class_name GameHUD
extends Control

@export var settings_menu_path: NodePath

var _region_label: Label
var _coords_label: Label
var _fps_label: Label
var _settings_menu: Control = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if settings_menu_path != NodePath():
		_settings_menu = get_node_or_null(settings_menu_path) as Control
	_build_ui()

func _build_ui() -> void:
	# Top-left region panel
	var panel := PanelContainer.new()
	panel.position = Vector2(20, 18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.11, 0.16, 0.78)
	style.set_corner_radius_all(10)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var vbox := VBoxContainer.new()
	panel.add_child(vbox)

	_region_label = Label.new()
	_region_label.add_theme_font_size_override("font_size", 20)
	_region_label.text = "Verdania • Blossom Vale"
	vbox.add_child(_region_label)

	_coords_label = Label.new()
	_coords_label.add_theme_font_size_override("font_size", 14)
	_coords_label.modulate = Color(0.78, 0.86, 0.95)
	_coords_label.text = "Temperate | X: 0  Z: 0"
	vbox.add_child(_coords_label)

	# Top-right FPS + Settings button
	var top_right := HBoxContainer.new()
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -250
	top_right.offset_top = 18
	top_right.offset_right = -20
	top_right.offset_bottom = 66
	top_right.add_theme_constant_override("separation", 12)
	add_child(top_right)

	_fps_label = Label.new()
	_fps_label.add_theme_font_size_override("font_size", 18)
	_fps_label.text = "60 FPS"
	_fps_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_right.add_child(_fps_label)

	var settings_btn := Button.new()
	settings_btn.text = "Settings"
	settings_btn.custom_minimum_size = Vector2(120, 44)
	settings_btn.add_theme_font_size_override("font_size", 18)
	settings_btn.pressed.connect(_on_settings_pressed)
	top_right.add_child(settings_btn)

func _process(_delta: float) -> void:
	var p := GameState.player_world_position
	_region_label.text = "%s • %s" % [GameState.current_continent, GameState.current_country]
	_coords_label.text = "%s | X: %d  Z: %d" % [GameState.current_biome.capitalize(), int(roundf(p.x)), int(roundf(p.z))]
	_fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func _on_settings_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if _settings_menu != null:
		_settings_menu.visible = true
