extends Node
const PROP_SIZE := 4

static func load_prop_template(prop_templates_grid_map: GridMap, position: Vector2i) -> Array:
	# load a 4x4 area from the PROP_TEMPLATES_GRID_MAP into an array
	var template := []
	var orientations = {"0": 0, "16": 1, "10": 2, "22": 3}
	for y in range(PROP_SIZE):
		var temp := []
		for x in range(PROP_SIZE):
			var coordinate := Vector3i(position.x * 4 + x, 0, position.y * 4 + y)
			var index := prop_templates_grid_map.get_cell_item(coordinate)
			var orientation := prop_templates_grid_map.get_cell_item_orientation(coordinate)
			var rotation := 0
			if (orientation != -1):
				rotation = orientations[str(orientation)]
			temp.append([index, rotation])
		template.append(temp)
	return template

static func place_prop_template(prop_grid_map: GridMap, template: Array, position: Vector2i, rotation: int) -> void:
	# place an array of props into the PROP_GRID_MAP
	template = rotate_array(template, -rotation)
	const orientations := [0, 16, 10, 22]
	for y in range(PROP_SIZE):
		for x in range(PROP_SIZE):
			var coordinate := Vector3i(position.x * 4 + x, 0, position.y * 4 + y)
			var prop_index = template[y][x][0]
			var prop_rotation = template[y][x][1]
			prop_grid_map.set_cell_item(coordinate, prop_index, orientations[posmod(prop_rotation + rotation, 4)])

static func rotate_array(array: Array, rotation: int) -> Array:
	var turns := posmod(rotation, 4)
	var result := array
	for _i in turns:
		result = rotate_array_clockwise(result)
	return result

static func rotate_array_clockwise(array: Array) -> Array:
	var h := array.size()
	if h == 0:
		return []
	var w: int = array[0].size()
	var result := []
	for x in w:
		var row := []
		for y in range(h - 1, -1, -1):
			row.append(array[y][x])
		result.append(row)
	return result
