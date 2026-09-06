class_name ShooterAI
extends AIAgent

@export_group("Shooter Stats")
@export var preferred_distance_min: float = 3.5
@export var preferred_distance_max: float = 11.0
@export var burst_count: int = 2
@export var burst_interval: float = 0.16
@export var attack_cooldown: float = 2.2
@export var bullet_damage: float = 5.0
@export var strafe_speed_scale: float = 2.8

@export_group("Prefabs & Audio")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var muzzle_flash_prefab: PackedScene = preload("res://prefabs/vfx/MuzzleFlash.tscn")
@export var shoot_sound: AudioStream = preload("res://assets/audio/weapons/rifle_fire.wav")

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("shooters")
	separation_group = "shooters"
	separation_radius = 1.5
	detection_range = 16.0
	walk_speed = 3.2
	sprint_speed = 5.2
	
	spawn_roar_sound = preload("res://assets/audio/weapons/empty_click.wav")
	ambient_voice_sounds = [preload("res://assets/audio/weapons/empty_click.wav"), preload("res://assets/audio/player/footstep_1.wav")]
	voice_pitch_min = 1.25
	voice_pitch_max = 1.6
	ambient_voice_interval_min = 4.0
	ambient_voice_interval_max = 7.0

	_ensure_state_machine()
	super._ready()


func _ensure_state_machine() -> void:
	if not state_machine:
		state_machine = AIStateMachine.new()
		state_machine.name = "StateMachine"
		add_child(state_machine)

		var roam_state = AIRoamState.new()
		roam_state.name = "Roam"
		roam_state.chase_state_name = "Chase"
		state_machine.add_child(roam_state)

		var chase_state = AIChaseState.new()
		chase_state.name = "Chase"
		chase_state.preferred_distance_min = preferred_distance_min
		chase_state.preferred_distance_max = preferred_distance_max
		chase_state.attack_range = preferred_distance_max
		chase_state.strafe_speed = strafe_speed_scale
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.attack_type = AIAttackState.AttackType.PROJECTILE
		attack_state.attack_damage = bullet_damage
		attack_state.attack_cooldown = attack_cooldown
		attack_state.burst_count = burst_count
		attack_state.burst_interval = burst_interval
		attack_state.attack_sound = shoot_sound
		attack_state.projectile_prefab = projectile_prefab
		attack_state.muzzle_flash_prefab = muzzle_flash_prefab
		attack_state.projectile_color = Color(1.0, 0.45, 0.1, 1.0)
		attack_state.windup_time = 0.2
		attack_state.recovery_time = 0.25
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)
