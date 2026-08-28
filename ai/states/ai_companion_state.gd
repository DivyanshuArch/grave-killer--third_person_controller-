class_name AICompanionState
extends AIState

enum Mode {
	FORMATION_FOLLOW,
	COMBAT_SUPPORT,
	REVIVE_PLAYER,
	BETRAYAL
}

@export var mode: Mode = Mode.FORMATION_FOLLOW

@export_group("Formation & Movement")
@export var follow_distance_min: float = 1.8
@export var follow_distance_max: float = 3.8
@export var shoulder_offset_distance: float = 1.8
@export var behind_offset_distance: float = 1.6

@export_group("Jump Physics")
@export var jump_velocity: float = 6.2
@export var jump_sound: AudioStream = preload("res://assets/audio/player/jump.wav")

@export_group("Combat Support")
@export var target_detection_range: float = 16.0
@export var fire_rate: float = 0.45
@export var companion_damage: float = 12.0
@export var accuracy_spread: float = 0.12
@export var burst_count: int = 3
@export var burst_interval: float = 0.12
@export var burst_cooldown: float = 1.1

@export_group("Revive System")
@export var revive_channel_time: float = 2.5
@export var revive_health_amount: float = 50.0
@export var revive_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")

@export_group("Loyalty & Betrayal")
@export var max_loyalty: float = 100.0
@export var loyalty_loss_per_hit: float = 30.0
@export var betrayal_enabled: bool = true
@export var trigger_betrayal_key: Key = KEY_B
@export var betrayal_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")

@export_group("Prefabs & Audio")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var muzzle_flash_prefab: PackedScene = preload("res://prefabs/vfx/MuzzleFlash.tscn")
@export var shoot_sound: AudioStream = preload("res://assets/audio/weapons/pistol_fire.wav")

var can_shoot: bool = true
var can_jump: bool = true
var is_bursting: bool = false
var is_following: bool = false
var current_loyalty: float = 100.0
var revive_progress: float = 0.0
var preferred_flank_side: float = 1.0 # Stable +1.0 (right shoulder)
var combat_strafe_dir: float = 1.0
var combat_strafe_timer: float = 0.0

var stuck_timer: float = 0.0
var last_check_pos: Vector3 = Vector3.ZERO
var occluded_timer: float = 0.0
var scan_timer: float = 0.0
var lose_enemy_timer: float = 0.0

var shoot_timer: Timer
var muzzle_marker: Marker3D

func _ready() -> void:
	current_loyalty = max_loyalty

	shoot_timer = Timer.new()
	shoot_timer.name = "CompanionShootTimer"
	shoot_timer.one_shot = true
	shoot_timer.timeout.connect(func(): can_shoot = true)
	add_child(shoot_timer)


func enter(_msg: Dictionary = {}) -> void:
	is_bursting = false
	is_following = false
	revive_progress = 0.0
	stuck_timer = 0.0
	occluded_timer = 0.0
	scan_timer = 0.0
	lose_enemy_timer = 0.0

	if agent:
		last_check_pos = agent.global_position
		_find_muzzle_marker()

	if mode == Mode.FORMATION_FOLLOW and agent:
		agent.current_enemy_target = null


func _find_muzzle_marker() -> void:
	if not is_instance_valid(agent):
		return
	muzzle_marker = agent.find_child("MuzzleMarker", true, false) as Marker3D
	if not muzzle_marker:
		muzzle_marker = agent.find_child("Muzzle", true, false) as Marker3D
	if not muzzle_marker:
		var gun = agent.find_child("GunModel", true, false)
		if gun:
			muzzle_marker = gun.find_child("MuzzleMarker", true, false) as Marker3D
			if not muzzle_marker:
				muzzle_marker = gun.find_child("Muzzle", true, false) as Marker3D


func physics_update(delta: float) -> void:
	if not agent or agent.is_dead:
		return

	agent.apply_gravity(delta)

	if not is_instance_valid(agent.target_player):
		agent.find_player()
		if not is_instance_valid(agent.target_player):
			agent.velocity.x = lerpf(agent.velocity.x, 0.0, 10.0 * delta)
			agent.velocity.z = lerpf(agent.velocity.z, 0.0, 10.0 * delta)
			agent.play_anim("idle")
			agent.move_and_slide()
			return

	# Check player downed / dead status
	var player_is_down = (
		("is_downed" in agent.target_player and agent.target_player.get("is_downed")) or
		("is_dead" in agent.target_player and agent.target_player.get("is_dead"))
	)

	if player_is_down and mode != Mode.BETRAYAL and mode != Mode.REVIVE_PLAYER:
		state_machine.transition_to("Revive")
		return

	# Failsafe for shoot cooldown
	if not can_shoot and shoot_timer and shoot_timer.is_stopped():
		can_shoot = true

	match mode:
		Mode.FORMATION_FOLLOW:
			_process_following(delta)
			scan_timer += delta
			if scan_timer >= 0.25:
				scan_timer = 0.0
				_scan_for_enemies()
		Mode.COMBAT_SUPPORT:
			_process_combat_support(delta)
		Mode.REVIVE_PLAYER:
			_process_reviving(delta)
		Mode.BETRAYAL:
			_process_betrayed_combat(delta)


# ==========================================
# 1. SMART FORMATION & FOLLOWING
# ==========================================
func _get_player_forward() -> Vector3:
	if not is_instance_valid(agent.target_player):
		return Vector3.FORWARD

	# 1. If player is moving with noticeable velocity, use movement direction
	if agent.target_player is CharacterBody3D and agent.target_player.velocity.length_squared() > 0.8:
		var v_dir = agent.target_player.velocity
		v_dir.y = 0.0
		if v_dir.length_squared() > 0.01:
			return v_dir.normalized()

	# 2. Check player visual mesh orientation
	if "visual_mesh" in agent.target_player and agent.target_player.visual_mesh:
		var v_fwd = -agent.target_player.visual_mesh.global_transform.basis.z
		v_fwd.y = 0.0
		if v_fwd.length_squared() > 0.01:
			return v_fwd.normalized()

	# 3. Check CameraRig orientation
	if agent.target_player.has_node("CameraRig"):
		var cam_rig = agent.target_player.get_node("CameraRig") as Node3D
		if cam_rig:
			var c_fwd = -cam_rig.global_transform.basis.z
			c_fwd.y = 0.0
			if c_fwd.length_squared() > 0.01:
				return c_fwd.normalized()

	# 4. Search child visual node
	var v_node = agent.target_player.find_child("character-keeper*", true, false)
	if v_node and v_node is Node3D:
		var n_fwd = -v_node.global_transform.basis.z
		n_fwd.y = 0.0
		if n_fwd.length_squared() > 0.01:
			return n_fwd.normalized()

	return Vector3.FORWARD


func get_tactical_follow_position() -> Vector3:
	if not is_instance_valid(agent.target_player):
		return agent.global_position

	var p_pos = agent.target_player.global_position
	var p_forward = _get_player_forward()
	var p_right = Vector3(-p_forward.z, 0.0, p_forward.x)

	# Dynamically choose flank side based on current companion position relative to player
	var to_companion = agent.global_position - p_pos
	to_companion.y = 0.0
	var flank_sign = 1.0
	if to_companion.length_squared() > 0.1:
		flank_sign = 1.0 if to_companion.dot(p_right) >= 0.0 else -1.0

	var flank_offset = p_right * (shoulder_offset_distance * flank_sign) - p_forward * behind_offset_distance
	var desired_pos = p_pos + flank_offset

	# Prevent destination point from clipping inside walls/geometry
	var space_state = agent.get_world_3d().direct_space_state
	if space_state:
		var from_pos = p_pos + Vector3(0, 0.5, 0)
		var to_pos = desired_pos + Vector3(0, 0.5, 0)
		var query = PhysicsRayQueryParameters3D.create(from_pos, to_pos, 1) # Layer 1 = World Geometry
		query.exclude = [agent.get_rid(), agent.target_player.get_rid()]
		var result = space_state.intersect_ray(query)
		if not result.is_empty():
			var hit_pos: Vector3 = result.get("position", desired_pos)
			hit_pos.y = desired_pos.y
			# Pull safely towards player
			return p_pos + (hit_pos - p_pos) * 0.7

	return desired_pos


func _process_following(delta: float) -> void:
	var target_pos = get_tactical_follow_position()
	var dist_to_player = agent.global_position.distance_to(agent.target_player.global_position)
	var dist_to_target = agent.global_position.distance_to(target_pos)
	var has_los = agent.has_line_of_sight(agent.target_player)
	var p_vel = agent.target_player.velocity if (agent.target_player is CharacterBody3D) else Vector3.ZERO
	var p_is_moving = p_vel.length_squared() > 0.4

	# Long-distance catchup / leash failsafe
	if not has_los:
		occluded_timer += delta
	else:
		occluded_timer = move_toward(occluded_timer, 0.0, delta * 2.0)

	if dist_to_player > 22.0 or (occluded_timer > 4.5 and dist_to_player > 12.0):
		_teleport_catchup()
		return

	# Motion-aware follow state: keep pace while player moves, settle when player stops
	if not is_following:
		if dist_to_player > follow_distance_max or not has_los or (p_is_moving and dist_to_player > follow_distance_min):
			is_following = true
	else:
		if not p_is_moving:
			if (dist_to_player <= (follow_distance_min + 0.8) and has_los and dist_to_target < 1.2) or (dist_to_player <= follow_distance_min and has_los):
				is_following = false
		else:
			if dist_to_player <= (follow_distance_min * 0.8) and has_los:
				is_following = false

	var move_dir = Vector3.ZERO
	if is_following:
		move_dir = agent.get_nav_direction(target_pos)
		if move_dir == Vector3.ZERO and not has_los:
			move_dir = agent.get_nav_direction(agent.target_player.global_position)

	if move_dir != Vector3.ZERO:
		if agent.is_on_wall():
			var wall_norm = agent.get_wall_normal()
			if move_dir.dot(wall_norm) < -0.1:
				var slide_dir = move_dir.slide(wall_norm)
				slide_dir.y = 0.0
				if slide_dir.length_squared() > 0.01:
					move_dir = slide_dir.normalized()
			agent.try_step_climb(delta, target_pos.y)

		# Smooth rotation towards movement direction
		agent.face_direction(move_dir, delta, 12.0)

		# Dynamically match player's speed
		var player_speed = p_vel.length()
		var target_speed = agent.walk_speed
		if dist_to_player > (follow_distance_max * 1.2) or (p_is_moving and player_speed > 6.0):
			target_speed = agent.sprint_speed
		elif p_is_moving and player_speed > 0.5:
			target_speed = clampf(player_speed * 1.05, agent.walk_speed, agent.sprint_speed)

		agent.velocity.x = move_toward(agent.velocity.x, move_dir.x * target_speed, 20.0 * delta)
		agent.velocity.z = move_toward(agent.velocity.z, move_dir.z * target_speed, 20.0 * delta)

		# Stuck detection & unclog
		var moved_dist = agent.global_position.distance_to(last_check_pos)
		if moved_dist < 0.04:
			stuck_timer += delta
			if stuck_timer > 0.7:
				stuck_timer = 0.0
				_perform_jump()
		else:
			stuck_timer = maxf(0.0, stuck_timer - delta)
		last_check_pos = agent.global_position
	else:
		agent.velocity.x = move_toward(agent.velocity.x, 0.0, 18.0 * delta)
		agent.velocity.z = move_toward(agent.velocity.z, 0.0, 18.0 * delta)
		stuck_timer = 0.0

		# Idle facing: smoothly align with player's forward direction
		var p_fwd = _get_player_forward()
		if p_fwd.length_squared() > 0.01:
			agent.face_direction(p_fwd, delta, 4.0)

	_check_jump(target_pos)
	_update_locomotion_animation(false)
	agent.move_and_slide()


func _teleport_catchup() -> void:
	if not is_instance_valid(agent.target_player):
		return
	var p_pos = agent.target_player.global_position
	var p_forward = _get_player_forward()
	var safe_pos = p_pos - p_forward * 1.8 + Vector3(0, 0.3, 0)
	agent.global_position = safe_pos
	agent.velocity = Vector3.ZERO
	is_following = false
	stuck_timer = 0.0
	occluded_timer = 0.0


func _perform_jump() -> void:
	if not agent.is_on_floor() or not can_jump or agent.is_dead:
		return
	can_jump = false
	agent.velocity.y = jump_velocity
	if jump_sound:
		agent.play_sfx(jump_sound, 0.95, 1.15)
	get_tree().create_timer(0.4).timeout.connect(func(): can_jump = true)


func _check_jump(target_pos: Vector3) -> void:
	if not agent.is_on_floor() or not can_jump or agent.is_dead:
		return
	var height_diff = target_pos.y - agent.global_position.y
	# Jump only for real vertical obstacles or when stuck
	if height_diff > 0.65:
		_perform_jump()
	elif agent.is_on_wall() and stuck_timer > 0.5:
		_perform_jump()
	elif is_instance_valid(agent.target_player) and not agent.target_player.is_on_floor() and (agent.target_player.global_position.y - agent.global_position.y) > 0.9:
		_perform_jump()


func _update_locomotion_animation(is_combat_ready: bool = false) -> void:
	if not agent.is_on_floor():
		if agent.velocity.y > 0.4:
			agent.play_anim("jump", 0.1)
		else:
			agent.play_anim("fall", 0.12)
		return

	var h_speed = Vector2(agent.velocity.x, agent.velocity.z).length()
	if h_speed > agent.walk_speed * 1.15:
		agent.play_anim("sprint", 0.15)
	elif h_speed > 0.35:
		agent.play_anim("walk", 0.15)
	else:
		if is_combat_ready:
			agent.play_anim("holding-right", 0.2)
		else:
			agent.play_anim("idle", 0.2)


# ==========================================
# 2. COMBAT SUPPORT
# ==========================================
func _scan_for_enemies() -> void:
	if mode == Mode.BETRAYAL:
		return

	var enemies = agent.get_all_hostiles()
	var closest_dist: float = target_detection_range
	var best_target: Node3D = null

	for e in enemies:
		if is_instance_valid(e) and e is Node3D and agent.is_target_alive(e):
			var d = agent.global_position.distance_to(e.global_position)
			if d < closest_dist and (d < 10.0 or agent.has_line_of_sight(e)):
				closest_dist = d
				best_target = e

	if best_target:
		agent.current_enemy_target = best_target
		if mode == Mode.FORMATION_FOLLOW:
			state_machine.transition_to("Combat")
	elif not agent.is_target_alive(agent.current_enemy_target):
		agent.current_enemy_target = null
		if mode == Mode.COMBAT_SUPPORT:
			state_machine.transition_to("Follow")


func _process_combat_support(delta: float) -> void:
	if not agent.is_target_alive(agent.current_enemy_target):
		agent.current_enemy_target = null
		_scan_for_enemies()
		if not is_instance_valid(agent.current_enemy_target):
			if agent.anim_player and agent.anim_player.has_animation("emote-yes"):
				agent.play_anim("emote-yes", 0.1, true)
			state_machine.transition_to("Follow")
			return

	var dist_to_enemy = agent.global_position.distance_to(agent.current_enemy_target.global_position)
	var los_clear = agent.has_line_of_sight(agent.current_enemy_target)

	# Only disengage if enemy is far out of range or lost line of sight for a sustained duration
	if dist_to_enemy > (target_detection_range * 1.35) or (not los_clear and dist_to_enemy > 12.0):
		lose_enemy_timer += delta
		if lose_enemy_timer >= 1.5:
			lose_enemy_timer = 0.0
			agent.current_enemy_target = null
			state_machine.transition_to("Follow")
			return
	else:
		lose_enemy_timer = 0.0

	# Maintain formation relative to player while fighting
	var target_pos = get_tactical_follow_position()
	var dist_to_target = agent.global_position.distance_to(target_pos)
	var dist_to_player = agent.global_position.distance_to(agent.target_player.global_position)

	var move_dir = Vector3.ZERO
	if dist_to_target > 2.0 or dist_to_player > follow_distance_max:
		move_dir = agent.get_nav_direction(target_pos)
	else:
		# Tactical combat strafing
		combat_strafe_timer += delta
		if combat_strafe_timer >= 2.0:
			combat_strafe_timer = 0.0
			combat_strafe_dir = -combat_strafe_dir if randf() < 0.5 else combat_strafe_dir
		var aim_diff = (agent.current_enemy_target.global_position - agent.global_position)
		var tangent = Vector3(-aim_diff.z, 0.0, aim_diff.x).normalized()
		move_dir = tangent * (combat_strafe_dir * 0.6)

	if move_dir != Vector3.ZERO:
		if agent.is_on_wall():
			var wall_norm = agent.get_wall_normal()
			if move_dir.dot(wall_norm) < -0.1:
				var slide_dir = move_dir.slide(wall_norm)
				slide_dir.y = 0.0
				if slide_dir.length_squared() > 0.01:
					move_dir = slide_dir.normalized()
			agent.try_step_climb(delta, target_pos.y)

		var should_sprint = dist_to_player > follow_distance_max * 1.4
		var target_speed = agent.sprint_speed if should_sprint else agent.walk_speed
		agent.velocity.x = move_toward(agent.velocity.x, move_dir.x * target_speed, 20.0 * delta)
		agent.velocity.z = move_toward(agent.velocity.z, move_dir.z * target_speed, 20.0 * delta)
	else:
		agent.velocity.x = move_toward(agent.velocity.x, 0.0, 18.0 * delta)
		agent.velocity.z = move_toward(agent.velocity.z, 0.0, 18.0 * delta)

	# Smoothly aim at the enemy
	agent.face_target(agent.current_enemy_target.global_position, delta, 12.0)
	_check_jump(target_pos)
	_update_locomotion_animation(true)
	agent.move_and_slide()

	# Shoot enemy
	if can_shoot and (los_clear or dist_to_enemy < 8.0) and dist_to_enemy <= target_detection_range:
		_shoot_at_target(agent.current_enemy_target)


func _shoot_at_target(target: Node3D) -> void:
	if not is_instance_valid(target) or not can_shoot:
		return

	can_shoot = false
	agent.play_anim("holding-right-shoot", 0.05, true)

	if not is_instance_valid(muzzle_marker):
		_find_muzzle_marker()

	var spawn_pos = agent.global_position + Vector3(0, 0.45, 0)
	if is_instance_valid(muzzle_marker):
		spawn_pos = muzzle_marker.global_position
	else:
		var fwd = (target.global_position - agent.global_position).normalized()
		spawn_pos = agent.global_position + Vector3(0, 0.45, 0) + fwd * 0.65

	var aim_target = target.global_position + Vector3(0, 0.4, 0)
	var spread = Vector3(
		randf_range(-accuracy_spread, accuracy_spread),
		randf_range(-accuracy_spread * 0.5, accuracy_spread * 0.5),
		randf_range(-accuracy_spread, accuracy_spread)
	)
	var shoot_dir = (aim_target + spread - spawn_pos).normalized()

	if shoot_sound:
		agent.play_sfx(shoot_sound, 0.9, 1.1)

	if muzzle_flash_prefab:
		var flash = muzzle_flash_prefab.instantiate() as Node3D
		if flash:
			get_tree().root.add_child(flash)
			flash.global_position = spawn_pos
			flash.look_at(spawn_pos + shoot_dir, Vector3.UP)

	if projectile_prefab:
		var proj = projectile_prefab.instantiate()
		if proj:
			get_tree().root.add_child(proj)
			if proj.has_method("launch"):
				proj.launch(spawn_pos, shoot_dir, agent, companion_damage, Color(0.2, 0.8, 1.0, 1.0))
			elif proj.has_method("setup"):
				proj.global_position = spawn_pos
				proj.setup(shoot_dir, companion_damage, agent, Color(0.2, 0.8, 1.0, 1.0))
			else:
				proj.global_position = spawn_pos

	# Cooldown
	if shoot_timer:
		shoot_timer.start(fire_rate)


# ==========================================
# 3. REVIVE SYSTEM
# ==========================================
func _process_reviving(delta: float) -> void:
	if not is_instance_valid(agent.target_player):
		state_machine.transition_to("Follow")
		return

	var player_is_alive = agent.is_target_alive(agent.target_player)
	if player_is_alive:
		state_machine.transition_to("Follow")
		return

	var p_pos = agent.target_player.global_position
	var dist = agent.global_position.distance_to(p_pos)

	if dist > 1.8:
		# Sprint to downed player
		var nav_dir = agent.get_nav_direction(p_pos)
		if nav_dir != Vector3.ZERO:
			agent.face_direction(nav_dir, delta, 9.0)
			agent.velocity.x = lerpf(agent.velocity.x, nav_dir.x * agent.sprint_speed, 8.0 * delta)
			agent.velocity.z = lerpf(agent.velocity.z, nav_dir.z * agent.sprint_speed, 8.0 * delta)
			agent.play_anim("sprint", 0.15)
		_check_jump(p_pos)
		agent.move_and_slide()
		revive_progress = 0.0
	else:
		# Channel revive
		agent.velocity.x = lerpf(agent.velocity.x, 0.0, 12.0 * delta)
		agent.velocity.z = lerpf(agent.velocity.z, 0.0, 12.0 * delta)
		agent.face_target(p_pos, delta, 8.0)
		agent.play_anim("interact-right", 0.2)
		agent.move_and_slide()

		revive_progress += delta
		if revive_progress >= revive_channel_time:
			revive_progress = 0.0
			_complete_revive()


func _complete_revive() -> void:
	if not is_instance_valid(agent.target_player):
		return

	if revive_sound:
		agent.play_sfx(revive_sound, 1.0, 1.0)

	if agent.target_player.has_method("revive"):
		agent.target_player.revive(revive_health_amount)
	elif agent.target_player.has_method("heal"):
		agent.target_player.heal(revive_health_amount)

	if agent.anim_player and agent.anim_player.has_animation("emote-yes"):
		agent.play_anim("emote-yes", 0.1, true)

	state_machine.transition_to("Follow")


# ==========================================
# 4. BETRAYAL SYSTEM
# ==========================================
func _process_betrayed_combat(delta: float) -> void:
	if not is_instance_valid(agent.target_player) or not agent.is_target_alive(agent.target_player):
		agent.velocity.x = lerpf(agent.velocity.x, 0.0, 10.0 * delta)
		agent.velocity.z = lerpf(agent.velocity.z, 0.0, 10.0 * delta)
		agent.play_anim("idle")
		agent.move_and_slide()
		return

	var dist = agent.global_position.distance_to(agent.target_player.global_position)
	var move_dir = Vector3.ZERO

	if dist > 8.0:
		move_dir = agent.get_nav_direction(agent.target_player.global_position)
	elif dist < 4.0:
		var away = (agent.global_position - agent.target_player.global_position).normalized()
		move_dir = away
	else:
		combat_strafe_timer += delta
		if combat_strafe_timer >= 1.5:
			combat_strafe_timer = 0.0
			combat_strafe_dir = -combat_strafe_dir if randf() < 0.5 else combat_strafe_dir
		var diff = (agent.target_player.global_position - agent.global_position)
		var tangent = Vector3(-diff.z, 0.0, diff.x).normalized()
		move_dir = tangent * (combat_strafe_dir * 0.7)

	if move_dir != Vector3.ZERO:
		agent.velocity.x = lerpf(agent.velocity.x, move_dir.x * agent.walk_speed, 8.0 * delta)
		agent.velocity.z = lerpf(agent.velocity.z, move_dir.z * agent.walk_speed, 8.0 * delta)
	else:
		agent.velocity.x = lerpf(agent.velocity.x, 0.0, 10.0 * delta)
		agent.velocity.z = lerpf(agent.velocity.z, 0.0, 10.0 * delta)

	agent.face_target(agent.target_player.global_position, delta, 12.0)
	_update_locomotion_animation(true)
	agent.move_and_slide()

	if can_shoot and agent.has_line_of_sight(agent.target_player):
		_shoot_at_target(agent.target_player)


func handle_input(event: InputEvent) -> void:
	if not betrayal_enabled or mode == Mode.BETRAYAL:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == trigger_betrayal_key:
		trigger_betrayal()


func trigger_betrayal() -> void:
	if mode == Mode.BETRAYAL or not betrayal_enabled:
		return
	mode = Mode.BETRAYAL

	if agent.is_in_group("allies"):
		agent.remove_from_group("allies")
	if agent.is_in_group("companion"):
		agent.remove_from_group("companion")
	agent.add_to_group("enemy")

	if betrayal_sound:
		agent.play_sfx(betrayal_sound, 0.85, 0.95)

	if agent.anim_player and agent.anim_player.has_animation("emote-no"):
		agent.play_anim("emote-no", 0.1, true)

	state_machine.transition_to("Betrayed")


func on_damage(amount: float) -> void:
	if not betrayal_enabled or mode == Mode.BETRAYAL:
		return

	if is_instance_valid(agent.last_attacker) and agent.last_attacker == agent.target_player:
		current_loyalty -= loyalty_loss_per_hit * (amount / 15.0)
		if current_loyalty <= 0.0:
			trigger_betrayal()
