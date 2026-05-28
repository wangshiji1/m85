extends Area2D

class_name Chest

@export var is_opened = false
@export var dungeon_level = 1

var item_system: ItemSystem
var random = RandomNumberGenerator.new()
var contents = []

func _ready():
	random.randomize()
	item_system = ItemSystem.new()
	generate_contents()
	monitoring = true
	area_entered.connect(_on_area_entered)

func generate_contents():
	var num_items = random.randi_range(1, 3)
	for i in range(num_items):
		var item = item_system.get_random_item(dungeon_level)
		contents.append(item)
	
	var gold_amount = random.randi_range(10, 50) * dungeon_level
	contents.append({"name": "金币", "type": "gold", "value": gold_amount, "rarity": "common"})

func _on_area_entered(area: Area2D):
	if is_opened:
		return
	
	var body = area.get_parent()
	if body and body.is_in_group("player"):
		open_chest(body)

func open_chest(player: Node):
	is_opened = true
	
	var tree = get_tree()
	if tree and tree.get_root().has_node("AchievementSystem"):
		var ach = tree.get_root().get_node("AchievementSystem")
		ach.track_event("chests_opened")
	
	for item in contents:
		if item.type == "gold":
			player.add_gold(item.value)
		else:
			player.add_item(item)
	
	queue_free()

func get_contents_count() -> int:
	return contents.size()
