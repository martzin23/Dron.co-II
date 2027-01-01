extends Node

static func load(filename: String) -> Dictionary:
	var file := FileAccess.open(filename, FileAccess.READ)
	var text := file.get_as_text()
	file.close()
	var result = JSON.parse_string(text)
	return result
