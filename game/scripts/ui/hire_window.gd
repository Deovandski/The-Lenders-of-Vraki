class_name HireWindow
extends RefCounted
## Three people of a city who could run it for you, the cheapest first (white
## paper 20). The same three until the year is over.


static func open(over: Control, seat: String) -> Modal:
	var g := Game.g
	var scene := over.get_tree().current_scene
	var all := Stewards.people_of(seat)
	var year := VrakiDate.year(int(g.day))
	var three := Stewards.candidates(g, seat)
	var m := Modal.open(scene, [Ui.title(Words.say("A steward for {town}", {"town": Vraki.town_name(seat)})), Chip.rows([
		{"icon": "hat", "name": Words.say("Collects, lends and chooses terms"), "about": Words.say("A steward does all the daily work: collecting, lending, late loans and the terms. You don't need a clerk where they work. You can still do anything yourself, and what you collect yourself has no share in it.")},
		{"icon": "office", "name": Words.say("And the villages nearby"), "about": Words.say("The villages of the region follow the nearest city that has a steward. You can take any of them back.")},
		{"icon": "people", "name": Words.say("Then their family"), "about": Words.say("When they stop working, a child takes over, or else somebody close to them. The family can stay with you for centuries.")}])], three.size() > 2)
	if three.is_empty():
		m.body.add_child(Ui.text(Words.say("Their names are still on the way. Try again in a moment.") if all == null else Words.say("Nobody here is looking for the work this year."), 14, Ui.DIM))
	for c: Dictionary in three:
		var p := int(c.who)
		var hire := Act.make(Words.say("Hire"), func() -> void:
			if Game.act(func() -> bool: return Stewards.hire(Game.g, seat, c)):
				Sound.play("clerk")
				Toasts.say(Words.say("{name} runs {town} for you now", {"name": all.called(p, year), "town": Vraki.town_name(seat)}), Ui.GOLD)
				m.close(), [{"pearls": c.price, "value": Ui.short(c.price)}], Ui.GOLD, "hat", Ui.INK)
		hire.disabled = Lending.free_money(g) < float(c.price)
		var family := Ui.button(Words.say("Family"), func() -> void: FamilyWindow.open(scene, all, p))
		family.size_flags_horizontal = Control.SIZE_SHRINK_END
		family.autowrap_mode = TextServer.AUTOWRAP_OFF
		m.body.add_child(Ui.card([
			Face.beside(all, p, 72.0, [BorrowerCard.name_line(all, p, year), BorrowerCard.about_line(all, p, year)]),
			Chip.row(StewardCard.traits(all, p)),
			Chip.row([StewardCard.keeps(c.share), StewardCard.loses(c.skill), StewardCard.leaning(all, p)] + BorrowerCard.chips(all, p, year)),
			Ui.row([hire, family])]))
	m.body.add_child(Ui.button(Words.say("Not now"), m.close))
	return m
