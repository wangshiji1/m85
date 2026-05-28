extends CharacterBody2D

class_name Player

@export var move_speed = 128.0
@export var tile_size = 32

var max_hp = 100
var current_hp = 100
var attack = 15
var defense = 5
var dodge = 10
var level = 1
var exp = 0
var exp_to_next = 100
var gold = 0

var inventory = []
var max_inventory = 20

var equipped_weapon = null
var equipped_armor = null

var is_attacking = false
var attack_cooldown = 0.5
var attack_timer = 0

var facing = Vector2.RIGHT

var random = RandomNumberGenerator.new()

signal health_changed
signal stats_changed
signal level_up
signal enemy_killed
signal gold_changed

func _ready():
	random.randomize()

func _physics_process(delta):
	if attack_timer > 0:
		attack_timer -= delta
	
	var input_dir = Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_up", "move_down")
	).normalized()
	
	if input_dir != Vector2.ZERO:
		facing = input_dir
		velocity = input_dir * move_speed
		move_and_slide()
	else:
		velocity = Vector2.ZERO
	
	if Input.is_action_just_pressed("attack") and attack_timer <= 0:
		perform_attack()

func perform_attack():
	is_attacking = true
	attack_timer = attack_cooldown
	
	var attack_pos = global_position + facing * tile_size
	
	for body in get_world_2d().direct_space_state.intersect_point(attack_pos, 32):
		var collider = body["collider"]
		if collider.has_method("take_damage"):
			var damage = calculate_damage()
			collider.take_damage(damage, self)
	
	await get_tree().create_timer(0.2).timeout
	is_attacking = false

func calculate_damage() -> int:
	var base_damage = attack
	if equipped_weapon:
		base_damage += equipped_weapon.damage
	var variance = random.randi_range(-2, 2)
	return max(1, base_damage + variance)

func take_damage(amount: int, attacker):
	var total_dodge = dodge
	if equipped_armor:
		total_dodge += equipped_armor.dodge_bonus
	
	var dodge_roll = random.randi() % 100
	if dodge_roll < total_dodge:
		emit_signal("health_changed")
		return
	
	var total_defense = defense
	if equipped_armor:
		total_defense += equipped_armor.defense_bonus
	
	var actual_damage = max(1, amount - total_defense)
	current_hp -= actual_damage
	emit_signal("health_changed")
	
	if current_hp <= 0:
		die()

func heal(amount: int):
	current_hp = min(max_hp, current_hp + amount)
	emit_signal("health_changed")

func gain_exp(amount: int):
	exp += amount
	while exp >= exp_to_next:
		exp -= exp_to_next
		level_up_player()
	emit_signal("stats_changed")

func level_up_player():
	level += 1
	max_hp += 20
	current_hp = max_hp
	attack += 3
	defense += 1
	dodge += 2
	exp_to_next = int(exp_to_next * 1.5)
	emit_signal("level_up")

func add_gold(amount: int):
	gold += amount
	emit_signal("gold_changed")

func add_item(item) -> bool:
	if inventory.size() < max_inventory:
		inventory.append(item)
		return true
	return false

func remove_item(index: int):
	if index >= 0 and index < inventory.size():
		inventory.remove_at(index)

func equip_item(index: int):
	if index < 0 or index >= inventory.size():
		return
	
	var item = inventory[index]
	if item.type == "weapon":
		if equipped_weapon:
			inventory.append(equipped_weapon)
		equipped_weapon = item
		inventory.remove_at(index)
		emit_signal("stats_changed")
	elif item.type == "armor":
		if equipped_armor:
			inventory.append(equipped_armor)
		equipped_armor = item
		inventory.remove_at(index)
		emit_signal("stats_changed")
	elif item.type == "consumable":
		use_consumable(item)
		inventory.remove_at(index)
		emit_signal("stats_changed")

func use_consumable(item):
	match item.effect:
		"heal":
			heal(item.value)
		"attack_boost":
			attack += item.value
		"defense_boost":
			defense += item.value

func die():
	if get_tree().get_root().has_node("AchievementSystem"):
		var ach = get_tree().get_root().get_node("AchievementSystem")
		ach.track_event("deaths")
	get_tree().change_scene_to_file("res://scenes/GameOver.tscn")

func save_data() -> Dictionary:
	return {
		"max_hp": max_hp,
		"current_hp": current_hp,
		"attack": attack,
		"defense": defense,
		"dodge": dodge,
		"level": level,
		"exp": exp,
		"exp_to_next": exp_to_next,
		"gold": gold,
		"position": [position.x, position.y],
		"inventory": inventory,
		"equipped_weapon": equipped_weapon,
		"equipped_armor": equipped_armor
	}

func load_data(data: Dictionary):
	max_hp = data["max_hp"]
	current_hp = data["current_hp"]
	attack = data["attack"]
	defense = data["defense"]
	dodge = data["dodge"]
	level = data["level"]
	exp = data["exp"]
	exp_to_next = data["exp_to_next"]
	gold = data["gold"]
	position = Vector2(data["position"][0], data["position"][1])
	inventory = data["inventory"]
	equipped_weapon = data["equipped_weapon"]
	equipped_armor = data["equipped_armor"]
