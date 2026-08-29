class_name AmmoPickup
extends Area3D

static var global_player: CharacterBody3D = null

@export var weapon_type_name: String = "" # Empty for all weapons / universal
@export var ammo_amount: int = 50
@export var respawn_time: float = 0.0 # 0 for single-use, > 0 for respawning
@export var rotation_speed: float = 2.5
@export var bob_amplitude: float = 0.08
@export var bob_frequency: float = 3.0
@export var pickup_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")
@export var lifespan: float = 5.0
@export var enable_despawn: bool = true

var initial_y: float = 0.0
var time_passed: float = 0.0
var is_collected: bool = false
var respawn_timer: float = 0.0

var current_speed: float = 0.0
var max_speed: float = 20.0
var acceleration: float = 38.0
var is_flying: bool = false
var pop_velocity: Vector3 = Vector3.ZERO

@onready var visual_node: Node3D = $Visual if has_node("Visual") else self
@onready var collision_shape: CollisionShape3D = $CollisionShape3D if has_node("CollisionShape3D") else null
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null

func _ready() -> void:
	initial_y = global_position.y
	pop_velocity = Vector3(randf_range(-1.4, 1.4), randf_range(3.2, 4.5), randf_range(-1.4, 1.4))
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	if not global_player or not is_instance_valid(global_player):
		var players = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			global_player = players[0] as CharacterBody3D


func _process(delta: float) -> void:
	if is_collected:
		if respawn_time > 0.0:
			respawn_timer -= delta
			if respawn_timer <= 0.0:
				respawn()
		return

	time_passed += delta
	visual_node.rotate_y(rotation_speed * delta)
	
	if pop_velocity != Vector3.ZERO:
		global_position += pop_velocity * delta
		pop_velocity.y -= 12.0 * delta
		pop_velocity.x = move_toward(pop_velocity.x, 0.0, 3.5 * delta)
		pop_velocity.z = move_toward(pop_velocity.z, 0.0, 3.5 * delta)
		if global_position.y <= initial_y:
			global_position.y = initial_y
			pop_velocity = Vector3.ZERO

	if not is_flying:
		# 5-second despawn handling for uncollected drops
		if enable_despawn and respawn_time <= 0.0:
			if time_passed >= lifespan:
				queue_free()
				return
			elif time_passed >= lifespan - 1.5:
				visual_node.visible = fmod(time_passed, 0.2) > 0.1
				if light:
					light.visible = visual_node.visible

		if pop_velocity == Vector3.ZERO:
			visual_node.position.y = initial_y + sin(time_passed * bob_frequency) * bob_amplitude
		if global_player and is_instance_valid(global_player):
			var magnet_rad: float = 4.5
			var up_mgr = global_player.find_child("UpgradeManager", true, false)
			if up_mgr and "magnet_radius" in up_mgr:
				magnet_rad = up_mgr.magnet_radius
				
			if global_position.distance_to(global_player.global_position) <= magnet_rad:
				is_flying = true
				visual_node.visible = true
				if light:
					light.visible = true
	else:
		if not global_player or not is_instance_valid(global_player):
			return
			
		var target_pos = global_player.global_position + Vector3(0, 0.75, 0)
		var dir = (target_pos - global_position).normalized()
		var dist = global_position.distance_to(target_pos)
		
		current_speed = minf(current_speed + acceleration * delta, max_speed)
		global_position += dir * current_speed * delta
		
		if dist < 0.7:
			_try_collect(global_player)


func _on_body_entered(body: Node3D) -> void:
	_try_collect(body)


func _on_area_entered(area: Area3D) -> void:
	_try_collect(area)


func _try_collect(node: Node) -> void:
	if is_collected or not node:
		return

	var weapon_manager: WeaponManager = null
	var curr: Node = node
	while curr:
		if curr is Node3D or curr is CharacterBody3D:
			var found = curr.find_child("WeaponManager", true, false)
			if found is WeaponManager:
				weapon_manager = found
				break
		curr = curr.get_parent()

	if not weapon_manager:
		return

	var added: int = 0
	if weapon_type_name == "":
		added = weapon_manager.add_ammo_to_all(ammo_amount)
	else:
		added = weapon_manager.add_ammo_to_weapon(weapon_type_name, ammo_amount)

	if added > 0:
		is_collected = true
		
		# Play Pickup Chime
		if pickup_sound:
			var audio := AudioStreamPlayer3D.new()
			audio.stream = pickup_sound
			audio.max_distance = 30.0
			audio.unit_size = 8.0
			get_tree().root.add_child(audio)
			audio.global_position = global_position
			audio.play()
			audio.finished.connect(audio.queue_free)

		# Floating text popup
		var dmg_num_prefab = preload("res://prefabs/ui/DamageNumber3D.tscn")
		if dmg_num_prefab:
			var dmg_lbl = dmg_num_prefab.instantiate() as DamageNumber3D
			if dmg_lbl:
				get_tree().root.add_child(dmg_lbl)
				dmg_lbl.global_position = global_position + Vector3(0, 1.0, 0)
				dmg_lbl.text = "+%d AMMO" % added
				dmg_lbl.modulate = Color(0.2, 0.7, 1.0)

		# Notify HUD if present
		var root_player = weapon_manager.get_parent()
		if root_player:
			var hud = root_player.find_child("GunHUD", true, false)
			if hud and hud.has_method("show_pickup_notification"):
				var name_str = weapon_type_name.to_upper() if weapon_type_name != "" else "AMMO"
				hud.show_pickup_notification("+%d %s COLLECTED" % [added, name_str])

		if respawn_time > 0.0:
			respawn_timer = respawn_time
			visual_node.visible = false
			if light:
				light.visible = false
			if collision_shape:
				collision_shape.set_deferred("disabled", true)
		else:
			queue_free()


func respawn() -> void:
	is_collected = false
	is_flying = false
	current_speed = 0.0
	visual_node.visible = true
	if light:
		light.visible = true
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
