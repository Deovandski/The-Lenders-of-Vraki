class_name BorrowersList
extends RefCounted
## Everybody who borrows in a town: who they are, and how their loan stands.
## Press one for their family.


static func open(over: Node, town: String) -> Modal:
	var all := People.of(People.region_of(town))
	var year := VrakiDate.year(int(Game.g.day))
	var shops: Array = Game.g.towns[town].shops
	var scene := over.get_tree().current_scene
	# i18n: The title of a list of people: who borrows in a town
	var pieces: Array = [Ui.title(Words.say("Borrowers in {town}", {"town": Vraki.town_name(town)}))]
	var known := false
	for s: Dictionary in shops:
		var line := Ui.row([Ui.text(state(s), 13, _color(s))])
		if all == null or not s.has("who"):
			pieces.append(Ui.card([line]))
			continue
		known = true
		var p := Borrowers.who(s)
		var c := Ui.card([Face.beside(all, p, 64.0, [BorrowerCard.name_line(all, p, year), BorrowerCard.about_line(all, p, year)] + BorrowerCard.chips(all, p, year) + [line])])
		pressed(c, func() -> void: FamilyWindow.open(scene, all, p))
		pieces.append(c)
	if not known:
		pieces.insert(1, Ui.text(Words.say("Nobody here says their name.") if all != null else Words.say("Their names are still on the way. Try again in a moment."), 13, Ui.DIM))
	var m := Modal.open(scene, pieces, shops.size() > 4)
	m.body.add_child(Ui.main_button(Words.say("Close"), m.close))
	return m


## How a borrower's loan stands, in a few words.
static func state(s: Dictionary) -> String:
	var day := int(Game.g.day)
	match str(s.s):
		"out":
			return Words.say("Owes {money}, due {when}", {"money": Balls.words(Lending.owed(s, day)), "when": VrakiDate.ahead(maxi(0, int(s.d) - day))})
		"ready":
			return Words.say("Has {money} ready for you", {"money": Balls.words(float(s.o))})
		"late":
			return Words.say("Late, and owes {money}", {"money": Balls.words(Lending.owed(s, day) * (1.0 - float(s.k)))})
		"shut":
			return Words.say("Boarded up")
		"rival":
			return Words.say("Owes another lender")
	return Words.say("Isn't borrowing")


static func _color(s: Dictionary) -> Color:
	return {"out": Ui.INK_LIGHT, "ready": Ui.GOLD, "late": Ui.BAD}.get(s.s, Ui.DIM)


## Makes a whole card a button, for a finger and for a keyboard. A drag that
## scrolls the list isn't a press.
static func pressed(c: PanelContainer, then: Callable) -> void:
	var b := Button.new()
	b.flat = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(func() -> void: Sound.play("tap"))
	b.pressed.connect(then)
	for child in c.find_children("*", "Control", true, false):
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(b)
