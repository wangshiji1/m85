extends Control

var difficulty_system: DifficultySystem
var achievement_system: AchievementSystem
var multiplayer_system: MultiplayerSystem

@onready var new_game_button: Button = $MainButtons/NewGameButton
@onready var load_game_button: Button = $MainButtons/LoadGameButton
@onready var multiplayer_button: Button = $MainButtons/MultiplayerButton
@onready var achievement_button: Button = $MainButtons/AchievementButton

@onready var difficulty_panel: Panel = $DifficultyPanel
@onready var multiplayer_panel: Panel = $MultiplayerPanel
@onready var achievement_panel: Panel = $AchievementPanel

func _ready():
	difficulty_system = DifficultySystem.new()
	achievement_system = AchievementSystem.new()
	multiplayer_system = MultiplayerSystem.new()
	add_child(difficulty_system)
	add_child(achievement_system)
	add_child(multiplayer_system)
	
	new_game_button.pressed.connect(_on_new_game_pressed)
	load_game_button.pressed.connect(_on_load_game_pressed)
	multiplayer_button.pressed.connect(_on_multiplayer_pressed)
	achievement_button.pressed.connect(_on_achievement_pressed)
	
	if not SaveSystem.has_save_game() and not SaveSystem.has_save_game(true):
		load_game_button.disabled = true
	
	$DifficultyPanel/DiffVBox/EasyButton.pressed.connect(func(): on_difficulty_selected(DifficultySystem.Difficulty.EASY))
	$DifficultyPanel/DiffVBox/NormalButton.pressed.connect(func(): on_difficulty_selected(DifficultySystem.Difficulty.NORMAL))
	$DifficultyPanel/DiffVBox/HardButton.pressed.connect(func(): on_difficulty_selected(DifficultySystem.Difficulty.HARD))
	$DifficultyPanel/DiffVBox/HellButton.pressed.connect(func(): on_difficulty_selected(DifficultySystem.Difficulty.HELL))
	$DifficultyPanel/DiffBackButton.pressed.connect(func(): show_panel(null))
	
	$MultiplayerPanel/HostButton.pressed.connect(_on_host_game)
	$MultiplayerPanel/JoinButton.pressed.connect(_on_join_game)
	$MultiplayerPanel/MPStartButton.pressed.connect(_on_mp_start)
	$MultiplayerPanel/MPBackButton.pressed.connect(func(): show_panel(null))
	
	$AchievementPanel/AchBackButton.pressed.connect(func(): show_panel(null))
	
	multiplayer_system.player_connected.connect(_on_player_connected)
	multiplayer_system.player_disconnected.connect(_on_player_disconnected)
	multiplayer_system.connection_succeeded.connect(_on_connection_succeeded)
	multiplayer_system.connection_failed.connect(_on_connection_failed)

func _on_new_game_pressed():
	SaveSystem.delete_save_game()
	SaveSystem.delete_save_game(true)
	show_panel(difficulty_panel)

func _on_load_game_pressed():
	get_tree().change_scene_to_file("res://scenes/GameScene.tscn?load=true")

func _on_multiplayer_pressed():
	show_panel(multiplayer_panel)

func _on_achievement_pressed():
	show_panel(achievement_panel)
	refresh_achievement_list()

func show_panel(panel):
	difficulty_panel.visible = (panel == difficulty_panel)
	multiplayer_panel.visible = (panel == multiplayer_panel)
	achievement_panel.visible = (panel == achievement_panel)

func on_difficulty_selected(difficulty: int):
	difficulty_system.set_difficulty(difficulty)
	GameState.difficulty = difficulty
	GameState.multiplayer_mode = false
	get_tree().change_scene_to_file("res://scenes/GameScene.tscn")

func _on_host_game():
	var name = $MultiplayerPanel/NameInput.text
	if name.is_empty():
		name = "房主"
	multiplayer_system.host_game(7777, name)
	$MultiplayerPanel/StatusLabel.text = "状态: 房间已创建，等待玩家加入..."
	$MultiplayerPanel/StatusLabel.modulate = Color(0.3, 0.8, 0.3)
	refresh_player_list()

func _on_join_game():
	var address = $MultiplayerPanel/AddressInput.text
	if address.is_empty():
		address = "127.0.0.1"
	var name = $MultiplayerPanel/NameInput.text
	if name.is_empty():
		name = "冒险者"
	multiplayer_system.join_game(address, 7777, name)
	$MultiplayerPanel/StatusLabel.text = "状态: 正在连接..."
	$MultiplayerPanel/StatusLabel.modulate = Color(0.8, 0.8, 0.3)

func _on_connection_succeeded():
	$MultiplayerPanel/StatusLabel.text = "状态: 已连接"
	$MultiplayerPanel/StatusLabel.modulate = Color(0.3, 0.8, 0.3)
	refresh_player_list()

func _on_connection_failed():
	$MultiplayerPanel/StatusLabel.text = "状态: 连接失败"
	$MultiplayerPanel/StatusLabel.modulate = Color(0.8, 0.2, 0.2)

func _on_player_connected(peer_id: int):
	refresh_player_list()

func _on_player_disconnected(peer_id: int):
	refresh_player_list()

func _on_mp_start():
	if multiplayer_system.can_start_game():
		GameState.difficulty = difficulty_system.current_difficulty
		GameState.multiplayer_mode = true
		multiplayer_system.start_game()

func refresh_player_list():
	for child in $MultiplayerPanel/PlayerList.get_children():
		child.queue_free()
	
	var players = multiplayer_system.connected_players
	for id in players:
		var p = players[id]
		var label = Label.new()
		label.text = "  %s" % p.name
		label.add_theme_font_size_override("font_size", 14)
		label.modulate = p.color
		$MultiplayerPanel/PlayerList.add_child(label)
	
	$MultiplayerPanel/MPStartButton.disabled = not multiplayer_system.can_start_game()

func refresh_achievement_list():
	for child in $AchievementPanel/AchievementScroll/AchievementList.get_children():
		child.queue_free()
	
	var ach_ids = achievement_system.get_visible_achievements()
	for id in ach_ids:
		var ach = achievement_system.achievements[id]
		var unlocked = achievement_system.is_unlocked(id)
		var progress = achievement_system.get_progress(id)
		
		var hbox = HBoxContainer.new()
		hbox.custom_minimum_size = Vector2(0, 50)
		
		var icon = ColorRect.new()
		icon.custom_minimum_size = Vector2(40, 40)
		icon.color = ach.icon_color if unlocked else Color(0.3, 0.3, 0.3)
		if not unlocked:
			icon.color = Color(0.3, 0.3, 0.3)
		hbox.add_child(icon)
		
		var info = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		
		var name_label = Label.new()
		name_label.text = ach.name if (unlocked or not ach.hidden) else "???"
		name_label.add_theme_font_size_override("font_size", 14)
		name_label.modulate = Color(1, 1, 1) if unlocked else Color(0.6, 0.6, 0.6)
		info.add_child(name_label)
		
		var desc_label = Label.new()
		desc_label.text = ach.description if (unlocked or not ach.hidden) else "隐藏成就"
		desc_label.add_theme_font_size_override("font_size", 11)
		desc_label.modulate = Color(0.7, 0.7, 0.7)
		info.add_child(desc_label)
		
		var progress_label = Label.new()
		progress_label.text = "%d%%" % int(progress * 100) if not unlocked else "已解锁"
		progress_label.add_theme_font_size_override("font_size", 10)
		progress_label.modulate = Color(0.5, 0.5, 0.5) if not unlocked else Color(0.3, 0.8, 0.3)
		info.add_child(progress_label)
		
		hbox.add_child(info)
		
		if unlocked:
			var reward_label = Label.new()
			reward_label.text = "✓"
			reward_label.add_theme_font_size_override("font_size", 18)
			reward_label.modulate = Color(0.3, 0.8, 0.3)
			hbox.add_child(reward_label)
		
		$AchievementPanel/AchievementScroll/AchievementList.add_child(hbox)
	
	$AchievementPanel/AchCountLabel.text = "已解锁: %d / %d" % [
		achievement_system.get_unlocked_count(),
		achievement_system.get_total_count()
	]
