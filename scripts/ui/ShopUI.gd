class_name ShopUI
extends Control

signal shop_closed()

@export var open_sound: AudioStream = preload("res://assets/audio/ui/wheel_open.wav")
@export var buy_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")
@export var error_sound: AudioStream = preload("res://assets/audio/weapons/empty_click.wav")
@export var companion_prefab: PackedScene = preload("res://ai/companion_ai.tscn")
@export var vehicle_prefab: PackedScene = preload("res://prefabs/vehicles/DriveableCar.tscn")

@onready var gold_label: Control = find_child("GoldLabel", true, false) as Control
@onready var items_container: GridContainer = find_child("ItemsContainer", true, false) as GridContainer
@onready var close_button: Button = find_child("CloseButton", true, false) as Button
@onready var notification_label: Label = find_child("NotificationLabel", true, false) as Label

var is_open: bool = false
var target_player: CharacterBody3D = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("shop_ui")
	visible = false
	if close_button:
		close_button.pressed.connect(close_shop)


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E):
		get_viewport().set_input_as_handled()
		close_shop()


func open_shop(player: CharacterBody3D) -> void:
	target_player = player
	is_open = true
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if open_sound:
		_play_audio(open_sound, 1.0)

	_refresh_ui()


func close_shop() -> void:
	if not is_open:
		return
	is_open = false
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	shop_closed.emit()


func _refresh_ui() -> void:
	var gm = get_tree().root.find_child("GameManager", true, false) as GameManager
	var current_gold = gm.current_coins if gm else 0
	if gold_label:
		if gold_label is RichTextLabel:
			gold_label.clear()
			gold_label.append_text("[img width=20 height=20]res://assets/icons/ui/gold.svg[/img] AVAILABLE COINS: %d" % current_gold)
		elif gold_label is Label:
			gold_label.text = "AVAILABLE COINS: %d" % current_gold

	_populate_shop_items()


func _populate_shop_items() -> void:
	if not items_container:
		return

	# Clear previous cards
	for child in items_container.get_children():
		child.queue_free()

	var items = [
		{
			"id": "heal_full",
			"icon": "res://assets/icons/ui/heart.svg",
			"title": "Full Healing Draught",
			"desc": "Instantly heals +100 HP.",
			"cost": 75,
			"color": Color(0.2, 0.95, 0.4),
			"action": Callable(self, "_buy_heal_full")
		},
		{
			"id": "max_hp",
			"icon": "res://assets/icons/ui/shield.svg",
			"title": "Titan's Vitality",
			"desc": "Permanently increases Max HP by +25.",
			"cost": 150,
			"color": Color(0.3, 0.85, 1.0),
			"action": Callable(self, "_buy_max_hp")
		},
		{
			"id": "ammo_refill",
			"icon": "res://assets/icons/ui/package.svg",
			"title": "Universal Ammo Crate",
			"desc": "Refills reserve ammo for all weapons.",
			"cost": 100,
			"color": Color(1.0, 0.75, 0.2),
			"action": Callable(self, "_buy_ammo_refill")
		},
		{
			"id": "damage_boost",
			"icon": "res://assets/icons/ui/zap.svg",
			"title": "Hollow-Point Surge",
			"desc": "Permanently boosts all damage by +15%.",
			"cost": 180,
			"color": Color(1.0, 0.35, 0.2),
			"action": Callable(self, "_buy_damage_boost")
		},
		{
			"id": "speed_boost",
			"icon": "res://assets/icons/ui/boot.svg",
			"title": "Swiftfoot Infusion",
			"desc": "Permanently boosts movement speed by +12%.",
			"cost": 130,
			"color": Color(0.4, 1.0, 0.8),
			"action": Callable(self, "_buy_speed_boost")
		},
		{
			"id": "magnet_boost",
			"icon": "res://assets/icons/ui/magnet.svg",
			"title": "Magnetic Resonator",
			"desc": "Permanently expands pickup radius by +4m.",
			"cost": 120,
			"color": Color(0.85, 0.4, 1.0),
			"action": Callable(self, "_buy_magnet_boost")
		},
		{
			"id": "powerup_shield",
			"icon": "res://assets/icons/ui/shield.svg",
			"title": "Invulnerability Shield",
			"desc": "Grants 10 seconds of invincibility.",
			"cost": 160,
			"color": Color(0.2, 0.8, 1.0),
			"action": Callable(self, "_buy_shield_powerup")
		},
		{
			"id": "powerup_quad",
			"icon": "res://assets/icons/ui/fire.svg",
			"title": "Quad Damage Berserk",
			"desc": "4x weapon damage for 12 seconds.",
			"cost": 220,
			"color": Color(1.0, 0.2, 0.1),
			"action": Callable(self, "_buy_quad_powerup")
		},
		{
			"id": "powerup_freeze",
			"icon": "res://assets/icons/ui/snowflake.svg",
			"title": "Cryo Blizzard Blast",
			"desc": "Freezes all active enemies for 6 seconds.",
			"cost": 150,
			"color": Color(0.5, 0.9, 1.0),
			"action": Callable(self, "_buy_freeze_powerup")
		},
		{
			"id": "powerup_nuke",
			"icon": "res://assets/icons/ui/nuke.svg",
			"title": "Tactical Orbital Nuke",
			"desc": "Wipes all standard & elite enemies on the map!",
			"cost": 300,
			"color": Color(1.0, 0.85, 0.1),
			"action": Callable(self, "_buy_nuke_powerup")
		},
		{
			"id": "companion_summon",
			"icon": "res://assets/icons/ui/robot.svg",
			"title": "Mercenary Companion",
			"desc": "Deploys an armed companion ally to fight beside you.",
			"cost": 250,
			"color": Color(0.2, 1.0, 0.6),
			"action": Callable(self, "_buy_companion")
		},
		{
			"id": "vehicle_police",
			"icon": "res://assets/icons/ui/boot.svg",
			"title": "Armored Police Cruiser",
			"desc": "Spawns an armored police car into the battle zone.",
			"cost": 350,
			"color": Color(0.2, 0.65, 1.0),
			"action": Callable(self, "_buy_police_car")
		},
		{
			"id": "vehicle_racer",
			"icon": "res://assets/icons/ui/zap.svg",
			"title": "Cyber Sports Racer",
			"desc": "Spawns a high-speed sports racer car with nitro boost.",
			"cost": 450,
			"color": Color(1.0, 0.4, 0.85),
			"action": Callable(self, "_buy_racer_car")
		},
		{
			"id": "vehicle_truck",
			"icon": "res://assets/icons/ui/shield.svg",
			"title": "Tactical War Truck",
			"desc": "Spawns a heavy armored war truck for crushing swarms.",
			"cost": 550,
			"color": Color(0.95, 0.65, 0.2),
			"action": Callable(self, "_buy_truck")
		}
	]

	for item in items:
		var card = _create_shop_card(item)
		items_container.add_child(card)


func _create_shop_card(data: Dictionary) -> Control:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 130)

	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.1, 0.14, 0.92)
	sb.border_width_bottom = 2
	sb.border_width_top = 2
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_color = (data["color"] as Color).darkened(0.2)
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", sb)

	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)

	# Title Header with SVG Icon
	var header_hb = HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 6)

	if "icon" in data and data["icon"] != "":
		var icon_rect = TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(20, 20)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = load(data["icon"]) as Texture2D
		header_hb.add_child(icon_rect)

	var title_lbl = Label.new()
	title_lbl.text = data["title"]
	title_lbl.add_theme_color_override("font_color", data["color"])
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hb.add_child(title_lbl)
	vb.add_child(header_hb)

	# Description
	var desc_lbl = Label.new()
	desc_lbl.text = data["desc"]
	desc_lbl.add_theme_color_override("font_color", Color(0.75, 0.8, 0.85))
	desc_lbl.add_theme_font_size_override("font_size", 11)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(desc_lbl)

	# Buy Button
	var buy_btn = Button.new()
	buy_btn.text = "BUY • %d COINS" % data["cost"]
	buy_btn.add_theme_font_size_override("font_size", 12)
	
	var btn_sb = StyleBoxFlat.new()
	btn_sb.bg_color = (data["color"] as Color).darkened(0.5)
	btn_sb.corner_radius_bottom_left = 4
	btn_sb.corner_radius_bottom_right = 4
	btn_sb.corner_radius_top_left = 4
	btn_sb.corner_radius_top_right = 4
	buy_btn.add_theme_stylebox_override("normal", btn_sb)

	buy_btn.pressed.connect(func():
		var gm = get_tree().root.find_child("GameManager", true, false) as GameManager
		if gm and gm.spend_coins(data["cost"]):
			if buy_sound:
				_play_audio(buy_sound, 1.2)
			data["action"].call()
			_show_notification("Purchased %s!" % data["title"], Color(0.2, 1.0, 0.4))
			_refresh_ui()
		else:
			if error_sound:
				_play_audio(error_sound, 0.8)
			_show_notification("Not enough coins!", Color(1.0, 0.3, 0.3))
	)
	vb.add_child(buy_btn)

	return panel


func _show_notification(text: String, color: Color) -> void:
	if not notification_label:
		return
	notification_label.text = text
	notification_label.add_theme_color_override("font_color", color)
	notification_label.visible = true
	var tw = create_tween()
	tw.tween_property(notification_label, "modulate:a", 1.0, 0.1)
	tw.tween_interval(1.5)
	tw.tween_property(notification_label, "modulate:a", 0.0, 0.3)


func _play_audio(stream: AudioStream, pitch: float = 1.0) -> void:
	var audio := AudioStreamPlayer.new()
	audio.stream = stream
	audio.pitch_scale = pitch
	get_tree().root.add_child(audio)
	audio.play()
	audio.finished.connect(audio.queue_free)


# === Purchase Handlers ===

func _buy_heal_full() -> void:
	if target_player and target_player.has_node("HealthComponent"):
		var hc = target_player.get_node("HealthComponent") as HealthComponent
		hc.heal(hc.max_health)


func _buy_max_hp() -> void:
	if target_player and target_player.has_node("HealthComponent"):
		var hc = target_player.get_node("HealthComponent") as HealthComponent
		hc.max_health += 25.0
		hc.heal(25.0)


func _buy_ammo_refill() -> void:
	if target_player:
		var wm = target_player.find_child("WeaponManager", true, false) as WeaponManager
		if wm:
			wm.add_ammo_to_all(999)


func _buy_damage_boost() -> void:
	if target_player:
		var up_mgr = target_player.find_child("UpgradeManager", true, false) as UpgradeManager
		if up_mgr:
			up_mgr.damage_multiplier += 0.15


func _buy_speed_boost() -> void:
	if target_player:
		target_player.walk_speed *= 1.12
		target_player.sprint_speed *= 1.12


func _buy_magnet_boost() -> void:
	if target_player:
		var up_mgr = target_player.find_child("UpgradeManager", true, false) as UpgradeManager
		if up_mgr:
			up_mgr.magnet_radius += 4.0


func _buy_shield_powerup() -> void:
	_activate_special_powerup(SpecialPowerup.PowerupType.INVINCIBILITY)


func _buy_quad_powerup() -> void:
	_activate_special_powerup(SpecialPowerup.PowerupType.QUAD_DAMAGE)


func _buy_freeze_powerup() -> void:
	_activate_special_powerup(SpecialPowerup.PowerupType.FREEZE)


func _buy_nuke_powerup() -> void:
	_activate_special_powerup(SpecialPowerup.PowerupType.NUKE)


func _activate_special_powerup(type: SpecialPowerup.PowerupType) -> void:
	var sp_prefab = preload("res://prefabs/pickups/SpecialPowerup.tscn")
	if sp_prefab and target_player:
		var sp = sp_prefab.instantiate() as SpecialPowerup
		if sp:
			get_tree().root.add_child(sp)
			sp.global_position = target_player.global_position
			sp.powerup_type = type
			sp.global_player = target_player
			sp._activate_powerup()


func _buy_companion() -> void:
	if not target_player:
		return
	var existing = get_tree().get_nodes_in_group("companion")
	for c in existing:
		if is_instance_valid(c):
			var hc = c.find_child("HealthComponent", true, false) as HealthComponent
			if hc:
				hc.heal(hc.max_health)
				return

	if companion_prefab:
		var comp = companion_prefab.instantiate() as Node3D
		if comp:
			get_tree().root.add_child(comp)
			comp.global_position = target_player.global_position + Vector3(randf_range(-2, 2), 0.2, randf_range(-2, 2))


func _buy_police_car() -> void:
	_spawn_vehicle(DriveableCar.CarModelType.POLICE)


func _buy_racer_car() -> void:
	_spawn_vehicle(DriveableCar.CarModelType.SEDAN_SPORTS)


func _buy_truck() -> void:
	_spawn_vehicle(DriveableCar.CarModelType.TRUCK)


func _spawn_vehicle(car_type: DriveableCar.CarModelType) -> void:
	if not target_player:
		return
	if vehicle_prefab:
		var car = vehicle_prefab.instantiate() as DriveableCar
		if car:
			car.car_type = car_type
			var forward_dir = -target_player.global_transform.basis.z
			var spawn_pos = target_player.global_position + forward_dir * 3.5 + Vector3(0, 0.5, 0)
			car.global_position = spawn_pos
			car.rotation.y = target_player.rotation.y
			
			var scene_root = get_tree().current_scene
			if not scene_root:
				scene_root = get_tree().root
			scene_root.add_child(car)
			
			var hud = get_tree().root.find_child("RogueliteHUD", true, false)
			if hud and hud.has_method("show_event_banner"):
				hud.show_event_banner(":car: VEHICLE DELIVERED! PRESS [E] TO DRIVE", Color(0.2, 0.9, 1.0))
