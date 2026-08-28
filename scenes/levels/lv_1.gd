extends Node3D

@onready var nav_region: NavigationRegion3D = find_child("NavigationRegion3D", true, false) as NavigationRegion3D

func _ready() -> void:
	if nav_region and nav_region.navigation_mesh:
		# Only bake if navigation mesh has not been baked yet in the editor
		if nav_region.navigation_mesh.get_polygon_count() == 0:
			nav_region.bake_navigation_mesh(false)
