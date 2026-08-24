class_name CrosshairDraw
extends Control

@export var gun_hud: GunHUD
@export var line_length: float = 8.0
@export var line_thickness: float = 2.0
@export var crosshair_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var center_dot: bool = true

func _draw() -> void:
	var center: Vector2 = size / 2.0
	var spread: float = gun_hud.crosshair_spread if gun_hud else 8.0

	if center_dot:
		draw_circle(center, 1.5, crosshair_color)

	# Top
	draw_line(center - Vector2(0, spread), center - Vector2(0, spread + line_length), crosshair_color, line_thickness)
	# Bottom
	draw_line(center + Vector2(0, spread), center + Vector2(0, spread + line_length), crosshair_color, line_thickness)
	# Left
	draw_line(center - Vector2(spread, 0), center - Vector2(spread + line_length, 0), crosshair_color, line_thickness)
	# Right
	draw_line(center + Vector2(spread, 0), center + Vector2(spread + line_length, 0), crosshair_color, line_thickness)
