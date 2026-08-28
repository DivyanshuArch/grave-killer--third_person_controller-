class_name AIState
extends Node

var agent: CharacterBody3D
var state_machine: Node

## Called when entering this state
func enter(_msg: Dictionary = {}) -> void:
	pass

## Called when exiting this state
func exit() -> void:
	pass

## Called on physics process
func physics_update(_delta: float) -> void:
	pass

## Called on normal frame process
func update(_delta: float) -> void:
	pass

## Called when input occurs
func handle_input(_event: InputEvent) -> void:
	pass

## Called when agent receives damage
func on_damage(_amount: float) -> void:
	pass
