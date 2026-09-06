class_name DevConsoleUI
extends Control

signal dev_console_toggled(is_open: bool)

@onready var panel: PanelContainer = null
var is_open: bool = false
var spawn_multiplier: int = 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	_build_ui()
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F1 or event.keycode == KEY_QUOTELEFT:
			toggle_console()


func toggle_console() -> void:
	is_open = not is_open
	visible = is_open
	
	if is_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		
	dev_console_toggled.emit(is_open)


func _build_ui() -> void:
	panel = PanelContainer.new()
	panel.name = "DevPanel"
	panel.custom_minimum_size = Vector2(340, 520)
	panel.position = Vector2(20, 60)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	
	# Modern Dark Glass Style
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.08, 0.12, 0.95)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.2, 0.8, 1.0, 0.8)
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.shadow_color = Color(0, 0, 0, 0.4)
	style.shadow_size = 12
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(310, 480)
	margin.add_child(scroll)

	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(vbox)

	# --- Header ---
	var header_hbox = HBoxContainer.new()
	var title = Label.new()
	title.text = "🛠️ DEV CHEAT CONSOLE"
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", Color(0.2, 0.9, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hbox.add_child(title)

	var close_btn = Button.new()
	close_btn.text = "✖"
	close_btn.custom_minimum_size = Vector2(28, 28)
	close_btn.pressed.connect(func(): toggle_console())
	header_hbox.add_child(close_btn)
	vbox.add_child(header_hbox)

	var hsep1 = HSeparator.new()
	vbox.add_child(hsep1)

	# --- Section 1: Progression & EP ---
	_add_section_header(vbox, "✨ EP, COINS & PROGRESSION")
	
	var ep_hbox = HBoxContainer.new()
	ep_hbox.add_theme_constant_override("separation", 6)
	
	var add_100_ep_btn = _create_btn("+100 EP", func(): _add_ep(100))
	var add_1000_ep_btn = _create_btn("+1000 EP", func(): _add_ep(1000))
	var level_up_btn = _create_btn("⚡ Level Up", func(): _trigger_level_up())
	
	ep_hbox.add_child(add_100_ep_btn)
	ep_hbox.add_child(add_1000_ep_btn)
	ep_hbox.add_child(level_up_btn)
	vbox.add_child(ep_hbox)

	var coin_hbox = HBoxContainer.new()
	coin_hbox.add_theme_constant_override("separation", 6)
	
	var add_100_coin_btn = _create_btn("🪙 +100 Coins", func(): _add_coins(100), Color(0.3, 0.25, 0.1, 0.9))
	var add_1000_coin_btn = _create_btn("💰 +1000 Coins", func(): _add_coins(1000), Color(0.4, 0.35, 0.1, 0.9))
	
	coin_hbox.add_child(add_100_coin_btn)
	coin_hbox.add_child(add_1000_coin_btn)
	vbox.add_child(coin_hbox)

	# --- Section 2: Enemy Spawning ---
	_add_section_header(vbox, "👾 ENEMY SPAWNER")

	var count_hbox = HBoxContainer.new()
	var count_lbl = Label.new()
	count_lbl.text = "Spawn Count:"
	count_lbl.add_theme_font_size_override("font_size", 12)
	count_hbox.add_child(count_lbl)

	var btn_1x = _create_btn("1x", func(): spawn_multiplier = 1)
	var btn_5x = _create_btn("5x", func(): spawn_multiplier = 5)
	var btn_10x = _create_btn("10x", func(): spawn_multiplier = 10)
	count_hbox.add_child(btn_1x)
	count_hbox.add_child(btn_5x)
	count_hbox.add_child(btn_10x)
	vbox.add_child(count_hbox)

	var spawn_grid = GridContainer.new()
	spawn_grid.columns = 2
	spawn_grid.add_theme_constant_override("h_separation", 6)
	spawn_grid.add_theme_constant_override("v_separation", 6)

	spawn_grid.add_child(_create_btn("🧟 Zombie", func(): _spawn_enemy("zombie")))
	spawn_grid.add_child(_create_btn("🏃 Runner", func(): _spawn_enemy("runner")))
	spawn_grid.add_child(_create_btn("👻 Ghost", func(): _spawn_enemy("ghost")))
	spawn_grid.add_child(_create_btn("🎯 Shooter", func(): _spawn_enemy("shooter")))
	spawn_grid.add_child(_create_btn("🛡️ Knight", func(): _spawn_enemy("knight")))
	spawn_grid.add_child(_create_btn("💀 Necromancer", func(): _spawn_enemy("necromancer")))
	spawn_grid.add_child(_create_btn("💣 Bomber", func(): _spawn_enemy("bomber")))
	spawn_grid.add_child(_create_btn("👑 Warlord Boss", func(): _spawn_enemy("boss_warlord")))
	vbox.add_child(spawn_grid)

	# --- Section 3: AI & Combat Control ---
	_add_section_header(vbox, "⚔️ AI & COMBAT CONTROL")

	var combat_hbox1 = HBoxContainer.new()
	combat_hbox1.add_theme_constant_override("separation", 6)
	
	var kill_all_btn = _create_btn("🔥 KILL ALL ENEMIES", func(): _kill_all_enemies(), Color(0.9, 0.25, 0.25))
	combat_hbox1.add_child(kill_all_btn)
	vbox.add_child(combat_hbox1)

	var freeze_btn = CheckButton.new()
	freeze_btn.text = "❄️ Freeze Enemy AI"
	freeze_btn.button_pressed = AIAgent.global_debug_freeze
	freeze_btn.toggled.connect(func(toggled):
		AIAgent.global_debug_freeze = toggled
	)
	vbox.add_child(freeze_btn)

	var god_btn = CheckButton.new()
	god_btn.text = "🛡️ God Mode (Invincible)"
	god_btn.toggled.connect(func(toggled):
		_set_god_mode(toggled)
	)
	vbox.add_child(god_btn)

	# --- Section 4: Player & Utility Cheats ---
	_add_section_header(vbox, "💊 PLAYER & UTILITIES")

	var util_grid = GridContainer.new()
	util_grid.columns = 2
	util_grid.add_theme_constant_override("h_separation", 6)
	util_grid.add_theme_constant_override("v_separation", 6)

	util_grid.add_child(_create_btn("❤️ Full Heal", func(): _heal_player()))
	util_grid.add_child(_create_btn("🔫 Refill Ammo", func(): _refill_ammo()))
	util_grid.add_child(_create_btn("🎁 Open Upgrades", func(): _open_upgrades()))
	util_grid.add_child(_create_btn("⚡ Max Upgrades", func(): _max_all_upgrades()))
	vbox.add_child(util_grid)

	# Time Scale Selector
	var speed_hbox = HBoxContainer.new()
	var speed_lbl = Label.new()
	speed_lbl.text = "Game Speed:"
	speed_lbl.add_theme_font_size_override("font_size", 12)
	speed_hbox.add_child(speed_lbl)

	speed_hbox.add_child(_create_btn("1x", func(): Engine.time_scale = 1.0))
	speed_hbox.add_child(_create_btn("2x", func(): Engine.time_scale = 2.0))
	speed_hbox.add_child(_create_btn("4x", func(): Engine.time_scale = 4.0))
	vbox.add_child(speed_hbox)


func _add_section_header(vbox: VBoxContainer, text: String) -> void:
	var lbl = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.9, 0.75, 0.3))
	vbox.add_child(lbl)


func _create_btn(text: String, callback: Callable, bg_col: Color = Color(0.18, 0.22, 0.3, 0.9)) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 32)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	var style = StyleBoxFlat.new()
	style.bg_color = bg_col
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	btn.add_theme_stylebox_override("normal", style)
	btn.pressed.connect(callback)
	return btn


# --- Implementation Helper Methods ---

func _add_ep(amount: int) -> void:
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("add_xp"):
		gm.add_xp(amount)


func _add_coins(amount: int) -> void:
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("add_coins"):
		gm.add_coins(amount)


func _trigger_level_up() -> void:
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("_trigger_level_up"):
		gm._trigger_level_up()


func _spawn_enemy(type_name: String) -> void:
	var spawner = get_tree().root.find_child("WaveSpawner", true, false) as WaveSpawner
	if not spawner or not is_instance_valid(spawner.target_player):
		return

	var scene: PackedScene = null
	match type_name:
		"zombie": scene = spawner.zombie_scene
		"runner": scene = spawner.runner_scene
		"ghost": scene = spawner.ghost_scene
		"shooter": scene = spawner.shooter_scene
		"knight": scene = spawner.knight_scene
		"necromancer": scene = spawner.necromancer_scene
		"bomber": scene = spawner.bomber_scene
		"boss_warlord": scene = spawner.boss_warlord_scene
		_: scene = spawner.zombie_scene

	if not scene:
		return

	var p_pos = spawner.target_player.global_position
	for i in range(spawn_multiplier):
		var enemy = scene.instantiate() as Node3D
		if enemy:
			get_tree().root.add_child(enemy)
			var rand_offset = Vector3(randf_range(-4.0, 4.0), 0.5, randf_range(-4.0, 4.0))
			enemy.global_position = p_pos + rand_offset


func _kill_all_enemies() -> void:
	for grp in ["enemy", "zombies", "ghosts", "shooters", "boss"]:
		for enemy in get_tree().get_nodes_in_group(grp):
			if is_instance_valid(enemy):
				if enemy.has_method("take_damage"):
					enemy.take_damage(999999.0, null, true)
				else:
					enemy.queue_free()


func _set_god_mode(enabled: bool) -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0]
		var hc = p.find_child("HealthComponent", true, false)
		if hc:
			hc.is_god_mode = enabled


func _heal_player() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0]
		var hc = p.find_child("HealthComponent", true, false)
		if hc:
			hc.heal(100.0)


func _refill_ammo() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0]
		var wm = p.find_child("WeaponManager", true, false)
		if wm and "current_weapon" in wm and wm.current_weapon:
			wm.current_ammo = wm.current_weapon.magazine_size
			wm.reserve_ammo = wm.current_weapon.max_reserve_ammo


func _open_upgrades() -> void:
	_trigger_level_up()


func _max_all_upgrades() -> void:
	var players = get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var p = players[0]
		var up_mgr = p.find_child("UpgradeManager", true, false) as UpgradeManager
		if up_mgr:
			for up in UpgradeDatabase.get_all_upgrades():
				for i in range(up.max_level):
					up_mgr.apply_upgrade(up)
