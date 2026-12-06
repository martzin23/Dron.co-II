class_name CurlNoise
extends RefCounted

#here i will make functions to sample my curl noise
# given x,y,z coordinates, so i will not sample whole 3d space
var noise

func _init(seed: int):
	noise = FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.seed = seed
	
func sample_noise3d(position: Vector3, t: float) -> float:
	var offset = Vector3(0.0, 0.0, t * 0.5)

	return noise.get_noise_3d(
		position.x + offset.x,
		position.y + offset.y,
		position.z + offset.z
	)
	
func sample_noise2d(position: Vector2, t: float) -> float:
	var offset = Vector2(0.0, t * 0.5)

	return noise.get_noise_2d(
		position.x + offset.x,
		position.y + offset.y,
	)
