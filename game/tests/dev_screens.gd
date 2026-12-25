extends Node
## Uses Dev Mode the way a player does, with the autoloads running: opens it
## from Settings, scrolls, and presses its buttons. test_dev.gd plays the test
## houses themselves.
##   godot --headless --path game res://tests/dev_screens.tscn

var _bad := 0
var _main: Control


func _ready() -> void:
	Saves.folder = "user://dev_test"
	Saves.now_path = "user://dev_test_now.json"
	Saves.medals_path = "user://dev_test_medals.json"
	Saves.settings_path = "user://dev_test_settings.json"
	Saves.clear_now()
	for s: Dictionary in Saves.list():
		Saves.remove(s.file)
	Saves.set_setting("dev", true)
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _from_the_title()
	await _every_ending()
	await _own_house()
	for path: String in [Saves.now_path, Saves.medals_path, Saves.settings_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	print("DEV SCREENS OK" if _bad == 0 else "DEV SCREENS FAILED (%d)" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _check(good: bool, what: String) -> void:
	print("  ok  " if good else "  FAIL  ", what)
	_bad += 0 if good else 1


func _frames(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _button(where: Node, words: String, nth := 0) -> Button:
	return where.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == words)[nth]


## The page that was opened last.
func _page() -> Modal:
	return _main.screen.find_children("*", "Modal", true, false)[-1]


func _endings() -> Array:
	return _main.screen.find_children("*", "EndingScreen", true, false)


## Settings, Dev Mode, and one of its pages.
func _go_to(page: String) -> void:
	Menus.settings(_main.screen)
	await _frames()
	for words: String in ["Open Dev Mode", page]:
		_button(_page(), words).pressed.emit()
		await _frames()


func _from_the_title() -> void:
	for page: String in ["Endings and game overs", "Every question", "Hear every sound", "Ready-made houses"]:
		await _go_to(page)
		var scroll: ScrollContainer = _page().find_children("*", "ScrollContainer", true, false)[0]
		var last := _button(_page(), "Close")
		scroll.scroll_vertical = 99999
		await _frames()
		_check(_page().get_global_rect().encloses(last.get_global_rect()) and scroll.get_global_rect().grow(1.0).encloses(last.get_global_rect()), "%s: the last button can be reached" % page)
		Game.opened.emit()
		await _frames()


func _every_ending() -> void:
	var ids: Array = Db.data("endings").endings.map(func(e: Dictionary) -> String: return e.id) + Db.data("endings").game_overs.keys()
	for i in ids.size():
		await _go_to("Endings and game overs")
		_button(_page(), "See it", i).pressed.emit()
		await _frames()
		var seen := _endings().size() == 1 and not Game.playing()
		_button(_endings()[0], "Close").pressed.emit()
		await _frames()
		seen = seen and _endings().is_empty()
		_button(_page(), "10 days before", i).pressed.emit()
		await _frames()
		_check(seen and Game.testing(), "%s: shown, closed, and its house opened" % ids[i])
		Game.speed = 1000.0
		OS.delay_msec(60)
		await _frames()
		await _hold_council()
		_check((Game.g.ending if Game.g.over == "" else Game.g.over) == ids[i] and _endings().size() == 1, "%s: played up to its screen" % ids[i])
		_button(_endings()[0], "Back to the title").pressed.emit()
		await _frames()
	_check(Saves.load_now().is_empty() and Saves.list().is_empty() and Saves.medals().is_empty(), "no test house was kept, saved or given an achievement")


## By the council's own buttons where there's one of a kind.
func _hold_council() -> void:
	for turn in 6:
		if Game.g.over != "" or Game.g.ending != "":
			break
		if not (Game.g.notices as Array).is_empty():
			Game.dismiss_notice()
		elif (Game.g.council as Dictionary).is_empty():
			break
		elif not Game.g.council.settled:
			Game.act(func() -> void: House.settle(Game.g, true))
		elif not Game.g.council.answered:
			Game.act(func() -> void: House.answer(Game.g, 0))
		elif Game.g.council.heir:
			Game.act(func() -> void: House.succeed(Game.g, Backers.offers(Game.g, VrakiDate.year(int(Game.g.day)), 2)[0].id, ""))
		else:
			_button(_main.screen, "Read how it ended").pressed.emit()
		await _frames()
	await _frames()


func _own_house() -> void:
	Game.speed = 1.0
	Game.start("Mine", "flatland-bandit-families")
	Game.g.money = 12345.0
	await _frames()
	var medals := Saves.medals()
	for page: Array in [["Endings and game overs", "Take a copy of this house to 1390"], ["Ready-made houses", "Rich, in 1039"], ["Every question", "Answer it in a test house"]]:
		await _go_to(page[0])
		_button(_page(), page[1]).pressed.emit()
		await _frames()
		_check(Game.testing(), "%s opens a test house" % page[1])
	_check(not (Game.g.council as Dictionary).is_empty() and not _main.screen.find_children("*", "CouncilScreen", true, false).is_empty(), "with the question's council on")
	Game.close()
	await _frames()
	_check(Saves.load_now().get("name", "") == "Mine" and float(Saves.load_now().money) == 12345.0, "the player's own house is as it was left")
	_check(Saves.medals() == medals and Saves.list().is_empty(), "with no achievement and no save from the tests")
	Game.open_save(Saves.load_now())
	await _frames()
	_check(not Game.testing(), "and it opens as a real one")
	Game.close()
	await _frames()
