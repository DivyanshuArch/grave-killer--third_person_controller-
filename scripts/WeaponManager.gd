class_name WeaponManager
extends Node3D

signal weapon_fired(weapon: WeaponResource)
signal weapon_switched(weapon: WeaponResource)
signal ammo_changed(current_magazine: int, current_reserve_ammo: int)
signal reload_started(duration: float)
signal reload_completed()
signal hit_registered(target: Object, damage: float)

@export var inventory: Array[WeaponResource] = []
@export var current_weapon_index: int = 0
@export var current_weapon: WeaponResource
@export var camera: Camera3D
@export var hand_marker: Marker3D
@export_flags_3d_physics var collision_mask: int = 1 | 2

@export var muzzle_flash_prefab: PackedScene = preload("res://prefabs/vfx/MuzzleFlash.tscn")
@export var hit_impact_prefab: PackedScene = preload("res://prefabs/vfx/HitImpact.tscn")
@export var bullet_hole_prefab: PackedScene = preload("res://prefabs/vfx/BulletHole.tscn")
@export var blood_splatter_prefab: PackedScene = preload("res://prefabs/vfx/BloodSplatter.tscn")

@export var switch_sound: AudioStream = preload("res://assets/audio/weapons/weapon_switch.wav")

var is_reloading: bool = false
var reload_timer: Timer
var fire_timer: Timer
var equipped_model_instance: Node3D = null
var muzzle_marker: Marker3D = null

# Audio Players
var shoot_audio_player: AudioStreamPlayer3D
var reload_audio_player: AudioStreamPlayer3D
var sfx_audio_player: AudioStreamPlayer

# Raycast Node References
var camera_raycast: RayCast3D = null
var hand_raycast: RayCast3D = null
var upgrade_manager: UpgradeManager = null

func _ready() -> void:
	if not upgrade_manager and get_parent():
		upgrade_manager = get_parent().find_child("UpgradeManager", true, false) as UpgradeManager
	# Ensure Fire Timer
	fire_timer = $ShootTimer if has_node("ShootTimer") else Timer.new()
	if not has_node("ShootTimer"):
		fire_timer.name = "ShootTimer"
		add_child(fire_timer)
	fire_timer.one_shot = true

	# Ensure Reload Timer
	reload_timer = Timer.new()
	reload_timer.name = "ReloadTimer"
	reload_timer.one_shot = true
	reload_timer.timeout.connect(_on_reload_timer_timeout)
	add_child(reload_timer)

	# Audio Setup
	shoot_audio_player = AudioStreamPlayer3D.new()
	shoot_audio_player.name = "ShootAudioPlayer3D"
	shoot_audio_player.max_distance = 50.0
	shoot_audio_player.unit_size = 10.0
	add_child(shoot_audio_player)

	reload_audio_player = AudioStreamPlayer3D.new()
	reload_audio_player.name = "ReloadAudioPlayer3D"
	reload_audio_player.max_distance = 25.0
	add_child(reload_audio_player)

	sfx_audio_player = AudioStreamPlayer.new()
	sfx_audio_player.name = "SFXAudioPlayer"
	add_child(sfx_audio_player)

	# Locate hand marker if not assigned
	if not hand_marker:
		var root_player = get_parent()
		if root_player:
			var found = root_player.find_child("HandMarker", true, false)
			if found is Marker3D:
				hand_marker = found

	# Find Camera RayCast3D
	if camera:
		camera_raycast = camera.find_child("RayCast3D", true, false) as RayCast3D
	if not camera_raycast and get_parent():
		camera_raycast = get_parent().find_child("RayCast3D", true, false) as RayCast3D

	# Find Hand RayCast3D
	if hand_marker:
		hand_raycast = hand_marker.find_child("RayCast3D", true, false) as RayCast3D

	# If inventory is empty but current_weapon is set, add to inventory
	if inventory.is_empty() and current_weapon:
		inventory.append(current_weapon)
	elif not inventory.is_empty() and not current_weapon:
		current_weapon = inventory[0]

	if not inventory.is_empty():
		equip_weapon(current_weapon_index, false)


func equip_weapon(index: int, play_sound: bool = true) -> void:
	if inventory.is_empty():
		return

	if index < 0 or index >= inventory.size():
		index = 0

	# Cancel reload if switching weapons
	if is_reloading:
		is_reloading = false
		reload_timer.stop()
		if reload_audio_player.playing:
			reload_audio_player.stop()

	current_weapon_index = index
	current_weapon = inventory[index]
	muzzle_marker = null

	# Remove existing weapon model from hand marker
	if is_instance_valid(equipped_model_instance):
		equipped_model_instance.queue_free()
		equipped_model_instance = null

	# Attach new weapon scene to hand marker
	if hand_marker and current_weapon and current_weapon.weapon_scene:
		equipped_model_instance = current_weapon.weapon_scene.instantiate() as Node3D
		if equipped_model_instance:
			hand_marker.add_child(equipped_model_instance)
			equipped_model_instance.position = current_weapon.position_offset
			equipped_model_instance.rotation_degrees = current_weapon.rotation_offset_degrees
			equipped_model_instance.scale = current_weapon.scale_multiplier

			# Search for Marker3D in the gun scene to use as muzzle
			find_muzzle_marker_in_gun()

	# Update Hand Raycast reference if re-added
	if hand_marker:
		hand_raycast = hand_marker.find_child("RayCast3D", true, false) as RayCast3D

	# Play Switch Sound
	if play_sound and switch_sound:
		sfx_audio_player.stream = switch_sound
		sfx_audio_player.pitch_scale = randf_range(0.95, 1.05)
		sfx_audio_player.play()

	weapon_switched.emit(current_weapon)
	ammo_changed.emit(current_weapon.current_magazine, current_weapon.current_reserve_ammo)


func find_muzzle_marker_in_gun() -> void:
	if not is_instance_valid(equipped_model_instance):
		muzzle_marker = null
		return

	var found = equipped_model_instance.find_child("MuzzleMarker", true, false)
	if not found:
		found = equipped_model_instance.find_child("Muzzle", true, false)
	if not found:
		found = equipped_model_instance.find_child("Marker3D", true, false)
	if not found:
		var markers = equipped_model_instance.find_children("*", "Marker3D", true, false)
		if not markers.is_empty() and markers[0] is Marker3D:
			found = markers[0]

	if found is Marker3D:
		muzzle_marker = found


func switch_next() -> void:
	if inventory.size() <= 1:
		return
	var next_idx: int = (current_weapon_index + 1) % inventory.size()
	equip_weapon(next_idx)


func switch_prev() -> void:
	if inventory.size() <= 1:
		return
	var prev_idx: int = (current_weapon_index - 1 + inventory.size()) % inventory.size()
	equip_weapon(prev_idx)


func handle_shoot_input() -> void:
	if not current_weapon or is_reloading:
		return

	var should_shoot: bool = false
	if current_weapon.is_automatic:
		should_shoot = Input.is_action_pressed("shoot")
	else:
		should_shoot = Input.is_action_just_pressed("shoot")

	if should_shoot:
		if current_weapon.can_shoot():
			if fire_timer.is_stopped():
				shoot()
		else:
			# Play empty magazine click
			if Input.is_action_just_pressed("shoot") and current_weapon.empty_click_sound:
				sfx_audio_player.stream = current_weapon.empty_click_sound
				sfx_audio_player.pitch_scale = randf_range(0.95, 1.05)
				sfx_audio_player.play()

			if current_weapon.can_reload():
				start_reload()


func handle_reload_input() -> void:
	if Input.is_action_just_pressed("reload"):
		start_reload()


func start_reload() -> void:
	if not current_weapon or is_reloading:
		return
	if not current_weapon.can_reload():
		return

	is_reloading = true
	var rtime: float = current_weapon.reload_time
	if upgrade_manager and upgrade_manager.reload_speed_multiplier > 0.0:
		rtime /= maxf(0.1, upgrade_manager.reload_speed_multiplier)
	reload_timer.start(rtime)

	# Play Reload Start SFX
	if current_weapon.reload_start_sound:
		reload_audio_player.stream = current_weapon.reload_start_sound
		reload_audio_player.pitch_scale = randf_range(0.97, 1.03)
		reload_audio_player.play()

	reload_started.emit(rtime)


func _on_reload_timer_timeout() -> void:
	is_reloading = false
	if current_weapon:
		current_weapon.reload()

		# Play Reload Finish SFX
		if current_weapon.reload_finish_sound:
			reload_audio_player.stream = current_weapon.reload_finish_sound
			reload_audio_player.pitch_scale = randf_range(0.97, 1.03)
			reload_audio_player.play()

		ammo_changed.emit(current_weapon.current_magazine, current_weapon.current_reserve_ammo)
	reload_completed.emit()


func get_muzzle_global_position() -> Vector3:
	if is_instance_valid(muzzle_marker):
		return muzzle_marker.global_position
	elif is_instance_valid(equipped_model_instance):
		find_muzzle_marker_in_gun()
		if is_instance_valid(muzzle_marker):
			return muzzle_marker.global_position
		elif current_weapon and current_weapon.muzzle_offset != Vector3.ZERO:
			return equipped_model_instance.to_global(current_weapon.muzzle_offset)
		return equipped_model_instance.global_position
	elif is_instance_valid(hand_marker):
		return hand_marker.global_position
	return global_position


func shoot() -> void:
	if not current_weapon or not fire_timer.is_stopped() or is_reloading:
		return

	if not current_weapon.spend_bullet():
		if current_weapon.can_reload():
			start_reload()
		return

	var frate: float = current_weapon.fire_rate
	if upgrade_manager and upgrade_manager.fire_rate_multiplier > 0.0:
		frate /= maxf(0.1, upgrade_manager.fire_rate_multiplier)
	fire_timer.start(frate)
	ammo_changed.emit(current_weapon.current_magazine, current_weapon.current_reserve_ammo)
	weapon_fired.emit(current_weapon)

	# Play Weapon Shoot Audio
	if current_weapon.shoot_sound:
		shoot_audio_player.global_position = get_muzzle_global_position()
		shoot_audio_player.stream = current_weapon.shoot_sound
		shoot_audio_player.pitch_scale = randf_range(0.96, 1.04)
		shoot_audio_player.play()

	# Spawn Muzzle Flash
	spawn_muzzle_flash()

	var active_camera := camera
	if not active_camera:
		active_camera = get_viewport().get_camera_3d()
	if not active_camera:
		return

	# Update Camera RayCast reference
	if not camera_raycast and active_camera:
		camera_raycast = active_camera.find_child("RayCast3D", true, false) as RayCast3D
	if not hand_raycast and hand_marker:
		hand_raycast = hand_marker.find_child("RayCast3D", true, false) as RayCast3D

	var space_state := get_world_3d().direct_space_state
	var parent_body := get_parent()
	var exclude_rids: Array[RID] = []
	if parent_body is CollisionObject3D:
		exclude_rids.append(parent_body.get_rid())

	var muzzle_pos := get_muzzle_global_position()
	var max_range: float = current_weapon.range_distance

	# 1. CAMERA RAYCAST (Check Aim Point)
	var cam_hit_pos: Vector3
	var cam_hit_norm: Vector3 = Vector3.UP
	var cam_collider: Object = null
	var cam_has_hit: bool = false

	if camera_raycast and is_instance_valid(camera_raycast):
		camera_raycast.target_position = Vector3(0, 0, -max_range)
		camera_raycast.force_raycast_update()
		if camera_raycast.is_colliding():
			cam_has_hit = true
			cam_hit_pos = camera_raycast.get_collision_point()
			cam_hit_norm = camera_raycast.get_collision_normal()
			cam_collider = camera_raycast.get_collider()
	
	if not cam_has_hit:
		var viewport_size := get_viewport().get_visible_rect().size
		var screen_center := viewport_size / 2.0
		var ray_origin := active_camera.project_ray_origin(screen_center)
		var ray_normal := active_camera.project_ray_normal(screen_center)
		var cam_query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_normal * max_range, collision_mask)
		cam_query.exclude = exclude_rids
		var cam_result := space_state.intersect_ray(cam_query)
		if not cam_result.is_empty():
			cam_has_hit = true
			cam_hit_pos = cam_result.get("position")
			cam_hit_norm = cam_result.get("normal", Vector3.UP)
			cam_collider = cam_result.get("collider")
		else:
			cam_hit_pos = ray_origin + ray_normal * max_range

	# 2. GUN RAYCAST & HIT CONFIRMATION
	var extra_p: int = upgrade_manager.extra_projectiles if upgrade_manager else 0
	var pellets_count: int = maxi(1, current_weapon.pellets + extra_p)

	for i in range(pellets_count):
		var target_point := cam_hit_pos
		if current_weapon.spread_angle_degrees > 0.0 or extra_p > 0:
			var base_spread_deg: float = maxf(current_weapon.spread_angle_degrees, 1.8 if extra_p > 0 else 0.0)
			var spread_rad: float = deg_to_rad(base_spread_deg)
			var rand_x: float = randf_range(-spread_rad, spread_rad)
			var rand_y: float = randf_range(-spread_rad, spread_rad)
			var dist: float = muzzle_pos.distance_to(cam_hit_pos)
			target_point += (active_camera.global_basis.x * rand_x + active_camera.global_basis.y * rand_y) * dist

		var gun_ray_dir := (target_point - muzzle_pos).normalized()
		var gun_ray_end := muzzle_pos + gun_ray_dir * max_range

		var gun_query := PhysicsRayQueryParameters3D.create(muzzle_pos, gun_ray_end, collision_mask)
		gun_query.exclude = exclude_rids

		var gun_hit := space_state.intersect_ray(gun_query)

		if not gun_hit.is_empty():
			var gun_collider = gun_hit.get("collider")
			var hit_pos: Vector3 = gun_hit.get("position", gun_ray_end)
			var hit_norm: Vector3 = gun_hit.get("normal", Vector3.UP)

			var is_enemy: bool = is_enemy_target(gun_collider)

			if is_enemy:
				# Spawn blood particles ONLY when hitting an enemy or zombie
				spawn_blood_splatter(hit_pos, hit_norm)

				var calc: Dictionary = upgrade_manager.calculate_hit_damage(current_weapon.damage, gun_collider) if upgrade_manager else {"damage": current_weapon.damage, "is_crit": false, "knockback": 1.0}
				var final_dmg: float = calc.damage * RunSettings.get_multipliers().get("player_dmg_mult", 1.0)
				var is_crit: bool = calc.is_crit
				var kb: float = calc.knockback

				if gun_collider is HitboxComponent:
					gun_collider.take_damage(final_dmg, get_parent(), is_crit, kb)
					hit_registered.emit(gun_collider, final_dmg)
				elif gun_collider.has_method("take_damage"):
					gun_collider.take_damage(final_dmg, get_parent(), is_crit, kb)
					hit_registered.emit(gun_collider, final_dmg)
			else:
				# Spawn sparks and bullet hole decal on walls, floors, and static environment
				spawn_impact_and_decal(hit_pos, hit_norm)


func spawn_muzzle_flash() -> void:
	if not muzzle_flash_prefab:
		return

	var spawn_pos := get_muzzle_global_position()
	var flash_inst = muzzle_flash_prefab.instantiate() as Node3D
	if flash_inst:
		get_tree().root.add_child(flash_inst)
		flash_inst.global_position = spawn_pos
		if flash_inst.has_method("setup") and current_weapon:
			flash_inst.setup(current_weapon.muzzle_flash_color)


func align_node_to_surface_normal(node: Node3D, pos: Vector3, normal: Vector3) -> void:
	if normal == Vector3.ZERO:
		return
	if abs(normal.dot(Vector3.UP)) < 0.99:
		node.look_at(pos + normal, Vector3.UP)
	elif normal.dot(Vector3.UP) >= 0.99:
		node.rotation_degrees = Vector3(-90, 0, 0)
	elif normal.dot(Vector3.DOWN) >= 0.99:
		node.rotation_degrees = Vector3(90, 0, 0)


func spawn_impact_and_decal(pos: Vector3, normal: Vector3) -> void:
	# 1. Spawn Bullet Hole Decal at exact hit location
	if bullet_hole_prefab:
		var hole_inst = bullet_hole_prefab.instantiate() as Node3D
		if hole_inst:
			get_tree().root.add_child(hole_inst)
			if hole_inst.has_method("trigger"):
				hole_inst.trigger(pos, normal)
			else:
				hole_inst.global_position = pos
				align_node_to_surface_normal(hole_inst, pos, normal)

	# 2. Spawn Hit Impact Sparks at the EXACT same position and orientation
	if hit_impact_prefab:
		var impact_inst = hit_impact_prefab.instantiate() as Node3D
		if impact_inst:
			get_tree().root.add_child(impact_inst)
			if impact_inst.has_method("trigger"):
				impact_inst.trigger(pos + normal * 0.01, normal)
			else:
				impact_inst.global_position = pos + normal * 0.01
				align_node_to_surface_normal(impact_inst, pos, normal)


func spawn_blood_splatter(pos: Vector3, normal: Vector3) -> void:
	if blood_splatter_prefab:
		var blood_inst = blood_splatter_prefab.instantiate() as Node3D
		if blood_inst:
			get_tree().root.add_child(blood_inst)
			if blood_inst.has_method("trigger"):
				blood_inst.trigger(pos, normal)
			else:
				blood_inst.global_position = pos
				align_node_to_surface_normal(blood_inst, pos, normal)


func is_enemy_target(collider: Object) -> bool:
	if not is_instance_valid(collider):
		return false
	if collider is HitboxComponent:
		return true
	if collider.is_in_group("zombies") or collider.is_in_group("enemy"):
		return true
	if collider.owner and (collider.owner.is_in_group("zombies") or collider.owner.is_in_group("enemy") or collider.owner is ZombieAI):
		return true
	if collider.get_parent() and (collider.get_parent().is_in_group("zombies") or collider.get_parent().is_in_group("enemy") or collider.get_parent() is ZombieAI):
		return true
	if collider is ZombieAI:
		return true
	if collider.has_method("take_damage") and not collider.is_in_group("player"):
		return true
	return false


func add_ammo_to_weapon(w_name: String, amount: int) -> int:
	var search_name: String = w_name.strip_edges().to_lower()
	for w in inventory:
		if w:
			var curr_name: String = w.weapon_name.strip_edges().to_lower()
			if curr_name == search_name or search_name in curr_name or curr_name in search_name:
				var added: int = w.add_ammo(amount)
				if w == current_weapon:
					ammo_changed.emit(current_weapon.current_magazine, current_weapon.current_reserve_ammo)
				return added
	return 0


func add_ammo_to_all(amount: int) -> int:
	var total_added: int = 0
	for w in inventory:
		if w:
			total_added += w.add_ammo(amount)
	if current_weapon:
		ammo_changed.emit(current_weapon.current_magazine, current_weapon.current_reserve_ammo)
	return total_added
