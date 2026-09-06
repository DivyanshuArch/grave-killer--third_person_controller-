class_name WaveSpawner
extends Node

@export_group("Standard & Elite Enemy Prefabs")
@export var zombie_scene: PackedScene = preload("res://ai/zombie_ai.tscn")
@export var runner_scene: PackedScene = preload("res://ai/runner_ai.tscn")
@export var ghost_scene: PackedScene = preload("res://ai/ghost_ai.tscn")
@export var shooter_scene: PackedScene = preload("res://ai/shooter_ai.tscn")
@export var gunner_scene: PackedScene = preload("res://ai/gunner_ai.tscn")
@export var scout_scene: PackedScene = preload("res://ai/scout_ai.tscn")
@export var knight_scene: PackedScene = preload("res://ai/knight_ai.tscn")
@export var necromancer_scene: PackedScene = preload("res://ai/necromancer_ai.tscn")
@export var bomber_scene: PackedScene = preload("res://ai/bomber_ai.tscn")
@export var vampire_scene: PackedScene = preload("res://ai/vampire_ai.tscn")

@export_group("Boss Prefabs")
@export var boss_necromancer_scene: PackedScene = preload("res://ai/bosses/boss_necromancer.tscn")
@export var boss_warlord_scene: PackedScene = preload("res://ai/bosses/boss_warlord.tscn")
@export var boss_vampire_scene: PackedScene = preload("res://ai/bosses/boss_vampire.tscn")
@export var boss_reaper_scene: PackedScene = preload("res://ai/bosses/boss_reaper.tscn")

@export_group("Pickups & VFX")
@export var special_powerup_prefab: PackedScene = preload("res://prefabs/pickups/SpecialPowerup.tscn")

# Spawning parameters
@export var max_active_enemies: int = 32
@export var spawn_radius_min: float = 9.5
@export var spawn_radius_max: float = 17.5
@export var despawn_distance: float = 28.0
@export var is_spawning_enabled: bool = true

var spawn_timer: float = 0.0
var stream_check_timer: float = 0.0
var current_spawn_interval: float = 2.8
var time_elapsed: float = 0.0
var target_player: Node3D = null

# Dynamic Event Timers
var next_swarm_time: float = 65.0
var next_boss_time: float = 120.0
var boss_encounter_index: int = 0

var tracked_enemies: Array[AIAgent] = []

func _ready() -> void:
	_find_player()


func _process(delta: float) -> void:
	if not is_spawning_enabled:
		return
		
	time_elapsed += delta
	
	if not target_player or not is_instance_valid(target_player):
		_find_player()
		if not target_player:
			return

	var diff_data = RunSettings.get_multipliers()
	var minutes = time_elapsed / 60.0
	
	# Difficulty scaled interval & active cap
	var base_interval = clampf(2.8 - (minutes * 0.22), 0.9, 2.8) * diff_data.get("spawn_interval_mult", 1.0)
	current_spawn_interval = base_interval
	var active_limit = clampi(int((12 + (minutes * 4.0)) * diff_data.get("enemy_cap_mult", 1.0)), 10, int(max_active_enemies * diff_data.get("enemy_cap_mult", 1.0)))

	# 1. Dynamic Horde Swarm Event Check
	if time_elapsed >= next_swarm_time:
		next_swarm_time += randf_range(75.0, 95.0)
		_trigger_swarm_event(minutes)

	# 2. Dynamic Boss Event Check
	if time_elapsed >= next_boss_time:
		next_boss_time += randf_range(130.0, 160.0)
		_trigger_boss_event(minutes)

	# 3. Standard Spawn Burst Timer
	spawn_timer += delta
	if spawn_timer >= current_spawn_interval:
		spawn_timer = 0.0
		_clean_tracked_enemies()
		if tracked_enemies.size() < active_limit:
			_spawn_enemy_burst(minutes, active_limit)

	# 4. Spatial Streaming / Culling Timer
	stream_check_timer += delta
	if stream_check_timer >= 0.35:
		stream_check_timer = 0.0
		_stream_distant_enemies()


func _find_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		target_player = players[0] as Node3D


func _clean_tracked_enemies() -> void:
	var valid: Array[AIAgent] = []
	for e in tracked_enemies:
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			valid.append(e)
	tracked_enemies = valid


func _trigger_swarm_event(minutes: float) -> void:
	var hud = get_tree().root.find_child("RogueliteHUD", true, false)
	var roll = randf()
	var swarm_scene = runner_scene if roll < 0.4 else (bomber_scene if roll < 0.65 else zombie_scene)
	var banner_title = ":warning: INFECTED RUNNER HORDE DETECTED • SURVIVE!" if swarm_scene == runner_scene else (":bomb: VOLATILE BOMBER INVASION • WATCH OUT!" if swarm_scene == bomber_scene else ":warning: UNDEAD SWARM RUSHING!")
	var banner_color = Color(1.0, 0.35, 0.2) if swarm_scene != bomber_scene else Color(1.0, 0.2, 0.2)

	if hud and hud.has_method("show_event_banner"):
		hud.show_event_banner(banner_title, banner_color)

	var swarm_count = clampi(8 + int(minutes * 3), 8, 18)
	for i in range(swarm_count):
		var ang = randf_range(0, TAU)
		var rad = randf_range(spawn_radius_min, spawn_radius_max)
		var spawn_pos = target_player.global_position + Vector3(sin(ang) * rad, 0.2, cos(ang) * rad)
		
		var enemy_inst = swarm_scene.instantiate() as AIAgent
		if enemy_inst:
			get_parent().add_child(enemy_inst)
			enemy_inst.global_position = spawn_pos
			enemy_inst.walk_speed *= 1.3
			enemy_inst.sprint_speed *= 1.3
			
			var hc = enemy_inst.find_child("HealthComponent", true, false) as HealthComponent
			if hc:
				hc.max_health *= 0.65
				hc.current_health = hc.max_health
				
			tracked_enemies.append(enemy_inst)


func _trigger_boss_event(minutes: float) -> void:
	var boss_scenes: Array[PackedScene] = [
		boss_necromancer_scene,
		boss_warlord_scene,
		boss_vampire_scene,
		boss_reaper_scene
	]
	
	# Select boss
	var chosen_boss_scene = boss_scenes[boss_encounter_index % boss_scenes.size()]
	boss_encounter_index += 1

	var ang = randf_range(0, TAU)
	var spawn_pos = target_player.global_position + Vector3(sin(ang) * 13.0, 0.5, cos(ang) * 13.0)
	
	var boss = chosen_boss_scene.instantiate() as BossBaseAI
	if boss:
		get_parent().add_child(boss)
		boss.global_position = spawn_pos
		
		var diff = RunSettings.get_multipliers()
		var hp_scaler = (1.0 + (minutes * 0.18)) * diff.get("hp_mult", 1.0)
		
		var hc = boss.find_child("HealthComponent", true, false) as HealthComponent
		if hc:
			hc.max_health *= hp_scaler
			hc.current_health = hc.max_health
			hc.died.connect(func(): _on_boss_killed(boss.global_position))
			
		tracked_enemies.append(boss)

		var hud = get_tree().root.find_child("RogueliteHUD", true, false)
		if hud and hud.has_method("show_event_banner"):
			hud.show_event_banner(":crown: %s ARRIVED • DEFEAT FOR TREASURE!" % boss.boss_name.to_upper(), boss.boss_theme_color, 4.5)


func _on_boss_killed(pos: Vector3) -> void:
	# Guaranteed Special Powerup Drop
	if special_powerup_prefab:
		var p = special_powerup_prefab.instantiate() as SpecialPowerup
		if p:
			get_tree().root.add_child(p)
			p.global_position = pos + Vector3(0, 0.5, 0)
			p.powerup_type = randi() % 4 as SpecialPowerup.PowerupType


func _stream_distant_enemies() -> void:
	var p_pos = target_player.global_position
	var p_vel = Vector3.ZERO
	if "velocity" in target_player:
		p_vel = (target_player.get("velocity") as Vector3)
		p_vel.y = 0.0
	var move_dir = p_vel.normalized() if p_vel.length_squared() > 1.0 else Vector3.ZERO
	
	for enemy in tracked_enemies:
		if is_instance_valid(enemy) and not enemy.is_dead and not enemy.is_in_group("boss"):
			var d = enemy.global_position.distance_to(p_pos)
			if d > despawn_distance:
				var new_pos = _calculate_spawn_position(move_dir)
				enemy.global_position = new_pos
				if "velocity" in enemy:
					enemy.set("velocity", Vector3.ZERO)


func _calculate_spawn_position(move_dir: Vector3) -> Vector3:
	var angle: float = 0.0
	if move_dir != Vector3.ZERO and randf() < 0.65:
		var base_angle = atan2(move_dir.x, move_dir.z)
		angle = base_angle + randf_range(-PI * 0.45, PI * 0.45)
	else:
		angle = randf_range(0.0, TAU)

	var dist = randf_range(spawn_radius_min, spawn_radius_max)
	var offset = Vector3(sin(angle) * dist, 0.0, cos(angle) * dist)
	var target_pt = target_player.global_position + offset

	var space_state = target_player.get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(target_pt + Vector3(0, 8.0, 0), target_pt + Vector3(0, -15.0, 0))
	var result = space_state.intersect_ray(query)
	if result:
		target_pt = result.position + Vector3(0, 0.25, 0)
	else:
		target_pt.y = target_player.global_position.y

	return target_pt


func _spawn_enemy_burst(minutes: float, active_limit: int = 32) -> void:
	var remaining_slots = active_limit - tracked_enemies.size()
	if remaining_slots <= 0:
		return

	var burst = clampi(1 + int(minutes * 0.6), 1, mini(3, remaining_slots))
	
	var p_vel = Vector3.ZERO
	if "velocity" in target_player:
		p_vel = (target_player.get("velocity") as Vector3)
		p_vel.y = 0.0
	var move_dir = p_vel.normalized() if p_vel.length_squared() > 1.0 else Vector3.ZERO

	for i in range(burst):
		_spawn_single_enemy(minutes, move_dir)


func _spawn_single_enemy(minutes: float, move_dir: Vector3) -> void:
	var scene_to_spawn: PackedScene = zombie_scene
	var roll = randf()
	
	if minutes < 1.5:
		# Early Game: Shambler Zombies, Fast Runners, occasional Ghost or Scout
		if roll < 0.45:
			scene_to_spawn = zombie_scene
		elif roll < 0.70:
			scene_to_spawn = runner_scene
		elif roll < 0.85:
			scene_to_spawn = scout_scene
		else:
			scene_to_spawn = ghost_scene
	elif minutes < 3.5:
		# Mid-Early Game: Adding Shooters, Gunners, Bombers
		if roll < 0.25:
			scene_to_spawn = zombie_scene
		elif roll < 0.40:
			scene_to_spawn = runner_scene
		elif roll < 0.55:
			scene_to_spawn = shooter_scene
		elif roll < 0.70:
			scene_to_spawn = gunner_scene
		elif roll < 0.85:
			scene_to_spawn = scout_scene
		else:
			scene_to_spawn = bomber_scene
	elif minutes < 6.0:
		# Mid Game: Knights, Vampires, Necromancers appear
		if roll < 0.15:
			scene_to_spawn = runner_scene
		elif roll < 0.30:
			scene_to_spawn = gunner_scene
		elif roll < 0.45:
			scene_to_spawn = knight_scene
		elif roll < 0.60:
			scene_to_spawn = bomber_scene
		elif roll < 0.75:
			scene_to_spawn = vampire_scene
		elif roll < 0.88:
			scene_to_spawn = necromancer_scene
		else:
			scene_to_spawn = ghost_scene
	else:
		# Late Game (Full Chaos): High tier elite mixtures
		if roll < 0.15:
			scene_to_spawn = knight_scene
		elif roll < 0.30:
			scene_to_spawn = necromancer_scene
		elif roll < 0.45:
			scene_to_spawn = vampire_scene
		elif roll < 0.60:
			scene_to_spawn = gunner_scene
		elif roll < 0.75:
			scene_to_spawn = bomber_scene
		elif roll < 0.88:
			scene_to_spawn = scout_scene
		else:
			scene_to_spawn = runner_scene

	if not scene_to_spawn:
		return

	var spawn_pos = _calculate_spawn_position(move_dir)
	var enemy_inst = scene_to_spawn.instantiate() as AIAgent
	if enemy_inst:
		get_parent().add_child(enemy_inst)
		enemy_inst.global_position = spawn_pos
		
		var diff = RunSettings.get_multipliers()
		var hp_mult = (1.0 + (minutes * 0.12)) * diff.get("hp_mult", 1.0)
		var spd_mult = (1.0 + (minutes * 0.03)) * diff.get("speed_mult", 1.0)
		
		var hc = enemy_inst.find_child("HealthComponent", true, false) as HealthComponent
		if hc:
			hc.max_health *= hp_mult
			hc.current_health = hc.max_health
			
		enemy_inst.walk_speed *= spd_mult
		enemy_inst.sprint_speed *= spd_mult
		
		tracked_enemies.append(enemy_inst)
