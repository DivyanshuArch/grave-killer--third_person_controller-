class_name GhostAI
extends AIAgent

@export_group("Ghost Stats")
@export var float_speed: float = 2.0
@export var hover_height: float = 1.3
@export var bob_amplitude: float = 0.25
@export var bob_frequency: float = 2.4
@export var attack_range: float = 10.0
@export var min_distance: float = 3.5
@export var attack_damage: float = 3.5
@export var attack_cooldown: float = 3.2
@export var teleport_chance_on_hit: float = 0.0
@export var ambush_teleport_distance: float = 14.0

@export_group("Prefabs & VFX")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var ghost_scream_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var warp_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("ghosts")
	separation_group = "ghosts"
	detection_range = 14.0
	walk_speed = float_speed
	sprint_speed = float_speed
	death_sound = warp_sound
	
	spawn_roar_sound = warp_sound
	ambient_voice_sounds = [warp_sound, ghost_scream_sound]
	voice_pitch_min = 1.45
	voice_pitch_max = 1.85
	ambient_voice_interval_min = 4.0
	ambient_voice_interval_max = 7.5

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
		chase_state.special_ability_state_name = ""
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
		attack_state.windup_time = 0.4
		attack_state.recovery_time = 0.4
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)


func _on_damage_taken(amount: float) -> void:
	super._on_damage_taken(amount)


func _on_died() -> void:
	# Call super to drop XP Gem, Ammo, and Health Pickups + Loot Burst VFX
	super._on_died()

	if warp_sound:
		play_sfx(warp_sound, 0.7, 0.9)

	# Ghost vanish tween
	if visual_root:
		var tween = create_tween()
		tween.tween_property(visual_root, "scale", Vector3.ZERO, 0.8)
