class_name GunHUD
extends Control

@export var weapon_manager: WeaponManager
@export var hitmarker_sound: AudioStream = preload("res://assets/audio/ui/hitmarker.wav")

# Bottom-right Card Nodes
@onready var weapon_name_label: Label = find_child("WeaponName", true, false) as Label
@onready var icon_rect: TextureRect = find_child("WeaponIcon", true, false) as TextureRect
@onready var mag_ammo_label: Label = find_child("MagAmmo", true, false) as Label
@onready var reserve_ammo_label: Label = find_child("ReserveAmmo", true, false) as Label
@onready var mag_bar: ProgressBar = find_child("MagBar", true, false) as ProgressBar
@onready var reload_label: Label = find_child("ReloadStatus", true, false) as Label
@onready var weapon_card: PanelContainer = find_child("WeaponCard", true, false) as PanelContainer

# Center Crosshair Nodes
@onready var crosshair: Control = find_child("Crosshair", true, false) as Control
@onready var hitmarker: Control = find_child("Hitmarker", true, false) as Control

# Pickup Notification Banner
@onready var pickup_label: Label = find_child("PickupNotification", true, false) as Label

var crosshair_spread: float = 8.0
var base_spread: float = 8.0
var hitmarker_timer: float = 0.0
var pickup_banner_timer: float = 0.0
var reload_pulse_time: float = 0.0
var is_reloading: bool = false
var sfx_player: AudioStreamPlayer

func _ready() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "HUD_SFX"
	add_child(sfx_player)

	if reload_label:
		reload_label.visible = false
	if hitmarker:
		hitmarker.modulate.a = 0.0
	if pickup_label:
		pickup_label.modulate.a = 0.0

	if weapon_manager:
		setup_weapon_manager(weapon_manager)


func setup_weapon_manager(wm: WeaponManager) -> void:
	weapon_manager = wm
	weapon_manager.weapon_switched.connect(_on_weapon_switched)
	weapon_manager.weapon_fired.connect(_on_weapon_fired)
	weapon_manager.ammo_changed.connect(_on_ammo_changed)
	weapon_manager.reload_started.connect(_on_reload_started)
	weapon_manager.reload_completed.connect(_on_reload_completed)
	weapon_manager.hit_registered.connect(_on_hit_registered)

	if weapon_manager.current_weapon:
		_on_weapon_switched(weapon_manager.current_weapon)


func _process(delta: float) -> void:
	# Crosshair spread recovery
	var player = weapon_manager.get_parent() if weapon_manager else null
	var is_moving: bool = false
	var is_sprinting: bool = false

	if player and "velocity" in player:
		var vel: Vector3 = player.velocity
		var h_speed = Vector2(vel.x, vel.z).length()
		is_moving = h_speed > 0.5
		is_sprinting = h_speed > 6.0

	var target_spread = base_spread
	if is_sprinting:
		target_spread += 12.0
	elif is_moving:
		target_spread += 6.0

	crosshair_spread = lerpf(crosshair_spread, target_spread, 10.0 * delta)
	if crosshair:
		crosshair.set("spread_offset", crosshair_spread)
		crosshair.queue_redraw()

	# Hitmarker fade
	if hitmarker_timer > 0.0:
		hitmarker_timer -= delta
		if hitmarker:
			hitmarker.modulate.a = clampf(hitmarker_timer / 0.15, 0.0, 1.0)
	elif hitmarker and hitmarker.modulate.a > 0.0:
		hitmarker.modulate.a = 0.0

	# Reload status pulsing
	if is_reloading and reload_label:
		reload_pulse_time += delta * 6.0
		reload_label.modulate.a = (sin(reload_pulse_time) + 1.0) * 0.4 + 0.2

	# Pickup Notification float & fade
	if pickup_banner_timer > 0.0:
		pickup_banner_timer -= delta
		if pickup_label:
			pickup_label.position.y -= 15.0 * delta
			if pickup_banner_timer < 0.5:
				pickup_label.modulate.a = pickup_banner_timer / 0.5
	elif pickup_label and pickup_label.modulate.a > 0.0:
		pickup_label.modulate.a = 0.0


func _on_weapon_switched(weapon: WeaponResource) -> void:
	if not weapon:
		return

	if weapon_name_label:
		weapon_name_label.text = weapon.weapon_name.to_upper()
	if icon_rect and weapon.icon:
		icon_rect.texture = weapon.icon
	if mag_bar:
		mag_bar.max_value = weapon.magazine_size
		mag_bar.value = weapon.current_magazine
	if mag_ammo_label:
		mag_ammo_label.text = "%02d" % weapon.current_magazine
	if reserve_ammo_label:
		reserve_ammo_label.text = "/ %03d" % weapon.current_reserve_ammo

	base_spread = 8.0 + weapon.spread_angle_degrees * 4.0
	crosshair_spread = base_spread


func _on_ammo_changed(mag: int, reserve: int) -> void:
	if mag_ammo_label:
		mag_ammo_label.text = "%02d" % mag
	if reserve_ammo_label:
		reserve_ammo_label.text = "/ %03d" % reserve
	if mag_bar:
		mag_bar.value = mag


func _on_weapon_fired(weapon: WeaponResource) -> void:
	# Add dynamic crosshair bloom on shot
	var recoil_spread = 6.0
	if weapon:
		recoil_spread = 4.0 + (weapon.damage * 0.15)
	crosshair_spread += recoil_spread
	if crosshair:
		crosshair.set("spread_offset", crosshair_spread)
		crosshair.queue_redraw()


func _on_reload_started(duration: float) -> void:
	is_reloading = true
	reload_pulse_time = 0.0
	if reload_label:
		reload_label.visible = true


func _on_reload_completed() -> void:
	is_reloading = false
	if reload_label:
		reload_label.visible = false


func _on_hit_registered(target: Object, damage: float) -> void:
	hitmarker_timer = 0.15
	if hitmarker:
		hitmarker.modulate.a = 1.0

	if hitmarker_sound and sfx_player:
		sfx_player.stream = hitmarker_sound
		sfx_player.pitch_scale = randf_range(0.98, 1.06)
		sfx_player.play()


func show_pickup_notification(text: String) -> void:
	if pickup_label:
		pickup_label.text = text
		pickup_label.modulate.a = 1.0
		pickup_label.position.y = size.y - 180.0
		pickup_banner_timer = 2.0
