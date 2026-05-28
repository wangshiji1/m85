extends Node2D

class_name GameManager

var current_level = 1
var dungeon_generator: DungeonGenerator
var item_system: ItemSystem
var tile_size = 32

var enemies = []
var chests = []
var traps = []

var player: Player
var map_tiles = []

var camera: Camera2D
var ui_layer: CanvasLayer

@onready var tile_map: TileMap = $TileMap

func _ready():
	dungeon_generator = DungeonGenerator.new()
	item_system = ItemSystem.new()
	
	setup_tile_map()
	generate_dungeon_level()
	setup_ui()

func setup_tile_map():
	var tileset = TileSet.new()
	
	tile_map.terrain_set_add_source(0)
	
	var wall_texture = create_color_texture(Color(0.15, 0.1, 0.2), 32, 32)
	var floor_texture = create_color_texture(Color(0.3, 0.25, 0.35), 32, 32)

func create_color_texture(color: Color, width: int, height: int) -> ImageTexture:
	var image = Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)

func generate_dungeon_level():
	var map = dungeon_generator.generate_dungeon(current_level)
	
	clear_level()
	
	create_tile_map(map)
	spawn_player()
	spawn_enemies(map)
	spawn_chests(map)
	spawn_traps(map)
	position_camera()

func clear_level():
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	
	for chest in chests:
		if is_instance_valid(chest):
			chest.queue_free()
	chests.clear()
	
	for trap in traps:
		if is_instance_valid(trap):
			trap.queue_free()
	traps.clear()

func create_tile_map(map: Array):
	for y in range(map.size()):
		for x in range(map[y].size()):
			var tile = map[y][x]
			var screen_pos = Vector2(x * tile_size, y * tile_size)
			
			match tile:
				DungeonGenerator.Tile.WALL:
					create_wall(screen_pos)
				DungeonGenerator.Tile.FLOOR:
					create_floor(screen_pos)
				DungeonGenerator.Tile.STAIRS_DOWN:
					create_stairs(screen_pos, true)
				DungeonGenerator.Tile.STAIRS_UP:
					create_stairs(screen_pos, false)
				DungeonGenerator.Tile.TRAP:
					create_floor(screen_pos)
				_:
					create_floor(screen_pos)

func create_wall(pos: Vector2):
	var wall = StaticBody2D.new()
	var sprite = ColorRect.new()
	sprite.size = Vector2(tile_size, tile_size)
	sprite.color = Color(0.15, 0.1, 0.2)
	sprite.position = pos
	wall.add_child(sprite)
	
	var collision = CollisionShape2D.new()
	var shape = RectangleShape2D.new()
	shape.size = Vector2(tile_size, tile_size)
	collision.shape = shape
	wall.add_child(collision)
	
	add_child(wall)

func create_floor(pos: Vector2):
	var floor = ColorRect.new()
	floor.size = Vector2(tile_size, tile_size)
	floor.color = Color(0.3, 0.25, 0.35)
	floor.position = pos
	floor.z_index = -1
	add_child(floor)

func create_stairs(pos: Vector2, is_down: bool):
	create_floor(pos)
	
	var stairs = ColorRect.new()
	stairs.size = Vector2(tile_size - 8, tile_size - 8)
	stairs.color = Color(0.6, 0.5, 0.4) if is_down else Color(0.4, 0.5, 0.6)
	stairs.position = pos + Vector2(4, 4)
	add_child(stairs)
	
	if is_down:
		var area = Area2D.new()
		area.position = pos + Vector2(tile_size / 2, tile_size / 2)
		var collision = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(tile_size, tile_size)
		collision.shape = shape
		area.add_child(collision)
		area.body_entered.connect(_on_stairs_entered)
		add_child(area)

func _on_stairs_entered(body: Node):
	if body.is_in_group("player"):
		go_to_next_level()

func spawn_player():
	if not player:
		player = Player.new()
		player.add_to_group("player")
		player.position = dungeon_generator.get_spawn_position()
		add_child(player)
		
		var collision = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(20, 24)
		collision.shape = shape
		player.add_child(collision)
		
		var sprite = ColorRect.new()
		sprite.size = Vector2(24, 28)
		sprite.color = Color(0.3, 0.6, 0.9)
		sprite.position = Vector2(-12, -14)
		player.add_child(sprite)
		
		var area = Area2D.new()
		var area_collision = CollisionShape2D.new()
		var area_shape = RectangleShape2D.new()
		area_shape.size = Vector2(28, 28)
		area_collision.shape = area_shape
		area.add_child(area_collision)
		player.add_child(area)
		
		player.health_changed.connect(update_health_changed)
		player.stats_changed.connect(update_ui)
		player.gold_changed.connect(update_ui)

func spawn_enemies(map: Array):
	var enemy_types = ["slime", "skeleton", "goblin", "orc", "demon"]
	var random = RandomNumberGenerator.new()
	
	for y in range(map.size()):
		for x in range(map[y].size()):
			if map[y][x] == DungeonGenerator.Tile.ENEMY_SPAWN:
				var enemy_type = enemy_types[min(current_level - 1, enemy_types.size() - 1)]
				if random.randi() % 100 < 50 + current_level * 10:
					enemy_type = enemy_types[random.randi() % min(current_level, enemy_types.size() - 1)]
				
				var enemy = Enemy.new()
				enemy.enemy_type = enemy_type
				enemy.position = Vector2(x * tile_size + tile_size / 2, y * tile_size + tile_size / 2)
				enemy.set_level_scaling(current_level)
				add_child(enemy)
				enemies.append(enemy)
				
				var collision = CollisionShape2D.new()
				var shape = RectangleShape2D.new()
				shape.size = Vector2(20, 20)
				collision.shape = shape
				enemy.add_child(collision)
				
				var sprite = ColorRect.new()
				sprite.size = Vector2(24, 24)
				sprite.color = Color(0.8, 0.2, 0.2)
				sprite.position = Vector2(-12, -12)
				enemy.add_child(sprite)

func spawn_chests(map: Array):
	for y in range(map.size()):
		for x in range(map[y].size()):
			if map[y][x] == DungeonGenerator.Tile.CHEST_SPAWN:
				var chest = Chest.new()
				chest.dungeon_level = current_level
				chest.position = Vector2(x * tile_size + tile_size / 2, y * tile_size + tile_size / 2)
				add_child(chest)
				chests.append(chest)
				
				var collision = CollisionShape2D.new()
				var shape = RectangleShape2D.new()
				shape.size = Vector2(24, 24)
				collision.shape = shape
				chest.add_child(collision)
				
				var sprite = ColorRect.new()
				sprite.size = Vector2(24, 20)
				sprite.color = Color(0.8, 0.6, 0.2)
				sprite.position = Vector2(-12, -10)
				chest.add_child(sprite)

func spawn_traps(map: Array):
	var trap_types = ["spike", "poison", "fire", "lightning"]
	var random = RandomNumberGenerator.new()
	
	for y in range(map.size()):
		for x in range(map[y].size()):
			if map[y][x] == DungeonGenerator.Tile.TRAP:
				var trap_type = trap_types[random.randi() % trap_types.size()]
				
				var trap = Trap.new()
				trap.trap_type = trap_type
				trap.dungeon_level = current_level
				trap.position = Vector2(x * tile_size + tile_size / 2, y * tile_size + tile_size / 2)
				add_child(trap)
				traps.append(trap)
				
				var collision = CollisionShape2D.new()
				var shape = RectangleShape2D.new()
				shape.size = Vector2(20, 20)
				collision.shape = shape
				trap.add_child(collision)
				
				var sprite = ColorRect.new()
				sprite.size = Vector2(20, 20)
				sprite.color = Color(0.8, 0.2, 0.2, 0.5)
				sprite.position = Vector2(-10, -10)
				trap.add_child(sprite)

func position_camera():
	if not camera:
		camera = Camera2D.new()
		add_child(camera)
	camera.position = player.position

func go_to_next_level():
	current_level += 1
	save_game(true)
	generate_dungeon_level()

func save_game(auto_save: bool = false):
	var game_data = {
		"current_level": current_level,
		"player_data": player.save_data(),
		"enemies_count": enemies.size()
	}
	SaveSystem.save_game(game_data, auto_save)

func load_game(auto_save: bool = false):
	var game_data = SaveSystem.load_game(auto_save)
	if game_data:
		current_level = game_data.get("current_level", 1)
		player.load_data(game_data.get("player_data", {}))
		generate_dungeon_level()

func setup_ui():
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	
	var health_bar = ColorRect.new()
	health_bar.name = "HealthBar"
	health_bar.size = Vector2(200, 20)
	health_bar.color = Color(0.8, 0.2, 0.2)
	health_bar.position = Vector2(20, 20)
	ui_layer.add_child(ui_layer)
	
	var health_bg = ColorRect.new()
	health_bg.size = Vector2(200, 20)
	health_bg.color = Color(0.2, 0.2, 0.2)
	health_bg.position = Vector2(20, 20)
	ui_layer.add_child(health_bg)
	
	var stats_label = Label.new()
	stats_label.name = "StatsLabel"
	stats_label.position = Vector2(20, 50)
	stats_label.modulate = Color.WHITE
	ui_layer.add_child(stats_label)

func update_health_changed():
	if not ui_layer:
		return
	var health_bar = ui_layer.get_node_or_null("HealthBar")
	if health_bar and player:
		var health_percent = player.current_hp / player.max_hp
		health_bar.size.x = 200 * health_percent

func update_ui():
	if not ui_layer:
		return
	var stats_label = ui_layer.get_node_or_null("StatsLabel")
	if stats_label and player:
		stats_label.text = "等级: %d | 攻击: %d | 防御: %d | 金币: %d" % [player.level, player.attack, player.defense, player.gold]

func _process(delta):
	if camera and player:
		camera.position = lerp(camera.position, player.position, 0.1)
	
	if Input.is_action_just_pressed("inventory"):
		toggle_inventory()

func toggle_inventory():
	pass
