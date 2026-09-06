class_name GameManager
extends Node

signal xp_changed(current: int, max_val: int, level: int)
signal coins_changed(coins: int)
signal level_up_triggered(new_level: int)
signal kills_changed(kills: int)
signal time_changed(seconds: float)
signal run_ended(victory: bool, stats: Dictionary)

@export var max_survival_time: float = 600.0 # 10 Minutes standard run
@export var is_endless: bool = false
@export var level_up_sound: AudioStream = preload("res://assets/audio/ui/wheel_open.wav")
@export var level_xp_base: float = 8.0
@export var level_xp_multiplier: float = 6.0
@export var level_xp_exponent: float = 1.2

var survival_time: float = 0.0
var kill_count: int = 0
var current_level: int = 1
var current_xp: int = 0
var current_coins: int = 0
var xp_to_next_level: int = 10
var is_game_active: bool = true
var is_game_over: bool = false

var player: CharacterBody3D = null
var upgrade_choice_ui: Control = null
var game_over_ui: Control = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_find_references()
	
	# Initial signal emit
	xp_changed.emit(current_xp, xp_to_next_level, current_level)
	coins_changed.emit(current_coins)
	kills_changed.emit(kill_count)
	time_changed.emit(survival_time)


func _find_references() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		player = players[0] as CharacterBody3D
		
	upgrade_choice_ui = find_child("UpgradeChoiceUI", true, false) as Control
	if not upgrade_choice_ui:
		var uis = get_tree().get_nodes_in_group("upgrade_ui")
		if not uis.is_empty():
			upgrade_choice_ui = uis[0] as Control
			
	game_over_ui = find_child("GameOverUI", true, false) as Control
	if not game_over_ui:
		var go_uis = get_tree().get_nodes_in_group("game_over_ui")
		if not go_uis.is_empty():
			game_over_ui = go_uis[0] as Control


func _process(delta: float) -> void:
	if not is_game_active or is_game_over or get_tree().paused:
		return
		
	survival_time += delta
	time_changed.emit(survival_time)
	
	if not is_endless and survival_time >= max_survival_time and not is_game_over:
		trigger_victory()


func add_xp(amount: int) -> void:
	if is_game_over:
		return
		
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		_trigger_level_up()
		
	xp_changed.emit(current_xp, xp_to_next_level, current_level)


func spend_xp(amount: int) -> bool:
	if current_xp >= amount:
		current_xp -= amount
		xp_changed.emit(current_xp, xp_to_next_level, current_level)
		return true
	return false


func add_coins(amount: int) -> void:
	if is_game_over:
		return
	current_coins += amount
	coins_changed.emit(current_coins)


func spend_coins(amount: int) -> bool:
	if current_coins >= amount:
		current_coins -= amount
		coins_changed.emit(current_coins)
		return true
	return false


func _calculate_next_level_xp(level: int) -> int:
	# Smooth, lower scaling curve: reduced multiplier and exponent
	return int(level_xp_base + (pow(level, level_xp_exponent) * level_xp_multiplier))


func _trigger_level_up() -> void:
	current_level += 1
	xp_to_next_level = _calculate_next_level_xp(current_level)
	
	if level_up_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = level_up_sound
		audio.pitch_scale = 1.2
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
		
	level_up_triggered.emit(current_level)
	
	# Show Upgrade Choice Menu
	if not upgrade_choice_ui:
		_find_references()
		
	if upgrade_choice_ui and upgrade_choice_ui.has_method("open_upgrade_selection"):
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var up_mgr = player.find_child("UpgradeManager", true, false) as UpgradeManager if player else null
		var current_upgrades = up_mgr.acquired_upgrades if up_mgr else {}
		upgrade_choice_ui.open_upgrade_selection(current_upgrades)


func on_upgrade_chosen(upgrade: UpgradeData) -> void:
	if player:
		var up_mgr = player.find_child("UpgradeManager", true, false) as UpgradeManager
		if up_mgr:
			up_mgr.apply_upgrade(upgrade)
			
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func record_kill() -> void:
	if is_game_over:
		return
	kill_count += 1
	kills_changed.emit(kill_count)


func game_over() -> void:
	if is_game_over:
		return
	is_game_over = true
	is_game_active = false
	
	var stats = get_run_stats()
	run_ended.emit(false, stats)
	
	if not game_over_ui:
		_find_references()
	if game_over_ui and game_over_ui.has_method("show_game_over"):
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		game_over_ui.show_game_over(false, stats)


func trigger_victory() -> void:
	if is_game_over:
		return
	is_game_over = true
	is_game_active = false
	
	var stats = get_run_stats()
	run_ended.emit(true, stats)
	
	if not game_over_ui:
		_find_references()
	if game_over_ui and game_over_ui.has_method("show_game_over"):
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		game_over_ui.show_game_over(true, stats)


func get_run_stats() -> Dictionary:
	var up_dict = {}
	if player:
		var up_mgr = player.find_child("UpgradeManager", true, false) as UpgradeManager
		if up_mgr:
			up_dict = up_mgr.acquired_upgrades
			
	return {
		"time_survived": survival_time,
		"kills": kill_count,
		"level": current_level,
		"coins": current_coins,
		"upgrades": up_dict
	}


func restart_run() -> void:
	get_tree().paused = false
	SceneLoader.reload_current_scene()


func return_to_main_menu() -> void:
	get_tree().paused = false
	SceneLoader.load_scene("res://scenes/ui/MainMenu.tscn")
