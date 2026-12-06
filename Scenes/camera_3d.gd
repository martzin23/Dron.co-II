extends Camera3D

@export var move_speed := 3.0
@export var fast_multiplier := 3.0        # hold Shift
@export var mouse_sensitivity := 0.003
@export var turn_speed := 1.8             # rad/s for arrow-key turning

var yaw := 0.0
var pitch := 0.0

func _ready() -> void:
	yaw = rotation.y
	pitch = rotation.x

func _unhandled_input(event: InputEvent) -> void:
	# hold right mouse button to look around
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if event.pressed else Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * mouse_sensitivity
		pitch -= event.relative.y * mouse_sensitivity
		pitch = clampf(pitch, -PI * 0.49, PI * 0.49)

func _process(delta: float) -> void:
	# arrow keys turn the camera
	if Input.is_key_pressed(KEY_LEFT):
		yaw += turn_speed * delta
	if Input.is_key_pressed(KEY_RIGHT):
		yaw -= turn_speed * delta
	if Input.is_key_pressed(KEY_UP):
		pitch += turn_speed * delta
	if Input.is_key_pressed(KEY_DOWN):
		pitch -= turn_speed * delta
	pitch = clampf(pitch, -PI * 0.49, PI * 0.49)

	rotation = Vector3(pitch, yaw, 0.0)

	# WASD moves, Q/E down/up
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W): dir -= basis.z
	if Input.is_key_pressed(KEY_S): dir += basis.z
	if Input.is_key_pressed(KEY_A): dir -= basis.x
	if Input.is_key_pressed(KEY_D): dir += basis.x
	if Input.is_key_pressed(KEY_E): dir += Vector3.UP
	if Input.is_key_pressed(KEY_Q): dir -= Vector3.UP

	if dir != Vector3.ZERO:
		var speed := move_speed
		if Input.is_key_pressed(KEY_SHIFT):
			speed *= fast_multiplier
		global_position += dir.normalized() * speed * delta
