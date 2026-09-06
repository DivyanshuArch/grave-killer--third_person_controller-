class_name MobileControls
extends Control

var current_nearby_vehicle: Node3D = null

@onready var joystick: MobileVirtualJoystick = find_child("VirtualJoystick", true, false) as MobileVirtualJoystick
@onready var enter_vehicle_button: TouchScreenButton = find_child("EnterVehicleButton", true, false) as TouchScreenButton
@export var is_visible:bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = is_visible


	if enter_vehicle_button:
		enter_vehicle_button.visible = false
		enter_vehicle_button.pressed.connect(_on_enter_vehicle_pressed)


func show_vehicle_enter_button(car: Node3D) -> void:
	current_nearby_vehicle = car
	if enter_vehicle_button:
		enter_vehicle_button.visible = true


func hide_vehicle_enter_button() -> void:
	current_nearby_vehicle = null
	if enter_vehicle_button:
		enter_vehicle_button.visible = false


func _on_enter_vehicle_pressed() -> void:
	if is_instance_valid(current_nearby_vehicle) and current_nearby_vehicle.has_method("enter_vehicle"):
		var players = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			var player = players[0] as CharacterBody3D
			if player:
				current_nearby_vehicle.enter_vehicle(player)
				hide_vehicle_enter_button()
