extends Node
@export var arrow_scene: PackedScene
@export var bottom_corner: Vector3
@export var top_corner: Vector3
var noise_generator1
var arrows = []
var elapsed_time: float = 0.0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	print("Hello")
	noise_generator1 = CurlNoise.new(1)
	for i in range(11):
		for j in range(11):
			for k in range(11):
				var positionX = bottom_corner.x+((top_corner.x-bottom_corner.x)/20.0)*i
				var positionZ = bottom_corner.z+((top_corner.z-bottom_corner.z)/20.0)*j
				var positionY = bottom_corner.y+((top_corner.y-bottom_corner.y)/20.0)*k
				var position = Vector3(positionX,positionY,positionZ)
				var a = arrow_scene.instantiate() as Arrow
				add_child(a)
				a.position = position
				arrows.append(a)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	elapsed_time += delta
	for arrow in arrows:
		#this part is if i want normal perlin noise
		
		
		#this part is if i want curl noise
		var curl_vector = noise_generator1.sample_curl_noise3d(arrow.position,elapsed_time)
		var len  = curl_vector.length()
		arrow.basis = Basis(Quaternion(Vector3.UP, curl_vector / len))
		arrow.set_length(len*2)
