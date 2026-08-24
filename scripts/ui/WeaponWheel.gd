class_name WeaponWheel
extends Control

signal weapon_selected(index: int)

@export var weapon_manager: WeaponManager
@export var wheel_radius_inner: float = 80.0
@export var wheel_radius_outer: float = 240.0
@export var slow_motion_timescale: float = 0.15
@export var transition_speed: float = 12.0

@export var open_sound: AudioStream = preload("res://assets/audio/ui/wheel_open.wav")
@export var close_sound: AudioStream = preload("res://assets/audio/ui/wheel_close.wav")
@export var hover_sound: AudioStream = preload("res://assets/audio/ui/wheel_hover.wav")

var is_open: bool = false
var selected_index: int = 0
var previous_selected_index: int = -1
var current_anim_alpha: float = 0.0
var sfx_player: AudioStreamPlayer

@onready var center_info_panel: Control = $CenterPanel if has_node("CenterPanel") else null
@onready var title_label: Label = $CenterPanel/WeaponTitle if has_node("CenterPanel/WeaponTitle") else null
@onready var ammo_label: Label = $CenterPanel/AmmoCount if has_node("CenterPanel/AmmoCount") else null
@onready var icon_rect: TextureRect = $CenterPanel/WeaponIcon if has_node("CenterPanel/WeaponIcon") else null
@onready var damage_bar: ProgressBar = $CenterPanel/Stats/DamageBar if has_node("CenterPanel/Stats/DamageBar") else null
@onready var fire_rate_bar: ProgressBar = $CenterPanel/Stats/FireRateBar if has_node("CenterPanel/Stats/FireRateBar") else null

func _ready() -> void:
	visible = false
	modulate.a = 0.0
	process_mode = Node.PROCESS_MODE_ALWAYS

	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "Wheel_SFX"
	sfx_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(sfx_player)


func open_wheel() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.time_scale = slow_motion_timescale
	if weapon_manager:
		selected_index = weapon_manager.current_weapon_index
		previous_selected_index = selected_index

	if open_sound and sfx_player:
		sfx_player.stream = open_sound
		sfx_player.pitch_scale = 1.0
		sfx_player.play()

	queue_redraw()


func close_wheel() -> void:
	if not is_open:
		return
	is_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Engine.time_scale = 1.0

	if close_sound and sfx_player:
		sfx_player.stream = close_sound
		sfx_player.pitch_scale = 1.0
		sfx_player.play()

	if weapon_manager and selected_index >= 0 and selected_index < weapon_manager.inventory.size():
		weapon_manager.equip_weapon(selected_index)
		weapon_selected.emit(selected_index)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("weapon_wheel"):
		open_wheel()
	elif event.is_action_released("weapon_wheel"):
		close_wheel()


func _process(delta: float) -> void:
	# Smooth fade transition
	var target_alpha: float = 1.0 if is_open else 0.0
	current_anim_alpha = lerpf(current_anim_alpha, target_alpha, transition_speed * delta)
	modulate.a = current_anim_alpha

	if not is_open:
		if current_anim_alpha <= 0.01:
			visible = false
		return

	# Handle mouse direction selection
	if not weapon_manager or weapon_manager.inventory.is_empty():
		return

	var count: int = weapon_manager.inventory.size()
	var center: Vector2 = size / 2.0
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var diff: Vector2 = mouse_pos - center

	if diff.length() > 40.0:
		# Angle in radians, offset so top is segment 0
		var angle: float = atan2(diff.y, diff.x) + PI / 2.0
		if angle < 0.0:
			angle += TAU
		var segment_angle: float = TAU / float(count)
		var new_idx: int = int(floor(angle / segment_angle)) % count
		if new_idx != selected_index:
			selected_index = new_idx
			if hover_sound and sfx_player:
				sfx_player.stream = hover_sound
				sfx_player.pitch_scale = randf_range(0.95, 1.05)
				sfx_player.play()
			queue_redraw()

	update_center_panel()
	queue_redraw()


func update_center_panel() -> void:
	if not weapon_manager or weapon_manager.inventory.is_empty():
		return

	if selected_index < 0 or selected_index >= weapon_manager.inventory.size():
		return

	var weapon: WeaponResource = weapon_manager.inventory[selected_index]
	if not weapon:
		return

	if title_label:
		title_label.text = weapon.weapon_name.to_upper()
	if ammo_label:
		ammo_label.text = "%d / %d" % [weapon.current_magazine, weapon.current_reserve_ammo]
	if icon_rect:
		icon_rect.texture = weapon.icon
	if damage_bar:
		damage_bar.value = weapon.damage
	if fire_rate_bar:
		fire_rate_bar.value = 1.0 - clampf(weapon.fire_rate / 1.5, 0.0, 1.0)


func _draw() -> void:
	if not is_open or not weapon_manager:
		return

	var count: int = weapon_manager.inventory.size()
	if count == 0:
		return

	var center: Vector2 = size / 2.0
	var segment_angle: float = TAU / float(count)
	var start_offset: float = -PI / 2.0 - (segment_angle / 2.0)

	for i in range(count):
		var is_selected: bool = (i == selected_index)
		var seg_start: float = start_offset + (i * segment_angle)
		var seg_end: float = seg_start + segment_angle

		# Slice background color
		var bg_color: Color = Color(0.08, 0.08, 0.12, 0.85)
		if is_selected:
			bg_color = Color(0.95, 0.65, 0.1, 0.9)

		# Draw donut segment arc
		draw_donut_segment(center, wheel_radius_inner, wheel_radius_outer, seg_start, seg_end, bg_color)

		# Draw separator line
		var sep_dir: Vector2 = Vector2(cos(seg_start), sin(seg_start))
		draw_line(center + sep_dir * wheel_radius_inner, center + sep_dir * wheel_radius_outer, Color(1, 1, 1, 0.2), 2.0)

		# Draw Weapon Icon in segment center
		var mid_angle: float = seg_start + (segment_angle / 2.0)
		var icon_dist: float = (wheel_radius_inner + wheel_radius_outer) / 2.0
		var icon_pos: Vector2 = center + Vector2(cos(mid_angle), sin(mid_angle)) * icon_dist

		var weapon: WeaponResource = weapon_manager.inventory[i]
		if weapon and weapon.icon:
			var icon_size: Vector2 = Vector2(56, 56)
			var icon_rect_pos: Rect2 = Rect2(icon_pos - icon_size / 2.0, icon_size)
			var icon_tint: Color = Color(1, 1, 1, 1) if is_selected else Color(0.8, 0.8, 0.8, 0.7)
			draw_texture_rect(weapon.icon, icon_rect_pos, false, icon_tint)


func draw_donut_segment(center: Vector2, r_in: float, r_out: float, start_a: float, end_a: float, color: Color) -> void:
	var points_count: int = 16
	var outer_pts: PackedVector2Array = []
	var inner_pts: PackedVector2Array = []

	for j in range(points_count + 1):
		var t: float = float(j) / float(points_count)
		var a: float = lerpf(start_a, end_a, t)
		outer_pts.append(center + Vector2(cos(a), sin(a)) * r_out)
		inner_pts.append(center + Vector2(cos(a), sin(a)) * r_in)

	inner_pts.reverse()
	var poly: PackedVector2Array = outer_pts
	poly.append_array(inner_pts)
	draw_colored_polygon(poly, color)
