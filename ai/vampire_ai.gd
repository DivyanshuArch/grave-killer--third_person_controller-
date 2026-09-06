class_name VampireAI
extends AIAgent

@export_group("Vampire Stats")
@export var dash_speed: float = 11.0
@export var attack_range: float = 1.95
@export var surround_radius: float = 0.75
@export var dash_trigger_distance_min: float = 4.0
@export var dash_trigger_distance_max: float = 11.0
@export var attack_damage: float = 8.0
@export var lifesteal_amount: float = 8.0
@export var dash_cooldown: float = 4.5
@export var attack_cooldown: float = 1.2

@export_group("Blood Rush Settings")
@export var blood_rush_duration: float = 3.0
@export var blood_rush_speed_multiplier: float = 1.35

@export_group("Prefabs & Audio")
@export var bite_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var dash_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")

var is_blood_rushing: bool = false
var blood_rush_timer: float = 0.0
var base_walk_speed: float = 3.2
var base_sprint_speed: float = 5.8

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("vampires")
	separation_group = "vampires"
	separation_radius = 0.85
	detection_range = 18.0
	walk_speed = 3.2
	sprint_speed = 5.8
	base_walk_speed = walk_speed
	base_sprint_speed = sprint_speed
	
	spawn_roar_sound = dash_sound
	ambient_voice_sounds = [dash_sound, bite_sound]
	voice_pitch_min = 0.85
	voice_pitch_max = 1.15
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
		chase_state.attack_range = attack_range
		chase_state.surround_radius = surround_radius
		chase_state.special_ability_state_name = "ShadowDash"
		chase_state.special_distance_min = dash_trigger_distance_min
		chase_state.special_distance_max = dash_trigger_distance_max
		chase_state.special_cooldown = dash_cooldown
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.attack_type = AIAttackState.AttackType.MELEE
		attack_state.attack_range = attack_range
		attack_state.attack_damage = attack_damage
		attack_state.lifesteal_amount = lifesteal_amount
		attack_state.attack_cooldown = attack_cooldown
		attack_state.lunge_speed = 3.2
		attack_state.attack_sound = bite_sound
		attack_state.slash_color = Color(0.95, 0.05, 0.2)
		attack_state.slash_scale = 1.25
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		var dash_state = AISpecialState.new()
		dash_state.name = "ShadowDash"
		dash_state.ability_type = AISpecialState.AbilityType.SHADOW_DASH
		dash_state.dash_speed = dash_speed
		dash_state.ability_sound = dash_sound
		dash_state.return_state_name = "Chase"
		state_machine.add_child(dash_state)

		state_machine.initial_state = NodePath("Roam")
		state_machine.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if is_blood_rushing:
		blood_rush_timer -= delta
		if blood_rush_timer <= 0.0:
			end_blood_rush()


func activate_blood_rush() -> void:
	is_blood_rushing = true
	blood_rush_timer = blood_rush_duration
	walk_speed = base_walk_speed * blood_rush_speed_multiplier
	sprint_speed = base_sprint_speed * blood_rush_speed_multiplier

	if visual_root:
		var tween = create_tween()
		tween.tween_property(visual_root, "scale", Vector3(1.2, 1.2, 1.2), 0.1)
		tween.tween_property(visual_root, "scale", Vector3.ONE, 0.15)


func end_blood_rush() -> void:
	is_blood_rushing = false
	walk_speed = base_walk_speed
	sprint_speed = base_sprint_speed
