class_name BackerCard
extends RefCounted
## Who stands behind the house: what they give and what they want.


static func lane_name(lane: String) -> String:
	match lane:
		# i18n: The kind of lender, and the terms of a loan: a fair lender, or one with fair terms
		"fair": return Words.say("Fair")
		"neutral": return Words.say("Neutral")
		# i18n: A loan shark, and a loan shark's terms
		"shark": return Words.say("Shark")
		"rival": return Words.say("Rival")
		# i18n: A backer whose kind isn't told
		"hidden": return Words.say("Hidden")
	return lane


## The lane as a chip: how they lend.
static func lane_chip(lane: String) -> Dictionary:
	return {"icon": {"fair": "scales", "neutral": "tower", "shark": "fin", "hidden": "eye", "rival": "flag"}.get(lane, "info"), "name": lane_name(lane), "color": Ui.lane_color(lane) if lane in Lending.TERMS else Ui.RIVAL, "about": lane_words(lane)}


static func lane_words(lane: String) -> String:
	match lane:
		"fair": return Words.say("They lend on fair terms, and they back houses with a fair name.")
		"neutral": return Words.say("They lend at Forway's own rate, and they back almost any name.")
		"shark": return Words.say("They're loan sharks, and they back houses with a shark's name.")
	return Words.say("They don't say how they lend. They back any name.")


static func make(b: Dictionary, year: int, over := "", angry := false, press := Callable(), on := false, backed := 0.0) -> PanelContainer:
	var bonus := Backers.bonus(b, year)
	var where := str(Backers.effects(b.id).get("start", b.get("place", "")))
	var pieces: Array = []
	if over != "":
		pieces.append(Ui.text(over, 13, Ui.DIM))
	pieces.append(Ui.row([Ui.text(Backers.name_of(b.id), 18, Ui.INK_LIGHT, "title"), Chip.of(lane_chip(Backers.lane(b, year)))]))
	var chips: Array = [{"kind": "angry-backer"}] if angry else Effects.of_backer(b.id, year, backed)
	if not Vraki.town(where).is_empty():
		chips.push_front({"icon": "office", "name": Vraki.town_name(where), "about": Words.say("An office in {town}", {"town": Vraki.town_name(where)})})
	pieces.append(Chip.rows(chips))
	pieces.append(Fold.make("backer-" + str(b.id), Words.of(bonus[0]), func() -> Array: return [
		Ui.text(Words.of(bonus[1]), 14, Ui.GOOD if not angry else Ui.DIM),
		Ui.text(Words.say("The catch: {text}", {"text": Words.of(b.catch)}), 14, Color("f0a58f")),
		Ui.text(Words.of(b.lore), 13, Ui.DIM)], [], "book"))
	if press.is_valid():
		pieces.append(Ui.button(Words.say("Chosen") if on else Words.say("Choose"), press, Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	return Ui.card(pieces, Ui.RAISED if not on else Color("40324f"), Ui.GOLD if on else Ui.EDGE)
