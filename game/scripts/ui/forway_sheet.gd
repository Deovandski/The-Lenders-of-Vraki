class_name ForwaySheet
extends Sheet
## Forway: the bill, the ire, the signatures and its loan.


func shape() -> Variant:
	var f: Dictionary = Game.g.forway
	return [f.called_in, float(f.loan) > 0.0, f.signatures, f.aside, Game.g.towns.keys().map(func(id: String) -> String: return Vraki.town(id).region).reduce(func(a: Array, r: String) -> Array: return a if r in a else a + [r], []), VrakiDate.year(int(Game.g.day))]


func build() -> void:
	var g := Game.g
	var f: Dictionary = g.forway
	add_child(Ui.title("Forway", 24))
	if f.called_in:
		add_child(Ui.card([
			Ui.text("Forway called the debt in", 17, Ui.BAD, "bold"),
			said(func() -> String: return "You owe %s. It takes nine tenths of everything you earn until it's paid. If any is left after the next council, the house is finished." % Balls.words(float(Game.g.forway.arrears)), 14, Ui.INK_LIGHT, "text", true)], Ui.ROOM, Ui.BAD))
	add_child(Ui.card([
		Ui.row([Ui.text("The bill so far", 14, Ui.DIM), money(func() -> float: return Forway.due(Game.g), 20)]),
		said(func() -> String:
			var left := VrakiDate.next_council(int(Game.g.day)) - int(Game.g.day)
			return "Due at the council in %s (%s). It's a tenth of what you earn in a kingdom, a fifth in a city and 15%% in a village, and more where people are angry." % [VrakiDate.span(left), VrakiDate.real_time(left)], 13, Ui.DIM, "text", true),
		_aside()]))
	_ire()
	_signatures()
	_loan()
	var rival := Backers.rival(g, VrakiDate.year(int(g.day)))
	if not rival.is_empty():
		add_child(Ui.card([Ui.text("The other lender", 13, Ui.DIM), Ui.text(rival.name, 17, Ui.INK_LIGHT, "bold"), Ui.text(str(rival.lore), 13, Ui.DIM),
			Ui.text("Leave a loan late for too long, and they buy it. The shop is theirs for a year.", 13)]))


func _aside() -> Button:
	var on: bool = Game.g.forway.aside
	return Ui.button("Money for the bill is put aside" if on else "Put money for the bill aside", func() -> void:
		Game.act(func() -> void: Game.g.forway.aside = not Game.g.forway.aside), Color("2f5a41") if on else Ui.RAISED)


func _ire() -> void:
	var pieces: Array = [Ui.text("How angry people are", 13, Ui.DIM)]
	for r: Dictionary in Vraki.regions():
		if Forway.offices_in(Game.g, r.id) == 0:
			continue
		var bar := Ui.bar(0.0, Ui.GOLD)
		var id: String = r.id
		var value := Ui.label("", 13, Ui.INK_LIGHT, "bold")
		value.custom_minimum_size.x = 28
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		live(func() -> void:
			var ire := Forway.ire(Game.g, id)
			bar.value = ire
			bar.add_theme_stylebox_override("fill", Ui.box(MapView.ire_color(ire), 4, Ui.EDGE, 0, 0))
			value.text = str(roundi(ire)))
		var name_ := Ui.label(str(r.name).trim_suffix(" Region"), 14)
		name_.custom_minimum_size.x = 84
		pieces.append(Ui.row([name_, bar, value]))
	pieces.append(Ui.text("Over %d, raids may come. At %d, the region signs for your exile at the yearly gathering. Fair loans and forgiven ones bring it down." % [int(Forway.rules().raid.from), int(Forway.rules().signature.at)], 13, Ui.DIM))
	add_child(Ui.card(pieces))


func _signatures() -> void:
	var n := int(Game.g.forway.signatures)
	var need := int(Forway.rules().signature.exile)
	var row := Ui.row([Ui.text("Signed for your exile", 14, Ui.DIM)], 5)
	for i in need:
		var c := ColorRect.new()
		c.color = Ui.BAD if i < n else Ui.NIGHT
		c.custom_minimum_size = Vector2(26, 12)
		c.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(c)
	add_child(Ui.card([row, Ui.text("Four, and the house is exiled to Hifuna. A calm gathering takes one back.", 13, Ui.DIM if n < 2 else Ui.BAD)]))


func _loan() -> void:
	var f: Dictionary = Game.g.forway
	var rate := roundi(float(Forway.rules().loan.rate) * 100.0)
	var takes := roundi(float(Forway.rules().loan.takes) * 100.0)
	if float(f.loan) > 0.0:
		var b := Ui.button("", func() -> void:
			Sound.play("paid")
			Game.act(func() -> void: Forway.pay_loan(Game.g)))
		live(func() -> void:
			b.text = "Pay back %s" % Balls.words(minf(float(Game.g.forway.loan), float(Game.g.money)))
			b.disabled = float(Game.g.money) < 1.0)
		add_child(Ui.card([Ui.row([Ui.text("You owe Forway", 14, Ui.DIM), money(func() -> float: return float(Game.g.forway.loan), 18, Ui.BAD)]),
			Ui.text("It grows %d%% a day and takes %d%% of what you earn." % [rate, takes], 13, Ui.DIM), b]))
	elif not f.called_in:
		var b := Ui.button("", func() -> void:
			Sound.play("gift")
			Game.act(func() -> void: Forway.borrow(Game.g)))
		live(func() -> void: b.text = "Borrow %s from Forway" % Balls.words(Forway.loan_offer(Game.g)))
		add_child(Ui.card([Ui.text("%d%% a day, and %d%% of what you earn until it's paid. You know how this works." % [rate, takes], 13, Ui.DIM), b]))
