class_name BulletHole
extends Node3D

@export var lifetime: float = 12.0
@export var fade_duration: float = 2.0

var elapsed: float = 0.0
@onready var decal: Decal = $Decal if has_node("Decal") else null

func trigger(pos: Vector3, normal: Vector3) -> void:
	global_position = pos
	if normal != Vector3.ZERO:
		if abs(normal.dot(Vector3.UP)) < 0.99:
			look_at(pos + normal, Vector3.UP)
		elif normal.dot(Vector3.UP) >= 0.99:
			rotation_degrees = Vector3(-90, 0, 0)
		elif normal.dot(Vector3.DOWN) >= 0.99:
			rotation_degrees = Vector3(90, 0, 0)
	
	if decal:
		decal.rotate_y(randf_range(0.0, TAU))


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= (lifetime - fade_duration) and decal:
		var fade_t = (lifetime - elapsed) / fade_duration
		decal.modulate.a = clampf(fade_t, 0.0, 1.0)
		
	if elapsed >= lifetime:
		queue_free()
