extends Node
## The world map from afar to inside a town, with a mouse and the buttons, the
## way a player goes. It never touches a real save.
##   godot --headless --path game res://tests/map.tscn --fixed-fps 60

var _bad: Array[String] = []
var _screen: PlayScreen
var _map: MapView


func _ready() -> void:
	Saves.folder = "user://map"
	Saves.now_path = "user://map_now.json"
	Saves.medals_path = "user://map_medals.json"
	Saves.settings_path = "user://map_settings.json"
	Saves.clear_now()
	Saves.set_setting("focus", true)
	Game.start("Map", "flatland-bandit-families")
	Game.leave_guide()   # guide.gd is the one that looks at it
	Game.set_paused(true)
	Game.g.money = 1.0e6
	var home: String = Game.g.towns.keys()[0]
	_screen = PlayScreen.new()
	add_child(_screen)
	_map = _screen.map
	await _frames(30)
	_check(_map._open(home), "a new house starts inside its first town")
	await _shops(home)
	await _in_and_out(home)
	await _wheel()
	await _away()
	await _lodgers()
	await _bare()
	_focus()
	_phone(home)
	await _in_sight(home)
	_name_whole(home)
	Saves.clear_now()
	print("MAP OK" if _bad.is_empty() else "MAP FAILED (%d)" % _bad.size())
	get_tree().quit(0 if _bad.is_empty() else 1)


## Lending and collecting by pressing a shop in the town.
func _shops(home: String) -> void:
	var shops: Array = Game.g.towns[home].shops
	await _press_shop(home)
	_check(shops[0].s == "out", "pressing a shop on the map lends to it")
	shops[0].merge({"s": "ready", "o": 50.0}, true)
	_map._pops.clear()
	await _press_shop(home)
	_check(shops[0].s != "ready" and _map._pops.size() == 1, "and collects what's ready, with the number over its roof")
	shops[0].merge({"s": "late", "o": 50.0, "l": int(Game.g.day), "k": 0.0}, true)
	await _press_shop(home)
	_check(_screen.tab == "town" and _screen._pages.town.shop() == 0, "a late one opens on the town's page")
	await _frames(60)
	_check(Rect2(Vector2.ZERO, _map.size).has_point(_map.to_screen(_map._towns.spot(home, 1))), "and stays in sight beside it")
	await _press_shop(home)
	_check(_screen._pages.town.shop() == -1, "and closes again")


func _in_and_out(home: String) -> void:
	for i in 12:
		_map.step(false)
	await _frames(90)
	_check(is_equal_approx(_map._k, _map.least_zoom()) and _map._towns.order().is_empty(), "all the way out is the world map, with nothing but pins")
	var steps := 0
	var pictures := false
	_map.go_to(home)
	while not _map._open(home) and steps < 10:
		_map.step(true)
		steps += 1
		await _frames(60)
		pictures = pictures or (_map._towns.seen(home) > 0.5 and not _map._open(home))
	_check(steps <= 5 and pictures, "%d presses of + lead into the town, past its picture" % steps)
	_map.fly_to("sandwich")
	await _frames(90)
	_check(_map._open("sandwich") or not Game.g.towns.has("sandwich"), "it flies over the world into another town")
	_check(_map._towns._shown.size() < 25, "without fetching everything on the way")


## The wheel, over a village that isn't in the middle.
func _wheel() -> void:
	_map.look(Vector2(1622, 876) + Vector2(120, 40), 1.0)
	for i in 40:
		var spot := _map.to_screen(Vector2(1622, 876))
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_WHEEL_UP
		e.pressed = true
		e.position = spot + _map.global_position
		get_viewport().push_input(e, true)
		await _frames(1)
	await _frames(20)
	_check(_map._open("fork-point"), "the wheel goes into the village under it")


## Dragged away from every town, it goes back up until the map is sharp.
func _away() -> void:
	_map.look(Vector2(700, 700), _map._k)
	await _frames(120)
	_check(_map._k <= MapView.NEAREST_ZOOM * 1.05, "away from the towns it comes back up")


## A village inside a city's picture (Bahyum's) has its own shops there, and the
## picture is shown once.
func _lodgers() -> void:
	for id: String in _map._towns._views:
		var city: String = _map._towns.whose(id)
		if city == id or not Vraki.town(id).lends:
			continue
		if not Game.g.towns.has(id):
			Lending.open_office(Game.g, id)
		_map.enter(id)
		await _frames(30)
		_check(_map._open(id) and _map._towns._shown.has(city) and not _map._towns._shown.has(id), "%s opens in the picture of %s" % [id, city])
		_check(_map._nearest_town(_map._at, 50.0) == id, "and + goes into it, not into the city")
		var shops: Array = Game.g.towns[id].shops
		await _press_shop(id)
		_check(shops[0].s == "out", "and its shops can be pressed")


## A town whose picture is missing can still be used.
func _bare() -> void:
	var t: Dictionary = Vraki.town("fork-point")
	_map._towns._views["fork-point"] = TownLayer._bare(t)
	_map.enter("fork-point")
	_check(_map._open("fork-point"), "a town with no picture opens too")


## The shadow lies over the pictures and under the game's own things. It's on
## until somebody turns it off in Settings, and the device remembers.
func _focus() -> void:
	var shadow := _map._shadow
	_check(MapView.focused() and shadow.is_visible_in_tree() and shadow.modulate.a > 0.0, "the focus shadow is on by itself")
	_check(shadow.get_index() > _map._towns.get_index() and shadow.get_index() < _map._zones.get_index() and _map._ground.get_index() < _map._pins.get_index(), "over the pictures, under the colours and the pins")
	for on: bool in [false, true]:
		var settings := Menus.settings(_screen)
		var words := Words.say("Focus shadow on the map: off") if on else Words.say("Focus shadow on the map: on")
		for b: Button in settings.body.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == words):
			b.pressed.emit()
		_check(shadow.visible == on and MapView.focused() == on, "Settings turns it %s" % ("on" if on else "off"))
		settings.close()


func _phone(home: String) -> void:
	_screen.size = Vector2(360, 780)
	_screen._fit()
	_screen.show_town(home)
	_check(_screen.map.size.y > 250.0 and _screen._panel.position.y >= _screen.map.position.y + _screen.map.size.y - 1.0, "on a phone the town is above its page")
	_screen.show_tab("map")
	_check(_screen.map.size.y > 600.0 and not _screen._panel.visible, "and the map has the screen to itself")


## On a phone, going into a town shows a young office there and its first shops,
## and so does its page, which leaves less room for the map. A few towns are too
## wide for that (Cruro), and which ones follows the Atlas.
func _in_sight(home: String) -> void:
	var cut := {"map": [], "town": []}
	var all := 0
	for id: String in Vraki.towns():
		if not Vraki.town(id).lends:
			continue
		all += 1
		Lending.new_office(Game.g, id)
		_screen.show_tab("map")
		_screen._pages.town.show_town(id)
		_map._flight = {}
		_map.look(Vector2(2000, 1000), 0.3)
		_map.enter(id)
		await _frames(2)
		for tab: String in cut:
			_screen._buttons[tab].pressed.emit()
			if not _map._flight.is_empty():
				_map._flight.t = 1000.0
				_map._fly_on(0.0)
			var stands := range((Game.g.towns[id].shops as Array).size() + 1)
			if not _map._open(id) or not stands.all(func(i: int) -> bool: return Rect2(Vector2.ZERO, _map.size).grow(-8.0).has_point(_map.to_screen(_map._towns.spot(id, i)))):
				cut[tab].append(id)
	for tab: String in cut:
		_check(not home in cut[tab] and (cut[tab] as Array).size() * 10 <= all, "a phone shows the office and the first shops of a town (%s), but for %s" % [tab, cut[tab]])


## By the side of the screen, a town's name moves over to stay whole, its
## weather sign too. It goes out of sight with its office.
func _name_whole(home: String) -> void:
	for weather: bool in [false, true]:
		var sign_ := 24.0 if weather else 0.0
		var box := func(x: float) -> Rect2: return _map._plate_box(Vector2(x, 300.0), home, weather).grow_individual(sign_, 0, 0, 0)
		_check(box.call(_map.size.x - 8.0).end.x <= _map.size.x and box.call(24.0 + sign_).position.x >= 0.0, "a name by the side of the screen is whole")
		_check(box.call(-200.0).end.x < 0.0 and box.call(_map.size.x + 200.0).position.x > _map.size.x, "and leaves with its office")
	_check(is_equal_approx(_map._plate_box(Vector2(180.0, 300.0), home, true).get_center().x, 180.0), "and is over the middle of it elsewhere")


## The first shop, wherever it is by now: the map gets shorter on a phone when
## the town's page opens.
func _press_shop(town: String) -> void:
	await _press(_map.to_screen(_map._towns.spot(town, 1)) - Vector2(0, 8))


func _press(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at + _map.global_position
		get_viewport().push_input(e, true)
	await _frames(3)


func _check(good: bool, what: String) -> void:
	print("  ok  " if good else "  FAIL  ", what)
	if not good:
		_bad.append(what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
