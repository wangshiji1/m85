extends Node

class_name MultiplayerSystem

signal player_connected(peer_id: int)
signal player_disconnected(peer_id: int)
signal connection_failed()
signal connection_succeeded()
signal chat_message_received(sender: String, message: String)

var is_host = false
var is_online = false
var peer: ENetMultiplayerPeer = null
var connected_players = {}
var player_name = "冒险者"

const DEFAULT_PORT = 7777
const MAX_PLAYERS = 4

var player_colors = [
	Color(0.3, 0.6, 0.9),
	Color(0.9, 0.3, 0.3),
	Color(0.3, 0.9, 0.3),
	Color(0.9, 0.9, 0.3)
]

func host_game(port: int = DEFAULT_PORT, name: String = "房主"):
	player_name = name
	peer = ENetMultiplayerPeer.new()
	var result = peer.create_server(port, MAX_PLAYERS)
	if result != OK:
		emit_signal("connection_failed")
		return
	
	multiplayer.multiplayer_peer = peer
	is_host = true
	is_online = true
	
	connected_players[1] = {
		"id": 1,
		"name": player_name,
		"color": player_colors[0],
		"ready": false
	}
	
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	
	emit_signal("connection_succeeded")

func join_game(address: String, port: int = DEFAULT_PORT, name: String = "冒险者"):
	player_name = name
	peer = ENetMultiplayerPeer.new()
	var result = peer.create_client(address, port)
	if result != OK:
		emit_signal("connection_failed")
		return
	
	multiplayer.multiplayer_peer = peer
	is_host = false
	is_online = true
	
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func disconnect_game():
	if peer:
		peer.close()
		peer = null
	is_online = false
	is_host = false
	connected_players.clear()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func _on_peer_connected(peer_id: int):
	rpc_id(peer_id, "register_player", player_name)
	emit_signal("player_connected", peer_id)

func _on_peer_disconnected(peer_id: int):
	connected_players.erase(peer_id)
	emit_signal("player_disconnected", peer_id)

func _on_connected_to_server():
	rpc_id(1, "register_player", player_name)
	emit_signal("connection_succeeded")

func _on_connection_failed():
	is_online = false
	emit_signal("connection_failed")

func _on_server_disconnected():
	is_online = false
	connected_players.clear()
	disconnect_game()

@rpc("any_peer", "call_remote")
func register_player(new_name: String):
	var sender_id = multiplayer.get_remote_sender_id()
	var color_index = connected_players.size() % player_colors.size()
	connected_players[sender_id] = {
		"id": sender_id,
		"name": new_name,
		"color": player_colors[color_index],
		"ready": false
	}
	
	if is_host:
		sync_player_list()

@rpc("authority", "call_remote")
func sync_player_list():
	var player_data = {}
	for id in connected_players:
		player_data[id] = {
			"name": connected_players[id].name,
			"color_index": id % player_colors.size(),
			"ready": connected_players[id].ready
		}
	rpc("receive_player_list", player_data)

@rpc("authority", "call_remote")
func receive_player_list(player_data: Dictionary):
	connected_players.clear()
	for id in player_data:
		var data = player_data[id]
		connected_players[int(id)] = {
			"id": int(id),
			"name": data.name,
			"color": player_colors[data.color_index],
			"ready": data.ready
		}

@rpc("any_peer", "call_remote")
func set_ready(ready: bool):
	var sender_id = multiplayer.get_remote_sender_id()
	if connected_players.has(sender_id):
		connected_players[sender_id].ready = ready
	if is_host:
		sync_player_list()

@rpc("any_peer", "call_remote")
func send_chat_message(message: String):
	var sender_id = multiplayer.get_remote_sender_id()
	var sender_name = player_name
	if connected_players.has(sender_id):
		sender_name = connected_players[sender_id].name
	emit_signal("chat_message_received", sender_name, message)

@rpc("authority", "call_remote")
func start_game():
	rpc("receive_start_game")

@rpc("authority", "call_remote")
func receive_start_game():
	get_tree().change_scene_to_file("res://scenes/GameScene.tscn")

@rpc("any_peer", "unreliable", "call_remote")
func sync_position(peer_id: int, pos: Vector2, facing: Vector2):
	if connected_players.has(peer_id):
		connected_players[peer_id].position = pos
		connected_players[peer_id].facing = facing

@rpc("any_peer", "call_remote")
func sync_attack(peer_id: int, damage: int):
	pass

@rpc("any_peer", "call_remote")
func sync_take_damage(peer_id: int, damage: int, current_hp: int):
	if connected_players.has(peer_id):
		connected_players[peer_id].current_hp = current_hp

@rpc("any_peer", "call_remote")
func sync_level_change(peer_id: int, level: int):
	if connected_players.has(peer_id):
		connected_players[peer_id].level = level

func get_player_count() -> int:
	return connected_players.size()

func get_ping() -> int:
	if peer and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		return peer.get_statistic(ENetMultiplayerPeer.PEER_ROUND_TRIP_TIME)
	return 0

func is_server() -> bool:
	return is_host

func can_start_game() -> bool:
	if not is_host:
		return false
	if connected_players.size() < 1:
		return false
	return true

func save_data() -> Dictionary:
	return {
		"player_name": player_name,
		"is_host": is_host
	}

func load_data(data: Dictionary):
	player_name = data.get("player_name", "冒险者")
