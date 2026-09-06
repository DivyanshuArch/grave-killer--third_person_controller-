class_name ZombieAI
extends AIAgent

@export_group("Rise From Dead Settings")
@export var rise_on_spawn: bool = false
@export var rise_trigger_distance: float = 20.0
@export var rise_speed_scale: float = 0.8
@export var rise_sound: AudioStream = preload("res://assets/audio/player/land.wav")

@export_group("Combat & Surrounding Settings")
@export var attack_range: float = 1.95
@export var attack_damage: float = 7.0
@export var attack_cooldown: float = 1.05
@export var surround_radius: float = 0.75
@export var lunge_speed: float = 2.0
@export var attack_sound: AudioStream = preload("res://assets/audio/player/jump.wav")

@export_group("Enrage / Berserk Settings")
@export var enrage_health_threshold: float = 0.35 # Below 35% health
@export var enrage_speed_multiplier: float = 1.3
@export var enrage_attack_cooldown: float = 0.65
@export var enrage_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")

@export_group("Audio")
@export var footstep_sounds: Array = [
	preload("res://assets/audio/player/footstep_1.wav"),
	preload("res://assets/audio/player/footstep_2.wav"),
	preload("res://assets/audio/player/footstep_3.wav")
]

var is_enraged: bool = false
var original_walk_speed: float = 2.2
var original_sprint_speed: float = 3.6

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("zombies")
	separation_group = "zombies"
	separation_radius = 0.85
	detection_range = 14.0
	walk_speed = 2.2
	sprint_speed = 3.6
	original_walk_speed = walk_speed
	original_sprint_speed = sprint_speed
	
	spawn_roar_sound = preload("res://assets/audio/player/land.wav")
	ambient_voice_sounds = [preload("res://assets/audio/player/land.wav"), preload("res://assets/audio/vfx/hit_impact.wav")]
	voice_pitch_min = 0.55
	voice_pitch_max = 0.75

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
		chase_state.footstep_sounds = footstep_sounds
		chase_state.attack_state_name = "Attack"
		state_machine.add_child(chase_state)

		var attack_state = AIAttackState.new()
		attack_state.name = "Attack"
		attack_state.attack_type = AIAttackState.AttackType.MELEE
		attack_state.attack_range = attack_range
		attack_state.attack_damage = attack_damage
		attack_state.attack_cooldown = attack_cooldown
		attack_state.lunge_speed = lunge_speed
		attack_state.attack_sound = attack_sound
		attack_state.slash_color = Color(0.95, 0.2, 0.1)
		attack_state.return_state_name = "Chase"
		state_machine.add_child(attack_state)

		var rise_state = AISpecialState.new()
		rise_state.name = "Dormant"
		rise_state.ability_type = AISpecialState.AbilityType.DORMANT_RISE
		rise_state.rise_trigger_distance = rise_trigger_distance
		rise_state.rise_speed_scale = rise_speed_scale
		rise_state.ability_sound = rise_sound
		rise_state.return_state_name = "Chase"
		state_machine.add_child(rise_state)

		state_machine.initial_state = NodePath("Dormant") if rise_on_spawn else NodePath("Roam")
		state_machine.setup(self)


func _on_damage_taken(amount: float) -> void:
	super._on_damage_taken(amount)

	# Check Enrage trigger
	if not is_enraged and not is_dead and health_component:
		var health_pct = health_component.current_health / max(health_component.max_health, 1.0)
		if health_pct <= enrage_health_threshold:
			trigger_enrage()


func trigger_enrage() -> void:
	if is_enraged or is_dead:
		return
	is_enraged = true

	walk_speed = original_walk_speed * enrage_speed_multiplier
	sprint_speed = original_sprint_speed * enrage_speed_multiplier

	if state_machine:
		var atk_state = state_machine.get_state("Attack") as AIAttackState
		if atk_state:
			atk_state.attack_cooldown = enrage_attack_cooldown
			atk_state.lunge_speed = lunge_speed * 1.3

	if enrage_sound:
		play_sfx(enrage_sound, 1.2, 1.5)

	if visual_root:
		var tween = create_tween()
		tween.tween_property(visual_root, "scale", Vector3(1.3, 1.3, 1.3), 0.15)
		tween.tween_property(visual_root, "scale", Vector3(1.05, 1.05, 1.05), 0.15)

	if anim_player:
		anim_player.speed_scale = 1.3
