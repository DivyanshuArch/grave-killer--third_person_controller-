class_name CoinPickup
extends Area3D

static var global_player: CharacterBody3D = null

@export var coin_value: int = 10
@export var pickup_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")
@export var lifespan: float = 5.0
@export var enable_despawn: bool = true

var current_speed: float = 0.0
var max_speed: float = 24.0
var acceleration: float = 42.0
var is_flying: bool = false
var bob_offset: float = 0.0
var time_passed: float = 0.0
var initial_y: float = 0.0

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D if has_node("MeshInstance3D") else null
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null

var pop_velocity: Vector3 = Vector3.ZERO

func _ready() -> void:
	initial_y = global_position.y
	bob_offset = randf_range(0.0, PI * 2.0)
	pop_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(3.2, 4.5), randf_range(-1.5, 1.5))
	add_to_group("coin_pickups")
	
	if not global_player or not is_instance_valid(global_player):
		var players = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			global_player = players[0] as CharacterBody3D
			
	_setup_visuals()


func set_coin_value(val: int) -> void:
	coin_value = val
	_setup_visuals()


func _setup_visuals() -> void:
	var coin_color: Color = Color(1.0, 0.84, 0.0) # Shiny Gold

	if light:
		light.light_color = coin_color
		light.light_energy = 2.0

	if mesh_instance:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = coin_color
		mat.metallic = 0.9
		mat.roughness = 0.2
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.75, 0.1)
		mat.emission_energy_multiplier = 1.4
		mesh_instance.material_override = mat


func _process(delta: float) -> void:
	time_passed += delta
	rotate_y(3.2 * delta)
	
	if pop_velocity != Vector3.ZERO:
		global_position += pop_velocity * delta
		pop_velocity.y -= 12.0 * delta
		pop_velocity.x = move_toward(pop_velocity.x, 0.0, 3.5 * delta)
		pop_velocity.z = move_toward(pop_velocity.z, 0.0, 3.5 * delta)
		if global_position.y <= initial_y:
			global_position.y = initial_y
			pop_velocity = Vector3.ZERO

	if not is_flying:
		if enable_despawn:
			if time_passed >= lifespan:
				queue_free()
				return
			elif time_passed >= lifespan - 1.5:
				var is_vis = fmod(time_passed, 0.2) > 0.1
				if mesh_instance:
					mesh_instance.visible = is_vis
				if light:
					light.visible = is_vis

		if pop_velocity == Vector3.ZERO:
			global_position.y = initial_y + sin(time_passed * 4.0 + bob_offset) * 0.12
		
		if global_player and is_instance_valid(global_player):
			var magnet_rad: float = 4.5
			var up_mgr = global_player.find_child("UpgradeManager", true, false)
			if up_mgr and "magnet_radius" in up_mgr:
				magnet_rad = up_mgr.magnet_radius
				
			if global_position.distance_to(global_player.global_position) <= magnet_rad:
				is_flying = true
				if mesh_instance:
					mesh_instance.visible = true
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
		
		if dist < 0.6:
			_collect()


func _collect() -> void:
	set_process(false)
	
	var root_gm = get_tree().root.find_child("GameManager", true, false)
	if root_gm and root_gm.has_method("add_coins"):
		root_gm.add_coins(coin_value)
		
	if pickup_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = pickup_sound
		audio.pitch_scale = randf_range(1.2, 1.45)
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
		
	queue_free()
