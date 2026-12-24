class_name BackerCard
extends RefCounted
## Who stands behind the house: what they give and what they want.


static func lane_name(lane: String) -> String:
	return {"fair": "Fair", "neutral": "Neutral", "shark": "Shark", "rival": "Rival", "hidden": "Hidden"}.get(lane, lane.capitalize())


static func make(b: Dictionary, year: int, over := "", angry := false, press := Callable(), on := false) -> PanelContainer:
	var lane := Backers.lane(b, year)
	var bonus := Backers.bonus(b, year)
	var tag := Ui.label(lane_name(lane), 13, Ui.lane_color(lane), "bold")
	var where := Vraki.town(str(Backers.effects(b.id).get("start", b.get("place", ""))))
	var pieces: Array = []
	if over != "":
		pieces.append(Ui.text(over, 13, Ui.DIM))
	pieces.append(Ui.row([Ui.text(b.name, 18, Ui.INK_LIGHT, "title"), tag]))
	if not where.is_empty():
		pieces.append(Ui.text("An office in %s" % where.name, 13, Ui.DIM))
	if angry:
		pieces.append(Ui.text("They've turned on you. The bonus is gone.", 14, Ui.BAD, "bold"))
	pieces.append(Ui.text("%s: %s" % [bonus[0], bonus[1]], 14, Ui.GOOD if not angry else Ui.DIM))
	pieces.append(Ui.text("The catch: %s" % b.catch, 14, Color("f0a58f")))
	pieces.append(Ui.text(b.lore, 13, Ui.DIM))
	if press.is_valid():
		pieces.append(Ui.button("Chosen" if on else "Choose", press, Ui.GOLD if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT))
	return Ui.card(pieces, Ui.RAISED if not on else Color("40324f"), Ui.GOLD if on else Ui.EDGE)
