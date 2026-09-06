class_name BossNecromancerAI
extends BossBaseAI

@export_group("Necromancer Attacks")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var minion_scene_skeleton: PackedScene = preload("res://ai/shooter_ai.tscn")
@export var minion_scene_zombie: PackedScene = preload("res://ai/zombie_ai.tscn")
@export var cast_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var summon_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")

var attack_timer: float = 0.0
var summon_timer: float = 0.0
var teleport_timer: float = 0.0

func _ready() -> void:
	boss_name = "Mortis, Grave Sovereign"
	boss_title = "MASTER OF THE CRYPTS"
	boss_theme_color = Color(0.75, 0.2, 0.95, 1.0)
	
	walk_speed = 2.4
	sprint_speed = 3.6
	detection_range = 30.0
	
	_ensure_state_machine()
	super._ready()
	
	if health_component:
		health_component.max_health = 450.0
		health_component.current_health = health_component.max_health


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
		chase_state.preferred_distance_max = 9.0
		chase_state.attack_range = 9.0
		chase_state.attack_state_name = "Chase" # Boss handles custom spell attacks via custom logic
		state_machine.add_child(chase_state)

		state_machine.initial_state = NodePath("Chase")
		state_machine.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead:
		return

	if not is_instance_valid(target_player):
		find_best_target()
		return

	var dist = global_position.distance_to(target_player.global_position)
	var atk_interval = 2.2 if not is_phase_2 else 1.4
	var sum_interval = 10.0 if not is_phase_2 else 6.5
	var tp_dist_trigger = 3.2

	attack_timer += delta
	if attack_timer >= atk_interval and dist < 22.0:
		attack_timer = 0.0
		_cast_shadow_barrage()

	summon_timer += delta
	if summon_timer >= sum_interval:
		summon_timer = 0.0
		_cast_summon_ritual()

	teleport_timer += delta
	if teleport_timer >= 4.0 and dist < tp_dist_trigger:
		teleport_timer = 0.0
		_cast_teleport()


func _cast_shadow_barrage() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	play_anim("holding-right-shoot", 0.1, true)
	if cast_sound:
		play_sfx(cast_sound, 0.8, 1.1)

	var cast_prefab = preload("res://prefabs/vfx/SpellCastVFX.tscn")
	var cast_vfx = cast_prefab.instantiate() as SpellCastVFX
	if cast_vfx:
		get_tree().root.add_child(cast_vfx)
		cast_vfx.global_position = global_position + Vector3(0, 0.8, 0)
		cast_vfx.setup(Color(0.75, 0.15, 0.95), 1.8)

	var proj_count = 7 if not is_phase_2 else 11
	var spread_angle = deg_to_rad(65.0) if not is_phase_2 else deg_to_rad(95.0)
	var center_dir = (target_player.global_position - global_position).normalized()
	center_dir.y = 0.0

	var base_angle = atan2(center_dir.x, center_dir.z)
	var half_spread = spread_angle * 0.5
	var angle_step = spread_angle / float(proj_count - 1)

	for i in range(proj_count):
		var ang = (base_angle - half_spread) + (i * angle_step)
		var fire_dir = Vector3(sin(ang), 0.0, cos(ang)).normalized()
		var spawn_pos = global_position + Vector3(0, 0.8, 0) + fire_dir * 0.8
		
		var proj = projectile_prefab.instantiate() as EnemyProjectile
		if proj:
			get_tree().root.add_child(proj)
			var orb_col = Color(0.7, 0.15, 0.95, 1.0) if not is_phase_2 else Color(0.95, 0.1, 0.3, 1.0)
			proj.launch(spawn_pos, fire_dir, self, 8.0 if not is_phase_2 else 12.0, orb_col)


func _cast_summon_ritual() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	play_anim("emote-no", 0.15, true)
	if summon_sound:
		play_sfx(summon_sound, 0.7, 0.9)

	var cast_prefab = preload("res://prefabs/vfx/SpellCastVFX.tscn")
	var cast_vfx = cast_prefab.instantiate() as SpellCastVFX
	if cast_vfx:
		get_tree().root.add_child(cast_vfx)
		cast_vfx.global_position = global_position + Vector3(0, 0.1, 0)
		cast_vfx.setup(Color(0.85, 0.1, 0.9), 2.5)

	var count = 3 if not is_phase_2 else 5
	for i in range(count):
		var ang = randf_range(0, TAU)
		var dist = randf_range(3.0, 6.0)
		var pos = global_position + Vector3(sin(ang) * dist, 0.3, cos(ang) * dist)
		
		var scene = minion_scene_skeleton if randf() < 0.5 else minion_scene_zombie
		var minion = scene.instantiate() as AIAgent
		if minion:
			get_parent().add_child(minion)
			minion.global_position = pos
			minion.scale = Vector3(0.85, 0.85, 0.85)
			var hc = minion.find_child("HealthComponent", true, false) as HealthComponent
			if hc:
				hc.max_health *= 0.5
				hc.current_health = hc.max_health


func _cast_teleport() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	var cast_prefab = preload("res://prefabs/vfx/SpellCastVFX.tscn")
	var cast_vfx = cast_prefab.instantiate() as SpellCastVFX
	if cast_vfx:
		get_tree().root.add_child(cast_vfx)
		cast_vfx.global_position = global_position + Vector3(0, 0.2, 0)
		cast_vfx.setup(Color(0.6, 0.1, 0.9), 1.5)

	var tween = create_tween()
	if visual_root:
		tween.tween_property(visual_root, "scale", Vector3(0.01, 2.5, 0.01), 0.15)
	await tween.finished

	if is_dead or not is_instance_valid(target_player):
		return

	var ang = randf_range(0, TAU)
	var tp_pos = target_player.global_position + Vector3(sin(ang) * 7.5, 0.3, cos(ang) * 7.5)
	global_position = tp_pos

	var in_vfx = cast_prefab.instantiate() as SpellCastVFX
	if in_vfx:
		get_tree().root.add_child(in_vfx)
		in_vfx.global_position = global_position + Vector3(0, 0.2, 0)
		in_vfx.setup(Color(0.6, 0.1, 0.9), 1.8)

	var in_tween = create_tween()
	if visual_root:
		visual_root.scale = Vector3(0.01, 0.01, 0.01)
		in_tween.tween_property(visual_root, "scale", Vector3(2.2, 2.2, 2.2), 0.2)


func trigger_phase_2() -> void:
	super.trigger_phase_2()
	walk_speed *= 1.35
	sprint_speed *= 1.35
