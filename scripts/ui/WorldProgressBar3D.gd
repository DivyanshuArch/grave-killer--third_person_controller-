class_name WorldProgressBar3D
extends Node3D

@onready var sprite: Sprite3D = $Sprite3D
@onready var sub_viewport: SubViewport = $SubViewport
@onready var progress_bar: ProgressBar = $SubViewport/Control/ProgressBar
@onready var status_label: Label = $SubViewport/Control/StatusLabel
@onready var bg_panel: Panel = $SubViewport/Control/Background

var pulse_time: float = 0.0

func _ready() -> void:
	visible = false
	if sub_viewport and sprite:
		sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		sprite.texture = sub_viewport.get_texture()


func _process(delta: float) -> void:
	if not visible:
		return

	pulse_time += delta * 6.0


func update_status(current: float, max_val: float, text: String, is_revive_mode: bool = false) -> void:
	if not visible:
		visible = true

	if progress_bar:
		progress_bar.max_value = max_val
		progress_bar.value = current

		# Style fill color
		var ratio = clampf(current / max(max_val, 0.01), 0.0, 1.0)
		var fill_style = StyleBoxFlat.new()
		fill_style.corner_radius_top_left = 6
		fill_style.corner_radius_top_right = 6
		fill_style.corner_radius_bottom_right = 6
		fill_style.corner_radius_bottom_left = 6

		if is_revive_mode:
			fill_style.bg_color = Color(0.2, 0.95, 0.4, 0.95) # Emerald heal
		else:
			# Bleedout: Green -> Yellow -> Critical Red
			if ratio > 0.5:
				fill_style.bg_color = Color(0.95, 0.8, 0.2, 0.95)
			else:
				var pulse = (sin(pulse_time) + 1.0) * 0.5
				fill_style.bg_color = Color(1.0, 0.15 + pulse * 0.2, 0.15, 0.95)

		progress_bar.add_theme_stylebox_override("fill", fill_style)

	if status_label:
		status_label.text = text


func hide_bar() -> void:
	visible = false
