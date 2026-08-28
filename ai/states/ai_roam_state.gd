class_name AIRoamState
extends AIState

@export var roam_radius_min: float = 4.0
@export var roam_radius_max: float = 12.0
@export var roam_speed_scale: float = 0.85
@export var wait_time_min: float = 1.5
@export var wait_time_max: float = 3.5
@export var chase_state_name: String = "Chase"

@export_group("Flight / Hover Options")
@export var is_flying: bool = false
@export var hover_height: float = 1.25
@export var bob_amplitude: float = 0.25
@export var bob_frequency: float = 2.5

var roam_target: Vector3 = Vector3.ZERO
var roam_wait_timer: float = 0.0
var is_waiting: bool = false
var time_alive: float = 0.0
var check_target_timer: float = 0.0

func enter(_msg: Dictionary = {}) -> void:
	is_waiting = false
	roam_wait_timer = 0.0
	roam_target = pick_new_roam_point()
	check_target_timer = randf_range(0.0, 0.2)
	if agent:
		agent.play_anim("idle")


func pick_new_roam_point() -> Vector3:
	if not agent:
		return Vector3.ZERO
	var random_angle = randf_range(0.0, TAU)
	var random_dist = randf_range(roam_radius_min, roam_radius_max)
	var center = agent.spawn_position if agent.spawn_position != Vector3.ZERO else agent.global_position
	var pt = center + Vector3(sin(random_angle), 0.0, cos(random_angle)) * random_dist
	pt.y = agent.global_position.y
	return pt


func physics_update(delta: float) -> void:
	if not agent or agent.is_dead:
		return

	time_alive += delta
	check_target_timer += delta

	# Void recovery
	if agent.global_position.y < -12.0:
		agent.global_position = agent.spawn_position + Vector3(0, 0.5, 0)
		agent.velocity = Vector3.ZERO

	# Gravity / Hovering
	if is_flying:
		var desired_y = agent.spawn_position.y + hover_height + sin(time_alive * bob_frequency) * bob_amplitude
		agent.velocity.y = lerpf(agent.velocity.y, (desired_y - agent.global_position.y) * 3.0, 5.0 * delta)
	else:
		agent.apply_gravity(delta)

	# Periodic Detection Range Check (Player or Companion)
	if check_target_timer >= 0.2:
		check_target_timer = 0.0
		var target = agent.find_best_target()
		if is_instance_valid(target) and agent.is_target_alive(target):
			var dist = agent.global_position.distance_to(target.global_position)
			if dist <= agent.detection_range:
				if agent.has_line_of_sight(target) or dist <= agent.detection_range * 0.55:
					state_machine.transition_to(chase_state_name)
					return

	# Handle waypoint wait timer
	if is_waiting:
		roam_wait_timer -= delta
		agent.velocity.x = move_toward(agent.velocity.x, 0.0, 12.0 * delta)
		agent.velocity.z = move_toward(agent.velocity.z, 0.0, 12.0 * delta)
		agent.play_anim("idle")
		if roam_wait_timer <= 0.0:
			is_waiting = false
			roam_target = pick_new_roam_point()
		agent.move_and_slide()
		return

	# Movement towards roam target using NavigationAgent3D
	var nav_dir = agent.get_nav_direction(roam_target)
	var move_dir = nav_dir

	var sep = agent.get_separation_force()
	if sep != Vector3.ZERO and nav_dir != Vector3.ZERO:
		var blended = nav_dir + sep * 0.35
		blended.y = 0.0
		if blended.length_squared() > 0.01:
			move_dir = blended.normalized()

	# Wall deflection
	if not is_flying and agent.is_on_wall() and move_dir != Vector3.ZERO:
		var wall_norm = agent.get_wall_normal()
		if move_dir.dot(wall_norm) < -0.1:
			var slide_dir = move_dir.slide(wall_norm)
			slide_dir.y = 0.0
			if slide_dir.length_squared() > 0.01:
				move_dir = slide_dir.normalized()

	if move_dir != Vector3.ZERO:
		agent.face_direction(move_dir, delta)
		var speed = agent.walk_speed * roam_speed_scale
		agent.velocity.x = move_dir.x * speed
		agent.velocity.z = move_dir.z * speed
		agent.play_anim("walk")
	else:
		agent.velocity.x = move_toward(agent.velocity.x, 0.0, 10.0 * delta)
		agent.velocity.z = move_toward(agent.velocity.z, 0.0, 10.0 * delta)
		agent.play_anim("idle")
		is_waiting = true
		roam_wait_timer = randf_range(wait_time_min, wait_time_max)

	agent.move_and_slide()

	# Waypoint arrival check
	if agent.global_position.distance_to(roam_target) <= 1.4:
		is_waiting = true
		roam_wait_timer = randf_range(wait_time_min, wait_time_max)


func on_damage(_amount: float) -> void:
	if state_machine and not agent.is_dead:
		state_machine.transition_to(chase_state_name)
