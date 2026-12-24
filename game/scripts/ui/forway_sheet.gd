class_name ForwaySheet
extends Sheet
## Forway: the bill, the ire, the signatures and its loan.


func shape() -> Variant:
	var f: Dictionary = Game.g.forway
	return [f.called_in, float(f.loan) > 0.0, f.signatures, f.aside, Game.g.towns.keys().map(func(id: String) -> String: return Vraki.town(id).region).reduce(func(a: Array, r: String) -> Array: return a if r in a else a + [r], []), VrakiDate.year(int(Game.g.day))]


func build() -> void:
	var g := Game.g
	var f: Dictionary = g.forway
	add_child(Ui.title(Words.named("Forway"), 24))
	if f.called_in:
		add_child(Ui.card([
			Ui.text(Words.say("Forway called the debt in"), 17, Ui.BAD, "bold"),
			said(func() -> String: return Words.say("You owe {money}. It takes nine tenths of everything you earn until it's paid. If any is left after the next council, the house is finished.", {"money": Balls.words(float(Game.g.forway.arrears))}), 14, Ui.INK_LIGHT, "text", true)], Ui.ROOM, Ui.BAD))
	add_child(Ui.card([
		Ui.row([Ui.text(Words.say("The bill so far"), 14, Ui.DIM), money(func() -> float: return Forway.due(Game.g), 20)]),
		said(func() -> String:
			var left := VrakiDate.next_council(int(Game.g.day)) - int(Game.g.day)
			# i18n: {real} is the same in real time: "1 h 12 min"
			return Words.say("Due at the council {when} ({real}). It's a tenth of what you earn in a kingdom, a fifth in a city and 15% in a village, and more where people are angry.", {"when": VrakiDate.ahead(left), "real": VrakiDate.real_time(left)}), 13, Ui.DIM, "text", true),
		_aside()]))
	_ire()
	_signatures()
	_loan()
	var rival := Backers.rival(g, VrakiDate.year(int(g.day)))
	if not rival.is_empty():
		add_child(Ui.card([Ui.text(Words.say("The other lender"), 13, Ui.DIM), Ui.text(Backers.name_of(rival.id), 17, Ui.INK_LIGHT, "bold"), Ui.text(Words.of(rival.lore), 13, Ui.DIM),
			Ui.text(Words.say("Leave a loan late for too long, and they buy it. The shop is theirs for a year."), 13)]))


func _aside() -> Button:
	var on: bool = Game.g.forway.aside
	return Ui.button(Words.say("Money for the bill is put aside") if on else Words.say("Put money for the bill aside"), func() -> void:
		Game.act(func() -> void: Game.g.forway.aside = not Game.g.forway.aside), Color("2f5a41") if on else Ui.RAISED)


func _ire() -> void:
	var pieces: Array = [Ui.text(Words.say("How angry people are"), 13, Ui.DIM)]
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
		var name_ := Ui.label(Vraki.region_short(r.id), 14)
		name_.custom_minimum_size.x = 84
		pieces.append(Ui.row([name_, bar, value]))
	pieces.append(Ui.text(Words.say("Over {raids}, raids may come. At {exile}, the region signs for your exile at the yearly gathering. Fair loans and forgiven ones bring it down.", {"raids": int(Forway.rules().raid.from), "exile": int(Forway.rules().signature.at)}), 13, Ui.DIM))
	add_child(Ui.card(pieces))


func _signatures() -> void:
	var n := int(Game.g.forway.signatures)
	var need := int(Forway.rules().signature.exile)
	var row := Ui.row([Ui.text(Words.say("Signed for your exile"), 14, Ui.DIM)], 5)
	for i in need:
		var c := ColorRect.new()
		c.color = Ui.BAD if i < n else Ui.NIGHT
		c.custom_minimum_size = Vector2(26, 12)
		c.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(c)
	add_child(Ui.card([row, Ui.text(Words.say("Four, and the house is exiled to Hifuna. A calm gathering takes one back."), 13, Ui.DIM if n < 2 else Ui.BAD)]))


func _loan() -> void:
	var f: Dictionary = Game.g.forway
	var numbers := {"rate": Words.percent(float(Forway.rules().loan.rate)), "takes": Words.percent(float(Forway.rules().loan.takes))}
	if float(f.loan) > 0.0:
		var b := Ui.button("", func() -> void:
			Sound.play("paid")
			Game.act(func() -> void: Forway.pay_loan(Game.g)))
		live(func() -> void:
			b.text = Words.say("Pay back {money}", {"money": Balls.words(minf(float(Game.g.forway.loan), float(Game.g.money)))})
			b.disabled = float(Game.g.money) < 1.0)
		add_child(Ui.card([Ui.row([Ui.text(Words.say("You owe Forway"), 14, Ui.DIM), money(func() -> float: return float(Game.g.forway.loan), 18, Ui.BAD)]),
			Ui.text(Words.say("It grows {rate} a day and takes {takes} of what you earn.", numbers), 13, Ui.DIM), b]))
	elif not f.called_in:
		var b := Ui.button("", func() -> void:
			Sound.play("gift")
			Game.act(func() -> void: Forway.borrow(Game.g)))
		live(func() -> void: b.text = Words.say("Borrow {money} from Forway", {"money": Balls.words(Forway.loan_offer(Game.g))}))
		add_child(Ui.card([Ui.text(Words.say("{rate} a day, and {takes} of what you earn until it's paid. You know how this works.", numbers), 13, Ui.DIM), b]))
