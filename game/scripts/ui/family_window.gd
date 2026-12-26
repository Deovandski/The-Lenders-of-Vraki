class_name FamilyWindow
extends RefCounted
## Somebody and their family: grandparents, parents, brothers and sisters,
## partner, children and grandchildren. Press one of them to see theirs.

## Past this many brothers and sisters or grandchildren, the list says how many
## more there are.
const MOST := 8


static func open(over: Node, all: People, p: int) -> Modal:
	var m := Modal.open(over, [], true)
	_show(m, all, p, [])
	return m


## `way`: whom you looked at before, to go back to.
static func _show(m: Modal, all: People, p: int, way: Array) -> void:
	var year := VrakiDate.year(int(Game.g.day))
	Ui.empty(m.body)
	(m.body.get_parent().get_parent() as ScrollContainer).scroll_vertical = 0
	var head := Ui.column([BorrowerCard.name_line(all, p, year, 22), BorrowerCard.about_line(all, p, year)], 2)
	var face := Face.of(all, p, 96.0) if Adventurers.rank_in(all, p, mini(year, all.died(p) - 1)) >= 0 else null
	if face != null:
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.body.add_child(head if face == null else Ui.row([face, head]))
	if all.alive(p, year):
		# i18n: {place} is a town, a village or a region
		m.body.add_child(Ui.text(Words.say("Lives in {place}", {"place": Words.named(all.home_name(p, year))}), 13, Ui.DIM))
	var chips := HFlowContainer.new()
	for t in all.traits(p):
		var one := BorrowerCard.chip(Words.of(t), Ui.PAPER_EDGE, "")
		one.quiet()
		chips.add_child(one)
	for c: Control in _yours(all, p, year) + BorrowerCard.chips(all, p, year):
		chips.add_child(c)
	m.body.add_child(chips)
	var parents := _by_age(all, all.parents(p), year)
	var kids := _by_age(all, all.kids(p), year)
	var older: Array = []
	for q: int in parents:
		older += all.parents(q)
	var younger: Array = []
	for q: int in kids:
		younger += all.kids(q)
	var partner := all.partner(p, mini(year, all.died(p) - 1))
	for group: Array in [
		[Words.say("Grandparents"), older],
		[Words.say("Parents"), parents],
		# i18n: Husband, wife or partner
		[Words.say("Partner"), [partner] if partner >= 0 else []],
		[Words.say("Brothers and sisters"), all.siblings(p)],
		[Words.say("Children"), kids],
		[Words.say("Grandchildren"), younger],
	]:
		var who := _by_age(all, group[1], year)
		if who.is_empty():
			continue
		m.body.add_child(Ui.text(group[0], 13, Ui.DIM))
		var pairs := GridContainer.new()
		pairs.columns = 2 if who.size() > 1 else 1
		m.body.add_child(pairs)
		for q: int in who.slice(0, MOST):
			var c := Ui.card([BorrowerCard.name_line(all, q, year, 14, Ui.INK_LIGHT if all.alive(q, year) else Ui.DIM), BorrowerCard.about_line(all, q, year)] + _chips(_yours(all, q, year) + BorrowerCard.chips(all, q, year, true)))
			BorrowersList.pressed(c, func() -> void: _show.call_deferred(m, all, q, way + [p]))
			pairs.add_child(c)
		if who.size() > MOST:
			m.body.add_child(Ui.text(Words.count("and {n} more", "and {n} more", who.size() - MOST), 13, Ui.DIM))
	if parents.is_empty():
		m.body.add_child(Ui.text(Words.say("Nobody here knows their parents."), 13, Ui.DIM))
	var buttons := Ui.row([])
	if not way.is_empty():
		buttons.add_child(Ui.button(Words.say("Back to {name}", {"name": all.called(way[-1], year)}), func() -> void: _show.call_deferred(m, all, way[-1], way.slice(0, -1))))
	buttons.add_child(Ui.main_button(Words.say("Close"), m.close))
	m.body.add_child(buttons)


static func _chips(chips: Array) -> Array:
	if chips.is_empty():
		return []
	var flow := HFlowContainer.new()
	for c: Control in chips:
		flow.add_child(c)
	return [flow]


## Everybody once, the oldest first, and nobody who isn't born yet.
static func _by_age(all: People, who: Array, year: int) -> Array:
	var out: Array = []
	for p: int in who:
		if not p in out and all.born(p) <= year:
			out.append(p)
	out.sort()   # numbers go by birth
	return out


## Do they work for you or borrow from you, and where?
static func _yours(all: People, p: int, year: int) -> Array:
	for seat: String in Stewards.all_of(Game.g):
		if People.region_of(seat) == all.region and int(Game.g.stewards[seat].who) == p:
			return [BorrowerCard.chip(Words.say("Your steward in {town}", {"town": Vraki.town_name(seat)}), Ui.GOLD, "hat")]
	for id: String in Game.g.towns:
		if People.region_of(id) == all.region:
			for s: Dictionary in Game.g.towns[id].shops:
				if s.s != "shut" and Borrowers.who(s) == p and all.alive(p, year):
					return [BorrowerCard.chip(Words.say("Borrower in {town}", {"town": Vraki.town_name(id)}), Ui.GOLD)]
	return []
