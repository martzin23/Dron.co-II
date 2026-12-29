class_name CurlNoise
extends RefCounted

#here i will make functions to sample my curl noise
# given x,y,z coordinates, so i will not sample whole 3d space
var noises = []

func _init(seed: int):
	for i in 3:
		var n = FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_PERLIN
		n.seed = seed + i
		n.frequency = 0.04
		n.fractal_type = FastNoiseLite.FRACTAL_FBM
		n.fractal_octaves = 3
		n.fractal_gain = 0.3
		n.fractal_lacunarity = 2.0
		noises.append(n)
	
	
func sample_noise3d(noise_index: int, position: Vector3, t: float) -> float:
	var offset = Vector3(0.0, 0.0, t * 0.5)

	return noises[noise_index].get_noise_3d(
		position.x + offset.x,
		position.y + offset.y,
		position.z + offset.z
	)
	
func sample_noise2d(position: Vector2, t: float) -> float:
	var offset = Vector2(0.0, t*0.5)

	return noises[0].get_noise_2d(
		position.x + offset.x,
		position.y + offset.y,
	)
	
func rect_distance(p: Vector2, rect_center: Vector2, rect_half: Vector2) -> float:
	var q := (p - rect_center).abs() - rect_half
	var outside := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
	var inside := minf(maxf(q.x, q.y), 0.0)
	return outside + inside

func ramp(r: float)->float:
	if r >= 1:
		return 1.0
	elif r <= -1.0:
		return -1.0
	else:
		return (15.0/8.0)*r - (10.0/8.0)*pow(r,3) + (3.0/8.0)*pow(r,5)
		
func potential2d(p: Vector2, t: float, rect_center: Vector2, rect_half: Vector2) -> float:
	var L = 1.0/noises[0].frequency
	return ramp(rect_distance(p,rect_center,rect_half) / L) * sample_noise2d(p, t)


func sample_modulated_curl_noise2d(position: Vector2, t:float, rect_center: Vector2, rect_half: Vector2) -> Vector2:
	var epsilon = 0.01
	
	var y_plus = potential2d(Vector2(position.x, position.y + epsilon), t, rect_center, rect_half)
	var y_minus = potential2d(Vector2(position.x, position.y - epsilon), t, rect_center, rect_half)
	var x_plus = potential2d(Vector2(position.x + epsilon, position.y), t, rect_center, rect_half)
	var x_minus = potential2d(Vector2(position.x - epsilon, position.y), t, rect_center, rect_half)

	var partial_y = (y_plus - y_minus) / (2.0 * epsilon)
	var partial_x = (x_plus - x_minus) / (2.0 * epsilon)

	return Vector2(partial_y, -partial_x)

func sample_curl_noise2d(position: Vector2, t:float) -> Vector2:
	var epsilon = 0.01
	
	var y_plus = sample_noise2d(Vector2(position.x,position.y+epsilon),t)
	var y_minus = sample_noise2d(Vector2(position.x,position.y-epsilon),t)
	
	var x_plus = sample_noise2d(Vector2(position.x+epsilon,position.y),t)
	var x_minus = sample_noise2d(Vector2(position.x-epsilon,position.y),t)
	
	var partial_y = (y_plus-y_minus)/(2*epsilon)
	var partial_x = (x_plus-x_minus)/(2*epsilon)
	
	return Vector2(partial_y,-partial_x)
	
	
	
func sample_curl_noise3d(position: Vector3, t:float) -> Vector3:
	var epsilon = 0.01
	var offset = Vector2(0.0, t*0.5)
	
	#df2/dy
	var y_plus_2 = sample_noise3d(2,Vector3(position.x,position.y+epsilon,position.z),t)
	var y_minus_2 = sample_noise3d(2,Vector3(position.x,position.y-epsilon,position.z),t)
	
	#df1/dz
	var z_plus_1 = sample_noise3d(1,Vector3(position.x,position.y,position.z+epsilon),t)
	var z_minus_1 = sample_noise3d(1,Vector3(position.x,position.y,position.z-epsilon),t)
	
	#df0/dz
	var z_plus_0 = sample_noise3d(0,Vector3(position.x,position.y,position.z+epsilon),t)
	var z_minus_0 = sample_noise3d(0,Vector3(position.x,position.y,position.z-epsilon),t)
	
	#df2/dx
	var x_plus_2 = sample_noise3d(2,Vector3(position.x+epsilon,position.y,position.z),t)
	var x_minus_2 = sample_noise3d(2,Vector3(position.x-epsilon,position.y,position.z),t)
	
	#df1/dx
	var x_plus_1 = sample_noise3d(1,Vector3(position.x+epsilon,position.y,position.z),t)
	var x_minus_1 = sample_noise3d(1,Vector3(position.x-epsilon,position.y,position.z),t)
	
	#df0/dy
	var y_plus_0 = sample_noise3d(0,Vector3(position.x,position.y+epsilon,position.z),t)
	var y_minus_0 = sample_noise3d(0,Vector3(position.x,position.y-epsilon,position.z),t)
	
	var partial_x_1 = (x_plus_1-x_minus_1)/(2*epsilon)
	var partial_x_2 = 0.3*(x_plus_2-x_minus_2)/(2*epsilon)
	var partial_y_2 = 0.3*(y_plus_2-y_minus_2)/(2*epsilon)
	var partial_y_0 = 0.3*(y_plus_0-y_minus_0)/(2*epsilon)
	var partial_z_0 = 0.3*(z_plus_0-z_minus_0)/(2*epsilon)
	var partial_z_1 = (z_plus_1-z_minus_1)/(2*epsilon)
	return Vector3(partial_y_2-partial_z_1,partial_z_0-partial_x_2,partial_x_1-partial_y_0)
	
	
	
	
