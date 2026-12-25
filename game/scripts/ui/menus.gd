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
	m.body.add_child(Ui.title(Words.say("Saves")))
	if Game.playing() and Game.g.over == "":
		m.body.add_child(Ui.main_button(Words.say("Save now"), func() -> void:
			if Saves.save_as_new(Game.g):
				Sound.play("save")
				Toasts.say(Words.say("Saved"))
			_fill_saves(m)))
	m.body.add_child(Ui.button(Words.say("Move a save to another device"), func() -> void: carry(m)))
	var list := Saves.list()
	if list.is_empty():
		m.body.add_child(Ui.text(Words.say("Nothing saved yet. The game saves itself at every council, and you can save as often as you like."), 14, Ui.DIM))
	for s: Dictionary in list:
		# i18n: A button: opens this save
		var open := Ui.button(Words.say("Open"), func() -> void:
			var g := Saves.open(s.file)
			if g.is_empty():
				Toasts.say(Words.say("This save can't be opened"), Ui.BAD)
				return
			m.close()
			Game.open_save(g))
		var gone := Ui.button(Words.say("Delete"), func() -> void:
			Modal.ask(m, Words.say("Delete this save?"), Words.say("{house}, {date}. It can't be brought back.", {"house": s.name, "date": VrakiDate.words(int(s.day))}), Words.say("Delete"), func() -> void:
				Saves.remove(s.file)
				_fill_saves(m)))
		m.body.add_child(Ui.card([
			# i18n: Who saved it: the game by itself, or the player
			Ui.row([Ui.text(s.name, 16, Ui.INK_LIGHT, "bold"), Ui.label(Words.say("by itself") if s.auto else Words.say("by you"), 13, Ui.DIM)]),
			# i18n: {n} is the plain number, for languages that don't say "3rd"
			Ui.text(Words.say("{date}. {nth} generation, {money}.", {"date": VrakiDate.words(int(s.day)), "nth": VrakiDate.ordinal(int(s.generation)), "n": int(s.generation), "money": Balls.words(float(s.money))}), 14, Ui.DIM),
			Ui.row([open, gone])]))
	m.body.add_child(Ui.button(Words.say("Close"), func() -> void: m.close()))


## A save as text: there's no account and nothing is sent anywhere.
static func carry(over: Node) -> void:
	var box := TextEdit.new()
	box.custom_minimum_size.y = 120
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.placeholder_text = Words.say("Paste a save here")
	if Game.playing():
		box.text = SaveFile.to_text(Game.g)
	var m := Modal.open(over, [Ui.title(Words.say("Move a save")), Ui.text(Words.say("Copy this text to the other device and open it there. Nothing is sent anywhere by the game."), 14, Ui.DIM), box])
	if Game.playing():
		m.body.add_child(Ui.main_button(Words.say("Copy"), func() -> void:
			DisplayServer.clipboard_set(box.text)
			Toasts.say(Words.say("Copied"))))
	m.body.add_child(Ui.button(Words.say("Open the text above"), func() -> void:
		var g := SaveFile.from_text(box.text)
		if g.is_empty():
			Toasts.say(Words.say("That isn't a save"), Ui.BAD)
			return
		Saves.save_as_new(g)
		m.close()
		if over is Modal:
			over.close()
		Game.open_save(g)))
	m.body.add_child(Ui.button(Words.say("Close"), func() -> void: m.close()))


# ---------------------------------------------------------------- settings

static func settings(over: Node) -> Modal:
	var m := Modal.open(over, [])
	_fill_settings(m)
	return m


static func _fill_settings(m: Modal) -> void:
	Ui.empty(m.body)
	m.body.add_child(Ui.title(Words.say("Settings")))
	_languages(m)
	m.body.add_child(Ui.text(Words.say("Text size"), 14, Ui.DIM))
	var sizes := Ui.row([], 6)
	# i18n: The choices for the size of the letters
	var size_names := {"normal": Words.say("Normal"), "large": Words.say("Large"), "larger": Words.say("Larger")}
	for id: String in ScreenFit.TEXT_SIZES:
		var on: bool = ScreenFitter.text_size == id
		sizes.add_child(Ui.button(size_names[id], func() -> void:
			ScreenFitter.set_text_size(id)
			_fill_settings(m), Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	m.body.add_child(sizes)
	m.body.add_child(Ui.text(Words.say("Sounds"), 14, Ui.DIM))
	var loud := Ui.row([], 6)
	# i18n: How loud the sounds are
	var volume_names := {"off": Words.say("Off"), "quiet": Words.say("Quiet"), "normal": Words.say("Normal"), "loud": Words.say("Loud")}
	for id: String in Sound.data().volumes:
		var on: bool = Sound.volume() == id
		loud.add_child(Ui.button(volume_names[id], func() -> void:
			Sound.set_volume(id)
			Sound.play("collect")
			_fill_settings(m), Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	m.body.add_child(loud)
	var dev: bool = Saves.settings().get("dev", false)
	m.body.add_child(Ui.button(Words.say("Dev Mode: on") if dev else Words.say("Dev Mode: off"), func() -> void:
		Saves.set_setting("dev", not dev)
		if dev:
			Game.speed = 1.0
		_fill_settings(m)
		Game.changed.emit()))
	if dev:
		m.body.add_child(Ui.text(Words.say("Days a second. A normal game always runs at 1."), 13, Ui.DIM))
		var speeds := Ui.row([], 6)
		for n: float in [1.0, 10.0, 60.0, 365.0]:
			speeds.add_child(Ui.button(str(int(n)), func() -> void:
				Game.speed = n
				_fill_settings(m), Ui.GOLD if Game.speed == n else Ui.RAISED, Ui.INK if Game.speed == n else Ui.INK_LIGHT))
		m.body.add_child(speeds)
		m.body.add_child(Ui.button(Words.say("Hear every sound"), func() -> void: sounds(m)))
		if Game.playing():
			m.body.add_child(Ui.button(Words.say("A Sapphire for every Pearl you have"), func() -> void:
				Game.act(func() -> void: Game.g.money = float(Game.g.money) * 5000.0)))
	m.body.add_child(Ui.row([
		# i18n: A button: opens the page that says what the game keeps about you
		Ui.button(Words.say("Privacy policy"), func() -> void: OS.shell_open(Links.page("privacy"))),
		# i18n: A button: opens the page with the rules for using the game
		Ui.button(Words.say("Terms of service"), func() -> void: OS.shell_open(Links.page("terms")))], 6))
	m.body.add_child(Ui.text(Words.say("Version {version}. The world comes from HusbandOutWorld and Vraki Atlas.", {"version": ProjectSettings.get_setting("application/config/version")}), 13, Ui.DIM))
	m.body.add_child(Ui.button(Words.say("Close"), func() -> void: m.close()))


## The languages that are translated, or in Dev Mode every one there will be:
## the names of places, the letters and the layout can be looked at already.
static func _languages(m: Modal) -> void:
	var dev: bool = Saves.settings().get("dev", false)
	var list := Words.languages().filter(func(l: Dictionary) -> bool: return dev or int(l.done) > 0)
	if list.size() < 2:
		return
	m.body.add_child(Ui.text(Words.say("Language"), 14, Ui.DIM))
	var row := HFlowContainer.new()
	for l: Dictionary in list:
		var on: bool = Words.language == l.id
		var b := Ui.button(str(l.name) + ("" if int(l.done) >= 100 else " %d%%" % int(l.done)), func() -> void: Language.choose(l.id), Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT)
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(b)
	m.body.add_child(row)
	if Words.language != "en":
		# i18n: The website's banner says the same: "AI-Translated to <language> from Original work by Deovandski"
		m.body.add_child(Ui.text(Words.say("Translated by AI from Deovandski's original English."), 13, Ui.DIM))


## Dev Mode's list: every sound, and when it plays.
static func sounds(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Words.say("Sounds")), Ui.text(Words.say("Press one to hear it, as loud as it is in the game."), 14, Ui.DIM)], true)
	for id: String in Sound.data().sounds:
		m.body.add_child(Ui.column([
			Ui.button(id.capitalize(), func() -> void: Sound.hear(id)),
			Ui.text(Words.of(Sound.data().sounds[id]["for"]), 13, Ui.DIM)], 2))
	m.body.add_child(Ui.button(Words.say("Close"), func() -> void: m.close()))
	return m


# ---------------------------------------------------------------- achievements

static func medals(over: Node) -> Modal:
	var have := Saves.medals()
	var m := Modal.open(over, [Ui.title(Words.say("Achievements")), Ui.text(Words.say("{n} of {all}, across every game on this device.", {"n": have.size(), "all": Achievements.all().size()}), 14, Ui.DIM)], true)
	for a: Dictionary in Achievements.all():
		var got: bool = a.id in have
		m.body.add_child(Ui.card([Ui.text(Words.of(a.name), 16, Ui.GOLD if got else Ui.DIM, "bold"), Ui.text(Words.of(a.about), 14, Ui.INK_LIGHT if got else Ui.DIM)], Ui.RAISED if got else Ui.NIGHT))
	m.body.add_child(Ui.button(Words.say("Close"), func() -> void: m.close()))
	return m


# ---------------------------------------------------------------- the menu in the game

static func menu(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Game.g.name)])
	m.body.add_child(Ui.button(Words.say("Saves"), func() -> void: saves(over)))
	m.body.add_child(Ui.button(Words.say("Settings"), func() -> void: settings(over)))
	m.body.add_child(Ui.button(Words.say("Achievements"), func() -> void: medals(over)))
	m.body.add_child(Ui.button(Words.say("Back to the title"), func() -> void:
		m.close()
		Game.close()))
	# i18n: A button: go on playing
	m.body.add_child(Ui.main_button(Words.say("Go on"), func() -> void: m.close()))
	return m
