extends Check
## Influence in Forway and the four kingdoms: what it costs, what it does, the
## favours, and the ways to lose it.


func _init() -> void:
	_data()
	_gifts()
	_what_it_does()
	_favours()
	_losing_it()
	done("INFLUENCE")


func _house() -> Dictionary:
	var g := House.new_game("Court", "flatland-bandit-families", 5)
	g.money = 1e7
	g.last_year = 10000.0
	g.forway.aside = false
	return g


func _put(g: Dictionary, court: String, points: float) -> void:
	Influence.add(g, court, points - Influence.of(g, court))


func _data() -> void:
	var regions := Vraki.regions().map(func(r: Dictionary) -> String: return r.id)
	ok(Influence.COURTS.slice(1).all(func(c: String) -> bool: return c in regions) and Influence.COURTS.size() == regions.size() + 1, "Forway and a court for every region")
	ok(Influence.COURTS.all(func(c: String) -> bool: return Influence.rules().courts.has(c)), "each with its own numbers")
	var free := Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return not t.region in Influence.COURTS)
	ok(free.is_empty(), "and every town answers to one")


func _gifts() -> void:
	var g := _house()
	g.money = 1e5
	var price := Influence.price(g, "sanbi")
	var before := float(g.money)
	ok(Influence.give(g, "sanbi") and Influence.of(g, "sanbi") == 10.0 and is_equal_approx(before - float(g.money), price), "a gift costs money and brings ten")
	ok(not Influence.give(g, "sanbi") and Influence.give(g, "gandew"), "one a month in each court")
	g.day = 31
	ok(Influence.can_give(g, "sanbi") and Influence.price(g, "sanbi") > price, "the next one costs more")
	var flat := Influence.price(g, "tolerideme")
	_put(g, "tolerideme", 60.0)
	ok(is_equal_approx(Influence.price(g, "tolerideme"), flat), "but not in Tolerideme, where the price stated is the price")
	var votes := Influence.price(g, "freeish")
	for t: Dictionary in Vraki.lending_towns():
		if t.region == "freeish" and Forway.offices_in(g, "freeish") < 5:
			Lending.new_office(g, t.id)
	ok(Influence.price(g, "freeish") < votes, "offices in Freeish make votes cheaper")
	Vault.store(g, 50000.0)
	var with_vault := Influence.price(g, "sanbi")
	g.vault["in"] = 0.0
	ok(Influence.price(g, "sanbi") < with_vault, "and the palace knows what you store with it")
	g.money = 0.0
	g.day = 90
	ok(not Influence.give(g, "sanbi"), "no money, no gift")


func _what_it_does() -> void:
	var g := _house()
	var town: String = Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.region == "sanbi" and not g.towns.has(t.id))[0].id
	var cost := Lending.open_cost(g, town)
	_put(g, "sanbi", 25.0)
	ok(absf(Lending.open_cost(g, town) - cost * 0.85) < 2.0, "at 25, offices there are cheaper to open")
	var bill := Mods.mult(g, "bill", town)
	_put(g, "sanbi", 50.0)
	ok(is_equal_approx(Mods.mult(g, "bill", town), bill * 0.85) and is_equal_approx(Mods.mult(g, "bill"), bill), "at 50, Forway's tax there is smaller, and nowhere else")
	g.ire = {}
	Forway.add_ire(g, "sanbi", 10.0)
	Forway.add_ire(g, "gandew", 10.0)
	ok(is_equal_approx(Forway.ire(g, "sanbi"), Forway.ire(g, "gandew") * 0.8), "and people there get less angry")
	g.ire = {"sanbi": 95.0}
	Forway.gathering(g)
	ok(int(g.forway.signatures) == 1, "at 50 the region still signs")
	_put(g, "sanbi", 75.0)
	Forway.gathering(g)
	ok(int(g.forway.signatures) == 1, "at 75 it never does")
	g.ire.gandew = 95.0
	Forway.gathering(g)
	ok(int(g.forway.signatures) == 2, "but another region may")
	var bribe := Forway.bribe_cost(g)
	_put(g, "forway", 60.0)
	ok(absf(Forway.bribe_cost(g) - bribe * 0.75) < 2.0 and is_equal_approx(Mods.mult(g, "bill"), bill * 0.9), "friends at the palace make gifts and the whole bill cheaper")


func _favours() -> void:
	var g := _house()
	_put(g, "gandew", 100.0)
	_put(g, "forway", 100.0)
	ok(not Influence.ask(g, "gandew", "calm"), "nothing to ask for, nothing spent")
	g.ire.gandew = 50.0
	ok(Influence.ask(g, "gandew", "calm") and Forway.ire(g, "gandew") == 20.0 and Influence.of(g, "gandew") == 80.0, "a kind word calms the region")
	g.closed = {"flatland": 9999, "sanbi": 9999}
	var here: bool = Vraki.town("flatland").region == "gandew"
	ok(Influence.ask(g, "gandew", "reopen") == here and g.closed.has("sanbi"), "a closed town opens again, only in that kingdom")
	ok(Influence.ask(g, "gandew", "rivals-out") and Influence.keeps_rivals_out(g, "gandew") and not Influence.keeps_rivals_out(g, "sanbi"), "rivals stay out")
	ok(not Influence.ask(g, "gandew", "rivals-out"), "once at a time")
	g.day = 5 * VrakiDate.YEAR
	ok(not Influence.keeps_rivals_out(g, "gandew"), "for five years")
	g.day = 10
	g.forway.signatures = 2
	ok(Influence.ask(g, "forway", "unsign") and int(g.forway.signatures) == 1, "a page gets lost")
	g.forway.base = {"sanbi": 1000.0}
	var due := Forway.due(g)
	ok(Influence.ask(g, "forway", "discount") and Forway.due(g) < due and not Influence.ask(g, "forway", "discount"), "and a bill gets smaller, once a council")
	_put(g, "forway", 10.0)
	ok(not Influence.ask(g, "forway", "unsign"), "not without the influence")


func _losing_it() -> void:
	var g := _house()
	_put(g, "sanbi", 20.0)
	Influence.year(g)
	ok(is_equal_approx(Influence.of(g, "sanbi"), 19.6) and Influence.risk(g, "sanbi") == 0.0, "it fades, and a little of it is never a scandal")
	_put(g, "sanbi", 80.0)
	var calm := Influence.risk(g, "sanbi")
	g.ire.sanbi = 80.0
	ok(Influence.risk(g, "sanbi") > calm * 4.0, "angry people look closer")
	var years := 0
	while int(g.stats.get("scandals", 0)) == 0 and years < 200:
		_put(g, "sanbi", 80.0)
		g.ire.sanbi = 50.0
		Influence.year(g)
		years += 1
	ok(years < 200 and Influence.of(g, "sanbi") < 40.0 and Forway.ire(g, "sanbi") > 50.0, "then it comes out one day (%d years)" % years)
	var kings := 0
	for i in 400:
		_put(g, "gandew", 50.0)
		g.day = 40 + i * VrakiDate.YEAR
		Influence.fest(g)
		if Influence.of(g, "gandew") < 50.0:
			kings += 1
	ok(kings in range(15, 55), "a new king in Gandew now and then (%d in 400 years)" % kings)
	_put(g, "sanbi", 50.0)
	Influence.inherit(g)
	ok(is_equal_approx(Influence.of(g, "sanbi"), 30.0), "an heir keeps a part of it")
