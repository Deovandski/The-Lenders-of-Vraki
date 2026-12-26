extends Check
## Comparative advantage for a client: influence and a loan, five years, the
## quota, a renewal, and a region that keeps it.


func _init() -> void:
	if Market.lore().is_empty():
		print("  ok  no trade on the Atlas yet: no grants")
		done("GRANTS")
		return
	_win()
	_five_years()
	_quota()
	_stays()
	_lost()
	done("GRANTS")


static func house() -> Dictionary:
	var g := House.new_game("Test", "flatland-bandit-families", 7)
	g.steward.on = false
	g.day = 800
	g.money = 1e7
	for r: Dictionary in Vraki.regions():
		for t: Dictionary in Vraki.lending_towns().filter(func(x: Dictionary) -> bool: return x.region == r.id).slice(0, 4):
			if not g.towns.has(t.id):
				Lending.new_office(g, t.id)
	for c: String in ["forway", "freeish", "gandew", "sanbi", "tolerideme"]:
		Influence.add(g, c, 100.0)
	Market.of(g)
	return g


## The first client for a grant of a kind: [good, client].
static func client(g: Dictionary, new: bool) -> Array:
	for e: Dictionary in Market.goods():
		for c: Dictionary in Grants.clients(g, e.id):
			if c.new == new:
				return [e.id, c]
	return []


static func won(new: bool) -> Dictionary:
	var g := house()
	var c := client(g, new)
	Grants.win(g, c[0], c[1], "neutral" if "neutral" in Lending.terms_allowed(g) else Lending.terms_allowed(g)[0])
	return g


func _win() -> void:
	var g := house()
	for new: bool in [false, true]:
		var c := client(g, new)
		ok(not c.is_empty(), "somebody behind a counter could get %s" % ("an exception" if new else "named under a region's"))
		var all := People.of(c[1].region)
		ok(all.trade(int(c[1].who), VrakiDate.year(int(g.day))) in Market.good(c[0]).makers, "and lives from it")
	var pick := client(g, true)
	var terms: String = Lending.terms_allowed(g)[0]
	g.influence.forway = 5.0
	ok(not Grants.win(g, pick[0], pick[1], terms), "not without influence")
	g.influence.forway = 100.0
	var before := float(g.money)
	var worth := Ledger.worth(g)
	var index := Market.heading(g, pick[0])
	ok(Grants.win(g, pick[0], pick[1], terms), "with it, Forway makes an exception")
	ok(float(g.influence.forway) == 100.0 - float(Grants.rules().influence.new.forway) and absf(before - float(g.money) - Grants.lent_out(g)) < 0.01, "for influence and a loan")
	ok(absf(Ledger.worth(g) - worth) < 1.0, "which still counts as yours")
	ok(pick[1].region in Market.holders(g, pick[0]) and Market.heading(g, pick[0]) < index, "the region makes it now, and the price goes down a little")
	ok(Borrowers.taken(g, pick[1].town).has(int(pick[1].who)), "nobody else gets that person")
	var n := 1
	while n < 20:
		var c := client(g, false)
		if c.is_empty() or not Grants.win(g, c[0], c[1], terms):
			break
		n += 1
	ok(Grants.all_of(g).size() <= Grants.most(g), "there's a limit: %d" % Grants.most(g))


func _five_years() -> void:
	var g := won(false)
	var e: Dictionary = g.grants[0]
	e.till = int(g.day) + 360
	var before := float(g.money)
	var p := float(e.p)
	for i in 12:
		g.day += 30
		Grants.month(g)
	ok(g.grants.is_empty() and float(g.money) >= before + p, "it pays every month, and the loan comes back at the end")
	var r := Ledger.rows(g, "all")
	ok(Ledger.total(Ledger.line(r, "in:grants")) > 0.0 and Ledger.total(Ledger.line(r, "in:paid-back")) >= roundf(p) - 1.0, "all in the books")


func _quota() -> void:
	var g := won(true)
	var e: Dictionary = g.grants[0]
	ok(Grants.risk(g, e) > 0.0 and Grants.risk(g, e) < 0.3, "the quota is a risk: %.2f" % Grants.risk(g, e))
	e.missed = true
	ok(Grants.help(g, e) and not e.missed, "help makes Forway forget a bad year")
	e.missed = true
	var out := Grants.lent_out(g)
	var before := float(g.money)
	for i in 400:
		if g.grants.is_empty():
			break
		e.missed = true
		g.day += 1
		Grants._year(g, e)
	ok(g.grants.is_empty() and absf(float(g.money) - before - out * 0.5) < 1.0, "a second one ends it, and half the loan is gone")


func _stays() -> void:
	var g := won(true)
	var e: Dictionary = g.grants[0]
	var good := str(e.good)
	var region := str(e.region)
	ok(not Grants.renew(g, e), "too early to renew")
	for i in 3:
		for c: String in ["forway", region]:
			Influence.add(g, c, 100.0)
		g.day = int(e.till) - 100
		ok(Grants.renew(g, e), "renewed")
	g.grants.clear()
	ok(region in Market.holders(g, good) and not e.new, "after three times the region keeps the advantage, in this game")


func _lost() -> void:
	var g := won(false)
	var lent := Lending.lent_out(g)
	Lending.lose_office(g, g.grants[0].town)
	ok(g.grants.is_empty() and Lending.lent_out(g) < lent, "without the office, the grant and its loan are gone")
