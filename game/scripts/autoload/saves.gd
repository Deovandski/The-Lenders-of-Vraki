extends Node
## Saves (docs/SAVE_FORMAT.md). A game over is final, so players may save as
## often as they like and load an older one (decided, 2026-12-24: "Like
## Skyrim"). Every save is a file in user://saves/. The game also saves by
## itself at every council, and keeps the running game in user://now.json so
## closing the app loses nothing.
##
## Files are written the way Sinoi the Fisherman's SafeFile does it: a .tmp
## first, then a rename.

const AUTOSAVES := 3

var folder := "user://saves"
var now_path := "user://now.json"
var medals_path := "user://achievements.json"
var settings_path := "user://settings.json"


# ---------------------------------------------------------------- the running game

func save_now(g: Dictionary) -> void:
	g.saved_at = Time.get_unix_time_from_system()
	SaveFile.write(now_path, g)


func load_now() -> Dictionary:
	return SaveFile.checked(SaveFile.read(now_path))


func clear_now() -> void:
	if FileAccess.file_exists(now_path):
		DirAccess.remove_absolute(now_path)


# ---------------------------------------------------------------- the list

## Every save, newest first: {file, name, day, money, generation, auto, at}.
func list() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(folder):
		return out
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".json"):
			var g := SaveFile.read(folder + "/" + f)
			if int(g.get("version", 0)) == SaveFile.VERSION:
				out.append({"file": f, "name": g.name, "day": int(g.day), "money": float(g.money), "generation": int(g.generation), "auto": f.begins_with("auto-"), "at": float(g.get("saved_at", 0))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at > b.at if a.at != b.at else a.file > b.file)
	return out


func save_as_new(g: Dictionary, auto := false) -> bool:
	g.saved_at = Time.get_unix_time_from_system()
	var stamp := "%d" % int(float(g.saved_at) * 1000.0)
	var done := SaveFile.write("%s/%s%s-%s.json" % [folder, "auto-" if auto else "", stamp, g.id], g)
	if auto:
		var autos := list().filter(func(s: Dictionary) -> bool: return s.auto)
		for s: Dictionary in autos.slice(AUTOSAVES):
			remove(s.file)
	return done


func open(file: String) -> Dictionary:
	return SaveFile.checked(SaveFile.read(folder + "/" + file.get_file()))


func remove(file: String) -> void:
	DirAccess.remove_absolute(folder + "/" + file.get_file())


# ---------------------------------------------------------------- the device

func medals() -> Array:
	return SaveFile.read(medals_path).get("earned", [])


## Adds what a game earned, and says which are new.
func add_medals(ids: Array) -> Array:
	var have := medals()
	var fresh := ids.filter(func(id: String) -> bool: return not id in have)
	if not fresh.is_empty():
		SaveFile.write(medals_path, {"earned": have + fresh})
	return fresh


func settings() -> Dictionary:
	return SaveFile.read(settings_path)


func set_setting(key: String, value: Variant) -> void:
	var s := settings()
	s[key] = value
	SaveFile.write(settings_path, s)
