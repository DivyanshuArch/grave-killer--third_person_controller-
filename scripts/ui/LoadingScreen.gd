class_name LoadingScreen
extends Control

@onready var title_label: Label = find_child("TitleLabel", true, false) as Label
@onready var desc_label: Label = find_child("DescLabel", true, false) as Label
@onready var progress_bar: ProgressBar = find_child("ProgressBar", true, false) as ProgressBar
@onready var percent_label: Label = find_child("PercentLabel", true, false) as Label
@onready var spinner: Control = find_child("Spinner", true, false) as Control
@onready var tip_label: Label = find_child("TipLabel", true, false) as Label
@onready var next_tip_btn: Button = find_child("NextTipBtn", true, false) as Button
@onready var threats_label: Label = find_child("ThreatsLabel", true, false) as Label

var _tips: Array[String] = [
	"Tip: Collect XP gems dropped by enemies to level up and acquire powerful upgrades!",
	"Tip: Headshots deal massive bonus damage to elite monsters and bosses.",
	"Tip: Keep moving! Getting cornered by horde swarms is lethal.",
	"Tip: Visit the Shop Station during your run to spend gold on stat boosts.",
	"Tip: Sprint to quickly escape dangerous enemy clusters.",
	"Tip: Magnet powerups pull all scattered XP gems directly to you!",
	"Tip: Destroy breakable crates to discover health pickups and extra ammo.",
	"Tip: Combining high fire-rate weapons with multi-shot perks maximizes crowd control.",
	"Tip: Higher difficulty modes yield significantly more XP and gold rewards!",
	"Tip: Keep an eye on your ammo counter and reload before rushing into action."
]

var _current_tip_idx: int = 0
var _display_progress: float = 0.0
var _target_progress: float = 0.0
var _tip_timer: float = 0.0
const TIP_ROTATION_INTERVAL: float = 4.5

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tips.shuffle()
	_show_tip(0)

	if next_tip_btn:
		next_tip_btn.pressed.connect(_cycle_next_tip)


func _process(delta: float) -> void:
	# Rotate spinner emblem smoothly
	if spinner:
		spinner.rotation += delta * 4.0

	# Smooth progress bar interpolation
	_display_progress = lerp(_display_progress, _target_progress, delta * 10.0)
	if abs(_display_progress - _target_progress) < 0.005:
		_display_progress = _target_progress

	if progress_bar:
		progress_bar.value = _display_progress * 100.0

	if percent_label:
		percent_label.text = "%d%%" % int(_display_progress * 100.0)

	# Tip auto-rotation timer
	_tip_timer += delta
	if _tip_timer >= TIP_ROTATION_INTERVAL:
		_tip_timer = 0.0
		_cycle_next_tip()


func set_target_info(path: String, map_data: MapData = null) -> void:
	if map_data:
		if title_label:
			title_label.text = map_data.name.to_upper()
		if desc_label:
			desc_label.text = map_data.description
		if threats_label:
			threats_label.text = "Threats: " + ", ".join(map_data.enemy_types)
			threats_label.visible = true
	else:
		if path.contains("MainMenu"):
			if title_label:
				title_label.text = "RETURNING TO MAIN MENU"
			if desc_label:
				desc_label.text = "Preparing tactical menu..."
		elif path.contains("MapSelect"):
			if title_label:
				title_label.text = "MAP SELECTION"
			if desc_label:
				desc_label.text = "Select your target deployment zone..."
		else:
			var scene_name = path.get_file().get_basename().capitalize()
			if title_label:
				title_label.text = "LOADING " + scene_name.to_upper()
			if desc_label:
				desc_label.text = "Preparing arena combat zone..."
		if threats_label:
			threats_label.visible = false


func update_progress(p: float) -> void:
	_target_progress = clamp(p, 0.0, 1.0)


func _show_tip(idx: int) -> void:
	if _tips.is_empty():
		return
	_current_tip_idx = idx % _tips.size()
	if tip_label:
		tip_label.text = _tips[_current_tip_idx]


func _cycle_next_tip() -> void:
	_tip_timer = 0.0
	_show_tip(_current_tip_idx + 1)
