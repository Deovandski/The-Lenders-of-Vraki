class_name TownSheet
extends Sheet
## One town: the picture of it, what people owe, and what the office can do.

signal go_to(town: String)
## "See it on the map": the map glides into the town.
signal on_map(town: String)
## A number floated up from a shop: the map shows it too.
signal popped(town: String, shop: int, text: String, color: Color)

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
	var head := Ui.row([Ui.title(Vraki.town_name(town), 24)])
	head.add_child(Sign.button("map", Words.say("See it on the map"), func() -> void: on_map.emit(town)))
	if g.towns.size() > 1 and open:
		for step in [-1, 1]:
			var b := Ui.button("‹" if step < 0 else "›", _tour.bind(step))
			b.size_flags_horizontal = SIZE_SHRINK_END
			b.custom_minimum_size.x = Ui.TAP
			head.add_child(b)
	add_child(head)
	add_child(Ui.text(_what(place), 13, Ui.DIM))
	if open:
		_office()
	else:
		_not_open()
	_who()


## "City in the Sanbi Region, 12.5K people".
static func _what(place: Dictionary) -> String:
	var values := {"region": Vraki.region_name(place.region), "people": Balls.number(place.pop)}
	var counted: bool = float(place.pop) > 0.0
	match str(place.kind):
		"kingdom":
			return Words.say("Kingdom in the {region}, {people} people", values) if counted else Words.say("Kingdom in the {region}", values)
		"city":
			return Words.say("City in the {region}, {people} people", values) if counted else Words.say("City in the {region}", values)
	return Words.say("Village in the {region}", values)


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
		[Words.say("Borrowers"), Words.say("up to {n}", {"n": int(place.borrowers)})],
		[Words.say("A usual loan"), Balls.words(float(place.size) * float(g.renown) * Mods.mult(g, "size", town))],
		[Words.say("Shark rate here"), Words.say("{rate} a day", {"rate": Words.percent(Lending.rate("shark", town))})],
		[Words.say("Forway's tax"), Words.say("{share} of what you earn", {"share": Words.percent(float(place.tax))})],
		[Words.say("Nearest office"), Words.say("{n} km away", {"n": Balls.number(Mods.nearest_office(g, town))})],
	]
	add_child(Ui.card(facts.map(func(f: Array) -> Control: return Ui.row([Ui.text(f[0], 14, Ui.DIM), Ui.label(f[1], 14, Ui.INK_LIGHT, "bold")]))))
	add_child(buy(func() -> String: return Words.say("Open an office"), func() -> float: return Lending.open_cost(Game.g, town), func() -> void:
		if Lending.open_office(Game.g, town):
			Sound.play("open")
			Toasts.say(Words.say("Open for business in {town}", {"town": Vraki.town_name(town)}), Ui.GOLD), Ui.RAISED))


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
			func() -> String: return Words.say("Better office ({level})", {"level": int(Game.g.towns[town].level) + 1}),
			func() -> float: return Lending.level_cost(Game.g, town),
			func() -> void:
				if Lending.level_up(Game.g, town):
					Sound.play("bigger")))
	if not Game.g.towns[town].clerk:
		row.add_child(buy(func() -> String: return Words.say("Hire a clerk"), func() -> float: return Lending.clerk_cost(Game.g, town), func() -> void:
			if Lending.hire_clerk(Game.g, town):
				Sound.play("clerk")
				Toasts.say(Words.say("The clerk collects and lends by itself now"))))
	if row.get_child_count() > 0:
		add_child(row)
	add_child(_terms())
	_meters()
	add_child(said(func() -> String:
		var t: Dictionary = Game.g.towns[town]
		return Words.join([
			Words.say("{n} of {all} borrowers.", {"n": (t.shops as Array).size(), "all": int(Vraki.town(town).borrowers)}),
			Words.say("A loan here is {money}.", {"money": Balls.words(Lending.loan_size(Game.g, town))}),
			Words.say("The clerk collects, lends again and sells extensions.") if t.clerk else Words.say("Every new level brings another borrower and bigger loans.")]), 13, Ui.DIM, "text", true))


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
			b.text = Words.count("Collect {n} and lend again", "Collect {n} and lend again", ready_)
		elif idle > 0:
			b.text = Words.count("Lend to {n}: {money} each", "Lend to {n}: {money} each", idle, {"money": Balls.words(size_)})
		else:
			b.text = _next_due())
	return b


func _count(state: String) -> int:
	return (Game.g.towns[town].shops as Array).filter(func(s: Dictionary) -> bool: return s.s == state).size()


func _next_due() -> String:
	var least := Lending.NEVER
	for s: Dictionary in Game.g.towns[town].shops:
		if s.s == "out":
			least = mini(least, int(s.d) - int(Game.g.day))
	return Words.say("Next loan due {when}", {"when": VrakiDate.ahead(maxi(0, least))}) if least < Lending.NEVER else Words.say("Next loan due in a while")


func _terms() -> Control:
	var g := Game.g
	var allowed := Lending.terms_allowed(g)
	var row := Ui.row([], 6)
	for terms: String in Lending.TERMS:
		var on: bool = g.towns[town].terms == terms
		var b := Ui.button(BackerCard.lane_name(terms) + "\n" + Words.say("{rate} a day", {"rate": Words.percent(Lending.rate(terms, town))}), func() -> void:
			Game.act(func() -> void: Lending.set_terms(Game.g, town, terms)), Ui.lane_color(terms) if on else Ui.RAISED, Ui.INK if on else Ui.INK_LIGHT)
		b.disabled = not terms in allowed
		row.add_child(b)
	var about: String = {
		"fair": Words.say("People bring the money themselves, borrow more, and come to like you."),
		"neutral": Words.say("Forway's own rate. Somebody has to collect it."),
		"shark": Words.say("The most money, if you chase it. Four in ten don't pay on the day."),
	}[g.towns[town].terms]
	if allowed.size() < 3:
		about = Words.join([about, _only(allowed)])
	return Ui.column([row, Ui.text(about, 13, Ui.DIM)], 4)


## Which terms a backer allows, when it isn't all three.
static func _only(allowed: Array) -> String:
	match allowed:
		["fair"]: return Words.say("Your backer only allows fair terms.")
		["neutral"]: return Words.say("Your backer only allows neutral terms.")
		["shark"]: return Words.say("Your backer only allows shark terms.")
		["fair", "neutral"]: return Words.say("Your backer only allows fair and neutral terms.")
		["fair", "shark"]: return Words.say("Your backer only allows fair and shark terms.")
	return Words.say("Your backer only allows neutral and shark terms.")


func _meters() -> void:
	var region: String = Vraki.town(town).region
	for m: Array in [
		# i18n: How deep the town is in debt. A short word: there's little room
		[Words.say("Debt"), func() -> float: return float(Game.g.towns[town].strain) * 2.0, Ui.BAD, func() -> String: return Words.say("{n} of {all}", {"n": Words.percent(roundf(Game.g.towns[town].strain) / 100.0), "all": Words.percent(0.5)})],
		# i18n: How much the town trusts the lender. A short word
		[Words.say("Trust"), func() -> float: return float(Game.g.towns[town].loyalty) * 100.0, Ui.GOOD, func() -> String: return Words.percent(roundf(float(Game.g.towns[town].loyalty) * 100.0) / 100.0)],
		[Words.say("Ire"), func() -> float: return Forway.ire(Game.g, region), Ui.GOLD, func() -> String: return Words.say("{n} of {all}", {"n": roundi(Forway.ire(Game.g, region)), "all": 100})],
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
		add_child(Ui.text(Words.say("At half of what the town earns, Forway sends a battalion and your office is gone. Lend on fairer terms until this falls."), 13, Ui.BAD))


# ---------------------------------------------------------------- one shop

func _tap(i: int) -> void:
	var t: Dictionary = Game.g.towns[town]
	if i >= (t.shops as Array).size():
		_shop = -1
		Sound.play("tap")
		Toasts.say(Words.say("Nobody borrows here yet. A better office brings the next one."))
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
					Toasts.say(Words.say("Not enough money for a loan of {money}", {"money": Balls.words(Lending.loan_size(Game.g, town))}), Ui.BAD))
			rebuild()
		_:
			Sound.play("tap")
			_shop = -1 if _shop == i else i
			rebuild()


func _collect(i: int) -> float:
	var brought := float(Game.g.towns[town].shops[i].o)
	var got := Lending.collect(Game.g, town, i)
	_pop(i, "+" + Ui.short(brought), Ui.PAPER)
	return got


func _pop(i: int, words: String, color: Color) -> void:
	if _view != null:
		_view.pop(i, words, color)
	popped.emit(town, i, words, color)


## A shop pressed on the map. True when there's something to decide, so the
## page has to be seen.
func press(shop: int) -> bool:
	_shop = -1
	_tap(shop)
	return _shop >= 0


func _shop_card() -> void:
	var g := Game.g
	var s: Dictionary = g.towns[town].shops[_shop]
	var i := _shop
	var day := int(g.day)
	match str(s.s):
		"out":
			add_child(Ui.card([
				Ui.text(_loan_name(s.t), 15, Ui.lane_color(s.t), "bold"),
				said(func() -> String:
					var o: Dictionary = Game.g.towns[town].shops[i]
					if o.s != "out":
						return ""
					return Words.join([
						Words.say("Owes {money} now, and it grows {rate} a day.", {"money": Balls.words(Lending.owed(o, int(Game.g.day))), "rate": Words.percent(float(o.r))}),
						# i18n: When the loan has to be paid back: "in 12 days"
						Words.say("Due {when}.", {"when": VrakiDate.ahead(maxi(0, int(o.d) - int(Game.g.day)))}),
						Words.count("Extended {n} time.", "Extended {n} times.", int(o.x)) if int(o.x) > 0 else ""]), 14, Ui.INK_LIGHT, "text", true)]))
		"late":
			_late_card(s, i)
		"shut":
			add_child(Ui.card([Ui.text(Words.say("Boarded up. Somebody else may open here {when}.", {"when": VrakiDate.ahead(maxi(1, int(s.d) - day))}), 14)]))
		"rival":
			var who := Backers.rival(g, VrakiDate.year(day))
			add_child(Ui.card([Ui.text(Words.say("{rival} bought this loan. The shop is theirs for another {time}.", {"rival": Backers.name_of(who.id) if not who.is_empty() else Words.say("Another lender"), "time": VrakiDate.span(maxi(1, int(s.d) - day))}), 14)]))


static func _loan_name(terms: String) -> String:
	match terms:
		"fair": return Words.say("Fair loan")
		"neutral": return Words.say("Neutral loan")
	return Words.say("Shark loan")


func _late_card(s: Dictionary, i: int) -> void:
	var g := Game.g
	var rules := Mods.rules(g)
	var day := int(g.day)
	var words := said(func() -> String:
		var o: Dictionary = Game.g.towns[town].shops[i]
		if o.s != "late":
			return ""
		return Words.say("Late, and owes {money}. They leave town {when}.", {"money": Balls.words(Lending.owed(o, int(Game.g.day)) * (1.0 - float(o.k))), "when": VrakiDate.ahead(maxi(1, int(o.l) + int(Lending.eco().late.flees_after) - int(Game.g.day)))}), 14, Ui.INK_LIGHT, "text", true)
	var pieces: Array = [words]
	var first := Ui.row([], 6)
	if Lending.can_extend(g, s):
		var price := Lending.extension_price(s, day)
		# i18n: free: this costs nothing. +{money}: what the borrower pays for another month
		var pays := Words.say("free") if price <= 0.0 else Words.say("+{money}", {"money": Balls.words(price)})
		first.add_child(Ui.button(Words.say("Another month") + "\n" + pays, func() -> void: _deal(i, func() -> String:
			var got := Lending.extension_price(Game.g.towns[town].shops[i], int(Game.g.day))
			if Lending.extend(Game.g, town, i):
				Sound.play("extend")
				_pop(i, "+" + Ui.short(got) if got > 0.0 else Words.say("OK"), Ui.GOLD)
				return ""
			Sound.play("no")
			return Words.say("They can't pay for another month."))))
	elif s.get("f", false):
		pieces.append(Ui.text(Words.say("They can't pay for another month."), 13, Ui.DIM))
	if not rules.get("no_knocking", false):
		first.add_child(Ui.button(Words.say("Knock on the door"), func() -> void: _deal(i, func() -> String:
			Sound.play("knock")
			var got := Lending.knock(Game.g, town, i)
			_pop(i, "+" + Ui.short(got), Ui.GOLD)
			return "")))
	pieces.append(first)
	var second := Ui.row([], 6)
	if not rules.get("no_seizing", false):
		second.add_child(Ui.button(Words.say("Take the shop"), func() -> void: _deal(i, func() -> String:
			Sound.play("seize")
			var got := Lending.seize(Game.g, town, i)
			_pop(i, "+" + Ui.short(got), Ui.BAD)
			return Words.say("The shop is boarded up. The whole street saw it.")), Color("6b2f33")))
	second.add_child(Ui.button(Words.say("Forgive it"), func() -> void: _deal(i, func() -> String:
		Sound.play("forgive")
		Lending.forgive(Game.g, town, i)
		return Words.say("Forgiven. People will talk about it.")), Color("2f5a41")))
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
	var pieces: Array = [Ui.text(Words.say("Who's here in {year}", {"year": year}), 13, Ui.DIM)]
	# i18n: How strong a faction is in a town: it's there, it's strong, or it runs the town
	var strengths := [Words.say("present"), Words.say("strong"), Words.say("run it")]
	for h: Array in here.slice(0, 5):
		var f := Vraki.faction(h[0])
		var dot := ColorRect.new()
		dot.color = Color(str(f.color))
		dot.custom_minimum_size = Vector2(10, 10)
		dot.size_flags_vertical = SIZE_SHRINK_CENTER
		pieces.append(Ui.row([dot, Ui.text(Words.named(f.name), 14), Ui.label(strengths[clampi(roundi(h[1]), 1, 3) - 1], 13, Ui.DIM)]))
	if Mods.on_ground(Game.g, town):
		pieces.append(Ui.text(Words.say("Your backer's people live here, so loans are {share} bigger.", {"share": Words.percent(float(Db.data("economy").ground_bonus))}), 13, Ui.GOOD))
	add_child(Ui.card(pieces))
