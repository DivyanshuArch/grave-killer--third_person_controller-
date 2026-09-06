class_name XPGem
extends Area3D

enum GemType {
	GREEN,  # 1 XP
	BLUE,   # 5 XP
	PURPLE, # 25 XP
	GOLD    # 100 XP
}

static var global_player: CharacterBody3D = null
static var active_gems: Array[XPGem] = []

@export var gem_type: GemType = GemType.GREEN
@export var xp_value: int = 1
@export var pickup_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")
@export var lifespan: float = 5.0
@export var enable_despawn: bool = true

var current_speed: float = 0.0
var max_speed: float = 22.0
var acceleration: float = 40.0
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
	pop_velocity = Vector3(randf_range(-1.4, 1.4), randf_range(3.0, 4.2), randf_range(-1.4, 1.4))
	add_to_group("xp_gems")
	active_gems.append(self)
	
	if not global_player or not is_instance_valid(global_player):
		var players = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			global_player = players[0] as CharacterBody3D
			
	_setup_visuals()
	_try_cluster_merge()


func _exit_tree() -> void:
	active_gems.erase(self)


func set_xp_value(val: int) -> void:
	xp_value = val
	if xp_value >= 100:
		gem_type = GemType.GOLD
	elif xp_value >= 25:
		gem_type = GemType.PURPLE
	elif xp_value >= 5:
		gem_type = GemType.BLUE
	else:
		gem_type = GemType.GREEN
	_setup_visuals()


func _setup_visuals() -> void:
	var gem_color: Color = Color(0.2, 1.0, 0.3)
	match gem_type:
		GemType.GREEN:
			gem_color = Color(0.2, 1.0, 0.4)
		GemType.BLUE:
			gem_color = Color(0.2, 0.6, 1.0)
		GemType.PURPLE:
			gem_color = Color(0.85, 0.2, 1.0)
		GemType.GOLD:
			gem_color = Color(1.0, 0.85, 0.2)

	if light:
		light.light_color = gem_color

	if mesh_instance:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = gem_color
		mat.emission_enabled = true
		mat.emission = gem_color
		mat.emission_energy_multiplier = 1.6
		mat.roughness = 0.3
		mesh_instance.material_override = mat


func _try_cluster_merge() -> void:
	# Keep total active gems capped for top performance
	if active_gems.size() > 25:
		for other in active_gems:
			if other != self and is_instance_valid(other) and not other.is_flying and other.gem_type == gem_type:
				if global_position.distance_to(other.global_position) < 3.5:
					# Merge into this gem
					xp_value += other.xp_value
					other.queue_free()
					if xp_value >= 100:
						gem_type = GemType.GOLD
					elif xp_value >= 25:
						gem_type = GemType.PURPLE
					elif xp_value >= 5:
						gem_type = GemType.BLUE
					_setup_visuals()
					break


func _process(delta: float) -> void:
	time_passed += delta
	rotate_y(2.5 * delta)
	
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
				var is_vis = fmod(time_passed, 0.2) > 0.1
				if mesh_instance:
					mesh_instance.visible = is_vis
				if light:
					light.visible = is_vis

		# Light bobbing
		if pop_velocity == Vector3.ZERO:
			global_position.y = initial_y + sin(time_passed * 3.5 + bob_offset) * 0.1
		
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
	
	var mult: float = 1.0 * RunSettings.get_multipliers().get("xp_mult", 1.0)
	if global_player and is_instance_valid(global_player):
		var up_mgr = global_player.find_child("UpgradeManager", true, false)
		if up_mgr and "xp_multiplier" in up_mgr:
			mult *= up_mgr.xp_multiplier
			
	var final_xp: int = int(round(float(xp_value) * mult))
	if final_xp < 1:
		final_xp = 1
		
	var root_gm = get_tree().root.find_child("GameManager", true, false)
	if root_gm and root_gm.has_method("add_xp"):
		root_gm.add_xp(final_xp)
		
	if pickup_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = pickup_sound
		audio.pitch_scale = randf_range(1.1, 1.35)
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
		
	queue_free()
