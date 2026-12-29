extends Node

@export var max_particles := 1000
@export var quad_size := 0.1
@export var speed_scale := 1.0
var noise_generator1
var elapsed_time: float = 0.0

#particle data buffers
var positions := PackedVector3Array()
var ages := PackedFloat32Array()
var lifetimes := PackedFloat32Array()
var alive := PackedByteArray()
var free_slots: Array[int] = []
var spawn_accumulator := 0.0

var multimesh: MultiMesh

@export var line_count := 6
@export var emit_rate := 40.0
@export var particle_lifetime := 1.5
@export var emitter_life_min := 2.0
@export var emitter_life_max := 5.0

@export var spawn_dist_min := 3.0     # nearest emitter distance in front of the camera
@export var spawn_dist_max := 12.0    # farthest
@export var spread := 0.8             # 1.0 = fill the whole view, smaller = narrower cone
@export var kill_radius := 16.0 

var emitters: Array[Vector3] = []
var emitter_ttl: Array[float] = []
var emit_acc: Array[float] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	noise_generator1 = CurlNoise.new(1)
	
	positions.resize(max_particles)
	ages.resize(max_particles)
	lifetimes.resize(max_particles)
	alive.resize(max_particles)
	for i in max_particles:
		free_slots.append(i)

	var quad := QuadMesh.new()
	quad.size = Vector2(quad_size, quad_size)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.albedo_color = Color(1.0, 1.0, 1.0)
	quad.material = mat

	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = max_particles

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = multimesh
	add_child(mmi)

	for i in max_particles:
		hide_slot(i)


func hide_slot(i: int) -> void:
	multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))
	
func spawn_particles(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return

	if emitters.size() != line_count:
		emitters.resize(line_count)
		emitter_ttl.resize(line_count)
		emit_acc.resize(line_count)

	var cam_pos := cam.global_position
	var cam_fwd := -cam.global_transform.basis.z
	var cam_right := cam.global_transform.basis.x
	var cam_up := cam.global_transform.basis.y
	var vp_size := get_viewport().get_visible_rect().size
	var aspect := vp_size.x / vp_size.y

	for e in line_count:
		# an emitter is lost if it is too far away or behind the camera
		var to_cam := emitters[e] - cam_pos
		var lost := to_cam.length() > kill_radius or to_cam.dot(cam_fwd) < 0.0

		emitter_ttl[e] -= dt
		if emitter_ttl[e] <= 0.0 or lost:
			var dist := randf_range(spawn_dist_min, spawn_dist_max)
			var half_h := dist * tan(deg_to_rad(cam.fov * 0.5)) * spread
			var half_w := half_h * aspect
			emitters[e] = cam_pos \
				+ cam_fwd * dist \
				+ cam_right * randf_range(-half_w, half_w) \
				+ cam_up * randf_range(-half_h, half_h)
			emitter_ttl[e] = randf_range(emitter_life_min, emitter_life_max)
			emit_acc[e] = 0.0

		emit_acc[e] += emit_rate * dt
		var count := int(emit_acc[e])
		emit_acc[e] -= count

		for n in count:
			if free_slots.is_empty():
				return
			var i: int = free_slots.pop_back()
			positions[i] = emitters[e]
			ages[i] = 0.0
			lifetimes[i] = particle_lifetime * randf_range(3.0, 6.1)
			alive[i] = 1
			
func update_particles(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var cam_pos := cam.global_position

	for i in max_particles:
		if alive[i] == 0:
			continue

		ages[i] += dt
		if ages[i] >= lifetimes[i]:
			kill_particle(i)
			continue

		var p := positions[i]
		var v1: Vector3 = noise_generator1.sample_curl_noise3d(p, elapsed_time)
		var mid := p + v1 * (0.5 * dt * speed_scale)
		var v2: Vector3 = noise_generator1.sample_curl_noise3d(mid, elapsed_time + 0.5 * dt)
		p += v2 * (dt * speed_scale)
		positions[i] = p

		if p.distance_to(cam_pos) > kill_radius:
			kill_particle(i)
			
func kill_particle(i: int) -> void:
	alive[i] = 0
	free_slots.append(i)
	hide_slot(i)

func write_transforms() -> void:
	for i in max_particles:
		if alive[i] == 0:
			continue
		var a := ages[i] / lifetimes[i]
		var s := smoothstep(0.0, 0.15, a) * (1.0 - smoothstep(0.7, 1.0, a))
		multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(s, s, s)), positions[i]))
		
# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	elapsed_time += delta
	var dt := minf(delta, 1.0 / 30.0)

	spawn_particles(dt)
	update_particles(dt)
	write_transforms()
