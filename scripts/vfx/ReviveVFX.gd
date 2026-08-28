class_name ReviveVFX
extends Node3D

@export var lifetime: float = 2.8
@export var revive_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")

var elapsed: float = 0.0
@onready var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null

func trigger(pos: Vector3) -> void:
	global_position = pos
	var p: CPUParticles3D = particles if particles else get_node_or_null("CPUParticles3D")
	if p:
		p.restart()
		p.emitting = true

	if revive_sound:
		var audio := AudioStreamPlayer3D.new()
		audio.stream = revive_sound
		audio.max_distance = 35.0
		audio.unit_size = 6.0
		audio.pitch_scale = 0.85
		add_child(audio)
		audio.play()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= lifetime:
		queue_free()
