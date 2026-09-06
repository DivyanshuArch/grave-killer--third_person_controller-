class_name VehicleMobileControls
extends Control

var vehicle: Node3D = null

@onready var exit_button: TouchScreenButton = find_child("ExitButton", true, false) as TouchScreenButton
@onready var horn_button: TouchScreenButton = find_child("HornButton", true, false) as TouchScreenButton

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	if exit_button:
		exit_button.pressed.connect(_on_exit_pressed)
	if horn_button:
		horn_button.pressed.connect(_on_horn_pressed)


func setup(v: Node3D) -> void:
	vehicle = v
#	visible = true


func _on_exit_pressed() -> void:
	if is_instance_valid(vehicle) and vehicle.has_method("exit_vehicle"):
		vehicle.exit_vehicle()


func _on_horn_pressed() -> void:
	if is_instance_valid(vehicle):
		var horn_snd = vehicle.get("horn_sound")
		var sfx = vehicle.get("sfx_player")
		if horn_snd and sfx:
			sfx.stream = horn_snd
			sfx.pitch_scale = 1.4
			sfx.play()
