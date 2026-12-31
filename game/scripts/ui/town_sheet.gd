class_name TownSheet
extends Sheet
## One town: what people owe, and what the office can do. The first lines are
## the ones that matter now; what everything means is in the chips and in the
## panels that open. The town itself is on the map, beside this page or above it
## (scripts/map/town_layer.gd).

signal go_to(town: String)
## "See it on the map": the map glides into the town.
signal on_map(town: String)
## Somebody's face was pressed.
signal on_rival(id: String)
## Money that comes out of a shop, or a word about it, to show over the shop.
signal popped(town: String, shop: int, text: String, color: Color)

var town := ""
var _shop := -1
## The pieces the guide points at, by its quests' names (Guide).
var spots := {}


func show_town(id: String) -> void:
	if id == town:
		return
	town = id
	_shop = -1
	if is_node_ready():
		rebuild()


## Which shop the page is about, or -1.
func shop() -> int:
	return _shop


func forget_shop() -> void:
	_shop = -1


func shape() -> Variant:
	if Vraki.town(town).is_empty():
		town = Game.g.towns.keys()[0]
	var t: Dictionary = Game.g.towns.get(town, {})
	if t.is_empty():
		return [town, Lending.can_open(Game.g, town)]
	return [town, t.terms, t.clerk, Effects.town(Game.g, town).map(func(e: Dictionary) -> String: return e.kind), VrakiDate.year(int(Game.g.day)), _shop, (t.shops as Array).size(), t.shops[_shop].s if _shop >= 0 and _shop < t.shops.size() else "", BorrowerCard.shape(t.shops[_shop]) if _shop >= 0 and _shop < t.shops.size() else [], int(t.level) >= int(Vraki.town(town).levels), Game.g.backer, Rivals.in_town(Game.g, town).map(func(id: String) -> String: return id + Rivals.stance(Game.g, id)), StewardCard.shape(Game.g, town), _borrows()]


func build() -> void:
	spots = {}
	var g := Game.g
	var place := Vraki.town(town)
	var open: bool = g.towns.has(town)
	var head := Ui.row([Ui.title(Vraki.town_name(town), 24)])
	head.add_child(Glyph.button("pin", Words.say("See it on the map"), func() -> void: on_map.emit(town)))
	if g.towns.size() > 1 and open:
		for step in [-1, 1]:
			var b := Ui.button("‹" if step < 0 else "›", _tour.bind(step))
			b.size_flags_horizontal = SIZE_SHRINK_END
			b.custom_minimum_size.x = Ui.TAP
			head.add_child(b)
	add_child(head)
	var chips: Array = [{"icon": "office", "name": _kind_name(place.kind), "about": _what(place)}]
	if float(place.pop) > 0.0:
		chips.append({"kind": "crowd", "value": Balls.number(place.pop), "small": true})
	if open:
		chips.append({"kind": "borrowers", "small": true, "value": Words.say("{n} of {all}", {"n": (g.towns[town].shops as Array).size(), "all": int(place.borrowers)})})
	add_child(_weather(Chip.rows(chips + Effects.town(g, town))))
	if open:
		_trouble()
		_office()
	else:
		_not_open()
	_rivals()
	_who()
	_history()
	_words()


## The weather, last in the row. The chip is only made again when the weather is
## another one.
func _weather(row: HFlowContainer) -> HFlowContainer:
	var shown := [null, ""]
	live(func() -> void:
		var now := Skies.of(town)
		if now.is_empty():
			return
		# i18n: How warm it is, in degrees Celsius
		var warm := Words.say("{n} ºC", {"n": roundi(now.temp)})
		if now.kind != shown[1]:
			if shown[0] != null:
				shown[0].queue_free()
			shown[0] = Chip.of({"kind": "weather-" + str(now.kind), "small": true, "more": [Words.say("The weather comes with the date. It only changes how the towns look, never what people owe.")]})
			shown[1] = now.kind
			row.add_child(shown[0])
		shown[0].value = warm)
	return row


static func _kind_name(kind: String) -> String:
	match kind:
		"kingdom": return Words.say("Kingdom")
		"city": return Words.say("City")
	return Words.say("Village")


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
	var usual := float(place.size) * float(g.renown) * Mods.mult(g, "size", town)
	add_child(Chip.rows([
		{"kind": "borrowers", "value": str(int(place.borrowers))},
		{"kind": "loan", "pearls": usual, "value": Ui.short(usual)},
		{"kind": "tax", "value": Words.percent(float(place.tax))},
		{"kind": "distance", "value": Words.say("{n} km", {"n": Balls.number(Mods.nearest_office(g, town))})},
	] + Lending.terms_allowed(g).map(func(t: String) -> Dictionary: return {"kind": "loan-" + t, "name": BackerCard.lane_name(t), "value": Words.percent(Lending.rate(t, town)), "more": [Words.say("{rate} a day", {"rate": Words.percent(Lending.rate(t, town))})]})))
	add_child(buy(func() -> String: return Words.say("Open an office"), func() -> float: return Lending.open_cost(Game.g, town), func() -> void:
		if Lending.open_office(Game.g, town):
			Sound.play("open")
			Toasts.say(Words.say("Open for business in {town}", {"town": Vraki.town_name(town)}), Ui.GOLD), Ui.RAISED, "key"))


# ---------------------------------------------------------------- your office

func _office() -> void:
	if _shop >= 0:
		_shop_card()
	spots.lend = _all_button()
	add_child(spots.lend)
	if _borrows() > 0:
		# i18n: A button. It opens what the house owes to others, and what it could borrow from them
		spots.broke = Act.make(Words.say("What you owe") if _borrows() == 1 else Words.say("Borrow money"), func() -> void: _borrow(), [], Ui.RAISED, "coins")
		add_child(spots.broke)
	var place := Vraki.town(town)
	var row := Ui.row([])
	if int(Game.g.towns[town].level) < int(place.levels):
		spots.bigger = buy(
			func() -> String: return Words.say("Better office ({level})", {"level": int(Game.g.towns[town].level) + 1}),
			func() -> float: return Lending.level_cost(Game.g, town),
			func() -> void:
				if Lending.level_up(Game.g, town):
					Sound.play("bigger"),
			Ui.RAISED, "up")
		row.add_child(spots.bigger)
	if not Lending.minded(Game.g, town):
		row.add_child(buy(func() -> String: return Words.say("Hire a clerk"), func() -> float: return Lending.clerk_cost(Game.g, town), func() -> void:
			if Lending.hire_clerk(Game.g, town):
				Sound.play("clerk")
				Toasts.say(Words.say("The clerk collects and lends by itself now")), Ui.RAISED, "hat"))
	if row.get_child_count() > 0:
		add_child(row)
	spots.terms = _terms()
	add_child(spots.terms)
	_meters()
	var steward := StewardCard.on_town(self, town)
	if steward != null:
		spots.steward = steward
		add_child(steward)
	add_child(Ui.button(Words.say("Who borrows here"), func() -> void: BorrowersList.open(self, town)))


## 2 when somebody here waits for a loan and there isn't enough for it, 1 when the house has a debt, or 0.
func _borrows() -> int:
	var g := Game.g
	if _count("idle") > 0 and Lending.free_money(g) < Lending.loan_size(g, town):
		return 2
	return 1 if float(g.forway.loan) > 0.0 or not Debts.now(g).is_empty() else 0


func _borrow() -> void:
	BorrowCard.open(get_tree().current_scene)


## Collects what's ready, or lends to whoever isn't borrowing.
func _all_button() -> Act:
	var b := Act.make("", func() -> void: Game.act(func() -> void:
		var ready_ := _count("ready")
		if ready_ > 0:
			var got := 0.0
			Sound.play("pour" if ready_ > 1 else "collect")
			for i in (Game.g.towns[town].shops as Array).size():
				if Game.g.towns[town].shops[i].s == "ready":
					got += _collect(i)
		else:
			if Lending.lend_all(Game.g, town) > 0:
				Sound.play("lend")), [], Ui.GOLD, "", Ui.INK)
	live(func() -> void:
		var ready_ := _count("ready")
		var idle := _count("idle")
		var size_ := Lending.next_loan(Game.g, town)
		if size_ >= 1.0 and size_ < Lending.loan_size(Game.g, town):
			idle = mini(idle, 1)   # the last there is goes to one of them
		b.disabled = ready_ == 0 and (idle == 0 or size_ < 1.0 or Lending.free_money(Game.g) < size_)
		if ready_ > 0:
			var waits := 0.0
			for s: Dictionary in Game.g.towns[town].shops:
				waits += float(s.o) if s.s == "ready" else 0.0
			b.say(Words.count("Collect {n} and lend again", "Collect {n} and lend again", ready_))
			b.show_marks([{"pearls": waits, "value": Balls.change(waits)}])
		elif idle > 0:
			b.say(Words.count("Lend to {n}", "Lend to {n}", idle))
			# i18n: What each of them gets: "3.3 each", with the ball drawn before it
			b.show_marks([{"pearls": size_, "value": Words.say("{n} each", {"n": Ui.short(size_)}) if idle > 1 else Ui.short(size_)}])
		else:
			b.say(_next_due())
			b.show_marks([])
		b.queue_redraw())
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
		var b := Act.make(BackerCard.lane_name(terms), func() -> void:
			Game.act(func() -> void:
				Tutorial.chose(Game.g)
				Stewards.set_terms(Game.g, town, terms)), [{"icon": "percent", "value": Words.say("{rate} a day", {"rate": Words.percent(Lending.rate(terms, town))})}], Ui.lane_color(terms) if on else Ui.RAISED, "", Ui.INK if on else Ui.INK_LIGHT)
		b.disabled = not terms in allowed
		row.add_child(b)
	var chips := Effects.terms(g, town, g.towns[town].terms)
	if allowed.size() < 3:
		chips.append({"icon": "ban", "name": Backers.name_of(g.backer), "about": _only(allowed)})
	var all := Chip.rows(chips)
	for c: Chip in StewardCard.who_chose(town):
		all.add_child(c)
	return Ui.column([row, all], 6)


## What each of the terms means, in words.
static func _terms_words(terms: String) -> String:
	match terms:
		"fair": return Words.say("People bring the money themselves, borrow more, and come to like you.")
		"neutral": return Words.say("Forway's own rate. Somebody has to collect it.")
	return Words.say("The most money, if you chase it. Four in ten don't pay on the day.")


## Which terms a backer allows, when it isn't all three.
static func _only(allowed: Array) -> String:
	match allowed:
		["fair"]: return Words.say("Your backer only allows fair terms.")
		["neutral"]: return Words.say("Your backer only allows neutral terms.")
		["shark"]: return Words.say("Your backer only allows shark terms.")
		["fair", "neutral"]: return Words.say("Your backer only allows fair and neutral terms.")
		["fair", "shark"]: return Words.say("Your backer only allows fair and shark terms.")
	return Words.say("Your backer only allows neutral and shark terms.")


## How deep in debt, how trusting and how angry: a chip that says what it is,
## a bar with lines where something happens, and the number.
func _meters() -> void:
	var region: String = Vraki.town(town).region
	var ire: Dictionary = Forway.rules()
	var rows: Array = []
	for m: Array in [
		["debt", func() -> float: return float(Game.g.towns[town].strain) * 2.0, Ui.BAD, func() -> String: return Words.say("{n} of {all}", {"n": Words.percent(roundf(Game.g.towns[town].strain) / 100.0), "all": Words.percent(0.5)}), [float(Lending.eco().strain.worries_at) * 2.0]],
		["trust", func() -> float: return float(Game.g.towns[town].loyalty) * 100.0, Ui.GOOD, func() -> String: return Words.percent(roundf(float(Game.g.towns[town].loyalty) * 100.0) / 100.0), []],
		["ire", func() -> float: return Forway.ire(Game.g, region), Ui.GOLD, func() -> String: return Words.say("{n} of {all}", {"n": roundi(Forway.ire(Game.g, region)), "all": 100}), [float(ire.raid.from), float(ire.signature.at)]],
	]:
		rows.append(meter(Chip.make(m[0]), m[1], m[2], m[3], m[4]))
	add_child(Ui.column(rows, 5))


func meter(what: Chip, share: Callable, color: Color, words: Callable, marks: Array = []) -> HBoxContainer:
	what.custom_minimum_size.x = maxf(what.custom_minimum_size.x, 84.0)
	var bar := Ui.marked_bar(marks, color)
	var value := Ui.label("", 13, Ui.INK_LIGHT, "bold")
	value.custom_minimum_size.x = 70
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	live(func() -> void:
		bar.value = share.call()
		value.text = words.call())
	return Ui.row([what, bar, value])


# ---------------------------------------------------------------- one shop

## A shop was pressed: lends, collects, or opens its card. True when there is
## something to decide.
func press(i: int) -> bool:
	var t: Dictionary = Game.g.towns[town]
	var chosen := _shop
	_shop = -1
	if i >= (t.shops as Array).size():
		Sound.play("tap")
		Toasts.say(Words.say("Nobody borrows here yet. A better office brings the next one."))
	else:
		match str(t.shops[i].s):
			"ready":
				Sound.play("collect")
				Game.act(func() -> void: _collect(i))
			"idle":
				Game.act(func() -> void:
					if Lending.lend(Game.g, town, i):
						Sound.play("lend")
					else:
						Toasts.say(Words.say("Not enough money for a loan of {money}", {"money": Balls.words(Lending.loan_size(Game.g, town))}), Ui.BAD)
						if Debts.dry(Game.g):
							_borrow())
			_:
				Sound.play("tap")
				_shop = -1 if chosen == i else i
	rebuild()
	return _shop >= 0


func _collect(i: int) -> float:
	var brought := float(Game.g.towns[town].shops[i].o)
	var got := Lending.collect(Game.g, town, i)
	popped.emit(town, i, "+" + Ui.short(brought), Ui.PAPER)
	return got


func _shop_card() -> void:
	var g := Game.g
	var s: Dictionary = g.towns[town].shops[_shop]
	var i := _shop
	match str(s.s):
		"out":
			var pieces: Array = BorrowerCard.head(town, i) + [_loan_chips(s, i)]
			add_child(Ui.card(pieces, Ui.RAISED, Ui.lane_color(s.t)))
		"late":
			_late_card(s, i)
		"shut":
			add_child(Ui.card([Chip.rows([{"kind": "shut", "until": int(s.d)}])]))
		"rival":
			var who := str(s.get("w", ""))
			var chip := {"icon": "flag", "name": Rivals.name_of(who), "tone": "rival", "about": Words.of(Rivals.shark(who).get("about", ""))}
			var row := Ui.row([Chip.rows([chip, {"kind": "rival-has-it", "until": int(s.d)}])], 10)
			if Rivals.is_shark(who):
				var face := RivalFace.of(who, 48.0, func() -> void: on_rival.emit(who))
				row.add_child(face)
				row.move_child(face, 0)
			add_child(Ui.card(BorrowerCard.head(town, i) + [row], Ui.RAISED, Ui.RIVAL))


## What a borrower's loan is like today. A card about a borrower starts with
## who they are; this goes under it.
func _loan_chips(s: Dictionary, i: int) -> HFlowContainer:
	var chips := Chip.row([Chip.make("loan-" + str(s.t))])
	if s.s == "late":
		chips.add_child(Chip.make("late"))
	var held: Dictionary = s
	chips.add_child(money_chip("owes", func() -> float: return Lending.owed(held, int(Game.g.day)) * (1.0 - float(held.get("k", 0.0)))))
	if s.s == "late":
		chips.add_child(Chip.of({"kind": "leaves", "until": int(s.l) + int(Lending.eco().late.flees_after)}))
	else:
		chips.add_child(Chip.make("interest", Words.percent(float(s.r))))
		chips.add_child(Chip.of({"kind": "due", "until": int(s.d)}))
	if int(s.x) > 0:
		chips.add_child(Chip.make("times-extended", str(int(s.x))))
	return chips


func _late_card(s: Dictionary, i: int) -> void:
	var g := Game.g
	var rules := Mods.rules(g)
	var pieces: Array = BorrowerCard.head(town, i) + [_loan_chips(s, i)]
	var first := Ui.row([], 6)
	if Lending.can_extend(g, s):
		first.add_child(_deal_button(i, "extend", Words.say("Another month"), func() -> String:
			var got := Lending.extension_price(Game.g.towns[town].shops[i], int(Game.g.day))
			if Lending.extend(Game.g, town, i):
				Sound.play("extend")
				popped.emit(town, i, "+" + Ui.short(got) if got > 0.0 else Words.say("OK"), Ui.GOLD)
				return ""
			Sound.play("no")
			return Words.say("They can't pay for another month."), Ui.RAISED, "again"))
	elif s.get("f", false):
		pieces.append(Chip.rows([{"icon": "ban", "name": Words.say("No more months"), "tone": "bad", "about": Words.say("They can't pay for another month.")}]))
	if not rules.get("no_knocking", false):
		first.add_child(_deal_button(i, "knock", Words.say("Knock on the door"), func() -> String:
			Sound.play("knock")
			var got := Lending.knock(Game.g, town, i)
			popped.emit(town, i, "+" + Ui.short(got), Ui.GOLD)
			return "", Ui.RAISED, "door"))
	pieces.append(first)
	var second := Ui.row([], 6)
	if not rules.get("no_seizing", false):
		second.add_child(_deal_button(i, "seize", Words.say("Take the shop"), func() -> String:
			Sound.play("seize")
			var got := Lending.seize(Game.g, town, i)
			popped.emit(town, i, "+" + Ui.short(got), Ui.BAD)
			return Words.say("The shop is boarded up. The whole street saw it."), Color("6b2f33"), "boards"))
	second.add_child(_deal_button(i, "forgive", Words.say("Forgive it"), func() -> String:
		Sound.play("forgive")
		Lending.forgive(Game.g, town, i)
		return Words.say("Forgiven. People will talk about it."), Color("2f5a41"), "dove"))
	pieces.append(second)
	spots.late = Ui.card(pieces, Ui.RAISED, Ui.SHARK)
	add_child(spots.late)


## A button that deals with a late loan, and what that does: the money, the
## ire, the debt and the trust, as they are today.
func _deal_button(i: int, what: String, words: String, press: Callable, fill: Color, icon: String) -> Act:
	var b := Act.make(words, func() -> void: _deal(i, press), [], fill, icon)
	live(func() -> void:
		if i < (Game.g.towns[town].shops as Array).size() and Game.g.towns[town].shops[i].s == "late":
			b.show_marks(Effects.of_deal(Game.g, town, i, what)))
	return b


func _deal(i: int, what: Callable) -> void:
	if Game.g.towns[town].shops[i].s != "late":
		return
	var said_: String = Game.act(what)
	if said_ != "":
		Toasts.say(said_)
	if not Game.g.towns.has(town) or Game.g.towns[town].shops[i].s != "late":
		_shop = -1
	rebuild()


# ---------------------------------------------------------------- the rivals here

## Who else lends here, with their faces.
func _rivals() -> void:
	var here := Rivals.in_town(Game.g, town)
	if here.is_empty():
		return
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	for id: String in here:
		var name_ := Ui.label(Rivals.name_of(id), 12)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var face := RivalFace.of(id, 48.0, func() -> void: on_rival.emit(id))
		face.size_flags_horizontal = SIZE_SHRINK_CENTER
		row.add_child(Ui.column([face, name_], 2))
	add_child(Ui.column([Ui.text(Words.say("Who else lends here"), 13, Ui.DIM), row], 5))


## Somebody was sent to sit in this office.
func _trouble() -> void:
	var sits := Rivals.trouble_in(Game.g, town)
	if sits.is_empty():
		return
	var about := Rivals.trouble(sits.k)
	var from: String = sits.from
	var here := town
	var go := buy(func() -> String: return Words.say("Pay them to go"), func() -> float: return Rivals.price(Game.g, "pay_off"), func() -> void:
		Rivals.pay_off(Game.g, here)
		Sound.play("paid")
		, Ui.RAISED, "leave")
	var back := buy(func() -> String: return Words.say("Send them back"), func() -> float: return Rivals.price(Game.g, "send_back"), func() -> void:
		if Rivals.send_back(Game.g, here):
			Sound.play("knock")
			Toasts.say(Words.say("Returned to {who}, with your regards", {"who": Rivals.name_of(from)}), Ui.GOLD), Color("5b3b6e"), "again")
	add_child(Ui.card([
		Ui.row([RivalFace.of(from, 48.0, func() -> void: on_rival.emit(from)), Ui.column([Ui.text(Words.of(about.name), 16, Ui.INK_LIGHT, "bold"), Ui.text(Words.of(about.about), 13)], 2)], 10),
		Chip.rows(Effects.of_mods(about.mods, {"until": int(sits.until)})),
		Ui.row([go, back], 6)], Ui.RAISED, Ui.BAD))


# ---------------------------------------------------------------- whose ground

func _who() -> void:
	var year := VrakiDate.year(int(Game.g.day))
	var here := Rivals.factions_in(Game.g, town)
	if here.is_empty():
		return
	# i18n: How strong a faction is in a town: it's there, it's strong, or it runs the town
	var strengths := [Words.say("present"), Words.say("strong"), Words.say("run it")]
	var chips: Array = []
	for h: Array in here.slice(0, 5):
		var f := Vraki.faction(h[0])
		var last: Array = Vraki.history(town, year).filter(func(e: Dictionary) -> bool: return e.faction == h[0]).slice(0, 2)
		chips.append({"icon": "flag", "name": Words.named(f.name), "value": strengths[clampi(roundi(h[1]), 1, 3) - 1], "color": Color(str(f.color)).lerp(Ui.INK_LIGHT, 0.3),
			"about": "", "more": last.map(func(e: Dictionary) -> String: return Ui.titled(str(int(e.year)), Words.of(e.text)))})
	add_child(Ui.column([Ui.text(Words.say("Who's here in {year}", {"year": year}), 13, Ui.DIM), Chip.rows(chips)], 5))


## The past of everybody who ever stood here, for whoever wants to read it.
func _history() -> void:
	var year := VrakiDate.year(int(Game.g.day))
	var past := Vraki.history(town, year)
	if past.is_empty():
		return
	add_child(Fold.make("town-history", Words.say("History"), func() -> Array:
		return past.map(func(e: Dictionary) -> Control:
			var f := Vraki.faction(e.faction)
			return Ui.column([Ui.row([Ui.label(str(int(e.year)), 13, Ui.GOLD, "bold"), Ui.text(Words.named(f.name), 13, Color(str(f.color)).lerp(Ui.INK_LIGHT, 0.45), "bold")]), Ui.text(Words.of(e.text), 14)], 1)),
		[Chip.of({"icon": "book", "value": str(past.size())})]))


## What the numbers on this page mean, in sentences.
func _words() -> void:
	if not Game.g.towns.has(town):
		return
	add_child(Fold.make("town-words", Words.say("How lending works"), func() -> Array:
		var out: Array = []
		for terms: String in Lending.terms_allowed(Game.g):
			out.append(Ui.column([Ui.text(_loan_name(terms), 14, Ui.lane_color(terms), "bold"), Ui.text(_terms_words(terms), 14)], 1))
		out.append(Ui.text(Words.say("The clerk collects, lends again and sells extensions.") if Game.g.towns[town].clerk else Words.say("Every new level brings another borrower and bigger loans."), 14))
		out.append(Ui.text(Words.say("At half of what the town earns, Forway sends a battalion and your office is gone. Lend on fairer terms until this falls."), 14))
		return out, [], "info"))


static func _loan_name(terms: String) -> String:
	match terms:
		"fair": return Words.say("Fair loan")
		"neutral": return Words.say("Neutral loan")
	return Words.say("Shark loan")
