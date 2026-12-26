class_name Steward
extends RefCounted
## "Decide for me" (decided, 2026-12-24): a hired steward who plays safer than
## you would, and only while the game is open. It earns less than you do,
## keeps Forway paid, never gambles the house, and writes down what it did.
## How it picks is proposed. The house's gambits go first (gambits.gd), and what's
## here is what it does by itself.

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
		choose_terms(g, id)
		if g.towns[id].shops.any(func(s: Dictionary) -> bool: return s.s == "ready"):
			Lending.collect_all(g, id)
		Lending.lend_all(g, id)
	Rivals.steward(g)
	Adventurers.steward(g)
	_calm(g)
	for turn in 6:
		var told := Gambits.spend(g, Gambits.HOUSE)
		if told == "kept" or (told == "" and not _buy(g)):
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


## The terms of a town nobody was hired for.
static func choose_terms(g: Dictionary, id: String) -> void:
	var want := terms(g, id)
	if g.towns[id].terms != want:
		Lending.set_terms(g, id, want)


## What a gambit says, or else its own choice.
static func terms(g: Dictionary, id: String) -> String:
	var told := Gambits.terms(g, Gambits.HOUSE, id)
	return told if told != "" else wanted_terms(g, id)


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


## All the money that isn't Forway's, here and stored.
static func money(g: Dictionary) -> float:
	return maxf(0.0, Vault.all(g) - (Forway.due(g) if g.forway.aside else 0.0))


static func _purse(g: Dictionary) -> float:
	return money(g) * 0.5


## The buy that pays itself back first: [what, town, cost], or [] when nothing
## costs `most` or less. `kinds`: "clerk" (always first), "level", "open".
## `towns` are the offices to look at, `new` where one could open.
static func best(g: Dictionary, most: float, kinds: Array, towns: Array, new: Array) -> Array:
	var out: Array = []
	var soonest := INF
	for id: String in towns:
		var level := int(g.towns[id].level)
		if "clerk" in kinds and not Lending.minded(g, id) and Lending.clerk_cost(g, id) <= most:
			return ["clerk", id, Lending.clerk_cost(g, id)]
		if "level" in kinds and level < int(Vraki.town(id).levels):
			var cost := Lending.level_cost(g, id)
			var more := Lending.level_factor(level + 1) / Lending.level_factor(level) * Lending.open_shops(id, level + 1) - Lending.open_shops(id, level)
			if cost <= most and cost / (Lending.unit(g, id) * more) < soonest:
				soonest = cost / (Lending.unit(g, id) * more)
				out = ["level", id, cost]
	if "open" in kinds:
		for id: String in new:
			if Lending.can_open(g, id) == "":
				var cost := Lending.open_cost(g, id)
				var worth := float(Vraki.town(id).size) * float(g.renown) * minf(4.0, Vraki.town(id).borrowers)
				if cost <= most and cost / worth < soonest:
					soonest = cost / worth
					out = ["open", id, cost]
	return out


static func buy(g: Dictionary, what: Array) -> bool:
	match what[0]:
		"clerk": return Lending.hire_clerk(g, what[1])
		"level": return Lending.level_up(g, what[1])
		"open": return Lending.open_office(g, what[1])
	return false


## Is the money for it in the house? What's stored with Forway counts too, but
## it has to be asked for, and the buy waits for it.
static func has_here(g: Dictionary, cost: float) -> bool:
	if cost <= Lending.free_money(g):
		return true
	if float(Vault.of(g).out) <= 0.0:
		Vault.take(g, cost - float(g.money))
	return false


## What it buys by itself: whatever pays itself back first, while it leaves
## half the money.
static func _buy(g: Dictionary) -> bool:
	var what := best(g, _purse(g), ["clerk", "level", "open"], g.towns.keys(), Vraki.lending_towns().map(func(t: Dictionary) -> String: return t.id))
	if what.is_empty() or not has_here(g, what[2]) or not buy(g, what):
		return false
	if what[0] == "open":
		_wrote(g, "opened", {"town": what[1]})
	return true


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
