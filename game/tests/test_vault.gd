extends Check
## Money stored with Forway: in and out, interest, thieves, what Forway takes
## for itself, and what an heir gets.


func _init() -> void:
	_in_and_out()
	_interest()
	_thieves()
	_forway_helps_itself()
	_put_aside()
	_heir()
	_steward()
	_always_lends()
	_old_save()
	done("VAULT")


func _house(money := 10000.0) -> Dictionary:
	var g := House.new_game("Vault", "flatland-bandit-families", 5)
	g.money = money
	return g


func _in_and_out() -> void:
	var g := _house()
	ok(Vault.store(g, 6000.0) and float(g.money) == 4000.0 and Vault.stored(g) == 6000.0, "what's stored leaves the house at once")
	ok(Vault.take(g, 1000.0) and float(g.money) == 4000.0 and Vault.stored(g) == 6000.0, "what's asked back isn't there yet")
	Sim.step(g)
	ok(float(g.money) == 4000.0, "not after a day")
	Sim.step(g)
	ok(float(g.money) == 5000.0 and Vault.stored(g) == 5000.0, "but after two (Lore)")
	ok(Vault.store(g, 1e9) and float(g.money) == 0.0 and not Vault.store(g, 5.0), "never more than there is")
	ok(Vault.take(g, 1e9) and not Vault.take(g, 5.0), "nor out of it")
	g = _house()
	g.forway.called_in = true
	ok(not Vault.store(g, 100.0), "with the debt called in, the embassies are closed (Lore)")


func _interest() -> void:
	var g := _house()
	g.last_year = 100000.0
	Vault.store(g, 10000.0)
	ok(is_equal_approx(Vault.interest(g), 50.0), "half a percent a month (Lore)")
	g.last_year = 1000.0
	ok(is_equal_approx(Vault.interest(g), 10.0), "on two years of earnings at most")


func _thieves() -> void:
	var robbed := [0, 0]
	for stored in 2:
		var g := _house(1e6)
		g.day = 400
		if stored == 1:
			Vault.store(g, 1e6)
		for i in 600:
			g.money = 1e6 if stored == 0 else 0.0
			Vault.month(g)
		robbed[stored] = int(g.stats.get("robbed", 0))
	ok(robbed[0] in range(3, 20) and robbed[1] == 0, "a pile in the house is found now and then (%d in 50 years), what's stored never is" % robbed[0])
	var g := _house(1200.0)
	g.months = [400.0]
	ok(Vault.idle(g) == 0.0, "money in use is no pile")


func _forway_helps_itself() -> void:
	var g := _house(1000.0)
	g.forway.base = {"gandew": 5000.0}
	g.vault["in"] = 10000.0
	Forway.pay(g)
	ok(float(g.money) == 0.0 and not g.forway.called_in and Vault.stored(g) == 6000.0, "a bill is paid from the house first, then from what's stored")
	g.money = 50.0
	g.forway.base = {"gandew": 2000.0}
	Forway.skip(g)
	ok(float(g.money) == 50.0 and not g.forway.called_in and Vault.stored(g) == 4000.0, "not paying doesn't help while Forway holds the money (Lore)")
	g.forway.base = {"gandew": 9000.0}
	Forway.skip(g)
	ok(g.forway.called_in and float(g.forway.arrears) == 5000.0 and Vault.stored(g) == 0.0, "what's missing after that is called in")
	g = _house(500.0)
	g.vault["in"] = 9500.0
	Choices.apply(g, {"money_share": -0.1})
	ok(Vault.all(g) == 9000.0, "a tenth of your money is a tenth of all of it, wherever it is")
	Choices.apply(g, {"stolen_share": -0.5})
	ok(Vault.all(g) == 9000.0, "but thieves only get what's in the house")


## Money for the bill can lie with Forway: then the house keeps only the rest back.
func _put_aside() -> void:
	var g := _house(1000.0)
	g.forway.aside = true
	g.forway.base = {"gandew": 600.0}
	var due := Forway.due(g)
	ok(due > 300.0 and due < 900.0 and absf(Lending.free_money(g) - (1000.0 - due)) < 1.0, "the bill is kept back in the house")
	Vault.store(g, 200.0)
	ok(absf(Lending.free_money(g) - (1000.0 - due)) < 1.0, "storing some of it changes nothing")
	Vault.store(g, 800.0 - 50.0)
	ok(absf(Lending.free_money(g) - minf(50.0, 1000.0 - due)) < 1.0, "with the bill stored, what's in the house is free")


func _heir() -> void:
	var g := _house(0.0)
	g.vault = {"in": 10000.0, "out": 0.0, "ready": 0, "old": 4000.0, "keep": 0}
	Vault.inherit(g, 0.5)
	ok(Vault.stored(g) == 7000.0, "what was there for five years goes on whole, the rest is shared")
	g.vault = {"in": 10000.0, "out": 0.0, "ready": 0, "old": 10000.0, "keep": 0}
	Vault.take(g, 7000.0)
	Vault.store(g, 0.0)
	ok(float(g.vault.old) == 3000.0, "taking it out starts it over")
	g.council = {"answered": true, "settled": true, "heir": false, "last": false}
	House.end_council(g)
	ok(float(g.vault.old) == float(g.vault["in"]), "every council counts again")
	g = _house(100.0)
	g.vault["in"] = 20000.0
	g.council = {"answered": true, "settled": true, "heir": true, "last": false, "offers": []}
	ok(House.succeed(g, "flatland-bandit-families", "") and g.over == "", "the guild's Sapphire can be paid from it")


func _steward() -> void:
	var g := _house(1e6)
	g.steward.on = true
	g.months = [10000.0]
	for i in 30:
		Steward.work(g)
		Sim.run(g, 3)
	ok(float(g.money) < 70000.0 and Vault.stored(g) > 0.0, "the steward stores what the house doesn't need")
	var level := 0
	for i in 40:
		Steward.work(g)
		Sim.run(g, 3)
	for t: Dictionary in g.towns.values():
		level += int(t.level)
	ok(level > 20, "and asks for it when there's something to buy (%d levels)" % level)
	g = _house(1e6)
	g.months = [10000.0]
	g.day = 80
	g.vault.keep = 6
	Vault.month(g)
	ok(absf(float(g.money) - 60000.0) < 1.0 and Vault.stored(g) > 9e5, "a standing order does the same without a steward")


## A young house with a bad month once stored its last Pearl and never lent again.
func _always_lends() -> void:
	var stuck := []
	for seed_ in 12:
		for leaning: String in ["fair", "shark"]:
			var g := House.new_game("Vault", "tolerideme-farm-villages" if leaning == "fair" else "flatland-bandit-families", 40 + seed_)
			g.steward.on = true
			g.steward.leaning = leaning
			g.day = 1
			play(g, 3 * VrakiDate.YEAR, func(h: Dictionary) -> void:
				if int(h.day) % 10 == 0:
					Steward.work(h))
			var loan := Lending.loan_size(g, g.towns.keys()[0])
			if Lending.lent_out(g) <= 0.0 and float(g.money) < loan and float(Vault.of(g)["in"]) >= loan:
				stuck.append([leaning, 40 + seed_])
	ok(stuck.is_empty(), "no steward stores what the shops need %s" % [stuck])
	var own := _house(300.0)
	own.day = 80
	own.vault["in"] = 5000.0
	own.vault.keep = 6
	own.money = 0.0
	Vault.month(own)
	ok(float(own.vault.out) > 0.0, "the player's own order brings money back when the shops need it")


func _old_save() -> void:
	var g := SaveFile.from_text(FileAccess.get_file_as_string("res://tests/save_v1.txt"))
	g.council = {}
	g.notices = []
	ok(Sim.run(g, 60) == 60 and Vault.stored(g) == 0.0 and Vault.store(g, 5.0), "a house from before gets an empty one")
