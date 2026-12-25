extends "res://tests/shots.gd"
## Opens every screen without taking pictures, with the autoloads running, and
## checks the clock. A script error in any screen shows up in the output.
##   godot --headless --path game res://tests/smoke.tscn


func _ready() -> void:
	_dir = ""
	await super()


func _after() -> void:
	var bad := 0
	var check := func(good: bool, what: String) -> void:
		print("  ok  " if good else "  FAIL  ", what)
		bad += 0 if good else 1
	Game.close()
	check.call(_main.screen is TitleScreen, "closing a game goes back to the title")
	var dev := DevMenu.open(_main.screen)
	for page: Callable in [DevMenu.endings, DevMenu.houses, DevMenu.questions]:
		page.call(dev)
	DevMenu.preview(dev, "exile")
	await get_tree().process_frame
	check.call(dev.find_children("*", "EndingScreen", true, false).size() == 1 and not Game.playing(), "Dev Mode's pages and an ending open from the title, without a house")
	dev.close()
	# Two days' real time away: only as far as the first council.
	var g := House.new_game("Away", "tolerideme-farm-villages", 4)
	Lending.lend_all(g, "tolerideme")
	g.saved_at = Time.get_unix_time_from_system() - 200000.0
	Game.paused = false
	Game.open_save(g, true)
	await get_tree().process_frame
	check.call(int(Game.g.day) == 1825 and not Game.g.council.is_empty(), "coming back after two days stops at the first council")
	check.call(float(Game.g.lifetime) > 100.0, "and the fair loans earned meanwhile")
	Game.act(func() -> void: House.settle(Game.g, true))
	Game.act(func() -> void: House.answer(Game.g, 0))
	Game.close_council()
	Game.speed = 100.0
	for i in 60:
		await get_tree().process_frame
	OS.delay_msec(120)
	await get_tree().process_frame
	await get_tree().process_frame
	check.call(int(Game.g.day) > 1825, "the clock goes on after it")
	Game.speed = 1.0
	Game.g.saved_at = Time.get_unix_time_from_system() + 5000.0
	var day := int(Game.g.day)
	Game.open_save(Game.g, true)
	check.call(int(Game.g.day) == day, "a device clock that went back does no harm")
	# A test house never touches the player's own, and says how it ended.
	Game.g.name = "Mine"
	var medals := Saves.medals().size()
	Game.try_out(TestHouses.build("rich"))
	Game.keep()
	await get_tree().process_frame
	check.call(Game.testing() and Saves.load_now().get("name", "") == "Mine", "a test house leaves the running game alone")
	Game.try_out(TestHouses.build("exile"))
	Game.speed = 1000.0
	OS.delay_msec(100)
	for i in 5:
		await get_tree().process_frame
	check.call(Game.g.over == "exile" and _main.screen.find_children("*", "EndingScreen", true, false).size() == 1, "and it plays up to its ending")
	check.call(Saves.medals().size() == medals and Saves.list().is_empty(), "without an achievement or a save")
	Game.close()
	Game.open_save(Saves.load_now())
	check.call(Game.g.name == "Mine" and not Game.testing(), "and the player's own opens again")
	Game.speed = 1.0
	Saves.save_as_new(Game.g)
	for i in 5:
		OS.delay_msec(3)
		Saves.save_as_new(Game.g, true)
	var list := Saves.list()
	check.call(list.filter(func(s: Dictionary) -> bool: return s.auto).size() == 3 and list.any(func(s: Dictionary) -> bool: return not s.auto), "three saves by itself are kept, and all of yours")
	for s: Dictionary in list:
		Saves.remove(s.file)
	for b: Vector2 in [Vector2(390, 844), Vector2(1179, 2556), Vector2(844, 390), Vector2(1280, 800), Vector2(1920, 1080), Vector2(320, 480)]:
		var c := ScreenFit.content_size(b)
		check.call(c.x >= (719 if b.x > b.y else 359) and c.y >= 399, "%s shows %s" % [b, c])
	# Sounds: what happens by itself is heard, and a button only when nothing else is.
	check.call(["council", "back", "letter", "page"].all(func(id: String) -> bool: return Sounds._last.has(id)), "the council, the letters and coming back were heard")
	await get_tree().process_frame
	Sounds._last.clear()
	Game.paused = true
	Game.g.stats.raids = int(Game.g.stats.get("raids", 0)) + 1
	Game.day_passed.emit()
	Sound.play("tap")
	await get_tree().process_frame
	await get_tree().process_frame
	check.call(Sounds._last.has("raid") and not Sounds._last.has("tap"), "a raid is heard, over the tap of a button")
	var before: String = Sound.volume()
	Sound.set_volume("off")
	check.call(AudioServer.is_bus_mute(AudioServer.get_bus_index(Sound.BUS)) and Sound.volume() == "off", "sounds can be turned off, and it's remembered")
	Sound.set_volume(before)
	check.call(not AudioServer.is_bus_mute(AudioServer.get_bus_index(Sound.BUS)), "and on again")
	print("SMOKE OK" if bad == 0 else "SMOKE FAILED (%d)" % bad)
