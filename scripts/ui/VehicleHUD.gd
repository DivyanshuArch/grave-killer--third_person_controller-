class_name VehicleHUD
extends Control

@onready var speed_label: Label = find_child("SpeedLabel", true, false) as Label
@onready var health_bar: ProgressBar = find_child("HealthBar", true, false) as ProgressBar
@onready var nitro_bar: ProgressBar = find_child("NitroBar", true, false) as ProgressBar
@onready var gear_label: Label = find_child("GearLabel", true, false) as Label
@onready var mobile_controls: Control = find_child("VehicleMobileControls", true, false) as Control

var target_vehicle: Node3D = null

func _ready() -> void:
	add_to_group("vehicle_hud")
	visible = false
	if mobile_controls:
		mobile_controls.visible = false


func setup(vehicle: Node3D) -> void:
	target_vehicle = vehicle
	visible = true
	if mobile_controls:
		if mobile_controls.has_method("setup"):
			mobile_controls.setup(vehicle)
		else:
			mobile_controls.visible = true


func hide_hud() -> void:
	visible = false
	target_vehicle = null
	if mobile_controls:
		mobile_controls.visible = false


func _process(_delta: float) -> void:
	if not visible or not is_instance_valid(target_vehicle):
		return

	if "current_speed_kmh" in target_vehicle and speed_label:
		var spd = int(target_vehicle.current_speed_kmh)
		speed_label.text = "%d KM/H" % spd

	if "nitro_amount" in target_vehicle and nitro_bar:
		nitro_bar.value = target_vehicle.nitro_amount

	if "current_health" in target_vehicle and "max_health" in target_vehicle and health_bar:
		health_bar.max_value = target_vehicle.max_health
		health_bar.value = target_vehicle.current_health

	if "current_gear_str" in target_vehicle and gear_label:
		gear_label.text = target_vehicle.current_gear_str
