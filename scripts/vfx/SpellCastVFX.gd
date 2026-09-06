class_name SpellCastVFX
extends Node3D

@onready var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null
@onready var ring: MeshInstance3D = $Ring if has_node("Ring") else null

var lifetime: float = 0.45
var timer: float = 0.0

func _ready() -> void:
	if particles:
		particles.emitting = true
	if ring:
		ring.scale = Vector3(0.2, 0.2, 0.2)
		var tw = create_tween()
		tw.tween_property(ring, "scale", Vector3(1.8, 0.1, 1.8), lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(ring, "transparency", 1.0, lifetime)
	if light:
		var ltw = create_tween()
		ltw.tween_property(light, "light_energy", 0.0, lifetime)


func setup(color: Color = Color(0.8, 0.2, 1.0), scale_mult: float = 1.0) -> void:
	scale = Vector3.ONE * scale_mult
	if light:
		light.light_color = color
		light.light_energy = 3.0
	if ring:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 3.5
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = mat
	if particles:
		particles.color = color


func _process(delta: float) -> void:
	timer += delta
	if timer >= lifetime:
		queue_free()
