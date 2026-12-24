extends Check
## Saves: what's written is what's read, nonsense is refused, and the numbers
## are always readable.


func _init() -> void:
	var g := House.new_game("Test \"quoted\"", "sundeaths-pharaoh", 9)
	g.steward.on = true
	Check.play(g, 3000, func(h: Dictionary) -> void:
		if int(h.day) % 30 == 0:
			Steward.work(h))
	var path := "user://test_save.json"
	ok(SaveFile.write(path, g), "a game is written")
	var back := SaveFile.checked(SaveFile.read(path))
	ok(JSON.stringify(back, "", true, true) == JSON.stringify(JSON.parse_string(JSON.stringify(g, "", true, true)), "", true, true), "and read back the same")
	# The two go on alike: nothing that matters lives outside the save.
	Mods.dirty()
	var here := g.duplicate(true)
	Sim.run(here, 200)
	Mods.dirty()
	Sim.run(back, 200)
	ok(absf(float(here.money) - float(back.money)) < 0.01 and int(here.rng) == int(back.rng), "the read game plays on exactly like the first")
	var text := SaveFile.to_text(g)
	var moved := SaveFile.from_text("  " + text + "\n")
	ok(not moved.is_empty() and moved.name == g.name and int(moved.day) == int(g.day), "a save travels as text (%d letters)" % text.length())
	for junk in ["", "hello", "VRAKI1:", "VRAKI1:AAAA", text.left(200)]:
		ok(SaveFile.from_text(junk).is_empty(), "'%s' isn't a save" % junk.left(12))
	ok(SaveFile.checked({"version": 99}).is_empty() and SaveFile.checked({}).is_empty(), "a save from a newer game isn't opened")
	back.towns["a-town-that-was-removed"] = (back.towns.values()[0] as Dictionary).duplicate(true)
	ok(not SaveFile.checked(back).towns.has("a-town-that-was-removed"), "a town the map lost is closed, and the save still opens")
	DirAccess.remove_absolute(path)
	_version_1()
	_numbers()
	done("SAVES")


## save_v1.txt was made by the game as it was before version 2, with a steward
## and a warning waiting.
func _version_1() -> void:
	var g := SaveFile.from_text(FileAccess.get_file_as_string("res://tests/save_v1.txt"))
	ok(not g.is_empty() and int(g.version) == SaveFile.VERSION, "a save of version 1 opens")
	var old: Dictionary = g.news[0]
	ok(old.has("t") and News.words(old) == old.t and not g.steward.report.is_empty() and News.steward_words(g.steward.report[-1]) != "", "its book still reads as it was written: %s" % News.words(old))
	ok(News.warning(g.notices[0])[0] == "One signature left", "and so does its warning")
	g.notices.clear()
	Check.play(g, int(g.day) + 800)
	ok((g.news as Array).any(func(n: Dictionary) -> bool: return n.has("id")) and g.news.all(func(n: Dictionary) -> bool: return News.words(n) != ""), "and it goes on, with new lines after the old ones")


func _numbers() -> void:
	ok([Balls.words(1), Balls.words(120), Balls.words(700), Balls.words(5000), Balls.words(1e9)] == ["1 Pearl", "2.4 Amethysts", "14 Amethysts", "10 Aquamarines", "200K Sapphires"], "money in balls %s" % [[Balls.words(1), Balls.words(120), Balls.words(700), Balls.words(5000), Balls.words(1e9)]])
	var long: Array = []
	for i in 160:
		var n := pow(1.33, i)
		if Balls.number(n).length() > 6:
			long.append(Balls.number(n))
	ok(long.is_empty(), "never more than six characters %s" % [long])
