class_name MainMenu
extends Control

@export var click_sound: AudioStream = preload("res://assets/audio/ui/wheel_close.wav")
@export var hover_sound: AudioStream = preload("res://assets/audio/ui/wheel_hover.wav")

@onready var play_btn: Button = find_child("PlayButton", true, false) as Button
@onready var codex_btn: Button = find_child("CodexButton", true, false) as Button
@onready var settings_btn: Button = find_child("SettingsButton", true, false) as Button
@onready var quit_btn: Button = find_child("QuitButton", true, false) as Button
@onready var codex_modal: Control = find_child("CodexModal", true, false) as Control
@onready var codex_list: VBoxContainer = find_child("CodexList", true, false) as VBoxContainer
@onready var codex_close_btn: Button = find_child("CodexCloseButton", true, false) as Button

@onready var settings_modal: Control = find_child("SettingsModal", true, false) as Control
@onready var master_slider: HSlider = find_child("MasterSlider", true, false) as HSlider
@onready var settings_close_btn: Button = find_child("SettingsCloseButton", true, false) as Button

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if play_btn:
		play_btn.pressed.connect(_on_play_pressed)
		_setup_button_audio(play_btn)
	if codex_btn:
		codex_btn.pressed.connect(_on_codex_pressed)
		_setup_button_audio(codex_btn)
	if settings_btn:
		settings_btn.pressed.connect(_on_settings_pressed)
		_setup_button_audio(settings_btn)
	if quit_btn:
		quit_btn.pressed.connect(_on_quit_pressed)
		_setup_button_audio(quit_btn)
		
	if codex_close_btn:
		codex_close_btn.pressed.connect(func(): codex_modal.visible = false)
		_setup_button_audio(codex_close_btn)
	if settings_close_btn:
		settings_close_btn.pressed.connect(func(): settings_modal.visible = false)
		_setup_button_audio(settings_close_btn)

	if master_slider:
		master_slider.value_changed.connect(_on_volume_changed)

	if codex_modal:
		codex_modal.visible = false
	if settings_modal:
		settings_modal.visible = false


func _setup_button_audio(btn: Button) -> void:
	btn.mouse_entered.connect(func():
		if hover_sound:
			var audio = AudioStreamPlayer.new()
			audio.stream = hover_sound
			add_child(audio)
			audio.play()
			audio.finished.connect(audio.queue_free)
	)


func _play_click() -> void:
	if click_sound:
		var audio = AudioStreamPlayer.new()
		audio.stream = click_sound
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)


func _on_play_pressed() -> void:
	_play_click()
	get_tree().change_scene_to_file("res://scenes/ui/MapSelectMenu.tscn")


func _on_codex_pressed() -> void:
	_play_click()
	if not codex_modal:
		return
		
	# Populate codex
	if codex_list:
		for c in codex_list.get_children():
			c.queue_free()
			
		var all_ups = UpgradeDatabase.get_all_upgrades()
		for up in all_ups:
			var panel = PanelContainer.new()
			var style = StyleBoxFlat.new()
			style.bg_color = Color(0.12, 0.14, 0.18, 0.9)
			style.border_color = up.get_rarity_color()
			style.border_width_left = 3
			style.corner_radius_top_left = 6
			style.corner_radius_top_right = 6
			style.corner_radius_bottom_left = 6
			style.corner_radius_bottom_right = 6
			panel.add_theme_stylebox_override("panel", style)
			
			var margin = MarginContainer.new()
			margin.add_theme_constant_override("margin_left", 12)
			margin.add_theme_constant_override("margin_right", 12)
			margin.add_theme_constant_override("margin_top", 8)
			margin.add_theme_constant_override("margin_bottom", 8)
			panel.add_child(margin)
			
			var hbox = HBoxContainer.new()
			margin.add_child(hbox)
			
			var title_lbl = Label.new()
			title_lbl.text = "[%s] %s" % [up.get_rarity_name(), up.title]
			title_lbl.add_theme_color_override("font_color", up.get_rarity_color())
			title_lbl.custom_minimum_size = Vector2(200, 0)
			hbox.add_child(title_lbl)
			
			var desc_lbl = Label.new()
			desc_lbl.text = up.get_description_for_level(1)
			desc_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.92))
			desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hbox.add_child(desc_lbl)
			
			codex_list.add_child(panel)
			
	codex_modal.visible = true


func _on_settings_pressed() -> void:
	_play_click()
	if settings_modal:
		settings_modal.visible = true


func _on_volume_changed(val: float) -> void:
	var bus_idx = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(val))


func _on_quit_pressed() -> void:
	_play_click()
	get_tree().quit()
