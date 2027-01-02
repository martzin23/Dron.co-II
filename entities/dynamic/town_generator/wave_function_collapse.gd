extends Node
class_name WaveFunctionCollapse
@warning_ignore_start("integer_division")

const Ruleset = preload("res://entities/dynamic/town_generator/ruleset_loader.gd")
const OFFSETS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const DIRECTIONS: Array[String] = ["z_neg", "x_pos", "z_pos", "x_neg"]
const BITS := 63

var rng: RandomNumberGenerator
var size: Vector2i
var remaining: int
var prototypes: Dictionary
var names: Array
var grid := []
var neighbours := []
var counts := []

func _init(filename: String, _size: Vector2i, _rng: RandomNumberGenerator) -> void:
	# initialize variables
	rng = _rng
	size = _size
	prototypes = Ruleset.load_ruleset(filename)
	names = prototypes.keys()
	remaining = size.x * size.y

	var indexes := {}
	for i in names.size():
		indexes[names[i]] = i

	for n in names:
		var direction := []
		for d in DIRECTIONS:
			var state := init_state(names.size())
			for neighbour in prototypes[n].neighbours[d]:
				set_state(state, names.find(neighbour), true)
			direction.append(state)
		neighbours.append(direction)

	for y in range(size.y):
		var row := []
		for x in range(size.x):
			var state := init_state(names.size(), true)
			row.append(state)
		grid.append(row)
		
	for y in range(size.y):
		var row := []
		for x in range(size.x):
			row.append(names.size())
		counts.append(row)
		
	#for y in range(size.y):
		#for x in range(size.x):
			#propagate(Vector2i(x, y))
		
func get_grid() -> Array:
	# translate the grid into a more readable format
	var named_grid := []
	for y in range(size.y):
		var row := []
		for x in range(size.x):
			var cell = grid[y][x]
			var prototype = prototypes[names[state_collapsed_value(cell)]]
			row.append({"module": prototype.module, "rotation": prototype.rotation})
		named_grid.append(row)
	return named_grid

func solve() -> void:
	# run the algorithm
	while remaining > 0:
		var position = min_entropy()
		collapse(position)

func step() -> Array:
	# run a single step of the algorithm, return coordinates of changed cells
	if remaining == 0: return []
	var position = min_entropy()
	var changed = collapse(position)
	return changed

func min_entropy() -> Vector2i:
	# return a cell position with the minimum ammount of prototypes, if more than one are minimum, choose one at random
	var ent_min = 10 ** 9
	var ties = []

	for y in range(size.y):
		for x in range(size.x):
			if (counts[y][x] == ent_min and counts[y][x] > 1):
				ties.append(Vector2i(x, y))
			elif (counts[y][x] < ent_min and counts[y][x] > 1):
				ent_min = counts[y][x]
				ties = [Vector2i(x, y)]

	return ties[rng.randi() % len(ties)]

func collapse(position: Vector2i, module = null) -> Array:
	# set cell possibilities into a single state
	var cell = grid[position.y][position.x]
	if counts[position.y][position.x] <= 1:
		return []
	var choices = state_ones(grid[position.y][position.x])
	if module != null:
		choices = choices.filter(func(i): return prototypes[names[i]].module == module)
	if choices.is_empty():
		push_error("Module not possible at %s" % position)
		return []
	var index = choices[rng.randi() % choices.size()]
	for i in names.size():
		set_state(cell, i, i == index)
	counts[position.y][position.x] = 1
	remaining -= 1
	return [position] + propagate(position)

func whitelist_cell(position: Vector2i, whitelist: Array[String]) -> void:
	# limit cell possibilities into ones that match prototype names in the whitelist
	var cell = grid[position.y][position.x]
	var kept = state_ones(grid[position.y][position.x]).filter(func(i): return names[i] in whitelist)
	if kept.is_empty():
		push_error("Whitelist leaves no options at %s" % position)
		return
	if kept.size() == counts[position.y][position.x]:
		return
	for i in names.size():
		set_state(cell, i, i in kept)
	counts[position.y][position.x] = kept.size()
	if kept.size() == 1:
		remaining -= 1
	propagate(position)

func valid_offsets(position: Vector2i) -> Array:
	# return direction vector into a valid cell that isnt collapsed
	var offsets = []
	for offset in OFFSETS:
		var new = position + offset
		var border = new.x < 0 or new.x >= size.x or new.y < 0 or new.y >= size.y
		if (not border):
			offsets.append(offset)
	return offsets

func possible_neighbours(current: Vector2i, offset: Vector2i) -> Array:
	# return all valid neighbours on given edge of a cell
	var direction := OFFSETS.find(offset)
	var result := init_state(names.size())
	for prototype in state_ones(grid[current.y][current.x]):
		var allowed: PackedInt64Array = neighbours[prototype][direction]
		for w in result.size():
			result[w] |= allowed[w]
	return result

func propagate(position: Vector2i) -> Array:
	# update the grid prototypes according to their neighbour constraints
	var stack := [position]
	var collapsed := []

	while not stack.is_empty():
		var current = stack.pop_back()
		for offset in valid_offsets(current):
			var other = current + offset
			var old_state = grid[other.y][other.x]
			var new_state = merge_states(old_state, possible_neighbours(current, offset))

			if new_state == old_state:
				continue

			var new_count := count_state(new_state)
			if new_count == 0:
				#push_warning("Contradiction at %s" % other)
				if not recover(other):
					#push_error("Could not recover %s" % other)
					return collapsed
				continue

			grid[other.y][other.x] = new_state
			counts[other.y][other.x] = new_count
			if new_count == 1:
				remaining -= 1
				collapsed.append(other)

			if not other in stack:
				stack.append(other)
	return collapsed
	
func recover(position: Vector2i) -> bool:
	# reset the cells possibilities and try to constrain it according to its neighbours
	var state := init_state(names.size(), true)

	for offset in valid_offsets(position):
		var other: Vector2i = position + offset
		if counts[other.y][other.x] == 1:
			# what the neighbour allows in the direction of this cell
			state = merge_states(state, possible_neighbours(other, -offset))

	var new_count := count_state(state)
	if new_count == 0:
		return false

	var old_count: int = counts[position.y][position.x]
	if old_count > 1 and new_count == 1:
		remaining -= 1
	elif old_count <= 1 and new_count > 1:
		remaining += 1

	grid[position.y][position.x] = state
	counts[position.y][position.x] = new_count
	return true

static func init_state(n: int, value: bool = false) -> PackedInt64Array:
	var state := PackedInt64Array()
	state.resize((n + BITS - 1) / BITS)
	state.fill(0)
	if value:
		for i in n:
			set_state(state, i, true)
	return state

static func set_state(state: PackedInt64Array, index: int, value: bool) -> void:
	var word := index / BITS
	var bit := 1 << (index % BITS)
	if value:
		state[word] |= bit
	else:
		state[word] &= ~bit

static func get_state(state: PackedInt64Array, index: int) -> bool:
	return (state[index / BITS] & (1 << (index % BITS))) != 0

static func merge_states(a: PackedInt64Array, b: PackedInt64Array) -> PackedInt64Array:
	assert(a.size() == b.size(), "States have different sizes")
	var result := a.duplicate()
	for i in result.size():
		result[i] &= b[i]
	return result

static func count_state(state: PackedInt64Array) -> int:
	var count := 0
	for word in state:
		while word != 0:
			word &= word - 1
			count += 1
	return count

static func state_collapsed_value(state: PackedInt64Array) -> int:
	var count := count_state(state)
	if count != 1:
		#push_warning("Expected exactly one option, found %d" % count)
		return 0

	for w in state.size():
		var word := state[w]
		if word != 0:
			var bit := 0
			while (word & 1) == 0:
				word >>= 1
				bit += 1
			return w * BITS + bit
	return 0

static func state_ones(state: PackedInt64Array) -> Array[int]:
	var result: Array[int] = []
	for w in state.size():
		var word := state[w]
		var index := w * BITS
		while word != 0:
			if word & 1:
				result.append(index)
			word >>= 1
			index += 1
	return result
