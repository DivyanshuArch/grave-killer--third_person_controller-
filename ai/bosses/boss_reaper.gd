class_name BossReaperAI
extends BossBaseAI

@export_group("Reaper Boss Attacks")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var scream_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var warp_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")

var spiral_timer: float = 0.0
var phase_glide_timer: float = 0.0
var time_alive: float = 0.0
var is_gliding: bool = false

func _ready() -> void:
	boss_name = "Morrigan, Queen of Souls"
	boss_title = "SPECTRAL BANSHEE EMPRESS"
	boss_theme_color = Color(0.2, 0.95, 0.85, 1.0)
	
	walk_speed = 3.0
	sprint_speed = 4.8
	detection_range = 34.0
	
	_ensure_state_machine()
	super._ready()
	
	if health_component:
		health_component.max_health = 420.0
		health_component.current_health = health_component.max_health


func _ensure_state_machine() -> void:
	if not state_machine:
		state_machine = AIStateMachine.new()
		state_machine.name = "StateMachine"
		add_child(state_machine)

		var roam_state = AIRoamState.new()
		roam_state.name = "Roam"
		roam_state.is_flying = true
		roam_state.hover_height = 2.0
		roam_state.bob_amplitude = 0.4
		roam_state.chase_state_name = "Chase"
		state_machine.add_child(roam_state)

		var chase_state = AIChaseState.new()
		chase_state.name = "Chase"
		chase_state.is_flying = true
		chase_state.hover_height = 2.0
		chase_state.bob_amplitude = 0.4
		chase_state.attack_range = 10.0
		chase_state.attack_state_name = "Chase"
		state_machine.add_child(chase_state)

		state_machine.initial_state = NodePath("Chase")
		state_machine.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or is_gliding:
		return

	time_alive += delta
	if not is_instance_valid(target_player):
		find_best_target()
		return

	var dist = global_position.distance_to(target_player.global_position)
	var spiral_interval = 4.5 if not is_phase_2 else 2.8
	var glide_interval = 7.5 if not is_phase_2 else 4.5

	# 1. Radial Bullet Storm
	spiral_timer += delta
	if spiral_timer >= spiral_interval and dist <= 24.0:
		spiral_timer = 0.0
		_cast_radial_tempest()

	# 2. Phantom Phase Glide Rush
	phase_glide_timer += delta
	if phase_glide_timer >= glide_interval:
		phase_glide_timer = 0.0
		_cast_phase_glide()


func _cast_radial_tempest() -> void:
	if is_dead:
		return

	if scream_sound:
		play_sfx(scream_sound, 1.2, 1.5)

	var cast_prefab = preload("res://prefabs/vfx/SpellCastVFX.tscn")
	var cast_vfx = cast_prefab.instantiate() as SpellCastVFX
	if cast_vfx:
		get_tree().root.add_child(cast_vfx)
		cast_vfx.global_position = global_position + Vector3(0, 0.8, 0)
		cast_vfx.setup(Color(0.2, 0.95, 0.85), 2.2)

	var proj_count = 16 if not is_phase_2 else 24
	var angle_offset = sin(time_alive * 3.0) * PI
	
	for i in range(proj_count):
		var ang = (float(i) / float(proj_count)) * TAU + angle_offset
		var fire_dir = Vector3(sin(ang), 0.0, cos(ang)).normalized()
		var spawn_pos = global_position + Vector3(0, 1.0, 0) + fire_dir * 1.2
		
		var proj = projectile_prefab.instantiate() as EnemyProjectile
		if proj:
			get_tree().root.add_child(proj)
			var proj_col = Color(0.2, 0.95, 0.85, 1.0) if not is_phase_2 else Color(0.3, 0.6, 1.0, 1.0)
			proj.launch(spawn_pos, fire_dir, self, 9.0 if not is_phase_2 else 14.0, proj_col)


func _cast_phase_glide() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	is_gliding = true
	if warp_sound:
		play_sfx(warp_sound, 0.8, 1.1)

	var glide_target = target_player.global_position
	var glide_dir = (glide_target - global_position).normalized()
	glide_dir.y = 0.0

	var trail_prefab = preload("res://prefabs/vfx/ShadowTrailVFX.tscn")

	# High speed ethereal pass
	var elapsed = 0.0
	while elapsed < 1.0 and not is_dead:
		velocity = glide_dir * 16.0
		move_and_slide()

		if fmod(elapsed, 0.1) < 0.025:
			var trail = trail_prefab.instantiate() as ShadowTrailVFX
			if trail:
				get_tree().root.add_child(trail)
				trail.global_position = global_position + Vector3(0, 0.8, 0)
				trail.setup(Color(0.2, 0.9, 0.85))
		
		# Deal damage if passing through player
		if is_instance_valid(target_player) and global_position.distance_to(target_player.global_position) <= 2.5:
			var dmg = 20.0 if not is_phase_2 else 30.0
			if target_player.has_method("take_damage"):
				target_player.take_damage(dmg, self)
			elif target_player.has_node("HealthComponent"):
				target_player.get_node("HealthComponent").take_damage(dmg)
			break
			
		elapsed += 0.02
		await get_tree().create_timer(0.02).timeout

	velocity = Vector3.ZERO
	is_gliding = false


func trigger_phase_2() -> void:
	super.trigger_phase_2()
	walk_speed *= 1.35
	sprint_speed *= 1.35
