class_name Arrow
extends Node3D

@onready var body: MeshInstance3D = $Body
@onready var head: MeshInstance3D = $Head

func _ready() -> void:
	var b := CylinderMesh.new()
	b.top_radius = 0.03
	b.bottom_radius = 0.03
	b.height = 0.7
	b.radial_segments = 8
	body.mesh = b

	var h := CylinderMesh.new()
	h.top_radius = 0.0
	h.bottom_radius = 0.09
	h.height = 0.3
	h.radial_segments = 8
	head.mesh = h
	
func set_length(length: float) -> void:
	var body_len := maxf(length - 0.3, 0.01)
	body.scale = Vector3(1.0, body_len / 0.7, 1.0)
	body.position = Vector3(0.0, body_len * 0.5, 0.0)
	head.position = Vector3(0.0, body_len + 0.3 * 0.5, 0.0)
