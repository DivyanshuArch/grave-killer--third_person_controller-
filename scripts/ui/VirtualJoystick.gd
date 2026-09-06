class_name MobileVirtualJoystick
extends Control

enum JoystickMode { FIXED, DYNAMIC }
enum VisibilityMode { ALWAYS, TOUCHSCREEN_ONLY }

@export var action_left: StringName = &"move_left"
@export var action_right: StringName = &"move_right"
@export var action_up: StringName = &"move_up"
@export var action_down: StringName = &"move_down"

@export var clamp_zone_size: float = 75.0
@export var deadzone_size: float = 0.15
@export var joystick_mode: JoystickMode = JoystickMode.FIXED
@export var visibility_mode: VisibilityMode = VisibilityMode.ALWAYS

@export var base_texture: Texture2D = preload("res://assets/mobile-controls-ui/Vector/Style A/joystick_circle_pad_a.svg")
@export var nub_texture: Texture2D = preload("res://assets/mobile-controls-ui/Vector/Style A/joystick_circle_nub_a.svg")

var output_vector: Vector2 = Vector2.ZERO
var touch_index: int = -1
var is_pressed: bool = false
var base_center: Vector2 = Vector2.ZERO

@onready var base_node: TextureRect = $Base if has_node("Base") else null
@onready var nub_node: TextureRect = $Base/Nub if has_node("Base/Nub") else null

signal joystick_vector_changed(vector: Vector2)

func _ready() -> void:
	if visibility_mode == VisibilityMode.TOUCHSCREEN_ONLY and not DisplayServer.is_touchscreen_available():
		visible = false
		return

	_setup_nodes()
	_reset_joystick()


func _setup_nodes() -> void:
	if not base_node:
		base_node = TextureRect.new()
		base_node.name = "Base"
		add_child(base_node)

	base_node.texture = base_texture
	base_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	base_node.custom_minimum_size = Vector2(160, 160)
	base_node.size = Vector2(160, 160)
	base_node.pivot_offset = base_node.size * 0.5
	base_node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if not nub_node:
		nub_node = TextureRect.new()
		nub_node.name = "Nub"
		base_node.add_child(nub_node)

	nub_node.texture = nub_texture
	nub_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nub_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nub_node.custom_minimum_size = Vector2(80, 80)
	nub_node.size = Vector2(80, 80)
	nub_node.pivot_offset = nub_node.size * 0.5
	nub_node.mouse_filter = Control.MOUSE_FILTER_IGNORE

	base_center = base_node.size * 0.5
	nub_node.position = base_center - (nub_node.size * 0.5)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		if event.pressed:
			if _is_point_inside_joystick(event.position):
				_start_touch(event.index, event.position)
		elif event.index == touch_index:
			_release_touch()

	elif event is InputEventScreenDrag:
		if event.index == touch_index:
			_update_drag(event.position)


func _is_point_inside_joystick(point: Vector2) -> bool:
	if joystick_mode == JoystickMode.DYNAMIC:
		# Accept touch in left half of screen
		return point.x < (get_viewport_rect().size.x * 0.5)
	else:
		var base_global_center = base_node.global_position + (base_node.size * 0.5)
		return point.distance_to(base_global_center) <= clamp_zone_size * 1.5


func _start_touch(idx: int, pos: Vector2) -> void:
	touch_index = idx
	is_pressed = true

	if joystick_mode == JoystickMode.DYNAMIC:
		var local_p = pos - global_position
		base_node.position = local_p - (base_node.size * 0.5)

	_update_drag(pos)


func _update_drag(pos: Vector2) -> void:
	var base_global_center = base_node.global_position + (base_node.size * 0.5)
	var diff = pos - base_global_center

	var dist = diff.length()
	if dist > clamp_zone_size:
		diff = diff.normalized() * clamp_zone_size

	var raw_vector = diff / clamp_zone_size
	if raw_vector.length() < deadzone_size:
		output_vector = Vector2.ZERO
	else:
		output_vector = raw_vector

	if nub_node:
		nub_node.position = (base_node.size * 0.5) + diff - (nub_node.size * 0.5)

	_apply_input_actions(output_vector)
	joystick_vector_changed.emit(output_vector)


func _release_touch() -> void:
	touch_index = -1
	is_pressed = false
	output_vector = Vector2.ZERO
	_reset_joystick()
	_apply_input_actions(Vector2.ZERO)
	joystick_vector_changed.emit(Vector2.ZERO)


func _reset_joystick() -> void:
	if base_node and nub_node:
		nub_node.position = (base_node.size * 0.5) - (nub_node.size * 0.5)


func _apply_input_actions(vec: Vector2) -> void:
	# Horizontal actions
	if vec.x < -deadzone_size:
		Input.action_press(action_left, absf(vec.x))
		Input.action_release(action_right)
	elif vec.x > deadzone_size:
		Input.action_press(action_right, vec.x)
		Input.action_release(action_left)
	else:
		Input.action_release(action_left)
		Input.action_release(action_right)

	# Vertical actions
	if vec.y < -deadzone_size:
		Input.action_press(action_up, absf(vec.y))
		Input.action_release(action_down)
	elif vec.y > deadzone_size:
		Input.action_press(action_down, vec.y)
		Input.action_release(action_up)
	else:
		Input.action_release(action_up)
		Input.action_release(action_down)
