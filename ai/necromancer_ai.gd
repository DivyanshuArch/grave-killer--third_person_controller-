class_name NecromancerAI
extends AIAgent

@export_group("Necromancer Stats")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var minion_skeleton_prefab: PackedScene = preload("res://ai/shooter_ai.tscn")
@export var minion_zombie_prefab: PackedScene = preload("res://ai/zombie_ai.tscn")
@export var cast_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var summon_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")
@export var summon_cooldown: float = 12.0
@export var attack_cooldown: float = 2.8

var summon_timer: float = 0.0

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("necromancers")
	separation_group = "necromancers"
	detection_range = 22.0
	walk_speed = 2.2
	sprint_speed = 3.6
	base_xp_value = 6
	summon_timer = randf_range(2.0, 6.0)
	
	spawn_roar_sound = cast_sound
	ambient_voice_sounds = [cast_sound, summon_sound]
	voice_pitch_min = 0.55
	voice_pitch_max = 0.75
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
		chase_state.preferred_distance_min = 4.5
		chase_state.preferred_distance_max = 10.0
		chase_state.attack_range = 10.0
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.attack_type = AIAttackState.AttackType.PROJECTILE
		attack_state.attack_damage = 7.0
		attack_state.attack_cooldown = attack_cooldown
		attack_state.burst_count = 3
		attack_state.burst_interval = 0.18
		attack_state.attack_sound = cast_sound
		attack_state.projectile_prefab = projectile_prefab
		attack_state.projectile_color = Color(0.7, 0.15, 0.95, 1.0)
		attack_state.windup_time = 0.25
		attack_state.recovery_time = 0.3
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return

	if not is_instance_valid(target_player):
		return

	summon_timer += delta
	if summon_timer >= summon_cooldown:
		summon_timer = 0.0
		_cast_summon()


func _cast_summon() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	play_anim("emote-no", 0.15, true)
	if summon_sound:
		play_sfx(summon_sound, 0.8, 1.1)

	var count = randi_range(1, 2)
	for i in range(count):
		var ang = randf_range(0, TAU)
		var dist = randf_range(2.0, 4.5)
		var pos = global_position + Vector3(sin(ang) * dist, 0.2, cos(ang) * dist)
		
		var prefab = minion_skeleton_prefab if randf() < 0.5 else minion_zombie_prefab
		var minion = prefab.instantiate() as AIAgent
		if minion:
			get_parent().add_child(minion)
			minion.global_position = pos
			var hc = minion.find_child("HealthComponent", true, false) as HealthComponent
			if hc:
				hc.max_health *= 0.6
				hc.current_health = hc.max_health
