@icon("./TownGenerator.png")
extends Node
class_name TownGenerator

@export_subgroup("Grid Maps")
@export var BUILDING_GRID_MAP : GridMap
@export var FLOOR_GRID_MAP : GridMap
@export var PROP_GRID_MAP : GridMap
@export_subgroup("Mesh libraries")
@export var BUILDING_MESH_LIBRARY : MeshLibrary
@export var FLOOR_MESH_LIBRARY : MeshLibrary
@export var PROP_MESH_LIBRARY : MeshLibrary
@export_subgroup("Parameters")
@export var SIZE : int

func _ready() -> void:
	BUILDING_GRID_MAP.clear()
	FLOOR_GRID_MAP.clear()
	PROP_GRID_MAP.clear()

	var wfc = WaveFunctionCollapse.new()
	var grid = wfc.solve(Vector2i(15, 15))
	
	set_grid(grid)

func set_grid(grid):
	var size = Vector2i(len(grid[0]), len(grid))
	for y in range(size.y):
		for x in range(size.x):
			var cell = grid[y][x][grid[y][x].keys()[0]]
			set_cell(Vector2i(x - size.x/2, y - size.y/2), cell.name, cell.rotation)

func set_cell(position: Vector2i, name: String, rotation = 0) -> void:
	var index = -1
	var map = -1
	var maps = [[BUILDING_GRID_MAP, BUILDING_MESH_LIBRARY], [FLOOR_GRID_MAP, FLOOR_MESH_LIBRARY]]
	for i in range(len(maps)):
		if (maps[i][1].find_item_by_name(name) != -1):
			index = maps[i][1].find_item_by_name(name)
			map = maps[i][0]
	var orientations = [0, 16, 10, 22]
	map.set_cell_item(Vector3i(position.x, 0, position.y), index, orientations[rotation])
