class_name SaveFile
extends RefCounted
## One save: written, read, checked, and turned into text and back
## (docs/SAVE_FORMAT.md). Saves (scripts/autoload/saves.gd) keeps the list.

const VERSION := 1


static func write(path: String, data: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("Can't write %s (error %d)" % [path, FileAccess.get_open_error()])
		return false
	var stored := file.store_string(JSON.stringify(data, "", false, true)) and file.get_error() == OK
	file.close()
	if not stored:
		DirAccess.remove_absolute(path + ".tmp")
		return false
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


## {} when the file isn't a game this version can open.
static func checked(g: Dictionary) -> Dictionary:
	if int(g.get("version", 0)) != VERSION or typeof(g.get("towns")) != TYPE_DICTIONARY or typeof(g.get("forway")) != TYPE_DICTIONARY:
		return {}
	# A town the world map no longer has (Vraki Atlas can remove one) closes.
	for id: String in (g.towns as Dictionary).keys():
		if not Vraki.town(id).get("lends", false):
			g.towns.erase(id)
	if (g.towns as Dictionary).is_empty() and g.get("over", "") == "":
		return {}
	Mods.dirty()
	return g


## A save as text, to carry to another device, and back.
static func to_text(g: Dictionary) -> String:
	return "VRAKI1:" + Marshalls.raw_to_base64(JSON.stringify(g, "", false, true).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))


static func from_text(text: String) -> Dictionary:
	var body := text.strip_edges()
	if not body.begins_with("VRAKI1:"):
		return {}
	var packed := Marshalls.base64_to_raw(body.substr(7))
	if packed.is_empty():
		return {}
	var raw := packed.decompress_dynamic(8 * 1024 * 1024, FileAccess.COMPRESSION_GZIP)
	var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8()) if not raw.is_empty() else null
	return checked(parsed) if typeof(parsed) == TYPE_DICTIONARY else {}
