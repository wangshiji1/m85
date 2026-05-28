extends Node2D

var current_level = 1
var dungeon_generator: DungeonGenerator
var item_system: ItemSystem
var difficulty_system: DifficultySystem
var achievement_system: AchievementSystem
var multiplayer_system: MultiplayerSystem
var tile_size = 32

var enemies = []
var chests = []
var traps = []

var player: Player
var camera: Camera2D
var remote_players = {}

var is_paused = false
var inventory_open = false
var achievement_open = false

var playtime_timer = 0.0
var floors_without_death = 0

@onready var world: Node2D = $World
@onready var game_ui: CanvasLayer = $GameUI
@onready var health_bar: ColorRect = $GameUI/HealthBar
@onready var stats_label: Label = $GameUI/StatsLabel
@onready var level_label: Label = $GameUI/LevelLabel
@onready var menu_button: Button = $GameUI/MenuButton
@onready var inventory_panel: Panel = $GameUI/InventoryPanel
@onready var item_list: VBoxContainer = $GameUI/InventoryPanel/ItemList
@onready var weapon_label: Label = $GameUI/InventoryPanel/WeaponLabel
@onready var armor_label: Label = $GameUI/InventoryPanel/ArmorLabel
@onready var pause_menu: Panel = $GameUI/PauseMenu

func _ready():
	dungeon_generator = DungeonGenerator.new()
	item_system = ItemSystem.new()
	
	difficulty_system = DifficultySystem.new()
	difficulty_system.set_difficulty(GameState.difficulty)
	
	achievement_system = AchievementSystem.new()
	add_child(achievement_system)
	
	multiplayer_system = MultiplayerSystem.new()
	add_child(multiplayer_system)
	
	camera = Camera2D.new()
	world.add_child(camera)
	
	var scene_path = get_tree().current_scene.scene_file_path
	var load_game = false
	if scene_path.find("load=true") != -1:
		load_game = true
	
	if load_game and SaveSystem.has_save_game(true):
		load_game_data(true)
	elif load_game and SaveSystem.has_save_game():
		load_game_data(false)
	else:
		generate_dungeon_level()
	
	menu_button.pressed.connect(toggle_pause)
	$GameUI/PauseMenu/SaveButton.pressed.connect(on_save_pressed)
	$GameUI/PauseMenu/LoadButton.pressed.connect(on_load_pressed)
	$GameUI/PauseMenu/QuitButton.pressed.connect(on_quit_pressed)
	
	$GameUI/AchievementButton.pressed.connect(toggle_achievement_panel)
	$GameUI/AchievementPanel/AchCloseButton.pressed.connect(toggle_achievement_panel)
	
	achievement_system.achievement_unlocked.connect(_on_achievement_unlocked)

func generate_dungeon_level():
	var map = dungeon_generator.generate_dungeon(current_level)
	
	clear_level()
	create_tile_map(map)
	spawn_player()
	spawn_enemies(map)
	spawn_chests(map)
	spawn_traps(map)
	
	if multiplayer_system.is_online:
		spawn_remote_players()
	
	var diff_name = difficulty_system.get_name()
	level_label.text = "地牢 第 %d 层 [%s]" % [current_level, diff_name]
	update_ui()

func clear_level():
	for node in world.get_children():
		if node != camera:
			node.queue_free()
	enemies.clear()
	chests.clear()
	traps.clear()
	remote_players.clear()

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
	world.add_child(wall)
	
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

func create_floor(pos: Vector2):
	var floor = ColorRect.new()
	floor.size = Vector2(tile_size, tile_size)
	floor.color = Color(0.3, 0.25, 0.35)
	floor.position = pos
	floor.z_index = -1
	world.add_child(floor)

func create_stairs(pos: Vector2, is_down: bool):
	create_floor(pos)
	
	var stairs = ColorRect.new()
	stairs.size = Vector2(tile_size - 8, tile_size - 8)
	stairs.color = Color(0.6, 0.5, 0.4) if is_down else Color(0.4, 0.5, 0.6)
	stairs.position = pos + Vector2(4, 4)
	world.add_child(stairs)
	
	if is_down:
		var area = Area2D.new()
		area.position = pos + Vector2(tile_size / 2, tile_size / 2)
		var collision = CollisionShape2D.new()
		var shape = RectangleShape2D.new()
		shape.size = Vector2(tile_size, tile_size)
		collision.shape = shape
		area.add_child(collision)
		area.body_entered.connect(_on_stairs_entered)
		world.add_child(area)

func _on_stairs_entered(body: Node):
	if body.is_in_group("player"):
		go_to_next_level()

func spawn_player():
	if player:
		player.queue_free()
	
	player = Player.new()
	player.add_to_group("player")
	player.position = dungeon_generator.get_spawn_position()
	world.add_child(player)
	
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
	
	difficulty_system.apply_to_player(player)
	
	player.health_changed.connect(update_health_bar)
	player.stats_changed.connect(update_ui)
	player.gold_changed.connect(update_ui)
	
	camera.position = player.position

func spawn_remote_players():
	if not multiplayer_system.is_online:
		return
	
	for peer_id in multiplayer_system.connected_players:
		if peer_id == 1:
			continue
		
		var rp = RemotePlayer.new()
		rp.peer_id = peer_id
		var p_data = multiplayer_system.connected_players[peer_id]
		rp.set_player_data(p_data)
		rp.position = dungeon_generator.get_spawn_position()
		rp.set_target_position(rp.position)
		world.add_child(rp)
		remote_players[peer_id] = rp

func spawn_enemies(map: Array):
	var enemy_types = ["slime", "skeleton", "goblin", "orc", "demon"]
	var random = RandomNumberGenerator.new()
	random.randomize()
	var spawn_rate = difficulty_system.get_enemy_spawn_chance()
	
	for y in range(map.size()):
		for x in range(map[y].size()):
			if map[y][x] == DungeonGenerator.Tile.ENEMY_SPAWN:
				if random.randf() > spawn_rate:
					continue
				
				var type_index = min(current_level - 1 + random.randi() % 2, enemy_types.size() - 1)
				var enemy_type = enemy_types[type_index]
				
				var enemy = Enemy.new()
				enemy.enemy_type = enemy_type
				enemy.position = Vector2(x * tile_size + tile_size / 2, y * tile_size + tile_size / 2)
				enemy.set_level_scaling(current_level)
				difficulty_system.apply_to_enemy(enemy)
				world.add_child(enemy)
				enemies.append(enemy)
				
				var collision = CollisionShape2D.new()
				var shape = RectangleShape2D.new()
				shape.size = Vector2(20, 20)
				collision.shape = shape
				enemy.add_child(collision)
				
				var sprite = ColorRect.new()
				sprite.size = Vector2(24, 24)
				sprite.color = get_enemy_color(enemy_type)
				sprite.position = Vector2(-12, -12)
				enemy.add_child(sprite)

func get_enemy_color(type: String) -> Color:
	match type:
		"slime": return Color(0.2, 0.8, 0.2)
		"skeleton": return Color(0.8, 0.8, 0.8)
		"goblin": return Color(0.4, 0.6, 0.2)
		"orc": return Color(0.5, 0.3, 0.2)
		"demon": return Color(0.8, 0.2, 0.2)
		_: return Color(0.8, 0.2, 0.2)

func spawn_chests(map: Array):
	for y in range(map.size()):
		for x in range(map[y].size()):
			if map[y][x] == DungeonGenerator.Tile.CHEST_SPAWN:
				var chest = Chest.new()
				chest.dungeon_level = current_level
				chest.position = Vector2(x * tile_size + tile_size / 2, y * tile_size + tile_size / 2)
				world.add_child(chest)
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
	random.randomize()
	var spawn_rate = difficulty_system.get_trap_spawn_chance()
	
	for y in range(map.size()):
		for x in range(map[y].size()):
			if map[y][x] == DungeonGenerator.Tile.TRAP:
				if random.randf() > spawn_rate:
					continue
				
				var trap_type = trap_types[random.randi() % trap_types.size()]
				
				var trap = Trap.new()
				trap.trap_type = trap_type
				trap.dungeon_level = current_level
				trap.position = Vector2(x * tile_size + tile_size / 2, y * tile_size + tile_size / 2)
				trap.damage = difficulty_system.get_scaled_trap_damage(trap.damage)
				world.add_child(trap)
				traps.append(trap)
				
				var collision = CollisionShape2D.new()
				var shape = RectangleShape2D.new()
				shape.size = Vector2(20, 20)
				collision.shape = shape
				trap.add_child(collision)
				
				var sprite = ColorRect.new()
				sprite.size = Vector2(20, 20)
				sprite.color = Color(0.8, 0.2, 0.2, 0.3)
				sprite.position = Vector2(-10, -10)
				trap.add_child(sprite)

func go_to_next_level():
	current_level += 1
	floors_without_death += 1
	achievement_system.track_event("levels_cleared", 1)
	achievement_system.set_stat("levels_cleared", current_level)
	achievement_system.set_stat("perfect_floors", floors_without_death)
	save_game_data(true)
	generate_dungeon_level()

func update_health_bar():
	if player:
		var health_percent = float(player.current_hp) / float(player.max_hp)
		health_bar.size.x = 200 * health_percent

func update_ui():
	if player:
		var total_attack = player.attack
		var total_defense = player.defense
		var total_dodge = player.dodge
		
		if player.equipped_weapon:
			total_attack += player.equipped_weapon.damage
		if player.equipped_armor:
			total_defense += player.equipped_armor.defense_bonus
			total_dodge += player.equipped_armor.dodge_bonus
		
		var diff_name = difficulty_system.get_name()
		stats_label.text = "Lv.%d | 攻击:%d | 防御:%d | 闪避:%d | 金币:%d [%s]" % [
			player.level, total_attack, total_defense, total_dodge, player.gold, diff_name
		]

func toggle_pause():
	is_paused = not is_paused
	pause_menu.visible = is_paused
	get_tree().paused = is_paused

func toggle_inventory():
	inventory_open = not inventory_open
	inventory_panel.visible = inventory_open
	
	if inventory_open:
		update_inventory_ui()

func update_inventory_ui():
	for child in item_list.get_children():
		child.queue_free()
	
	if player.equipped_weapon:
		weapon_label.text = "武器: " + player.equipped_weapon.name + " (+%d攻击)" % player.equipped_weapon.damage
	else:
		weapon_label.text = "武器: 无"
	
	if player.equipped_armor:
		armor_label.text = "护甲: " + player.equipped_armor.name + " (+%d防御, +%d闪避)" % [
			player.equipped_armor.defense_bonus, player.equipped_armor.dodge_bonus
		]
	else:
		armor_label.text = "护甲: 无"
	
	for i in range(player.inventory.size()):
		var item = player.inventory[i]
		var button = Button.new()
		button.text = item.name
		button.custom_minimum_size = Vector2(240, 30)
		button.connect("pressed", func idx=i: on_item_clicked(idx))
		item_list.add_child(button)

func on_item_clicked(index: int):
	if player:
		player.equip_item(index)
		achievement_system.track_event("items_equipped")
		update_inventory_ui()
		update_ui()

func on_save_pressed():
	save_game_data(false)
	toggle_pause()

func on_load_pressed():
	if SaveSystem.has_save_game():
		load_game_data(false)
	toggle_pause()

func on_quit_pressed():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func save_game_data(auto_save: bool):
	if player:
		var game_data = {
			"current_level": current_level,
			"player_data": player.save_data(),
			"difficulty": difficulty_system.current_difficulty,
			"floors_without_death": floors_without_death
		}
		SaveSystem.save_game(game_data, auto_save)

func load_game_data(auto_save: bool):
	var game_data = SaveSystem.load_game(auto_save)
	if game_data:
		current_level = game_data.get("current_level", 1)
		if game_data.has("difficulty"):
			difficulty_system.set_difficulty(game_data["difficulty"])
		floors_without_death = game_data.get("floors_without_death", 0)
		generate_dungeon_level()
		if player:
			player.load_data(game_data.get("player_data", {}))
			update_health_bar()
			update_ui()

func _on_achievement_unlocked(achievement_id: String):
	var ach = achievement_system.achievements[achievement_id]
	show_achievement_popup(ach.name, ach.description)

func show_achievement_popup(title: String, desc: String):
	var popup = Panel.new()
	popup.position = Vector2(250, 10)
	popup.size = Vector2(300, 60)
	game_ui.add_child(popup)
	
	var title_label = Label.new()
	title_label.text = "🏆 成就解锁: " + title
	title_label.position = Vector2(10, 5)
	title_label.add_theme_font_size_override("font_size", 14)
	title_label.modulate = Color(0.9, 0.7, 0.3)
	popup.add_child(title_label)
	
	var desc_label = Label.new()
	desc_label.text = desc
	desc_label.position = Vector2(10, 30)
	desc_label.add_theme_font_size_override("font_size", 12)
	desc_label.modulate = Color(0.7, 0.7, 0.7)
	popup.add_child(desc_label)
	
	var tween = create_tween()
	tween.tween_interval(3.0)
	tween.tween_property(popup, "modulate:a", 0, 1.0)
	tween.tween_callback(popup.queue_free)

func _process(delta):
	if camera and player:
		camera.position = camera.position.lerp(player.position, 0.1)
	
	playtime_timer += delta
	achievement_system.set_stat("total_playtime", int(playtime_timer))
	
	if Input.is_action_just_pressed("inventory") and not is_paused:
		toggle_inventory()
	
	if Input.is_action_just_pressed("escape"):
		toggle_pause()

func toggle_achievement_panel():
	achievement_open = not achievement_open
	$GameUI/AchievementPanel.visible = achievement_open
	
	if achievement_open:
		refresh_game_achievement_list()

func refresh_game_achievement_list():
	for child in $GameUI/AchievementPanel/AchScroll/AchList.get_children():
		child.queue_free()
	
	var ach_ids = achievement_system.get_visible_achievements()
	for id in ach_ids:
		var ach = achievement_system.achievements[id]
		var unlocked = achievement_system.is_unlocked(id)
		var progress = achievement_system.get_progress(id)
		
		var hbox = HBoxContainer.new()
		hbox.custom_minimum_size = Vector2(0, 45)
		
		var icon = ColorRect.new()
		icon.custom_minimum_size = Vector2(35, 35)
		icon.color = ach.icon_color if unlocked else Color(0.3, 0.3, 0.3)
		hbox.add_child(icon)
		
		var info = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var name_label = Label.new()
		name_label.text = ach.name if (unlocked or not ach.hidden) else "???"
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.modulate = Color(1, 1, 1) if unlocked else Color(0.6, 0.6, 0.6)
		info.add_child(name_label)
		
		var desc_label = Label.new()
		desc_label.text = ach.description if (unlocked or not ach.hidden) else "隐藏成就"
		desc_label.add_theme_font_size_override("font_size", 10)
		desc_label.modulate = Color(0.6, 0.6, 0.6)
		info.add_child(desc_label)
		
		var progress_label = Label.new()
		progress_label.text = "%d%%" % int(progress * 100) if not unlocked else "已解锁"
		progress_label.add_theme_font_size_override("font_size", 10)
		progress_label.modulate = Color(0.5, 0.5, 0.5) if not unlocked else Color(0.3, 0.8, 0.3)
		info.add_child(progress_label)
		
		hbox.add_child(info)
		
		if unlocked:
			var claim_button = Button.new()
			claim_button.text = "领取"
			claim_button.custom_minimum_size = Vector2(50, 25)
			claim_button.add_theme_font_size_override("font_size", 10)
			claim_button.connect("pressed", func aid=id: _on_claim_reward(aid))
			hbox.add_child(claim_button)
		
		$GameUI/AchievementPanel/AchScroll/AchList.add_child(hbox)
	
	$GameUI/AchievementPanel/AchCountLabel.text = "已解锁: %d / %d" % [
		achievement_system.get_unlocked_count(),
		achievement_system.get_total_count()
	]

func _on_claim_reward(achievement_id: String):
	if player:
		achievement_system.claim_reward(achievement_id, player)
		refresh_game_achievement_list()
		update_ui()
		update_health_bar()
