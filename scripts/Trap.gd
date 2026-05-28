extends Area2D

class_name Trap

@export var trap_type = "spike"
@export var damage = 15
@export var cooldown = 2.0
@export var dungeon_level = 1

var is_armed = true
var cooldown_timer = 0
var random = RandomNumberGenerator.new()

var trap_types = {
	"spike": {"damage": 15, "color": Color(0.5, 0.5, 0.5)},
	"poison": {"damage": 10, "color": Color(0.2, 0.6, 0.2)},
	"fire": {"damage": 25, "color": Color(0.8, 0.3, 0.1)},
	"lightning": {"damage": 20, "color": Color(0.8, 0.8, 0.2)}
}

func _ready():
	random.randomize()
	setup_trap()
	body_entered.connect(_on_body_entered)

func setup_trap():
	if trap_types.has(trap_type):
		var stats = trap_types[trap_type]
		damage = stats.damage + dungeon_level * 3

func _process(delta):
	if cooldown_timer > 0:
		cooldown_timer -= delta
		if cooldown_timer <= 0:
			is_armed = true

func _on_body_entered(body: Node):
	if not is_armed:
		return
	
	if body and body.is_in_group("player"):
		trigger_trap(body)

func trigger_trap(target: Node):
	is_armed = false
	cooldown_timer = cooldown
	
	var actual_damage = damage + random.randi_range(-3, 3)
	actual_damage = max(5, actual_damage)
	
	if target and target.has_method("take_damage"):
		target.take_damage(actual_damage, self)
	
	var tree = get_tree()
	if tree and tree.get_root().has_node("AchievementSystem"):
		var ach = tree.get_root().get_node("AchievementSystem")
		ach.track_event("traps_triggered")

func set_level_scaling(level: int):
	damage = 10 + level * 5
