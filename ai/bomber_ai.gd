class_name BomberAI
extends AIAgent

@export_group("Bomber Stats")
@export var explosion_damage: float = 35.0
@export var explosion_radius: float = 4.8
@export var fuse_duration: float = 0.55
@export var trigger_distance: float = 2.0
@export var explosion_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var beep_sound: AudioStream = preload("res://assets/audio/weapons/empty_click.wav")

var is_exploding: bool = false
var has_detonated: bool = false
var red_light: OmniLight3D = null

func _ready() -> void:
	add_to_group("enemy")
	add_to_group("bombers")
	separation_group = "bombers"
	detection_range = 25.0
	walk_speed = 3.6
	sprint_speed = 5.8
	base_xp_value = 2
	
	spawn_roar_sound = beep_sound
	ambient_voice_sounds = [beep_sound]
	voice_pitch_min = 1.6
	voice_pitch_max = 2.0
	ambient_voice_interval_min = 1.8
	ambient_voice_interval_max = 3.2

	# Warning light
	red_light = OmniLight3D.new()
	red_light.light_color = Color(1.0, 0.1, 0.1)
	red_light.light_energy = 1.5
	red_light.omni_range = 3.0
	add_child(red_light)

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
		chase_state.attack_range = trigger_distance
		chase_state.attack_state_name = "Chase"
		state_machine.add_child(chase_state)

		state_machine.initial_state = NodePath("Chase")
		state_machine.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or is_exploding or has_detonated:
		return

	if not is_instance_valid(target_player):
		find_best_target()
		return

	var dist = global_position.distance_to(target_player.global_position)
	if dist <= trigger_distance:
		_start_fuse()


func _start_fuse() -> void:
	if is_exploding or has_detonated:
		return
	is_exploding = true
	
	if beep_sound:
		play_sfx(beep_sound, 1.4, 1.8)

	# Flashing red and inflate tween
	if visual_root:
		var tw = create_tween()
		tw.tween_property(visual_root, "scale", Vector3(1.4, 1.4, 1.4), fuse_duration)
		
	if red_light:
		var ltw = create_tween().set_loops(4)
		ltw.tween_property(red_light, "light_energy", 6.0, 0.08)
		ltw.tween_property(red_light, "light_energy", 0.5, 0.08)

	await get_tree().create_timer(fuse_duration).timeout
	_detonate()


func _detonate() -> void:
	if has_detonated:
		return
	has_detonated = true
	is_dead = true

	if explosion_sound:
		play_sfx(explosion_sound, 0.9, 1.1)

	# Deal damage to player & nearby entities
	var players = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies")
	for p in players:
		if is_instance_valid(p) and p is Node3D:
			var d = global_position.distance_to(p.global_position)
			if d <= explosion_radius:
				var falloff = 1.0 - (d / explosion_radius)
				var dmg = explosion_damage * maxf(0.25, falloff)
				if p.has_method("take_damage"):
					p.take_damage(dmg, self)
				elif p.has_node("HealthComponent"):
					p.get_node("HealthComponent").take_damage(dmg)

	# Spawn explosion particles
	if blood_vfx_prefab:
		var burst = blood_vfx_prefab.instantiate() as Node3D
		if burst:
			get_tree().root.add_child(burst)
			burst.global_position = global_position + Vector3(0, 0.4, 0)
			if burst.has_method("trigger"):
				burst.trigger(burst.global_position, Vector3.UP)

	# Despawn immediately
	queue_free()


func _on_died() -> void:
	if not has_detonated:
		_detonate()
	else:
		super._on_died()
