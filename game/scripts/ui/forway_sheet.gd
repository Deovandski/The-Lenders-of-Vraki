class_name ForwaySheet
extends Sheet
## Forway: the bill, the ire, the signatures and its loan (BorrowCard).


func shape() -> Variant:
	var f: Dictionary = Game.g.forway
	return [f.called_in, Effects.house(Game.g).map(func(e: Dictionary) -> String: return str(e.kind) + str(e.get("value", ""))), f.signatures, f.aside, Game.g.towns.keys().map(func(id: String) -> String: return Vraki.town(id).region).reduce(func(a: Array, r: String) -> Array: return a if r in a else a + [r], []), VrakiDate.year(int(Game.g.day))]


func build() -> void:
	var g := Game.g
	var f: Dictionary = g.forway
	add_child(Ui.title(Words.named("Forway"), 24))
	if f.called_in:
		add_child(Ui.card([
			Ui.text(Words.say("Forway called the debt in"), 17, Ui.BAD, "bold"),
			Chip.row([money_chip("arrears", func() -> float: return float(Game.g.forway.arrears)),
				Chip.make("takes", Words.percent(float(Forway.rules().called_in.takes))),
				Chip.of({"kind": "house-ends", "until": VrakiDate.next_council(int(g.day))})])], Ui.ROOM, Ui.BAD))
	add_child(Ui.card([
		Ui.row([Ui.text(Words.say("The bill so far"), 14, Ui.DIM), money(func() -> float: return Forway.due(Game.g), 20)]),
		Chip.rows([{"kind": "next-council", "until": VrakiDate.next_council(int(g.day))}]),
		_aside(),
		Fold.make("forway-bill", Words.say("How the bill works"), func() -> Array:
			var left := VrakiDate.next_council(int(Game.g.day)) - int(Game.g.day)
			# i18n: {real} is the same in real time: "1 h 12 min"
			return [Ui.text(Words.say("Due at the council {when} ({real}). It's a tenth of what you earn in a kingdom, a fifth in a city and 15% in a village, and more where people are angry.", {"when": VrakiDate.ahead(left), "real": VrakiDate.real_time(left)}), 14)], [], "info")]))
	add_child(VaultCard.new())
	add_child(CourtsCard.new())
	_ire()
	_signatures()
	add_child(BorrowCard.make("forway"))


func _aside() -> Act:
	var on: bool = Game.g.forway.aside
	return Act.make(Words.say("Money for the bill is put aside") if on else Words.say("Put money for the bill aside"), func() -> void:
		Game.act(func() -> void: Game.g.forway.aside = not Game.g.forway.aside), [], Color("2f5a41") if on else Ui.RAISED, "chest")


func _ire() -> void:
	var rules: Dictionary = Forway.rules()
	var pieces: Array = [Ui.text(Words.say("How angry people are"), 13, Ui.DIM)]
	var trouble: Array = Effects.house(Game.g).filter(func(e: Dictionary) -> bool: return e.kind in ["raids", "signs"])
	for r: Dictionary in Vraki.regions():
		if Forway.offices_in(Game.g, r.id) == 0:
			continue
		var bar := Ui.marked_bar([float(rules.raid.from), float(rules.signature.at)], Ui.GOLD)
		var id: String = r.id
		var value := Ui.label("", 13, Ui.INK_LIGHT, "bold")
		value.custom_minimum_size.x = 28
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		live(func() -> void:
			var ire := Forway.ire(Game.g, id)
			bar.value = ire
			bar.add_theme_stylebox_override("fill", Ui.box(MapView.ire_color(ire), 4, Ui.EDGE, 0, 0))
			value.text = str(roundi(ire)))
		var name_ := Ui.label(Vraki.region_short(r.id), 14)
		name_.custom_minimum_size.x = 84
		pieces.append(Ui.row([name_, bar, value]))
	if not trouble.is_empty():
		pieces.append(Chip.rows(trouble))
	pieces.append(Fold.make("forway-ire", Words.say("What ire does"), func() -> Array:
		return [Ui.text(Words.say("Over {raids}, raids may come. At {exile}, the region signs for your exile at the yearly gathering. Fair loans and forgiven ones bring it down.", {"raids": int(rules.raid.from), "exile": int(rules.signature.at)}), 14)], [], "flame"))
	add_child(Ui.card(pieces))


func _signatures() -> void:
	var n := int(Game.g.forway.signatures)
	var need := int(Forway.rules().signature.exile)
	var row := Ui.row([Chip.of({"kind": "exile", "value": Words.say("{n} of {all}", {"n": n, "all": need}), "tone": "bad" if n > 0 else ""}), Ui.gap()], 5)
	for i in need:
		row.add_child(Glyph.of("pen", 20.0, Ui.BAD if i < n else Ui.EDGE))
	add_child(Ui.card([row]))
