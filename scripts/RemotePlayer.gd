extends CharacterBody2D

class_name RemotePlayer

var peer_id = 0
var player_name = "冒险者"
var player_color = Color(0.9, 0.3, 0.3)
var current_hp = 100
var max_hp = 100
var target_position = Vector2.ZERO
var facing = Vector2.RIGHT

var sprite: ColorRect
var name_label: Label
var health_bar: ColorRect
var health_bar_bg: ColorRect

func _ready():
	sprite = ColorRect.new()
	sprite.size = Vector2(24, 28)
	sprite.color = player_color
	sprite.position = Vector2(-12, -14)
	add_child(sprite)
	
	name_label = Label.new()
	name_label.text = player_name
	name_label.add_theme_font_size_override("font_size", 10)
	name_label.position = Vector2(-20, -28)
	name_label.modulate = Color.WHITE
	add_child(name_label)
	
	health_bar_bg = ColorRect.new()
	health_bar_bg.size = Vector2(30, 4)
	health_bar_bg.color = Color(0.2, 0.2, 0.2)
	health_bar_bg.position = Vector2(-15, -4)
	add_child(health_bar_bg)
	
	health_bar = ColorRect.new()
	health_bar.size = Vector2(30, 4)
	health_bar.color = Color(0.2, 0.8, 0.2)
	health_bar.position = Vector2(-15, -4)
	add_child(health_bar)

func _process(delta):
	position = position.lerp(target_position, 0.2)
	update_health_bar()

func set_target_position(pos: Vector2):
	target_position = pos

func set_facing(dir: Vector2):
	facing = dir

func update_health_bar():
	var percent = float(current_hp) / float(max_hp)
	health_bar.size.x = 30 * percent
	
	if percent > 0.5:
		health_bar.color = Color(0.2, 0.8, 0.2)
	elif percent > 0.25:
		health_bar.color = Color(0.8, 0.8, 0.2)
	else:
		health_bar.color = Color(0.8, 0.2, 0.2)

func set_player_data(data: Dictionary):
	if data.has("name"):
		player_name = data.name
		name_label.text = player_name
	if data.has("color"):
		player_color = data.color
		sprite.color = player_color
	if data.has("current_hp"):
		current_hp = data.current_hp
	if data.has("max_hp"):
		max_hp = data.max_hp

func play_attack_animation():
	sprite.modulate = Color.WHITE
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.5, 1.5, 1.5), 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.2)

func play_hit_animation():
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.3, 0.3), 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.3)
