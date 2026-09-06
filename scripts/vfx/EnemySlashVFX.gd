class_name EnemySlashVFX
extends Node3D

@onready var mesh_inst: MeshInstance3D = $MeshInstance3D if has_node("MeshInstance3D") else null
@onready var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null
@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null

var lifetime: float = 0.28
var timer: float = 0.0

func _ready() -> void:
	if particles:
		particles.emitting = true

	if mesh_inst:
		mesh_inst.scale = Vector3(0.3, 0.3, 0.3)
		var tw = create_tween()
		tw.tween_property(mesh_inst, "scale", Vector3(1.3, 1.0, 1.3), lifetime).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mesh_inst, "transparency", 1.0, lifetime)

	if light:
		var ltw = create_tween()
		ltw.tween_property(light, "light_energy", 0.0, lifetime)


func setup(color: Color = Color(1.0, 0.25, 0.1), scale_mult: float = 1.0) -> void:
	scale = Vector3.ONE * scale_mult
	
	if light:
		light.light_color = color
		light.light_energy = 2.5

	if mesh_inst:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 3.0
		mat.shading_mode = StandardMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mesh_inst.material_override = mat

	if particles:
		particles.color = color


func _process(delta: float) -> void:
	timer += delta
	if timer >= lifetime:
		queue_free()
