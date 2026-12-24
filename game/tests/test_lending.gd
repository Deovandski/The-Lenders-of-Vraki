extends Check
## Loans, against the lore's own numbers, and that money never comes from
## nowhere.


func _init() -> void:
	_lore()
	_a_loan()
	_late()
	_limits()
	done("LENDING")


func _new() -> Dictionary:
	var g := House.new_game("Test", "flatland-bandit-families", 5)
	g.money = 1e6
	g.forway.aside = false
	return g


## White paper 02: 100 Pearls after 30 days, and the snowball.
func _lore() -> void:
	var after := func(rate: float) -> int: return roundi(Lending.owed({"s": "out", "o": 100.0, "b": 0, "r": rate}, 30))
	ok([after.call(0.01), after.call(0.03), after.call(0.04), after.call(0.055)] == [135, 243, 324, 498], "100 Pearls become 135, 243, 324 and 498 in 30 days")
	ok([Lending.rate("shark", "sanbi"), Lending.rate("shark", "tolerideme"), Lending.rate("shark", "freeish"), Lending.rate("shark", "gandew")] == [0.04, 0.045, 0.05, 0.055], "each region has its own shark rate")
	var s := {"s": "out", "t": "shark", "o": 100.0, "b": 0, "r": 0.04, "x": 0}
	var paid := 0.0
	for turn in 3:
		var day := 30 * (turn + 1)
		var price := Lending.extension_price(s, day)
		paid += price
		s.o = Lending.owed(s, day) - price
		s.b = day
		s.x += 1
	var left := Lending.owed(s, 90)
	ok(absf(paid - 1384.0) < 2.0 and absf(left - 655.0) < 2.0, "the snowball: %d paid after 90 days, and %d still owed" % [paid, left])


func _a_loan() -> void:
	var g := _new()
	var id := "flatland"
	Lending.set_terms(g, id, "neutral")
	var before := float(g.money)
	ok(Lending.lend(g, id, 0), "a shop takes a loan")
	var size := before - float(g.money)
	ok(size == Lending.loan_size(g, id), "and it costs exactly the loan")
	ok(not Lending.lend(g, id, 0), "nobody takes two")
	for i in 30:
		Sim.step(g)
	var s: Dictionary = g.towns[id].shops[0]
	ok(s.s in ["ready", "late"], "it's due after 30 days")
	s.s = "ready"
	s.o = size * pow(1.03, 30)
	var held := float(g.money)
	var lifetime := float(g.lifetime)
	Lending.collect(g, id, 0)
	var again := float(g.towns[id].shops[0].p)
	var cut := 1.0 - Mods.add(g, "cut")
	ok(absf(float(g.money) + again - held - size - (float(s.o) - size) * cut) < 0.01, "the loan comes back whole, the profit less the backer's cut")
	ok(absf(float(g.lifetime) - lifetime - (float(s.o) - size) * cut) < 0.01, "and only the profit counts as earned")
	ok(float(g.forway.base.gandew) > 0.0, "Forway wants its share of it")


func _late() -> void:
	var g := _new()
	var id := "flatland"
	Lending.set_terms(g, id, "shark")
	var make_late := func() -> void:
		g.towns[id].shops[0] = {"s": "late", "t": "shark", "r": 0.055, "p": 100.0, "o": 100.0, "b": int(g.day) - 30, "d": int(g.day) + 90, "l": int(g.day), "x": 0, "k": 0.0}
	make_late.call()
	ok(Lending.owed(g.towns[id].shops[0], int(g.day) + 5000) == Lending.owed(g.towns[id].shops[0], int(g.day)) * 1.5, "a late loan stops growing at half more than was due")
	var due := Lending.owed(g.towns[id].shops[0], int(g.day))
	var got := 0.0
	var n := 0
	while g.towns[id].shops[0].s == "late" and n < 20:
		got += Lending.knock(g, id, 0)
		n += 1
	ok(n <= 4 and got >= due - 0.01, "knocking brings the whole debt out in %d knocks" % n)
	make_late.call()
	var ire := Forway.ire(g, "gandew")
	Lending.seize(g, id, 0)
	ok(g.towns[id].shops[0].s == "shut" and Forway.ire(g, "gandew") > ire, "a seized shop is boarded up, and people are angrier")
	make_late.call()
	ire = Forway.ire(g, "gandew")
	Lending.forgive(g, id, 0)
	ok(g.towns[id].shops[0].s == "idle" and Forway.ire(g, "gandew") < ire, "a forgiven one opens again, and they calm down")
	make_late.call()
	var kind := House.new_game("Kind", "tolerideme-farm-villages", 5)
	ok(Lending.terms_allowed(kind) == ["fair"] and not Lending.set_terms(kind, "tolerideme", "shark"), "the farm villages only stand behind fair loans")


func _limits() -> void:
	var g := _new()
	g.money = 10.0
	ok(not Lending.open_office(g, "broken-tip") and g.money == 10.0, "no office without the money")
	g.money = 1e9
	ok(Lending.open_office(g, "broken-tip") and g.towns.has("broken-tip"), "an office with it")
	ok(Lending.can_open(g, "hifuna") != "", "nobody borrows in Hifuna")
	g.towns["broken-tip"].strain = 53.0
	Lending.month(g)
	ok(not g.towns.has("broken-tip") and Lending.can_open(g, "broken-tip") != "", "at half of what a town earns, Forway sends a battalion and it's closed")
	g.towns["flatland"].strain = 53.0
	Lending.month(g)
	ok(g.over == "bled-dry", "without a town left, the house is finished")
	var aside := _new()
	aside.money = 1000.0
	aside.forway.aside = true
	aside.forway.base = {"gandew": 900.0}
	ok(absf(Lending.free_money(aside) - 100.0) < 60.0, "money for the bill is put aside")
