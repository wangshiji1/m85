extends CharacterBody2D

class_name Enemy

@export var enemy_type = "slime"
@export var move_speed = 50.0
@export var tile_size = 32
@export var detection_range = 200.0
@export var attack_range = 50.0
@export var attack_cooldown = 1.2

var max_hp = 30
var current_hp = 30
var attack = 8
var defense = 2
var exp_reward = 25
var gold_reward = 10

var attack_timer = 0.0
var is_attacking = false
var target: Node2D = null

var random = RandomNumberGenerator.new()
var patrol_direction = Vector2.ZERO
var patrol_timer = 0.0

var enemy_types = {
	"slime": {"hp": 30, "attack": 8, "defense": 2, "exp": 25, "gold": 10, "color": Color(0.2, 0.8, 0.2)},
	"skeleton": {"hp": 45, "attack": 12, "defense": 4, "exp": 40, "gold": 20, "color": Color(0.8, 0.8, 0.8)},
	"goblin": {"hp": 35, "attack": 15, "defense": 3, "exp": 35, "gold": 25, "color": Color(0.4, 0.6, 0.2)},
	"orc": {"hp": 60, "attack": 18, "defense": 6, "exp": 60, "gold": 40, "color": Color(0.5, 0.3, 0.2)},
	"demon": {"hp": 80, "attack": 22, "defense": 8, "exp": 100, "gold": 80, "color": Color(0.8, 0.2, 0.2)}
}

signal died
signal gold_dropped

func _ready():
	random.randomize()
	setup_enemy()
	patrol_direction = Vector2(
		random.randf_range(-1, 1),
		random.randf_range(-1, 1)
	).normalized()

func setup_enemy():
	if enemy_types.has(enemy_type):
		var stats = enemy_types[enemy_type]
		max_hp = stats.hp
		current_hp = max_hp
		attack = stats.attack
		defense = stats.defense
		exp_reward = stats.exp
		gold_reward = stats.gold

func _physics_process(delta):
	if attack_timer > 0:
		attack_timer -= delta
	
	if is_attacking:
		velocity = Vector2.ZERO
		return
	
	if not target or not is_instance_valid(target):
		find_target()
		patrol(delta)
		return
	
	var distance = global_position.distance_to(target.global_position)
	
	if distance <= attack_range:
		velocity = Vector2.ZERO
		if attack_timer <= 0:
			perform_attack()
	elif distance <= detection_range:
		move_towards_target()
	else:
		patrol(delta)

func find_target():
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		target = players[0]

func patrol(delta):
	patrol_timer -= delta
	if patrol_timer <= 0:
		patrol_direction = Vector2(
			random.randf_range(-1, 1),
			random.randf_range(-1, 1)
		).normalized()
		patrol_timer = random.randf_range(1.0, 3.0)
	
	velocity = patrol_direction * move_speed * 0.3
	move_and_slide()

func move_towards_target():
	if not target or not is_instance_valid(target):
		return
	
	var direction = (target.global_position - global_position).normalized()
	velocity = direction * move_speed
	move_and_slide()

func perform_attack():
	if not target or not is_instance_valid(target):
		return
	
	is_attacking = true
	attack_timer = attack_cooldown
	
	if target.has_method("take_damage"):
		var damage = calculate_damage()
		target.take_damage(damage, self)
	
	await get_tree().create_timer(0.4).timeout
	is_attacking = false

func calculate_damage() -> int:
	var variance = random.randi_range(-2, 2)
	return max(1, attack + variance)

func take_damage(amount: int, attacker):
	var actual_damage = max(1, amount - defense)
	current_hp -= actual_damage
	
	create_damage_number(actual_damage)
	
	if not target and attacker:
		target = attacker
	
	if current_hp <= 0:
		die(attacker)

func create_damage_number(damage: int):
	var label = Label.new()
	label.text = str(damage)
	label.add_theme_font_size_override("font_size", 16)
	label.modulate = Color.RED
	label.position = Vector2(-8, -20)
	add_child(label)
	
	var tween = create_tween()
	tween.tween_property(label, "position:y", -40, 0.8)
	tween.parallel().tween_property(label, "modulate:a", 0, 0.8)
	tween.tween_callback(label.queue_free)

func die(attacker):
	if attacker and attacker.has_method("gain_exp"):
		attacker.gain_exp(exp_reward)
	if attacker and attacker.has_method("add_gold"):
		attacker.add_gold(gold_reward)
	
	var tree = get_tree()
	if tree and tree.get_root().has_node("AchievementSystem"):
		var ach = tree.get_root().get_node("AchievementSystem")
		ach.track_event("enemies_killed")
		if enemy_type == "demon":
			ach.track_event("bosses_killed")
	
	emit_signal("died")
	emit_signal("gold_dropped", gold_reward)
	queue_free()

func set_level_scaling(level: int):
	var multiplier = 1.0 + (level - 1) * 0.15
	max_hp = int(max_hp * multiplier)
	current_hp = max_hp
	attack = int(attack * multiplier)
	defense = int(defense * multiplier)
	exp_reward = int(exp_reward * multiplier)
	gold_reward = int(gold_reward * multiplier)
