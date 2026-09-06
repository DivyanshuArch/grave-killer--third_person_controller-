class_name ScoutAI
extends AIAgent

@export_group("Scout Stats")
@export var attack_damage: float = 6.0
@export var attack_cooldown: float = 0.75
@export var dodge_cooldown: float = 3.5
@export var strike_sound: AudioStream = preload("res://assets/audio/player/footstep_1.wav")

var dodge_timer: float = 0.0

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("scouts")
	separation_group = "scouts"
	detection_range = 24.0
	walk_speed = 4.0
	sprint_speed = 6.6
	base_xp_value = 2
	
	spawn_roar_sound = strike_sound
	ambient_voice_sounds = [strike_sound, preload("res://assets/audio/player/jump.wav")]
	voice_pitch_min = 1.1
	voice_pitch_max = 1.35
	ambient_voice_interval_min = 3.5
	ambient_voice_interval_max = 6.5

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
		chase_state.attack_range = 1.8
		chase_state.surround_radius = 1.2
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.attack_type = AIAttackState.AttackType.MELEE
		attack_state.attack_damage = attack_damage
		attack_state.attack_cooldown = attack_cooldown
		attack_state.lunge_speed = 4.2
		attack_state.attack_sound = strike_sound
		attack_state.slash_color = Color(0.85, 0.2, 1.0)
		attack_state.slash_scale = 1.05
		attack_state.melee_animations = ["attack-kick-right", "attack-kick-left", "attack-melee-right"]
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)


func _on_damage_taken(amount: float) -> void:
	super._on_damage_taken(amount)
	
	# Evasive quick side-step dodge
	if dodge_timer <= 0.0 and not is_dead and is_instance_valid(target_player):
		dodge_timer = dodge_cooldown
		var to_player = (target_player.global_position - global_position).normalized()
		var side_dir = Vector3(-to_player.z, 0, to_player.x) * (1.0 if randf() < 0.5 else -1.0)
		velocity += side_dir * 8.5


func _process(delta: float) -> void:
	super._process(delta)
	if dodge_timer > 0.0:
		dodge_timer -= delta
