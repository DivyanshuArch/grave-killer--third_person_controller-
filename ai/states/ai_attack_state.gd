class_name AIAttackState
extends AIState

enum AttackType {
	MELEE,
	PROJECTILE
}

@export var attack_type: AttackType = AttackType.MELEE
@export var attack_damage: float = 18.0
@export var attack_cooldown: float = 0.85
@export var return_state_name: String = "Chase"
@export var attack_sound: AudioStream = null
@export var hit_impact_sound: AudioStream = preload("res://assets/audio/vfx/hit_impact.wav")

@export_group("Melee Settings")
@export var attack_range: float = 1.95
@export var lunge_speed: float = 2.4
@export var lifesteal_amount: float = 0.0
@export var slash_color: Color = Color(1.0, 0.25, 0.1, 1.0)
@export var slash_scale: float = 1.0
@export var slash_vfx_prefab: PackedScene = preload("res://prefabs/vfx/EnemySlashVFX.tscn")
@export var melee_animations: Array = [
	"attack-melee-right",
	"attack-melee-left",
	"attack-kick-right",
	"attack-kick-left"
]

@export_group("Projectile / Ranged Settings")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var spell_cast_vfx_prefab: PackedScene = preload("res://prefabs/vfx/SpellCastVFX.tscn")
@export var muzzle_flash_prefab: PackedScene = null
@export var burst_count: int = 1
@export var burst_interval: float = 0.14
@export var windup_time: float = 0.2
@export var recovery_time: float = 0.25
@export var accuracy_spread: float = 0.06
@export var projectile_color: Color = Color(1.0, 0.4, 0.1, 1.0)
@export var is_flying: bool = false
@export var hover_height: float = 1.3
@export var bob_amplitude: float = 0.28
@export var bob_frequency: float = 2.8

var is_executing: bool = false
var can_attack: bool = true
var cooldown_timer: Timer
var time_alive: float = 0.0

func _ready() -> void:
	cooldown_timer = Timer.new()
	cooldown_timer.name = "AttackCooldownTimer"
	cooldown_timer.one_shot = true
	cooldown_timer.timeout.connect(func(): can_attack = true)
	add_child(cooldown_timer)


func is_ready_to_attack() -> bool:
	return can_attack and not is_executing and cooldown_timer.is_stopped()


func enter(_msg: Dictionary = {}) -> void:
	if not can_attack or is_executing or not agent or agent.is_dead:
		if state_machine:
			state_machine.transition_to(return_state_name)
		return

	if attack_type == AttackType.MELEE:
		_execute_melee_attack()
	else:
		_execute_projectile_attack()


func physics_update(delta: float) -> void:
	if not agent or agent.is_dead:
		return

	time_alive += delta

	# Aim & face combat target (Player or Companion)
	if is_instance_valid(agent.target_player):
		agent.face_target(agent.target_player.global_position, delta, agent.rotation_speed * 2.5)

	if is_flying and is_instance_valid(agent.target_player):
		var desired_y = agent.target_player.global_position.y + hover_height + sin(time_alive * bob_frequency) * bob_amplitude
		agent.velocity.y = (desired_y - agent.global_position.y) * 2.0
	else:
		agent.apply_gravity(delta)

	# Decelerate lunge
	agent.velocity.x = move_toward(agent.velocity.x, 0.0, 10.0 * delta)
	agent.velocity.z = move_toward(agent.velocity.z, 0.0, 10.0 * delta)
	agent.move_and_slide()


func _execute_melee_attack() -> void:
	is_executing = true
	can_attack = false

	# Pick available animation
	var available: Array[String] = []
	if agent.anim_player:
		for a in melee_animations:
			if agent.anim_player.has_animation(a):
				available.append(a)

	var chosen_anim = available.pick_random() if not available.is_empty() else "attack-melee-right"

	if agent.anim_player and agent.anim_player.has_animation(chosen_anim):
		agent.play_anim(chosen_anim, 0.06, true)
		if attack_sound:
			agent.play_sfx(attack_sound, 1.05, 1.3)

		# Forward attack lunge right into the target
		var forward_dir = -agent.global_transform.basis.z.normalized()
		if is_instance_valid(agent.target_player):
			var t_dir = (agent.target_player.global_position - agent.global_position)
			t_dir.y = 0.0
			if t_dir.length_squared() > 0.01:
				forward_dir = t_dir.normalized()

		if is_instance_valid(agent.target_player) and lunge_speed > 0.0:
			agent.velocity.x = forward_dir.x * lunge_speed
			agent.velocity.z = forward_dir.z * lunge_speed

		# Spawn Melee Slash VFX
		if slash_vfx_prefab:
			var slash = slash_vfx_prefab.instantiate() as EnemySlashVFX
			if slash:
				get_tree().root.add_child(slash)
				slash.global_position = agent.global_position + Vector3(0, 0.6, 0) + forward_dir * 0.75
				if forward_dir != Vector3.ZERO:
					slash.look_at(slash.global_position + forward_dir, Vector3.UP)
				slash.setup(slash_color, slash_scale)

		# Deal damage around impact frame using safe timer duration
		var anim_len = agent.anim_player.get_animation(chosen_anim).length
		var impact_time = clampf(anim_len * 0.42, 0.12, 0.32)
		get_tree().create_timer(impact_time).timeout.connect(_deal_melee_damage)

		await get_tree().create_timer(anim_len).timeout
	else:
		if slash_vfx_prefab:
			var slash = slash_vfx_prefab.instantiate() as EnemySlashVFX
			if slash:
				get_tree().root.add_child(slash)
				var fwd = -agent.global_transform.basis.z.normalized()
				slash.global_position = agent.global_position + Vector3(0, 0.6, 0) + fwd * 0.75
				slash.setup(slash_color, slash_scale)
		await get_tree().create_timer(0.35).timeout
		_deal_melee_damage()

	is_executing = false
	var jittered_cooldown = attack_cooldown + randf_range(-0.08, 0.08)
	cooldown_timer.start(maxf(0.3, jittered_cooldown))

	if state_machine and not agent.is_dead:
		state_machine.transition_to(return_state_name)


func _deal_melee_damage() -> void:
	if not agent or agent.is_dead or not is_instance_valid(agent.target_player):
		return

	var dist = agent.global_position.distance_to(agent.target_player.global_position)
	if dist <= attack_range * 1.8 + 0.8:
		if agent.target_player.has_method("take_damage"):
			agent.target_player.take_damage(attack_damage, agent)
		elif agent.target_player.has_node("HealthComponent"):
			agent.target_player.get_node("HealthComponent").take_damage(attack_damage)

		# Lifesteal if configured
		if lifesteal_amount > 0.0 and agent.health_component:
			agent.health_component.heal(lifesteal_amount)
			if agent.has_method("activate_blood_rush"):
				agent.activate_blood_rush()

		# Blood particle VFX on hit
		if agent.blood_vfx_prefab:
			var blood = agent.blood_vfx_prefab.instantiate() as Node3D
			if blood:
				get_tree().root.add_child(blood)
				var hit_pos = agent.target_player.global_position + Vector3(0, 0.5, 0)
				if blood.has_method("trigger"):
					blood.trigger(hit_pos, Vector3.UP)
				else:
					blood.global_position = hit_pos

		if hit_impact_sound:
			agent.play_sfx(hit_impact_sound, 0.9, 1.3)


func _execute_projectile_attack() -> void:
	is_executing = true
	can_attack = false

	# Play shooting animation
	if agent.anim_player:
		if agent.anim_player.has_animation("holding-right-shoot"):
			agent.play_anim("holding-right-shoot", 0.05, true)
		elif agent.anim_player.has_animation("attack-melee-right"):
			agent.play_anim("attack-melee-right", 0.08, true)
		elif agent.anim_player.has_animation("idle"):
			agent.play_anim("idle")

	if windup_time > 0.0:
		await get_tree().create_timer(windup_time).timeout

	# Burst loop
	for i in range(burst_count):
		if not agent or agent.is_dead or not is_instance_valid(agent.target_player):
			break
		_fire_single_projectile()
		if burst_count > 1 and i < burst_count - 1:
			await get_tree().create_timer(burst_interval).timeout

	if recovery_time > 0.0:
		await get_tree().create_timer(recovery_time).timeout

	is_executing = false
	var jittered_cooldown = attack_cooldown + randf_range(-0.12, 0.12)
	cooldown_timer.start(maxf(0.4, jittered_cooldown))

	if state_machine and not agent.is_dead:
		state_machine.transition_to(return_state_name)


func _fire_single_projectile() -> void:
	if not projectile_prefab or not is_instance_valid(agent.target_player):
		return

	var aim_target = agent.target_player.global_position + Vector3(0, 0.45, 0)
	var shoot_dir = (aim_target - (agent.global_position + Vector3(0, 0.45, 0))).normalized()
	var spawn_pos = agent.global_position + Vector3(0, 0.45, 0) + shoot_dir * 0.65

	var spread = Vector3(
		randf_range(-accuracy_spread, accuracy_spread),
		randf_range(-accuracy_spread, accuracy_spread),
		randf_range(-accuracy_spread, accuracy_spread)
	)
	var final_dir = (shoot_dir + spread).normalized()

	var proj = projectile_prefab.instantiate() as EnemyProjectile
	if proj:
		get_tree().root.add_child(proj)
		proj.launch(spawn_pos, final_dir, agent, attack_damage, projectile_color)

	if muzzle_flash_prefab:
		var flash = muzzle_flash_prefab.instantiate() as Node3D
		if flash:
			get_tree().root.add_child(flash)
			flash.global_position = spawn_pos
	elif spell_cast_vfx_prefab:
		var cast_vfx = spell_cast_vfx_prefab.instantiate() as SpellCastVFX
		if cast_vfx:
			get_tree().root.add_child(cast_vfx)
			cast_vfx.global_position = spawn_pos
			cast_vfx.setup(projectile_color, 0.75)

	if attack_sound:
		agent.play_sfx(attack_sound, 1.0, 1.3)
