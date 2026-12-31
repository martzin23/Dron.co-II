@icon("./TownGenerator.png")
extends Node
class_name TownGenerator

# TODO
# optimisation
# drone pos fix
# death loop fix

@export_subgroup("Parameters")
@export var ENABLED := true
@export var SIZE := Vector2i(20, 20)
@export var SEED_ENABLED := true
@export var SEED := 0
@export_subgroup("Grid Maps")
@export var BUILDING_GRID_MAP : GridMap
@export var FLOOR_GRID_MAP : GridMap
@export var PROP_GRID_MAP : GridMap
@export var PROP_TEMPLATES_GRID_MAP : GridMap
@export_subgroup("Mesh libraries")
@export var BUILDING_MESH_LIBRARY : MeshLibrary
@export var FLOOR_MESH_LIBRARY : MeshLibrary
@export var PROP_MESH_LIBRARY : MeshLibrary

signal finished(grid: Array)
signal progress(progress: float)
const WFC = preload("res://entities/dynamic/town_generator/wave_function_collapse.gd")
const PROP_SIZE := 4
var thread: Thread
var prop_rules: Dictionary
var random: RandomNumberGenerator

func _ready() -> void:
	if not ENABLED:
		return
	prop_rules = load_json("res://entities/dynamic/town_generator/prop_rules.json")
	random = RandomNumberGenerator.new()
	if (SEED_ENABLED):
		random.seed = hash(seed) 

	BUILDING_GRID_MAP.clear()
	FLOOR_GRID_MAP.clear()
	PROP_GRID_MAP.clear()

	thread = Thread.new()
	thread.start(generate.bind(SIZE))

func _exit_tree():
	if thread and thread.is_started():
		thread.wait_to_finish()

func generate(size: Vector2i):
	# solve the grid and 
	var grid = WFC.initialize("res://entities/dynamic/town_generator/ruleset.json", size, SEED if SEED_ENABLED else -1)
	whitelist_edge(grid)
	WFC.collapse(grid, size/2., "14_concrete")
	WFC.propagate(grid, size/2.)
	var counter := 0
	
	while not WFC.is_collapsed(grid):
		var collapsed = WFC.step(grid)
		set_cells.call_deferred(grid, collapsed)
		counter += collapsed.size()
		progress.emit.call_deferred(float(counter) / (size.x * size.y))

	remove_islands(grid)
	finish.call_deferred(grid)

func finish(grid: Array):
	thread.wait_to_finish()
	set_grid(grid)
	finished.emit(grid)

func set_grid(grid):
	BUILDING_GRID_MAP.clear()
	FLOOR_GRID_MAP.clear()
	PROP_GRID_MAP.clear()

	var size = Vector2i(len(grid[0]), len(grid))
	for y in range(size.y):
		for x in range(size.x):
			set_cell(grid, Vector2i(x,y))

func set_cells(grid: Array, positions: Array):
	for p in positions: 
		set_cell.call_deferred(grid, p)
	
func set_cell(grid: Array, position: Vector2i):
	assert(len(grid[position.y][position.x].keys()) == 1, "ERROR: Cell is not collapsed")

	var size = Vector2i(len(grid[0]), len(grid))
	var cell = grid[position.y][position.x][grid[position.y][position.x].keys()[0]]
	position = Vector2i(position.x - size.x/2, position.y - size.y/2)
	var module = cell.module
	var rotation = posmod(cell.rotation, 4)

	set_map_cell(position, module, rotation)
	if (get_map(module) == BUILDING_GRID_MAP):
		set_map_cell(position, "14_concrete")

	var props = prop_rules.get(module, null)
	if (props != null):
		var index := random.randi() % len(props)
		var template_position = Vector2i(props[index][0], props[index][1])
		var template := load_prop_template(template_position)
		place_prop_template(template, position, rotation)


func set_map_cell(position: Vector2i, module: String, rotation = 0) -> void:
	var map = get_map(module)
	var index = get_library(module).find_item_by_name(module)
	const orientations := [0, 16, 10, 22]
	map.set_cell_item(Vector3i(position.x, 0, position.y), index, orientations[rotation])

func get_map(module: String):
	var list := [[BUILDING_GRID_MAP, BUILDING_MESH_LIBRARY, PROP_GRID_MAP], [FLOOR_GRID_MAP, FLOOR_MESH_LIBRARY, PROP_MESH_LIBRARY]]
	for i in range(len(list)):
		if (list[i][1].find_item_by_name(module) != -1):
			return list[i][0]
	return FLOOR_GRID_MAP

func get_library(module: String):
	for x in [BUILDING_MESH_LIBRARY, FLOOR_MESH_LIBRARY, PROP_MESH_LIBRARY]:
		if (x.find_item_by_name(module) != -1):
			return x
	return FLOOR_MESH_LIBRARY
	
func remove_islands(grid: Array):
	var size := Vector2i(len(grid[0]), len(grid))
	var sea := {"sea_0":{module="sea",rotation=0}}

	var named_grid := []
	for y in range(size.y):
		var temp := []
		for x in range(size.x):
			temp.append(grid[y][x][grid[y][x].keys()[0]].module)
		named_grid.append(temp)

	var mask := []
	for y in range(size.y):
		var temp := []
		for x in range(size.x):
			temp.append(false)
		mask.append(temp)

	iterate_over_island(named_grid, func(x): mask[x.y][x.x] = true, size/2., "sea")
		
	for y in range(size.y):
		for x in range(size.x):
			if (not mask[y][x]):
				grid[y][x] = sea

	return grid

func iterate_over_island(grid: Array, function, start: Vector2i, sea: String, visited: Array = []):
	var size := Vector2i(len(grid[0]), len(grid))
	var neighbors := []
	if (start.x > 0):
		neighbors.append(start + Vector2i(-1, 0))
	if (start.x < size.x - 1):
		neighbors.append(start + Vector2i(1, 0))
	if (start.y > 0):
		neighbors.append(start + Vector2i(0, -1))
	if (start.y < size.y - 1):
		neighbors.append(start + Vector2i(0, 1))

	visited.append(start)
	function.call(start)
	for n in neighbors:
		var cell = grid[n.y][n.x]
		if (cell != sea and n not in visited):
			iterate_over_island(grid, function, n, sea, visited)

# func collapse_edge(grid: Array, module: String):
# 	var size = Vector2i(len(grid[0]), len(grid))
# 	for x in range(size.x):
# 		WFC.collapse(grid, Vector2i(x, 0), module)
# 		WFC.propagate(grid, Vector2i(x, 0))
# 		WFC.collapse(grid, Vector2i(x, size.y - 1), module)
# 		WFC.propagate(grid, Vector2i(x, size.y - 1))
# 	for y in range(1, size.y - 1):
# 		WFC.collapse(grid, Vector2i(0, y), module)
# 		WFC.propagate(grid, Vector2i(0, y))
# 		WFC.collapse(grid, Vector2i(size.x - 1, y), module)
# 		WFC.propagate(grid, Vector2i(size.x - 1, y))
# 	return grid

# func remove_prototypes(grid: Array, module: String, margin):
# 	var size = Vector2i(len(grid[0]), len(grid))
# 	for x in range(margin, size.x - margin):
# 		for y in range(margin, size.y - margin):
# 			var cell = grid[y][x]
# 			for key in cell.keys():
# 				if (cell[key].module == module):
# 					cell.erase(key)

func whitelist_edge(grid: Array):
	var whitelist_cell = func(position, whitelist):
		var cell = grid[position.y][position.x]
		for key in cell.keys():
			if (key not in whitelist):
				cell.erase(key)

	var size = Vector2i(len(grid[0]), len(grid))

	whitelist_cell.call(Vector2i(0,0), ["sea_0", "35_border_2"])
	whitelist_cell.call(Vector2i(size.x-1,0), ["sea_0", "35_border_1"])
	whitelist_cell.call(Vector2i(size.x-1,size.y-1), ["sea_0", "35_border_0"])
	whitelist_cell.call(Vector2i(0,size.y-1), ["sea_0", "35_border_3"])
	
	for x in range(1, size.x-2):
		whitelist_cell.call(Vector2i(x,0), ["sea_0","33_border_1"])
		whitelist_cell.call(Vector2i(x,size.y-1), ["sea_0","33_border_3"])
	for y in range(1, size.y-2):
		whitelist_cell.call(Vector2i(0,y), ["sea_0","33_border_2"])
		whitelist_cell.call(Vector2i(size.x-1,y), ["sea_0","33_border_0"])
	return grid

func load_json(filename: String) -> Dictionary:
	var file := FileAccess.open(filename, FileAccess.READ)
	var text := file.get_as_text()
	file.close()
	var result = JSON.parse_string(text)
	return result

func load_prop_template(position: Vector2i) -> Array:
	# load a 4x4 area from the PROP_TEMPLATES_GRID_MAP into an array
	var template := []
	var orientations = {"0": 0, "16": 1, "10": 2, "22": 3}
	for y in range(PROP_SIZE):
		var temp := []
		for x in range(PROP_SIZE):
			var coordinate := Vector3i(position.x * 4 + x, 0, position.y * 4 + y)
			var index := PROP_TEMPLATES_GRID_MAP.get_cell_item(coordinate)
			var orientation := PROP_TEMPLATES_GRID_MAP.get_cell_item_orientation(coordinate)
			var rotation := 0
			if (orientation != -1):
				rotation = orientations[str(orientation)]
			temp.append([index, rotation])
		template.append(temp)
	return template

func place_prop_template(template: Array, position: Vector2i, rotation: int) -> void:
	# place an array of props into the PROP_GRID_MAP
	template = rotate_array(template, -rotation)
	const orientations := [0, 16, 10, 22]
	for y in range(PROP_SIZE):
		for x in range(PROP_SIZE):
			var coordinate := Vector3i(position.x * 4 + x, 0, position.y * 4 + y)
			var prop_index = template[y][x][0]
			var prop_rotation = template[y][x][1]
			PROP_GRID_MAP.set_cell_item(coordinate, prop_index, orientations[posmod(prop_rotation + rotation, 4)])

func rotate_array(array: Array, rotation: int) -> Array:
	var turns := posmod(rotation, 4)
	var result := array
	for _i in turns:
		result = rotate_array_clockwise(result)
	return result

func rotate_array_clockwise(array: Array) -> Array:
	var h := array.size()
	if h == 0:
		return []
	var w: int = array[0].size()
	var result := []
	for x in w:
		var row := []
		for y in range(h - 1, -1, -1):
			row.append(array[y][x])
		result.append(row)
	return result
