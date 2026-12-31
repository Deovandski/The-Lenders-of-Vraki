extends Node
## Follows the guide the way a player does, with the autoloads running: does
## what it asks where its ring points, closes it with the X, and opens it again
## from the menu. test_tutorial.gd plays the quests themselves.
##   godot --headless --path game res://tests/guide.tscn --fixed-fps 60
## With a folder after --, it takes a picture of every quest (see shots.gd):
##   xvfb-run -s "-screen 0 1600x1600x24" godot --path game res://tests/guide.tscn --resolution 720x1280 --fixed-fps 60 -- /tmp/shots phone ar

var _bad := 0
var _dir := ""
var _tag := "phone"
var _main: Control


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_dir = args[0]
	if args.size() > 1:
		_tag = args[1]
	Saves.folder = "user://guide_test"
	Saves.now_path = "user://guide_test_now.json"
	Saves.medals_path = "user://guide_test_medals.json"
	Saves.settings_path = "user://guide_test_settings.json"
	_clean()
	if args.size() > 2:
		await Language.choose(args[2])
		_made_up(args[2])
	if args.size() > 3:
		ScreenFitter.set_text_size(args[3])
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	await _through()
	await _closed()
	await _again()
	await _broke()
	_clean()
	print("GUIDE OK" if _bad == 0 else "GUIDE FAILED (%d)" % _bad)
	get_tree().quit(1 if _bad > 0 else 0)


func _clean() -> void:
	for path: String in [Saves.now_path, Saves.medals_path, Saves.settings_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _check(good: bool, what: String) -> void:
	print("  ok  " if good else "  FAIL  ", what)
	_bad += 0 if good else 1


## Frames nobody sees aren't drawn, as in shots.gd: it needs --fixed-fps 60, and
## has to go if the game ever gets GPU particles.
func _frames(n := 6) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _guide() -> Guide:
	return _main.screen._guide


func _shot(name_: String) -> void:
	await _frames(30)
	if _dir == "":
		return
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s-guide-%s.png" % [_dir, _tag, name_])


## The ring is there, on the screen, and doesn't lie on the card.
func _points(what: String) -> void:
	var at := _guide().spot()
	_check(at.size != Vector2.ZERO and _main.get_global_rect().encloses(at) and not at.intersects(_guide()._card.get_global_rect()), "%s: the ring is around it %s" % [what, at])


## Lets days pass by the rules, as the clock would.
func _days(n: int) -> void:
	for i in n:
		Sim.step(Game.g)
	Game.day_passed.emit()
	await _frames()


func _through() -> void:
	Game.start("Guided", "flatland-bandit-families")
	Game.g.rng = 5
	# The town's picture comes in a moment later.
	await _frames(60)
	var s: PlayScreen = _main.screen
	var g := Game.g
	_check(_guide()._id == "lend" and _guide()._card.visible and Game.paused, "a new house opens with the first quest, and the clock waits")
	_points("lend")
	await _shot("1-lend")
	s._press_shop("flatland", 0)
	await _frames()
	_check(_guide()._id == "clock", "a loan, and then the clock")
	_points("clock")
	await _shot("2-clock")
	s._pause.pressed.emit()
	await _days(3)
	_check(not Game.paused and _guide()._id == "collect", "the clock runs, and now it's waiting")
	Game.set_paused(true)
	await _shot("3-collect")
	g.towns.flatland.shops[0].merge({"s": "ready", "o": 400.0, "d": Lending.NEVER}, true)
	Game.changed.emit()
	await _frames()
	_points("collect")
	await _shot("3-collect-ready")
	g.towns.flatland.shops[1].merge({"s": "late", "t": "neutral", "r": 0.03, "p": 100.0, "o": 240.0, "b": 0, "l": g.day, "k": 0.0, "x": 0, "d": int(g.day) + 90}, true)
	Game.changed.emit()
	await _frames()
	_check(_guide()._id == "late", "somebody who doesn't pay comes first")
	_points("late")
	await _shot("4-late")
	_guide().show_me()
	await _frames(50)
	_check(s.tab == "town" and s._pages.town.shop() == 1, "Show me opens what can be done about it")
	await _shot("4-late-shown")
	Game.act(func() -> void: Lending.forgive(g, "flatland", 1))
	s._press_shop("flatland", 0)
	await _frames()
	_check(_guide()._id == "terms", "then the terms")
	s.show_tab("house")
	await _frames()
	_points("terms, from another page")
	await _shot("5-terms-elsewhere")
	_guide().show_me()
	await _frames(12)
	_points("terms")
	await _shot("5-terms")
	(s._pages.town.spots.terms.find_children("*", "Act", true, false)[1] as Act).pressed.emit()
	await _frames()
	_check(_guide()._id == "bigger" and _guide().spot().size == Vector2.ZERO, "then the office, with no ring until it can be paid for")
	await _shot("6-bigger")
	g.money = Lending.level_cost(g, "flatland") + Forway.due(g) + 1.0
	Game.changed.emit()
	_guide().show_me()
	await _frames(12)
	_points("bigger")
	(s._pages.town.spots.bigger as Act).pressed.emit()
	await _frames()
	_check(_guide()._id == "steward", "then the steward")
	await _shot("7-steward")
	g.money = Tutorial.steward_price(g) + Forway.due(g) + 1.0
	Game.changed.emit()
	_guide().show_me()
	await _frames(12)
	_points("steward")
	await _shot("7-steward-ready")
	(s._pages.town.spots.steward as Act).pressed.emit()
	await _frames()
	var hire: Array = get_tree().current_scene.find_children("*", "Act", true, false).filter(func(a: Act) -> bool: return a.tooltip_text == Words.say("Hire") and not a.disabled)
	hire[0].pressed.emit()
	await _frames()
	_check(_guide()._id == "idle", "then nothing at all")
	await _days(20)
	await _shot("8-idle")
	GuideList.open(s)
	await _shot("list")
	_modals()[0].close()
	await _frames()
	await _days(45)
	var letters := _modals()
	_check(letters.size() == 1 and not _guide()._card.visible, "and the letter that ends it")
	await _shot("9-goodbye")
	await _days(5)
	_check(_modals().size() == 1, "which comes once")
	letters[0].find_children("*", "Button", true, false)[-1].pressed.emit()
	await _frames()
	_check(_modals().is_empty() and not Tutorial.on(Game.g) and Saves.settings().guide == "seen", "and then it's over")
	Game.close()
	await _frames()


func _modals() -> Array:
	return get_tree().current_scene.find_children("*", "Modal", true, false).filter(func(m: Modal) -> bool: return not m.is_queued_for_deletion())


func _button(sign_: String) -> Button:
	return _guide()._card.find_children("*", "Glyph", true, false).filter(func(g: Glyph) -> bool: return g.id == sign_ and g.get_parent() is Button and not g.get_parent() is Chip)[0].get_parent()


func _closed() -> void:
	Game.start("Second", "flatland-bandit-families")
	await _frames()
	_check(not Tutorial.on(Game.g) and not Game.paused and not _guide()._card.visible, "the next house starts without it, and the clock runs")
	Saves.set_setting("guide", "")
	Game.start("Third", "tolerideme-farm-villages")
	await _frames()
	var s: PlayScreen = _main.screen
	var before := s.map.size.y
	_button("close").pressed.emit()
	await _frames()
	_check(not Tutorial.on(Game.g) and not Game.paused and _modals().is_empty(), "the X closes it at once, and the clock runs")
	_check(not _guide()._card.visible and (s._wide or s.map.size.y > before) and Saves.settings().guide == "seen", "the map has its room back, and it stays closed")
	await _shot("closed")


func _again() -> void:
	Game.set_paused(true)
	GuideList.open(_main.screen)
	await _shot("list-off")
	(_modals()[0].find_children("*", "Button", true, false)[-1] as Button).pressed.emit()
	await _frames()
	_check(Tutorial.on(Game.g) and _guide()._id == "lend" and _modals().is_empty(), "the menu's list starts it again")
	Game.try_out(TestHouses.build("guide"))
	Saves.set_setting("guide", "")
	await _frames()
	_check(_guide()._id == "lend" and Game.paused, "Dev Mode has a house with it")
	Game.leave_guide()
	_check(Saves.settings().guide == "", "where closing it isn't remembered")
	Game.close()
	await _frames()


## Nothing in the chest and nobody who owes: the ring goes to the button that opens who lends to the house.
func _broke() -> void:
	Game.try_out(TestHouses.build("broke"))
	await _frames(60)
	var s: PlayScreen = _main.screen
	_check(_guide()._id == "broke", "with nothing to lend the guide says so")
	_guide().show_me()
	await _frames(12)
	_points("broke")
	(s._pages.town.spots.broke as Act).pressed.emit()
	await _frames()
	_check(_modals().size() == 1, "and the button opens who lends to the house")
	var borrow: Array = _modals()[0].find_children("*", "Act", true, false)
	borrow[0].pressed.emit()
	await _frames()
	_modals()[0].close()
	await _frames()
	_check(float(Game.g.forway.loan) > 0.0 and _guide()._id == "lend", "and after borrowing the guide goes on")
	Game.leave_guide()
	Game.close()
	await _frames()


func _made_up(id: String) -> void:
	var text := FileAccess.get_file_as_string("res://build/pseudo-%s.json" % id)
	if text == "":
		return
	var t := Translation.new()
	t.locale = str(Words.about(id).locale)
	t.plural_rules_override = str(Words.about(id).plural)
	for item: Dictionary in JSON.parse_string(text).items:
		if item.many != "":
			t.add_plural_message(item.en, PackedStringArray(item.t))
		else:
			t.add_message(item.en, item.t[0])
	Words.show_translation(t)
