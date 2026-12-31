@icon("./Town.png")
extends Node
class_name Town

@export var USER_INTERFACE : UserInterface
@export var POINTS_OF_INTREST_PARENT : Node3D
@export var DELIVERY_POINT_PARENT : Node3D
@export var DRONE : DroneBody3D
@export var GAME_AREA_COLLISION_SHAPE : CollisionShape3D
@export var WIND_AREA_COLLISION_SHAPE : CollisionShape3D
@export var SIGNAL_AREA_COLLISION_SHAPE : CollisionShape3D

func finished_generating(grid: Array) -> void:
	var size := Vector2i(len(grid[0]), len(grid))
	var named_grid := []
	for y in size.y:
		var temp := []
		for x in size.x:
			var cell = grid[y][x][grid[y][x].keys()[0]]
			temp.append({"module": cell.module, "rotation": cell.rotation})
		named_grid.append(temp)
		
	USER_INTERFACE.set_generating_visibility(false)
	#generate_points_of_intrest(named_grid)
	#generate_delivery_points(named_grid)
	#setup_collision_shapes(named_grid)
	DRONE.focus_camera()
	
func generating_progress(value: float) -> void:
	USER_INTERFACE.set_generating_progress(value)
	
func generate_points_of_intrest(grid: Array) -> void:
	for child in POINTS_OF_INTREST_PARENT.get_children():
		POINTS_OF_INTREST_PARENT.remove_child(child)
		child.queue_free()
		
func generate_delivery_points(grid: Array) -> void:
	for child in DELIVERY_POINT_PARENT.get_children():
		DELIVERY_POINT_PARENT.remove_child(child)
		child.queue_free()

func setup_collision_shapes(grid: Array) -> void:
	pass
