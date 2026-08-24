class_name AmmoPickup
extends Area3D

@export var weapon_type_name: String = "" # Empty for all weapons / universal
@export var ammo_amount: int = 30
@export var respawn_time: float = 0.0 # 0 for single-use, > 0 for respawning
@export var rotation_speed: float = 2.5
@export var bob_amplitude: float = 0.08
@export var bob_frequency: float = 3.0
@export var pickup_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")

var initial_y: float = 0.0
var time_passed: float = 0.0
var is_collected: bool = false
var respawn_timer: float = 0.0

@onready var visual_node: Node3D = $Visual if has_node("Visual") else self
@onready var collision_shape: CollisionShape3D = $CollisionShape3D if has_node("CollisionShape3D") else null
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null

func _ready() -> void:
	initial_y = visual_node.position.y
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _process(delta: float) -> void:
	if is_collected:
		if respawn_time > 0.0:
			respawn_timer -= delta
			if respawn_timer <= 0.0:
				respawn()
		return

	time_passed += delta
	visual_node.rotate_y(rotation_speed * delta)
	visual_node.position.y = initial_y + sin(time_passed * bob_frequency) * bob_amplitude


func _on_body_entered(body: Node3D) -> void:
	_try_collect(body)


func _on_area_entered(area: Area3D) -> void:
	_try_collect(area)


func _try_collect(node: Node3D) -> void:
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
	visual_node.visible = true
	if light:
		light.visible = true
	if collision_shape:
		collision_shape.set_deferred("disabled", false)
