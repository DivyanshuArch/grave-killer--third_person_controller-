class_name MuzzleFlash
extends Node3D

@export var flash_duration: float = 0.06
@export var light: OmniLight3D
@export var mesh_flash: MeshInstance3D
@export var particles: GPUParticles3D

var timer: float = 0.0

func _ready() -> void:
	if not light:
		light = $OmniLight3D if has_node("OmniLight3D") else null
	if not mesh_flash:
		mesh_flash = $MeshInstance3D if has_node("MeshInstance3D") else null
	if not particles:
		particles = $GPUParticles3D if has_node("GPUParticles3D") else null
	
	if particles:
		particles.emitting = true


func setup(flash_color: Color) -> void:
	if light:
		light.light_color = flash_color
	if mesh_flash and mesh_flash.material_override:
		var mat = mesh_flash.material_override
		if mat is StandardMaterial3D:
			mat.albedo_color = flash_color
			mat.emission = flash_color


func _process(delta: float) -> void:
	timer += delta
	if light:
		light.light_energy = lerpf(3.0, 0.0, timer / flash_duration)
	
	if timer >= flash_duration:
		if particles and particles.emitting:
			if light:
				light.visible = false
			if mesh_flash:
				mesh_flash.visible = false
		else:
			queue_free()
