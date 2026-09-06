class_name UpgradeDatabase
extends RefCounted

static var _upgrades: Dictionary = {}
static var _initialized: bool = false

static func get_all_upgrades() -> Array[UpgradeData]:
	_ensure_initialized()
	var list: Array[UpgradeData] = []
	for key in _upgrades:
		list.append(_upgrades[key])
	return list


static func get_upgrade(id: String) -> UpgradeData:
	_ensure_initialized()
	return _upgrades.get(id, null)


static func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	
	_register_upgrade("dmg_boost", "Heavy Caliber", "Increases all weapon damage by {val} (Total: {total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.OFFENSIVE, "damage_multiplier", 15.0, true, 5)
	_register_upgrade("fire_rate", "Trigger Finger", "Increases fire rate and attack speed by {val} (Total: {total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.OFFENSIVE, "fire_rate", 12.0, true, 5)
	_register_upgrade("move_speed", "Swift Strides", "Increases walk and sprint movement speed by {val} (Total: {total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.UTILITY, "movement_speed", 10.0, true, 5)
	_register_upgrade("max_health", "Vitality Infusion", "Increases max health by {val} and instantly heals (Total: {total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.DEFENSIVE, "max_health", 25.0, false, 5)
	_register_upgrade("magnet_radius", "Soul Magnet", "Increases XP and pickup collection radius by {val} (Total: {total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.UTILITY, "magnet_radius", 30.0, true, 5)
	_register_upgrade("xp_boost", "Scholar's Tome", "Increases all XP gained by {val} (Total: {total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.UTILITY, "xp_multiplier", 15.0, true, 5)
	_register_upgrade("dash_cooldown", "Swift Evasion", "Reduces dash cooldown by {val} (Total: {total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.UTILITY, "dash_cooldown", 15.0, true, 5)
	_register_upgrade("ep_harvest", "EP Harvester", "Increases base EP dropped by enemies by +{val} (Total: +{total}).", UpgradeData.Rarity.COMMON, UpgradeData.UpgradeCategory.UTILITY, "ep_harvest", 1.0, false, 5)
	
	# Rare Upgrades
	_register_upgrade("crit_chance", "Deadly Precision", "Increases critical hit chance by {val} (Total: {total}).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.OFFENSIVE, "crit_chance", 10.0, true, 5)
	_register_upgrade("crit_damage", "Lethal Impact", "Increases critical hit damage multiplier by {val} (Total: {total}).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.OFFENSIVE, "crit_damage", 35.0, true, 5)
	_register_upgrade("health_regen", "Cellular Regeneration", "Regenerates {val} HP per second (Total: {total} HP/s).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.DEFENSIVE, "health_regen", 1.5, false, 5)
	_register_upgrade("armor", "Iron Plating", "Reduces all incoming damage by {val} (Total: {total}).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.DEFENSIVE, "armor", 6.0, true, 5)
	_register_upgrade("bonk_knockback", "Mega Bonk Force", "Increases hit knockback impulse by {val} (Total: {total}).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.OFFENSIVE, "knockback_power", 50.0, true, 5)
	_register_upgrade("reload_speed", "Sleight of Hand", "Reduces weapon reload time by {val} (Total: {total}).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.UTILITY, "reload_speed", 18.0, true, 5)
	_register_upgrade("thorns_damage", "Spiked Carapace", "Reflects {val} damage back to nearby attackers upon taking hit (Total: {total}).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.DEFENSIVE, "thorns_damage", 15.0, false, 5)
	_register_upgrade("shield_barrier", "Kinetic Shield", "Grants a regenerating shield of {val} HP absorbing damage before health (Total: {total} HP).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.DEFENSIVE, "shield_capacity", 20.0, false, 5)
	_register_upgrade("giant_slayer", "Titan Buster", "Increases all damage dealt against Elites and Bosses by {val} (Total: {total}).", UpgradeData.Rarity.RARE, UpgradeData.UpgradeCategory.OFFENSIVE, "giant_slayer", 25.0, true, 4)
	
	# Epic Upgrades
	_register_upgrade("multi_shot", "Split Chamber", "Fires +{val} additional projectile(s) per shot (Total: {total}).", UpgradeData.Rarity.EPIC, UpgradeData.UpgradeCategory.OFFENSIVE, "extra_projectiles", 1.0, false, 3)
	_register_upgrade("lifesteal", "Vampiric Touch", "{val} chance to heal 5 HP on killing an enemy (Total: {total}).", UpgradeData.Rarity.EPIC, UpgradeData.UpgradeCategory.DEFENSIVE, "lifesteal", 12.0, true, 4)
	_register_upgrade("explosive_kills", "Combustion Blast", "{val} chance for defeated enemies to explode in an AoE blast (Total: {total}).", UpgradeData.Rarity.EPIC, UpgradeData.UpgradeCategory.SPECIAL, "explosive_kills", 20.0, true, 4)
	_register_upgrade("ammo_capacity", "Expanded Drums", "Increases weapon magazine and reserve capacity by {val} (Total: {total}).", UpgradeData.Rarity.EPIC, UpgradeData.UpgradeCategory.UTILITY, "ammo_capacity", 35.0, true, 4)
	_register_upgrade("executioner", "Executioner's Edge", "Deals +{val} bonus damage to enemies below 35% health (Total: {total}).", UpgradeData.Rarity.EPIC, UpgradeData.UpgradeCategory.OFFENSIVE, "executioner", 35.0, true, 4)
	_register_upgrade("pierce_shots", "Armor Piercer", "Shots pierce through +{val} additional target(s) (Total: {total}).", UpgradeData.Rarity.EPIC, UpgradeData.UpgradeCategory.OFFENSIVE, "pierce_shots", 1.0, false, 3)
	_register_upgrade("bloodlust", "Frenzy Bloodlust", "Gain +{val} attack speed and move speed for 4s after a kill (Total: {total}).", UpgradeData.Rarity.EPIC, UpgradeData.UpgradeCategory.SPECIAL, "bloodlust", 15.0, true, 4)

	# Legendary Upgrades
	_register_upgrade("titan_slayer", "Titan's Berserk", "Boosts all damage by {val} and movement speed by {val} when below 50% HP.", UpgradeData.Rarity.LEGENDARY, UpgradeData.UpgradeCategory.SPECIAL, "berserk_power", 40.0, true, 3)
	_register_upgrade("divine_shield", "Aegis Shield", "Blocks a lethal blow and grants invulnerability for 3s (Cooldown: 60s - level).", UpgradeData.Rarity.LEGENDARY, UpgradeData.UpgradeCategory.DEFENSIVE, "divine_shield", 1.0, false, 3)
	_register_upgrade("tesla_aura", "Tesla Capacitor", "Shocks nearby enemies for {val} damage every 2.5s (Total: {total} DMG).", UpgradeData.Rarity.LEGENDARY, UpgradeData.UpgradeCategory.SPECIAL, "tesla_aura", 60.0, false, 3)
	_register_upgrade("phoenix_heart", "Phoenix Heart", "Revives with {val} health upon taking fatal damage (1 charge per run).", UpgradeData.Rarity.LEGENDARY, UpgradeData.UpgradeCategory.DEFENSIVE, "phoenix_heart", 50.0, true, 2)


static func _register_upgrade(id: String, title: String, desc: String, rarity: UpgradeData.Rarity, cat: UpgradeData.UpgradeCategory, stat_key: String, base_val: float, is_pct: bool, max_lvl: int) -> void:
	var up = UpgradeData.new()
	up.id = id
	up.title = title
	up.description_template = desc
	up.rarity = rarity
	up.category = cat
	up.stat_key = stat_key
	up.base_value = base_val
	up.is_percentage = is_pct
	up.max_level = max_lvl
	_upgrades[id] = up


static func get_random_upgrade_choices(count: int, current_upgrades: Dictionary) -> Array[UpgradeData]:
	_ensure_initialized()
	
	# Filter available upgrades (not maxed out)
	var available: Array[UpgradeData] = []
	for id in _upgrades:
		var up: UpgradeData = _upgrades[id]
		var current_lvl: int = current_upgrades.get(id, 0)
		if current_lvl < up.max_level:
			available.append(up)
			
	if available.is_empty():
		return []
		
	var results: Array[UpgradeData] = []
	var pool = available.duplicate()
	
	for i in range(mini(count, pool.size())):
		var chosen = _pick_weighted_upgrade(pool)
		if chosen:
			results.append(chosen)
			pool.erase(chosen)
			
	return results


static func _pick_weighted_upgrade(pool: Array[UpgradeData]) -> UpgradeData:
	if pool.is_empty():
		return null
		
	# Rarity weights: Common 60, Rare 28, Epic 10, Legendary 2
	var weights: Array[float] = []
	var total_weight: float = 0.0
	
	for up in pool:
		var w: float = 60.0
		match up.rarity:
			UpgradeData.Rarity.COMMON:
				w = 60.0
			UpgradeData.Rarity.RARE:
				w = 28.0
			UpgradeData.Rarity.EPIC:
				w = 10.0
			UpgradeData.Rarity.LEGENDARY:
				w = 2.0
		weights.append(w)
		total_weight += w
		
	var roll = randf() * total_weight
	var accum: float = 0.0
	for i in range(pool.size()):
		accum += weights[i]
		if roll <= accum:
			return pool[i]
			
	return pool[0]
