class_name Menus
extends RefCounted
## The small screens that open over the title or the game: the menu, saves,
## settings and achievements.


# ---------------------------------------------------------------- saves

static func saves(over: Node) -> Modal:
	var m := Modal.open(over, [], true)
	_fill_saves(m)
	return m


static func _fill_saves(m: Modal) -> void:
	Ui.empty(m.body)
	m.body.add_child(Ui.title("Saves"))
	if Game.playing() and Game.g.over == "":
		m.body.add_child(Ui.main_button("Save now", func() -> void:
			if Saves.save_as_new(Game.g):
				Sound.play("save")
				Toasts.say("Saved")
			_fill_saves(m)))
	m.body.add_child(Ui.button("Move a save to another device", func() -> void: carry(m)))
	var list := Saves.list()
	if list.is_empty():
		m.body.add_child(Ui.text("Nothing saved yet. The game saves itself at every council, and you can save as often as you like.", 14, Ui.DIM))
	for s: Dictionary in list:
		var open := Ui.button("Open", func() -> void:
			var g := Saves.open(s.file)
			if g.is_empty():
				Toasts.say("This save can't be opened", Ui.BAD)
				return
			m.close()
			Game.open_save(g))
		var gone := Ui.button("Delete", func() -> void:
			Modal.ask(m, "Delete this save?", "%s, %s. It can't be brought back." % [s.name, VrakiDate.words(int(s.day))], "Delete", func() -> void:
				Saves.remove(s.file)
				_fill_saves(m)))
		m.body.add_child(Ui.card([
			Ui.row([Ui.text(s.name, 16, Ui.INK_LIGHT, "bold"), Ui.label("by itself" if s.auto else "by you", 13, Ui.DIM)]),
			Ui.text("%s. %s generation, %s." % [VrakiDate.words(int(s.day)), VrakiDate.ordinal(int(s.generation)), Balls.words(float(s.money))], 14, Ui.DIM),
			Ui.row([open, gone])]))
	m.body.add_child(Ui.button("Close", func() -> void: m.close()))


## A save as text: there's no account and nothing is sent anywhere.
static func carry(over: Node) -> void:
	var box := TextEdit.new()
	box.custom_minimum_size.y = 120
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.placeholder_text = "Paste a save here"
	if Game.playing():
		box.text = SaveFile.to_text(Game.g)
	var m := Modal.open(over, [Ui.title("Move a save"), Ui.text("Copy this text to the other device and open it there. Nothing is sent anywhere by the game.", 14, Ui.DIM), box])
	if Game.playing():
		m.body.add_child(Ui.main_button("Copy", func() -> void:
			DisplayServer.clipboard_set(box.text)
			Toasts.say("Copied")))
	m.body.add_child(Ui.button("Open the text above", func() -> void:
		var g := SaveFile.from_text(box.text)
		if g.is_empty():
			Toasts.say("That isn't a save", Ui.BAD)
			return
		Saves.save_as_new(g)
		m.close()
		if over is Modal:
			over.close()
		Game.open_save(g)))
	m.body.add_child(Ui.button("Close", func() -> void: m.close()))


# ---------------------------------------------------------------- settings

static func settings(over: Node) -> Modal:
	var m := Modal.open(over, [])
	_fill_settings(m)
	return m


static func _fill_settings(m: Modal) -> void:
	Ui.empty(m.body)
	m.body.add_child(Ui.title("Settings"))
	m.body.add_child(Ui.text("Text size", 14, Ui.DIM))
	var sizes := Ui.row([], 6)
	for id: String in ScreenFit.TEXT_SIZES:
		var on: bool = ScreenFitter.text_size == id
		sizes.add_child(Ui.button(id.capitalize(), func() -> void:
			ScreenFitter.set_text_size(id)
			_fill_settings(m), Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	m.body.add_child(sizes)
	m.body.add_child(Ui.text("Sounds", 14, Ui.DIM))
	var loud := Ui.row([], 6)
	for id: String in Sound.data().volumes:
		var on: bool = Sound.volume() == id
		loud.add_child(Ui.button(id.capitalize(), func() -> void:
			Sound.set_volume(id)
			Sound.play("collect")
			_fill_settings(m), Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	m.body.add_child(loud)
	var dev: bool = Saves.settings().get("dev", false)
	m.body.add_child(Ui.button("Dev Mode: %s" % ("on" if dev else "off"), func() -> void:
		Saves.set_setting("dev", not dev)
		if dev:
			Game.speed = 1.0
		_fill_settings(m)
		Game.changed.emit()))
	if dev:
		m.body.add_child(Ui.text("Days a second. A normal game always runs at 1.", 13, Ui.DIM))
		var speeds := Ui.row([], 6)
		for n: float in [1.0, 10.0, 60.0, 365.0]:
			speeds.add_child(Ui.button(str(int(n)), func() -> void:
				Game.speed = n
				_fill_settings(m), Ui.GOLD if Game.speed == n else Ui.RAISED, Ui.INK if Game.speed == n else Ui.INK_LIGHT))
		m.body.add_child(speeds)
		m.body.add_child(Ui.button("Hear every sound", func() -> void: sounds(m)))
		if Game.playing():
			m.body.add_child(Ui.button("A Sapphire for every Pearl you have", func() -> void:
				Game.act(func() -> void: Game.g.money = float(Game.g.money) * 5000.0)))
	m.body.add_child(Ui.text("Version %s. The world comes from %s." % [ProjectSettings.get_setting("application/config/version"), "HusbandOutWorld and Vraki Atlas"], 13, Ui.DIM))
	m.body.add_child(Ui.button("Close", func() -> void: m.close()))


## Dev Mode's list: every sound, and when it plays.
static func sounds(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title("Sounds"), Ui.text("Press one to hear it, as loud as it is in the game.", 14, Ui.DIM)], true)
	for id: String in Sound.data().sounds:
		m.body.add_child(Ui.column([
			Ui.button(id.capitalize(), func() -> void: Sound.hear(id)),
			Ui.text(Sound.data().sounds[id]["for"], 13, Ui.DIM)], 2))
	m.body.add_child(Ui.button("Close", func() -> void: m.close()))
	return m


# ---------------------------------------------------------------- achievements

static func medals(over: Node) -> Modal:
	var have := Saves.medals()
	var m := Modal.open(over, [Ui.title("Achievements"), Ui.text("%d of %d, across every game on this device." % [have.size(), Achievements.all().size()], 14, Ui.DIM)], true)
	for a: Dictionary in Achievements.all():
		var got: bool = a.id in have
		m.body.add_child(Ui.card([Ui.text(a.name, 16, Ui.GOLD if got else Ui.DIM, "bold"), Ui.text(a.about, 14, Ui.INK_LIGHT if got else Ui.DIM)], Ui.RAISED if got else Ui.NIGHT))
	m.body.add_child(Ui.button("Close", func() -> void: m.close()))
	return m


# ---------------------------------------------------------------- the menu in the game

static func menu(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Game.g.name)])
	m.body.add_child(Ui.button("Saves", func() -> void: saves(over)))
	m.body.add_child(Ui.button("Settings", func() -> void: settings(over)))
	m.body.add_child(Ui.button("Achievements", func() -> void: medals(over)))
	m.body.add_child(Ui.button("Back to the title", func() -> void:
		m.close()
		Game.close()))
	m.body.add_child(Ui.main_button("Go on", func() -> void: m.close()))
	return m
