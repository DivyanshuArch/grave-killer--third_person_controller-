class_name UpgradeChoiceUI
extends Control

signal upgrade_selected(upgrade: UpgradeData)

@export var hover_sound: AudioStream = preload("res://assets/audio/ui/wheel_hover.wav")
@export var select_sound: AudioStream = preload("res://assets/audio/ui/wheel_close.wav")

@onready var cards_container: HBoxContainer = find_child("CardsContainer", true, false) as HBoxContainer

var current_choices: Array[UpgradeData] = []
var player_upgrades: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("upgrade_ui")
	visible = false


func open_upgrade_selection(current_upgrades: Dictionary) -> void:
	player_upgrades = current_upgrades
	current_choices = UpgradeDatabase.get_random_upgrade_choices(3, current_upgrades)
	
	if current_choices.is_empty():
		var gm = get_tree().root.find_child("GameManager", true, false)
		if gm and gm.has_method("on_upgrade_chosen"):
			gm.on_upgrade_chosen(null)
		visible = false
		return

	_populate_cards()
	visible = true


func _populate_cards() -> void:
	if not cards_container:
		return

	for child in cards_container.get_children():
		child.queue_free()

	for up in current_choices:
		var card = _create_card_node(up)
		cards_container.add_child(card)


func _create_card_node(upgrade: UpgradeData) -> Control:
	var current_lvl: int = player_upgrades.get(upgrade.id, 0)
	var next_lvl: int = current_lvl + 1
	var is_new: bool = current_lvl == 0

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(260, 360)
	panel.pivot_offset = Vector2(130, 180)
	
	var r_color = upgrade.get_rarity_color()
	
	# Modern Sleek Glass Card
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.09, 0.13, 0.94)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = r_color * Color(1, 1, 1, 0.6)
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.shadow_color = r_color * Color(1, 1, 1, 0.2)
	style.shadow_size = 10
	panel.add_theme_stylebox_override("panel", style)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Rarity Pill Container
	var pill_panel = PanelContainer.new()
	var pill_style = StyleBoxFlat.new()
	pill_style.bg_color = r_color * Color(0.2, 0.2, 0.2, 0.5)
	pill_style.corner_radius_top_left = 10
	pill_style.corner_radius_top_right = 10
	pill_style.corner_radius_bottom_left = 10
	pill_style.corner_radius_bottom_right = 10
	pill_panel.add_theme_stylebox_override("panel", pill_style)
	pill_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	
	var pill_margin = MarginContainer.new()
	pill_margin.add_theme_constant_override("margin_left", 12)
	pill_margin.add_theme_constant_override("margin_right", 12)
	pill_margin.add_theme_constant_override("margin_top", 3)
	pill_margin.add_theme_constant_override("margin_bottom", 3)
	pill_panel.add_child(pill_margin)

	var rarity_label = Label.new()
	rarity_label.text = upgrade.get_rarity_name()
	rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rarity_label.add_theme_color_override("font_color", r_color)
	rarity_label.add_theme_font_size_override("font_size", 11)
	pill_margin.add_child(rarity_label)
	vbox.add_child(pill_panel)

	# Title
	var title_lbl = Label.new()
	title_lbl.text = upgrade.title
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	vbox.add_child(title_lbl)

	# Level Badge
	var lvl_lbl = Label.new()
	lvl_lbl.text = "NEW" if is_new else "LEVEL %d → %d" % [current_lvl, next_lvl]
	lvl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lvl_lbl.add_theme_color_override("font_color", Color(0.3, 0.9, 0.5) if is_new else Color(0.9, 0.75, 0.3))
	lvl_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(lvl_lbl)

	# Description
	var desc_lbl = Label.new()
	desc_lbl.text = upgrade.get_description_for_level(next_lvl)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
	vbox.add_child(desc_lbl)

	# Select Button
	var btn = Button.new()
	btn.text = "SELECT"
	btn.custom_minimum_size = Vector2(0, 42)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_ALL
	
	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = r_color * Color(0.35, 0.35, 0.35, 0.9)
	btn_style.border_width_left = 1
	btn_style.border_width_top = 1
	btn_style.border_width_right = 1
	btn_style.border_width_bottom = 1
	btn_style.border_color = r_color
	btn_style.corner_radius_top_left = 10
	btn_style.corner_radius_top_right = 10
	btn_style.corner_radius_bottom_left = 10
	btn_style.corner_radius_bottom_right = 10
	btn.add_theme_stylebox_override("normal", btn_style)
	
	btn.pressed.connect(func(): _on_select_pressed(upgrade))
	btn.mouse_entered.connect(func(): _on_card_hover(panel))
	btn.mouse_exited.connect(func(): _on_card_unhover(panel))
	vbox.add_child(btn)

	return panel


func _on_card_hover(panel: PanelContainer) -> void:
	if hover_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = hover_sound
		audio.pitch_scale = randf_range(1.05, 1.2)
		add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)
		
	var tween = create_tween()
	tween.tween_property(panel, "scale", Vector2(1.05, 1.05), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_card_unhover(panel: PanelContainer) -> void:
	var tween = create_tween()
	tween.tween_property(panel, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_select_pressed(upgrade: UpgradeData) -> void:
	if select_sound:
		var audio := AudioStreamPlayer.new()
		audio.stream = select_sound
		audio.pitch_scale = 1.1
		get_tree().root.add_child(audio)
		audio.play()
		audio.finished.connect(audio.queue_free)

	visible = false
	upgrade_selected.emit(upgrade)

	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("on_upgrade_chosen"):
		gm.on_upgrade_chosen(upgrade)
