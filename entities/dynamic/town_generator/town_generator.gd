@icon("./TownGenerator.png")
extends Node
class_name TownGenerator
const WFC = preload("res://entities/dynamic/town_generator/wave_function_collapse.gd")

# TODO
# market
# prop system
# prop rules
# optimisation
# fix bug
# ui

@warning_ignore_start("shadowed_variable_base_class")
@warning_ignore_start("integer_division")
@export_subgroup("Grid Maps")
@export var BUILDING_GRID_MAP : GridMap
@export var FLOOR_GRID_MAP : GridMap
@export var PROP_GRID_MAP : GridMap
@export_subgroup("Mesh libraries")
@export var BUILDING_MESH_LIBRARY : MeshLibrary
@export var FLOOR_MESH_LIBRARY : MeshLibrary
@export var PROP_MESH_LIBRARY : MeshLibrary
@export_subgroup("Parameters")
@export var SIZE : Vector2i = Vector2i(20, 20)

var thread: Thread

func _ready() -> void:
	BUILDING_GRID_MAP.clear()
	FLOOR_GRID_MAP.clear()
	PROP_GRID_MAP.clear()

	thread = Thread.new()
	thread.start(generate.bind(SIZE))

func _exit_tree():
	if thread and thread.is_started():
		thread.wait_to_finish()

func generate(size: Vector2i):
	print("started")
	var grid = WFC.initialize("res://entities/dynamic/town_generator/ruleset.json", size, 1)
	# remove_prototypes(grid, "sea", 3)
	# collapse_edge(grid, "sea")
	whitelist_edge(grid)
	# WFC.collapse(grid, size/2, "14_concrete")
	# WFC.propagate(grid, size/2)
	print("setup finished")
	
	while not WFC.is_collapsed(grid):
		var collapsed = WFC.step(grid)
		set_cells.call_deferred(grid, collapsed)
		print("set_cell")

	remove_islands(grid)
	finish.call_deferred(grid)

func finish(grid: Array):
	thread.wait_to_finish()
	BUILDING_GRID_MAP.clear()
	FLOOR_GRID_MAP.clear()
	PROP_GRID_MAP.clear()
	set_grid(grid)
	print("finished")

func set_grid(grid):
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
	var name = cell.name
	var rotation = cell.rotation

	set_map_cell(position, name, rotation)
	if (get_map(name) == BUILDING_GRID_MAP):
		set_map_cell(position, "14_concrete")

func set_map_cell(position: Vector2i, name: String, rotation = 0) -> void:
	var map = get_map(name)
	var index = get_library(name).find_item_by_name(name)
	var orientations = [0, 16, 10, 22]
	map.set_cell_item(Vector3i(position.x, 0, position.y), index, orientations[rotation])

func get_map(name: String):
	var list = [[BUILDING_GRID_MAP, BUILDING_MESH_LIBRARY], [FLOOR_GRID_MAP, FLOOR_MESH_LIBRARY]]
	for i in range(len(list)):
		if (list[i][1].find_item_by_name(name) != -1):
			return list[i][0]
	return FLOOR_GRID_MAP

func get_library(name: String):
	for x in [BUILDING_MESH_LIBRARY, FLOOR_MESH_LIBRARY]:
		if (x.find_item_by_name(name) != -1):
			return x
	return FLOOR_MESH_LIBRARY
	
func remove_islands(grid: Array):
	var size = Vector2i(len(grid[0]), len(grid))
	var sea = {"sea_0":{name="sea",rotation=0}}

	var named_grid = []
	for y in range(size.y):
		var temp = []
		for x in range(size.x):
			temp.append(grid[y][x][grid[y][x].keys()[0]].name)
		named_grid.append(temp)

	var mask = []
	for y in range(size.y):
		var temp = []
		for x in range(size.x):
			temp.append(false)
		mask.append(temp)

	iterate_over_island(named_grid, func(x): mask[x.y][x.x] = true, size/2, "sea")
		
	for y in range(size.y):
		for x in range(size.x):
			if (not mask[y][x]):
				grid[y][x] = sea

	return grid

func iterate_over_island(grid: Array, function, start: Vector2i, sea: String, visited: Array = []):
	var size = Vector2i(len(grid[0]), len(grid))
	var neighbors = []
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

func collapse_edge(grid: Array, name: String):
	var size = Vector2i(len(grid[0]), len(grid))
	for x in range(size.x):
		WFC.collapse(grid, Vector2i(x, 0), name)
		WFC.propagate(grid, Vector2i(x, 0))
		WFC.collapse(grid, Vector2i(x, size.y - 1), name)
		WFC.propagate(grid, Vector2i(x, size.y - 1))
	for y in range(1, size.y - 1):
		WFC.collapse(grid, Vector2i(0, y), name)
		WFC.propagate(grid, Vector2i(0, y))
		WFC.collapse(grid, Vector2i(size.x - 1, y), name)
		WFC.propagate(grid, Vector2i(size.x - 1, y))
	return grid

func remove_prototypes(grid: Array, name: String, margin):
	var size = Vector2i(len(grid[0]), len(grid))
	for x in range(margin, size.x - margin):
		for y in range(margin, size.y - margin):
			var cell = grid[y][x]
			for key in cell.keys():
				if (cell[key].name == name):
					cell.erase(key)

func whitelist_edge(grid: Array):
	var whitelist_cell = func(grid, position, whitelist):
		var cell = grid[position.y][position.x]
		for key in cell.keys():
			if (key not in whitelist):
				cell.erase(key)

	var size = Vector2i(len(grid[0]), len(grid))

	whitelist_cell.call(grid, Vector2i(0,0), ["sea_0", "35_border_2"])
	whitelist_cell.call(grid, Vector2i(size.x-1,0), ["sea_0", "35_border_3"])
	whitelist_cell.call(grid, Vector2i(size.x-1,size.y-1), ["sea_0", "35_border_0"])
	whitelist_cell.call(grid, Vector2i(0,size.y-1), ["sea_0", "35_border_1"])
	
	for x in range(1, size.x-2):
		whitelist_cell.call(grid, Vector2i(x,0), ["sea_0","33_border_1"])
		whitelist_cell.call(grid, Vector2i(x,size.y-1), ["sea_0","33_border_3"])
	for y in range(1, size.y-2):
		whitelist_cell.call(grid, Vector2i(0,y), ["sea_0","33_border_2"])
		whitelist_cell.call(grid, Vector2i(size.x-1,y), ["sea_0","33_border_0"])
	return grid
