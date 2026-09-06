class_name MapSelectMenu
extends Control

@export var click_sound: AudioStream = preload("res://assets/audio/ui/wheel_close.wav")
@export var hover_sound: AudioStream = preload("res://assets/audio/ui/wheel_hover.wav")

@onready var maps_container: HBoxContainer = find_child("MapsContainer", true, false) as HBoxContainer
@onready var back_button: Button = find_child("BackButton", true, false) as Button
@onready var casual_btn: Button = find_child("CasualBtn", true, false) as Button
@onready var normal_btn: Button = find_child("NormalBtn", true, false) as Button
@onready var hardcore_btn: Button = find_child("HardcoreBtn", true, false) as Button
@onready var madness_btn: Button = find_child("MadnessBtn", true, false) as Button
@onready var diff_desc_lbl: Label = find_child("DiffDescLabel", true, false) as Label

func _ready() -> void:
	if back_button:
		back_button.pressed.connect(_on_back_pressed)

	_setup_difficulty_buttons()
	_populate_maps()


func _setup_difficulty_buttons() -> void:
	if casual_btn:
		casual_btn.pressed.connect(func(): _set_difficulty(RunSettings.Difficulty.CASUAL))
	if normal_btn:
		normal_btn.pressed.connect(func(): _set_difficulty(RunSettings.Difficulty.NORMAL))
	if hardcore_btn:
		hardcore_btn.pressed.connect(func(): _set_difficulty(RunSettings.Difficulty.HARDCORE))
	if madness_btn:
		madness_btn.pressed.connect(func(): _set_difficulty(RunSettings.Difficulty.MADNESS))

	_refresh_difficulty_ui()


func _set_difficulty(diff: RunSettings.Difficulty) -> void:
	RunSettings.current_difficulty = diff
	if click_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = click_sound
		audio.pitch_scale = 1.15
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
	_refresh_difficulty_ui()


func _refresh_difficulty_ui() -> void:
	var curr = RunSettings.current_difficulty
	_style_diff_btn(casual_btn, curr == RunSettings.Difficulty.CASUAL, RunSettings.get_difficulty_color(RunSettings.Difficulty.CASUAL))
	_style_diff_btn(normal_btn, curr == RunSettings.Difficulty.NORMAL, RunSettings.get_difficulty_color(RunSettings.Difficulty.NORMAL))
	_style_diff_btn(hardcore_btn, curr == RunSettings.Difficulty.HARDCORE, RunSettings.get_difficulty_color(RunSettings.Difficulty.HARDCORE))
	_style_diff_btn(madness_btn, curr == RunSettings.Difficulty.MADNESS, RunSettings.get_difficulty_color(RunSettings.Difficulty.MADNESS))

	if diff_desc_lbl:
		diff_desc_lbl.text = RunSettings.get_difficulty_description(curr)
		diff_desc_lbl.add_theme_color_override("font_color", RunSettings.get_difficulty_color(curr))


func _style_diff_btn(btn: Button, is_selected: bool, col: Color) -> void:
	if not btn:
		return
	var style = StyleBoxFlat.new()
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	
	if is_selected:
		style.bg_color = col * Color(0.3, 0.3, 0.3, 0.95)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.border_color = col
		btn.add_theme_color_override("font_color", Color.WHITE)
	else:
		style.bg_color = Color(0.1, 0.12, 0.16, 0.7)
		btn.add_theme_color_override("font_color", Color(0.65, 0.7, 0.75))
		
	btn.add_theme_stylebox_override("normal", style)


func _populate_maps() -> void:
	if not maps_container:
		return

	for child in maps_container.get_children():
		child.queue_free()

	var maps = MapDatabase.get_all_maps()
	for map_data in maps:
		var card = _create_map_card(map_data)
		maps_container.add_child(card)


func _create_map_card(map: MapData) -> Control:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(280, 380)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.11, 0.15, 0.95)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = map.theme_color
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.shadow_color = map.theme_color * Color(1, 1, 1, 0.25)
	style.shadow_size = 6
	panel.add_theme_stylebox_override("panel", style)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Map Title
	var title_lbl = Label.new()
	title_lbl.text = map.name
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", map.theme_color)
	vbox.add_child(title_lbl)

	# Difficulty stars
	var diff_stars = ""
	for i in range(map.difficulty):
		diff_stars += "[img width=14 height=14]res://assets/icons/ui/star.svg[/img]"
	var diff_lbl = RichTextLabel.new()
	diff_lbl.bbcode_enabled = true
	diff_lbl.fit_content = true
	diff_lbl.scroll_active = false
	diff_lbl.text = "[center]Map Tier: " + diff_stars + "[/center]"
	diff_lbl.add_theme_color_override("default_color", Color(1, 0.85, 0.3))
	diff_lbl.add_theme_font_size_override("normal_font_size", 13)
	vbox.add_child(diff_lbl)

	# Description
	var desc_lbl = Label.new()
	desc_lbl.text = map.description
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	vbox.add_child(desc_lbl)

	# Enemy Types preview
	var enemy_lbl = Label.new()
	enemy_lbl.text = "Threats:\n" + ", ".join(map.enemy_types)
	enemy_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	enemy_lbl.add_theme_font_size_override("font_size", 11)
	enemy_lbl.add_theme_color_override("font_color", Color(0.65, 0.75, 0.85))
	vbox.add_child(enemy_lbl)

	# Launch / Play Button
	var btn = Button.new()
	btn.text = "START RUN"
	btn.custom_minimum_size = Vector2(0, 42)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = map.theme_color * Color(0.35, 0.35, 0.35, 0.9)
	btn_style.border_width_left = 1
	btn_style.border_width_top = 1
	btn_style.border_width_right = 1
	btn_style.border_width_bottom = 1
	btn_style.border_color = map.theme_color
	btn_style.corner_radius_top_left = 8
	btn_style.corner_radius_top_right = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right = 8
	btn.add_theme_stylebox_override("normal", btn_style)

	btn.pressed.connect(func(): _on_select_map(map))
	btn.mouse_entered.connect(func(): _on_card_hover(panel))
	btn.mouse_exited.connect(func(): _on_card_unhover(panel))
	vbox.add_child(btn)

	panel.pivot_offset = Vector2(140, 190)
	return panel


func _on_card_hover(panel: PanelContainer) -> void:
	if hover_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = hover_sound
		audio.pitch_scale = randf_range(1.0, 1.2)
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
	var tween = create_tween()
	tween.tween_property(panel, "scale", Vector2(1.04, 1.04), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_card_unhover(panel: PanelContainer) -> void:
	var tween = create_tween()
	tween.tween_property(panel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _on_select_map(map: MapData) -> void:
	if click_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = click_sound
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
	SceneLoader.load_scene(map.scene_path, map)


func _on_back_pressed() -> void:
	SceneLoader.load_scene("res://scenes/ui/MainMenu.tscn")
