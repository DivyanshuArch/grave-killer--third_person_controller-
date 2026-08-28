class_name BloodSplatter
extends Node3D

@export var lifetime: float = 0.5
@export var impact_sound: AudioStream = preload("res://assets/audio/vfx/hit_impact.wav")

var elapsed: float = 0.0
@onready var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null

func trigger(pos: Vector3, normal: Vector3 = Vector3.UP) -> void:
	global_position = pos
	if normal != Vector3.ZERO:
		if abs(normal.dot(Vector3.UP)) < 0.99:
			look_at(pos + normal, Vector3.UP)
		elif normal.dot(Vector3.UP) >= 0.99:
			rotation_degrees = Vector3(-90, 0, 0)
		elif normal.dot(Vector3.DOWN) >= 0.99:
			rotation_degrees = Vector3(90, 0, 0)

	var p: CPUParticles3D = particles if particles else get_node_or_null("CPUParticles3D")
	if p:
		p.restart()
		p.emitting = true

	if impact_sound:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = impact_sound
		audio.max_distance = 35.0
		audio.unit_size = 5.0
		audio.pitch_scale = randf_range(1.2, 1.5)
		add_child(audio)
		audio.play()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= lifetime:
		queue_free()
