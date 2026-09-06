extends CharacterBody3D

@export_group("Movement & Physics")
@export var walk_speed: float = 5.0
@export var sprint_speed: float = 8.5
@export var jump_velocity: float = 4.5
@export var acceleration: float = 20.0
@export var friction: float = 15.0
@export var mouse_sensitivity: float = 0.003
@export var rotation_speed: float = 14.0
@export var gravity: float = 9.8

@export_group("Audio & SFX")
@export var footstep_sounds: Array[AudioStream] = [
	preload("res://assets/audio/player/footstep_1.wav"),
	preload("res://assets/audio/player/footstep_2.wav"),
	preload("res://assets/audio/player/footstep_3.wav")
]
@export var jump_sound: AudioStream = preload("res://assets/audio/player/jump.wav")
@export var land_sound: AudioStream = preload("res://assets/audio/player/land.wav")
@export var hurt_sound: AudioStream = preload("res://assets/audio/vfx/hit_impact.wav")
@export var step_distance: float = 2.4

@export_group("Camera Controls & Inversion")
@export var invert_mouse_x: bool = false
@export var invert_mouse_y: bool = false
@export var lock_normal_pitch_when_not_shooting: bool = true

@export_group("Camera Transforms & Aim Offsets")
@export var normal_cam_offset: Vector3 = Vector3(0.0, 2.0, 2.3)
@export var normal_cam_pitch_deg: float = -20.0
@export var aim_cam_offset: Vector3 = Vector3(0.55, 1.05, 1.25)
@export var default_fov: float = 75.0
@export var aim_fov: float = 52.0
@export var sprint_fov: float = 85.0
@export var fov_transition_speed: float = 12.0
@export var min_pitch_deg: float = -65.0
@export var max_pitch_deg: float = 65.0
@export var max_torso_pitch_deg: float = 55.0

@export_group("Camera Juice & Impact Shake")
@export var bob_walk_speed: float = 10.0
@export var bob_walk_amount: float = 0.03
@export var bob_sprint_speed: float = 15.0
@export var bob_sprint_amount: float = 0.06
@export var trauma_reduction_rate: float = 2.2
@export var max_shake_offset: float = 0.35
@export var max_shake_roll: float = 0.08
@export var jump_trauma: float = 0.2

@export_group("Camera Collision & Anti-Clipping")
@export var enable_camera_collision: bool = true
@export_flags_3d_physics var camera_collision_mask: int = 1
@export var camera_collision_radius: float = 0.18
@export var camera_collision_margin: float = 0.12
@export var camera_recovery_speed: float = 14.0
@export var min_camera_distance: float = 0.25
@export var focal_point_height: float = 0.95

@export_group("Heal Ability")
@export var heal_amount: float = 45.0
@export var heal_cooldown: float = 16.0
var heal_cooldown_timer: float = 0.0

@export_group("Downed & Revive")
@export var world_progress_bar_prefab: PackedScene = preload("res://prefabs/ui/WorldProgressBar3D.tscn")
@export var max_bleedout_time: float = 20.0

@onready var visual_mesh: Node3D = $"character-keeper2"
@onready var anim_player: AnimationPlayer = $"character-keeper2/AnimationPlayer"
@onready var torso: MeshInstance3D = $"character-keeper2".find_child("torso", true, false) as MeshInstance3D
@onready var camera_rig: Node3D = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var health_component: HealthComponent = $HealthComponent if has_node("HealthComponent") else null
@onready var weapon_manager: WeaponManager = $WeaponManager if has_node("WeaponManager") else null
@onready var health_bar: ProgressBar = $HealthUI/Control/HealthBar if has_node("HealthUI/Control/HealthBar") else null
@onready var weapon_wheel: WeaponWheel = find_child("WeaponWheel", true, false) as WeaponWheel
@onready var hurt_audio_player: AudioStreamPlayer = $HurtAudioPlayer if has_node("HurtAudioPlayer") else null
@onready var damage_flash_rect: ColorRect = $HealthUI/Control/DamageFlash if has_node("HealthUI/Control/DamageFlash") else null
@onready var low_health_vignette: ColorRect = $HealthUI/Control/LowHealthVignette if has_node("HealthUI/Control/LowHealthVignette") else null
@onready var hit_indicator_container: Control = $HealthUI/Control/HitIndicatorContainer if has_node("HealthUI/Control/HitIndicatorContainer") else null

var upgrade_manager: UpgradeManager = null

var damage_flash_tween: Tween = null
var mesh_flash_tween: Tween = null
var health_shake_tween: Tween = null

var bleedout_bar_3d: WorldProgressBar3D
var downed_bleedout_timer: float = 20.0
var is_being_revived: bool = false
var is_dead: bool = false
var is_downed: bool = false
var is_aiming: bool = false
var is_shooting: bool = false
var is_in_vehicle: bool = false
var active_vehicle: Node3D = null
var was_on_floor: bool = true
var previous_y_velocity: float = 0.0

# Camera Angles & Offsets
var cam_pitch: float = 0.0
var current_cam_offset: Vector3 = Vector3.ZERO
var target_cam_offset: Vector3 = Vector3.ZERO
var current_torso_pitch: float = 0.0

# Camera Collision State
var camera_sphere_shape: SphereShape3D
var camera_exclude_rids: Array[RID] = []
var current_collision_fraction: float = 1.0

# Camera Shake & Bob Internals
var trauma: float = 0.0
var bob_time: float = 0.0
var noise: FastNoiseLite = FastNoiseLite.new()
var noise_sample: float = 0.0

# Footstep Tracking
var distance_traveled: float = 0.0
var footstep_player: AudioStreamPlayer3D
var movement_sfx_player: AudioStreamPlayer3D

# AnimationTree & State Machine Playbacks
var anim_tree: AnimationTree
var playback_loco: AnimationNodeStateMachinePlayback
var playback_upper: AnimationNodeStateMachinePlayback
var upper_blend_weight: float = 0.0
var shoot_recoil_timer: float = 0.0

func _ready() -> void:
	floor_max_angle = deg_to_rad(65.0)
	floor_snap_length = 0.4
	floor_constant_speed = true
	floor_stop_on_slope = true

	# Ensure UpgradeManager is present
	if not upgrade_manager:
		if has_node("UpgradeManager"):
			upgrade_manager = $UpgradeManager
		else:
			upgrade_manager = UpgradeManager.new()
			upgrade_manager.name = "UpgradeManager"
			add_child(upgrade_manager)

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera_rig.top_level = true
	current_cam_offset = normal_cam_offset
	camera.position = normal_cam_offset
	camera.rotation.x = deg_to_rad(normal_cam_pitch_deg)
	camera.rotation.y = 0.0
	camera.rotation.z = 0.0
	camera.fov = default_fov
	cam_pitch = deg_to_rad(normal_cam_pitch_deg)

	# Audio Players Setup
	footstep_player = AudioStreamPlayer3D.new()
	footstep_player.name = "FootstepPlayer3D"
	footstep_player.max_distance = 25.0
	footstep_player.unit_size = 5.0
	add_child(footstep_player)

	movement_sfx_player = AudioStreamPlayer3D.new()
	movement_sfx_player.name = "MovementSFXPlayer3D"
	movement_sfx_player.max_distance = 35.0
	movement_sfx_player.unit_size = 8.0
	add_child(movement_sfx_player)

	# FastNoiseLite configuration for screen shake
	noise.seed = randi()
	noise.frequency = 0.5
	noise.fractal_octaves = 2

	add_to_group("player")

	if health_component:
		health_component.died.connect(die)
		health_component.health_changed.connect(_on_health_changed)
		if health_bar:
			health_bar.max_value = health_component.max_health
			health_bar.value = health_component.current_health

	if weapon_manager:
		if not weapon_manager.camera:
			weapon_manager.camera = camera
		weapon_manager.weapon_fired.connect(_on_weapon_fired)

	if not weapon_wheel:
		weapon_wheel = find_child("WeaponWheel", true, false) as WeaponWheel

	if not torso:
		torso = visual_mesh.find_child("torso", true, false) as MeshInstance3D

	if world_progress_bar_prefab:
		bleedout_bar_3d = world_progress_bar_prefab.instantiate() as WorldProgressBar3D
		if bleedout_bar_3d:
			add_child(bleedout_bar_3d)
			bleedout_bar_3d.position = Vector3(0, 1.25, 0)
			bleedout_bar_3d.hide_bar()

	# Initialize Camera Collision Shape & Exclusions
	camera_sphere_shape = SphereShape3D.new()
	camera_sphere_shape.radius = camera_collision_radius
	camera_exclude_rids.append(get_rid())
	var hitbox = find_child("HitboxComponent", true, false) as Area3D
	if hitbox:
		camera_exclude_rids.append(hitbox.get_rid())

	setup_animation_tree()


func setup_animation_tree() -> void:
	if not anim_player:
		return

	anim_tree = AnimationTree.new()
	anim_tree.name = "PlayerAnimationTree"

	var blend_tree := AnimationNodeBlendTree.new()

	# 1. Base Locomotion StateMachine (idle, walk, sprint, jump, fall)
	var sm_loco := AnimationNodeStateMachine.new()
	var states: Array[String] = ["idle", "walk", "sprint", "jump", "fall"]
	
	for s_name in states:
		var node_anim := AnimationNodeAnimation.new()
		node_anim.animation = StringName(s_name)
		sm_loco.add_node(s_name, node_anim)

	# Connect seamless transitions between all locomotion states
	for from_state in states:
		for to_state in states:
			if from_state != to_state:
				var trans := AnimationNodeStateMachineTransition.new()
				trans.xfade_time = 0.2
				trans.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
				sm_loco.add_transition(from_state, to_state, trans)

	blend_tree.add_node("locomotion", sm_loco)

	# 2. Upper Body Action StateMachine (aim vs shoot)
	var sm_upper := AnimationNodeStateMachine.new()
	var n_aim := AnimationNodeAnimation.new()
	n_aim.animation = &"holding-right"
	var n_shoot := AnimationNodeAnimation.new()
	n_shoot.animation = &"holding-right-shoot"

	sm_upper.add_node("aim", n_aim)
	sm_upper.add_node("shoot", n_shoot)

	var t_aim_shoot := AnimationNodeStateMachineTransition.new()
	t_aim_shoot.xfade_time = 0.05
	t_aim_shoot.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
	sm_upper.add_transition("aim", "shoot", t_aim_shoot)

	var t_shoot_aim := AnimationNodeStateMachineTransition.new()
	t_shoot_aim.xfade_time = 0.08
	t_shoot_aim.switch_mode = AnimationNodeStateMachineTransition.SWITCH_MODE_IMMEDIATE
	sm_upper.add_transition("shoot", "aim", t_shoot_aim)

	blend_tree.add_node("upper_action", sm_upper)

	# 3. Layered Upper Body Blend2 (Upper Body Only)
	var upper_blend := AnimationNodeBlend2.new()
	upper_blend.filter_enabled = true
	upper_blend.set_filter_path(NodePath("character-keeper/root/torso/arm-right"), true)
	upper_blend.set_filter_path(NodePath("character-keeper/root/torso/arm-left"), true)
	upper_blend.set_filter_path(NodePath("character-keeper/root/torso/head"), true)

	blend_tree.add_node("upper_blend", upper_blend)
	blend_tree.connect_node("upper_blend", 0, "locomotion")
	blend_tree.connect_node("upper_blend", 1, "upper_action")

	# 4. Death Transition
	var sm_death := AnimationNodeBlend2.new()
	var n_die := AnimationNodeAnimation.new()
	n_die.animation = &"die"
	blend_tree.add_node("node_die", n_die)
	blend_tree.add_node("death_blend", sm_death)

	blend_tree.connect_node("death_blend", 0, "upper_blend")
	blend_tree.connect_node("death_blend", 1, "node_die")

	# Connect to final output
	blend_tree.connect_node("output", 0, "death_blend")

	visual_mesh.add_child(anim_tree)
	anim_tree.anim_player = anim_tree.get_path_to(anim_player)
	anim_tree.root_node = anim_player.root_node
	anim_tree.tree_root = blend_tree
	anim_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	anim_tree.active = true

	playback_loco = anim_tree.get("parameters/locomotion/playback") as AnimationNodeStateMachinePlayback
	playback_upper = anim_tree.get("parameters/upper_action/playback") as AnimationNodeStateMachinePlayback


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return

	# Handle 2-axis mouse & touchscreen drag motion for camera when weapon wheel is NOT open
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if weapon_wheel and weapon_wheel.is_open:
			return

		var x_dir: float = 1.0 if invert_mouse_x else -1.0
		var y_dir: float = -1.0 if invert_mouse_y else 1.0

		# Horizontal Yaw on Rig (always active)
		camera_rig.rotate_y(x_dir * event.relative.x * mouse_sensitivity)

		# Vertical Pitch on Camera
		if is_aiming or is_shooting or shoot_recoil_timer > 0.0 or not lock_normal_pitch_when_not_shooting:
			cam_pitch = clampf(cam_pitch + y_dir * event.relative.y * mouse_sensitivity, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))

	# Click to recapture mouse when weapon wheel is closed
	if event is InputEventMouseButton and event.pressed:
		if (not weapon_wheel or not weapon_wheel.is_open) and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event.is_action_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		add_trauma(jump_trauma)

		# Play Jump SFX
		if jump_sound and movement_sfx_player:
			movement_sfx_player.stream = jump_sound
			movement_sfx_player.pitch_scale = randf_range(0.95, 1.05)
			movement_sfx_player.play()

	if event.is_action_pressed("reload") and weapon_manager:
		weapon_manager.start_reload()

	if event.is_action_pressed("next_weapon") and weapon_manager:
		weapon_manager.switch_next()
	elif event.is_action_pressed("prev_weapon") and weapon_manager:
		weapon_manager.switch_prev()

	if weapon_manager:
		if event.is_action_pressed("weapon_1"):
			weapon_manager.equip_weapon(0)
		elif event.is_action_pressed("weapon_2"):
			weapon_manager.equip_weapon(1)
		elif event.is_action_pressed("weapon_3"):
			weapon_manager.equip_weapon(2)
		elif event.is_action_pressed("weapon_4"):
			weapon_manager.equip_weapon(3)
		elif event.is_action_pressed("weapon_5"):
			weapon_manager.equip_weapon(4)

	# Heal Ability Input [Q] or [V]
	if (event.is_action_pressed("heal_ability") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_V or event.keycode == KEY_V))):
		use_heal_ability()

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _physics_process(delta: float) -> void:
	if heal_cooldown_timer > 0.0:
		heal_cooldown_timer = maxf(0.0, heal_cooldown_timer - delta)

	# In vehicle: Sync position directly with vehicle and follow
	if is_in_vehicle and is_instance_valid(active_vehicle):
		global_position = active_vehicle.global_position
		camera_rig.global_position = active_vehicle.global_position + Vector3(0, 0.5, 0)
		return

	# Camera Rig follows player position smoothly
	var target_pos: Vector3 = global_position
	camera_rig.global_position.x = target_pos.x
	camera_rig.global_position.z = target_pos.z
	camera_rig.global_position.y = lerpf(camera_rig.global_position.y, target_pos.y, 16.0 * delta)

	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 15.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 15.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		return

	if is_downed:
		velocity.x = move_toward(velocity.x, 0.0, 15.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 15.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()

		if not is_being_revived:
			downed_bleedout_timer -= delta
			if bleedout_bar_3d:
				bleedout_bar_3d.update_status(downed_bleedout_timer, max_bleedout_time, "DOWNED - BLEEDING OUT (%ds)" % max(int(downed_bleedout_timer), 0), false)
			if downed_bleedout_timer <= 0.0:
				permadeath()
		return

	# Landing Impact & SFX Calculation
	if not was_on_floor and is_on_floor():
		var impact_speed: float = abs(previous_y_velocity)
		var landing_trauma: float = clampf(float(remap(impact_speed, 2.0, 15.0, 0.15, 0.8)), 0.1, 0.8)
		add_trauma(landing_trauma)

		if land_sound and movement_sfx_player and impact_speed > 2.5:
			movement_sfx_player.stream = land_sound
			movement_sfx_player.pitch_scale = randf_range(0.9, 1.1)
			movement_sfx_player.play()

	was_on_floor = is_on_floor()
	previous_y_velocity = velocity.y

	# Aim and Shoot Input
	is_aiming = Input.is_action_pressed("aim")
	is_shooting = Input.is_action_pressed("shoot")

	if weapon_manager and not (weapon_wheel and weapon_wheel.is_open):
		weapon_manager.handle_shoot_input()

	if not is_on_floor():
		velocity.y -= gravity * delta

	# Camera-relative Direction
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var cam_basis: Basis = camera_rig.global_transform.basis
	var forward: Vector3 = Vector3(cam_basis.z.x, 0.0, cam_basis.z.z).normalized()
	var right: Vector3 = Vector3(cam_basis.x.x, 0.0, cam_basis.x.z).normalized()
	var move_direction: Vector3 = (right * input_dir.x + forward * input_dir.y).normalized()

	# Mesh Horizontal Orientation (When aiming/shooting, mesh faces camera direction; otherwise faces movement)
	if is_aiming or is_shooting or shoot_recoil_timer > 0.0:
		var cam_forward: Vector3 = -camera_rig.global_transform.basis.z
		var cam_angle: float = atan2(cam_forward.x, cam_forward.z)
		visual_mesh.rotation.y = lerp_angle(visual_mesh.rotation.y, cam_angle, rotation_speed * 2.0 * delta)
	elif move_direction != Vector3.ZERO:
		var target_angle: float = atan2(move_direction.x, move_direction.z)
		visual_mesh.rotation.y = lerp_angle(visual_mesh.rotation.y, target_angle, rotation_speed * delta)

	# Movement & Velocity
	var is_sprinting: bool = Input.is_action_pressed("sprint") and not is_aiming
	var target_speed: float = sprint_speed if is_sprinting else walk_speed

	if move_direction != Vector3.ZERO:
		velocity.x = move_toward(velocity.x, move_direction.x * target_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, move_direction.z * target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	move_and_slide()

	# Footsteps Audio Cadence
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horizontal_speed > 0.5:
		distance_traveled += horizontal_speed * delta
		var current_step_dist = step_distance * (0.85 if is_sprinting else 1.0)
		if distance_traveled >= current_step_dist:
			distance_traveled = 0.0
			play_footstep_sound()
	else:
		distance_traveled = 0.0

	# Update animation tree states
	update_animation_tree(delta, move_direction, is_sprinting)
	process_camera_juice(delta, move_direction, is_sprinting)


func play_footstep_sound() -> void:
	if footstep_sounds.is_empty() or not footstep_player:
		return
	var rand_snd: AudioStream = footstep_sounds.pick_random()
	if rand_snd:
		footstep_player.stream = rand_snd
		footstep_player.pitch_scale = randf_range(0.92, 1.08)
		footstep_player.play()


func _process(delta: float) -> void:
	# Rotate torso in X axis directly according to camera look pitch (Up/Down)
	update_torso_pitch(delta)
	update_low_health_vignette(delta)


func update_torso_pitch(delta: float) -> void:
	if not torso:
		return

	var max_pitch_rad: float = deg_to_rad(max_torso_pitch_deg)
	var target_pitch: float = 0.0

	# When aiming or shooting, pitch torso on X axis matching camera pitch
	if is_aiming or is_shooting or shoot_recoil_timer > 0.0:
		target_pitch = clampf(cam_pitch, -max_pitch_rad, max_pitch_rad)
	else:
		target_pitch = 0.0

	current_torso_pitch = lerp_angle(current_torso_pitch, target_pitch, 20.0 * delta)
	torso.rotation.x -= current_torso_pitch


func update_animation_tree(delta: float, direction: Vector3, is_sprinting: bool) -> void:
	if not anim_tree or not anim_tree.active:
		return

	if is_dead:
		anim_tree.set("parameters/death_blend/blend_amount", 1.0)
		return
	else:
		anim_tree.set("parameters/death_blend/blend_amount", 0.0)

	# 1. Base Locomotion State
	if playback_loco:
		if not is_on_floor():
			if velocity.y > 0.0:
				playback_loco.travel("jump")
			else:
				playback_loco.travel("fall")
		elif direction != Vector3.ZERO:
			if is_sprinting:
				playback_loco.travel("sprint")
			else:
				playback_loco.travel("walk")
		else:
			playback_loco.travel("idle")

	# 2. Upper Body Action (Aim pose vs Shoot recoil)
	if playback_upper:
		if shoot_recoil_timer > 0.0:
			shoot_recoil_timer -= delta
			playback_upper.travel("shoot")
		else:
			playback_upper.travel("aim")

	# 3. Layered Upper Body Blend (Upper Body Only)
	var target_blend: float = 1.0 if (is_aiming or is_shooting or shoot_recoil_timer > 0.0) else 0.0
	upper_blend_weight = lerpf(upper_blend_weight, target_blend, 14.0 * delta)
	anim_tree.set("parameters/upper_blend/blend_amount", upper_blend_weight)


func process_camera_juice(delta: float, move_dir: Vector3, is_sprinting: bool) -> void:
	# 1. Dynamic FOV, Position Offset and Rotation X
	var target_fov: float = default_fov
	target_cam_offset = normal_cam_offset
	var target_pitch: float = cam_pitch

	if is_aiming:
		target_fov = aim_fov
		target_cam_offset = aim_cam_offset
		target_pitch = cam_pitch
	elif is_shooting or shoot_recoil_timer > 0.0:
		target_pitch = cam_pitch
		target_fov = default_fov
	else:
		# When not shooting or aiming, lock camera to Position (0.0, 2.0, 2.3) and Rotation X (-20 deg)
		if lock_normal_pitch_when_not_shooting:
			target_pitch = deg_to_rad(normal_cam_pitch_deg)
			cam_pitch = lerpf(cam_pitch, target_pitch, 8.0 * delta)
		if is_sprinting and move_dir != Vector3.ZERO:
			target_fov = sprint_fov

	camera.fov = lerpf(camera.fov, target_fov, fov_transition_speed * delta)
	current_cam_offset = current_cam_offset.lerp(target_cam_offset, fov_transition_speed * delta)

	# 2. Head Bobbing Offset
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()
	var bob_offset: Vector3 = Vector3.ZERO
	if is_on_floor() and horizontal_speed > 0.5 and not is_aiming:
		var bob_speed: float = bob_sprint_speed if is_sprinting else bob_walk_speed
		var bob_amount: float = bob_sprint_amount if is_sprinting else bob_walk_amount
		bob_time += delta * bob_speed
		bob_offset.y = sin(bob_time) * bob_amount
		bob_offset.x = cos(bob_time * 0.5) * (bob_amount * 0.5)
	else:
		bob_time = 0.0

	# 3. Shake Offset via Noise
	var shake_offset: Vector3 = Vector3.ZERO
	var shake_roll: float = 0.0

	if trauma > 0.0:
		trauma = maxf(trauma - trauma_reduction_rate * delta, 0.0)
		noise_sample += delta * 120.0
		var shake_power: float = trauma * trauma

		shake_offset.x = max_shake_offset * shake_power * noise.get_noise_2d(noise_sample, 0.0)
		shake_offset.y = max_shake_offset * shake_power * noise.get_noise_2d(noise_sample, 100.0)
		shake_offset.z = (max_shake_offset * 0.5) * shake_power * noise.get_noise_2d(noise_sample, 200.0)
		shake_roll = max_shake_roll * shake_power * noise.get_noise_2d(noise_sample, 300.0)

	# 4. Anti-Clipping Camera Mesh Collision Resolution
	var raw_local_pos: Vector3 = current_cam_offset + bob_offset + shake_offset

	if enable_camera_collision:
		var space_state := get_world_3d().direct_space_state
		var focal_local := Vector3(raw_local_pos.x * 0.4, focal_point_height, 0.0)
		var focal_world: Vector3 = camera_rig.to_global(focal_local)
		var desired_cam_world: Vector3 = camera_rig.to_global(raw_local_pos)

		var ray_vec: Vector3 = desired_cam_world - focal_world
		var total_dist: float = ray_vec.length()
		var safe_fraction: float = 1.0

		if space_state and total_dist > 0.001:
			# Shape cast with sphere to detect volumetric mesh penetration
			if camera_sphere_shape:
				camera_sphere_shape.radius = camera_collision_radius
				var shape_query := PhysicsShapeQueryParameters3D.new()
				shape_query.shape = camera_sphere_shape
				shape_query.collision_mask = camera_collision_mask
				shape_query.exclude = camera_exclude_rids
				shape_query.transform = Transform3D(Basis(), focal_world)
				shape_query.motion = ray_vec

				var cast_res := space_state.cast_motion(shape_query)
				if not cast_res.is_empty():
					safe_fraction = clampf(cast_res[0], 0.0, 1.0)

			# Raycast with surface safety margin to prevent thin polygons / corners from clipping
			var ray_query := PhysicsRayQueryParameters3D.create(focal_world, desired_cam_world, camera_collision_mask, camera_exclude_rids)
			ray_query.hit_back_faces = true
			ray_query.hit_from_inside = true
			var ray_hit := space_state.intersect_ray(ray_query)
			if not ray_hit.is_empty():
				var hit_dist: float = focal_world.distance_to(ray_hit.position)
				var safe_dist: float = maxf(hit_dist - camera_collision_margin, min_camera_distance)
				var ray_frac: float = clampf(safe_dist / total_dist, 0.0, 1.0)
				safe_fraction = minf(safe_fraction, ray_frac)

			# Ensure camera does not invert inside player model
			var min_frac: float = clampf(min_camera_distance / total_dist, 0.0, 1.0)
			safe_fraction = maxf(safe_fraction, min_frac)

		# Immediate zoom-in upon hitting geometry (zero clipping frames); smooth zoom-out recovery
		if safe_fraction < current_collision_fraction:
			current_collision_fraction = safe_fraction
		else:
			current_collision_fraction = lerpf(current_collision_fraction, safe_fraction, camera_recovery_speed * delta)

		var resolved_world_pos: Vector3 = focal_world.lerp(desired_cam_world, current_collision_fraction)
		camera.position = camera_rig.to_local(resolved_world_pos)
	else:
		camera.position = raw_local_pos

	camera.rotation.x = lerpf(camera.rotation.x, target_pitch, 12.0 * delta)
	camera.rotation.y = 0.0
	camera.rotation.z = shake_roll


func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)


func _on_weapon_fired(weapon: WeaponResource) -> void:
	var recoil_trauma: float = 0.35
	if weapon:
		if "shake_intensity" in weapon:
			recoil_trauma = float(weapon.get("shake_intensity"))
		else:
			recoil_trauma = clampf(weapon.damage / 50.0, 0.2, 0.7)

	add_trauma(recoil_trauma)
	shoot_recoil_timer = 0.18


func _on_health_changed(current: float, max_val: float) -> void:
	if health_bar:
		health_bar.max_value = max_val
		health_bar.value = current


func take_damage(amount: float, attacker_node: Node = null, is_crit: bool = false, knockback_force: float = 0.0) -> void:
	if is_dead or is_downed:
		return
	if is_in_vehicle and is_instance_valid(active_vehicle):
		if active_vehicle.has_method("take_damage"):
			active_vehicle.take_damage(amount, attacker_node, is_crit, knockback_force)
		return
	var actual_dmg = amount * RunSettings.get_multipliers().get("damage_mult", 1.0)
	if upgrade_manager and upgrade_manager.armor_reduction > 0.0:
		actual_dmg *= (1.0 - upgrade_manager.armor_reduction)
	if health_component:
		health_component.take_damage(actual_dmg)
		play_hit_feedback(actual_dmg, attacker_node)


func play_hit_feedback(amount: float, attacker_node: Node = null) -> void:
	# 1. Play Hurt Audio SFX
	if hurt_sound:
		if not hurt_audio_player:
			hurt_audio_player = find_child("HurtAudioPlayer", true, false) as AudioStreamPlayer
		if hurt_audio_player:
			hurt_audio_player.stream = hurt_sound
			hurt_audio_player.pitch_scale = randf_range(0.88, 1.12)
			hurt_audio_player.play()

	# 2. Red Screen Damage Flash
	if not damage_flash_rect:
		damage_flash_rect = find_child("DamageFlash", true, false) as ColorRect
	if damage_flash_rect:
		if damage_flash_tween:
			damage_flash_tween.kill()
		damage_flash_rect.visible = true
		var hp_max = health_component.max_health if health_component else 100.0
		var intensity = clampf((amount / maxf(hp_max, 1.0)) * 2.2 + 0.25, 0.3, 0.75)
		damage_flash_rect.color = Color(0.9, 0.05, 0.05, intensity)

		damage_flash_tween = create_tween()
		damage_flash_tween.tween_property(damage_flash_rect, "color:a", 0.0, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		damage_flash_tween.finished.connect(func(): if damage_flash_rect: damage_flash_rect.visible = false)

	# 3. Directional Hit Indicator Arc
	if is_instance_valid(attacker_node):
		spawn_directional_indicator(attacker_node)

	# 4. Player Mesh Hit Reaction (Scale Recoil)
	if visual_mesh:
		if mesh_flash_tween:
			mesh_flash_tween.kill()
		mesh_flash_tween = create_tween()
		mesh_flash_tween.tween_property(visual_mesh, "scale", Vector3(1.06, 0.94, 1.06), 0.05).set_trans(Tween.TRANS_QUAD)
		mesh_flash_tween.tween_property(visual_mesh, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 5. Health Bar Shake
	if health_bar:
		if health_shake_tween:
			health_shake_tween.kill()
		var orig_pivot = health_bar.pivot_offset
		health_bar.pivot_offset = health_bar.size * 0.5
		health_shake_tween = create_tween()
		health_shake_tween.tween_property(health_bar, "scale", Vector2(1.12, 1.12), 0.05).set_trans(Tween.TRANS_QUAD)
		health_shake_tween.tween_property(health_bar, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		health_shake_tween.finished.connect(func(): if health_bar: health_bar.pivot_offset = orig_pivot)

	# 6. Camera Trauma Shake Kick
	var trauma_add = clampf(amount / 25.0, 0.3, 0.8)
	add_trauma(trauma_add)


func spawn_directional_indicator(attacker_node: Node) -> void:
	if not hit_indicator_container:
		hit_indicator_container = find_child("HitIndicatorContainer", true, false) as Control
	if not hit_indicator_container:
		return

	var arc = HitIndicatorArc.new()
	arc.attacker_node = attacker_node
	arc.camera_rig = camera_rig
	arc.player = self
	hit_indicator_container.add_child(arc)


func update_low_health_vignette(delta: float) -> void:
	if not low_health_vignette:
		low_health_vignette = find_child("LowHealthVignette", true, false) as ColorRect
	if not low_health_vignette or not health_component:
		return

	if is_dead or is_downed:
		low_health_vignette.visible = false
		return

	var hp_pct = health_component.current_health / maxf(health_component.max_health, 1.0)
	if hp_pct < 0.35:
		low_health_vignette.visible = true
		var severity = (1.0 - (hp_pct / 0.35))
		var pulse = (0.35 + 0.22 * sin(Time.get_ticks_msec() * 0.007)) * severity
		low_health_vignette.color = Color(0.8, 0.02, 0.02, pulse)
	else:
		if low_health_vignette.color.a > 0.0:
			low_health_vignette.color.a = move_toward(low_health_vignette.color.a, 0.0, delta * 3.0)
			if low_health_vignette.color.a <= 0.0:
				low_health_vignette.visible = false


class HitIndicatorArc extends Control:
	var attacker_node: Node = null
	var camera_rig: Node3D = null
	var player: Node3D = null
	var lifetime: float = 0.65
	var elapsed: float = 0.0

	func _init() -> void:
		anchors_preset = Control.PRESET_FULL_RECT
		anchor_right = 1.0
		anchor_bottom = 1.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		elapsed += delta
		if elapsed >= lifetime or not is_instance_valid(player):
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(player) or not is_instance_valid(camera_rig):
			return

		var alpha = clampf(1.0 - (elapsed / lifetime), 0.0, 1.0)
		var center = get_viewport_rect().size * 0.5
		var angle: float = 0.0

		if is_instance_valid(attacker_node):
			var cam_basis = camera_rig.global_transform.basis
			var cam_forward = -cam_basis.z
			cam_forward.y = 0.0
			if cam_forward.length_squared() > 0.01:
				cam_forward = cam_forward.normalized()
			var cam_right = cam_basis.x
			cam_right.y = 0.0
			if cam_right.length_squared() > 0.01:
				cam_right = cam_right.normalized()

			var dir_to_attacker = (attacker_node.global_position - player.global_position)
			dir_to_attacker.y = 0.0
			if dir_to_attacker.length_squared() > 0.01:
				dir_to_attacker = dir_to_attacker.normalized()
				var forward_dot = cam_forward.dot(dir_to_attacker)
				var right_dot = cam_right.dot(dir_to_attacker)
				angle = atan2(right_dot, forward_dot)

		var radius = minf(center.x, center.y) * 0.42
		var fwd_vec = Vector2.UP.rotated(angle)
		var side_vec = fwd_vec.orthogonal()
		var indicator_pos = center + fwd_vec * radius

		var p1 = indicator_pos + fwd_vec * 20.0
		var p2 = indicator_pos - fwd_vec * 10.0 + side_vec * 14.0
		var p3 = indicator_pos - fwd_vec * 4.0
		var p4 = indicator_pos - fwd_vec * 10.0 - side_vec * 14.0

		var points = PackedVector2Array([p1, p2, p3, p4])
		var col = Color(1.0, 0.12, 0.12, 0.85 * alpha)
		draw_colored_polygon(points, col)
		draw_polyline(PackedVector2Array([p1, p2, p3, p4, p1]), Color(1.0, 0.88, 0.88, 0.95 * alpha), 2.0)


func enter_downed_state() -> void:
	if is_downed or is_dead:
		return
	is_downed = true
	is_dead = false
	is_being_revived = false
	downed_bleedout_timer = max_bleedout_time
	velocity = Vector3.ZERO
	add_trauma(0.8)

	if anim_tree and anim_tree.active:
		anim_tree.set("parameters/death_blend/blend_amount", 1.0)

	if bleedout_bar_3d:
		bleedout_bar_3d.update_status(downed_bleedout_timer, max_bleedout_time, "DOWNED - BLEEDING OUT (%ds)" % int(downed_bleedout_timer), false)


func set_revive_progress(current_val: float, max_val: float) -> void:
	if not is_downed or is_dead:
		return
	is_being_revived = true
	if bleedout_bar_3d:
		var pct = int((current_val / max(max_val, 0.01)) * 100)
		bleedout_bar_3d.update_status(current_val, max_val, "REVIVING... (%d%%)" % pct, true)


func stop_being_revived() -> void:
	is_being_revived = false


func permadeath() -> void:
	is_dead = true
	is_downed = false
	velocity = Vector3.ZERO
	if bleedout_bar_3d:
		bleedout_bar_3d.hide_bar()
	add_trauma(1.0)
	if anim_tree and anim_tree.active:
		anim_tree.set("parameters/death_blend/blend_amount", 1.0)

	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("game_over"):
		gm.game_over()


func die() -> void:
	if not is_downed and not is_dead:
		if upgrade_manager and upgrade_manager.has_method("try_phoenix_revive") and upgrade_manager.try_phoenix_revive():
			return
		# If single player roguelite run with no allies, trigger death directly or downed
		var allies = get_tree().get_nodes_in_group("allies") + get_tree().get_nodes_in_group("companion")
		var has_living_ally = false
		for a in allies:
			if is_instance_valid(a) and a != self and "is_dead" in a and not a.is_dead:
				has_living_ally = true
				break
		if has_living_ally:
			enter_downed_state()
		else:
			permadeath()


func revive(amount: float = 65.0) -> void:
	if not is_dead and not is_downed:
		return
	is_dead = false
	is_downed = false
	is_being_revived = false
	downed_bleedout_timer = max_bleedout_time

	if bleedout_bar_3d:
		bleedout_bar_3d.hide_bar()

	if health_component:
		health_component.current_health = amount
		health_component.health_changed.emit(amount, health_component.max_health)
	if anim_tree and anim_tree.active:
		anim_tree.set("parameters/death_blend/blend_amount", 0.0)


func use_heal_ability() -> bool:
	if is_dead or is_downed or is_in_vehicle or heal_cooldown_timer > 0.0:
		return false
	if health_component and health_component.current_health >= health_component.max_health:
		return false

	heal_cooldown_timer = heal_cooldown

	if health_component:
		health_component.heal(heal_amount)

	# Play Heal Sound
	if movement_sfx_player:
		movement_sfx_player.stream = preload("res://assets/audio/ui/pickup_ammo.wav")
		movement_sfx_player.pitch_scale = 1.35
		movement_sfx_player.play()

	# Floating Heal Text
	var dmg_num_prefab = preload("res://prefabs/ui/DamageNumber3D.tscn")
	if dmg_num_prefab:
		var dmg_lbl = dmg_num_prefab.instantiate() as DamageNumber3D
		if dmg_lbl:
			get_tree().root.add_child(dmg_lbl)
			dmg_lbl.global_position = global_position + Vector3(0, 1.2, 0)
			dmg_lbl.text = "+%d HP" % int(heal_amount)
			dmg_lbl.modulate = Color(0.2, 1.0, 0.4)

	# Green sparkle burst
	if visual_mesh:
		var tw = create_tween()
		tw.tween_property(visual_mesh, "scale", Vector3(1.15, 1.15, 1.15), 0.08)
		tw.tween_property(visual_mesh, "scale", Vector3.ONE, 0.12)

	return true


func enter_vehicle(veh: Node3D) -> void:
	is_in_vehicle = true
	active_vehicle = veh
	velocity = Vector3.ZERO

	if visual_mesh:
		visual_mesh.visible = false

	var col = find_child("CollisionShape3D", false, false) as CollisionShape3D
	if col:
		col.set_deferred("disabled", true)

	var hitbox = find_child("HitboxComponent", true, false) as Area3D
	if hitbox:
		hitbox.set_deferred("monitorable", false)
		hitbox.set_deferred("monitoring", false)

	# Hide all Player UI
	var health_ui = find_child("HealthUI", true, false)
	if health_ui:
		health_ui.visible = false

	var rogue_hud = get_tree().root.find_child("RogueliteHUD", true, false)
	if rogue_hud:
		rogue_hud.visible = false


func exit_vehicle(exit_pos: Vector3) -> void:
	is_in_vehicle = false
	active_vehicle = null
	global_position = exit_pos
	velocity = Vector3.ZERO

	if visual_mesh:
		visual_mesh.visible = true

	var col = find_child("CollisionShape3D", false, false) as CollisionShape3D
	if col:
		col.set_deferred("disabled", false)

	var hitbox = find_child("HitboxComponent", true, false) as Area3D
	if hitbox:
		hitbox.set_deferred("monitorable", true)
		hitbox.set_deferred("monitoring", true)

	# Restore all Player UI
	var health_ui = find_child("HealthUI", true, false)
	if health_ui:
		health_ui.visible = true

	var rogue_hud = get_tree().root.find_child("RogueliteHUD", true, false)
	if rogue_hud:
		rogue_hud.visible = true
