class_name StewardCard
extends RefCounted
## A steward you hired, on the pages of a town, the house and a council: who
## they are, what they keep, and how much they trust you. Everything else is on
## their own page (StewardWindow). The rules are Stewards.


## What a page has to look at before it's drawn again.
static func shape(g: Dictionary, town := "") -> Array:
	var seats: Array = Stewards.all_of(g).keys() if town == "" else [Stewards.seat_of(g, town)]
	return seats.map(func(seat: String) -> Array:
		var b: Dictionary = Stewards.all_of(g).get(seat, {})
		return [seat, b.get("who", -1), b.has("asks"), roundi(float(b.get("trust", 0.0))), int(b.get("line", 1))]) + ([] if town == "" else [g.towns.get(town, {}).get("set", false), g.towns.get(town, {}).get("mine", false), Gambits.for_town(g, Stewards.seat_of(g, town), town) if Stewards.seat_of(g, town) != "" else -1])


## Their face, name, trade and age, in one piece. In a browser the names may still be on the way.
static func head(seat: String, size := 15, face := 56.0) -> Array:
	var all := Stewards.people_of(seat)
	if all == null:
		return [Ui.text(Words.say("Your steward in {town}", {"town": Vraki.town_name(seat)}), size, Ui.INK_LIGHT, "bold")]
	var p := int(Game.g.stewards[seat].who)
	var year := VrakiDate.year(int(Game.g.day))
	return [Face.beside(all, p, face, [BorrowerCard.name_line(all, p, year, size), BorrowerCard.about_line(all, p, year)])]


## What somebody is like, and what each of it means at work.
static func traits(all: People, p: int) -> Array:
	return all.traits(p).map(func(t: String) -> Chip:
		var here: Dictionary = Stewards.rules().traits.get(t, {})
		var work := Words.of(str(here.work)) if here.has("work") else Words.say("It makes no difference to the work.")
		return Chip.of({"icon": {-1: "scales", 1: "fin"}.get(int(here.get("lean", 0)), "star"), "name": Words.of(t), "about": work}))


static func leaning(all: People, p: int) -> Chip:
	var lean := Stewards.leaning(all, p)
	# i18n: The terms a steward chooses by themselves. {terms} is Fair, Neutral or Shark
	return Chip.of(BackerCard.lane_chip(lean).merged({"name": Words.say("Leans to {terms}", {"terms": BackerCard.lane_name(lean)}), "about": Words.say("The terms they choose where you haven't chosen any. Before a town or Forway has had enough, they go back to fair.")}, true))


static func trust(b: Dictionary) -> Chip:
	return Chip.make("hired-trust", Words.say("{n} of {all}", {"n": roundi(float(b.trust)), "all": 100}), trust_tone(b))


static func trust_tone(b: Dictionary) -> String:
	return "good" if Stewards.trusts(b) else ("bad" if float(b.trust) < float(Stewards.rules().trust.low) else "warn")


static func keeps(share: float) -> Chip:
	return Chip.make("hired-keeps", Words.percent(roundf(share * 100.0) / 100.0))


static func loses(skill: float) -> Chip:
	return Chip.make("hired-loses", Words.percent(roundf((1.0 - skill) * 100.0) / 100.0), "good" if skill >= 0.93 else ("bad" if skill < 0.86 else "warn"))


static func _of(seat: String) -> Chip:
	return Chip.of({"icon": "hat", "name": Words.say("Steward of {town}", {"town": Vraki.town_name(seat)}), "about": Words.say("The villages of the region follow the nearest city that has a steward. You can take any of them back.")})


## Yes or no, when they've asked for more. [] when they haven't.
static func raise(seat: String) -> Array:
	var b: Dictionary = Game.g.stewards[seat]
	if not b.has("asks"):
		return []
	var from_to := Words.say("{before} to {after}", {"before": Words.percent(float(b.share)), "after": Words.percent(float(b.asks))})
	return [
		Chip.row([Chip.make("hired-asks", from_to)]),
		Ui.row([
			Act.make(Words.say("Not this time"), func() -> void: Game.act(func() -> void: Stewards.answer(Game.g, seat, false)), [{"icon": "heart", "value": Words.say("−{n}", {"n": -int(Stewards.rules().raise.no)})}]),
			Act.make(Words.say("Give it"), func() -> void: Game.act(func() -> void: Stewards.answer(Game.g, seat, true)), [{"icon": "heart", "value": Words.say("+{n}", {"n": int(Stewards.rules().raise.yes)})}, {"icon": "cut", "value": Words.percent(float(b.asks))}], Color("2f5a41"))]),
	]


## A town's page: its steward, or how to get one. null where there's nothing
## to say: a village with no steward near it.
static func on_town(over: Control, town: String) -> Control:
	var g := Game.g
	var seat := Stewards.seat_of(g, town)
	if seat != "":
		var b: Dictionary = g.stewards[seat]
		var more := Ui.button(Words.say("Steward"), func() -> void: StewardWindow.open(over, seat))
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
		more.autowrap_mode = TextServer.AUTOWRAP_OFF
		var chips: Array = [trust(b), keeps(Stewards.share_now(b))]
		if town != seat:
			chips.push_front(_of(seat))
		return Ui.card([Ui.row([Ui.column(head(seat), 2), more]), Chip.row(chips)] + raise(seat))
	if g.towns[town].get("mine", false) and Mods.nearest_steward(g, town) != "":
		return Act.make(Words.say("Let the steward run it again"), func() -> void: Game.act(func() -> void: Stewards.run_yourself(g, town, false)), [], Ui.RAISED, "hat")
	if Stewards.can_hire(g, town) == "":
		return Act.make(Words.say("Hire a steward"), func() -> void: HireWindow.open(over, town), [], Ui.RAISED, "hat")
	return null


## Who chose a town's terms, and the way back.
static func who_chose(town: String) -> Array:
	var g := Game.g
	if Stewards.of(g, town).is_empty():
		return []
	if g.towns[town].get("set", false):
		return [Chip.make("hired-set"), Chip.of({"icon": "again", "name": Words.say("Let the steward choose"), "press": func() -> void: Game.act(func() -> void: Stewards.free_terms(Game.g, town))})]
	var gambit := GambitCard.on_town(g, town)
	return [gambit if gambit != null else Chip.make("hired-chose")]


## The house's page: everybody you hired, and what they brought.
static func on_house(over: Control) -> Control:
	var g := Game.g
	var seats: Array = Stewards.all_of(g).keys()
	seats.sort()
	if seats.is_empty():
		return Chip.rows([{"icon": "hat", "name": Words.say("No stewards hired"), "about": Words.say("You can hire a steward in every city and kingdom where you have an office. They run it for you, and the villages nearby.")}])
	var pieces: Array = [Ui.text(Words.say("Stewards you hired"), 13, Ui.DIM)]
	for seat: String in seats:
		var b: Dictionary = g.stewards[seat]
		var chips: Array = [trust(b), Chip.of({"kind": "hired-towns", "value": str(Stewards.towns_of(g, seat).size())})]
		if b.has("asks"):
			chips.push_front(Chip.make("hired-asks"))
		for c: Chip in chips:
			c.quiet()
		var who := Ui.card([Ui.row([Ui.text(Vraki.town_name(seat), 15, Ui.GOLD, "bold")]), head(seat)[0], Chip.row(chips)], Ui.ROOM)
		BorrowersList.pressed(who, func() -> void: StewardWindow.open(over, seat))
		pieces.append(who)
	return Ui.card(pieces)


## A council: whoever asks for more. [] when nobody does.
static func on_council() -> Array:
	var out: Array = []
	for seat: String in Stewards.all_of(Game.g):
		if Game.g.stewards[seat].has("asks"):
			out.append(Ui.card(head(seat) + [Chip.row([_of(seat), trust(Game.g.stewards[seat])])] + raise(seat)))
	return out
