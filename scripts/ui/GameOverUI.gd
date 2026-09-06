class_name GameOverUI
extends Control

@onready var title_label: Control = find_child("TitleLabel", true, false) as Control
@onready var time_label: Label = find_child("TimeSurvivedLabel", true, false) as Label
@onready var kills_label: Label = find_child("KillsCountLabel", true, false) as Label
@onready var level_label: Label = find_child("FinalLevelLabel", true, false) as Label
@onready var upgrades_summary_label: Label = find_child("UpgradesCountLabel", true, false) as Label
@onready var restart_btn: Button = find_child("RestartButton", true, false) as Button
@onready var menu_btn: Button = find_child("MenuButton", true, false) as Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("game_over_ui")
	visible = false

	if restart_btn:
		restart_btn.pressed.connect(_on_restart_pressed)
	if menu_btn:
		menu_btn.pressed.connect(_on_menu_pressed)


func show_game_over(is_victory: bool, stats: Dictionary) -> void:
	if title_label:
		if is_victory:
			if title_label is RichTextLabel:
				title_label.text = "[center][img width=24 height=24]res://assets/icons/ui/star.svg[/img] VICTORY! HORDE SURVIVED [img width=24 height=24]res://assets/icons/ui/star.svg[/img][/center]"
			else:
				title_label.text = "VICTORY! HORDE SURVIVED"
			title_label.add_theme_color_override("font_color" if title_label is Label else "default_color", Color(1.0, 0.85, 0.2))
		else:
			if title_label is RichTextLabel:
				title_label.text = "[center][img width=24 height=24]res://assets/icons/ui/skull.svg[/img] YOU DIED [img width=24 height=24]res://assets/icons/ui/skull.svg[/img][/center]"
			else:
				title_label.text = "YOU DIED"
			title_label.add_theme_color_override("font_color" if title_label is Label else "default_color", Color(0.95, 0.25, 0.25))

	var time_sec = stats.get("time_survived", 0.0)
	var mins = int(time_sec / 60.0)
	var secs = int(time_sec) % 60
	if time_label:
		time_label.text = "Time Survived: %02d:%02d" % [mins, secs]

	if kills_label:
		kills_label.text = "Enemies Bonked: %d" % stats.get("kills", 0)

	if level_label:
		level_label.text = "Final Level Reached: LVL %d" % stats.get("level", 1)

	var up_dict = stats.get("upgrades", {})
	if upgrades_summary_label:
		upgrades_summary_label.text = "Total Upgrades Collected: %d" % up_dict.size()

	visible = true


func _on_restart_pressed() -> void:
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("restart_run"):
		gm.restart_run()
	else:
		get_tree().paused = false
		SceneLoader.reload_current_scene()


func _on_menu_pressed() -> void:
	var gm = get_tree().root.find_child("GameManager", true, false)
	if gm and gm.has_method("return_to_main_menu"):
		gm.return_to_main_menu()
	else:
		get_tree().paused = false
		SceneLoader.load_scene("res://scenes/ui/MainMenu.tscn")
