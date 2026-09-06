class_name BossWarlordAI
extends BossBaseAI

@export_group("Warlord Attacks")
@export var slam_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var charge_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")
@export var melee_sound: AudioStream = preload("res://assets/audio/player/jump.wav")

var slam_timer: float = 0.0
var charge_timer: float = 0.0
var melee_timer: float = 0.0
var is_charging: bool = false
var is_slamming: bool = false

func _ready() -> void:
	boss_name = "General Vane, Iron Colossus"
	boss_title = "WARLORD OF THE BLOOD ARENA"
	boss_theme_color = Color(1.0, 0.45, 0.1, 1.0)
	
	walk_speed = 3.2
	sprint_speed = 5.2
	detection_range = 32.0
	
	_ensure_state_machine()
	super._ready()
	
	if health_component:
		health_component.max_health = 600.0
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
		chase_state.attack_range = 3.0
		chase_state.attack_state_name = "Chase"
		state_machine.add_child(chase_state)

		state_machine.initial_state = NodePath("Chase")
		state_machine.setup(self)


func _process(delta: float) -> void:
	super._process(delta)
	if is_dead or is_charging or is_slamming:
		return

	if not is_instance_valid(target_player):
		find_best_target()
		return

	var dist = global_position.distance_to(target_player.global_position)
	var slam_interval = 8.0 if not is_phase_2 else 5.0
	var charge_interval = 6.5 if not is_phase_2 else 4.0

	# 1. Close range Cleaving Slash
	melee_timer += delta
	if melee_timer >= (1.2 if not is_phase_2 else 0.7) and dist <= 3.4:
		melee_timer = 0.0
		_execute_cleave()

	# 2. Bulldozer Charge
	charge_timer += delta
	if charge_timer >= charge_interval and dist >= 6.0 and dist <= 22.0:
		charge_timer = 0.0
		_execute_charge()

	# 3. Ground Slam Shockwave
	slam_timer += delta
	if slam_timer >= slam_interval and dist <= 14.0:
		slam_timer = 0.0
		_execute_ground_slam()


func _execute_cleave() -> void:
	play_anim("attack-melee-right", 0.05, true)
	if melee_sound:
		play_sfx(melee_sound, 0.7, 0.9)
		
	# Forward lunge
	var dir = -global_transform.basis.z.normalized()
	if is_instance_valid(target_player):
		var t_dir = (target_player.global_position - global_position).normalized()
		t_dir.y = 0.0
		if t_dir.length_squared() > 0.01:
			dir = t_dir
		velocity = dir * 6.0

	var slash_prefab = preload("res://prefabs/vfx/EnemySlashVFX.tscn")
	var slash = slash_prefab.instantiate() as EnemySlashVFX
	if slash:
		get_tree().root.add_child(slash)
		slash.global_position = global_position + Vector3(0, 0.8, 0) + dir * 1.4
		if dir != Vector3.ZERO:
			slash.look_at(slash.global_position + dir, Vector3.UP)
		slash.setup(Color(1.0, 0.45, 0.1), 2.2)

	await get_tree().create_timer(0.25).timeout
	if is_dead or not is_instance_valid(target_player):
		return

	var dist = global_position.distance_to(target_player.global_position)
	if dist <= 3.8:
		var dmg = 22.0 if not is_phase_2 else 32.0
		if target_player.has_method("take_damage"):
			target_player.take_damage(dmg, self)
		elif target_player.has_node("HealthComponent"):
			target_player.get_node("HealthComponent").take_damage(dmg)


func _execute_charge() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	is_charging = true
	play_anim("sprint", 0.1, true)
	if charge_sound:
		play_sfx(charge_sound, 0.7, 0.9)

	var target_pos = target_player.global_position
	var charge_dir = (target_pos - global_position).normalized()
	charge_dir.y = 0.0
	
	var charge_speed = 14.0 if not is_phase_2 else 18.0
	var elapsed = 0.0

	var trail_prefab = preload("res://prefabs/vfx/ShadowTrailVFX.tscn")

	while elapsed < 1.2 and not is_dead:
		velocity = charge_dir * charge_speed
		move_and_slide()

		if fmod(elapsed, 0.12) < 0.025:
			var trail = trail_prefab.instantiate() as ShadowTrailVFX
			if trail:
				get_tree().root.add_child(trail)
				trail.global_position = global_position + Vector3(0, 0.5, 0)
				trail.setup(Color(1.0, 0.4, 0.1))
		
		# Check impact with player
		if is_instance_valid(target_player) and global_position.distance_to(target_player.global_position) <= 2.2:
			var dmg = 28.0 if not is_phase_2 else 40.0
			if target_player.has_method("take_damage"):
				target_player.take_damage(dmg, self)
			elif target_player.has_node("HealthComponent"):
				target_player.get_node("HealthComponent").take_damage(dmg)
			break
			
		elapsed += 0.02
		await get_tree().create_timer(0.02).timeout

	velocity = Vector3.ZERO
	is_charging = false


func _execute_ground_slam() -> void:
	if is_dead or not is_instance_valid(target_player):
		return

	is_slamming = true
	play_anim("jump", 0.1, true)
	
	# Leap up
	velocity.y = 8.0
	await get_tree().create_timer(0.45).timeout
	
	if is_dead:
		is_slamming = false
		return

	# Slam down
	velocity.y = -18.0
	while not is_on_floor() and not is_dead:
		move_and_slide()
		await get_tree().create_timer(0.02).timeout

	if slam_sound:
		play_sfx(slam_sound, 0.6, 0.8)

	var slam_radius = 7.5 if not is_phase_2 else 10.5

	# Spawn Shockwave VFX
	var slam_vfx_prefab = preload("res://prefabs/vfx/GroundSlamVFX.tscn")
	var slam_vfx = slam_vfx_prefab.instantiate() as GroundSlamVFX
	if slam_vfx:
		get_tree().root.add_child(slam_vfx)
		slam_vfx.global_position = global_position + Vector3(0, 0.1, 0)
		slam_vfx.setup(Color(1.0, 0.45, 0.1), slam_radius)

	# Radial Shockwave damage
	var p_pos = target_player.global_position if is_instance_valid(target_player) else global_position
	var d = global_position.distance_to(p_pos)
	if d <= slam_radius:
		var dmg = (1.0 - (d / slam_radius)) * (35.0 if not is_phase_2 else 50.0)
		if is_instance_valid(target_player):
			if target_player.has_method("take_damage"):
				target_player.take_damage(maxf(12.0, dmg), self)
			elif target_player.has_node("HealthComponent"):
				target_player.get_node("HealthComponent").take_damage(maxf(12.0, dmg))

	# Squash tween
	if visual_root:
		var tw = create_tween()
		tw.tween_property(visual_root, "scale", Vector3(3.0, 1.4, 3.0), 0.08)
		tw.tween_property(visual_root, "scale", Vector3(2.4, 2.4, 2.4), 0.18)

	is_slamming = false


func trigger_phase_2() -> void:
	super.trigger_phase_2()
	walk_speed *= 1.4
	sprint_speed *= 1.4
