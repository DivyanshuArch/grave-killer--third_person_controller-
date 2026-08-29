class_name WeaponResource
extends Resource

@export_group("Identity & Visuals")
@export var weapon_name: String = "Pistol"
@export var icon: Texture2D
@export var weapon_scene: PackedScene
@export var position_offset: Vector3 = Vector3.ZERO
@export var rotation_offset_degrees: Vector3 = Vector3.ZERO
@export var scale_multiplier: Vector3 = Vector3.ONE

@export_group("Firing Stats")
@export var damage: float = 35.0
@export var fire_rate: float = 0.20 # Delay in seconds between shots
@export var range_distance: float = 65.0
@export var is_automatic: bool = false
@export var pellets: int = 1 # Greater than 1 for shotgun spread
@export var spread_angle_degrees: float = 0.0

@export_group("Ammo & Magazine")
@export var magazine_size: int = 25
@export var max_reserve_ammo: int = 400
@export var current_magazine: int = 25
@export var current_reserve_ammo: int = 250
@export var reload_time: float = 1.0

@export_group("Audio & SFX")
@export var shoot_sound: AudioStream
@export var reload_start_sound: AudioStream
@export var reload_finish_sound: AudioStream
@export var empty_click_sound: AudioStream

@export_group("Juice & Effects")
@export var shoot_animation: String = "holding-right-shoot"
@export var shake_intensity: float = 0.25 # Recoil trauma (0.1 - 0.7)
@export var muzzle_flash_color: Color = Color(1.0, 0.85, 0.3)
@export var muzzle_offset: Vector3 = Vector3(0.0, 0.05, -0.4) # Forward tip of gun


func can_shoot() -> bool:
	return current_magazine > 0


func spend_bullet() -> bool:
	if current_magazine > 0:
		current_magazine -= 1
		return true
	return false


func can_reload() -> bool:
	return current_magazine < magazine_size and current_reserve_ammo > 0


func reload() -> int:
	if not can_reload():
		return 0
	var needed: int = magazine_size - current_magazine
	var to_load: int = mini(needed, current_reserve_ammo)
	current_magazine += to_load
	current_reserve_ammo -= to_load
	return to_load


func add_ammo(amount: int) -> int:
	var space: int = max_reserve_ammo - current_reserve_ammo
	var to_add: int = mini(amount, space)
	current_reserve_ammo += to_add
	return to_add
