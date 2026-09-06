class_name RogueliteHUD
extends Control

@onready var xp_bar: ProgressBar = find_child("XPBar", true, false) as ProgressBar
@onready var level_label: Label = find_child("LevelLabel", true, false) as Label
@onready var xp_text_label: Label = find_child("XPTextLabel", true, false) as Label
@onready var timer_label: Label = find_child("TimerLabel", true, false) as Label
@onready var kills_label: Control = find_child("KillsLabel", true, false) as Control
@onready var coins_label: Control = find_child("CoinsLabel", true, false) as Control
@onready var diff_label: Label = find_child("DiffLabel", true, false) as Label
@onready var health_bar: ProgressBar = find_child("PlayerHealthBar", true, false) as ProgressBar
@onready var health_label: Label = find_child("PlayerHealthText", true, false) as Label
@onready var upgrades_tray: HBoxContainer = find_child("UpgradesTray", true, false) as HBoxContainer
@onready var event_banner: PanelContainer = find_child("EventBanner", true, false) as PanelContainer
@onready var banner_text: Control = find_child("BannerText", true, false) as Control
@onready var boss_panel: PanelContainer = find_child("BossHealthPanel", true, false) as PanelContainer
@onready var boss_name_label: Control = find_child("BossNameLabel", true, false) as Control
@onready var boss_title_label: Label = find_child("BossTitleLabel", true, false) as Label
@onready var boss_health_bar: ProgressBar = find_child("BossHealthBar", true, false) as ProgressBar
@onready var heal_button: Button = find_child("HealButton", true, false) as Button
@onready var heal_progress_bar: ProgressBar = find_child("HealProgressBar", true, false) as ProgressBar
@onready var damage_flash: ColorRect = find_child("DamageFlash", true, false) as ColorRect
@onready var mobile_controls: MobileControls = find_child("MobileControls", true, false) as MobileControls

var game_manager: GameManager = null
var player: CharacterBody3D = null
var banner_tween: Tween = null
var boss_tween: Tween = null
var active_boss: Node = null
var flash_tween: Tween = null
var health_shake_tween: Tween = null

var dev_console: DevConsoleUI = null

func _ready() -> void:
	_find_references()
	if diff_label:
		diff_label.text = RunSettings.get_difficulty_name()
		diff_label.add_theme_color_override("font_color", RunSettings.get_difficulty_color())

	if heal_button:
		heal_button.pressed.connect(_on_heal_button_pressed)

	# Initialize Developer Console Panel (accessible via F1 or ~ key)
	dev_console = DevConsoleUI.new()
	dev_console.name = "DevConsoleUI"
	add_child(dev_console)


func _on_heal_button_pressed() -> void:
	if player and player.has_method("use_heal_ability"):
		player.use_heal_ability()


func _process(_delta: float) -> void:
	if not game_manager or not player:
		_find_references()

	_update_heal_widget()


func _update_heal_widget() -> void:
	if not player or not heal_button or not heal_progress_bar:
		return

	var cd_timer = float(player.get("heal_cooldown_timer")) if "heal_cooldown_timer" in player else 0.0
	var max_cd = float(player.get("heal_cooldown")) if "heal_cooldown" in player else 16.0

	heal_progress_bar.max_value = max_cd

	if cd_timer > 0.0:
		heal_button.disabled = true
		heal_button.text = "[Q] %.1fs" % cd_timer
		heal_button.icon = preload("res://assets/icons/ui/hourglass.svg")
		heal_button.expand_icon = true
		heal_button.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		heal_progress_bar.value = max_cd - cd_timer
	else:
		heal_button.disabled = false
		heal_button.text = "[Q] HEAL (+45)"
		heal_button.icon = preload("res://assets/icons/ui/plus.svg")
		heal_button.expand_icon = true
		heal_button.add_theme_color_override("font_color", Color(0.2, 1.0, 0.4))
		heal_progress_bar.value = max_cd


func _find_references() -> void:
	if not game_manager:
		game_manager = get_tree().root.find_child("GameManager", true, false) as GameManager
		if game_manager:
			game_manager.xp_changed.connect(_on_xp_changed)
			game_manager.coins_changed.connect(_on_coins_changed)
			game_manager.kills_changed.connect(_on_kills_changed)
			game_manager.time_changed.connect(_on_time_changed)
			_on_xp_changed(game_manager.current_xp, game_manager.xp_to_next_level, game_manager.current_level)
			_on_coins_changed(game_manager.current_coins)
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

	var bbcode_str = EmojiHelper.emoji_to_bbcode(text, 22)
	if banner_text is RichTextLabel:
		banner_text.clear()
		banner_text.append_text("[center][color=#%s]%s[/color][/center]" % [color.to_html(false), bbcode_str])
	elif banner_text is Label:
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


func _on_coins_changed(coins: int) -> void:
	if coins_label:
		if coins_label is RichTextLabel:
			coins_label.clear()
			coins_label.append_text("[img width=16 height=16]res://assets/icons/ui/gold.svg[/img] %d" % coins)
		elif coins_label is Label:
			coins_label.text = "%d" % coins


func _on_kills_changed(kills: int) -> void:
	if kills_label:
		if kills_label is RichTextLabel:
			kills_label.clear()
			kills_label.append_text("[img width=16 height=16]res://assets/icons/ui/skull.svg[/img] %d" % kills)
		elif kills_label is Label:
			kills_label.text = "%d" % kills


func _on_time_changed(seconds: float) -> void:
	if timer_label:
		var mins = int(seconds / 60.0)
		var secs = int(seconds) % 60
		timer_label.text = "%02d:%02d" % [mins, secs]


func _on_health_changed(current: float, max_val: float) -> void:
	if health_bar:
		var previous_val = health_bar.value
		if current < previous_val and previous_val > 0.0:
			trigger_damage_effect(previous_val - current, max_val)
		health_bar.max_value = max_val
		health_bar.value = current
	if health_label:
		health_label.text = "%d / %d HP" % [int(current), int(max_val)]


func trigger_damage_effect(dmg_amount: float, max_hp: float) -> void:
	if damage_flash:
		if flash_tween:
			flash_tween.kill()
		damage_flash.visible = true
		var intensity = clampf((dmg_amount / maxf(max_hp, 1.0)) * 2.5, 0.25, 0.65)
		damage_flash.color = Color(0.9, 0.05, 0.05, intensity)

		flash_tween = create_tween()
		flash_tween.tween_property(damage_flash, "color:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		flash_tween.finished.connect(func(): if damage_flash: damage_flash.visible = false)

	if health_bar:
		if health_shake_tween:
			health_shake_tween.kill()
		var orig_pivot = health_bar.pivot_offset
		health_bar.pivot_offset = health_bar.size * 0.5
		health_shake_tween = create_tween()
		health_shake_tween.tween_property(health_bar, "scale", Vector2(1.08, 1.08), 0.06).set_trans(Tween.TRANS_QUAD)
		health_shake_tween.tween_property(health_bar, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		health_shake_tween.finished.connect(func(): if health_bar: health_bar.pivot_offset = orig_pivot)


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


func register_active_boss(boss: Node) -> void:
	if not is_instance_valid(boss):
		return
	active_boss = boss
	
	if not boss_panel:
		return

	if "boss_name" in boss and boss_name_label:
		var bname = str(boss.get("boss_name")).to_upper()
		if boss_name_label is RichTextLabel:
			boss_name_label.clear()
			boss_name_label.append_text("[img width=18 height=18]res://assets/icons/ui/crown.svg[/img] %s" % bname)
		elif boss_name_label is Label:
			boss_name_label.text = bname
		if "boss_theme_color" in boss:
			boss_name_label.add_theme_color_override("default_color" if boss_name_label is RichTextLabel else "font_color", boss.get("boss_theme_color"))
	
	if "boss_title" in boss and boss_title_label:
		boss_title_label.text = str(boss.get("boss_title")).to_upper()

	var hc = boss.find_child("HealthComponent", true, false) as HealthComponent
	if hc and boss_health_bar:
		boss_health_bar.max_value = hc.max_health
		boss_health_bar.value = hc.current_health
		
		if not hc.health_changed.is_connected(_on_boss_health_update):
			hc.health_changed.connect(_on_boss_health_update)

	# Animate Boss Panel Entrance
	boss_panel.visible = true
	boss_panel.modulate.a = 0.0
	boss_panel.scale = Vector2(0.85, 0.85)
	boss_panel.pivot_offset = boss_panel.size * 0.5

	if boss_tween:
		boss_tween.kill()
	boss_tween = create_tween()
	boss_tween.tween_property(boss_panel, "modulate:a", 1.0, 0.3)
	boss_tween.parallel().tween_property(boss_panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_boss_health_update(current: float, max_val: float) -> void:
	if not boss_health_bar:
		return
	boss_health_bar.max_value = max_val
	var tw = create_tween()
	tw.tween_property(boss_health_bar, "value", current, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func on_boss_defeated(boss: Node) -> void:
	var b_name = boss.get("boss_name") if "boss_name" in boss else "BOSS"
	show_event_banner("⭐ %s VANQUISHED • GLORY CLAIMED!" % str(b_name).to_upper(), Color(1.0, 0.88, 0.25), 4.5)

	if boss_panel:
		if boss_tween:
			boss_tween.kill()
		boss_tween = create_tween()
		boss_tween.tween_property(boss_panel, "modulate:a", 0.0, 0.4)
		boss_tween.finished.connect(func(): boss_panel.visible = false)


func show_vehicle_prompt(car: Node3D) -> void:
	if not mobile_controls:
		mobile_controls = find_child("MobileControls", true, false) as MobileControls
	if mobile_controls and mobile_controls.has_method("show_vehicle_enter_button"):
		mobile_controls.show_vehicle_enter_button(car)


func hide_vehicle_prompt() -> void:
	if not mobile_controls:
		mobile_controls = find_child("MobileControls", true, false) as MobileControls
	if mobile_controls and mobile_controls.has_method("hide_vehicle_enter_button"):
		mobile_controls.hide_vehicle_enter_button()
