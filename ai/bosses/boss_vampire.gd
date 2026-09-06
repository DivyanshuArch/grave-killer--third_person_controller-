class_name BossVampireAI
extends BossBaseAI

@export_group("Vampire Boss Attacks")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var bite_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var warp_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")

var attack_timer: float = 0.0
var bat_wave_timer: float = 0.0
var teleport_strike_timer: float = 0.0
var is_teleport_striking: bool = false

func _ready() -> void:
	boss_name = "Count Vladimir, Blood Lord"
	boss_title = "PROGENITOR OF THE SANGUINE NIGHT"
	boss_theme_color = Color(1.0, 0.1, 0.25, 1.0)
	
	walk_speed = 3.6
	sprint_speed = 6.2
	detection_range = 30.0
	
	_ensure_state_machine()
	super._ready()
	
	if health_component:
		health_component.max_health = 480.0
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
		chase_state.attack_range = 2.5
		chase_state.attack_state_name = "Chase"
		state_machine.add_child(chase_state)

		state_machine.initial_state = NodePath("Chase")
		state_machine.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or is_teleport_striking:
		return

	if not is_instance_valid(target_player):
		find_best_target()
		return

	var dist = global_position.distance_to(target_player.global_position)
	var bat_interval = 4.0 if not is_phase_2 else 2.5
	var tp_interval = 7.0 if not is_phase_2 else 4.2

	# 1. Close range melee bite
	attack_timer += delta
	if attack_timer >= (1.0 if not is_phase_2 else 0.6) and dist <= 3.0:
		attack_timer = 0.0
		_execute_melee_bite()

	# 2. Crimson Bat Wave
	bat_wave_timer += delta
	if bat_wave_timer >= bat_interval and dist <= 20.0:
		bat_wave_timer = 0.0
		_execute_bat_wave()

	# 3. Shadow Mist Backstab Teleport
	teleport_strike_timer += delta
	if teleport_strike_timer >= tp_interval and dist >= 5.0:
		teleport_strike_timer = 0.0
		_execute_teleport_strike()


func _execute_melee_bite() -> void:
	play_anim("attack-melee-right", 0.05, true)
	if bite_sound:
		play_sfx(bite_sound, 1.1, 1.3)

	var slash_prefab = preload("res://prefabs/vfx/EnemySlashVFX.tscn")
	var slash = slash_prefab.instantiate() as EnemySlashVFX
	if slash:
		get_tree().root.add_child(slash)
		var fwd = -global_transform.basis.z.normalized()
		slash.global_position = global_position + Vector3(0, 0.7, 0) + fwd * 1.0
		if fwd != Vector3.ZERO:
			slash.look_at(slash.global_position + fwd, Vector3.UP)
		slash.setup(Color(1.0, 0.05, 0.25), 1.9)

	await get_tree().create_timer(0.2).timeout
	if is_dead or not is_instance_valid(target_player):
		return

	var dist = global_position.distance_to(target_player.global_position)
	if dist <= 3.4:
		var dmg = 18.0 if not is_phase_2 else 26.0
		if target_player.has_method("take_damage"):
			target_player.take_damage(dmg, self)
		elif target_player.has_node("HealthComponent"):
			target_player.get_node("HealthComponent").take_damage(dmg)
		
		# Lifesteal
		if health_component:
			health_component.heal(dmg * 0.5)


func _execute_bat_wave() -> void:
	play_anim("holding-both-shoot", 0.08, true)
	if warp_sound:
		play_sfx(warp_sound, 0.9, 1.2)

	var cast_prefab = preload("res://prefabs/vfx/SpellCastVFX.tscn")
	var cast_vfx = cast_prefab.instantiate() as SpellCastVFX
	if cast_vfx:
		get_tree().root.add_child(cast_vfx)
		cast_vfx.global_position = global_position + Vector3(0, 0.7, 0)
		cast_vfx.setup(Color(1.0, 0.1, 0.2), 1.7)

	var proj_count = 8 if not is_phase_2 else 12
	var spread_angle = deg_to_rad(80.0)
	var center_dir = (target_player.global_position - global_position).normalized()
	center_dir.y = 0.0

	var base_angle = atan2(center_dir.x, center_dir.z)
	var half_spread = spread_angle * 0.5
	var angle_step = spread_angle / float(proj_count - 1)

	for i in range(proj_count):
		var ang = (base_angle - half_spread) + (i * angle_step)
		var fire_dir = Vector3(sin(ang), 0.0, cos(ang)).normalized()
		var spawn_pos = global_position + Vector3(0, 0.7, 0) + fire_dir * 0.8
		
		var proj = projectile_prefab.instantiate() as EnemyProjectile
		if proj:
			get_tree().root.add_child(proj)
			proj.launch(spawn_pos, fire_dir, self, 10.0 if not is_phase_2 else 15.0, Color(1.0, 0.1, 0.2, 1.0))


func _execute_teleport_strike() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	is_teleport_striking = true
	if warp_sound:
		play_sfx(warp_sound, 1.2, 1.5)

	# Fade out
	var tween = create_tween()
	if visual_root:
		tween.tween_property(visual_root, "scale", Vector3(0.01, 2.5, 0.01), 0.12)
	await tween.finished

	if is_dead or not is_instance_valid(target_player):
		is_teleport_striking = false
		return

	# Reappear right behind the player!
	var p_forward = -target_player.global_transform.basis.z.normalized()
	var strike_pos = target_player.global_position - p_forward * 1.8
	strike_pos.y = target_player.global_position.y
	global_position = strike_pos
	face_target(target_player.global_position, 1.0, 100.0)

	var trail_prefab = preload("res://prefabs/vfx/ShadowTrailVFX.tscn")
	var trail = trail_prefab.instantiate() as ShadowTrailVFX
	if trail:
		get_tree().root.add_child(trail)
		trail.global_position = strike_pos + Vector3(0, 0.5, 0)
		trail.setup(Color(0.9, 0.05, 0.2))

	# Reappear
	var in_tw = create_tween()
	if visual_root:
		visual_root.scale = Vector3(0.01, 0.01, 0.01)
		in_tw.tween_property(visual_root, "scale", Vector3(2.1, 2.1, 2.1), 0.12)
	await in_tw.finished

	# Strike combo!
	_execute_melee_bite()
	await get_tree().create_timer(0.3).timeout
	if not is_dead and is_instance_valid(target_player):
		_execute_melee_bite()

	is_teleport_striking = false


func trigger_phase_2() -> void:
	super.trigger_phase_2()
	walk_speed *= 1.45
	sprint_speed *= 1.45
