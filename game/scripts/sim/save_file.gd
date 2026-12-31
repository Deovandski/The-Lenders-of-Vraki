class_name SaveFile
extends RefCounted
## One save: written, read, checked, and turned into text and back
## (docs/SAVE_FORMAT.md). Saves (scripts/autoload/saves.gd) keeps the list.

const VERSION := 2
## The oldest one checked() still opens.
const OLDEST := 1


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


static func opens(g: Dictionary) -> bool:
	return int(g.get("version", 0)) >= OLDEST and int(g.get("version", 0)) <= VERSION


## {} when the file isn't a game this version can open. An older one is turned
## into today's form.
static func checked(g: Dictionary) -> Dictionary:
	if not opens(g) or typeof(g.get("towns")) != TYPE_DICTIONARY or typeof(g.get("forway")) != TYPE_DICTIONARY:
		return {}
	# 1 to 2: the book, the report and the warnings were finished sentences
	# ("t"). News still shows those as they were written, in English.
	if int(g.version) < 2:
		g.version = 2
	# A town the world map no longer has (Vraki Atlas can remove one) closes.
	for id: String in (g.towns as Dictionary).keys():
		if not Vraki.town(id).get("lends", false):
			g.towns.erase(id)
	# So does the post of a steward there, or of somebody the files don't know.
	for seat: String in Stewards.all_of(g).keys():
		var all := Stewards.people_of(seat)
		if not g.towns.has(seat) or (all != null and int(g.stewards[seat].who) >= all.count):
			g.stewards.erase(seat)
	if (g.towns as Dictionary).is_empty() and g.get("over", "") == "":
		return {}
	Mods.dirty()
	# A young office has had more borrowers since 2026-12-31, for smaller loans.
	for id: String in g.towns:
		if (g.towns[id].shops as Array).size() < Lending.open_shops(id, int(g.towns[id].level)):
			Lending.fill(g, id)
	Gambits.check(g)
	Ledger.of(g)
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
