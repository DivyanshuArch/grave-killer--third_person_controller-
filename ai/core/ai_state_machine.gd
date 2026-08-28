class_name AIStateMachine
extends Node

signal state_changed(from_state_name: String, to_state_name: String)

@export var initial_state: NodePath
@export var is_active: bool = true

var current_state: AIState = null
var current_state_name: String = ""
var states: Dictionary = {}
var agent: CharacterBody3D = null

func _ready() -> void:
	setup()


func setup(parent_agent: CharacterBody3D = null) -> void:
	if parent_agent:
		agent = parent_agent
	elif get_parent() is CharacterBody3D:
		agent = get_parent() as CharacterBody3D
	elif owner is CharacterBody3D:
		agent = owner as CharacterBody3D

	# Register all child states
	states.clear()
	for child in get_children():
		if child is AIState:
			states[child.name.to_lower()] = child
			states[child.name] = child
			child.agent = agent
			child.state_machine = self

	# Set initial state
	if initial_state and has_node(initial_state):
		var init_node = get_node(initial_state) as AIState
		if init_node:
			transition_to(init_node.name)
	elif not states.is_empty():
		var first_state = get_child(0) as AIState
		if first_state:
			transition_to(first_state.name)


func get_state(target_state_name: String) -> AIState:
	var key = target_state_name.to_lower()
	if states.has(key):
		return states[key]
	return null


func transition_to(target_state_name: String, msg: Dictionary = {}) -> void:
	if not is_active:
		return

	var key = target_state_name.to_lower()
	if not states.has(key):
		push_warning("AIStateMachine: State '%s' not found in %s" % [target_state_name, get_parent().name if get_parent() else "null"])
		return

	var prev_name = current_state_name
	if current_state:
		current_state.exit()

	current_state = states[key]
	current_state_name = current_state.name
	current_state.enter(msg)
	state_changed.emit(prev_name, current_state_name)


func _physics_process(delta: float) -> void:
	if is_active and current_state:
		current_state.physics_update(delta)


func _process(delta: float) -> void:
	if is_active and current_state:
		current_state.update(delta)


func _unhandled_input(event: InputEvent) -> void:
	if is_active and current_state:
		current_state.handle_input(event)


func on_damage(amount: float) -> void:
	if is_active and current_state:
		current_state.on_damage(amount)
