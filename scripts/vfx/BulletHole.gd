class_name BulletHole
extends Node3D

@export var lifetime: float = 12.0
@export var fade_duration: float = 2.0

var elapsed: float = 0.0
@onready var decal: Decal = $Decal if has_node("Decal") else null

func _ready() -> void:
	# Randomize decal rotation along normal axis for natural variation
	if decal:
		decal.rotate_y(randf_range(0.0, TAU))

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= (lifetime - fade_duration) and decal:
		var fade_t = (lifetime - elapsed) / fade_duration
		decal.modulate.a = clampf(fade_t, 0.0, 1.0)
		
	if elapsed >= lifetime:
		queue_free()
