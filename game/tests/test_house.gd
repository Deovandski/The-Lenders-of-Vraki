extends Check
## Councils, heirs, Forway's bill, the four ways to lose and the endings.


func _init() -> void:
	_calendar()
	_same_seed()
	_council()
	_debt()
	_exile()
	_steward_calms()
	_heirs()
	_endings()
	done("HOUSE")


func _calendar() -> void:
	ok(VrakiDate.words(0) == "Asa 1st, 700 A.G." and VrakiDate.words(364) == "Adrian 85th, 700 A.G.", "a year is Asa 1st to Adrian 85th")
	ok(VrakiDate.words(VrakiDate.gathering_day()).begins_with("Paulin 14th"), "the gathering is on Paulin 14th")
	ok(VrakiDate.is_council(1825) and not VrakiDate.is_council(1824) and VrakiDate.is_succession(10950) and not VrakiDate.is_succession(1825), "a council every 5 years, an heir every 30")
	ok(VrakiDate.words(VrakiDate.last_day()) == "Asa 1st, 1390 A.G.", "it ends in 1390")


func _same_seed() -> void:
	var one := House.new_game("Test", "flatland-bandit-families", 11)
	var mine := House.new_game("Test", "flatland-bandit-families")
	OS.delay_msec(20)
	ok(House.new_game("Test", "flatland-bandit-families", 11) == one, "a seed always starts the same game, whatever the clock says")
	ok(House.new_game("Test", "flatland-bandit-families").id != mine.id, "and a player's game always has an id of its own")


func _at_council(backer := "flatland-bandit-families") -> Dictionary:
	var g := House.new_game("Test", backer, 11)
	g.day = 1824
	g.money = 50000.0
	Sim.step(g)
	return g


func _council() -> void:
	var g := _at_council()
	ok(not g.council.is_empty() and int(g.day) == 1825, "the council begins in 705")
	ok(g.council.event == "essential-goods", "and it's about Forway taking over bread")
	ok(not Sim.step(g), "the clock stands still")
	ok(not House.end_council(g), "it isn't over before it's settled")
	g.forway.base = {"gandew": 1000.0}
	var due := Forway.due(g)
	House.settle(g, true)
	ok(absf(50000.0 - float(g.money) - due) < 1.0 and due >= 900.0, "the bill is paid: %d" % due)
	House.answer(g, 0)
	ok(House.end_council(g) and Sim.step(g), "then the clock goes on")
	var away := House.new_game("Away", "flatland-bandit-families", 11)
	ok(Sim.run(away, 100000, true) == 1825 and Sim.run(away, 10, true) == 0, "being away never goes past a council")


func _debt() -> void:
	var g := _at_council()
	g.forway.base = {"gandew": 200000.0}
	House.settle(g, true)
	ok(g.money == 0.0 and g.forway.called_in and float(g.forway.arrears) > 100000.0 and g.over == "", "a bill too big is called in, and it isn't the end yet")
	ok(g.notices.size() == 1, "and you're warned")
	Forway.earn(g, 1000.0, "gandew", 0.2)
	ok(absf(float(g.money) - 100.0) < 0.01, "Forway takes nine tenths")
	g.council.settled = false
	House.settle(g, true)
	ok(g.over == "debt", "still owing at the next council is the end")


func _exile() -> void:
	var g := House.new_game("Test", "flatland-bandit-families", 11)
	for n in 6:
		Choices.apply(g, {"signatures": 1})
	ok(g.over == "" and int(g.forway.signatures) == 3 and g.notices.size() >= 1, "bad luck never brings the last signature, and you're warned at three")
	g.ire = {"gandew": 95.0}
	Forway.gathering(g)
	ok(g.over == "exile", "an angry region does")
	var calm := House.new_game("Calm", "flatland-bandit-families", 11)
	calm.forway.signatures = 2
	Forway.gathering(calm)
	ok(int(calm.forway.signatures) == 1, "a calm year takes one back")


## A steward doesn't sit still while the regions sign the house away.
func _steward_calms() -> void:
	var g := _at_council()
	House.settle(g, true)
	g.money = 1e6
	g.ire.gandew = 90.0
	g.forway.signatures = 1
	Steward.work(g)
	ok(Forway.most_ire(g) > 80.0, "after one signature the steward waits for the council")
	g.forway.signatures = 2
	Steward.work(g)
	ok(Forway.most_ire(g) < 60.0 and g.steward.report.any(func(r: Dictionary) -> bool: return r.id == "bribed"), "after two they send Forway a gift")


func _heirs() -> void:
	var g := House.new_game("Test", "flatland-bandit-families", 11)
	g.day = 10949
	g.money = 100000.0
	g.lifetime = 4e6
	Sim.step(g)
	ok(g.council.heir and g.council.offers.size() == 3, "after 30 years an heir takes the chair, with three things to learn")
	House.settle(g, true)
	House.answer(g, 0)
	ok(not House.end_council(g), "not before a backer is picked")
	var money := float(g.money)
	ok(House.succeed(g, "ganyrami-ruins", g.council.offers[0]), "one is")
	ok(g.generation == 2 and g.backer == "ganyrami-ruins" and g.towns.has("ganyrami") and float(g.renown) > 1.0 and float(g.money) < money, "the second generation has less money and a better name")
	ok(House.end_council(g), "and the council is over")
	var poor := House.new_game("Poor", "flatland-bandit-families", 11)
	poor.day = 10949
	poor.money = 0.0
	Sim.step(poor)
	House.settle(poor, true)
	poor.money = 100.0
	House.succeed(poor, "ganyrami-ruins", "")
	ok(poor.over == "no-name", "without a Sapphire for the book, the name ends")


func _endings() -> void:
	var g := House.new_game("Test", "flatland-bandit-families", 11)
	g.day = VrakiDate.last_day() - 1
	g.money = 1e6
	Sim.step(g)
	House.settle(g, true)
	House.answer(g, 0)
	House.end_council(g)
	ok(g.ending == "survived", "1390 comes, and the house is still here")
	ok(not Sim.step(g), "and the clock stops for good")
	for e: Dictionary in Db.data("endings").endings:
		ok(e.text != "" and House.ending(e.id) == e, "ending: " + e.name)
	g.backer = "black-sapphires"
	ok(House.which_ending(g) == "one-nation", "the Black Sapphires have an ending of their own")
