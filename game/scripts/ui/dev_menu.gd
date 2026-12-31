class_name DevMenu
extends RefCounted
## Dev Mode's screens, opened from Settings while Dev Mode is on, and from the
## game's menu: the clock's speed, every ending and every way to lose,
## ready-made houses, every question and every sound. After Sinoi the
## Fisherman's Dev Mode (its debug_menu.gd, story_preview.gd, debug_saves.gd).
##
## A house opened from here is a test house (Game.try_out): the player's own
## stays as it was.


static func open(over: Node) -> Modal:
	var m := Modal.open(over, [], true)
	_fill(m)
	return m


static func test_words() -> String:
	return Words.say("A test house. It isn't kept when you close it and earns no achievements. Your own house is as you left it.")


static func _fill(m: Modal) -> void:
	Ui.empty(m.body)
	m.body.add_child(Ui.title(Words.say("Dev Mode")))
	m.body.add_child(Ui.text(Words.say("Days a second. A normal game always runs at 1."), 13, Ui.DIM))
	var speeds := Ui.row([], 6)
	for n: float in [1.0, 10.0, 60.0, 365.0]:
		speeds.add_child(Ui.button(str(int(n)), func() -> void:
			Game.speed = n
			_fill(m), Ui.GOLD if Game.speed == n else Ui.RAISED, Ui.INK if Game.speed == n else Ui.INK_LIGHT))
	m.body.add_child(speeds)
	if Game.playing():
		m.body.add_child(Ui.button(Words.say("A Sapphire for every Pearl you have"), func() -> void:
			Game.act(func() -> void: Game.g.money = float(Game.g.money) * 5000.0)))
	m.body.add_child(Ui.text(Words.say("Test the game"), 13, Ui.DIM))
	m.body.add_child(Ui.button(Words.say("Endings and game overs"), func() -> void: endings(m)))
	m.body.add_child(Ui.button(Words.say("Ready-made houses"), func() -> void: houses(m)))
	m.body.add_child(Ui.button(Words.say("Every question"), func() -> void: questions(m)))
	m.body.add_child(Ui.button(Words.say("See every chip"), func() -> void: chips(m)))
	m.body.add_child(Ui.button(Words.say("Hear every sound"), func() -> void: sounds(m)))
	_close(m)


static func _close(m: Modal) -> void:
	m.body.add_child(Ui.button(Words.say("Close"), func() -> void: m.close()))


static func _try(g: Dictionary) -> void:
	Game.try_out(g)
	Toasts.say(Words.say("A test house. Your own is kept as it was."), Ui.GOLD)


# ---------------------------------------------------------------- the endings

static func endings(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Words.say("Endings and game overs")),
		Ui.text(Words.say("See one at once, or play the last days before it in a test house. Your own house stays as it is."), 14, Ui.DIM)], true)
	var g := Game.g
	var running: bool = Game.playing() and g.over == "" and g.ending == ""
	var today := House.which_ending(g) if running else ""
	if running:
		m.body.add_child(Ui.card([
			Ui.text(Words.say("If 1390 came today, {house} would get: {ending}", {"house": g.name, "ending": Words.of(House.ending(today).name)}), 15, Ui.GOLD, "bold"),
			Ui.button(Words.say("Take a copy of this house to 1390"), func() -> void: _try(TestHouses.at_the_end(Game.g)))]))
		m.body.add_child(Ui.text(Words.say("They're checked from the top, and the first that fits is the one."), 13, Ui.DIM))
	else:
		m.body.add_child(Ui.text(Words.say("Open this page while a house is running to see what each ending still asks of it."), 13, Ui.DIM))
	for e: Dictionary in Db.data("endings").endings:
		var pieces: Array = [Ui.text(Words.of(e.name), 18, Ui.GOLD if e.id == today else Ui.INK_LIGHT, "title")]
		if running:
			var needs := House.needs(g, e)
			for n: Dictionary in needs:
				# i18n: Is one of the things an ending asks for there already?
				pieces.append(Ui.row([Ui.text(need_words(n), 14, Ui.INK_LIGHT if n.met else Ui.DIM), Ui.label(Words.say("yes") if n.met else Words.say("not yet"), 13, Ui.GOOD if n.met else Ui.BAD, "bold")]))
			if needs.is_empty():
				pieces.append(Ui.text(Words.say("When none of the others fits."), 14, Ui.DIM))
		pieces.append(_see_or_play(m, e.id))
		m.body.add_child(Ui.card(pieces))
	m.body.add_child(Ui.title(Words.say("Game overs"), 18))
	var losses: Dictionary = Db.data("endings").game_overs
	for id: String in losses:
		m.body.add_child(Ui.card([Ui.text(Words.of(losses[id].name), 18, Ui.INK_LIGHT, "title"), Ui.text(loss_words(id), 14, Ui.DIM), _see_or_play(m, id)]))
	_close(m)
	return m


static func _see_or_play(m: Modal, id: String) -> Control:
	return Ui.row([
		# i18n: A button: shows this ending's screen
		Ui.button(Words.say("See it"), func() -> void: preview(m, id)),
		# i18n: A button: opens a test house this long before the ending
		Ui.button(Words.count("{n} day before", "{n} days before", TestHouses.DAYS), func() -> void: _try(TestHouses.build(id)))])


## An ending's or a game over's own screen, over the menu.
static func preview(over: Node, id: String) -> EndingScreen:
	var g := TestHouses.build(id)
	var lost: bool = Db.data("endings").game_overs.has(id)
	g["over" if lost else "ending"] = id
	g.day = int(g.day) + TestHouses.DAYS
	var end := EndingScreen.new()
	end.shown = g
	end.done.connect(end.queue_free)
	over.add_child(end)
	Sound.play("over" if lost else "ended")
	return end


static func need_words(n: Dictionary) -> String:
	match n.id:
		"backer":
			return Words.say("Backed by {want}. Now: {have}.", {"want": Backers.name_of(n.want), "have": Backers.name_of(n.have)})
		"owes_over_bill":
			return Words.say("Forway owes the house more than its last bill, {want}. Now: {have}.", {"want": Balls.words(n.want), "have": Balls.words(n.have)})
		"standing_under":
			# i18n: The family's name runs from -100 (a shark) to 100 (fair)
			return Words.say("The family name is under {want}. Now: {have}.", {"want": int(n.want), "have": "%.1f" % n.have})
		"standing_over":
			# i18n: The family's name runs from -100 (a shark) to 100 (fair)
			return Words.say("The family name is at {want} or more. Now: {have}.", {"want": int(n.want), "have": "%.1f" % n.have})
		"no_rivals_left":
			return Words.say("Rival sharks still lending: {have}. There must be none.", n)
		"rival_friends":
			return Words.say("Rival sharks who are friends: {have} of {want}.", n)
		"min_towns":
			return Words.say("Offices: {have} of {want}.", n)
		"thriving_share":
			return Words.say("Towns that do well: {have} of {want}.", n)
		"every_region":
			return Words.say("Regions with an office: {have} of {want}.", n)
		"ire_under":
			return Words.say("Ire is under {want} everywhere. The most now: {have}.", {"want": int(n.want), "have": "%.1f" % n.have})
		"clean_years":
			return Words.say("Years with a clean record: {have} of {want}.", n)
	return str(n.id)


## How the test house of a game over gets there.
static func loss_words(id: String) -> String:
	match id:
		"exile":
			return Words.say("Three have signed, and people are furious. The gathering brings the fourth.")
		"debt":
			return Words.say("Forway has called in more than the house has. At the council, pay what there is.")
		"bled-dry":
			return Words.say("One office is left, in a town that is too deep in debt.")
		"no-name":
			return Words.say("An heir takes over, and there's no Sapphire for the guild's book.")
	return ""


# ---------------------------------------------------------------- the ready-made houses

static func houses(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Words.say("Ready-made houses")), Ui.text(test_words(), 14, Ui.DIM)], true)
	for id: String in TestHouses.moments():
		m.body.add_child(Ui.column([Ui.button(moment_words(id)[0], func() -> void: _try(TestHouses.build(id))), Ui.text(moment_words(id)[1], 13, Ui.DIM)], 2))
	_close(m)
	return m


## [name, what it is].
static func moment_words(id: String) -> Array:
	match id:
		"guide":
			return [Words.say("The first day"), Words.say("A new house with the guide, from the first loan to the first steward.")]
		"broke":
			return [Words.say("Nothing left to lend"), Words.say("Nobody owes the house anything, and there isn't enough for a loan.")]
		"council":
			return [Words.say("Before a council"), Words.say("Ten days to go, with enough money for the bill.")]
		"heir":
			return [Words.say("Before an heir"), Words.say("Ten days until the third head of the house picks a backer.")]
		"signature":
			return [Words.say("One signature from exile"), Words.say("Three have signed, but nobody is angry now, so the gathering takes one back.")]
		"called-in":
			return [Words.say("Forway takes nine tenths"), Words.say("A debt of 4 Sapphires was called in, and there are three years to pay it.")]
		"rich":
			return [Words.say("Rich, in 1039"), Words.say("An office in every town that borrows, and a hundred thousand Sapphires.")]
	return [id, ""]


# ---------------------------------------------------------------- every question

static func questions(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Words.say("Every question")), Ui.text(Words.say("Everything the game can ask, to read here or to answer in a test house."), 14, Ui.DIM)], true)
	_ask(m, "councils", Words.say("At a council, every five years"))
	_ask(m, "gatherings", Words.say("At the gathering, every year"))
	_close(m)
	return m


static func _ask(m: Modal, kind: String, title: String) -> void:
	m.body.add_child(Ui.title(title, 18))
	for e: Dictionary in Db.data(kind).events:
		var pieces: Array = [Ui.text(Words.of(e.title), 17, Ui.INK_LIGHT, "title"), Ui.text(Words.of(e.text), 14)]
		for o: Dictionary in e.options:
			pieces.append(Ui.column([Ui.text(Words.of(o.label), 14, Ui.GOLD, "bold"), Ui.text(Words.of(o.get("note", "")), 13, Ui.DIM)], 0))
		pieces.append(Ui.button(Words.say("Answer it in a test house"), func() -> void:
			_try(TestHouses.asked(kind, e.id))))
		m.body.add_child(Ui.card(pieces))


# ---------------------------------------------------------------- every chip

## Every kind of chip, to press and read.
static func chips(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Words.say("Chips")), Ui.text(Words.say("Everything a chip can stand for. Press one to read what it says."), 14, Ui.DIM),
		Chip.row(Db.data("chips").chips.keys().map(func(id: String) -> Chip: return Chip.make(id)))], true)
	_close(m)
	return m


# ---------------------------------------------------------------- every sound

## Every sound, and when it plays.
static func sounds(over: Node) -> Modal:
	var m := Modal.open(over, [Ui.title(Words.say("Sounds")), Ui.text(Words.say("Press one to hear it, as loud as it is in the game."), 14, Ui.DIM)], true)
	for id: String in Sound.data().sounds:
		m.body.add_child(Ui.column([
			Ui.button(id.capitalize(), func() -> void: Sound.hear(id)),
			Ui.text(Words.of(Sound.data().sounds[id]["for"]), 13, Ui.DIM)], 2))
	_close(m)
	return m
