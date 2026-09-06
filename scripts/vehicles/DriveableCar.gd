class_name DriveableCar
extends CharacterBody3D

signal player_entered_vehicle()
signal player_exited_vehicle()
signal vehicle_destroyed()

enum CarModelType {
	POLICE,
	SEDAN_SPORTS,
	SUV,
	TRUCK,
	AMBULANCE,
	RACER,
	TAXI
}

@export_group("Vehicle Properties")
@export var car_type: CarModelType = CarModelType.POLICE
@export var max_health: float = 450.0
@export var top_speed: float = 24.0
@export var reverse_speed: float = 10.0
@export var acceleration: float = 30.0
@export var friction: float = 8.0
@export var brake_force: float = 38.0
@export var steer_speed: float = 3.2
@export var drift_multiplier: float = 1.55
@export var ram_damage_multiplier: float = 15.0 # Speed * Multiplier = Ram Damage
@export var min_ram_speed: float = 5.0

@export_group("Nitro Boost")
@export var nitro_top_speed: float = 35.0
@export var nitro_acceleration: float = 50.0
@export var nitro_drain_rate: float = 35.0
@export var nitro_recharge_rate: float = 18.0

@export_group("Audio")
@export var engine_sound: AudioStream = preload("res://assets/audio/weapons/rifle_fire.wav")
@export var horn_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var crash_sound: AudioStream = preload("res://assets/audio/vfx/hit_impact.wav")
@export var explode_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")

@export_group("Prefabs")
@export var vehicle_hud_prefab: PackedScene = null
@export var explosion_vfx_prefab: PackedScene = preload("res://prefabs/vfx/GroundSlamVFX.tscn")
@export var blood_vfx_prefab: PackedScene = preload("res://prefabs/vfx/BloodSplatter.tscn")

var current_health: float = 450.0
var nitro_amount: float = 100.0
var current_speed_kmh: float = 0.0
var current_gear_str: String = "P (PARK)"

var is_occupied: bool = false
var is_dead: bool = false
var is_drifting: bool = false
var is_boosting: bool = false
var is_reversing: bool = false

var driver_player: CharacterBody3D = null
var active_hud: Node = null
var current_steering: float = 0.0
var target_steering: float = 0.0
var linear_speed: float = 0.0
var crash_cooldown_timer: float = 0.0

@onready var visual_root: Node3D = $VisualRoot if has_node("VisualRoot") else self
@onready var interaction_area: Area3D = $InteractionArea if has_node("InteractionArea") else null
@onready var front_bumper_area: Area3D = $FrontBumperArea if has_node("FrontBumperArea") else null
@onready var prompt_label: Label3D = $PromptLabel3D if has_node("PromptLabel3D") else null
@onready var engine_smoke: CPUParticles3D = $EngineSmoke if has_node("EngineSmoke") else null
@onready var exhaust_fire: CPUParticles3D = $ExhaustFire if has_node("ExhaustFire") else null
@onready var headlights: SpotLight3D = $Headlights if has_node("Headlights") else null
@onready var sfx_player: AudioStreamPlayer3D = $AudioStreamPlayer3D if has_node("AudioStreamPlayer3D") else null
@onready var health_component: HealthComponent = $HealthComponent if has_node("HealthComponent") else null

func _ready() -> void:
	current_health = max_health
	add_to_group("vehicle")
	add_to_group("interactables")

	if interaction_area:
		interaction_area.body_entered.connect(_on_interaction_body_entered)
		interaction_area.body_exited.connect(_on_interaction_body_exited)

	if front_bumper_area:
		front_bumper_area.body_entered.connect(_on_front_bumper_entered)
		front_bumper_area.area_entered.connect(_on_front_bumper_area_entered)

	if prompt_label:
		prompt_label.visible = false

	if engine_smoke:
		engine_smoke.emitting = false

	if exhaust_fire:
		exhaust_fire.emitting = false

	_setup_model_mesh()


func _setup_model_mesh() -> void:
	var glb_path = "res://assets/kenney_car-kit/Models/GLB format/police.glb"
	match car_type:
		CarModelType.POLICE:
			glb_path = "res://assets/kenney_car-kit/Models/GLB format/police.glb"
		CarModelType.SEDAN_SPORTS:
			glb_path = "res://assets/kenney_car-kit/Models/GLB format/sedan-sports.glb"
		CarModelType.SUV:
			glb_path = "res://assets/kenney_car-kit/Models/GLB format/suv.glb"
		CarModelType.TRUCK:
			glb_path = "res://assets/kenney_car-kit/Models/GLB format/truck.glb"
		CarModelType.AMBULANCE:
			glb_path = "res://assets/kenney_car-kit/Models/GLB format/ambulance.glb"
		CarModelType.RACER:
			glb_path = "res://assets/kenney_car-kit/Models/GLB format/race.glb"
		CarModelType.TAXI:
			glb_path = "res://assets/kenney_car-kit/Models/GLB format/taxi.glb"

	var car_scene = load(glb_path) as PackedScene
	if car_scene and visual_root:
		# Remove existing children except lights/particles
		for c in visual_root.get_children():
			if not (c is Light3D or c is CPUParticles3D or c is Area3D):
				c.queue_free()
		var inst = car_scene.instantiate()
		visual_root.add_child(inst)
		inst.scale = Vector3.ONE * 0.95


func _unhandled_input(event: InputEvent) -> void:
	if is_dead:
		return

	# Enter / Exit Interaction
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		if is_occupied:
			exit_vehicle()
		elif prompt_label and prompt_label.visible and is_instance_valid(driver_player):
			enter_vehicle(driver_player)

	# Horn
	if is_occupied and event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_H or event.keycode == KEY_F):
		if horn_sound and sfx_player:
			sfx_player.stream = horn_sound
			sfx_player.pitch_scale = 1.4
			sfx_player.play()


func enter_vehicle(player: CharacterBody3D) -> void:
	if is_dead or is_occupied or not is_instance_valid(player):
		return

	driver_player = player
	is_occupied = true

	if prompt_label:
		prompt_label.visible = false

	var rogue_hud = get_tree().root.find_child("RogueliteHUD", true, false)
	if rogue_hud and rogue_hud.has_method("hide_vehicle_prompt"):
		rogue_hud.hide_vehicle_prompt()


	# Setup Vehicle HUD
	var v_huds = get_tree().get_nodes_in_group("vehicle_hud")
	if not v_huds.is_empty():
		active_hud = v_huds[0]
	else:
		if not vehicle_hud_prefab:
			vehicle_hud_prefab = load("res://scenes/ui/VehicleHUD.tscn") as PackedScene
		if vehicle_hud_prefab:
			var canvas = get_tree().root.find_child("RogueliteCanvas", true, false)
			if not canvas:
				canvas = get_tree().root
			active_hud = vehicle_hud_prefab.instantiate()
			canvas.add_child(active_hud)

	if active_hud and active_hud.has_method("setup"):
		active_hud.setup(self)

	# Delegate to player enter routine
	if player.has_method("enter_vehicle"):
		player.enter_vehicle(self)

	player_entered_vehicle.emit()


func exit_vehicle() -> void:
	if not is_occupied or not is_instance_valid(driver_player):
		return

	var exit_pos = global_position + global_transform.basis.x * 1.5 + Vector3(0, 0.2, 0)
	var player = driver_player
	is_occupied = false
	driver_player = null

	# Hide all vehicle HUDs
	for vhud in get_tree().get_nodes_in_group("vehicle_hud"):
		if is_instance_valid(vhud) and vhud.has_method("hide_hud"):
			vhud.hide_hud()
	if active_hud and active_hud.has_method("hide_hud"):
		active_hud.hide_hud()
	active_hud = null

	linear_speed = 0.0
	velocity = Vector3.ZERO

	if player.has_method("exit_vehicle"):
		player.exit_vehicle(exit_pos)

	player_exited_vehicle.emit()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 14.0 * delta
	else:
		velocity.y = 0.0

	if is_dead:
		linear_speed = move_toward(linear_speed, 0.0, brake_force * delta)
		var fwd = -global_transform.basis.z.normalized()
		velocity.x = fwd.x * linear_speed
		velocity.z = fwd.z * linear_speed
		move_and_slide()
		return

	# Smoke at low health
	if engine_smoke:
		engine_smoke.emitting = (current_health <= max_health * 0.35)

	if is_occupied:
		_process_driving_controls(delta)
	else:
		# Slowly decelerate parked car
		linear_speed = move_toward(linear_speed, 0.0, friction * 2.0 * delta)
		current_gear_str = "P (PARK)"

	var move_forward = -global_transform.basis.z.normalized()
	velocity.x = move_forward.x * linear_speed
	velocity.z = move_forward.z * linear_speed

	move_and_slide()

	if crash_cooldown_timer > 0.0:
		crash_cooldown_timer -= delta

	# Solid object & wall collision impact damage
	if is_occupied and crash_cooldown_timer <= 0.0 and abs(linear_speed) >= 2.0:
		for i in range(get_slide_collision_count()):
			var col = get_slide_collision(i)
			var collider = col.get_collider()
			if collider and not (collider is AIAgent or (collider is Node and collider.is_in_group("enemy"))):
				var normal = col.get_normal()
				var move_dir = move_forward * (1.0 if linear_speed >= 0.0 else -1.0)
				var impact_dot = maxf(0.3, -move_dir.dot(normal))
				var impact_force = abs(linear_speed) * impact_dot

				if impact_force >= 2.0:
					crash_cooldown_timer = 0.35
					var impact_dmg = clampf(impact_force * 3.5, 6.0, 50.0)
					take_damage(impact_dmg)

					# Crash SFX
					if crash_sound and sfx_player:
						sfx_player.stream = crash_sound
						sfx_player.pitch_scale = randf_range(0.85, 1.15)
						sfx_player.play()

					# Sparks & Debris VFX
					var hit_vfx = preload("res://prefabs/vfx/HitImpact.tscn")
					if hit_vfx:
						var vfx = hit_vfx.instantiate() as Node3D
						if vfx:
							get_tree().root.add_child(vfx)
							vfx.global_position = col.get_position()
							if vfx.has_method("trigger"):
								vfx.trigger(col.get_position(), normal)

					# Screen shake / Camera trauma
					if is_instance_valid(driver_player) and driver_player.has_method("add_trauma"):
						driver_player.add_trauma(clampf(impact_force / 15.0, 0.2, 0.6))

					# Bounce recoil
					linear_speed = -linear_speed * 0.25
					break

	# Calculate KM/H
	current_speed_kmh = abs(linear_speed) * 3.6

	# Continuously check for enemy roadkill when driving fast
	if abs(linear_speed) >= min_ram_speed:
		_check_continuous_roadkill()


func _process_driving_controls(delta: float) -> void:
	var forward_input = 0.0
	if Input.is_action_pressed("move_up") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		forward_input += 1.0
	if Input.is_action_pressed("move_down") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		forward_input -= 1.0

	var steer_input = 0.0
	if Input.is_action_pressed("move_left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer_input += 1.0
	if Input.is_action_pressed("move_right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer_input -= 1.0

	is_drifting = Input.is_action_pressed("jump") or Input.is_key_pressed(KEY_SPACE)
	var wants_nitro = (Input.is_action_pressed("sprint") or Input.is_key_pressed(KEY_SHIFT)) and nitro_amount > 5.0 and forward_input > 0.0

	if wants_nitro:
		is_boosting = true
		nitro_amount = maxf(0.0, nitro_amount - nitro_drain_rate * delta)
		if exhaust_fire:
			exhaust_fire.emitting = true
	else:
		is_boosting = false
		nitro_amount = minf(100.0, nitro_amount + nitro_recharge_rate * delta)
		if exhaust_fire:
			exhaust_fire.emitting = false

	var current_max_speed = nitro_top_speed if is_boosting else top_speed
	var current_accel = nitro_acceleration if is_boosting else acceleration

	# Acceleration / Braking
	if forward_input > 0.0:
		is_reversing = false
		current_gear_str = "D (NITRO)" if is_boosting else "D (DRIVE)"
		if linear_speed < 0.0:
			linear_speed = move_toward(linear_speed, 0.0, brake_force * delta)
		else:
			linear_speed = move_toward(linear_speed, current_max_speed, current_accel * delta)
	elif forward_input < 0.0:
		is_reversing = true
		current_gear_str = "R (REVERSE)"
		if linear_speed > 0.0:
			linear_speed = move_toward(linear_speed, 0.0, brake_force * delta)
		else:
			linear_speed = move_toward(linear_speed, -reverse_speed, acceleration * 0.7 * delta)
	else:
		current_gear_str = "N (COAST)"
		linear_speed = move_toward(linear_speed, 0.0, friction * delta)

	# Steering
	var speed_ratio = clampf(abs(linear_speed) / top_speed, 0.0, 1.0)
	if abs(linear_speed) > 0.5:
		var steer_dir = steer_input * (1.0 if not is_reversing else -1.0)
		var active_steer_speed = steer_speed * (drift_multiplier if is_drifting else 1.0)
		rotate_y(steer_dir * active_steer_speed * delta * maxf(0.4, speed_ratio))

	# Slight body roll on hard turns
	if visual_root:
		var target_roll = -steer_input * (0.08 if not is_drifting else 0.15) * speed_ratio
		visual_root.rotation.z = lerpf(visual_root.rotation.z, target_roll, 8.0 * delta)


func _check_continuous_roadkill() -> void:
	var space_state = get_world_3d().direct_space_state
	if not space_state:
		return

	var fwd = -global_transform.basis.z.normalized()
	var front_pt = global_position + fwd * 1.8 + Vector3(0, 0.5, 0)
	
	var query = PhysicsShapeQueryParameters3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 1.4
	query.shape = sphere
	query.transform = Transform3D(Basis(), front_pt)
	query.collision_mask = 2 # Hitboxes / Enemies

	var hits = space_state.intersect_shape(query, 12)
	for hit in hits:
		var collider = hit.get("collider") as Node
		if collider:
			_ram_target(collider)


func _on_front_bumper_entered(body: Node3D) -> void:
	if abs(linear_speed) >= min_ram_speed:
		_ram_target(body)


func _on_front_bumper_area_entered(area: Area3D) -> void:
	if abs(linear_speed) >= min_ram_speed:
		_ram_target(area)


func _ram_target(node: Node) -> void:
	if is_dead or not node:
		return
	if node == self or node == driver_player or (driver_player and node.is_ancestor_of(driver_player)):
		return

	var target_agent: AIAgent = null
	if node is AIAgent:
		target_agent = node
	elif node is HitboxComponent and node.health_component and node.health_component.get_parent() is AIAgent:
		target_agent = node.health_component.get_parent() as AIAgent
	elif node.get_parent() is AIAgent:
		target_agent = node.get_parent() as AIAgent

	if target_agent and not target_agent.is_dead:
		var speed_val = abs(linear_speed)
		var dmg = speed_val * ram_damage_multiplier

		var ram_dir = -global_transform.basis.z.normalized()
		target_agent.take_damage(dmg, self, true, speed_val * 0.4)

		# Impact blood & shock VFX
		if blood_vfx_prefab:
			var blood = blood_vfx_prefab.instantiate() as Node3D
			if blood:
				get_tree().root.add_child(blood)
				blood.global_position = target_agent.global_position + Vector3(0, 0.5, 0)
				if blood.has_method("trigger"):
					blood.trigger(blood.global_position, ram_dir)

		if crash_sound and sfx_player:
			sfx_player.stream = crash_sound
			sfx_player.pitch_scale = randf_range(0.85, 1.15)
			sfx_player.play()

		# Slight speed penalty and recoil wear upon crushing an enemy
		linear_speed *= 0.88
		take_damage(clampf(speed_val * 0.75, 2.0, 14.0))


func take_damage(amount: float, attacker: Node = null, _crit: bool = false, _knock: float = 0.0) -> void:
	if is_dead:
		return

	current_health = maxf(0.0, current_health - amount)
	if health_component:
		health_component.current_health = current_health

	# Floating damage number
	var dmg_num_prefab = preload("res://prefabs/ui/DamageNumber3D.tscn")
	if dmg_num_prefab:
		var dmg_lbl = dmg_num_prefab.instantiate() as DamageNumber3D
		if dmg_lbl:
			get_tree().root.add_child(dmg_lbl)
			dmg_lbl.global_position = global_position + Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4))
			dmg_lbl.text = "-%d" % int(amount)
			dmg_lbl.modulate = Color(1.0, 0.45, 0.2)

	# Flinch bounce
	if visual_root:
		var tw = create_tween()
		tw.tween_property(visual_root, "scale", Vector3(1.05, 0.95, 1.05), 0.05)
		tw.tween_property(visual_root, "scale", Vector3.ONE, 0.1)

	if current_health <= 0.0:
		_explode_and_destroy()


func _explode_and_destroy() -> void:
	if is_dead:
		return
	is_dead = true

	if explode_sound and sfx_player:
		sfx_player.stream = explode_sound
		sfx_player.pitch_scale = 0.85
		sfx_player.play()

	# Hide all vehicle HUDs
	for vhud in get_tree().get_nodes_in_group("vehicle_hud"):
		if is_instance_valid(vhud) and vhud.has_method("hide_hud"):
			vhud.hide_hud()
	if active_hud and active_hud.has_method("hide_hud"):
		active_hud.hide_hud()
	active_hud = null

	# Eject player safely with slight damage and leap
	if is_occupied and is_instance_valid(driver_player):
		var eject_player = driver_player
		exit_vehicle()
		if is_instance_valid(eject_player):
			eject_player.take_damage(20.0)
			eject_player.velocity = Vector3(randf_range(-4, 4), 6.0, randf_range(-4, 4))

	# Spawn destruction explosion VFX
	if explosion_vfx_prefab:
		var exp_vfx = explosion_vfx_prefab.instantiate() as GroundSlamVFX
		if exp_vfx:
			get_tree().root.add_child(exp_vfx)
			exp_vfx.global_position = global_position + Vector3(0, 0.2, 0)
			exp_vfx.setup(Color(1.0, 0.35, 0.1), 6.5)

	# Black smoke and charred look
	if engine_smoke:
		engine_smoke.amount = 40
		engine_smoke.emitting = true

	vehicle_destroyed.emit()


func _on_interaction_body_entered(body: Node3D) -> void:
	if not is_occupied and not is_dead and body.is_in_group("player") and body is CharacterBody3D:
		driver_player = body as CharacterBody3D
		if prompt_label:
			prompt_label.visible = true

		var rogue_hud = get_tree().root.find_child("RogueliteHUD", true, false)
		if rogue_hud and rogue_hud.has_method("show_vehicle_prompt"):
			rogue_hud.show_vehicle_prompt(self)


func _on_interaction_body_exited(body: Node3D) -> void:
	if not is_occupied and body == driver_player:
		driver_player = null
		if prompt_label:
			prompt_label.visible = false

		var rogue_hud = get_tree().root.find_child("RogueliteHUD", true, false)
		if rogue_hud and rogue_hud.has_method("hide_vehicle_prompt"):
			rogue_hud.hide_vehicle_prompt()
