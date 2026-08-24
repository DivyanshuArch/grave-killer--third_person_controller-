class_name WeaponWheel
extends Control

signal weapon_selected(index: int)

@export var weapon_manager: WeaponManager
@export var wheel_radius_inner: float = 80.0
@export var wheel_radius_outer: float = 240.0
@export var slow_motion_timescale: float = 0.15
@export var transition_speed: float = 12.0

var is_open: bool = false
var selected_index: int = 0
var previous_selected_index: int = -1
var current_anim_alpha: float = 0.0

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


func open_wheel() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Engine.time_scale = slow_motion_timescale
	if weapon_manager:
		selected_index = weapon_manager.current_weapon_index
	queue_redraw()


func close_wheel() -> void:
	if not is_open:
		return
	is_open = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Engine.time_scale = 1.0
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
		fire_rate_bar.value = remap(weapon.fire_rate, 0.05, 1.2, 100.0, 10.0)


func _draw() -> void:
	if not is_open or not weapon_manager or weapon_manager.inventory.is_empty():
		return

	var count: int = weapon_manager.inventory.size()
	var center: Vector2 = size / 2.0
	var segment_angle: float = TAU / float(count)
	var angle_offset: float = -PI / 2.0 # Start from top

	# Draw background dim circle
	draw_circle(center, wheel_radius_outer + 25.0, Color(0.02, 0.04, 0.07, 0.75))

	for i in range(count):
		var start_rad: float = angle_offset + float(i) * segment_angle
		var end_rad: float = start_rad + segment_angle
		var is_selected: bool = (i == selected_index)

		# Draw segment arc
		var base_color: Color = Color(0.08, 0.65, 0.95, 0.9) if is_selected else Color(0.12, 0.16, 0.22, 0.75)
		var border_color: Color = Color(0.3, 0.9, 1.0, 1.0) if is_selected else Color(0.3, 0.35, 0.45, 0.6)
		var r_outer: float = (wheel_radius_outer + 8.0) if is_selected else wheel_radius_outer
		var r_inner: float = wheel_radius_inner

		draw_arc_segment(center, r_inner, r_outer, start_rad + 0.02, end_rad - 0.02, base_color, border_color, is_selected)

		# Draw weapon icon and text at slice mid point
		var mid_angle: float = start_rad + segment_angle / 2.0
		var mid_radius: float = (r_inner + r_outer) / 2.0
		var item_pos: Vector2 = center + Vector2(cos(mid_angle), sin(mid_angle)) * mid_radius

		var weapon: WeaponResource = weapon_manager.inventory[i]
		if weapon:
			if weapon.icon:
				var icon_size: Vector2 = Vector2(48, 48) if not is_selected else Vector2(56, 56)
				var icon_rect_pos: Rect2 = Rect2(item_pos - icon_size / 2.0, icon_size)
				var icon_color: Color = Color.WHITE if is_selected else Color(0.75, 0.8, 0.85, 0.85)
				draw_texture_rect(weapon.icon, icon_rect_pos, false, icon_color)

			var font := ThemeDB.fallback_font
			var font_size: int = 14 if not is_selected else 16
			var ammo_str: String = "%d" % weapon.current_magazine
			var text_pos: Vector2 = item_pos + Vector2(-15, 30)
			draw_string(font, text_pos, ammo_str, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, Color.WHITE if is_selected else Color(0.7, 0.75, 0.8))

	# Draw inner core ring
	draw_circle(center, wheel_radius_inner - 2.0, Color(0.04, 0.06, 0.1, 0.95))
	draw_arc(center, wheel_radius_inner - 2.0, 0, TAU, 64, Color(0.2, 0.8, 1.0, 0.8), 2.5)


func draw_arc_segment(center: Vector2, inner_r: float, outer_r: float, start_a: float, end_a: float, fill_color: Color, outline_color: Color, is_highlighted: bool) -> void:
	var points := PackedVector2Array()
	var steps: int = 24
	
	# Outer edge
	for step in range(steps + 1):
		var a: float = lerpf(start_a, end_a, float(step) / float(steps))
		points.append(center + Vector2(cos(a), sin(a)) * outer_r)

	# Inner edge
	for step in range(steps, -1, -1):
		var a: float = lerpf(start_a, end_a, float(step) / float(steps))
		points.append(center + Vector2(cos(a), sin(a)) * inner_r)

	draw_polygon(points, [fill_color])

	# Draw border line
	for j in range(points.size()):
		var p1 := points[j]
		var p2 := points[(j + 1) % points.size()]
		draw_line(p1, p2, outline_color, 2.0 if not is_highlighted else 3.5)
