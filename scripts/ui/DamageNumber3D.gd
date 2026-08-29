class_name DamageNumber3D
extends Label3D

var velocity: Vector3 = Vector3.ZERO
var gravity: float = 4.0
var life_time: float = 0.75
var timer: float = 0.0

func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	fixed_size = false
	font_size = 42
	outline_size = 8
	outline_modulate = Color.BLACK
	
	velocity = Vector3(randf_range(-0.8, 0.8), randf_range(2.5, 3.8), randf_range(-0.8, 0.8))


func setup(damage_amount: float, is_crit: bool = false) -> void:
	if is_crit:
		text = "BONK! %d" % int(round(damage_amount))
		modulate = Color(1.0, 0.85, 0.1) # Gold / Yellow
		font_size = 54
		outline_size = 12
	else:
		text = "%d" % int(round(damage_amount))
		modulate = Color(1.0, 1.0, 1.0) # White
		font_size = 38
		outline_size = 8
		
	# Initial punch pop
	scale = Vector3(1.4, 1.4, 1.4)
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	timer += delta
	velocity.y -= gravity * delta
	global_position += velocity * delta
	
	if timer > life_time * 0.5:
		var fade = 1.0 - ((timer - life_time * 0.5) / (life_time * 0.5))
		modulate.a = clampf(fade, 0.0, 1.0)
		outline_modulate.a = clampf(fade, 0.0, 1.0)
		
	if timer >= life_time:
		queue_free()
