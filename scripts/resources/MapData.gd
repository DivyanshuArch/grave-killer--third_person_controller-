class_name MapData
extends Resource

@export var id: String = "map1"
@export var name: String = "Forsaken Village"
@export_multiline var description: String = "An overgrown medieval settlement overrun by zombies and restless spirits."
@export var scene_path: String = "res://scenes/maps/map1.tscn"
@export var difficulty: int = 1 # 1 to 5 stars
@export var enemy_types: PackedStringArray = PackedStringArray(["Zombies", "Ghosts", "Shooters", "Vampires"])
@export var theme_color: Color = Color(0.2, 0.7, 0.5)
