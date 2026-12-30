extends Node
const Ruleset = preload("res://entities/dynamic/town_generator/ruleset_loader.gd")
static var random
@warning_ignore_start("shadowed_variable_base_class")
@warning_ignore_start("shadowed_global_identifier")

static func initialize(filename: String, size: Vector2i, seed = 0):
	# fill the grid cells with all prototypes
	random = RandomNumberGenerator.new()
	random.seed = hash(seed) 

	var prototypes = Ruleset.load_ruleset(filename)
	var new_grid = []
	for y in range(size.y):
		var row = []
		for x in range(size.x):
			row.append(prototypes.duplicate())
		new_grid.append(row)
	return new_grid

static func print_grid(grid: Array):
	# print the grid prototype names (debug)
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

static func solve(grid: Array):
	# run the algorithm
	while not is_collapsed(grid):
		var position = get_min_entropy_coords(grid)
		collapse(grid, position)
		propagate(grid, position)
	return grid

static func step(grid: Array):
	# run a single step of the algorithm, return coordinates of changed cells
	var collapsed = []
	var position = get_min_entropy_coords(grid)
	collapsed.append(collapse(grid, position))
	collapsed += (propagate(grid, position))
	return collapsed

static func is_collapsed(grid: Array) -> bool:
	# is the entire grid collapsed
	var size = Vector2i(len(grid[0]), len(grid))
	for y in range(size.y):
		for x in range(size.x):
			if (len(grid[y][x].keys()) > 1):
				return false
	return true

static func get_min_entropy_coords(grid: Array) -> Vector2i:
	# return a cell position with the minimum ammount of prototypes, more than one are minimum, choose one at random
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

	var index = random.randi() % len(ties)
	return ties[index]

static func collapse(grid: Array, position: Vector2i, name = null):
	# collapse a cell into one state, if given module name collapse it into that module
	if name == null:
		var cell = grid[position.y][position.x]
		var keys = cell.keys()
		var index = random.randi() % len(keys)
		grid[position.y][position.x] = {keys[index]: cell[keys[index]]}
		return position
	else:
		var cell = grid[position.y][position.x]
		for key in cell.keys():
			if (cell[key].name == name):
				grid[position.y][position.x] = {key: cell[key]}
				return position
		print(cell.keys())	
		assert(false, "ERROR: Collapse prototype name not found")

static func propagate(grid: Array, position: Vector2i):
	# update the grid prototypes according to their neighbour constraints
	var stack = [position]
	var collapsed = []

	while len(stack) > 0:
		var curr = stack.pop_back()
		for d in valid_dirs(grid, curr):
			var other = curr + d
			var other_prototypes = get_possibilities(grid, other).duplicate()
			var neighbours = get_possible_neighbours(grid, curr, d)
			if len(neighbours) == 0:
				continue
			for other_prototype in other_prototypes:
				if not other_prototype in neighbours:
					constrain(grid, other, other_prototype)
					if (len(grid[other.y][other.x].keys()) == 1):
						collapsed.append(other)
					if not other in stack:
						stack.append(other)
	return collapsed

static func valid_dirs(grid: Array, position: Vector2i) -> Array:
	# return direction vector into a valid cell that isnt collapsed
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

static func get_possibilities(grid: Array, position: Vector2i):
	return grid[position.y][position.x]

static func get_possible_neighbours(grid: Array, current: Vector2i, offset: Vector2i) -> Array:
	# return all valid neighbours on given edge of a cell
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

static func constrain(grid: Array, position: Vector2i, key: String):
	# remove prototype from cell by name
	if (len(grid[position.y][position.x].keys()) == 1):
		return
	grid[position.y][position.x].erase(key)
	assert(len(grid[position.y][position.x].keys()) > 0, "ERROR: Constrain removed all prototypes from cell")
	return grid
