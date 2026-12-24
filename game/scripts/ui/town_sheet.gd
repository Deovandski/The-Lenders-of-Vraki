class_name TownSheet
extends Sheet
## One town: the picture of it, what people owe, and what the office can do.

signal go_to(town: String)

var town := ""
var _view: TownView
var _shop := -1


func show_town(id: String) -> void:
	if id == town:
		return
	town = id
	_shop = -1
	_drop_view()
	if is_node_ready():
		rebuild()


func _drop_view() -> void:
	if _view != null:
		_view.queue_free()
		_view = null


func shape() -> Variant:
	if Vraki.town(town).is_empty():
		town = Game.g.towns.keys()[0]
	var t: Dictionary = Game.g.towns.get(town, {})
	if t.is_empty():
		return [town, Lending.can_open(Game.g, town)]
	return [town, t.terms, t.clerk, _shop, t.shops[_shop].s if _shop >= 0 and _shop < t.shops.size() else "", int(t.level) >= int(Vraki.town(town).levels), Game.g.backer]


func rebuild() -> void:
	if _view != null and _view.get_parent() == self:
		remove_child(_view)
	super()


func build() -> void:
	var g := Game.g
	var place := Vraki.town(town)
	var open: bool = g.towns.has(town)
	var head := Ui.row([Ui.title(place.name, 24)])
	if g.towns.size() > 1 and open:
		for step in [-1, 1]:
			var b := Ui.button("‹" if step < 0 else "›", _tour.bind(step))
			b.size_flags_horizontal = SIZE_SHRINK_END
			b.custom_minimum_size.x = Ui.TAP
			head.add_child(b)
	add_child(head)
	var people := "" if float(place.pop) <= 0.0 or place.kind == "village" else ", %s people" % Balls.number(place.pop)
	add_child(Ui.text("%s in the %s%s" % [str(place.kind).capitalize(), Vraki.region_name(place.region), people], 13, Ui.DIM))
	if open:
		_office()
	else:
		_not_open()
	_who()


func _tour(step: int) -> void:
	var mine: Array = Game.g.towns.keys()
	go_to.emit(mine[posmod(mine.find(town) + step, mine.size())])


# ---------------------------------------------------------------- no office yet

func _not_open() -> void:
	var g := Game.g
	var place := Vraki.town(town)
	var why := Lending.can_open(g, town)
	if why != "":
		add_child(Ui.card([Ui.text(why)]))
		return
	var facts := [
		["Borrowers", "up to %d" % int(place.borrowers)],
		["A usual loan", Balls.words(float(place.size) * float(g.renown) * Mods.mult(g, "size", town))],
		["Shark rate here", "%s a day" % Ui.percent(Lending.rate("shark", town))],
		["Forway's tax", "%d%% of what you earn" % roundi(float(place.tax) * 100.0)],
		["Nearest office", "%s km away" % Balls.number(Mods.nearest_office(g, town))],
	]
	add_child(Ui.card(facts.map(func(f: Array) -> Control: return Ui.row([Ui.text(f[0], 14, Ui.DIM), Ui.label(f[1], 14, Ui.INK_LIGHT, "bold")]))))
	add_child(buy(func() -> String: return "Open an office", func() -> float: return Lending.open_cost(Game.g, town), func() -> void:
		if Lending.open_office(Game.g, town):
			Sound.play("open")
			Toasts.say("Open for business in %s" % Vraki.town(town).name, Ui.GOLD), Ui.RAISED))


# ---------------------------------------------------------------- your office

func _office() -> void:
	if _view == null:
		_view = TownView.of(town)
		_view.custom_minimum_size.y = clampf(get_viewport_rect().size.y * 0.38, 236.0, 400.0)
		_view.tapped.connect(_tap)
	add_child(_view)
	_view.chosen = _shop
	if _shop >= 0:
		_shop_card()
	add_child(_all_button())
	var place := Vraki.town(town)
	var row := Ui.row([])
	if int(Game.g.towns[town].level) < int(place.levels):
		row.add_child(buy(
			func() -> String: return "Better office (%d)" % (int(Game.g.towns[town].level) + 1),
			func() -> float: return Lending.level_cost(Game.g, town),
			func() -> void:
				if Lending.level_up(Game.g, town):
					Sound.play("bigger")))
	if not Game.g.towns[town].clerk:
		row.add_child(buy(func() -> String: return "Hire a clerk", func() -> float: return Lending.clerk_cost(Game.g, town), func() -> void:
			if Lending.hire_clerk(Game.g, town):
				Sound.play("clerk")
				Toasts.say("The clerk collects and lends by itself now")))
	if row.get_child_count() > 0:
		add_child(row)
	add_child(_terms())
	_meters()
	add_child(said(func() -> String:
		var t: Dictionary = Game.g.towns[town]
		var words := "%d of %d borrowers. A loan here is %s." % [(t.shops as Array).size(), int(Vraki.town(town).borrowers), Balls.words(Lending.loan_size(Game.g, town))]
		return words + (" The clerk collects, lends again and sells extensions." if t.clerk else " Every new level brings another borrower and bigger loans."), 13, Ui.DIM, "text", true))


## Collects what's ready, or lends to whoever isn't borrowing.
func _all_button() -> Button:
	var b := Ui.main_button("", func() -> void: Game.act(func() -> void:
		var ready_ := _count("ready")
		if ready_ > 0:
			var got := 0.0
			Sound.play("pour" if ready_ > 1 else "collect")
			for i in (Game.g.towns[town].shops as Array).size():
				if Game.g.towns[town].shops[i].s == "ready":
					got += _collect(i)
		else:
			if Lending.lend_all(Game.g, town) > 0:
				Sound.play("lend")))
	live(func() -> void:
		var ready_ := _count("ready")
		var idle := _count("idle")
		var size_ := Lending.loan_size(Game.g, town)
		b.disabled = ready_ == 0 and (idle == 0 or Lending.free_money(Game.g) < size_)
		if ready_ > 0:
			b.text = "Collect %d and lend again" % ready_
		elif idle > 0:
			b.text = "Lend to %d: %s each" % [idle, Balls.words(size_)]
		else:
			b.text = "Next loan due in %s" % _next_due())
	return b


func _count(state: String) -> int:
	return (Game.g.towns[town].shops as Array).filter(func(s: Dictionary) -> bool: return s.s == state).size()


func _next_due() -> String:
	var least := Lending.NEVER
	for s: Dictionary in Game.g.towns[town].shops:
		if s.s == "out":
			least = mini(least, int(s.d) - int(Game.g.day))
	return VrakiDate.span(maxi(0, least)) if least < Lending.NEVER else "a while"


func _terms() -> Control:
	var g := Game.g
	var allowed := Lending.terms_allowed(g)
	var row := Ui.row([], 6)
	for terms: String in Lending.TERMS:
		var on: bool = g.towns[town].terms == terms
		var b := Ui.button("%s\n%s a day" % [terms.capitalize(), Ui.percent(Lending.rate(terms, town))], func() -> void:
			Game.act(func() -> void: Lending.set_terms(Game.g, town, terms)), Ui.lane_color(terms) if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT)
		b.disabled = not terms in allowed
		row.add_child(b)
	var about: String = {
		"fair": "People bring the money themselves, borrow more, and come to like you.",
		"neutral": "Forway's own rate. Somebody has to collect it.",
		"shark": "The most money, if you chase it. Four in ten don't pay on the day.",
	}[g.towns[town].terms]
	if allowed.size() < 3:
		about += " Your backer only allows %s terms." % " and ".join(allowed)
	return Ui.column([row, Ui.text(about, 13, Ui.DIM)], 4)


func _meters() -> void:
	var region: String = Vraki.town(town).region
	for m: Array in [
		["Debt", func() -> float: return float(Game.g.towns[town].strain) * 2.0, Ui.BAD, func() -> String: return "%d%% of 50%%" % roundi(Game.g.towns[town].strain)],
		["Trust", func() -> float: return float(Game.g.towns[town].loyalty) * 100.0, Ui.GOOD, func() -> String: return "%d%%" % roundi(float(Game.g.towns[town].loyalty) * 100.0)],
		["Ire", func() -> float: return Forway.ire(Game.g, region), Ui.GOLD, func() -> String: return "%d of 100" % roundi(Forway.ire(Game.g, region))],
	]:
		var name_ := Ui.label(m[0], 13, Ui.DIM)
		name_.custom_minimum_size.x = 38
		var bar := Ui.bar(0.0, m[2])
		var value := Ui.label("", 13, Ui.INK_LIGHT, "bold")
		value.custom_minimum_size.x = 74
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		live(func() -> void:
			bar.value = m[1].call()
			value.text = m[3].call())
		add_child(Ui.row([name_, bar, value]))
	if float(Game.g.towns[town].strain) >= float(Lending.eco().strain.worries_at):
		add_child(Ui.text("At half of what the town earns, Forway sends a battalion and your office is gone. Lend on fairer terms until this falls.", 13, Ui.BAD))


# ---------------------------------------------------------------- one shop

func _tap(i: int) -> void:
	var t: Dictionary = Game.g.towns[town]
	if i >= (t.shops as Array).size():
		_shop = -1
		Sound.play("tap")
		Toasts.say("Nobody borrows here yet. A better office brings the next one.")
		rebuild()
		return
	match str(t.shops[i].s):
		"ready":
			_shop = -1
			Sound.play("collect")
			Game.act(func() -> void: _collect(i))
			rebuild()
		"idle":
			_shop = -1
			Game.act(func() -> void:
				if Lending.lend(Game.g, town, i):
					Sound.play("lend")
				else:
					Toasts.say("Not enough money for a loan of %s" % Balls.words(Lending.loan_size(Game.g, town)), Ui.BAD))
			rebuild()
		_:
			Sound.play("tap")
			_shop = -1 if _shop == i else i
			rebuild()


func _collect(i: int) -> float:
	var brought := float(Game.g.towns[town].shops[i].o)
	var got := Lending.collect(Game.g, town, i)
	if _view != null:
		_view.pop(i, "+" + Ui.short(brought), Ui.PAPER)
	return got


func _shop_card() -> void:
	var g := Game.g
	var s: Dictionary = g.towns[town].shops[_shop]
	var i := _shop
	var day := int(g.day)
	match str(s.s):
		"out":
			add_child(Ui.card([
				Ui.text("%s loan" % str(s.t).capitalize(), 15, Ui.lane_color(s.t), "bold"),
				said(func() -> String:
					var o: Dictionary = Game.g.towns[town].shops[i]
					if o.s != "out":
						return ""
					return "Owes %s now, and it grows %s a day. Due in %s.%s" % [Balls.words(Lending.owed(o, int(Game.g.day))), Ui.percent(float(o.r)), VrakiDate.span(maxi(0, int(o.d) - int(Game.g.day))), " Extended %d times." % int(o.x) if int(o.x) > 0 else ""], 14, Ui.INK_LIGHT, "text", true)]))
		"late":
			_late_card(s, i)
		"shut":
			add_child(Ui.card([Ui.text("Boarded up. Somebody else may open here in %s." % VrakiDate.span(maxi(1, int(s.d) - day)), 14)]))
		"rival":
			var who := Backers.rival(g, VrakiDate.year(day))
			add_child(Ui.card([Ui.text("%s bought this loan. The shop is theirs for another %s." % [who.get("name", "Another lender"), VrakiDate.span(maxi(1, int(s.d) - day))], 14)]))


func _late_card(s: Dictionary, i: int) -> void:
	var g := Game.g
	var rules := Mods.rules(g)
	var day := int(g.day)
	var words := said(func() -> String:
		var o: Dictionary = Game.g.towns[town].shops[i]
		if o.s != "late":
			return ""
		return "Late, and owes %s. They leave town in %s." % [Balls.words(Lending.owed(o, int(Game.g.day)) * (1.0 - float(o.k))), VrakiDate.span(maxi(1, int(o.l) + int(Lending.eco().late.flees_after) - int(Game.g.day)))], 14, Ui.INK_LIGHT, "text", true)
	var pieces: Array = [words]
	var first := Ui.row([], 6)
	if Lending.can_extend(g, s):
		var price := Lending.extension_price(s, day)
		first.add_child(Ui.button("Another month\n%s" % ("free" if price <= 0.0 else "+" + Balls.words(price)), func() -> void: _deal(i, func() -> String:
			var got := Lending.extension_price(Game.g.towns[town].shops[i], int(Game.g.day))
			if Lending.extend(Game.g, town, i):
				Sound.play("extend")
				_view.pop(i, "+" + Ui.short(got) if got > 0.0 else "OK", Ui.GOLD)
				return ""
			Sound.play("no")
			return "They can't pay for another month.")))
	elif s.get("f", false):
		pieces.append(Ui.text("They can't pay for another month.", 13, Ui.DIM))
	if not rules.get("no_knocking", false):
		first.add_child(Ui.button("Knock on the door", func() -> void: _deal(i, func() -> String:
			Sound.play("knock")
			var got := Lending.knock(Game.g, town, i)
			_view.pop(i, "+" + Ui.short(got), Ui.GOLD)
			return "")))
	pieces.append(first)
	var second := Ui.row([], 6)
	if not rules.get("no_seizing", false):
		second.add_child(Ui.button("Take the shop", func() -> void: _deal(i, func() -> String:
			Sound.play("seize")
			var got := Lending.seize(Game.g, town, i)
			_view.pop(i, "+" + Ui.short(got), Ui.BAD)
			return "The shop is boarded up. The whole street saw it."), Color("6b2f33")))
	second.add_child(Ui.button("Forgive it", func() -> void: _deal(i, func() -> String:
		Sound.play("forgive")
		Lending.forgive(Game.g, town, i)
		return "Forgiven. People will talk about it."), Color("2f5a41")))
	pieces.append(second)
	add_child(Ui.card(pieces, Ui.RAISED, Ui.SHARK))


func _deal(i: int, what: Callable) -> void:
	if Game.g.towns[town].shops[i].s != "late":
		return
	var said_: String = Game.act(what)
	if said_ != "":
		Toasts.say(said_)
	if not Game.g.towns.has(town) or Game.g.towns[town].shops[i].s != "late":
		_shop = -1
	rebuild()


# ---------------------------------------------------------------- whose ground

func _who() -> void:
	var year := VrakiDate.year(int(Game.g.day))
	var here := Vraki.factions_in(town, year)
	if here.is_empty():
		return
	var pieces: Array = [Ui.text("Who's here in %d" % year, 13, Ui.DIM)]
	for h: Array in here.slice(0, 5):
		var f := Vraki.faction(h[0])
		var dot := ColorRect.new()
		dot.color = Color(str(f.color))
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = SIZE_SHRINK_CENTER
		pieces.append(Ui.row([dot, Ui.text(f.name, 14), Ui.label(["", "present", "strong", "run it"][clampi(roundi(h[1]), 1, 3)], 13, Ui.DIM)]))
	if Mods.on_ground(Game.g, town):
		pieces.append(Ui.text("Your backer's people live here, so loans are %d%% bigger." % roundi(float(Db.data("economy").ground_bonus) * 100.0), 13, Ui.GOOD))
	add_child(Ui.card(pieces))
