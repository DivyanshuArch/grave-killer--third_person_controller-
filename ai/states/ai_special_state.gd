class_name AISpecialState
extends AIState

enum AbilityType {
	DORMANT_RISE,
	TELEPORT,
	SHADOW_DASH
}

@export var ability_type: AbilityType = AbilityType.DORMANT_RISE
@export var return_state_name: String = "Chase"
@export var ability_sound: AudioStream = null

@export_group("Dormant & Rise Settings")
@export var rise_trigger_distance: float = 20.0
@export var rise_speed_scale: float = 0.85
@export var is_dormant_on_start: bool = true

@export_group("Teleport Settings")
@export var teleport_distance_min: float = 4.0
@export var teleport_distance_max: float = 7.5
@export var teleport_chance_on_damage: float = 0.65

@export_group("Shadow Dash Settings")
@export var dash_speed: float = 13.0
@export var dash_duration: float = 0.35

var is_executing: bool = false
var has_risen: bool = false

func enter(_msg: Dictionary = {}) -> void:
	match ability_type:
		AbilityType.DORMANT_RISE:
			if not has_risen:
				_setup_dormant()
			else:
				if state_machine:
					state_machine.transition_to(return_state_name)
		AbilityType.TELEPORT:
			_execute_teleport()
		AbilityType.SHADOW_DASH:
			_execute_shadow_dash()


func _setup_dormant() -> void:
	if not agent or agent.is_dead:
		return
	agent.velocity = Vector3.ZERO
	if agent.hitbox:
		agent.hitbox.set_deferred("monitoring", false)
		agent.hitbox.set_deferred("monitorable", false)
	if agent.anim_player and agent.anim_player.has_animation("die"):
		agent.anim_player.play("die")
		var len_die = agent.anim_player.get_animation("die").length
		agent.anim_player.seek(len_die, true)
		agent.anim_player.pause()


func physics_update(delta: float) -> void:
	if not agent or agent.is_dead:
		return

	match ability_type:
		AbilityType.DORMANT_RISE:
			if not is_executing and not has_risen:
				agent.velocity.x = 0.0
				agent.velocity.z = 0.0
				agent.move_and_slide()
				if is_instance_valid(agent.target_player):
					var dist = agent.global_position.distance_to(agent.target_player.global_position)
					if dist <= rise_trigger_distance:
						start_rise_sequence()
		AbilityType.SHADOW_DASH:
			agent.velocity.x = move_toward(agent.velocity.x, 0.0, 10.0 * delta)
			agent.velocity.z = move_toward(agent.velocity.z, 0.0, 10.0 * delta)
			agent.move_and_slide()
		AbilityType.TELEPORT:
			agent.velocity = Vector3.ZERO
			agent.move_and_slide()


func on_damage(_amount: float) -> void:
	if ability_type == AbilityType.DORMANT_RISE and not has_risen and not is_executing:
		start_rise_sequence()


func start_rise_sequence() -> void:
	if is_executing or not agent or agent.is_dead:
		return

	is_executing = true
	has_risen = true
	agent.velocity = Vector3.ZERO

	if ability_sound:
		agent.play_sfx(ability_sound, 0.85, 1.15)

	# Reverse die animation on the floor using safe timer duration
	if agent.anim_player and agent.anim_player.has_animation("die"):
		agent.anim_player.speed_scale = rise_speed_scale
		agent.anim_player.play_backwards("die")
		var anim_len = agent.anim_player.get_animation("die").length
		await get_tree().create_timer(anim_len / maxf(0.1, rise_speed_scale)).timeout
	else:
		await get_tree().create_timer(0.6).timeout

	if not is_instance_valid(agent) or agent.is_dead:
		return

	if agent.hitbox:
		agent.hitbox.set_deferred("monitoring", true)
		agent.hitbox.set_deferred("monitorable", true)

	if agent.anim_player:
		agent.anim_player.speed_scale = 1.0

	# Emote / roar if available
	if agent.anim_player and agent.anim_player.has_animation("emote-no"):
		agent.play_anim("emote-no", 0.1, true)
		var emote_len = agent.anim_player.get_animation("emote-no").length
		await get_tree().create_timer(emote_len * 0.7).timeout
	elif agent.anim_player and agent.anim_player.has_animation("idle"):
		agent.play_anim("idle")

	is_executing = false
	if state_machine and not agent.is_dead:
		state_machine.transition_to(return_state_name)


func _execute_teleport() -> void:
	if is_executing or not agent or agent.is_dead or not is_instance_valid(agent.target_player):
		if state_machine:
			state_machine.transition_to(return_state_name)
		return

	is_executing = true
	if ability_sound:
		agent.play_sfx(ability_sound, 1.3, 1.6)

	# Fade out squeeze
	var tween = create_tween()
	if agent.visual_root:
		tween.tween_property(agent.visual_root, "scale", Vector3(0.01, 1.8, 0.01), 0.15)
	await tween.finished

	if not is_instance_valid(agent) or agent.is_dead:
		return

	# Calculate teleport position
	var p_pos = agent.target_player.global_position
	var random_angle = randf_range(0.0, TAU)
	var random_dist = randf_range(teleport_distance_min, teleport_distance_max)
	var tp_pos = p_pos + Vector3(sin(random_angle), 0.0, cos(random_angle)) * random_dist
	tp_pos.y = agent.target_player.global_position.y + 1.25

	agent.global_position = tp_pos
	agent.velocity = Vector3.ZERO

	# Fade in pop
	var in_tween = create_tween()
	if agent.visual_root:
		agent.visual_root.scale = Vector3(0.01, 0.01, 0.01)
		in_tween.tween_property(agent.visual_root, "scale", Vector3.ONE, 0.18)
	await in_tween.finished

	is_executing = false
	if state_machine and not agent.is_dead:
		state_machine.transition_to(return_state_name)


func _execute_shadow_dash() -> void:
	if is_executing or not agent or agent.is_dead or not is_instance_valid(agent.target_player):
		if state_machine:
			state_machine.transition_to(return_state_name)
		return

	is_executing = true
	var p_pos = agent.target_player.global_position
	var dash_dir = (p_pos - agent.global_position)
	dash_dir.y = 0.0
	if dash_dir.length_squared() > 0.01:
		dash_dir = dash_dir.normalized()
	else:
		dash_dir = -agent.global_transform.basis.z

	agent.velocity.x = dash_dir.x * dash_speed
	agent.velocity.z = dash_dir.z * dash_speed
	agent.face_direction(dash_dir, 1.0, 50.0)

	if ability_sound:
		agent.play_sfx(ability_sound, 1.1, 1.4)

	# Squash & stretch leap visual
	if agent.visual_root:
		var leap_tween = create_tween()
		leap_tween.tween_property(agent.visual_root, "scale", Vector3(0.7, 1.35, 0.7), 0.08)
		leap_tween.tween_property(agent.visual_root, "scale", Vector3.ONE, 0.2)

	await get_tree().create_timer(dash_duration).timeout

	is_executing = false
	if state_machine and not agent.is_dead:
		state_machine.transition_to(return_state_name)
