class_name MapDatabase
extends RefCounted

static var _maps: Array[MapData] = []
static var _initialized: bool = false

static func get_all_maps() -> Array[MapData]:
	_ensure_initialized()
	return _maps


static func get_map_by_id(id: String) -> MapData:
	_ensure_initialized()
	for m in _maps:
		if m.id == id:
			return m
	return null


static func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	
	# Map 1
	var m1 = MapData.new()
	m1.id = "map1"
	m1.name = "Forsaken Village"
	m1.description = "The ancient village square. Ample room to maneuver and kite hordes through alleyways."
	m1.scene_path = "res://scenes/maps/map1.tscn"
	m1.difficulty = 1
	m1.enemy_types = PackedStringArray(["Zombies", "Ghosts", "Shooters", "Vampires"])
	m1.theme_color = Color(0.25, 0.75, 0.55)
	_maps.append(m1)
	
	# Map 2
	var m2 = MapData.new()
	m2.id = "map2"
	m2.name = "Cursed Graveyard"
	m2.description = "A grim graveyard shrouded in mist. Claustrophobic tombstones, crypts, and relentless swarms."
	m2.scene_path = "res://scens/test.tscn"
	m2.difficulty = 2
	m2.enemy_types = PackedStringArray(["Armored Zombies", "Fast Ghosts", "Skeleton Snipers", "Vampire Lords"])
	m2.theme_color = Color(0.65, 0.35, 0.85)
	_maps.append(m2)
	
	# Map 3
	var m3 = MapData.new()
	m3.id = "map3"
	m3.name = "Dark Cathedral Ruins"
	m3.description = "Consecrated ground defiled by ancient evil. High enemy density and immediate elite encounters."
	m3.scene_path = "res://scenes/maps/map1.tscn"
	m3.difficulty = 3
	m3.enemy_types = PackedStringArray(["Berserk Zombies", "Phantom Wraiths", "Blood Vampires"])
	m3.theme_color = Color(0.9, 0.3, 0.25)
	_maps.append(m3)
