class_name LootBurstVFX
extends Node3D

@export var burst_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")

@onready var light: OmniLight3D = $OmniLight3D if has_node("OmniLight3D") else null
@onready var ring_mesh: MeshInstance3D = $RingMesh if has_node("RingMesh") else null
@onready var particles: CPUParticles3D = $CPUParticles3D if has_node("CPUParticles3D") else null

var timer: float = 0.0
var life_time: float = 0.85

func _ready() -> void:
	if particles:
		particles.emitting = true
		
	if ring_mesh:
		ring_mesh.scale = Vector3(0.2, 0.2, 0.2)
		ring_mesh.transparency = 0.0
		var tween = create_tween()
		tween.tween_property(ring_mesh, "scale", Vector3(2.5, 0.2, 2.5), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(ring_mesh, "transparency", 1.0, 0.45)

	if light:
		var ltween = create_tween()
		ltween.tween_property(light, "light_energy", 3.0, 0.1)
		ltween.tween_property(light, "light_energy", 0.0, 0.4)


func setup(color: Color = Color(1.0, 0.85, 0.25)) -> void:
	if light:
		light.light_color = color
	if ring_mesh:
		var mat = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.5
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring_mesh.material_override = mat
	if particles:
		particles.color = color


func _process(delta: float) -> void:
	timer += delta
	if timer >= life_time:
		queue_free()
