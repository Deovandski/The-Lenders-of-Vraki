class_name GambitCard
extends RefCounted
## The strategy of the house, or of one city's steward: one press picks it, and
## "Gambits" opens what it does (GambitWindow). The rules are Gambits.


## What a page has to look at before it's drawn again.
static func shape(g: Dictionary, seat: String) -> Array:
	return [Gambits.own_way(g, seat), Gambits.way(g, seat), Gambits.changed(g, seat), Gambits.of(g, seat).size(), Gambits.towns(g, seat).is_empty()]


static func make(over: Control, seat: String) -> Control:
	var g := Game.g
	var own := Gambits.own_way(g, seat)
	var way := Gambits.about_way(Gambits.way(g, seat))
	var pieces: Array = [Ui.text(Words.say("Strategy"), 13, Ui.DIM)]
	if seat != Gambits.HOUSE:
		var house := Words.of(Gambits.about_way(Gambits.way(g, Gambits.HOUSE)).name)
		pieces.append(_way(Words.say("Like the house: {strategy}", {"strategy": house}), "house", own == "", seat, ""))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for w: Dictionary in Gambits.ways():
		var on: bool = w.id == (own if seat != Gambits.HOUSE else str(way.id))
		grid.add_child(_way(Words.of(w.name), w.icon, on, seat, w.id))
	pieces.append(grid)
	pieces.append(Ui.text(Words.of(way.about), 13, Ui.DIM))
	var chips: Array = []
	if Gambits.changed(g, seat):
		chips.append(Chip.make("gambit-changed"))
	if seat == Gambits.HOUSE and Gambits.towns(g, seat).is_empty():
		chips.append(Chip.make("gambit-idle"))
	if not chips.is_empty():
		pieces.append(Chip.row(chips))
	pieces.append(Act.make(Words.say("See or change the gambits"), func() -> void: GambitWindow.open(over, seat), [{"icon": "list", "value": str(Gambits.of(g, seat).size())}], Ui.RAISED, "pen"))
	return Ui.card(pieces)


static func _way(words: String, sign_: String, on: bool, seat: String, id: String) -> Act:
	return Act.make(words, func() -> void:
		Game.act(func() -> void: Gambits.choose(Game.g, seat, id)), [], Ui.GOLD if on else Ui.RAISED, sign_, Ui.INK if on else Ui.INK_LIGHT)


# ---------------------------------------------------------------- a gambit in words and chips

## "Ire over 40".
static func when(r: Dictionary) -> String:
	var c := Gambits.condition(r)
	if not c.has("n"):
		return Words.of(c.name)
	# i18n: What a rule looks at, and its number: "Ire over 40", "Price under 25%"
	return Words.say("{what} {number}", {"what": Words.of(c.name), "number": number(r)})


static func number(r: Dictionary) -> String:
	return Words.percent(Gambits.number(r) / 100.0) if Gambits.condition(r).get("percent", false) else str(Gambits.number(r))


static func when_chip(r: Dictionary) -> Chip:
	var c := Gambits.condition(r)
	return Chip.of({"icon": c.icon, "name": Words.of(c.name), "value": number(r) if c.has("n") else "", "about": Words.of(c.about)})


static func do_chip(r: Dictionary) -> Chip:
	var a := Gambits.action(r)
	return Chip.of({"icon": a.icon, "name": Words.of(a.name), "about": Words.of(a.about), "color": color(r)})


static func way_chip(way: Dictionary) -> Chip:
	return Chip.of({"icon": way.icon, "name": Words.of(way.name), "about": Words.of(way.about), "tone": "warn"})


## One line of a list: its place, when, what, and why it isn't at work. `more`
## is what else to say about one that could be.
static func line(g: Dictionary, seat: String, list: Array, i: int, more: Array = [], open := false) -> Control:
	var r: Dictionary = list[i]
	var on: bool = not r.get("off", false)
	var chips: Array = [when_chip(r), do_chip(r)]
	if not on:
		chips.append(Chip.make("gambit-off"))
	elif Gambits.never(list, i):
		chips.append(Chip.make("gambit-never"))
	elif not Gambits.taught(g, seat, Gambits.kind(r)):
		chips.append(Chip.make("gambit-untaught"))
	else:
		chips += more
	for c: Chip in chips:
		c.quiet()
	var place := Ui.label(str(i + 1), 17, Ui.GOLD if on else Ui.DIM, "bold")
	place.custom_minimum_size.x = 16
	var card := Ui.card([Ui.row([place, Chip.row(chips)])], Ui.ROOM, Ui.GOLD if open else Ui.EDGE)
	if not on:
		card.modulate.a = 0.6
	return card


## Each kind of decision has its colour, and terms have their own.
static func color(r: Dictionary) -> Color:
	if r["do"] in Lending.TERMS:
		return Ui.lane_color(r["do"])
	return {"terms": Ui.PAPER, "late": Color("a9b8f0"), "money": Ui.GOLD, "trade": Color("9fd8b0"), "grant": Color("f0c0a0")}[Gambits.kind(r)]


static func kind_name(kind: String) -> String:
	match kind:
		"terms": return Words.say("The terms of a town")
		"late": return Words.say("A late loan")
		"trade": return Words.say("A good on the market")
		"grant": return Words.say("A client's grant in its last year")
	return Words.say("Money to spend")


## The gambit that chose a town's terms, as a chip. null when none did.
static func on_town(g: Dictionary, town: String) -> Chip:
	var seat := Stewards.seat_of(g, town)
	var i := Gambits.for_town(g, seat, town)
	if i < 0:
		return null
	var r: Dictionary = Gambits.of(g, seat)[i]
	return Chip.of({"kind": "gambit-chose", "value": str(i + 1), "more": [Ui.titled(when(r), Words.of(Gambits.action(r).name))]})
