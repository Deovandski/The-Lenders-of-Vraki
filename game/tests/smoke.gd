extends "res://tests/shots.gd"
## Opens every screen without taking pictures, with the autoloads running, and
## checks the clock. A script error in any screen shows up in the output.
##   godot --headless --path game res://tests/smoke.tscn


func _ready() -> void:
	_dir = ""
	await super()


func _after() -> void:
	# A list, because a function made here only gets a copy of a number.
	var bad: Array[String] = []
	var check := func(good: bool, what: String) -> void:
		print("  ok  " if good else "  FAIL  ", what)
		if not good:
			bad.append(what)
	Game.close()
	check.call(_main.screen is TitleScreen, "closing a game goes back to the title")
	await _new_house(check)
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
	print("SMOKE OK" if bad.is_empty() else "SMOKE FAILED (%d)" % bad.size())


## Starting a house the way a player does: scroll, choose, scroll on, start.
func _new_house(check: Callable) -> void:
	var title: TitleScreen = _main.screen
	title._start()
	await _frames(5)
	var go: Button = title._foot.get_child(1)
	check.call(go.disabled, "a new house can't start before somebody stands behind it")
	title._scroll.scroll_vertical = 300
	await _frames(2)
	var choose := title._box.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == Words.say("Choose"))
	(choose[1] as Button).pressed.emit()
	await _frames(5)
	check.call(title._scroll.scroll_vertical == 300, "choosing a backer leaves the list where it was")
	title._scroll.scroll_vertical = 400
	await _frames(3)
	check.call(title._scroll.scroll_vertical == 400, "and the list still scrolls")
	go = title._foot.get_child(1)
	check.call(not go.disabled and title.get_global_rect().encloses(go.get_global_rect()), "the button that starts the game is in sight")
	go.pressed.emit()
	await _frames(2)
	check.call(Game.playing() and _main.screen is PlayScreen, "and it starts the game")
	Game.close()
	await _frames(2)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
