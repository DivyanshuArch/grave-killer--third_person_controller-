class_name ShopStation
extends Area3D

@export var shop_ui_prefab: PackedScene = preload("res://scenes/ui/ShopUI.tscn")
@export var prompt_text: String = "[E] Open Merchant Shop"

@onready var prompt_label: Label3D = $PromptLabel3D if has_node("PromptLabel3D") else null
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null
@onready var coin_mesh: Node3D = $FloatingCoin if has_node("FloatingCoin") else null

var player_in_range: CharacterBody3D = null
var active_shop_ui: ShopUI = null
var time_passed: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	if prompt_label:
		prompt_label.text = prompt_text
		prompt_label.visible = false


func _process(delta: float) -> void:
	time_passed += delta
	if coin_mesh:
		coin_mesh.rotate_y(2.0 * delta)
		coin_mesh.position.y = 2.4 + sin(time_passed * 3.0) * 0.12


func _unhandled_input(event: InputEvent) -> void:
	if not player_in_range or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		_open_shop()


func _open_shop() -> void:
	var shop_uis = get_tree().get_nodes_in_group("shop_ui")
	if not shop_uis.is_empty():
		active_shop_ui = shop_uis[0] as ShopUI
	elif not active_shop_ui or not is_instance_valid(active_shop_ui):
		var canvas = get_tree().root.find_child("RogueliteCanvas", true, false)
		if not canvas:
			canvas = get_tree().root
		active_shop_ui = shop_ui_prefab.instantiate() as ShopUI
		canvas.add_child(active_shop_ui)

	if active_shop_ui:
		active_shop_ui.open_shop(player_in_range)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and body is CharacterBody3D:
		player_in_range = body as CharacterBody3D
		if prompt_label:
			prompt_label.visible = true


func _on_body_exited(body: Node3D) -> void:
	if body == player_in_range:
		player_in_range = null
		if prompt_label:
			prompt_label.visible = false
