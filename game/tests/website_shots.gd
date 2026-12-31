extends "res://tests/shots.gd"
## The eight pictures of the game on the website's home page, always of the same
## house, so taking them again shows only what changed in the game.
## tools/screens.ts runs it and puts them in src/assets/screens/.

const SEED := 11


func _ready() -> void:
	_dir = OS.get_cmdline_user_args()[0]
	_tag = "site"
	Saves.folder = "user://shots"
	Saves.now_path = "user://shots_now.json"
	Saves.medals_path = "user://shots_medals.json"
	Saves.settings_path = "user://shots_settings.json"
	Saves.clear_now()
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	# Forty-one years of a house, up to a summer day.
	var g := House.new_game("The Lenders", "flatland-bandit-families", SEED)
	g.steward.on = true
	g.steward.leaning = "neutral"
	Check.play(g, VrakiDate.start_of(741) + 100, func(h: Dictionary) -> void:
		if int(h.day) % 30 == 0:
			Steward.work(h))
	g.steward.on = false
	for id: String in g.towns:
		g.towns[id].clerk = false
		Lending.set_terms(g, id, "shark" if "shark" in Lending.terms_allowed(g) else "neutral")
	Lending.set_terms(g, "flatland", "neutral")
	Sim.run(g, 47)
	Game.paused = true
	Game.open_save(g)
	Game.leave_guide()
	Game.set_paused(true)
	await _quiet()
	var play: PlayScreen = _main.screen
	play.show_tab("map")
	await _zoomed("map", func(map: MapView) -> void: map.look(Vector2(1620, 820), 0.1))
	play.map.show_overlay("factions")
	await _zoomed("factions", func(map: MapView) -> void: map.look(Vector2(1350, 900), 0.0))
	play.map.show_overlay("none")
	await _zoomed("town", func(map: MapView) -> void: map.enter("flatland"))
	await _late(play)
	for page: Array in [["forway", 9999], ["house", 0]]:
		play.show_tab(page[0])
		await _wait(2)
		(play._panel.get_node(page[0]) as ScrollContainer).scroll_vertical = page[1]
		await _shot(page[0])
	Check.play(Game.g, VrakiDate.start_of(745) - 1)
	Sim.step(Game.g)
	House.settle(Game.g, true)
	Game.council_began.emit()
	await _quiet()
	await _shot("council")
	Game.g.council = {}
	Game.g.over = "exile"
	Game.ended.emit()
	await _quiet()
	await _shot("over")
	Saves.clear_now()
	get_tree().quit()


## A late borrower's card, in the biggest town that has one.
func _late(play: PlayScreen) -> void:
	var towns: Array = Game.g.towns.keys()
	towns.sort_custom(func(a: String, b: String) -> bool: return Vraki.town(a).borrowers > Vraki.town(b).borrowers)
	for id: String in towns:
		var late := (Game.g.towns[id].shops as Array).find_custom(func(s: Dictionary) -> bool: return s.s == "late")
		if late < 0 or id == "flatland":
			continue
		play.show_town(id)
		play._pages.town.press(late)
		await _wait(70)
		for face: Face in play._pages.town.find_children("*", "Face", true, false):
			(play._panel.get_node("town") as ScrollContainer).ensure_control_visible(face.get_parent().get_parent().get_parent().get_parent())
		await _shot("late")
		print("late in ", id)
		return


## Until the short messages on top have faded.
func _quiet() -> void:
	await _wait(300)
