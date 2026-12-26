class_name CourtsCard
extends Sheet
## Influence, on Forway's page: a panel for Forway and one for each kingdom,
## with what it does there, the next gift, and the favours it can be spent on
## (scripts/sim/influence.gd).


func _ready() -> void:
	super()
	size_flags_vertical = SIZE_SHRINK_BEGIN


## The inside of an open panel is made again when something on it changes.
func shape() -> Variant:
	var g := Game.g
	var out: Array = []
	for id: String in Influence.COURTS:
		var price := Influence.price(g, id)
		out.append([roundi(Influence.of(g, id)), price, Influence.can_give(g, id), Lending.free_money(g) >= price, roundi(Influence.risk(g, id) * 100.0),
			Influence.favours(id).map(func(f: Dictionary) -> Array: return [Influence.fits(g, id, f), Influence.until(g, id, f.id)])])
	return out


static func court_name(id: String) -> String:
	return Words.named("Forway") if id == "forway" else Vraki.region_short(id)


static func color(points: float) -> Color:
	return Ui.DIM.lerp(Ui.GOLD, clampf(points / 75.0, 0.0, 1.0))


func build() -> void:
	add_child(Ui.row([Glyph.of("crown", 18.0, Ui.GOLD), Ui.text(Words.say("Influence"), 17, Ui.INK_LIGHT, "bold")]))
	for id: String in Influence.COURTS:
		var points := Influence.of(Game.g, id)
		var bar := Ui.marked_bar(Influence.steps(id).map(func(s: Dictionary) -> float: return float(s.at)), color(points))
		bar.value = points
		bar.custom_minimum_size.x = 90
		var n := Ui.label(str(roundi(points)), 14, color(points).lerp(Ui.INK_LIGHT, 0.3), "bold")
		n.custom_minimum_size.x = 26
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		add_child(Fold.make("court-" + id, court_name(id), func() -> Array: return _inside(id), [bar, n], "tower" if id == "forway" else "crown"))


func _inside(id: String) -> Array:
	var g := Game.g
	var points := Influence.of(g, id)
	var out: Array = [Ui.text(Words.of(Influence.court(id).text), 14, Ui.DIM)]
	for s: Dictionary in Influence.steps(id):
		var have := points >= float(s.at)
		var at := Ui.label(str(int(s.at)), 14, Ui.GOLD if have else Ui.DIM, "bold")
		at.custom_minimum_size.x = 22
		var chips := Chip.rows(Effects.of_court(s.does).map(func(e: Dictionary) -> Dictionary: return e if have else e.merged({"tone": "none"}, true)))
		chips.modulate.a = 1.0 if have else 0.6
		out.append(Ui.row([at, chips]))
	var state: Array = []
	if Influence.risk(g, id) > 0.0:
		state.append({"kind": "scandal", "value": Words.percent(ceilf(Influence.risk(g, id) * 100.0) / 100.0)})
	if Influence.court(id).has("fest") and points > 0.0:
		state.append({"kind": "new-king", "value": Words.percent(float(Influence.court(id).new_king))})
	if points < 100.0 and int(g.day) < Influence.next_gift(g, id):
		state.append({"kind": "gift-wait", "until": Influence.next_gift(g, id)})
	if not state.is_empty():
		out.append(Chip.rows(state))
	var price := Influence.price(g, id)
	var gift := Act.make(Words.say("Send a gift"), func() -> void:
		Sound.play("gift")
		Game.act(func() -> void: Influence.give(Game.g, id)), [{"pearls": price, "value": Ui.short(price)}, {"icon": "crown", "value": Words.say("+{n}", {"n": int(Influence.rules().gift.points)})}], Ui.RAISED, "heart")
	gift.disabled = not Influence.can_give(g, id) or Lending.free_money(g) < price
	out.append(gift)
	for f: Dictionary in Influence.favours(id):
		var fits := Influence.fits(g, id, f)
		var b := Act.make(Words.of(f.name), func() -> void:
			Sound.play("answer")
			Game.act(func() -> void: Influence.ask(Game.g, id, f.id)), [{"icon": "crown", "value": Words.say("−{n}", {"n": int(f.cost)})}], Ui.RAISED, str(f.icon))
		b.disabled = not fits or points < float(f.cost)
		var row := Ui.row([b, Chip.rows(Effects.of_favour(g, id, f))])
		(row.get_child(0) as Control).size_flags_stretch_ratio = 1.3
		out.append(row)
	return out
