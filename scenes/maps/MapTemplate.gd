class_name MapTemplate
extends Node3D

@export_group("Map Identity & Tuning")
@export var map_id: String = "custom_map"
@export var map_name: String = "New Map"
@export var base_spawn_interval: float = 2.8
@export var max_active_enemies: int = 28

@export_group("Prefabs & Systems")
@export var player_prefab: PackedScene = preload("res://player/player.tscn")
@export var hud_scene: PackedScene = preload("res://scenes/ui/RogueliteHUD.tscn")
@export var vehicle_hud_scene: PackedScene = preload("res://scenes/ui/VehicleHUD.tscn")
@export var shop_ui_scene: PackedScene = preload("res://scenes/ui/ShopUI.tscn")
@export var upgrade_ui_scene: PackedScene = preload("res://scenes/ui/UpgradeChoiceUI.tscn")
@export var pause_menu_scene: PackedScene = preload("res://scenes/ui/PauseMenu.tscn")
@export var game_over_scene: PackedScene = preload("res://scenes/ui/GameOverUI.tscn")

@onready var nav_region: NavigationRegion3D = find_child("NavigationRegion3D", true, false) as NavigationRegion3D
@onready var spawn_point: Marker3D = find_child("SpawnPoint", true, false) as Marker3D

func _ready() -> void:
	# 1. Auto-spawn player if not already placed in scene
	_ensure_player()

	# 2. Navigation bake check
	if nav_region and nav_region.navigation_mesh:
		if nav_region.navigation_mesh.get_polygon_count() == 0:
			nav_region.bake_navigation_mesh(false)

	# 3. Initialize Roguelite Systems
	_setup_roguelite_systems()


func _ensure_player() -> void:
	var existing_players = get_tree().get_nodes_in_group("player")
	if existing_players.is_empty() and player_prefab:
		var p = player_prefab.instantiate() as CharacterBody3D
		if p:
			add_child(p)
			if spawn_point:
				p.global_position = spawn_point.global_position
				p.rotation = spawn_point.rotation
			else:
				p.global_position = Vector3(0, 0.5, 0)


func _setup_roguelite_systems() -> void:
	# 1. GameManager (handles score, survival timer, level-ups, game over)
	var gm = find_child("GameManager", true, false) as GameManager
	if not gm:
		gm = GameManager.new()
		gm.name = "GameManager"
		add_child(gm)

	# 2. WaveSpawner (handles streaming enemy spawns, horde surges, dread lord mini-bosses)
	var spawner = find_child("WaveSpawner", true, false) as WaveSpawner
	if not spawner:
		spawner = WaveSpawner.new()
		spawner.name = "WaveSpawner"
		spawner.current_spawn_interval = base_spawn_interval
		spawner.max_active_enemies = max_active_enemies
		add_child(spawner)

	# 3. CanvasLayer (houses Roguelite HUD, Upgrade Cards Modal, Pause Menu, Game Over)
	var canvas = find_child("RogueliteCanvas", true, false) as CanvasLayer
	if not canvas:
		canvas = CanvasLayer.new()
		canvas.name = "RogueliteCanvas"
		canvas.layer = 10
		add_child(canvas)

	if hud_scene and not canvas.find_child("RogueliteHUD", true, false):
		var hud = hud_scene.instantiate()
		canvas.add_child(hud)

	if vehicle_hud_scene and not canvas.find_child("VehicleHUD", true, false):
		var veh_hud = vehicle_hud_scene.instantiate()
		canvas.add_child(veh_hud)

	if shop_ui_scene and not canvas.find_child("ShopUI", true, false):
		var shop_ui = shop_ui_scene.instantiate()
		canvas.add_child(shop_ui)

	if upgrade_ui_scene and not canvas.find_child("UpgradeChoiceUI", true, false):
		var up_ui = upgrade_ui_scene.instantiate()
		canvas.add_child(up_ui)

	if pause_menu_scene and not canvas.find_child("PauseMenu", true, false):
		var pause_ui = pause_menu_scene.instantiate()
		canvas.add_child(pause_ui)

	if game_over_scene and not canvas.find_child("GameOverUI", true, false):
		var go_ui = game_over_scene.instantiate()
		canvas.add_child(go_ui)
