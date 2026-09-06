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

# 10 New Upgrade Stats
var thorns_damage: float = 0.0
var shield_capacity: float = 0.0
var current_shield: float = 0.0
var shield_recharge_cooldown: float = 0.0
var giant_slayer_multiplier: float = 1.0
var executioner_multiplier: float = 1.0
var pierce_shots: int = 0
var bloodlust_bonus: float = 0.0
var bloodlust_timer: float = 0.0
var tesla_aura_damage: float = 0.0
var tesla_aura_timer: float = 0.0
var phoenix_revive_available: bool = false
var dash_cooldown_multiplier: float = 1.0
var ep_harvest_bonus: int = 0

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

	# Kinetic Shield Recharge
	if shield_capacity > 0.0:
		if shield_recharge_cooldown > 0.0:
			shield_recharge_cooldown -= delta
		elif current_shield < shield_capacity:
			current_shield = minf(shield_capacity, current_shield + (shield_capacity * 0.25) * delta)

	# Tesla Aura Shock Pulse (every 2.5s)
	if tesla_aura_damage > 0.0 and player and not player.is_queued_for_deletion():
		tesla_aura_timer += delta
		if tesla_aura_timer >= 2.5:
			tesla_aura_timer = 0.0
			_trigger_tesla_pulse()

	# Bloodlust Temporary Buff Countdown
	if bloodlust_timer > 0.0:
		bloodlust_timer -= delta
		if bloodlust_timer <= 0.0 and player:
			_apply_movement_speed()


func apply_upgrade(upgrade: UpgradeData) -> void:
	if not upgrade:
		return
		
	var current_lvl: int = acquired_upgrades.get(upgrade.id, 0)
	var new_lvl: int = mini(current_lvl + 1, upgrade.max_level)
	acquired_upgrades[upgrade.id] = new_lvl
	
	recalculate_all_stats()
	
	# Special immediate triggers
	if upgrade.id == "max_health" and health_component:
		health_component.heal(upgrade.base_value)
	elif upgrade.id == "phoenix_heart":
		phoenix_revive_available = true
		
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
	
	thorns_damage = 0.0
	shield_capacity = 0.0
	giant_slayer_multiplier = 1.0
	executioner_multiplier = 1.0
	pierce_shots = 0
	bloodlust_bonus = 0.0
	tesla_aura_damage = 0.0
	phoenix_revive_available = false
	dash_cooldown_multiplier = 1.0
	ep_harvest_bonus = 0
	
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
			"dash_cooldown":
				dash_cooldown_multiplier = maxf(0.3, 1.0 - (total_val / 100.0))
			"ep_harvest":
				ep_harvest_bonus += int(total_val)
			"thorns_damage":
				thorns_damage += total_val
			"shield_capacity":
				shield_capacity += total_val
				current_shield = minf(shield_capacity, current_shield + total_val)
			"giant_slayer":
				giant_slayer_multiplier += (total_val / 100.0)
			"executioner":
				executioner_multiplier += (total_val / 100.0)
			"pierce_shots":
				pierce_shots += int(total_val)
			"bloodlust":
				bloodlust_bonus += (total_val / 100.0)
			"tesla_aura":
				tesla_aura_damage += total_val
			"phoenix_heart":
				phoenix_revive_available = true

	# Apply stats to Player Body
	_apply_movement_speed()

	# Apply stats to HealthComponent
	if health_component:
		var target_max = base_max_health + max_health_bonus
		var diff = target_max - health_component.max_health
		health_component.max_health = target_max
		if diff > 0:
			health_component.current_health += diff
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)


func _apply_movement_speed() -> void:
	if player and "walk_speed" in player:
		var mult = movement_speed_multiplier
		if bloodlust_timer > 0.0:
			mult += bloodlust_bonus
		player.walk_speed = base_walk_speed * mult
		if "sprint_speed" in player:
			player.sprint_speed = base_sprint_speed * mult


func calculate_hit_damage(base_weapon_dmg: float, enemy_target: Node = null) -> Dictionary:
	var is_crit = randf() < crit_chance
	var crit_mult = crit_damage_multiplier if is_crit else 1.0
	var hit_mult = damage_multiplier
	
	if bloodlust_timer > 0.0:
		hit_mult += bloodlust_bonus
		
	if is_instance_valid(enemy_target):
		if enemy_target.is_in_group("boss") or enemy_target.is_in_group("elite"):
			hit_mult *= giant_slayer_multiplier
		var hc = enemy_target.find_child("HealthComponent", true, false)
		if hc and "current_health" in hc and "max_health" in hc and hc.max_health > 0:
			if (hc.current_health / hc.max_health) <= 0.35:
				hit_mult *= executioner_multiplier
				
	var final_damage = base_weapon_dmg * hit_mult * crit_mult
	return {
		"damage": final_damage,
		"is_crit": is_crit,
		"knockback": knockback_power,
		"pierce": pierce_shots
	}


func process_incoming_damage(amount: float, attacker: Node = null) -> float:
	shield_recharge_cooldown = 3.5
	var remaining_damage = amount * (1.0 - armor_reduction)
	
	if current_shield > 0.0:
		if current_shield >= remaining_damage:
			current_shield -= remaining_damage
			remaining_damage = 0.0
		else:
			remaining_damage -= current_shield
			current_shield = 0.0
			
	if thorns_damage > 0.0 and remaining_damage > 0.0:
		_reflect_thorns_damage(thorns_damage, attacker)
		
	return remaining_damage


func try_phoenix_revive() -> bool:
	if phoenix_revive_available:
		phoenix_revive_available = false
		if health_component:
			health_component.heal(health_component.max_health * 0.5)
		var hud = get_tree().root.find_child("RogueliteHUD", true, false)
		if hud and hud.has_method("show_event_banner"):
			hud.show_event_banner("🔥 PHOENIX HEART CHEATED DEATH! REVIVED!", Color(1.0, 0.6, 0.1), 3.0)
		return true
	return false


func on_enemy_killed(enemy_pos: Vector3) -> void:
	# Bloodlust activation
	if bloodlust_bonus > 0.0:
		bloodlust_timer = 4.0
		_apply_movement_speed()

	# Check lifesteal trigger
	if lifesteal_chance > 0.0 and randf() < lifesteal_chance:
		if health_component:
			health_component.heal(6.0)
			
	# Check explosive kills trigger
	if explosive_kills_chance > 0.0 and randf() < explosive_kills_chance:
		_trigger_kill_explosion(enemy_pos)


func _trigger_tesla_pulse() -> void:
	if not player or not is_instance_valid(player):
		return
	var space = player.get_world_3d().direct_space_state
	if not space:
		return
		
	var query = PhysicsShapeQueryParameters3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 8.0
	query.shape = sphere
	query.transform = Transform3D(Basis(), player.global_position)
	query.collision_mask = 2 # Enemies
	
	var results = space.intersect_shape(query)
	var blast_dmg = tesla_aura_damage * damage_multiplier
	for hit in results:
		var col = hit.get("collider")
		if col and col != player and col.has_method("take_damage"):
			col.take_damage(blast_dmg, player, true)


func _reflect_thorns_damage(amount: float, attacker: Node = null) -> void:
	if is_instance_valid(attacker) and attacker.has_method("take_damage"):
		attacker.take_damage(amount, player)
	elif player:
		# Radius reflection burst if attacker unknown
		var space = player.get_world_3d().direct_space_state
		if not space:
			return
		var query = PhysicsShapeQueryParameters3D.new()
		var sphere = SphereShape3D.new()
		sphere.radius = 4.0
		query.shape = sphere
		query.transform = Transform3D(Basis(), player.global_position)
		query.collision_mask = 2
		var results = space.intersect_shape(query)
		for hit in results:
			var col = hit.get("collider")
			if col and col != player and col.has_method("take_damage"):
				col.take_damage(amount, player)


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
