@icon("./Town.png")
extends Node
class_name Town
@warning_ignore_start("integer_division")

@export var USER_INTERFACE : UserInterface
@export var POINTS_OF_INTREST_PARENT : Node3D
@export var DELIVERY_POINT_SPAWNER : DeliveryPointSpawner
@export var DRONE : DroneBody3D
@export var GAME_AREA_COLLISION_SHAPE : CollisionShape3D
@export var WIND_AREA_COLLISION_SHAPE : CollisionShape3D
@export var SIGNAL_AREA_COLLISION_SHAPE : CollisionShape3D
@export var WIND_ANCHOR : Node3D

const HEADQUARTERS_SCENE := preload("res://entities/dynamic/headquarters/headquarters.tscn")
const CHARGER_SCENE := preload("res://entities/dynamic/charger/charger.tscn")

func finished_generating(grid: Array) -> void:
	var size := Vector2i(len(grid[0]), len(grid))
	var named_grid := []
	for y in range(size.y):
		var temp := []
		for x in range(size.x):
			var cell = grid[y][x][grid[y][x].keys()[0]]
			temp.append({"module": cell.module, "rotation": cell.rotation})
		named_grid.append(temp)
		
	USER_INTERFACE.set_generating_visibility(false)
	DRONE.focus_camera()
	generate_points_of_intrest(named_grid)
	generate_delivery_markers(named_grid)
	setup_collision_shapes(named_grid)
	WIND_ANCHOR.visible = true
	
func generating_progress(value: float) -> void:
	USER_INTERFACE.set_generating_progress(value)
	
func generate_points_of_intrest(grid: Array) -> void:
	const module_size := Vector3(10,0,10)
	var size := Vector2i(len(grid[0]), len(grid))
	const whitelist := ["14_concrete"]
	
	for child in POINTS_OF_INTREST_PARENT.get_children():
		POINTS_OF_INTREST_PARENT.remove_child(child)
		child.queue_free()
		
	for x in range(size.x):
		for y in range(size.y):
			var cell = grid[y][x]
			if (cell.module in whitelist):
				var offset = Vector2i(x,y) - size/2
				var position := Vector3(offset.x * module_size.x + module_size.x / 2., 0, offset.y * module_size.z + module_size.z / 2.)
				var rotation = deg_to_rad([0, 90, 180, 270][cell.rotation])
				var new_node
				if (offset.x == 0 and offset.y == 0):
					new_node = HEADQUARTERS_SCENE.instantiate()
					POINTS_OF_INTREST_PARENT.add_child(new_node)
					DELIVERY_POINT_SPAWNER.connect("on_delivery", Callable(new_node, "delivery_state_toggle"))
					new_node.connect("spawned_package", Callable(DELIVERY_POINT_SPAWNER, "spawn_delivery_point"))
					var marker = new_node.get_drone_spawn_marker()
					DRONE.position = marker.position
					#DRONE.rotation = marker.rotation
				else:
					new_node = CHARGER_SCENE.instantiate()
					POINTS_OF_INTREST_PARENT.add_child(new_node)
				new_node.position = position
				new_node.rotation.y = rotation
		
func generate_delivery_markers(grid: Array) -> void:
	const module_size := Vector3(10,0,10)
	var size := Vector2i(len(grid[0]), len(grid))
	const whitelist := ["15_concrete", "16_concrete", "18_parking", "19_parking", "20_parking", "21_parking"]
	
	for child in DELIVERY_POINT_SPAWNER.get_children():
		DELIVERY_POINT_SPAWNER.remove_child(child)
		child.queue_free()
	
	for x in range(size.x):
		for y in range(size.y):
			var cell = grid[y][x]
			if (cell.module in whitelist):
				var offset = Vector2i(x,y) - size/2
				var position := Vector3(offset.x * module_size.x + module_size.x / 2., 0.1, offset.y * module_size.z + module_size.z / 2.)
				var delivery_marker = Marker3D.new()
				#var delivery_marker = DELIVERY_POINT_SCENE.instantiate()
				DELIVERY_POINT_SPAWNER.add_child(delivery_marker)
				delivery_marker.position = position

func setup_collision_shapes(grid: Array) -> void:
	const cell := Vector3(10,10,10)
	const water := 3
	var width = len(grid[0]) * cell.x
	var length = len(grid) * cell.z
	
	var game_area_height := 5 * cell.y + water
	var game_area_offset := 5 * cell.y * 0.5 - water * 0.5
	var game_area_margin := 5 * cell.x
	GAME_AREA_COLLISION_SHAPE.position = Vector3(0, game_area_offset, 0)
	GAME_AREA_COLLISION_SHAPE.shape.size = Vector3(width + game_area_margin, game_area_height, length + game_area_margin)
	
	var wind_area_height := 3 * cell.y
	var wind_area_offset := (1.5 + 3 * 0.5) * cell.y
	WIND_AREA_COLLISION_SHAPE.position = Vector3(0, wind_area_offset, 0)
	WIND_AREA_COLLISION_SHAPE.shape.size = Vector3(width, wind_area_height, length)
	
	var signal_area_height := 3 * cell.y + water
	var signal_area_offset := 3 * cell.y * 0.5 - water * 0.5
	SIGNAL_AREA_COLLISION_SHAPE.position = Vector3(0, signal_area_offset, 0)
	SIGNAL_AREA_COLLISION_SHAPE.shape.size = Vector3(width, signal_area_height, length)
	
