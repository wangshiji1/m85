extends Node

class_name ItemSystem

var random = RandomNumberGenerator.new()

var weapons = [
	{"name": "生锈短剑", "type": "weapon", "damage": 5, "rarity": "common"},
	{"name": "铁剑", "type": "weapon", "damage": 10, "rarity": "common"},
	{"name": "精钢剑", "type": "weapon", "damage": 15, "rarity": "uncommon"},
	{"name": "火焰剑", "type": "weapon", "damage": 22, "rarity": "rare"},
	{"name": "雷霆之刃", "type": "weapon", "damage": 30, "rarity": "epic"},
	{"name": "龙牙巨剑", "type": "weapon", "damage": 40, "rarity": "legendary"}
]

var armors = [
	{"name": "布甲", "type": "armor", "defense_bonus": 2, "dodge_bonus": 0, "rarity": "common"},
	{"name": "皮甲", "type": "armor", "defense_bonus": 4, "dodge_bonus": 2, "rarity": "common"},
	{"name": "链甲", "type": "armor", "defense_bonus": 7, "dodge_bonus": 1, "rarity": "uncommon"},
	{"name": "板甲", "type": "armor", "defense_bonus": 12, "dodge_bonus": 0, "rarity": "rare"},
	{"name": "龙鳞甲", "type": "armor", "defense_bonus": 18, "dodge_bonus": 3, "rarity": "epic"},
	{"name": "暗影斗篷", "type": "armor", "defense_bonus": 8, "dodge_bonus": 10, "rarity": "legendary"}
]

var consumables = [
	{"name": "小型生命药水", "type": "consumable", "effect": "heal", "value": 30, "rarity": "common"},
	{"name": "中型生命药水", "type": "consumable", "effect": "heal", "value": 60, "rarity": "uncommon"},
	{"name": "大型生命药水", "type": "consumable", "effect": "heal", "value": 100, "rarity": "rare"},
	{"name": "力量药剂", "type": "consumable", "effect": "attack_boost", "value": 5, "rarity": "rare"},
	{"name": "铁皮药剂", "type": "consumable", "effect": "defense_boost", "value": 5, "rarity": "rare"}
]

func _ready():
	random.randomize()

func get_random_item(level: int = 1) -> Dictionary:
	var item_pool = []
	var rarity_roll = random.randi() % 100
	
	if rarity_roll < 50 - level * 2:
		item_pool = get_items_by_rarity("common")
	elif rarity_roll < 80 - level:
		item_pool = get_items_by_rarity("uncommon")
	elif rarity_roll < 92:
		item_pool = get_items_by_rarity("rare")
	elif rarity_roll < 98:
		item_pool = get_items_by_rarity("epic")
	else:
		item_pool = get_items_by_rarity("legendary")
	
	if item_pool.is_empty():
		item_pool = get_items_by_rarity("common")
	
	var selected_item = item_pool[random.randi() % item_pool.size()]
	return selected_item.duplicate()

func get_items_by_rarity(rarity: String) -> Array:
	var result = []
	for weapon in weapons:
		if weapon.rarity == rarity:
			result.append(weapon)
	for armor in armors:
		if armor.rarity == rarity:
			result.append(armor)
	for consumable in consumables:
		if consumable.rarity == rarity:
			result.append(consumable)
	return result

func get_starting_weapon() -> Dictionary:
	return weapons[0].duplicate()

func get_starting_armor() -> Dictionary:
	return armors[0].duplicate()

func get_health_potion() -> Dictionary:
	return consumables[0].duplicate()

func get_item_color(rarity: String) -> Color:
	match rarity:
		"common":
			return Color(0.8, 0.8, 0.8)
		"uncommon":
			return Color(0.2, 0.8, 0.2)
		"rare":
			return Color(0.2, 0.4, 1.0)
		"epic":
			return Color(0.8, 0.2, 0.8)
		"legendary":
			return Color(1.0, 0.8, 0.2)
		_:
			return Color.WHITE
