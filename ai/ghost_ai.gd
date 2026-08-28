class_name GhostAI
extends AIAgent

@export_group("Ghost Stats")
@export var float_speed: float = 3.4
@export var hover_height: float = 1.3
@export var bob_amplitude: float = 0.28
@export var bob_frequency: float = 2.8
@export var attack_range: float = 13.0
@export var min_distance: float = 3.5
@export var attack_damage: float = 16.0
@export var attack_cooldown: float = 2.0
@export var teleport_chance_on_hit: float = 0.65
@export var ambush_teleport_distance: float = 16.0

@export_group("Prefabs & VFX")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var ghost_scream_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var warp_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("ghosts")
	separation_group = "ghosts"
	detection_range = 16.0
	walk_speed = float_speed
	sprint_speed = float_speed
	death_sound = warp_sound

	_ensure_state_machine()
	super._ready()


func _ensure_state_machine() -> void:
	if not state_machine:
		state_machine = AIStateMachine.new()
		state_machine.name = "StateMachine"
		add_child(state_machine)

		var roam_state = AIRoamState.new()
		roam_state.name = "Roam"
		roam_state.is_flying = true
		roam_state.hover_height = hover_height
		roam_state.bob_amplitude = bob_amplitude
		roam_state.bob_frequency = bob_frequency
		roam_state.chase_state_name = "Chase"
		state_machine.add_child(roam_state)

		var chase_state = AIChaseState.new()
		chase_state.name = "Chase"
		chase_state.is_flying = true
		chase_state.hover_height = hover_height
		chase_state.bob_amplitude = bob_amplitude
		chase_state.bob_frequency = bob_frequency
		chase_state.attack_range = attack_range
		chase_state.min_flight_distance = min_distance
		chase_state.preferred_distance_max = attack_range * 0.75
		chase_state.special_ability_state_name = "Teleport"
		chase_state.special_distance_min = ambush_teleport_distance
		chase_state.special_distance_max = 40.0
		chase_state.special_cooldown = 6.0
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.is_flying = true
		attack_state.hover_height = hover_height
		attack_state.bob_amplitude = bob_amplitude
		attack_state.bob_frequency = bob_frequency
		attack_state.attack_type = AIAttackState.AttackType.PROJECTILE
		attack_state.attack_damage = attack_damage
		attack_state.attack_cooldown = attack_cooldown
		attack_state.attack_sound = ghost_scream_sound
		attack_state.projectile_prefab = projectile_prefab
		attack_state.projectile_color = Color(0.2, 0.95, 0.85, 1.0)
		attack_state.windup_time = 0.3
		attack_state.recovery_time = 0.35
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		var teleport_state = AISpecialState.new()
		teleport_state.name = "Teleport"
		teleport_state.ability_type = AISpecialState.AbilityType.TELEPORT
		teleport_state.ability_sound = warp_sound
		teleport_state.teleport_chance_on_damage = teleport_chance_on_hit
		teleport_state.return_state_name = "Chase"
		state_machine.add_child(teleport_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)


func _on_damage_taken(amount: float) -> void:
	super._on_damage_taken(amount)

	# Teleport away on hit
	if randf() < teleport_chance_on_hit and not is_dead and state_machine:
		var tp_state = state_machine.get_state("Teleport") as AISpecialState
		if tp_state and not tp_state.is_executing:
			state_machine.transition_to("Teleport")


func _on_died() -> void:
	is_dead = true
	velocity = Vector3.ZERO

	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	if hitbox:
		hitbox.set_deferred("monitoring", false)
		hitbox.set_deferred("monitorable", false)

	if anim_player and anim_player.has_animation("die"):
		anim_player.play("die")

	if warp_sound:
		play_sfx(warp_sound, 0.7, 0.9)

	if state_machine:
		state_machine.is_active = false

	# Ghost vanish tween
	if visual_root:
		var tween = create_tween()
		tween.tween_property(visual_root, "scale", Vector3.ZERO, 1.2)
		tween.finished.connect(queue_free)
	else:
		await get_tree().create_timer(1.2).timeout
		queue_free()
