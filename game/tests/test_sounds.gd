extends Check
## Every sound has its file and its settings, every script asks for one that
## exists, and every one is used.


func _init() -> void:
	var known: Dictionary = Sound.data().sounds
	var asked := {}
	var look := RegEx.create_from_string("(?:Sound\\.play|[^.\\w]play|Sound\\.hear)\\(([^\\n]*)")
	var words := RegEx.create_from_string("\"([a-z_]+)\"")
	for f in _scripts("res://scripts"):
		for line in look.search_all(FileAccess.get_file_as_string(f)):
			for w in words.search_all(line.get_string(1)):
				asked[w.get_string(1)] = f.get_file()
	# These are heard by comparing one day with the next (autoload/sounds.gd).
	for id: String in ["battalion", "signature", "raid", "question", "rival", "late", "ready"]:
		asked[id] = "sounds.gd"
	for id: String in asked:
		ok(known.has(id), "%s (%s) is in sounds.json" % [id, asked[id]])
	for id: String in known:
		var s: Dictionary = known[id]
		var stream := load(Sound.path(id)) as AudioStreamOggVorbis
		ok(stream != null and stream.get_length() > 0.03 and stream.get_length() < 8.0 and not stream.loop, "%s has a file, and it ends" % id)
		ok(asked.has(id), "%s is played somewhere" % id)
		ok(float(s.level) > 0.0 and float(s.level) <= 1.0 and float(s.vary) < 0.2 and float(s.gap) >= 0.0 and str(s["for"]) != "", "%s has sensible settings" % id)
	for f in ResourceLoader.list_directory("res://assets/sfx"):
		ok(known.has(f.get_basename()), "%s is in sounds.json" % f)
	ok(AudioServer.get_bus_index(Sound.BUS) > 0 and AudioServer.get_bus_index("Music") > 0, "the buses are there from the start")
	ok(Sound.data().volumes.has("off") and float(Sound.data().volumes.off) == 0.0 and Sound.data().volumes.has("normal"), "sounds can be turned off")
	done("SOUNDS")


func _scripts(folder: String) -> Array:
	var out: Array = []
	for d in DirAccess.get_directories_at(folder):
		out += _scripts(folder + "/" + d)
	for f in DirAccess.get_files_at(folder):
		if f.ends_with(".gd"):
			out.append(folder + "/" + f)
	return out
