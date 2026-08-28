class_name AIChaseState
extends AIState

@export_group("Targeting & Ranges")
@export var attack_range: float = 1.95
@export var sprint_distance_threshold: float = 6.0
@export var surround_radius: float = 0.75
@export var use_flank_offset: bool = true
@export var return_roam_state_name: String = "Roam"

@export_group("Tactical Ranged Movement")
@export var preferred_distance_min: float = 0.0
@export var preferred_distance_max: float = 0.0
@export var strafe_speed: float = 3.0

@export_group("Flight / Hover Options")
@export var is_flying: bool = false
@export var hover_height: float = 1.3
@export var bob_amplitude: float = 0.28
@export var bob_frequency: float = 2.8
@export var min_flight_distance: float = 3.5

@export_group("Transitions & Abilities")
@export var attack_state_name: String = "Attack"
@export var special_ability_state_name: String = ""
@export var special_distance_min: float = 4.0
@export var special_distance_max: float = 12.0
@export var special_cooldown: float = 3.5

@export_group("Audio")
@export var footstep_sounds: Array[AudioStream] = []

var time_alive: float = 0.0
var strafe_dir: float = 1.0
var strafe_timer: float = 0.0
var retarget_timer: float = 0.0
var lose_target_timer: float = 0.0
var footstep_distance: float = 0.0
var can_use_special: bool = true
var special_timer: Timer

func _ready() -> void:
	if not special_ability_state_name.is_empty():
		special_timer = Timer.new()
		special_timer.name = "SpecialCooldownTimer"
		special_timer.one_shot = true
		special_timer.timeout.connect(func(): can_use_special = true)
		add_child(special_timer)


func enter(_msg: Dictionary = {}) -> void:
	strafe_dir = 1.0 if randf() > 0.5 else -1.0
	strafe_timer = 0.0
	retarget_timer = randf_range(0.0, 0.4)
	lose_target_timer = 0.0


func get_surround_target_position() -> Vector3:
	if not is_instance_valid(agent.target_player):
		return agent.global_position

	var p_pos = agent.target_player.global_position
	if not use_flank_offset or surround_radius <= 0.0:
		return p_pos

	var offset = Vector3(sin(agent.flank_angle_offset), 0.0, cos(agent.flank_angle_offset)) * surround_radius
	return p_pos + offset


func physics_update(delta: float) -> void:
	if not agent or agent.is_dead:
		return

	time_alive += delta
	retarget_timer += delta

	# Periodic realistic target re-evaluation (Player vs Companion)
	if retarget_timer >= 1.2:
		retarget_timer = 0.0
		agent.find_best_target()

	# Void recovery
	if agent.global_position.y < -12.0:
		agent.global_position = agent.spawn_position + Vector3(0, 0.5, 0)
		agent.velocity = Vector3.ZERO

	# Ensure target exists and is alive
	if not is_instance_valid(agent.target_player) or not agent.is_target_alive(agent.target_player):
		agent.find_best_target()
		if not is_instance_valid(agent.target_player):
			state_machine.transition_to(return_roam_state_name)
			return

	var dist = agent.global_position.distance_to(agent.target_player.global_position)
	var max_leash = agent.detection_range * 1.55

	# Aggro Drop / Return to Roam if target escaped far away or broke line of sight for too long
	if dist > max_leash:
		lose_target_timer += delta
		if lose_target_timer >= 2.5:
			state_machine.transition_to(return_roam_state_name)
			return
	else:
		lose_target_timer = move_toward(lose_target_timer, 0.0, delta)

	# 1. Attack Readiness & Range Check
	var atk_state = state_machine.get_state(attack_state_name) as AIAttackState
	var can_strike = (atk_state == null or atk_state.is_ready_to_attack())

	if can_strike and attack_range > 0.0 and dist <= attack_range:
		# If ranged, verify line of sight
		if preferred_distance_max > 0.0:
			if agent.has_line_of_sight(agent.target_player) or dist < 6.0:
				state_machine.transition_to(attack_state_name)
				return
		else:
			state_machine.transition_to(attack_state_name)
			return

	# 2. Special Ability Check (e.g. Shadow Dash / Leap)
	if not special_ability_state_name.is_empty() and can_use_special:
		if dist >= special_distance_min and dist <= special_distance_max:
			can_use_special = false
			if special_timer:
				special_timer.start(special_cooldown)
			state_machine.transition_to(special_ability_state_name)
			return

	# 3. Calculate destination & vertical physics
	var target_dest = agent.target_player.global_position

	if is_flying:
		# Floating hover calculation
		var desired_y = agent.target_player.global_position.y + hover_height + sin(time_alive * bob_frequency) * bob_amplitude
		var y_diff = desired_y - agent.global_position.y
		agent.velocity.y = lerpf(agent.velocity.y, y_diff * 4.0, 6.0 * delta)

		if dist < min_flight_distance:
			var away_dir = (agent.global_position - agent.target_player.global_position).normalized()
			target_dest = agent.global_position + away_dir * (min_flight_distance * 1.5)
		elif preferred_distance_max > 0.0 and dist <= preferred_distance_max:
			var diff = (agent.target_player.global_position - agent.global_position)
			var tangent = Vector3(-diff.z, 0.0, diff.x).normalized()
			target_dest = agent.global_position + tangent * (sin(time_alive * 1.5) * 3.0)
	else:
		agent.apply_gravity(delta)

		# Tactical Ranged Repositioning (Shooter mode)
		if preferred_distance_max > 0.0:
			if dist < preferred_distance_min:
				var ground_away = (agent.global_position - agent.target_player.global_position).normalized()
				target_dest = agent.global_position + ground_away * (preferred_distance_min * 1.2)
			elif dist <= preferred_distance_max:
				strafe_timer += delta
				if strafe_timer >= 2.0:
					strafe_timer = 0.0
					strafe_dir = -strafe_dir if randf() < 0.5 else strafe_dir
				var aim_diff = (agent.target_player.global_position - agent.global_position)
				var strafe_tangent = Vector3(-aim_diff.z, 0.0, aim_diff.x).normalized()
				target_dest = agent.global_position + strafe_tangent * (strafe_dir * 3.5)
		else:
			target_dest = get_surround_target_position()

	# 4. Pathfind and combine separation
	var nav_dir = agent.get_nav_direction(target_dest)
	var move_dir = nav_dir

	# Gently blend neighbor separation
	var sep_force = agent.get_separation_force(dist)
	if sep_force != Vector3.ZERO and nav_dir != Vector3.ZERO:
		var blend_weight = agent.separation_weight * (0.15 if dist < 2.0 else 0.35)
		var blended = nav_dir + sep_force * blend_weight
		blended.y = 0.0
		if blended.length_squared() > 0.01:
			move_dir = blended.normalized()

	# Dynamic Wall Sliding & Obstacle Deflection
	if not is_flying and agent.is_on_wall() and move_dir != Vector3.ZERO:
		var wall_norm = agent.get_wall_normal()
		if move_dir.dot(wall_norm) < -0.1:
			var slide_dir = move_dir.slide(wall_norm)
			slide_dir.y = 0.0
			if slide_dir.length_squared() > 0.01:
				move_dir = slide_dir.normalized()
		agent.try_step_climb(delta, target_dest.y)

	if move_dir != Vector3.ZERO:
		if is_flying or preferred_distance_max > 0.0:
			agent.face_target(agent.target_player.global_position, delta)
		else:
			agent.face_direction(move_dir, delta)

		var should_sprint = dist > sprint_distance_threshold and sprint_distance_threshold > 0.0
		var current_speed = agent.sprint_speed if should_sprint else agent.walk_speed
		if is_flying:
			agent.velocity.x = lerpf(agent.velocity.x, move_dir.x * current_speed, 6.0 * delta)
			agent.velocity.z = lerpf(agent.velocity.z, move_dir.z * current_speed, 6.0 * delta)
		else:
			agent.velocity.x = move_toward(agent.velocity.x, move_dir.x * current_speed, 18.0 * delta)
			agent.velocity.z = move_toward(agent.velocity.z, move_dir.z * current_speed, 18.0 * delta)

		# Animation
		var anim_name = "sprint" if (should_sprint and agent.anim_player and agent.anim_player.has_animation("sprint")) else "walk"
		agent.play_anim(anim_name)

		# Footstep SFX
		if not is_flying and not footstep_sounds.is_empty():
			var h_speed = Vector2(agent.velocity.x, agent.velocity.z).length()
			footstep_distance += h_speed * delta
			if footstep_distance >= (1.5 if should_sprint else 2.0):
				footstep_distance = 0.0
				play_footstep()
	else:
		agent.velocity.x = move_toward(agent.velocity.x, 0.0, 15.0 * delta)
		agent.velocity.z = move_toward(agent.velocity.z, 0.0, 15.0 * delta)
		if is_instance_valid(agent.target_player):
			agent.face_target(agent.target_player.global_position, delta)
		agent.play_anim("idle")

	agent.move_and_slide()


func play_footstep() -> void:
	if footstep_sounds.is_empty() or not agent or not agent.is_on_floor():
		return
	var snd = footstep_sounds.pick_random()
	if snd:
		agent.play_sfx(snd, 0.7, 0.9)
