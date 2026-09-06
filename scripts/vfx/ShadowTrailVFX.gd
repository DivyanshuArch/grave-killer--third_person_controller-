class_name ShadowTrailVFX
extends Node3D

@onready var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null

var lifetime: float = 0.6
var timer: float = 0.0

func _ready() -> void:
	if particles:
		particles.emitting = true


func setup(color: Color = Color(0.9, 0.1, 0.2)) -> void:
	if particles:
		particles.color = color


func _process(delta: float) -> void:
	timer += delta
	if timer >= lifetime:
		queue_free()
