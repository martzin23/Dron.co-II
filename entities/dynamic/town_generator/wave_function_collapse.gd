extends Node
const Ruleset = preload("res://entities/dynamic/town_generator/ruleset_loader.gd")

var grid
var prototypes = null

func _init(filename: String, size: Vector2i):
	var prototypes = Ruleset.load_ruleset(filename)
	initialize(size, prototypes)

func initialize(size: Vector2i, prototypes: Dictionary):
	grid = []
	for y in range(size.y):
		var row = []
		for x in range(size.x):
			row.append(prototypes.duplicate())
		grid.append(row)

func print_grid():
	var result = "[\n"
	var size = Vector2i(len(grid[0]), len(grid))
	for y in range(size.y):
		result += "\t[\n"
		for x in range(size.x):
			result += "\t\t["
			var cell = grid[y][x]
			for key in cell:
				result += key + ", "
			result += "],\n"
		result += "\t],\n"
	result += "]"
	print(result)

func solve() -> Array:
	while not is_collapsed():
		var coords = get_min_entropy_coords()
		collapse_at(coords)
		propagate(coords)
	return grid

func is_collapsed() -> bool:
	var size = Vector2i(len(grid[0]), len(grid))
	for y in range(size.y):
		for x in range(size.x):
			if (len(grid[y][x].keys()) > 1):
				return false
	return true

func get_min_entropy_coords() -> Vector2i:
	var size = Vector2i(len(grid[0]), len(grid))
	var ent_min = 10 ** 9
	var pos_min = Vector2i(0, 0)
	var ties = []

	for y in range(size.y):
		for x in range(size.x):
			if (len(grid[y][x].keys()) == ent_min and len(grid[y][x].keys()) > 1):
				ties.append(Vector2i(x, y))
			elif (len(grid[y][x].keys()) < ent_min and len(grid[y][x].keys()) > 1):
				ent_min = len(grid[y][x].keys())
				pos_min = Vector2i(x, y)
				ties = [pos_min]

	var random = RandomNumberGenerator.new()
	var index = random.randi() % len(ties)
	return ties[index]

func collapse_at(position: Vector2i):
	var random = RandomNumberGenerator.new()
	var cell = grid[position.y][position.x]
	var keys = cell.keys()
	var index = random.randi() % len(keys)
	grid[position.y][position.x] = {keys[index]: cell[keys[index]]}

func propagate(position: Vector2i):
	var stack = [position]
	while len(stack) > 0:
		var curr = stack.pop_back()
		for d in valid_dirs(curr):
			var other = curr + d
			var other_prototypes = get_possibilities(other).duplicate()
			var neighbours = get_possible_neighbours(curr, d)
			if len(neighbours) == 0:
				continue
			for other_prototype in other_prototypes:
				if not other_prototype in neighbours:
					constrain(other, other_prototype)
					if not other in stack:
						stack.append(other)

func valid_dirs(position: Vector2i) -> Array:
	var directions = []
	var size = Vector2i(len(grid[0]), len(grid))
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var new = position + offset
		var border = new.x < 0 or new.x >= size.x or new.y < 0 or new.y >= size.y
		if (not border):
			var collapsed = len(grid[new.y][new.x].keys()) == 1
			if (not collapsed):
				directions.append(offset)
	return directions

func get_possibilities(position: Vector2i):
	return grid[position.y][position.x]

func get_possible_neighbours(current: Vector2i, offset: Vector2i) -> Array:
	var key = null
	match offset:
		Vector2i(0, 1):
			key = "z_pos"
		Vector2i(0, -1):
			key = "z_neg"
		Vector2i(1, 0):
			key = "x_pos"
		Vector2i(-1, 0):
			key = "x_neg"
	var neighbours = []
	var cell = grid[current.y][current.x]
	for prototype in cell:
		for neighbour in cell[prototype].neighbours[key]:
			if neighbour not in neighbours:
				neighbours.append(neighbour)
	return neighbours

func constrain(position: Vector2i, key: String):
	grid[position.y][position.x].erase(key)
