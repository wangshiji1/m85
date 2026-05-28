extends Node

class_name DungeonGenerator

var map_width = 50
var map_height = 40
var tile_size = 32

var rooms = []
var corridors = []
var map = []

var random = RandomNumberGenerator.new()

enum Tile {
	WALL,
	FLOOR,
	DOOR,
	STAIRS_DOWN,
	STAIRS_UP,
	TRAP,
	CHEST_SPAWN,
	ENEMY_SPAWN
}

func _init():
	random.randomize()

func generate_dungeon(level: int = 1) -> Array:
	map = []
	rooms = []
	corridors = []
	
	for y in range(map_height):
		map.append([])
		for x in range(map_width):
			map[y].append(Tile.WALL)
	
	var num_rooms = 8 + level * 2
	var attempts = 0
	
	while rooms.size() < num_rooms and attempts < 100:
		attempts += 1
		var room_width = random.randi_range(4, 10)
		var room_height = random.randi_range(4, 8)
		var room_x = random.randi_range(1, map_width - room_width - 1)
		var room_y = random.randi_range(1, map_height - room_height - 1)
		
		var new_room = Rect2(room_x, room_y, room_width, room_height)
		var overlaps = false
		
		for room in rooms:
			if new_room.intersects(room.grow(2)):
				overlaps = true
				break
		
		if not overlaps:
			carve_room(new_room)
			
			if rooms.size() > 0:
				var prev_room = rooms[rooms.size() - 1]
				carve_corridor(prev_room.get_center(), new_room.get_center())
			
			rooms.append(new_room)
	
	place_special_tiles(level)
	
	return map

func carve_room(room: Rect2):
	for y in range(room.position.y, room.position.y + room.size.y):
		for x in range(room.position.x, room.position.x + room.size.x):
			if y >= 0 and y < map_height and x >= 0 and x < map_width:
				map[y][x] = Tile.FLOOR

func carve_corridor(start: Vector2, end: Vector2):
	var current = Vector2(start.x, start.y)
	
	if random.randi() % 2 == 0:
		while current.x != end.x:
			carve_corridor_tile(int(current.x), int(current.y))
			current.x += sign(end.x - current.x)
		while current.y != end.y:
			carve_corridor_tile(int(current.x), int(current.y))
			current.y += sign(end.y - current.y)
	else:
		while current.y != end.y:
			carve_corridor_tile(int(current.x), int(current.y))
			current.y += sign(end.y - current.y)
		while current.x != end.x:
			carve_corridor_tile(int(current.x), int(current.y))
			current.x += sign(end.x - current.x)
	
	carve_corridor_tile(int(end.x), int(end.y))

func carve_corridor_tile(x: int, y: int):
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var ty = y + dy
			var tx = x + dx
			if ty >= 0 and ty < map_height and tx >= 0 and tx < map_width:
				if abs(dx) + abs(dy) <= 1:
					map[ty][tx] = Tile.FLOOR

func place_special_tiles(level: int):
	if rooms.size() < 2:
		return
	
	var start_room = rooms[0]
	var end_room = rooms[rooms.size() - 1]
	
	var start_pos = start_room.get_center()
	map[int(start_pos.y)][int(start_pos.x)] = Tile.STAIRS_UP
	
	var end_pos = end_room.get_center()
	map[int(end_pos.y)][int(end_pos.x)] = Tile.STAIRS_DOWN
	
	for i in range(1, rooms.size() - 1):
		var room = rooms[i]
		var center = room.get_center()
		
		if random.randi() % 100 < 30 + level * 5:
			map[int(center.y)][int(center.x)] = Tile.ENEMY_SPAWN
		
		if random.randi() % 100 < 20:
			var chest_x = int(room.position.x + 1)
			var chest_y = int(room.position.y + 1)
			if map[chest_y][chest_x] == Tile.FLOOR:
				map[chest_y][chest_x] = Tile.CHEST_SPAWN
		
		if random.randi() % 100 < 15 + level * 3:
			var trap_x = int(center.x + random.randi_range(-2, 2))
			var trap_y = int(center.y + random.randi_range(-2, 2))
			if trap_y >= 0 and trap_y < map_height and trap_x >= 0 and trap_x < map_width:
				if map[trap_y][trap_x] == Tile.FLOOR:
					map[trap_y][trap_x] = Tile.TRAP

func get_spawn_position() -> Vector2:
	if rooms.size() > 0:
		var center = rooms[0].get_center()
		return Vector2(center.x * tile_size, center.y * tile_size)
	return Vector2(map_width / 2 * tile_size, map_height / 2 * tile_size)

func get_stairs_down_position() -> Vector2:
	for y in range(map_height):
		for x in range(map_width):
			if map[y][x] == Tile.STAIRS_DOWN:
				return Vector2(x * tile_size, y * tile_size)
	return Vector2.ZERO

func is_walkable(x: int, y: int) -> bool:
	if x < 0 or x >= map_width or y < 0 or y >= map_height:
		return false
	var tile = map[y][x]
	return tile != Tile.WALL
