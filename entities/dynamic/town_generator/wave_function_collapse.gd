extends Node
const Ruleset = preload("res://entities/dynamic/town_generator/ruleset_loader.gd")

var _rng: RandomNumberGenerator
var _grid: Array
var _size: Vector2i
# var _remaining := 0

func _init(filename: String, size: Vector2i, rng: RandomNumberGenerator) -> void:
	_rng = rng
	_size = size
	
	# fill the grid cells with all prototypes
	var prototypes = Ruleset.load_ruleset(filename)
	var new_grid = []
	for y in range(size.y):
		var row = []
		for x in range(size.x):
			row.append(prototypes.duplicate())
		new_grid.append(row)
	_grid = new_grid

func solve() -> void:
	# run the algorithm
	while not is_collapsed():
		var position = get_min_entropy_coords()
		collapse(position)

func step() -> Array:
	# run a single step of the algorithm, return coordinates of changed cells
	var position = get_min_entropy_coords()
	var collapsed = collapse(position)
	return collapsed

func is_collapsed() -> bool:
	# is the entire grid collapsed
	for y in range(_size.y):
		for x in range(_size.x):
			if (len(_grid[y][x].keys()) > 1):
				return false
	return true

func get_min_entropy_coords() -> Vector2i:
	# return a cell position with the minimum ammount of prototypes, more than one are minimum, choose one at random
	var ent_min = 10 ** 9
	var pos_min = Vector2i(0, 0)
	var ties = []

	for y in range(_size.y):
		for x in range(_size.x):
			if (len(_grid[y][x].keys()) == ent_min and len(_grid[y][x].keys()) > 1):
				ties.append(Vector2i(x, y))
			elif (len(_grid[y][x].keys()) < ent_min and len(_grid[y][x].keys()) > 1):
				ent_min = len(_grid[y][x].keys())
				pos_min = Vector2i(x, y)
				ties = [pos_min]

	var index = _rng.randi() % len(ties)
	return ties[index]

func collapse(position: Vector2i, module = null) -> Array:
	# collapse a cell into one state, if given module module collapse it into that module
	if module == null:
		var cell = _grid[position.y][position.x]
		var keys = cell.keys()
		var index = _rng.randi() % len(keys)
		_grid[position.y][position.x] = {keys[index]: cell[keys[index]]}
		return [position] + propagate(position)
	else:
		var cell = _grid[position.y][position.x]
		for key in cell.keys():
			if (cell[key].module == module):
				_grid[position.y][position.x] = {key: cell[key]}
				return [position] + propagate(position)
	assert(false, "ERROR: Collapse prototype module not found")
	return []

func propagate(position: Vector2i) -> Array:
	# update the grid prototypes according to their neighbour constraints
	var stack = [position]
	var collapsed = []

	while len(stack) > 0:
		var curr = stack.pop_back()
		for d in valid_dirs(curr):
			var other = curr + d
			var other_prototypes = _grid[other.y][other.x].duplicate()
			var neighbours = get_possible_neighbours(curr, d)
			if len(neighbours) == 0:
				continue
			for other_prototype in other_prototypes:
				if not other_prototype in neighbours:
					_grid[other.y][other.x].erase(other_prototype)
					if (len(_grid[other.y][other.x].keys()) == 1):
						collapsed.append(other)
					if not other in stack:
						stack.append(other)
	return collapsed

func valid_dirs(position: Vector2i) -> Array:
	# return direction vector into a valid cell that isnt collapsed
	var directions = []
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var new = position + offset
		var border = new.x < 0 or new.x >= _size.x or new.y < 0 or new.y >= _size.y
		if (not border):
			var collapsed = len(_grid[new.y][new.x].keys()) == 1
			if (not collapsed):
				directions.append(offset)
	return directions

func get_possible_neighbours(current: Vector2i, offset: Vector2i) -> Array:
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
	var cell = _grid[current.y][current.x]
	for prototype in cell:
		for neighbour in cell[prototype].neighbours[key]:
			if neighbour not in neighbours:
				neighbours.append(neighbour)
	return neighbours
