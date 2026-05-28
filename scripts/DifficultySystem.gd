extends Node

class_name DifficultySystem

enum Difficulty {
	EASY,
	NORMAL,
	HARD,
	HELL
}

var current_difficulty = Difficulty.NORMAL

var difficulty_settings = {
	Difficulty.EASY: {
		"name": "简单",
		"description": "轻松冒险，享受探索",
		"hp_multiplier": 1.5,
		"attack_multiplier": 1.2,
		"enemy_hp_multiplier": 0.7,
		"enemy_attack_multiplier": 0.6,
		"enemy_speed_multiplier": 0.7,
		"enemy_detection_range": 0.7,
		"exp_multiplier": 0.8,
		"gold_multiplier": 0.8,
		"trap_damage_multiplier": 0.5,
		"chest_item_bonus": 1,
		"enemy_spawn_rate": 0.6,
		"trap_spawn_rate": 0.4,
		"dodge_bonus": 10,
		"death_penalty": false,
		"color": Color(0.3, 0.8, 0.3)
	},
	Difficulty.NORMAL: {
		"name": "普通",
		"description": "标准挑战，平衡体验",
		"hp_multiplier": 1.0,
		"attack_multiplier": 1.0,
		"enemy_hp_multiplier": 1.0,
		"enemy_attack_multiplier": 1.0,
		"enemy_speed_multiplier": 1.0,
		"enemy_detection_range": 1.0,
		"exp_multiplier": 1.0,
		"gold_multiplier": 1.0,
		"trap_damage_multiplier": 1.0,
		"chest_item_bonus": 0,
		"enemy_spawn_rate": 1.0,
		"trap_spawn_rate": 1.0,
		"dodge_bonus": 0,
		"death_penalty": false,
		"color": Color(0.9, 0.9, 0.3)
	},
	Difficulty.HARD: {
		"name": "困难",
		"description": "严峻考验，步步为营",
		"hp_multiplier": 0.8,
		"attack_multiplier": 0.9,
		"enemy_hp_multiplier": 1.5,
		"enemy_attack_multiplier": 1.4,
		"enemy_speed_multiplier": 1.3,
		"enemy_detection_range": 1.4,
		"exp_multiplier": 1.3,
		"gold_multiplier": 1.3,
		"trap_damage_multiplier": 1.5,
		"chest_item_bonus": -1,
		"enemy_spawn_rate": 1.5,
		"trap_spawn_rate": 1.5,
		"dodge_bonus": -5,
		"death_penalty": true,
		"color": Color(0.9, 0.4, 0.2)
	},
	Difficulty.HELL: {
		"name": "地狱",
		"description": "绝命深渊，九死一生",
		"hp_multiplier": 0.5,
		"attack_multiplier": 0.7,
		"enemy_hp_multiplier": 2.5,
		"enemy_attack_multiplier": 2.0,
		"enemy_speed_multiplier": 1.6,
		"enemy_detection_range": 1.8,
		"exp_multiplier": 2.0,
		"gold_multiplier": 2.0,
		"trap_damage_multiplier": 2.5,
		"chest_item_bonus": -2,
		"enemy_spawn_rate": 2.0,
		"trap_spawn_rate": 2.0,
		"dodge_bonus": -10,
		"death_penalty": true,
		"color": Color(0.9, 0.1, 0.1)
	}
}

func set_difficulty(difficulty: int):
	current_difficulty = difficulty

func get_settings() -> Dictionary:
	return difficulty_settings[current_difficulty]

func get_name() -> String:
	return difficulty_settings[current_difficulty].name

func get_description() -> String:
	return difficulty_settings[current_difficulty].description

func get_color() -> Color:
	return difficulty_settings[current_difficulty].color

func apply_to_player(player: Player):
	var settings = get_settings()
	player.max_hp = int(player.max_hp * settings.hp_multiplier)
	player.current_hp = player.max_hp
	player.attack = int(player.attack * settings.attack_multiplier)
	player.dodge += settings.dodge_bonus

func apply_to_enemy(enemy: Enemy):
	var settings = get_settings()
	enemy.max_hp = int(enemy.max_hp * settings.enemy_hp_multiplier)
	enemy.current_hp = enemy.max_hp
	enemy.attack = int(enemy.attack * settings.enemy_attack_multiplier)
	enemy.move_speed *= settings.enemy_speed_multiplier
	enemy.detection_range *= settings.enemy_detection_range

func get_scaled_trap_damage(base_damage: int) -> int:
	return int(base_damage * get_settings().trap_damage_multiplier)

func get_scaled_exp(base_exp: int) -> int:
	return int(base_exp * get_settings().exp_multiplier)

func get_scaled_gold(base_gold: int) -> int:
	return int(base_gold * get_settings().gold_multiplier)

func get_enemy_spawn_chance() -> float:
	return get_settings().enemy_spawn_rate

func get_trap_spawn_chance() -> float:
	return get_settings().trap_spawn_rate

func get_chest_item_bonus() -> int:
	return get_settings().chest_item_bonus

func has_death_penalty() -> bool:
	return get_settings().death_penalty

func get_all_difficulties() -> Array:
	return [Difficulty.EASY, Difficulty.NORMAL, Difficulty.HARD, Difficulty.HELL]

func save_data() -> Dictionary:
	return {"current_difficulty": current_difficulty}

func load_data(data: Dictionary):
	if data.has("current_difficulty"):
		current_difficulty = data["current_difficulty"]
