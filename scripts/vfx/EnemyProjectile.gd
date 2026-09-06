class_name EnemyProjectile
extends Area3D

@export var speed: float = 22.0
@export var damage: float = 14.0
@export var lifetime: float = 4.0
@export var impact_vfx: PackedScene = preload("res://prefabs/vfx/HitImpact.tscn")
@export var projectile_color: Color = Color(0.2, 0.9, 1.0, 1.0)

var velocity: Vector3 = Vector3.ZERO
var elapsed: float = 0.0
var source_shooter: Node = null

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2 # Level geometry and Hitbox layers
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func setup(dir: Vector3, dmg: float = 14.0, shooter: Node = null, custom_color: Color = Color(0, 0, 0, 0)) -> void:
	launch(global_position, dir, shooter, dmg, custom_color)


func launch(start_pos: Vector3, dir: Vector3, shooter: Node = null, dmg: float = 14.0, custom_color: Color = Color(0, 0, 0, 0)) -> void:
	source_shooter = shooter
	damage = dmg

	var move_dir = dir.normalized() if dir != Vector3.ZERO else Vector3.FORWARD
	# Offset spawn position slightly forward to ensure it clears the shooter's own collider
	global_position = start_pos + move_dir * 0.35
	velocity = move_dir * speed

	if move_dir != Vector3.ZERO:
		look_at(global_position + move_dir, Vector3.UP)

	if custom_color != Color(0, 0, 0, 0):
		projectile_color = custom_color
		var mesh_inst = find_child("MeshInstance3D", true, false) as MeshInstance3D
		if mesh_inst and mesh_inst.material_override:
			var mat = mesh_inst.material_override.duplicate() as StandardMaterial3D
			mat.albedo_color = projectile_color
			mat.emission = projectile_color
			mesh_inst.material_override = mat


func _physics_process(delta: float) -> void:
	global_position += velocity * delta
	elapsed += delta
	if elapsed >= lifetime:
		queue_free()


func is_ignored(target: Node) -> bool:
	if not is_instance_valid(target):
		return true
	if not is_instance_valid(source_shooter):
		return false
	if target == source_shooter:
		return true
	if source_shooter.is_ancestor_of(target) or target.is_ancestor_of(source_shooter):
		return true
	if target.owner == source_shooter or target.get_parent() == source_shooter:
		return true
	if target is HitboxComponent and target.health_component and target.health_component.get_parent() == source_shooter:
		return true
	# If shooter is an ally (like Companion), do not hit allies or player unless betrayed
	if source_shooter.is_in_group("allies"):
		if target.is_in_group("allies") or target.is_in_group("player"):
			return true
		if target.owner and (target.owner.is_in_group("allies") or target.owner.is_in_group("player")):
			return true
		if target.get_parent() and (target.get_parent().is_in_group("allies") or target.get_parent().is_in_group("player")):
			return true

	# If shooter is an enemy (like ShooterAI or GhostAI), do not hit fellow enemies
	if source_shooter.is_in_group("enemy"):
		if target.is_in_group("enemy"):
			return true
		if target.owner and target.owner.is_in_group("enemy"):
			return true
		if target.get_parent() and target.get_parent().is_in_group("enemy"):
			return true
		if target is HitboxComponent and target.health_component and target.health_component.get_parent() and target.health_component.get_parent().is_in_group("enemy"):
			return true

	return false


func _on_body_entered(body: Node3D) -> void:
	if is_ignored(body):
		return
	handle_impact(body)


func _on_area_entered(area: Area3D) -> void:
	if is_ignored(area):
		return
	handle_impact(area)


func handle_impact(target: Node) -> void:
	# Deal damage if valid target
	if target is HitboxComponent:
		target.take_damage(damage, source_shooter)
	elif target.has_method("take_damage"):
		target.take_damage(damage, source_shooter)
	elif target.get_parent() and target.get_parent().has_method("take_damage"):
		target.get_parent().take_damage(damage, source_shooter)

	# Spawn impact effect
	if impact_vfx:
		var vfx = impact_vfx.instantiate() as Node3D
		if vfx:
			get_tree().root.add_child(vfx)
			if vfx.has_method("trigger"):
				vfx.trigger(global_position, -velocity.normalized())
			else:
				vfx.global_position = global_position

	queue_free()
