extends Node3D

@export var hud_scene: PackedScene = preload("res://scenes/ui/RogueliteHUD.tscn")
@export var upgrade_ui_scene: PackedScene = preload("res://scenes/ui/UpgradeChoiceUI.tscn")
@export var pause_menu_scene: PackedScene = preload("res://scenes/ui/PauseMenu.tscn")
@export var game_over_scene: PackedScene = preload("res://scenes/ui/GameOverUI.tscn")

@onready var nav_region: NavigationRegion3D = find_child("NavigationRegion3D", true, false) as NavigationRegion3D

func _ready() -> void:
	if nav_region and nav_region.navigation_mesh:
		if nav_region.navigation_mesh.get_polygon_count() == 0:
			nav_region.bake_navigation_mesh(false)

	_setup_roguelite_systems()


func _setup_roguelite_systems() -> void:
	# 1. GameManager
	var gm = find_child("GameManager", true, false) as GameManager
	if not gm:
		gm = GameManager.new()
		gm.name = "GameManager"
		add_child(gm)

	# 2. WaveSpawner with faster spawn rate for Map 2
	var spawner = find_child("WaveSpawner", true, false) as WaveSpawner
	if not spawner:
		spawner = WaveSpawner.new()
		spawner.name = "WaveSpawner"
		spawner.current_spawn_interval = 2.2 # slightly harder
		add_child(spawner)

	# 3. CanvasLayer for HUD and Menus
	var canvas = find_child("RogueliteCanvas", true, false) as CanvasLayer
	if not canvas:
		canvas = CanvasLayer.new()
		canvas.name = "RogueliteCanvas"
		canvas.layer = 10
		add_child(canvas)

	if hud_scene and not canvas.find_child("RogueliteHUD", true, false):
		var hud = hud_scene.instantiate()
		canvas.add_child(hud)

	if upgrade_ui_scene and not canvas.find_child("UpgradeChoiceUI", true, false):
		var up_ui = upgrade_ui_scene.instantiate()
		canvas.add_child(up_ui)

	if pause_menu_scene and not canvas.find_child("PauseMenu", true, false):
		var pause_ui = pause_menu_scene.instantiate()
		canvas.add_child(pause_ui)

	if game_over_scene and not canvas.find_child("GameOverUI", true, false):
		var go_ui = game_over_scene.instantiate()
		canvas.add_child(go_ui)
