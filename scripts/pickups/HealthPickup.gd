class_name HealthPickup
extends Area3D

static var global_player: CharacterBody3D = null

@export var heal_amount: float = 30.0
@export var pickup_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")
@export var lifespan: float = 5.0
@export var enable_despawn: bool = true

var current_speed: float = 0.0
var max_speed: float = 20.0
var acceleration: float = 38.0
var is_flying: bool = false
var bob_offset: float = 0.0
var time_passed: float = 0.0
var initial_y: float = 0.0
var pop_velocity: Vector3 = Vector3.ZERO

@onready var visual_node: Node3D = $Visual if has_node("Visual") else self
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null

func _ready() -> void:
	initial_y = global_position.y
	bob_offset = randf_range(0.0, PI * 2.0)
	pop_velocity = Vector3(randf_range(-1.4, 1.4), randf_range(3.2, 4.5), randf_range(-1.4, 1.4))
	add_to_group("health_pickups")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	if not global_player or not is_instance_valid(global_player):
		var players = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			global_player = players[0] as CharacterBody3D


func _process(delta: float) -> void:
	time_passed += delta
	rotate_y(2.8 * delta)
	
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
		if enable_despawn:
			if time_passed >= lifespan:
				queue_free()
				return
			elif time_passed >= lifespan - 1.5:
				visual_node.visible = fmod(time_passed, 0.2) > 0.1
				if light:
					light.visible = visual_node.visible

		if pop_velocity == Vector3.ZERO:
			global_position.y = initial_y + sin(time_passed * 4.0 + bob_offset) * 0.12
		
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
			_try_heal(global_player)


func _on_body_entered(body: Node3D) -> void:
	_try_heal(body)


func _on_area_entered(area: Area3D) -> void:
	_try_heal(area)


func _try_heal(node: Node) -> void:
	if not node:
		return
		
	var hc: HealthComponent = null
	var curr: Node = node
	while curr:
		if curr is Node3D or curr is CharacterBody3D:
			var found = curr.find_child("HealthComponent", true, false)
			if found is HealthComponent:
				hc = found
				break
		curr = curr.get_parent()

	if not hc:
		return

	# Heal player
	hc.heal(heal_amount)

	# Play chime
	if pickup_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = pickup_sound
		audio.pitch_scale = 1.3
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)

	# Show floating heal text
	var dmg_num_prefab = preload("res://prefabs/ui/DamageNumber3D.tscn")
	if dmg_num_prefab:
		var dmg_lbl = dmg_num_prefab.instantiate() as DamageNumber3D
		if dmg_lbl:
			get_tree().root.add_child(dmg_lbl)
			dmg_lbl.global_position = global_position + Vector3(0, 1.0, 0)
			dmg_lbl.text = "+%d HP" % int(heal_amount)
			dmg_lbl.modulate = Color(0.2, 1.0, 0.4)

	set_process(false)
	queue_free()
