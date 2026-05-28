extends Node

class_name AchievementSystem

signal achievement_unlocked(achievement_id: String)
signal achievement_reward_claimed(achievement_id: String)

var achievements = {}
var unlocked_achievements = []
var stats = {
	"enemies_killed": 0,
	"chests_opened": 0,
	"traps_triggered": 0,
	"levels_cleared": 0,
	"gold_earned": 0,
	"items_equipped": 0,
	"potions_used": 0,
	"distance_walked": 0,
	"bosses_killed": 0,
	"secrets_found": 0,
	"deaths": 0,
	"highest_level": 0,
	"max_combo": 0,
	"perfect_floors": 0,
	"total_playtime": 0.0
}

func _ready():
	define_achievements()
	load_achievements()

func define_achievements():
	achievements = {
		"first_blood": {
			"name": "初次杀敌",
			"description": "击败第一个怪物",
			"condition": "enemies_killed",
			"target": 1,
			"reward": {"type": "gold", "value": 50},
			"hidden": false,
			"icon_color": Color(0.8, 0.2, 0.2)
		},
		"monster_slayer": {
			"name": "怪物猎手",
			"description": "击败50个怪物",
			"condition": "enemies_killed",
			"target": 50,
			"reward": {"type": "item", "value": "weapon"},
			"hidden": false,
			"icon_color": Color(0.8, 0.4, 0.2)
		},
		"exterminator": {
			"name": "歼灭者",
			"description": "击败200个怪物",
			"condition": "enemies_killed",
			"target": 200,
			"reward": {"type": "stat", "value": {"attack": 10}},
			"hidden": false,
			"icon_color": Color(0.9, 0.2, 0.2)
		},
		"treasure_hunter": {
			"name": "寻宝猎人",
			"description": "打开20个宝箱",
			"condition": "chests_opened",
			"target": 20,
			"reward": {"type": "gold", "value": 200},
			"hidden": false,
			"icon_color": Color(0.8, 0.6, 0.2)
		},
		"hoarder": {
			"name": "宝库霸主",
			"description": "打开100个宝箱",
			"condition": "chests_opened",
			"target": 100,
			"reward": {"type": "item", "value": "armor"},
			"hidden": false,
			"icon_color": Color(0.9, 0.7, 0.1)
		},
		"trap_dancer": {
			"name": "陷阱舞者",
			"description": "触发30个陷阱仍然存活",
			"condition": "traps_triggered",
			"target": 30,
			"reward": {"type": "stat", "value": {"dodge": 10}},
			"hidden": false,
			"icon_color": Color(0.6, 0.2, 0.8)
		},
		"deep_diver": {
			"name": "深渊探索者",
			"description": "到达第10层地牢",
			"condition": "levels_cleared",
			"target": 10,
			"reward": {"type": "gold", "value": 500},
			"hidden": false,
			"icon_color": Color(0.2, 0.4, 0.8)
		},
		"abyss_walker": {
			"name": "深渊行者",
			"description": "到达第25层地牢",
			"condition": "levels_cleared",
			"target": 25,
			"reward": {"type": "stat", "value": {"max_hp": 100}},
			"hidden": false,
			"icon_color": Color(0.1, 0.2, 0.6)
		},
		"rich_adventurer": {
			"name": "富甲一方",
			"description": "累计获得5000金币",
			"condition": "gold_earned",
			"target": 5000,
			"reward": {"type": "item", "value": "consumable"},
			"hidden": false,
			"icon_color": Color(0.9, 0.8, 0.2)
		},
		"equipped_warrior": {
			"name": "装备达人",
			"description": "装备10件物品",
			"condition": "items_equipped",
			"target": 10,
			"reward": {"type": "stat", "value": {"defense": 5}},
			"hidden": false,
			"icon_color": Color(0.5, 0.5, 0.8)
		},
		"healer": {
			"name": "药水依赖",
			"description": "使用30瓶药水",
			"condition": "potions_used",
			"target": 30,
			"reward": {"type": "item", "value": "consumable"},
			"hidden": false,
			"icon_color": Color(0.2, 0.8, 0.4)
		},
		"marathon_runner": {
			"name": "马拉松勇士",
			"description": "累计行走10000格",
			"condition": "distance_walked",
			"target": 10000,
			"reward": {"type": "stat", "value": {"dodge": 5}},
			"hidden": false,
			"icon_color": Color(0.4, 0.6, 0.4)
		},
		"death_defier": {
			"name": "死亡蔑视者",
			"description": "不死亡通关5层",
			"condition": "perfect_floors",
			"target": 5,
			"reward": {"type": "stat", "value": {"max_hp": 50}},
			"hidden": true,
			"icon_color": Color(0.9, 0.1, 0.9)
		},
		"dragon_slayer": {
			"name": "屠龙勇士",
			"description": "击败恶魔级怪物10只",
			"condition": "bosses_killed",
			"target": 10,
			"reward": {"type": "item", "value": "legendary"},
			"hidden": true,
			"icon_color": Color(1.0, 0.4, 0.1)
		},
		"secret_finder": {
			"name": "秘境发现者",
			"description": "发现5个秘密区域",
			"condition": "secrets_found",
			"target": 5,
			"reward": {"type": "gold", "value": 1000},
			"hidden": true,
			"icon_color": Color(0.6, 0.4, 0.8)
		},
		"undying": {
			"name": "不死传说",
			"description": "累计游戏时间超过1小时",
			"condition": "total_playtime",
			"target": 3600,
			"reward": {"type": "stat", "value": {"max_hp": 200, "attack": 5}},
			"hidden": true,
			"icon_color": Color(0.2, 0.8, 0.8)
		}
	}

func track_event(event: String, value: int = 1):
	if stats.has(event):
		stats[event] += value
	check_achievements()

func set_stat(event: String, value: int):
	if stats.has(event):
		stats[event] = max(stats[event], value)
	check_achievements()

func check_achievements():
	for id in achievements:
		if id in unlocked_achievements:
			continue
		var achievement = achievements[id]
		var condition = achievement.condition
		if stats.has(condition) and stats[condition] >= achievement.target:
			unlock_achievement(id)

func unlock_achievement(id: String):
	if id in unlocked_achievements:
		return
	unlocked_achievements.append(id)
	emit_signal("achievement_unlocked", id)
	save_achievements()

func claim_reward(id: String, player: Player) -> bool:
	if id not in unlocked_achievements:
		return false
	var achievement = achievements[id]
	var reward = achievement.reward
	
	match reward.type:
		"gold":
			player.add_gold(reward.value)
		"stat":
			for stat_name in reward.value:
				match stat_name:
					"max_hp":
						player.max_hp += reward.value[stat_name]
						player.current_hp += reward.value[stat_name]
					"attack":
						player.attack += reward.value[stat_name]
					"defense":
						player.defense += reward.value[stat_name]
					"dodge":
						player.dodge += reward.value[stat_name]
		"item":
			var item_system = ItemSystem.new()
			match reward.value:
				"weapon":
					player.add_item(item_system.get_random_item(3))
				"armor":
					player.add_item(item_system.get_random_item(3))
				"consumable":
					player.add_item(item_system.get_health_potion())
				"legendary":
					player.add_item(item_system.get_random_item(10))
	
	player.emit_signal("stats_changed")
	emit_signal("achievement_reward_claimed", id)
	return true

func get_progress(id: String) -> float:
	if id in unlocked_achievements:
		return 1.0
	var achievement = achievements[id]
	var condition = achievement.condition
	if stats.has(condition):
		return min(1.0, float(stats[condition]) / float(achievement.target))
	return 0.0

func get_unlocked_count() -> int:
	return unlocked_achievements.size()

func get_total_count() -> int:
	return achievements.size()

func is_unlocked(id: String) -> bool:
	return id in unlocked_achievements

func is_hidden(id: String) -> bool:
	return achievements[id].get("hidden", false)

func get_visible_achievements() -> Array:
	var result = []
	for id in achievements:
		if not achievements[id].get("hidden", false) or id in unlocked_achievements:
			result.append(id)
	return result

func save_achievements():
	var save_data = {
		"unlocked": unlocked_achievements,
		"stats": stats
	}
	var file = FileAccess.open("user://achievements.save", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data))
		file.close()

func load_achievements():
	if not FileAccess.file_exists("user://achievements.save"):
		return
	var file = FileAccess.open("user://achievements.save", FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		var json = JSON.new()
		if json.parse(json_string) == OK:
			var data = json.data
			if data:
				unlocked_achievements = data.get("unlocked", [])
				var loaded_stats = data.get("stats", {})
				for key in loaded_stats:
					if stats.has(key):
						stats[key] = loaded_stats[key]

func reset_achievements():
	unlocked_achievements.clear()
	for key in stats:
		stats[key] = 0
	save_achievements()
