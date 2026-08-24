class_name HitImpact
extends Node3D

@export var lifetime: float = 0.4
var elapsed: float = 0.0

func _ready() -> void:
	var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null
	if particles:
		particles.emitting = true

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= lifetime:
		queue_free()
