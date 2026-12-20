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
			if (any_match(prototypes[this].sockets.z_pos, prototypes[other].sockets.z_neg)):
				neighbours.z_pos.append(other)
			if (any_match(prototypes[this].sockets.z_neg, prototypes[other].sockets.z_pos)):
				neighbours.z_neg.append(other)
			if (any_match(prototypes[this].sockets.x_pos, prototypes[other].sockets.x_neg)):
				neighbours.x_pos.append(other)
			if (any_match(prototypes[this].sockets.x_neg, prototypes[other].sockets.x_pos)):
				neighbours.x_neg.append(other)
		result.set(this, {})
		result[this].set("name", prototypes[this].name)
		result[this].set("rotation", prototypes[this].rotation)
		result[this].set("neighbours", neighbours)
	return result

static func rotate_prototypes(prototypes: Dictionary) -> Dictionary:
	var result = {}
	for p in prototypes:
		var sockets = prototypes[p].sockets.values()
		for socket in sockets:
			socket.sort()

		var shifts = [0, 1, 2, 3]
		if (sockets[0] == sockets[1] and sockets[0] == sockets[2] and sockets[0] == sockets[3]):
			shifts = [0]
		if (sockets[0] == sockets[2] and sockets[1] == sockets[3] and sockets[0] != sockets[1]):
			shifts = [0, 1]

		for shift in shifts:
			var obj = prototypes[p].duplicate()
			obj.set("name", p)
			obj.set("rotation", shift)
			obj.set("sockets", rotate_values(obj.sockets, shift))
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

static func any_match(a: Array, b: Array) -> bool:
	for item in a:
		var prefix = item[0]
		if (prefix != "+" and prefix != "-"):
			if (b.has(item) or (b.has("-" + item))):
				return true
		if (prefix == "+"):
			if (b.has("-" + item.substr(1))):
				return true
		if (prefix == "-"):
			if (b.has(item.substr(1)) or (b.has("+" + item.substr(1)))):
				return true
	return false

# "sea": {
# 	"sockets": {
# 		"z_pos": ["sea"],
# 		"x_neg": ["sea"],
# 		"z_neg": ["sea"],
# 		"x_pos": ["sea"]
# 	}
# },
# "33_border": {
# 	"sockets": {
# 		"z_pos": ["border"],
# 		"x_neg": ["sea"],
# 		"z_neg": ["border"],
# 		"x_pos": ["sidewalk"]
# 	}
# },
# "34_border": {
# 	"sockets": {
# 		"z_pos": ["sidewalk"],
# 		"x_neg": ["border"],
# 		"z_neg": ["border"],
# 		"x_pos": ["sidewalk"]
# 	}
# },
# "35_border": {
# 	"sockets": {
# 		"z_pos": ["border"],
# 		"x_neg": ["sea"],
# 		"z_neg": ["sea"],
# 		"x_pos": ["border"]
# 	}
# }