class_name UpgradeManager
extends Node

signal upgrade_applied(upgrade: UpgradeData, new_level: int)
signal upgrades_updated

@export var player: CharacterBody3D
@export var weapon_manager: WeaponManager
@export var health_component: HealthComponent

var acquired_upgrades: Dictionary = {} # upgrade_id -> level (int)

# Cached Computed Stats
var damage_multiplier: float = 1.0
var fire_rate_multiplier: float = 1.0
var movement_speed_multiplier: float = 1.0
var max_health_bonus: float = 0.0
var armor_reduction: float = 0.0
var health_regen: float = 0.0
var magnet_radius: float = 4.5
var xp_multiplier: float = 1.0
var crit_chance: float = 0.05
var crit_damage_multiplier: float = 1.5
var knockback_power: float = 1.0
var extra_projectiles: int = 0
var reload_speed_multiplier: float = 1.0
var lifesteal_chance: float = 0.0
var explosive_kills_chance: float = 0.0
var ammo_capacity_multiplier: float = 1.0

# Base Player / Weapon references for clean restoration
var base_walk_speed: float = 5.0
var base_sprint_speed: float = 8.5
var base_max_health: float = 100.0

var regen_accumulator: float = 0.0

func _ready() -> void:
	if not player:
		var parent = get_parent()
		if parent is CharacterBody3D:
			player = parent
			
	if player:
		base_walk_speed = player.get("walk_speed") if "walk_speed" in player else 5.0
		base_sprint_speed = player.get("sprint_speed") if "sprint_speed" in player else 8.5
		if not weapon_manager and player.has_node("WeaponManager"):
			weapon_manager = player.get_node("WeaponManager") as WeaponManager
		if not health_component and player.has_node("HealthComponent"):
			health_component = player.get_node("HealthComponent") as HealthComponent

	if health_component:
		base_max_health = health_component.max_health


func _process(delta: float) -> void:
	# Passive health regen tick
	if health_regen > 0.0 and health_component and not health_component.is_queued_for_deletion():
		regen_accumulator += delta
		if regen_accumulator >= 1.0:
			var heal_amount = health_regen * regen_accumulator
			health_component.heal(heal_amount)
			regen_accumulator = 0.0


func apply_upgrade(upgrade: UpgradeData) -> void:
	if not upgrade:
		return
		
	var current_lvl: int = acquired_upgrades.get(upgrade.id, 0)
	var new_lvl: int = mini(current_lvl + 1, upgrade.max_level)
	acquired_upgrades[upgrade.id] = new_lvl
	
	recalculate_all_stats()
	
	# Special immediate triggers (like instant heal on max health upgrade)
	if upgrade.id == "max_health" and health_component:
		health_component.heal(upgrade.base_value)
		
	upgrade_applied.emit(upgrade, new_lvl)
	upgrades_updated.emit()


func recalculate_all_stats() -> void:
	# Reset to defaults
	damage_multiplier = 1.0
	fire_rate_multiplier = 1.0
	movement_speed_multiplier = 1.0
	max_health_bonus = 0.0
	armor_reduction = 0.0
	health_regen = 0.0
	magnet_radius = 4.5
	xp_multiplier = 1.0
	crit_chance = 0.05
	crit_damage_multiplier = 1.5
	knockback_power = 1.0
	extra_projectiles = 0
	reload_speed_multiplier = 1.0
	lifesteal_chance = 0.0
	explosive_kills_chance = 0.0
	ammo_capacity_multiplier = 1.0
	
	for id in acquired_upgrades:
		var lvl: int = acquired_upgrades[id]
		var up: UpgradeData = UpgradeDatabase.get_upgrade(id)
		if not up:
			continue
			
		var total_val = up.base_value * lvl
		match up.stat_key:
			"damage_multiplier":
				damage_multiplier += (total_val / 100.0)
			"fire_rate":
				fire_rate_multiplier += (total_val / 100.0)
			"movement_speed":
				movement_speed_multiplier += (total_val / 100.0)
			"max_health":
				max_health_bonus += total_val
			"armor":
				armor_reduction = clampf(armor_reduction + (total_val / 100.0), 0.0, 0.75) # max 75% reduction
			"health_regen":
				health_regen += total_val
			"magnet_radius":
				magnet_radius += 4.5 * (total_val / 100.0)
			"xp_multiplier":
				xp_multiplier += (total_val / 100.0)
			"crit_chance":
				crit_chance = clampf(0.05 + (total_val / 100.0), 0.0, 1.0)
			"crit_damage":
				crit_damage_multiplier += (total_val / 100.0)
			"knockback_power":
				knockback_power += (total_val / 100.0)
			"extra_projectiles":
				extra_projectiles += int(total_val)
			"reload_speed":
				reload_speed_multiplier += (total_val / 100.0)
			"lifesteal":
				lifesteal_chance = clampf(total_val / 100.0, 0.0, 1.0)
			"explosive_kills":
				explosive_kills_chance = clampf(total_val / 100.0, 0.0, 1.0)
			"ammo_capacity":
				ammo_capacity_multiplier += (total_val / 100.0)

	# Apply stats to Player Body
	if player:
		if "walk_speed" in player:
			player.walk_speed = base_walk_speed * movement_speed_multiplier
		if "sprint_speed" in player:
			player.sprint_speed = base_sprint_speed * movement_speed_multiplier

	# Apply stats to HealthComponent
	if health_component:
		var target_max = base_max_health + max_health_bonus
		var diff = target_max - health_component.max_health
		health_component.max_health = target_max
		if diff > 0:
			health_component.current_health += diff
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)


func calculate_hit_damage(base_weapon_dmg: float) -> Dictionary:
	var is_crit = randf() < crit_chance
	var crit_mult = crit_damage_multiplier if is_crit else 1.0
	var final_damage = base_weapon_dmg * damage_multiplier * crit_mult
	return {
		"damage": final_damage,
		"is_crit": is_crit,
		"knockback": knockback_power
	}


func on_enemy_killed(enemy_pos: Vector3) -> void:
	# Check lifesteal trigger
	if lifesteal_chance > 0.0 and randf() < lifesteal_chance:
		if health_component:
			health_component.heal(6.0)
			
	# Check explosive kills trigger
	if explosive_kills_chance > 0.0 and randf() < explosive_kills_chance:
		_trigger_kill_explosion(enemy_pos)


func _trigger_kill_explosion(pos: Vector3) -> void:
	var space = player.get_world_3d().direct_space_state if player else null
	if not space:
		return
		
	# Explode in 5.0m radius
	var query = PhysicsShapeQueryParameters3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 5.0
	query.shape = sphere
	query.transform = Transform3D(Basis(), pos)
	query.collision_mask = 2 # Enemies
	
	var results = space.intersect_shape(query)
	var blast_dmg = 45.0 * damage_multiplier
	for hit in results:
		var col = hit.get("collider")
		if col and col != player and col.has_method("take_damage"):
			col.take_damage(blast_dmg, player)
