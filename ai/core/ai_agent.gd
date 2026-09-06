class_name AIAgent
extends CharacterBody3D

static var global_debug_ranges_enabled: bool = false
static var global_debug_freeze: bool = false

@export_group("Base Movement & Physics")
@export var walk_speed: float = 2.8
@export var sprint_speed: float = 4.8
@export var rotation_speed: float = 9.0
@export var gravity: float = 18.0
@export var detection_range: float = 16.0

@export_group("Separation & Flanking")
@export var separation_radius: float = 0.85
@export var separation_weight: float = 1.0
@export var separation_group: String = "enemy"

@export_group("Vocalizations & Roars")
@export var ambient_voice_sounds: Array = []
@export var ambient_voice_interval_min: float = 3.5
@export var ambient_voice_interval_max: float = 7.5
@export var voice_pitch_min: float = 0.85
@export var voice_pitch_max: float = 1.15
@export var spawn_roar_sound: AudioStream = null

@export_group("Base VFX & Audio")
@export var blood_vfx_prefab: PackedScene = preload("res://prefabs/vfx/BloodSplatter.tscn")
@export var xp_gem_prefab: PackedScene = preload("res://prefabs/pickups/XPGem.tscn")
@export var coin_pickup_prefab: PackedScene = preload("res://prefabs/pickups/CoinPickup.tscn")
@export var ammo_pickup_prefab: PackedScene = preload("res://prefabs/AmmoPickup.tscn")
@export var health_pickup_prefab: PackedScene = preload("res://prefabs/pickups/HealthPickup.tscn")
@export var loot_burst_vfx_prefab: PackedScene = preload("res://prefabs/vfx/LootBurstVFX.tscn")
@export var damage_number_prefab: PackedScene = preload("res://prefabs/ui/DamageNumber3D.tscn")
@export var base_xp_value: int = 1
@export var min_xp_value: int = 1
@export var max_xp_value: int = 4
@export var min_coin_value: int = 5
@export var max_coin_value: int = 50
@export var ammo_drop_chance: float = 0.30
@export var health_drop_chance: float = 0.25
@export var hit_sound: AudioStream = preload("res://assets/audio/vfx/hit_impact.wav")
@export var death_sound: AudioStream = null
@export var death_despawn_delay: float = 3.0

@export_group("Debug Settings")
@export var debug_show_detection_range: bool = false

var visual_root: Node3D
var anim_player: AnimationPlayer
var collision_shape: CollisionShape3D
var health_component: HealthComponent
var hitbox: HitboxComponent
var nav_agent: NavigationAgent3D
var state_machine: AIStateMachine
var sfx_player: AudioStreamPlayer3D
var voice_player: AudioStreamPlayer3D
var debug_mesh_instance: MeshInstance3D = null

var target_player: Node3D = null # Active combat target (Player or Companion)
var current_enemy_target: Node3D = null
var last_attacker: Node3D = null
var spawn_position: Vector3 = Vector3.ZERO
var flank_angle_offset: float = 0.0
var target_bias_offset: float = 0.0
var is_dead: bool = false
var step_climb_cooldown: float = 0.0
var ambient_voice_timer: float = 0.0

var nav_update_timer: float = 0.0
var nav_update_interval: float = 0.25
var cached_separation_force: Vector3 = Vector3.ZERO
var separation_timer: float = 0.0

func _ready() -> void:
	nav_update_timer = randf_range(0.0, 0.25)
	separation_timer = randf_range(0.0, 0.15)
	ambient_voice_timer = randf_range(1.5, 4.5)
	floor_max_angle = deg_to_rad(65.0)
	floor_snap_length = 0.45
	floor_constant_speed = true
	floor_stop_on_slope = true

	spawn_position = global_position
	flank_angle_offset = randf_range(-PI * 0.45, PI * 0.45)
	target_bias_offset = randf_range(-8.0, 8.0)

	# Locate and cache node references
	_discover_nodes()

	# SFX and Voice Audio players setup
	sfx_player = AudioStreamPlayer3D.new()
	sfx_player.name = "AgentSFXPlayer"
	sfx_player.max_distance = 30.0
	sfx_player.unit_size = 5.0
	add_child(sfx_player)

	voice_player = AudioStreamPlayer3D.new()
	voice_player.name = "AgentVoicePlayer"
	voice_player.max_distance = 32.0
	voice_player.unit_size = 6.5
	add_child(voice_player)

	# Spawn Roar if configured
	if spawn_roar_sound:
		get_tree().create_timer(randf_range(0.1, 0.4)).timeout.connect(func():
			if not is_dead and is_instance_valid(self):
				play_voice(spawn_roar_sound, voice_pitch_min, voice_pitch_max)
		)

	# Health component setup
	if health_component:
		health_component.died.connect(_on_died)
		health_component.damage_taken.connect(_on_damage_taken)

	# Ensure locomotion animations loop seamlessly
	if anim_player:
		for anim_name in ["idle", "walk", "sprint", "fall", "holding-right", "holding-both", "holding-left"]:
			if anim_player.has_animation(anim_name):
				var anim = anim_player.get_animation(anim_name)
				if anim:
					anim.loop_mode = Animation.LOOP_LINEAR

	# Navigation agent setup
	if nav_agent:
		nav_agent.path_desired_distance = 0.6
		nav_agent.target_desired_distance = 0.7
		nav_agent.path_max_distance = 8.0
		nav_agent.path_height_offset = 0.0
		nav_agent.avoidance_enabled = false

	find_best_target()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		global_debug_ranges_enabled = not global_debug_ranges_enabled


func _process(delta: float) -> void:
	if global_debug_freeze:
		velocity = Vector3.ZERO
		return

	if not is_dead:
		_process_ambient_vocals(delta)

	if debug_show_detection_range or global_debug_ranges_enabled:
		_update_debug_visualizer()
	elif debug_mesh_instance and debug_mesh_instance.visible:
		debug_mesh_instance.visible = false


func _process_ambient_vocals(delta: float) -> void:
	if ambient_voice_sounds.is_empty():
		return

	ambient_voice_timer -= delta
	if ambient_voice_timer <= 0.0:
		ambient_voice_timer = randf_range(ambient_voice_interval_min, ambient_voice_interval_max)
		if is_instance_valid(target_player):
			var dist = global_position.distance_to(target_player.global_position)
			if dist <= 24.0:
				var snd = ambient_voice_sounds.pick_random()
				if snd and snd is AudioStream:
					play_voice(snd, voice_pitch_min, voice_pitch_max)


func play_voice(stream: AudioStream, pitch_min: float = 0.85, pitch_max: float = 1.15) -> void:
	if stream and voice_player:
		voice_player.stream = stream
		voice_player.pitch_scale = randf_range(pitch_min, pitch_max)
		voice_player.play()


func _update_debug_visualizer() -> void:
	var should_show = debug_show_detection_range or global_debug_ranges_enabled
	if not should_show or is_dead:
		if debug_mesh_instance:
			debug_mesh_instance.visible = false
		return

	if not debug_mesh_instance:
		debug_mesh_instance = MeshInstance3D.new()
		debug_mesh_instance.name = "DebugRangeVisualizer"
		debug_mesh_instance.top_level = true
		add_child(debug_mesh_instance)

	debug_mesh_instance.visible = true
	debug_mesh_instance.global_position = global_position + Vector3(0, 0.08, 0)

	var ring_color = Color(0.2, 0.9, 0.3, 0.75) # Green for Roam
	if state_machine and state_machine.current_state_name:
		var s_name = state_machine.current_state_name.to_lower()
		if "chase" in s_name or "attack" in s_name or "special" in s_name or "combat" in s_name or "dash" in s_name:
			ring_color = Color(0.95, 0.2, 0.2, 0.85) # Red for active chase/combat
		elif "dormant" in s_name:
			ring_color = Color(0.6, 0.6, 0.6, 0.5) # Grey for dormant

	# Build line strip circle
	var imm_mesh = ImmediateMesh.new()
	var mat = StandardMaterial3D.new()
	mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = ring_color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	imm_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	var segments = 48
	var r = detection_range
	for i in range(segments + 1):
		var theta = (float(i) / float(segments)) * TAU
		imm_mesh.surface_add_vertex(Vector3(sin(theta) * r, 0.0, cos(theta) * r))
	imm_mesh.surface_end()

	debug_mesh_instance.mesh = imm_mesh


func _discover_nodes() -> void:
	# Find visual root (first 3D model node)
	for child in get_children():
		if child is Node3D and child != hitbox and not (child is CollisionShape3D) and not (child is NavigationAgent3D) and not (child is Marker3D) and not (child is Light3D):
			visual_root = child
			break

	# Find AnimationPlayer
	anim_player = find_child("AnimationPlayer", true, false) as AnimationPlayer

	# Find CollisionShape3D
	collision_shape = find_child("CollisionShape3D", false, false) as CollisionShape3D
	if not collision_shape:
		for c in get_children():
			if c is CollisionShape3D:
				collision_shape = c
				break

	# Find Health and Hitbox components
	health_component = find_child("HealthComponent", true, false) as HealthComponent
	hitbox = find_child("HitboxComponent", true, false) as HitboxComponent

	# Find NavigationAgent3D
	nav_agent = find_child("NavigationAgent3D", true, false) as NavigationAgent3D

	# Find StateMachine
	state_machine = find_child("StateMachine", true, false) as AIStateMachine
	if not state_machine:
		for c in get_children():
			if c is AIStateMachine:
				state_machine = c
				break


func find_player() -> void:
	find_best_target()


func find_best_target() -> Node3D:
	var candidates: Array[Node3D] = []

	# Find players
	for p in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(p) and p is Node3D and is_target_alive(p):
			candidates.append(p as Node3D)

	# If no group player found, look in current scene tree
	if candidates.is_empty():
		var root = get_tree().current_scene
		if root:
			var found = root.find_child("Player", true, false)
			if is_instance_valid(found) and found is Node3D and is_target_alive(found):
				candidates.append(found as Node3D)

	# Find companions & allies
	for ally in get_tree().get_nodes_in_group("allies") + get_tree().get_nodes_in_group("companion"):
		if is_instance_valid(ally) and ally is Node3D and is_target_alive(ally) and ally != self and not candidates.has(ally):
			candidates.append(ally as Node3D)

	if candidates.is_empty():
		target_player = null
		return null

	if candidates.size() == 1:
		target_player = candidates[0]
		return target_player

	# Score candidates based on distance, line-of-sight, retaliation threat, and target stickiness
	var best_candidate: Node3D = candidates[0]
	var best_score: float = -99999.0

	for t in candidates:
		var d = global_position.distance_to(t.global_position)
		var score = maxf(0.0, 60.0 - d * 1.5)

		# Line of sight advantage
		if has_line_of_sight(t):
			score += 15.0

		# Retaliation
		if is_instance_valid(last_attacker) and t == last_attacker:
			score += 25.0

		# Close proximity bonus
		if d < 4.0:
			score += 12.0

		# Sticky current target bonus to prevent target-switching oscillation
		if is_instance_valid(target_player) and t == target_player:
			score += 18.0

		if t.is_in_group("companion"):
			score += target_bias_offset

		if score > best_score:
			best_score = score
			best_candidate = t

	target_player = best_candidate
	return target_player


func get_nav_direction(target_pos: Vector3) -> Vector3:
	if nav_agent:
		nav_update_timer -= 0.016
		if nav_update_timer <= 0.0:
			nav_update_timer = nav_update_interval + randf_range(-0.05, 0.05)
			nav_agent.target_position = target_pos

		if not nav_agent.is_navigation_finished():
			var next_p = nav_agent.get_next_path_position()
			var diff = (next_p - global_position)
			diff.y = 0.0
			if diff.length_squared() > 0.04:
				return diff.normalized()

	# Direct vector fallback towards target
	var direct = (target_pos - global_position)
	direct.y = 0.0
	if direct.length_squared() > 0.04:
		return direct.normalized()

	return Vector3.ZERO


func get_separation_force(target_dist: float = -1.0) -> Vector3:
	separation_timer -= 0.016
	if separation_timer > 0.0:
		return cached_separation_force

	separation_timer = 0.15 # Update 6.6 times/sec instead of 60 times/sec
	var force := Vector3.ZERO
	if separation_group.is_empty():
		cached_separation_force = force
		return force

	var group_nodes = get_tree().get_nodes_in_group(separation_group)
	var sep_radius_sq = separation_radius * separation_radius

	for node in group_nodes:
		if node != self and is_instance_valid(node) and node is Node3D:
			if "is_dead" in node and node.get("is_dead"):
				continue
			var diff = global_position - node.global_position
			diff.y = 0.0
			var d_sq = diff.length_squared()
			if d_sq > 0.0001 and d_sq < sep_radius_sq:
				var d = sqrt(d_sq)
				var factor = (separation_radius - d) / separation_radius
				force += (diff / d) * factor

	if target_dist > 0.0 and target_dist < 2.5:
		var close_factor = clampf((target_dist - 0.5) / 2.0, 0.15, 1.0)
		force *= close_factor

	if force.length_squared() > 1.0:
		force = force.normalized()

	cached_separation_force = force
	return force


func try_step_climb(delta: float, target_dest_y: float = 0.0) -> void:
	step_climb_cooldown -= delta
	if step_climb_cooldown <= 0.0 and is_on_floor() and is_on_wall():
		var height_diff = target_dest_y - global_position.y
		if height_diff > 0.35:
			step_climb_cooldown = 0.45
			velocity.y = 3.6


func face_direction(dir: Vector3, delta: float, custom_rot_speed: float = -1.0) -> void:
	if not visual_root or dir == Vector3.ZERO or dir.length_squared() < 0.001:
		return
	var speed_val = custom_rot_speed if custom_rot_speed > 0.0 else rotation_speed
	var target_angle = atan2(dir.x, dir.z)
	var angle_diff = absf(wrapf(target_angle - visual_root.rotation.y, -PI, PI))
	if angle_diff > 0.025: # Deadzone to prevent micro rotational oscillation
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_angle, speed_val * delta)


func face_target(target_pos: Vector3, delta: float, custom_rot_speed: float = -1.0) -> void:
	var look_dir = (target_pos - global_position)
	look_dir.y = 0.0
	if look_dir.length_squared() > 0.04:
		face_direction(look_dir.normalized(), delta, custom_rot_speed)


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta


func play_anim(anim_name: String, blend_time: float = 0.15, force: bool = false) -> void:
	if not anim_player or not anim_player.has_animation(anim_name):
		return
	if not force and anim_player.current_animation == anim_name and anim_player.is_playing():
		return
	anim_player.play(anim_name, blend_time)


func play_sfx(stream: AudioStream, pitch_min: float = 0.9, pitch_max: float = 1.1) -> void:
	if stream and sfx_player:
		sfx_player.stream = stream
		sfx_player.pitch_scale = randf_range(pitch_min, pitch_max)
		sfx_player.play()


func has_line_of_sight(target: Node3D) -> bool:
	if not is_instance_valid(target):
		return false
	return has_line_of_sight_to_pos(target.global_position)


func has_line_of_sight_to_pos(target_pos: Vector3) -> bool:
	var space_state = get_world_3d().direct_space_state
	if not space_state:
		return true
	var from_pos = global_position + Vector3(0, 0.75, 0)
	var to_pos = target_pos + Vector3(0, 0.75, 0)
	var query = PhysicsRayQueryParameters3D.create(from_pos, to_pos, 1) # Layer 1 = World Geometry
	query.exclude = [self.get_rid()]
	var result = space_state.intersect_ray(query)
	if result.is_empty():
		return true
	var hit_pos: Vector3 = result.get("position", Vector3.ZERO)
	if hit_pos != Vector3.ZERO and from_pos.distance_to(hit_pos) >= from_pos.distance_to(to_pos) - 0.65:
		return true
	return false


func is_target_alive(target: Node) -> bool:
	if not is_instance_valid(target) or not (target is Node3D):
		return false
	if "is_dead" in target and target.get("is_dead"):
		return false
	if "is_downed" in target and target.get("is_downed"):
		return false
	var hc = target.find_child("HealthComponent", true, false)
	if hc and "current_health" in hc and hc.current_health <= 0:
		return false
	return true


func get_all_hostiles() -> Array[Node]:
	var list: Array[Node] = []
	for grp in ["enemy", "zombies", "ghosts", "shooters", "vampires"]:
		for node in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(node) and not list.has(node) and is_target_alive(node):
				list.append(node)
	return list


func take_damage(amount: float, attacker_node: Node = null, is_crit: bool = false, knockback_force: float = 0.0) -> void:
	if is_dead:
		return
	if attacker_node and attacker_node is Node3D:
		last_attacker = attacker_node as Node3D
		find_best_target()
		
		# Knockback Impulse
		if knockback_force > 0.0:
			var kdir = (global_position - (attacker_node as Node3D).global_position).normalized()
			kdir.y = 0.25
			velocity += kdir * knockback_force * 5.0

	# Spawn floating damage number
	if damage_number_prefab:
		var dmg_lbl = damage_number_prefab.instantiate() as DamageNumber3D
		if dmg_lbl:
			get_tree().root.add_child(dmg_lbl)
			dmg_lbl.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 1.2 + randf_range(-0.2, 0.2), randf_range(-0.3, 0.3))
			dmg_lbl.setup(amount, is_crit)

	if health_component:
		health_component.take_damage(amount)
	if state_machine:
		state_machine.on_damage(amount)


func _on_damage_taken(amount: float) -> void:
	if is_dead:
		return

	play_sfx(hit_sound, 1.3, 0.8)

	# Spawn blood particle VFX
	if blood_vfx_prefab:
		var blood = blood_vfx_prefab.instantiate() as Node3D
		if blood:
			get_tree().root.add_child(blood)
			var blood_pos = global_position + Vector3(randf_range(-0.1, 0.1), randf_range(0.35, 0.65), randf_range(-0.1, 0.1))
			var blood_dir = (global_position - target_player.global_position).normalized() if is_instance_valid(target_player) else Vector3.UP
			if blood.has_method("trigger"):
				blood.trigger(blood_pos, blood_dir)
			else:
				blood.global_position = blood_pos

	# Flinch bounce tween
	if visual_root:
		var tween = create_tween()
		tween.tween_property(visual_root, "scale", Vector3(1.15, 0.9, 1.15), 0.05)
		tween.tween_property(visual_root, "scale", Vector3.ONE, 0.1)


func _on_died() -> void:
	is_dead = true
	velocity = Vector3.ZERO

	if debug_mesh_instance:
		debug_mesh_instance.visible = false

	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hitbox:
		hitbox.set_deferred("monitoring", false)
		hitbox.set_deferred("monitorable", false)

	if anim_player and anim_player.has_animation("die"):
		anim_player.speed_scale = 1.0
		anim_player.play("die")

	if death_sound:
		play_sfx(death_sound, 0.8, 1.2)

	if state_machine:
		state_machine.is_active = false

	# Spawn Loot Burst VFX
	if loot_burst_vfx_prefab:
		var burst = loot_burst_vfx_prefab.instantiate() as LootBurstVFX
		if burst:
			get_tree().root.add_child(burst)
			burst.global_position = global_position + Vector3(0, 0.2, 0)
			var burst_col = Color(0.2, 1.0, 0.4)
			if base_xp_value >= 100:
				burst_col = Color(1.0, 0.85, 0.2)
			elif base_xp_value >= 25:
				burst_col = Color(0.85, 0.2, 1.0)
			burst.setup(burst_col)

	# Spawn XP Gem Drop
	if xp_gem_prefab:
		var gem = xp_gem_prefab.instantiate() as XPGem
		if gem:
			get_tree().root.add_child(gem)
			gem.global_position = global_position + Vector3(0, 0.4, 0)
			var dropped_xp: int = randi_range(min_xp_value, max_xp_value)
			if base_xp_value > max_xp_value:
				dropped_xp = randi_range(base_xp_value, int(base_xp_value * 1.5))
			if is_instance_valid(last_attacker):
				var up_mgr = last_attacker.find_child("UpgradeManager", true, false)
				if up_mgr and "ep_harvest_bonus" in up_mgr:
					dropped_xp += int(up_mgr.ep_harvest_bonus)
			gem.set_xp_value(dropped_xp)

	# Spawn Coin Drop (5 to 50 coins)
	if coin_pickup_prefab:
		var coin_drop = coin_pickup_prefab.instantiate() as CoinPickup
		if coin_drop:
			get_tree().root.add_child(coin_drop)
			coin_drop.global_position = global_position + Vector3(randf_range(-0.3, 0.3), 0.4, randf_range(-0.3, 0.3))
			var dropped_coins: int = randi_range(min_coin_value, max_coin_value)
			coin_drop.set_coin_value(dropped_coins)

	# Spawn Ammo Drop Chance
	if ammo_pickup_prefab and randf() < ammo_drop_chance:
		var ammo = ammo_pickup_prefab.instantiate() as Node3D
		if ammo:
			get_tree().root.add_child(ammo)
			ammo.global_position = global_position + Vector3(randf_range(-0.5, 0.5), 0.4, randf_range(-0.5, 0.5))

	# Spawn Health Drop Chance
	if health_pickup_prefab and randf() < health_drop_chance:
		var hp_drop = health_pickup_prefab.instantiate() as Node3D
		if hp_drop:
			get_tree().root.add_child(hp_drop)
			hp_drop.global_position = global_position + Vector3(randf_range(-0.5, 0.5), 0.4, randf_range(-0.5, 0.5))

	# Notify GameManager of Kill
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("record_kill"):
		gm.record_kill()

	# Notify Attacker Upgrade Manager
	if is_instance_valid(last_attacker):
		var up_mgr = last_attacker.find_child("UpgradeManager", true, false)
		if up_mgr and up_mgr.has_method("on_enemy_killed"):
			up_mgr.on_enemy_killed(global_position)

	# Despawn timer
	await get_tree().create_timer(death_despawn_delay).timeout
	queue_free()
