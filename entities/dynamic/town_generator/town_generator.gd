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

const WFC = preload("res://entities/dynamic/town_generator/wave_function_collapse.gd")
const JSONLoader = preload("res://entities/dynamic/town_generator/json_loader.gd")
const PropPlacer = preload("res://entities/dynamic/town_generator/prop_placer.gd")

signal finished(grid: Array)
signal progress(progress: float)

var thread: Thread
var prop_rules: Dictionary
var rng: RandomNumberGenerator

func _ready() -> void:
	if not ENABLED: return
	prop_rules = JSONLoader.load("res://entities/dynamic/town_generator/prop_rules.json")
	rng = RandomNumberGenerator.new()
	if (SEED_ENABLED): rng.seed = hash(seed) 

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
	var wfc = WFC.new("res://entities/dynamic/town_generator/ruleset.json", size, rng)
	whitelist_edge(wfc._grid)
	wfc.collapse(size/2., "14_concrete")
	var counter := 0
	
	while not wfc.is_collapsed():
		var collapsed = wfc.step()
		set_cells.call_deferred(grid_to_named_grid(wfc._grid), collapsed)
		counter += collapsed.size()
		progress.emit.call_deferred(float(counter) / (size.x * size.y))

	var named_grid = grid_to_named_grid(wfc._grid)
	remove_islands(named_grid)
	finish.call_deferred(named_grid)

func finish(named_grid: Array):
	thread.wait_to_finish()
	set_grid(named_grid)
	finished.emit(named_grid)
	
func remove_islands(named_grid: Array):
	var size := Vector2i(len(named_grid[0]), len(named_grid))

	var mask := []
	for y in range(size.y):
		var row := []
		row.resize(size.x)
		row.fill(false)
		mask.append(row)

	var start := size / 2
	var stack: Array[Vector2i] = [start]
	mask[start.y][start.x] = true

	while not stack.is_empty():
		var curr: Vector2i = stack.pop_back()
		for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = curr + offset
			if n.x < 0 or n.y < 0 or n.x >= size.x or n.y >= size.y:
				continue
			if not mask[n.y][n.x] and named_grid[n.y][n.x].module != "sea":
				mask[n.y][n.x] = true
				stack.append(n)

	for y in range(size.y):
		for x in range(size.x):
			if not mask[y][x]:
				named_grid[y][x] = {"module": "sea", "rotation": 0}

	return named_grid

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
	
func grid_to_named_grid(grid: Array) -> Array:
	var size := Vector2i(len(grid[0]), len(grid))
	var named_grid := []
	for y in range(size.y):
		var temp := []
		for x in range(size.x):
			if (len(grid[y][x].keys()) > 0):
				temp.append({"module": grid[y][x][grid[y][x].keys()[0]].module, "rotation": grid[y][x][grid[y][x].keys()[0]].rotation})
			else:
				temp.append({"module": "sea", "rotation": 0})
				print("No prototype:", Vector2i(x,y))
			#assert(len(grid[y][x].keys()) > 0, "ERROR: Cell has no prototypes")
		named_grid.append(temp)
	return named_grid

func set_grid(named_grid):
	BUILDING_GRID_MAP.clear()
	FLOOR_GRID_MAP.clear()
	PROP_GRID_MAP.clear()

	for y in range(len(named_grid)):
		for x in range(len(named_grid[0])):
			set_cell(named_grid, Vector2i(x,y))

func set_cells(named_grid: Array, positions: Array):
	for p in positions: 
		set_cell.call_deferred(named_grid, p)
	
func set_cell(named_grid: Array, position: Vector2i):
	var size = Vector2i(len(named_grid[0]), len(named_grid))
	var cell = named_grid[position.y][position.x]
	var module = cell.module
	var rotation = posmod(cell.rotation, 4)

	position = Vector2i(position.x - size.x/2, position.y - size.y/2)
	set_map_cell(position, module, rotation)
	if (get_map(module) == BUILDING_GRID_MAP):
		set_map_cell(position, "14_concrete")

	var props = prop_rules.get(module, null)
	if (props != null):
		var index := rng.randi() % len(props)
		var template_position = Vector2i(props[index][0], props[index][1])
		var template := PropPlacer.load_prop_template(PROP_TEMPLATES_GRID_MAP, template_position)
		PropPlacer.place_prop_template(PROP_GRID_MAP, template, position, rotation)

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
	
