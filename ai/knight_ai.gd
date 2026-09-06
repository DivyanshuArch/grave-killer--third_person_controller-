class_name KnightAI
extends AIAgent

@export_group("Knight Stats")
@export var frontal_damage_reduction: float = 0.35
@export var attack_damage: float = 14.0
@export var attack_range: float = 2.1
@export var attack_cooldown: float = 1.3
@export var charge_speed: float = 9.0
@export var slash_sound: AudioStream = preload("res://assets/audio/player/jump.wav")

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("knights")
	separation_group = "knights"
	detection_range = 18.0
	walk_speed = 2.8
	sprint_speed = 4.6
	base_xp_value = 4
	
	spawn_roar_sound = preload("res://assets/audio/weapons/cannon_fire.wav")
	ambient_voice_sounds = [preload("res://assets/audio/player/land.wav"), preload("res://assets/audio/weapons/cannon_fire.wav")]
	voice_pitch_min = 0.7
	voice_pitch_max = 0.9
	ambient_voice_interval_min = 4.5
	ambient_voice_interval_max = 8.0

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
		attack_state.attack_range = attack_range
		attack_state.lunge_speed = 3.5
		attack_state.attack_sound = slash_sound
		attack_state.slash_color = Color(1.0, 0.85, 0.25)
		attack_state.slash_scale = 1.45
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)


func take_damage(amount: float, attacker_node: Node = null, is_crit: bool = false, knockback_force: float = 0.0) -> void:
	var final_amount = amount
	if attacker_node and attacker_node is Node3D:
		var to_attacker = (attacker_node.global_position - global_position).normalized()
		var forward_dir = -global_transform.basis.z.normalized()
		if to_attacker.dot(forward_dir) > 0.3: # Frontal hit shielded!
			final_amount *= (1.0 - frontal_damage_reduction)
			knockback_force *= 0.3 # High poise against knockback

	super.take_damage(final_amount, attacker_node, is_crit, knockback_force)
