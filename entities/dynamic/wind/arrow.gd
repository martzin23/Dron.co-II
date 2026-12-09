class_name Arrow
extends Node3D

@onready var body: MeshInstance3D = $Body
@onready var head: MeshInstance3D = $Head

func _ready() -> void:
	var b := CylinderMesh.new()
	b.top_radius = 0.01
	b.bottom_radius = 0.01
	b.height = 0.7
	b.radial_segments = 8
	body.mesh = b

	var h := CylinderMesh.new()
	h.top_radius = 0.0
	h.bottom_radius = 0.09
	h.height = 0.3
	h.radial_segments = 8
	head.mesh = h
	
const BODY_H := 0.7
const HEAD_H := 0.3
const FULL_SIZE_LENGTH := 1.0   # arrows at least this long get a full-size head

func set_length(length: float) -> void:
	var s := clampf(length / FULL_SIZE_LENGTH, 0.05, 1.0)   # size factor
	var head_len := HEAD_H * s
	var body_len := maxf(length - head_len, 0.01)

	body.scale = Vector3(s, body_len / BODY_H, s)
	body.position = Vector3(0.0, body_len * 0.5, 0.0)

	head.scale = Vector3(s, s, s)
	head.position = Vector3(0.0, body_len + head_len * 0.5, 0.0)
