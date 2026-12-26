extends Check
## The guide's quests: every house that can be started gets from the first loan
## to a steward and past it, in a few minutes, and the guide changes nothing.


func _init() -> void:
	_words()
	for b: Dictionary in Backers.offers({}, VrakiDate.first_year(), 1):
		_house(b.id)
	_late()
	_left()
	_old_house()
	done("TUTORIAL")


func _words() -> void:
	var ids := Tutorial.quests().map(func(q: Dictionary) -> String: return q.id)
	ok(ids == ["lend", "clock", "collect", "terms", "bigger", "steward", "idle"], "the quests go from the first loan to doing nothing: %s" % [ids])
	ok((Tutorial.quests() + [Tutorial.data().side]).all(func(q: Dictionary) -> bool: return str(q.text).length() <= 135 and str(q.get("by_itself", "")).length() <= 135), "each fits over a phone's map")


## Plays a house with no hurry: a look every five days, and only what the
## guide asks for.
func _house(backer: String) -> void:
	var g := House.new_game("Guided", backer, 5)
	var plain := House.new_game("Guided", backer, 5)
	Tutorial.begin(g, true)
	ok(Tutorial.now(g) == "lend" and Tutorial.holds(g) and g.paused, "%s: starts with a loan, and the clock waits" % backer)
	ok(float(g.money) == float(plain.money) and g.rng == plain.rng, "%s: with the same money and the same dice as without the guide" % backer)
	var home := Tutorial.town(g)
	Lending.lend(g, home, 0)
	var seen: Array = Tutorial.look(g)
	while int(g.day) < 1500 and Tutorial.now(g) != "":
		for i in 5:
			Sim.step(g)
		seen.append_array(Tutorial.look(g))
		for id: String in g.towns:
			Lending.collect_all(g, id)
			for i in (g.towns[id].shops as Array).size():
				if g.towns[id].shops[i].s == "late" and not Lending.extend(g, id, i):
					Lending.knock(g, id, i)
		match Tutorial.now(g):
			"terms":
				Tutorial.chose(g)
			"bigger":
				Lending.level_up(g, home)
			"steward":
				if float(Tutorial.progress(g, "steward").share) >= 1.0:
					var three := Stewards.candidates(g, home)
					ok(absf(float(three[0].price) - float(Tutorial.progress(g, "steward").price)) < 1.0, "%s: the guide's price is the cheapest one's" % backer)
					Stewards.hire(g, home, three[0])
		for id: String in g.towns:
			Lending.lend_all(g, id)
		seen.append_array(Tutorial.look(g))
	var main := seen.filter(func(id: String) -> bool: return id != "late")
	var fit := Tutorial.quests().filter(func(q: Dictionary) -> bool: return Tutorial.fits(g, q.id)).map(func(q: Dictionary) -> String: return q.id)
	ok(Tutorial.now(g) == "" and main == fit, "%s: every quest once and in order, done on day %d with a steward since day %d" % [backer, g.day, int(g.guide.get("idle", -1))])
	ok(int(g.day) < 900, "%s: under 15 minutes" % backer)
	ok(float(g.lifetime) > float(g.guide.earned), "%s: the house earned something while nobody did anything" % backer)
	ok(not SaveFile.from_text(SaveFile.to_text(g)).is_empty(), "%s: and it can be saved" % backer)


func _late() -> void:
	var g := House.new_game("Late", "flatland-bandit-families", 5)
	Tutorial.begin(g)
	Lending.lend_all(g, "flatland")
	Sim.step(g)
	Tutorial.look(g)
	ok(Tutorial.now(g) == "collect", "a loan out: wait for the money")
	var s: Dictionary = g.towns.flatland.shops[1]
	s.merge({"s": "late", "l": g.day, "d": int(g.day) + 90}, true)
	Tutorial.look(g)
	ok(Tutorial.now(g) == "late" and Tutorial.late(g) == ["flatland", 1], "somebody late comes first")
	var back := SaveFile.from_text(SaveFile.to_text(g))
	ok(Tutorial.now(back) == "late", "also after saving and opening")
	Lending.knock(g, "flatland", 1)
	Tutorial.look(g)
	ok(Tutorial.now(g) == "collect" and "late" in g.guide.done, "a knock deals with it, and it doesn't come back")
	g.towns.flatland.clerk = true
	g.guide.done.erase("late")
	ok(Tutorial.late(g).is_empty(), "with a clerk there's nothing to do about it")
	var fair := House.new_game("Fair", "tolerideme-farm-villages", 5)
	Tutorial.begin(fair)
	Lending.lend_all(fair, "tolerideme")
	fair.towns.tolerideme.shops[0].merge({"s": "late", "l": 0}, true)
	ok(Tutorial.late(fair).is_empty(), "nor on fair terms")
	ok(not Tutorial.fits(fair, "terms") and Tutorial.place(fair, "bigger") == [4, 6], "and with one kind of terms there's nothing to choose")


func _left() -> void:
	var g := House.new_game("Left", "flatland-bandit-families", 5)
	Tutorial.begin(g, true)
	Tutorial.leave(g)
	ok(not Tutorial.on(g) and not g.has("guide") and Tutorial.now(g) == "" and Tutorial.look(g).is_empty(), "closing it leaves nothing behind")


## Somebody asks for it in a house that has done most of it.
func _old_house() -> void:
	var g := TestHouses.build("council")
	g.stats.loans_paid = 40
	Tutorial.begin(g)
	Sim.step(g)
	Tutorial.look(g)
	ok(Tutorial.now(g) == "terms" and g.guide.done == ["lend", "clock", "collect"], "in an old house what is done is ticked off: %s" % [g.guide.done])
