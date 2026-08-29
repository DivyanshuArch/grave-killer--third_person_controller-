class_name UpgradeData
extends Resource

enum Rarity {
	COMMON,     # Gray / White
	RARE,       # Blue
	EPIC,       # Purple
	LEGENDARY   # Gold / Orange
}

enum UpgradeCategory {
	OFFENSIVE,
	DEFENSIVE,
	UTILITY,
	SPECIAL
}

@export var id: String = ""
@export var title: String = ""
@export_multiline var description_template: String = "" # e.g. "+{val}% Bullet Damage"
@export var icon_name: String = "sword" # or texture
@export var rarity: Rarity = Rarity.COMMON
@export var category: UpgradeCategory = UpgradeCategory.OFFENSIVE
@export var max_level: int = 5

# Stat Modification Values per level (indexed by level - 1, or formula)
@export var base_value: float = 10.0 # Base stat increase per level (e.g. +15% per rank)
@export var is_percentage: bool = true

# Custom stat key that this upgrade modifies
# e.g. "damage_multiplier", "fire_rate", "movement_speed", "max_health", "armor", "health_regen", 
# "magnet_radius", "crit_chance", "crit_damage", "knockback_power", "extra_projectiles", "lifesteal",
# "explosive_kills", "ammo_capacity", "reload_speed", "xp_multiplier"
@export var stat_key: String = "damage_multiplier"


func get_description_for_level(level: int) -> String:
	var val = base_value * level
	var delta_val = base_value
	
	var val_str = ("+%.1f%%" % delta_val) if is_percentage else ("+%.1f" % delta_val)
	if base_value == floor(base_value):
		val_str = ("+%d%%" % int(delta_val)) if is_percentage else ("+%d" % int(delta_val))
		
	var total_str = ("+%.1f%%" % val) if is_percentage else ("+%.1f" % val)
	if val == floor(val):
		total_str = ("+%d%%" % int(val)) if is_percentage else ("+%d" % int(val))
		
	var desc = description_template.replace("{val}", val_str).replace("{total}", total_str)
	return desc


func get_rarity_color() -> Color:
	match rarity:
		Rarity.COMMON:
			return Color(0.85, 0.85, 0.88, 1.0) # Light Silver / White
		Rarity.RARE:
			return Color(0.25, 0.65, 1.0, 1.0)   # Blue
		Rarity.EPIC:
			return Color(0.75, 0.25, 0.95, 1.0)  # Purple
		Rarity.LEGENDARY:
			return Color(1.0, 0.75, 0.15, 1.0)  # Gold
		_:
			return Color.WHITE


func get_rarity_name() -> String:
	match rarity:
		Rarity.COMMON:
			return "COMMON"
		Rarity.RARE:
			return "RARE"
		Rarity.EPIC:
			return "EPIC"
		Rarity.LEGENDARY:
			return "LEGENDARY"
		_:
			return "COMMON"
