class_name RunSettings
extends RefCounted

enum Difficulty {
	CASUAL,
	NORMAL,
	HARDCORE,
	MADNESS
}

static var current_difficulty: Difficulty = Difficulty.NORMAL

static func get_difficulty_name(diff: Difficulty = current_difficulty) -> String:
	match diff:
		Difficulty.CASUAL: return "CASUAL (CHILL)"
		Difficulty.NORMAL: return "NORMAL (BALANCED)"
		Difficulty.HARDCORE: return "HARDCORE (INTENSE)"
		Difficulty.MADNESS: return "MEGA MADNESS (EXTREME)"
	return "NORMAL"


static func get_difficulty_color(diff: Difficulty = current_difficulty) -> Color:
	match diff:
		Difficulty.CASUAL: return Color(0.3, 0.9, 0.5)
		Difficulty.NORMAL: return Color(0.2, 0.7, 1.0)
		Difficulty.HARDCORE: return Color(1.0, 0.6, 0.2)
		Difficulty.MADNESS: return Color(1.0, 0.2, 0.3)
	return Color.WHITE


static func get_difficulty_description(diff: Difficulty = current_difficulty) -> String:
	match diff:
		Difficulty.CASUAL: return "Slower enemies, lower damage, relaxed spawns, +35% player damage."
		Difficulty.NORMAL: return "The standard roguelite experience with balanced pacing and scaling."
		Difficulty.HARDCORE: return "+30% enemy count, faster aggressive enemies, +50% bonus XP gain!"
		Difficulty.MADNESS: return "Relentless hordes, extreme density, elite swarms, +120% bonus XP!"
	return ""


static func get_multipliers(diff: Difficulty = current_difficulty) -> Dictionary:
	match diff:
		Difficulty.CASUAL:
			return {
				"hp_mult": 0.65,
				"speed_mult": 0.85,
				"damage_mult": 0.6,
				"spawn_interval_mult": 1.35,
				"enemy_cap_mult": 0.75,
				"xp_mult": 1.25,
				"player_dmg_mult": 1.35
			}
		Difficulty.NORMAL:
			return {
				"hp_mult": 1.0,
				"speed_mult": 1.0,
				"damage_mult": 1.0,
				"spawn_interval_mult": 1.0,
				"enemy_cap_mult": 1.0,
				"xp_mult": 1.0,
				"player_dmg_mult": 1.0
			}
		Difficulty.HARDCORE:
			return {
				"hp_mult": 1.35,
				"speed_mult": 1.18,
				"damage_mult": 1.3,
				"spawn_interval_mult": 0.75,
				"enemy_cap_mult": 1.35,
				"xp_mult": 1.5,
				"player_dmg_mult": 1.0
			}
		Difficulty.MADNESS:
			return {
				"hp_mult": 1.8,
				"speed_mult": 1.3,
				"damage_mult": 1.5,
				"spawn_interval_mult": 0.55,
				"enemy_cap_mult": 1.65,
				"xp_mult": 2.2,
				"player_dmg_mult": 1.1
			}
	return {
		"hp_mult": 1.0,
		"speed_mult": 1.0,
		"damage_mult": 1.0,
		"spawn_interval_mult": 1.0,
		"enemy_cap_mult": 1.0,
		"xp_mult": 1.0,
		"player_dmg_mult": 1.0
	}
