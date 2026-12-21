@icon("./TownGenerator.png")
extends Node
class_name TownGenerator
const WaveFunctionCollapse = preload("res://entities/dynamic/town_generator/wave_function_collapse.gd")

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

	var wfc = WaveFunctionCollapse.new("res://entities/dynamic/town_generator/ruleset.json", Vector2i(50, 50))
	wfc.collapse_edge("sea")
	# wfc.collapse_edge("14_concrete")
	var grid = wfc.solve()
	set_grid(grid)

func set_grid(grid):
	var size = Vector2i(len(grid[0]), len(grid))
	for y in range(size.y):
		for x in range(size.x):
			var cell = grid[y][x][grid[y][x].keys()[0]]
			var position = Vector2i(x - size.x/2, y - size.y/2)
			var name = cell.name
			var rotation = cell.rotation
			set_cell(position, name, rotation)
			if (get_map(name) == BUILDING_GRID_MAP):
				set_cell(position, "14_concrete")

func set_cell(position: Vector2i, name: String, rotation = 0) -> void:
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
