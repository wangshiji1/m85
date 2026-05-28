extends Node

class_name SaveSystem

const SAVE_FILE = "user://savegame.save"
const AUTO_SAVE_FILE = "user://autosave.save"

static func save_game(game_data: Dictionary, auto_save: bool = false) -> bool:
	var file = FileAccess.open(AUTO_SAVE_FILE if auto_save else SAVE_FILE, FileAccess.WRITE)
	if file:
		var json_string = JSON.stringify(game_data)
		file.store_string(json_string)
		file.close()
		return true
	return false

static func load_game(auto_save: bool = false) -> Dictionary:
	var file_path = AUTO_SAVE_FILE if auto_save else SAVE_FILE
	if not FileAccess.file_exists(file_path):
		return {}
	
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file:
		var json_string = file.get_as_text()
		file.close()
		
		var json = JSON.new()
		var parse_result = json.parse(json_string)
		if parse_result == OK:
			return json.data as Dictionary
	
	return {}

static func has_save_game(auto_save: bool = false) -> bool:
	var file_path = AUTO_SAVE_FILE if auto_save else SAVE_FILE
	return FileAccess.file_exists(file_path)

static func delete_save_game(auto_save: bool = false):
	var file_path = AUTO_SAVE_FILE if auto_save else SAVE_FILE
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)

static func get_save_time(auto_save: bool = false) -> String:
	var file_path = AUTO_SAVE_FILE if auto_save else SAVE_FILE
	if not FileAccess.file_exists(file_path):
		return ""
	
	var time = FileAccess.get_modified_time(file_path)
	return time.format("YYYY-MM-DD HH:MM:SS")
