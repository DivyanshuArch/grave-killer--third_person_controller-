class_name GroundSlamVFX
extends Node3D

@onready var ring: MeshInstance3D = $RingMesh if has_node("RingMesh") else null
@onready var dust_particles: CPUParticles3D = $DustParticles if has_node("DustParticles") else null
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null

var lifetime: float = 0.55
var timer: float = 0.0

func _ready() -> void:
	if dust_particles:
		dust_particles.emitting = true

	if ring:
		ring.scale = Vector3(0.3, 0.1, 0.3)
		var tw = create_tween()
		tw.tween_property(ring, "scale", Vector3(3.5, 0.1, 3.5), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(ring, "transparency", 1.0, 0.45)

	if light:
		var ltw = create_tween()
		ltw.tween_property(light, "light_energy", 0.0, 0.45)


func setup(color: Color = Color(1.0, 0.45, 0.1), max_radius: float = 3.5) -> void:
	if light:
		light.light_color = color
	if ring:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 3.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.material_override = mat
		var tw = create_tween()
		ring.scale = Vector3(0.2, 0.1, 0.2)
		tw.tween_property(ring, "scale", Vector3(max_radius, 0.1, max_radius), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(ring, "transparency", 1.0, 0.45)
	if dust_particles:
		dust_particles.color = color


func _process(delta: float) -> void:
	timer += delta
	if timer >= lifetime:
		queue_free()
