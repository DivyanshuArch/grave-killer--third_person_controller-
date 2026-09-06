class_name BossBaseAI
extends AIAgent

signal boss_health_changed(current_hp: float, max_hp: float)
signal boss_phase_changed(phase_num: int)
signal boss_defeated(boss_name: String)

@export_group("Boss Identity")
@export var boss_name: String = "Boss"
@export var boss_title: String = "Lord of Shadows"
@export var boss_theme_color: Color = Color(1.0, 0.3, 0.2, 1.0)
@export var is_phase_2: bool = false
@export var phase_2_health_threshold: float = 0.50

var current_phase: int = 1
var boss_light: OmniLight3D = null

func _ready() -> void:
	add_to_group("boss")
	base_xp_value = 150
	
	spawn_roar_sound = preload("res://assets/audio/weapons/cannon_fire.wav")
	ambient_voice_sounds = [
		preload("res://assets/audio/weapons/cannon_fire.wav"),
		preload("res://assets/audio/player/land.wav")
	]
	voice_pitch_min = 0.45
	voice_pitch_max = 0.65
	ambient_voice_interval_min = 5.0
	ambient_voice_interval_max = 8.0
	
	# Setup Boss Aura Light
	boss_light = OmniLight3D.new()
	boss_light.name = "BossAuraLight"
	boss_light.light_color = boss_theme_color
	boss_light.light_energy = 3.5
	boss_light.omni_range = 8.0
	add_child(boss_light)

	super._ready()
	
	if health_component:
		health_component.health_changed.connect(_on_boss_health_changed)
	
	# Register with HUD
	call_deferred("_register_with_hud")


func _register_with_hud() -> void:
	var hud = get_tree().root.find_child("RogueliteHUD", true, false)
	if hud and hud.has_method("register_active_boss"):
		hud.register_active_boss(self)


func _on_boss_health_changed(current: float, max_val: float) -> void:
	boss_health_changed.emit(current, max_val)
	
	if not is_phase_2 and not is_dead and (current / maxf(1.0, max_val)) <= phase_2_health_threshold:
		trigger_phase_2()


func trigger_phase_2() -> void:
	if is_phase_2 or is_dead:
		return
	is_phase_2 = true
	current_phase = 2
	boss_phase_changed.emit(2)
	
	# Visual flare for phase 2
	if boss_light:
		boss_light.light_energy = 6.0
	
	if visual_root:
		var tween = create_tween()
		tween.tween_property(visual_root, "scale", visual_root.scale * 1.25, 0.2)
		tween.tween_property(visual_root, "scale", visual_root.scale, 0.2)

	var hud = get_tree().root.find_child("RogueliteHUD", true, false)
	if hud and hud.has_method("show_event_banner"):
		hud.show_event_banner(":fire: %s ENRAGED! PHASE 2 COMMENCED!" % boss_name.to_upper(), Color(1.0, 0.2, 0.2), 3.5)


func _on_died() -> void:
	boss_defeated.emit(boss_name)
	
	var hud = get_tree().root.find_child("RogueliteHUD", true, false)
	if hud and hud.has_method("on_boss_defeated"):
		hud.on_boss_defeated(self)

	super._on_died()
