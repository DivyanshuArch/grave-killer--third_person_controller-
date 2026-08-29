class_name SpecialPowerup
extends Area3D

enum PowerupType {
	NUKE,       # Wipes arena
	OVERDRIVE,  # Instant fire rate & speed for 8s
	VACUUM,     # Pulls all gems & items
	FREEZE      # Freezes all enemies for 5s
}

static var global_player: CharacterBody3D = null

@export var powerup_type: PowerupType = PowerupType.NUKE
@export var pickup_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")
@export var lifespan: float = 12.0

var current_speed: float = 0.0
var max_speed: float = 24.0
var acceleration: float = 45.0
var is_flying: bool = false
var time_passed: float = 0.0
var initial_y: float = 0.0
var pop_velocity: Vector3 = Vector3.ZERO

@onready var visual_node: Node3D = $Visual if has_node("Visual") else self
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null

func _ready() -> void:
	initial_y = global_position.y
	pop_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(3.5, 5.0), randf_range(-1.5, 1.5))
	add_to_group("powerups")
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	
	if not global_player or not is_instance_valid(global_player):
		var players = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			global_player = players[0] as CharacterBody3D
			
	_setup_visuals()


func _setup_visuals() -> void:
	var col = Color(1.0, 0.4, 0.1)
	match powerup_type:
		PowerupType.NUKE:
			col = Color(1.0, 0.25, 0.1) # Bright Orange Red
		PowerupType.OVERDRIVE:
			col = Color(0.2, 0.9, 1.0) # Electric Cyan
		PowerupType.VACUUM:
			col = Color(0.9, 0.3, 1.0) # Neon Magenta
		PowerupType.FREEZE:
			col = Color(0.3, 0.7, 1.0) # Ice Blue
			
	if light:
		light.light_color = col
		light.light_energy = 2.5
		light.omni_range = 4.5


func _process(delta: float) -> void:
	time_passed += delta
	rotate_y(3.5 * delta)
	
	if pop_velocity != Vector3.ZERO:
		global_position += pop_velocity * delta
		pop_velocity.y -= 12.0 * delta
		pop_velocity.x = move_toward(pop_velocity.x, 0.0, 3.5 * delta)
		pop_velocity.z = move_toward(pop_velocity.z, 0.0, 3.5 * delta)
		if global_position.y <= initial_y:
			global_position.y = initial_y
			pop_velocity = Vector3.ZERO

	if not is_flying:
		if time_passed >= lifespan:
			queue_free()
			return
		elif time_passed >= lifespan - 2.5:
			visual_node.visible = fmod(time_passed, 0.2) > 0.1
			if light:
				light.visible = visual_node.visible

		if pop_velocity == Vector3.ZERO:
			global_position.y = initial_y + sin(time_passed * 4.5) * 0.15
			
		if global_player and is_instance_valid(global_player):
			var magnet_rad: float = 5.5
			var up_mgr = global_player.find_child("UpgradeManager", true, false)
			if up_mgr and "magnet_radius" in up_mgr:
				magnet_rad = up_mgr.magnet_radius * 1.2
				
			if global_position.distance_to(global_player.global_position) <= magnet_rad:
				is_flying = true
				visual_node.visible = true
				if light:
					light.visible = true
	else:
		if not global_player or not is_instance_valid(global_player):
			return
			
		var target_pos = global_player.global_position + Vector3(0, 0.8, 0)
		var dir = (target_pos - global_position).normalized()
		var dist = global_position.distance_to(target_pos)
		
		current_speed = minf(current_speed + acceleration * delta, max_speed)
		global_position += dir * current_speed * delta
		
		if dist < 0.7:
			_activate_powerup()


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_activate_powerup()


func _on_area_entered(area: Area3D) -> void:
	if area.is_in_group("player") or (area.get_parent() and area.get_parent().is_in_group("player")):
		_activate_powerup()


func _activate_powerup() -> void:
	set_process(false)
	
	if pickup_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = pickup_sound
		audio.pitch_scale = randf_range(1.1, 1.3)
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)

	var hud = get_tree().root.find_child("RogueliteHUD", true, false)
	
	match powerup_type:
		PowerupType.NUKE:
			if hud and hud.has_method("show_event_banner"):
				hud.show_event_banner("💣 BONK NUKE • ARENA PURGED!", Color(1.0, 0.35, 0.2))
			_execute_nuke()
			
		PowerupType.OVERDRIVE:
			if hud and hud.has_method("show_event_banner"):
				hud.show_event_banner("⚡ FRENZY OVERDRIVE • RAPID FIRE!", Color(0.2, 0.9, 1.0))
			_execute_overdrive()
			
		PowerupType.VACUUM:
			if hud and hud.has_method("show_event_banner"):
				hud.show_event_banner("🧲 VACUUM MAGNET • ALL LOOT DRAWN!", Color(0.9, 0.4, 1.0))
			_execute_vacuum()
			
		PowerupType.FREEZE:
			if hud and hud.has_method("show_event_banner"):
				hud.show_event_banner("⏱️ TIME FREEZE • HORDE FROZEN!", Color(0.3, 0.8, 1.0))
			_execute_freeze()

	queue_free()


func _execute_nuke() -> void:
	var enemies = get_tree().get_nodes_in_group("enemy")
	for e in enemies:
		if is_instance_valid(e) and e is CharacterBody3D and "is_dead" in e and not e.get("is_dead"):
			var hc = e.find_child("HealthComponent", true, false)
			if hc and hc.has_method("take_damage"):
				hc.take_damage(9999.0)


func _execute_overdrive() -> void:
	if not global_player or not is_instance_valid(global_player):
		return
	var wm = global_player.find_child("WeaponManager", true, false) as WeaponManager
	if wm:
		wm.add_ammo_to_all(200)
		var orig_walk = global_player.get("walk_speed")
		var orig_sprint = global_player.get("sprint_speed")
		global_player.set("walk_speed", orig_walk * 1.5)
		global_player.set("sprint_speed", orig_sprint * 1.5)
		
		# Reset after 8s
		get_tree().create_timer(8.0).timeout.connect(func():
			if is_instance_valid(global_player):
				global_player.set("walk_speed", orig_walk)
				global_player.set("sprint_speed", orig_sprint)
		)


func _execute_vacuum() -> void:
	# Pull all gems
	var gems = get_tree().get_nodes_in_group("xp_gems")
	for g in gems:
		if is_instance_valid(g) and "is_flying" in g:
			g.set("is_flying", true)
			
	# Pull all ammo
	var ammos = get_tree().get_nodes_in_group("ammo_pickups")
	for a in ammos:
		if is_instance_valid(a) and "is_flying" in a:
			a.set("is_flying", true)
			
	# Pull all health
	var hps = get_tree().get_nodes_in_group("health_pickups")
	for h in hps:
		if is_instance_valid(h) and "is_flying" in h:
			h.set("is_flying", true)


func _execute_freeze() -> void:
	var enemies = get_tree().get_nodes_in_group("enemy")
	for e in enemies:
		if is_instance_valid(e) and "walk_speed" in e:
			var w = e.get("walk_speed")
			var s = e.get("sprint_speed")
			e.set("walk_speed", 0.0)
			e.set("sprint_speed", 0.0)
			
			get_tree().create_timer(5.0).timeout.connect(func():
				if is_instance_valid(e):
					e.set("walk_speed", w)
					e.set("sprint_speed", s)
			)
