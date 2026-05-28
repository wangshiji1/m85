extends Node

class_name GameState

var difficulty = 0
var multiplayer_mode = false
var player_name = "冒险者"

static var _instance: GameState = null

static func get_instance() -> GameState:
	if not _instance:
		_instance = GameState.new()
	return _instance

func set_difficulty(value: int):
	difficulty = value

func set_multiplayer_mode(enabled: bool):
	multiplayer_mode = enabled

func set_player_name(name: String):
	player_name = name
