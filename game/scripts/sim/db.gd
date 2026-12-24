class_name Db
extends RefCounted
## Reads the game's JSON files once. data/ is the game's own; world/ is
## gathered by tools/world.ts from the series' repositories and never
## committed (run it once before opening the project).

static var _read := {}


static func file(path: String) -> Dictionary:
	if not _read.has(path):
		var text := FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(text) if text != "" else null
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("Can't read %s.%s" % [path, " Run: node tools/world.ts" if path.begins_with("res://world/") else ""])
			parsed = {}
		_read[path] = parsed
	return _read[path]


static func data(name: String) -> Dictionary:
	return file("res://data/%s.json" % name)


static func world(name: String) -> Dictionary:
	return file("res://world/%s.json" % name)
