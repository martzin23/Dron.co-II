extends Node3D
@export var arrow_scene: PackedScene
@export var bottom_corner: Vector3
@export var top_corner: Vector3
var noise_generator1
var noise_generator2
var elapsed_time: float = 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Hello")
	noise_generator1 = CurlNoise.new(1)
	noise_generator2 = CurlNoise.new(2)
	for i in range(21):
		for j in range(21):
			var positionX = -1.0+((top_corner.x-bottom_corner.x)/20.0)*i
			var positionZ = -1.0+((top_corner.z-bottom_corner.z)/20.0)*j
			var position = Vector3(positionX,1,positionZ)
			var a := arrow_scene.instantiate() as Arrow
			add_child(a)
			a.position = position
			a.set_length(0.5)
			a.rotate_x(PI/2) #starting rotation is towards the positive z axis
			
			
			var vector_z = noise_generator1.sample_noise2d(Vector2(positionX*3.0, positionZ*3.0),0.0)
			var vector_x = noise_generator2.sample_noise2d(Vector2(positionX*3.0, positionZ*3.0),0.0)
			var len = Vector2(vector_z, vector_x).length()
			var angle = atan2(vector_x, vector_z)
			a.rotate_y(angle)
			#print(position)
	
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	elapsed_time += delta
	#noise.GenerateNoise2DTime(30*elapsed_time)
	#noise_tex_image.update(noise.image)
	
	
	
