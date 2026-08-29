class_name HitboxComponent
extends Area3D

@export var health_component: HealthComponent

func take_damage(amount: float, attacker: Node = null, is_crit: bool = false, knockback: float = 0.0) -> void:
	var parent = get_parent()
	if parent and parent != self and parent.has_method("take_damage"):
		parent.take_damage(amount, attacker, is_crit, knockback)
	elif health_component:
		health_component.take_damage(amount)
