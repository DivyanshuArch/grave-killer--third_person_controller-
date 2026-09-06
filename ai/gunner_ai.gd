class_name GunnerAI
extends AIAgent

@export_group("Gunner Stats")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var muzzle_flash_prefab: PackedScene = preload("res://prefabs/vfx/MuzzleFlash.tscn")
@export var shoot_sound: AudioStream = preload("res://assets/audio/weapons/pistol_fire.wav")
@export var bullet_damage: float = 6.0
@export var attack_cooldown: float = 2.4

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("gunners")
	separation_group = "gunners"
	detection_range = 22.0
	walk_speed = 3.0
	sprint_speed = 4.8
	base_xp_value = 3
	
	spawn_roar_sound = preload("res://assets/audio/weapons/empty_click.wav")
	ambient_voice_sounds = [preload("res://assets/audio/weapons/empty_click.wav"), preload("res://assets/audio/player/jump.wav")]
	voice_pitch_min = 0.85
	voice_pitch_max = 1.15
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
		roam_state.chase_state_name = "Chase"
		state_machine.add_child(roam_state)

		var chase_state = AIChaseState.new()
		chase_state.name = "Chase"
		chase_state.preferred_distance_min = 4.0
		chase_state.preferred_distance_max = 9.5
		chase_state.attack_range = 9.5
		chase_state.strafe_speed = 3.2
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.attack_type = AIAttackState.AttackType.PROJECTILE
		attack_state.attack_damage = bullet_damage
		attack_state.attack_cooldown = attack_cooldown
		attack_state.burst_count = 3
		attack_state.burst_interval = 0.14
		attack_state.attack_sound = shoot_sound
		attack_state.projectile_prefab = projectile_prefab
		attack_state.muzzle_flash_prefab = muzzle_flash_prefab
		attack_state.projectile_color = Color(1.0, 0.6, 0.1, 1.0)
		attack_state.windup_time = 0.15
		attack_state.recovery_time = 0.2
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)
