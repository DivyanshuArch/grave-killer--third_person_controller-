class_name RunnerAI
extends AIAgent

@export_group("Runner Stats")
@export var attack_damage: float = 6.0
@export var attack_range: float = 1.8
@export var attack_cooldown: float = 0.8
@export var attack_sound: AudioStream = preload("res://assets/audio/player/jump.wav")

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("runners")
	separation_group = "runners"
	detection_range = 22.0
	walk_speed = 3.6
	sprint_speed = 6.0
	base_xp_value = 1
	
	spawn_roar_sound = preload("res://assets/audio/player/jump.wav")
	ambient_voice_sounds = [preload("res://assets/audio/player/jump.wav"), preload("res://assets/audio/player/land.wav")]
	voice_pitch_min = 1.35
	voice_pitch_max = 1.65
	ambient_voice_interval_min = 2.5
	ambient_voice_interval_max = 5.5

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
		chase_state.attack_range = attack_range
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.attack_type = AIAttackState.AttackType.MELEE
		attack_state.attack_damage = attack_damage
		attack_state.attack_cooldown = attack_cooldown
		attack_state.lunge_speed = 3.8
		attack_state.attack_sound = attack_sound
		attack_state.slash_color = Color(1.0, 0.1, 0.05)
		attack_state.slash_scale = 0.9
		attack_state.melee_animations = ["attack-melee-right", "attack-melee-left"]
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)
