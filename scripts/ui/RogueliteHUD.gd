class_name RogueliteHUD
extends Control

@onready var xp_bar: ProgressBar = find_child("XPBar", true, false) as ProgressBar
@onready var level_label: Label = find_child("LevelLabel", true, false) as Label
@onready var xp_text_label: Label = find_child("XPTextLabel", true, false) as Label
@onready var timer_label: Label = find_child("TimerLabel", true, false) as Label
@onready var kills_label: Label = find_child("KillsLabel", true, false) as Label
@onready var diff_label: Label = find_child("DiffLabel", true, false) as Label
@onready var health_bar: ProgressBar = find_child("PlayerHealthBar", true, false) as ProgressBar
@onready var health_label: Label = find_child("PlayerHealthText", true, false) as Label
@onready var upgrades_tray: HBoxContainer = find_child("UpgradesTray", true, false) as HBoxContainer
@onready var event_banner: PanelContainer = find_child("EventBanner", true, false) as PanelContainer
@onready var banner_text: Label = find_child("BannerText", true, false) as Label

var game_manager: GameManager = null
var player: CharacterBody3D = null
var banner_tween: Tween = null

func _ready() -> void:
	_find_references()
	if diff_label:
		diff_label.text = RunSettings.get_difficulty_name()
		diff_label.add_theme_color_override("font_color", RunSettings.get_difficulty_color())


func _process(_delta: float) -> void:
	if not game_manager or not player:
		_find_references()


func _find_references() -> void:
	if not game_manager:
		game_manager = get_tree().root.find_child("GameManager", true, false) as GameManager
		if game_manager:
			game_manager.xp_changed.connect(_on_xp_changed)
			game_manager.kills_changed.connect(_on_kills_changed)
			game_manager.time_changed.connect(_on_time_changed)
			_on_xp_changed(game_manager.current_xp, game_manager.xp_to_next_level, game_manager.current_level)
			_on_kills_changed(game_manager.kill_count)
			_on_time_changed(game_manager.survival_time)

	if not player:
		var players = get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			player = players[0] as CharacterBody3D
			if player:
				var hc = player.find_child("HealthComponent", true, false) as HealthComponent
				if hc:
					hc.health_changed.connect(_on_health_changed)
					_on_health_changed(hc.current_health, hc.max_health)
					
				var up_mgr = player.find_child("UpgradeManager", true, false) as UpgradeManager
				if up_mgr:
					up_mgr.upgrades_updated.connect(_on_upgrades_updated)
					_on_upgrades_updated()


func show_event_banner(text: String, color: Color = Color(1.0, 0.88, 0.25), duration: float = 3.2) -> void:
	if not event_banner or not banner_text:
		return

	if banner_tween:
		banner_tween.kill()

	banner_text.text = text
	banner_text.add_theme_color_override("font_color", color)
	
	event_banner.visible = true
	event_banner.modulate.a = 0.0
	event_banner.scale = Vector2(0.8, 0.8)
	event_banner.pivot_offset = event_banner.size * 0.5

	banner_tween = create_tween()
	banner_tween.tween_property(event_banner, "modulate:a", 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	banner_tween.parallel().tween_property(event_banner, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.tween_interval(duration)
	banner_tween.tween_property(event_banner, "modulate:a", 0.0, 0.35)
	banner_tween.finished.connect(func(): event_banner.visible = false)


func _on_xp_changed(current: int, max_val: int, level: int) -> void:
	if xp_bar:
		xp_bar.max_value = max_val
		xp_bar.value = current
	if level_label:
		level_label.text = "LV %d" % level
	if xp_text_label:
		xp_text_label.text = "%d / %d XP" % [current, max_val]


func _on_kills_changed(kills: int) -> void:
	if kills_label:
		kills_label.text = "💀 %d" % kills


func _on_time_changed(seconds: float) -> void:
	if timer_label:
		var mins = int(seconds / 60.0)
		var secs = int(seconds) % 60
		timer_label.text = "%02d:%02d" % [mins, secs]


func _on_health_changed(current: float, max_val: float) -> void:
	if health_bar:
		health_bar.max_value = max_val
		health_bar.value = current
	if health_label:
		health_label.text = "%d / %d HP" % [int(current), int(max_val)]


func _on_upgrades_updated() -> void:
	if not upgrades_tray or not player:
		return

	# Clear previous icons
	for child in upgrades_tray.get_children():
		child.queue_free()

	var up_mgr = player.find_child("UpgradeManager", true, false) as UpgradeManager
	if not up_mgr:
		return

	for id in up_mgr.acquired_upgrades:
		var lvl = up_mgr.acquired_upgrades[id]
		var up = UpgradeDatabase.get_upgrade(id)
		if not up:
			continue

		var badge = PanelContainer.new()
		badge.custom_minimum_size = Vector2(40, 40)
		
		var style = StyleBoxFlat.new()
		style.bg_color = Color(0.12, 0.14, 0.18, 0.9)
		style.border_color = up.get_rarity_color()
		style.border_width_left = 2
		style.border_width_right = 2
		style.border_width_top = 2
		style.border_width_bottom = 2
		style.corner_radius_top_left = 6
		style.corner_radius_top_right = 6
		style.corner_radius_bottom_left = 6
		style.corner_radius_bottom_right = 6
		badge.add_theme_stylebox_override("panel", style)

		var vbox = VBoxContainer.new()
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		badge.add_child(vbox)

		var title_short = Label.new()
		title_short.text = up.title.substr(0, 3).to_upper()
		title_short.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_short.add_theme_font_size_override("font_size", 10)
		title_short.add_theme_color_override("font_color", up.get_rarity_color())
		vbox.add_child(title_short)

		var lvl_lbl = Label.new()
		lvl_lbl.text = "x%d" % lvl
		lvl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lvl_lbl.add_theme_font_size_override("font_size", 11)
		lvl_lbl.add_theme_color_override("font_color", Color.WHITE)
		vbox.add_child(lvl_lbl)

		badge.tooltip_text = "%s (Level %d)\n%s" % [up.title, lvl, up.get_description_for_level(lvl)]
		upgrades_tray.add_child(badge)
