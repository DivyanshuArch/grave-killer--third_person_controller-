class_name HitImpact
extends Node3D

@export var lifetime: float = 0.4
@export var impact_sound: AudioStream = preload("res://assets/audio/vfx/hit_impact.wav")

var elapsed: float = 0.0
@onready var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null

func trigger(pos: Vector3, normal: Vector3) -> void:
	global_position = pos
	if normal != Vector3.ZERO:
		if abs(normal.dot(Vector3.UP)) < 0.99:
			look_at(pos + normal, Vector3.UP)
		elif normal.dot(Vector3.UP) >= 0.99:
			rotation_degrees = Vector3(-90, 0, 0)
		elif normal.dot(Vector3.DOWN) >= 0.99:
			rotation_degrees = Vector3(90, 0, 0)

	if particles:
		particles.restart()
		particles.emitting = true

	if impact_sound:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = impact_sound
		audio.max_distance = 40.0
		audio.unit_size = 6.0
		audio.pitch_scale = randf_range(0.9, 1.15)
		add_child(audio)
		audio.play()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= lifetime:
		queue_free()
