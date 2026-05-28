extends Control

@onready var restart_button: Button = $ButtonContainer/RestartButton
@onready var main_menu_button: Button = $ButtonContainer/MainMenuButton

func _ready():
	restart_button.pressed.connect(_on_restart_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)

func _on_restart_pressed():
	SaveSystem.delete_save_game()
	SaveSystem.delete_save_game(true)
	get_tree().change_scene_to_file("res://scenes/GameScene.tscn")

func _on_main_menu_pressed():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
