extends Node

static func load_ruleset(filename: String) -> Dictionary:
	var json = load_json(filename)
	var rotated = rotate_prototypes(json)
	var socketed = socket_prototypes(rotated)
	return socketed

static func load_json(filename: String) -> Dictionary:
	var file = FileAccess.open(filename, FileAccess.READ)
	var text = file.get_as_text()
	file.close()
	var result = JSON.parse_string(text)
	return result

static func socket_prototypes(prototypes: Dictionary) -> Dictionary:
	var result = {}
	for this in prototypes:
		var neighbours = {"z_neg": [], "z_pos": [], "x_pos": [], "x_neg": []}
		for other in prototypes:
			if (prototypes[this].slots.z_pos == prototypes[other].slots.z_neg):
				neighbours.z_pos.append(other)
			if (prototypes[this].slots.z_neg == prototypes[other].slots.z_pos):
				neighbours.z_neg.append(other)
			if (prototypes[this].slots.x_pos == prototypes[other].slots.x_neg):
				neighbours.x_pos.append(other)
			if (prototypes[this].slots.x_neg == prototypes[other].slots.x_pos):
				neighbours.x_neg.append(other)
		result.set(this, {})
		result[this].set("name", prototypes[this].name)
		result[this].set("rotation", prototypes[this].rotation)
		result[this].set("neighbours", neighbours)
	return result

static func rotate_prototypes(prototypes: Dictionary) -> Dictionary:
	var result = {}
	for p in prototypes:
		var slots = prototypes[p].slots.values()

		var shifts = [0, 1, 2, 3]
		if (slots[0] == slots[1] and slots[0] == slots[2] and slots[0] == slots[3]):
			shifts = [0]
		if (slots[0] == slots[2] and slots[1] == slots[3] and slots[0] != slots[1]):
			shifts = [0, 1]

		for shift in shifts:
			var obj = prototypes[p].duplicate()
			obj.set("name", p)
			obj.set("rotation", shift)
			obj.set("slots", rotate_values(obj.slots, shift))
			result.set(p + "_" + str(shift), obj)
	return result

static func rotate_values(obj: Dictionary, shift: int) -> Dictionary:
	var keys = obj.keys()
	var values = obj.values()
	var n = keys.size()
	var result = {}
	if n == 0:
		return result
	for i in n:
		result[keys[i]] = values[(i + shift) % n]
	return result
