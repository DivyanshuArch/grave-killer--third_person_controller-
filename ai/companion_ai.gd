class_name CompanionAI
extends AIAgent

const AICompanionState = preload("res://ai/states/ai_companion_state.gd")

@export_group("Follow & Formation")
@export var follow_distance_min: float = 2.0
@export var follow_distance_max: float = 4.2
@export var shoulder_offset_distance: float = 2.4

@export_group("Jump & Navigation")
@export var jump_velocity: float = 6.2
@export var jump_sound: AudioStream = preload("res://assets/audio/player/jump.wav")

@export_group("Combat Support")
@export var target_detection_range: float = 16.0
@export var fire_rate: float = 0.5
@export var companion_damage: float = 8.0
@export var accuracy_spread: float = 0.15
@export var burst_count: int = 3
@export var burst_cooldown: float = 1.2

@export_group("Revive System")
@export var revive_channel_time: float = 2.5
@export var revive_health_amount: float = 50.0

@export_group("Loyalty & Betrayal")
@export var max_loyalty: float = 100.0
@export var loyalty_loss_per_hit: float = 30.0
@export var betrayal_enabled: bool = true
@export var trigger_betrayal_key: Key = KEY_B

@export_group("Prefabs & Audio")
@export var projectile_prefab: PackedScene = preload("res://prefabs/vfx/EnemyProjectile.tscn")
@export var muzzle_flash_prefab: PackedScene = preload("res://prefabs/vfx/MuzzleFlash.tscn")
@export var shoot_sound: AudioStream = preload("res://assets/audio/weapons/pistol_fire.wav")
@export var revive_sound: AudioStream = preload("res://assets/audio/ui/pickup_ammo.wav")
@export var betrayal_sound: AudioStream = preload("res://assets/audio/weapons/cannon_fire.wav")

func _ready() -> void:
	add_to_group("allies")
	add_to_group("companion")
	walk_speed = 5.2
	sprint_speed = 9.0

	_ensure_state_machine()
	super._ready()

	if anim_player:
		for a in ["idle", "walk", "sprint", "holding-right", "holding-right-shoot", "jump", "fall", "interact-right"]:
			for b in ["idle", "walk", "sprint", "holding-right", "holding-right-shoot", "jump", "fall", "interact-right"]:
				if a != b:
					anim_player.set_blend_time(a, b, 0.15)


func _ensure_state_machine() -> void:
	if not state_machine:
		state_machine = AIStateMachine.new()
		state_machine.name = "StateMachine"
		add_child(state_machine)

		var follow_state = AICompanionState.new()
		follow_state.name = "Follow"
		follow_state.mode = AICompanionState.Mode.FORMATION_FOLLOW
		follow_state.follow_distance_min = follow_distance_min
		follow_state.follow_distance_max = follow_distance_max
		follow_state.shoulder_offset_distance = shoulder_offset_distance
		follow_state.jump_velocity = jump_velocity
		follow_state.jump_sound = jump_sound
		follow_state.target_detection_range = target_detection_range
		follow_state.betrayal_enabled = betrayal_enabled
		follow_state.trigger_betrayal_key = trigger_betrayal_key
		follow_state.max_loyalty = max_loyalty
		follow_state.loyalty_loss_per_hit = loyalty_loss_per_hit
		state_machine.add_child(follow_state)

		var combat_state = AICompanionState.new()
		combat_state.name = "Combat"
		combat_state.mode = AICompanionState.Mode.COMBAT_SUPPORT
		combat_state.follow_distance_min = follow_distance_min
		combat_state.follow_distance_max = follow_distance_max
		combat_state.shoulder_offset_distance = shoulder_offset_distance
		combat_state.jump_velocity = jump_velocity
		combat_state.jump_sound = jump_sound
		combat_state.target_detection_range = target_detection_range
		combat_state.fire_rate = fire_rate
		combat_state.companion_damage = companion_damage
		combat_state.accuracy_spread = accuracy_spread
		combat_state.burst_count = burst_count
		combat_state.burst_cooldown = burst_cooldown
		combat_state.projectile_prefab = projectile_prefab
		combat_state.muzzle_flash_prefab = muzzle_flash_prefab
		combat_state.shoot_sound = shoot_sound
		combat_state.betrayal_enabled = betrayal_enabled
		combat_state.trigger_betrayal_key = trigger_betrayal_key
		combat_state.max_loyalty = max_loyalty
		combat_state.loyalty_loss_per_hit = loyalty_loss_per_hit
		state_machine.add_child(combat_state)

		var revive_state = AICompanionState.new()
		revive_state.name = "Revive"
		revive_state.mode = AICompanionState.Mode.REVIVE_PLAYER
		revive_state.revive_channel_time = revive_channel_time
		revive_state.revive_health_amount = revive_health_amount
		revive_state.revive_sound = revive_sound
		revive_state.jump_velocity = jump_velocity
		revive_state.jump_sound = jump_sound
		revive_state.betrayal_enabled = betrayal_enabled
		revive_state.trigger_betrayal_key = trigger_betrayal_key
		state_machine.add_child(revive_state)

		var betray_state = AICompanionState.new()
		betray_state.name = "Betrayed"
		betray_state.mode = AICompanionState.Mode.BETRAYAL
		betray_state.target_detection_range = target_detection_range
		betray_state.fire_rate = fire_rate
		betray_state.companion_damage = companion_damage
		betray_state.accuracy_spread = accuracy_spread
		betray_state.burst_count = burst_count
		betray_state.burst_cooldown = burst_cooldown
		betray_state.projectile_prefab = projectile_prefab
		betray_state.muzzle_flash_prefab = muzzle_flash_prefab
		betray_state.shoot_sound = shoot_sound
		betray_state.betrayal_sound = betrayal_sound
		betray_state.jump_velocity = jump_velocity
		betray_state.jump_sound = jump_sound
		state_machine.add_child(betray_state)

		state_machine.initial_state = NodePath("Follow")
		state_machine.setup(self)
