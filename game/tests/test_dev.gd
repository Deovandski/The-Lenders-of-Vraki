extends Check
## Dev Mode's test houses: each one gets to the ending or the game over it's
## named after, whatever is answered on the way.


func _init() -> void:
	_every_ending_has_one()
	_endings()
	_losses()
	_moments()
	_questions()
	_own_house()
	done("DEV")


func _every_ending_has_one() -> void:
	var ids: Array = Db.data("endings").endings.map(func(e: Dictionary) -> String: return e.id) + Db.data("endings").game_overs.keys()
	for id: String in ids + TestHouses.moments():
		var g := TestHouses.build(id)
		ok(not g.is_empty() and not House.waiting(g) and not SaveFile.from_text(SaveFile.to_text(g)).is_empty(), "a test house for %s, and it can be saved" % id)


func _to_the_stop(g: Dictionary) -> void:
	Sim.run(g, TestHouses.DAYS + 1)
	g.notices.clear()


func _endings() -> void:
	for e: Dictionary in Db.data("endings").endings:
		var got := {}
		for q: Dictionary in Db.data("councils").events:
			for i in (q.options as Array).size():
				var g := TestHouses.build(e.id)
				_to_the_stop(g)
				if int(g.day) != VrakiDate.last_day() or (g.council as Dictionary).is_empty():
					got["no last council"] = true
					continue
				g.council.event = q.id
				g.council.answered = false
				House.settle(g, true)
				House.answer(g, i)
				House.end_council(g)
				got[g.ending if g.over == "" else g.over] = true
		ok(got.keys() == [e.id], "%s ends as %s" % [e.id, got.keys()])


func _losses() -> void:
	for id: String in Db.data("endings").game_overs:
		var g := TestHouses.build(id)
		_to_the_stop(g)
		if not (g.council as Dictionary).is_empty():
			House.settle(g, true)
			House.answer(g, 0)
			if g.council.heir:
				House.succeed(g, Backers.offers(g, VrakiDate.year(int(g.day)), 2)[0].id, "")
		ok(g.over == id, "%s is lost as '%s'" % [id, g.over])


func _moments() -> void:
	var g := TestHouses.build("council")
	_to_the_stop(g)
	ok(not g.council.is_empty() and not g.council.heir and float(g.money) > Forway.due(g), "before a council comes a council")
	g = TestHouses.build("heir")
	_to_the_stop(g)
	ok(g.council.heir and int(g.generation) == 2, "before an heir, the second head hands over to the third")
	g = TestHouses.build("signature")
	_to_the_stop(g)
	ok(int(g.forway.signatures) == 2 and g.over == "", "a calm gathering takes a signature back")
	g = TestHouses.build("rich")
	ok(g.towns.size() == Vraki.lending_towns().size(), "the rich house is in every town (%d)" % g.towns.size())


func _questions() -> void:
	for kind: String in ["councils", "gatherings"]:
		ok(Db.data(kind).events.all(func(e: Dictionary) -> bool:
			var g := TestHouses.asked(kind, e.id)
			return g.yearly == e.id if kind == "gatherings" else g.council.event == e.id and not g.council.answered and not g.council.heir), "every question of %s can be asked" % kind)


## A house of one's own, taken to 1390 as it is.
func _own_house() -> void:
	var g := House.new_game("Mine", "sundeaths-pharaoh", 5)
	g.steward.on = true
	Check.play(g, VrakiDate.start_of(760) + 100, func(h: Dictionary) -> void:
		if int(h.day) % 30 == 0:
			Steward.work(h))
	var before := JSON.stringify(g)
	var today := House.which_ending(g)
	var copy := TestHouses.at_the_end(g)
	ok(JSON.stringify(g) == before, "the house itself isn't touched")
	ok(House.which_ending(copy) == today, "and the copy would end as it would today: %s" % today)
	Sim.run(copy, TestHouses.DAYS)
	ok(copy.council.get("last", false) and absf(Forway.due(copy) / float(g.forway.last_bill) - 1.0) < 0.1, "ten days later it's the last council, with a bill like the last one")
	var ids := House.needs(g, House.ending("never-noticed")).map(func(n: Dictionary) -> String: return n.id)
	ok(ids == ["every_region", "ire_under", "clean_years"], "Dev Mode lists what an ending asks for")
