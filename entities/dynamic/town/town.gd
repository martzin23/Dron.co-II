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
	USER_INTERFACE.set_generating_visibility(false)
	DRONE.focus_camera()
	generate_points_of_intrest(grid)
	generate_delivery_markers(grid)
	setup_collision_shapes(grid)
	WIND_ANCHOR.visible = true
	
func generating_progress(value: float) -> void:
	USER_INTERFACE.set_generating_progress(value)
	
func generate_points_of_intrest(grid: Array) -> void:
	const module_size := Vector3(10,0,10)
	var size := Vector2i(len(grid[0]), len(grid))
	const whitelist := ["14_concrete"]
		
	for x in range(size.x):
		for y in range(size.y):
			var cell = grid[y][x]
			if (cell.module in whitelist):
				var offset = Vector2i(x,y) - size/2
				var position := Vector3(offset.x * module_size.x + module_size.x / 2., 0, offset.y * module_size.z + module_size.z / 2.)
				var rotation = deg_to_rad([0, 90, 180, 270][cell.rotation])
				
				if (offset.x == 0 and offset.y == 0):
					# spawn headquarters
					var headquarters: Headquarters = HEADQUARTERS_SCENE.instantiate()
					POINTS_OF_INTREST_PARENT.add_child(headquarters)
					DELIVERY_POINT_SPAWNER.connect("on_delivery", Callable(headquarters, "delivery_state_toggle"))
					headquarters.connect("spawned_package", Callable(DELIVERY_POINT_SPAWNER, "spawn_delivery_point"))
					headquarters.position = position
					headquarters.rotation.y = rotation
					
					# reposition drone
					var drone_offset = [Vector3(10, 10, 0), Vector3(0, 10, 10), Vector3(-10, 10, 0), Vector3(0, 10, -10)][cell.rotation]
					DRONE.global_position = position + drone_offset
				else:
					# spawn charger
					var charger: Charger = CHARGER_SCENE.instantiate()
					POINTS_OF_INTREST_PARENT.add_child(charger)
					charger.position = position
					charger.rotation.y = rotation
		
func generate_delivery_markers(grid: Array) -> void:
	const module_size := Vector3(10,0,10)
	var size := Vector2i(len(grid[0]), len(grid))
	const whitelist := ["15_concrete", "16_concrete", "18_parking", "19_parking", "20_parking", "21_parking"]
	
	for x in range(size.x):
		for y in range(size.y):
			var cell = grid[y][x]
			if (cell.module in whitelist):
				var offset = Vector2i(x,y) - size/2
				var position := Vector3(offset.x * module_size.x + module_size.x / 2., 0.1, offset.y * module_size.z + module_size.z / 2.)
				var delivery_marker = Marker3D.new()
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
	
