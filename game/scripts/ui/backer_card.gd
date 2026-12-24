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


static func make(b: Dictionary, year: int, over := "", angry := false, press := Callable(), on := false) -> PanelContainer:
	var lane := Backers.lane(b, year)
	var bonus := Backers.bonus(b, year)
	var tag := Ui.label(lane_name(lane), 13, Ui.lane_color(lane), "bold")
	var where := str(Backers.effects(b.id).get("start", b.get("place", "")))
	var pieces: Array = []
	if over != "":
		pieces.append(Ui.text(over, 13, Ui.DIM))
	pieces.append(Ui.row([Ui.text(Backers.name_of(b.id), 18, Ui.INK_LIGHT, "title"), tag]))
	if not Vraki.town(where).is_empty():
		pieces.append(Ui.text(Words.say("An office in {town}", {"town": Vraki.town_name(where)}), 13, Ui.DIM))
	if angry:
		pieces.append(Ui.text(Words.say("They've turned on you. The bonus is gone."), 14, Ui.BAD, "bold"))
	pieces.append(Ui.text(Ui.titled(Words.of(bonus[0]), Words.of(bonus[1])), 14, Ui.GOOD if not angry else Ui.DIM))
	pieces.append(Ui.text(Words.say("The catch: {text}", {"text": Words.of(b.catch)}), 14, Color("f0a58f")))
	pieces.append(Ui.text(Words.of(b.lore), 13, Ui.DIM))
	if press.is_valid():
		pieces.append(Ui.button(Words.say("Chosen") if on else Words.say("Choose"), press, Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	return Ui.card(pieces, Ui.RAISED if not on else Color("40324f"), Ui.GOLD if on else Ui.EDGE)
