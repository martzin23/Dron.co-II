extends Node3D
@export var arrow_scene: PackedScene
@export var bottom_corner: Vector3
@export var top_corner: Vector3
var noise_generator1
var noise_generator2
var arrows = []
var elapsed_time: float = 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Hello")
	noise_generator1 = CurlNoise.new(1)
	noise_generator2 = CurlNoise.new(2)
	for i in range(21):
		for j in range(21):
			var positionX = bottom_corner.x+((top_corner.x-bottom_corner.x)/20.0)*i
			var positionZ = bottom_corner.z+((top_corner.z-bottom_corner.z)/20.0)*j
			var position = Vector3(positionX,0,positionZ)
			var a = arrow_scene.instantiate() as Arrow
			add_child(a)
			a.position = position
			arrows.append(a)
			#print(position)
	
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	print(elapsed_time)
	elapsed_time += delta
	for arrow in arrows:
		#this part is if i want normal perlin noise
		'''var vector_z = noise_generator1.sample_noise2d(Vector2(arrow.position.x, arrow.position.z),elapsed_time)
		var vector_x = noise_generator2.sample_noise2d(Vector2(arrow.position.x,arrow.position.z),elapsed_time)
		var len = Vector2(vector_z,vector_x).length()
		var angle = atan2(vector_z,vector_x)'''
		
		#this part is if i want curl noise
		'''var curl_vector = noise_generator1.sample_curl_noise2d(Vector2(arrow.position.x, arrow.position.z),elapsed_time)
		var len  = curl_vector.length()
		var angle = atan2(curl_vector.x, curl_vector.y)'''
	
		#this part i use modulation based on boundaries
		if noise_generator1.rect_distance(Vector2(arrow.position.x,arrow.position.z),Vector2(4.0,4.0), Vector2(1.0,1.0)) < 0.0:
			arrow.visible = false
			continue
		var curl_vector = noise_generator1.sample_modulated_curl_noise2d(Vector2(arrow.position.x, arrow.position.z),elapsed_time*2, Vector2(4.0,4.0), Vector2(1.0,1.0))
		var len  = curl_vector.length()
		var angle = atan2(curl_vector.x, curl_vector.y)
		
		
		arrow.rotation = Vector3(PI / 2, angle, 0.0)
		arrow.set_length(len*5)
	
	
	
