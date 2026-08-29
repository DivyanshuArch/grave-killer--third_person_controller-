class_name PauseMenu
extends Control

@export var click_sound: AudioStream = preload("res://assets/audio/ui/wheel_close.wav")

@onready var resume_btn: Button = find_child("ResumeButton", true, false) as Button
@onready var restart_btn: Button = find_child("RestartButton", true, false) as Button
@onready var quit_btn: Button = find_child("QuitButton", true, false) as Button
@onready var upgrades_list: VBoxContainer = find_child("UpgradesListContainer", true, false) as VBoxContainer

var is_paused_by_menu: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	
	if resume_btn:
		resume_btn.pressed.connect(resume_game)
	if restart_btn:
		restart_btn.pressed.connect(_on_restart_pressed)
	if quit_btn:
		quit_btn.pressed.connect(_on_quit_pressed)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		var up_ui = get_tree().root.find_child("UpgradeChoiceUI", true, false)
		if up_ui and up_ui.visible:
			return # Don't toggle pause if picking upgrade
			
		var go_ui = get_tree().root.find_child("GameOverUI", true, false)
		if go_ui and go_ui.visible:
			return # Don't toggle pause if game over
			
		if is_paused_by_menu:
			resume_game()
		else:
			pause_game()


func pause_game() -> void:
	is_paused_by_menu = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_populate_upgrades()


func resume_game() -> void:
	if click_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = click_sound
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
		
	is_paused_by_menu = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _populate_upgrades() -> void:
	if not upgrades_list:
		return
		
	for child in upgrades_list.get_children():
		child.queue_free()
		
	var players = get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return
	var up_mgr = players[0].find_child("UpgradeManager", true, false) as UpgradeManager
	if not up_mgr or up_mgr.acquired_upgrades.is_empty():
		var empty_lbl = Label.new()
		empty_lbl.text = "No upgrades acquired yet."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_color_override("font_color", Color.GRAY)
		upgrades_list.add_child(empty_lbl)
		return

	for id in up_mgr.acquired_upgrades:
		var lvl = up_mgr.acquired_upgrades[id]
		var up = UpgradeDatabase.get_upgrade(id)
		if not up:
			continue
			
		var row = PanelContainer.new()
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.14, 0.16, 0.2, 0.8)
		style.border_color = up.get_rarity_color()
		style.border_width_left = 2
		style.corner_radius_top_left = 4
		style.corner_radius_top_right = 4
		style.corner_radius_bottom_left = 4
		style.corner_radius_bottom_right = 4
		row.add_theme_stylebox_override("panel", style)
		
		var margin = MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 8)
		margin.add_theme_constant_override("margin_right", 8)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 6)
		row.add_child(margin)
		
		var hbox = HBoxContainer.new()
		margin.add_child(hbox)
		
		var name_lbl = Label.new()
		name_lbl.text = "%s (Lvl %d)" % [up.title, lvl]
		name_lbl.add_theme_color_override("font_color", up.get_rarity_color())
		name_lbl.custom_minimum_size = Vector2(160, 0)
		hbox.add_child(name_lbl)
		
		var desc_lbl = Label.new()
		desc_lbl.text = up.get_description_for_level(lvl)
		desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.add_child(desc_lbl)
		
		upgrades_list.add_child(row)


func _on_restart_pressed() -> void:
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("restart_run"):
		gm.restart_run()
	else:
		get_tree().paused = false
		get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("return_to_main_menu"):
		gm.return_to_main_menu()
	else:
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/ui/MainMenu.tscn")
