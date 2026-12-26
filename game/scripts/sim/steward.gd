class_name Steward
extends RefCounted
## "Decide for me" (decided, 2026-12-24): a hired steward who plays safer than
## you would, and only while the game is open. It earns less than you do,
## keeps Forway paid, never gambles the house, and writes down what it did.
## How it picks is proposed.

const LEANING := {"fair": "fair", "neutral": "neutral", "shark": "shark"}


## A line of the report: an id of data/news.json's "steward", and its values.
static func _wrote(g: Dictionary, id: String, values := {}) -> void:
	g.steward.report.append({"d": g.day, "id": id, "v": values})
	while (g.steward.report as Array).size() > 30:
		(g.steward.report as Array).pop_front()


## Every ten days: terms, clerks, whoever a rival sent, and one good buy after another.
static func work(g: Dictionary) -> void:
	for id: String in g.towns:
		if not Stewards.of(g, id).is_empty():
			continue   # somebody you hired runs it
		var want := wanted_terms(g, id)
		if g.towns[id].terms != want:
			Lending.set_terms(g, id, want)
		if g.towns[id].shops.any(func(s: Dictionary) -> bool: return s.s == "ready"):
			Lending.collect_all(g, id)
		Lending.lend_all(g, id)
	Rivals.steward(g)
	Adventurers.steward(g)
	_calm(g)
	for turn in 6:
		if not _buy(g):
			break
	# The half it would spend stays here, so a good buy never waits for the money.
	Vault.balance(g, float(Vault.rules().steward_keeps), _purse(g))


## The regions sign for exile every year and a council only comes every fifth:
## once two have signed, a gift to Forway doesn't wait for it.
static func _calm(g: Dictionary) -> void:
	if int(g.forway.signatures) < 2 or Forway.most_ire(g) < float(Forway.rules().signature.at) - 10.0:
		return
	if Forway.bribe_cost(g) < Lending.free_money(g) * 0.4 and Forway.bribe(g):
		_wrote(g, "bribed")


## The leaning, held back wherever a town or a region has had enough. `care`
## moves both limits: a careful steward stops earlier.
static func wanted_terms(g: Dictionary, id: String, leaning := "", care := 1.0) -> String:
	var allowed := Lending.terms_allowed(g)
	var want := leaning if leaning != "" else str(g.steward.leaning)
	var t: Dictionary = g.towns[id]
	var cooling: bool = t.terms == "fair" and want != "fair"
	var ire_most := (15.0 if cooling else 40.0) * care if int(g.forway.signatures) == 0 else 10.0
	if float(t.strain) > (8.0 if cooling else 24.0) * care or Forway.ire(g, Vraki.town(id).region) > ire_most:
		want = "fair"
	return want if want in allowed else str(allowed[0])


## Half of all the money that isn't Forway's.
static func _purse(g: Dictionary) -> float:
	return maxf(0.0, Vault.all(g) - (Forway.due(g) if g.forway.aside else 0.0)) * 0.5


## The buy that pays itself back first, while it leaves half the money. What's
## stored with Forway counts: it's asked for, and the buy waits for it.
static func _buy(g: Dictionary) -> bool:
	var purse := _purse(g)
	var best := INF
	var best_cost := 0.0
	var what: Array = []
	for id: String in g.towns:
		var t: Dictionary = g.towns[id]
		var worth := Lending.unit(g, id)
		if not Lending.minded(g, id) and Lending.clerk_cost(g, id) <= purse:
			what = ["clerk", id]
			break
		if int(t.level) < int(Vraki.town(id).levels):
			var cost := Lending.level_cost(g, id)
			var more := Lending.level_factor(int(t.level) + 1) / Lending.level_factor(int(t.level)) * Lending.open_shops(id, int(t.level) + 1) - Lending.open_shops(id, int(t.level))
			if cost <= purse and cost / (worth * more) < best:
				best = cost / (worth * more)
				best_cost = cost
				what = ["level", id]
	if what.is_empty() or what[0] != "clerk":
		for t: Dictionary in Vraki.lending_towns():
			if Lending.can_open(g, t.id) == "":
				var cost := Lending.open_cost(g, t.id)
				var worth := float(t.size) * float(g.renown) * minf(4.0, t.borrowers)
				if cost <= purse and cost / worth < best:
					best = cost / worth
					best_cost = cost
					what = ["open", str(t.id)]
	if what.is_empty():
		return false
	var price := Lending.clerk_cost(g, what[1]) if what[0] == "clerk" else best_cost
	if price > Lending.free_money(g):
		if float(Vault.of(g).out) <= 0.0:
			Vault.take(g, price - float(g.money))
		return false
	match what[0]:
		"clerk":
			return Lending.hire_clerk(g, what[1])
		"level":
			return Lending.level_up(g, what[1])
	if Lending.open_office(g, what[1]):
		_wrote(g, "opened", {"town": what[1]})
		return true
	return false


## Can the steward sit in for you at this council? Not when a choice could
## end the house.
static func dares(g: Dictionary) -> bool:
	if not (g.notices as Array).is_empty() or g.over != "" or g.ending != "":
		return false
	var c: Dictionary = g.council
	if c.is_empty():
		return true
	var bill := 0.0 if c.settled else Forway.due(g) + float(g.forway.arrears)
	return Vault.all(g) >= bill and (not c.heir or Vault.all(g) + Lending.lent_out(g) - bill >= House.fee())


## Holds the council. False when it's yours to hold.
static func hold_council(g: Dictionary) -> bool:
	if not dares(g) or (g.council as Dictionary).is_empty():
		return false
	var c: Dictionary = g.council
	if not c.settled:
		var bill := Forway.due(g)
		House.settle(g, true)
		_wrote(g, "paid-forway", {"money": bill})
	if Forway.most_ire(g) > 55.0 and Forway.bribe_cost(g) < float(g.money) * 0.4:
		if Forway.bribe(g):
			_wrote(g, "bribed")
	for seat: String in Stewards.all_of(g):   # it's paid the same way, and says yes
		Stewards.answer(g, seat, true)
	if not c.answered:
		var e := Choices.event("councils", c.event)
		var i := Choices.safe_option(e)
		House.answer(g, i)
		_wrote(g, "answered", {"question": e.id, "answer": "%s/%d" % [e.id, i]})
	if c.heir:
		var year := VrakiDate.year(int(g.day))
		# Never a backer who only allows shark terms: there'd be no way to calm down.
		var offers := Backers.offers(g, year, int(g.generation) + 1).filter(func(b: Dictionary) -> bool: return Backers.effects(b.id).get("terms", ["fair"]) != ["shark"])
		var like := offers.filter(func(b: Dictionary) -> bool: return Backers.lane(b, year) == g.steward.leaning)
		var pool := like if not like.is_empty() else offers
		var b: Dictionary = pool[int(Lending.roll(g) * pool.size())]
		if not House.succeed(g, b.id, "" if (c.offers as Array).is_empty() else c.offers[0]):
			return false
		_wrote(g, "heir", {"backer": b.id})
	return House.end_council(g)
