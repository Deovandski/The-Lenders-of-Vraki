extends Check
## The stewards you hire: who can be asked, what they do to the money and the
## terms, whom they trust, and who comes after them.


func _init() -> void:
	_asking()
	_hiring()
	_villages()
	_money()
	_worth_it()
	_by_hand()
	_terms()
	_late()
	_trust()
	_going()
	_family()
	_raise()
	_growing()
	_saved()
	_not_here_yet()
	done("STEWARDS")


func _new(town := "sanbi") -> Dictionary:
	var g := House.new_game("Test", "flatland-bandit-families", 5)
	g.id = "test"   # who can be hired goes by it
	g.money = 1e9
	g.forway.aside = false
	Lending.new_office(g, town, 10)
	return g


## A steward with the traits a test asks for, put in the post by hand.
func _with(g: Dictionary, seat: String, key: String, lean := "") -> Dictionary:
	var all := Stewards.people_of(seat)
	var year := VrakiDate.year(int(g.day))
	for p in all.living_in(seat, year):
		if Stewards._suits(all, p, year) and Stewards.is_(all, p, key) and (lean == "" or Stewards.leaning(all, p) == lean):
			return Stewards._begin(g, seat, p, 0.9, 0.2, 50.0)
	return {}


func _cities() -> Array:
	return Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.kind != "village")


func _asking() -> void:
	var g := _new()
	for t: Dictionary in _cities():
		if not g.towns.has(t.id):
			Lending.new_office(g, t.id, 5)
	var few: Array = []
	var wrong: Array = []
	for year in [700, 860, 1039, 1200, 1380]:
		g.day = VrakiDate.start_of(year)
		for t: Dictionary in _cities():
			var three := Stewards.candidates(g, t.id)
			var all := Stewards.people_of(t.id)
			if three.size() < 3:
				few.append([t.id, year])
			for c: Dictionary in three:
				if not Stewards._suits(all, c.who, year) or Borrowers.taken(g, t.id).has(c.who) or c.price < Lending.clerk_cost(g, t.id) or c.share < 0.05 or c.share > 0.3:
					wrong.append([t.id, year, c])
			for i in range(1, three.size()):
				if three[i].skill < three[i - 1].skill or three[i].price < three[i - 1].price:
					wrong.append([t.id, year, "order"])
			if JSON.stringify(three) != JSON.stringify(Stewards.candidates(g, t.id)):
				wrong.append([t.id, year, "not the same twice"])
	ok(few.is_empty(), "three people to choose from in all %d cities and kingdoms, in every century %s" % [_cities().size(), few])
	ok(wrong.is_empty(), "grown, working, not borrowers, and the better ones cost more %s" % str(wrong).left(300))


func _hiring() -> void:
	var g := _new()
	ok(Stewards.can_hire(g, "gandew") != "" and Stewards.can_hire(g, "sanbi") == "", "a steward needs an office")
	var village: Dictionary = Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.kind == "village")[0]
	ok(Stewards.can_hire(g, village.id) != "", "a village has no steward of its own")
	var c: Dictionary = Stewards.candidates(g, "sanbi")[2]
	var poor := g.duplicate(true)
	poor.money = float(c.price) - 1.0
	ok(not Stewards.hire(poor, "sanbi", c) and Stewards.all_of(poor).is_empty(), "nobody comes without the money")
	var before := float(g.money) + Lending.lent_out(g)
	ok(Stewards.hire(g, "sanbi", c) and absf(before - float(c.price) - float(g.money) - Lending.lent_out(g)) < 1.0, "the best one costs %s and starts" % Balls.words(c.price))
	ok(g.towns.sanbi.shops.all(func(s: Dictionary) -> bool: return s.s == "out"), "and lends to everybody the same day")
	ok(Stewards.can_hire(g, "sanbi") != "" and Borrowers.taken(g, "sanbi").has(int(c.who)), "one per city, who can't borrow from you too")
	ok(News.words(g.news[-1]).contains("Sanbi"), "the book says it: %s" % News.words(g.news[-1]))
	Stewards.dismiss(g, "sanbi")
	ok(Stewards.of(g, "sanbi").is_empty() and Stewards.candidates(g, "sanbi").all(func(o: Dictionary) -> bool: return o.who != c.who), "and can be let go, for three others")


func _villages() -> void:
	var g := _new()
	var region: String = Vraki.town("sanbi").region
	var near: Array = Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.kind == "village" and t.region == region)
	var far: Array = Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.kind == "village" and t.region != region)
	for t: Dictionary in [near[0], far[0]]:
		Lending.new_office(g, t.id, 3)
	Stewards.hire(g, "sanbi", Stewards.candidates(g, "sanbi")[0])
	ok(not Stewards.of(g, near[0].id).is_empty() and Stewards.of(g, far[0].id).is_empty(), "Sanbi's steward runs %s, and not %s" % [near[0].id, far[0].id])
	Stewards.run_yourself(g, near[0].id, true)
	ok(Stewards.of(g, near[0].id).is_empty(), "until you take a village back")
	Stewards.run_yourself(g, near[0].id, false)
	ok(Stewards.towns_of(g, "sanbi").size() == 2, "and give it again")
	Lending.lose_office(g, "sanbi")
	ok(Stewards.of(g, near[0].id).is_empty() and Stewards.all_of(g).is_empty(), "without the office there's no steward")


func _money() -> void:
	var g := _new()
	var b := _with(g, "sanbi", "straight")
	var profit := Stewards.hands_over(g, b, 1000.0)
	ok(absf(profit - 1000.0 * (0.9 - 0.2)) < 0.01 and absf(profit + b.kept + b.lost - 1000.0) < 0.01, "of 1,000 the house gets %d, and the rest is accounted for" % profit)
	b.trust = 0.0
	ok(Stewards.missing(b) == 0.0, "an honest one never takes more, even without trust")
	b.straight = false
	ok(Stewards.missing(b) > 0.14, "another one does")
	b.trust = 90.0
	b.short = 0.0
	ok(Stewards.hands_over(g, b, 1000.0) > profit + 40.0, "trust makes them cheaper and better")
	# A year with nobody, a clerk, the cheapest and the best. The same dice.
	var made := {}
	for who in ["clerk", "cheap", "best"]:
		var h := _new()
		if who == "clerk":
			Lending.hire_clerk(h, "sanbi")
		else:
			var three := Stewards.candidates(h, "sanbi")
			Stewards.hire(h, "sanbi", three[0 if who == "cheap" else 2])
		h.towns.sanbi.set = true
		var from := float(h.towns.sanbi.get("earned", 0.0))
		Check.play(h, 300)
		made[who] = float(h.towns.sanbi.earned) - from
	ok(made.clerk > maxf(made.best, made.cheap) and minf(made.best, made.cheap) > made.clerk * 0.5, "300 days bring %s with a clerk on the same terms, %s with the best steward, %s with the cheapest" % [Balls.words(made.clerk), Balls.words(made.best), Balls.words(made.cheap)])


## One of the dear ones may be greedy, so now and then they're no bargain. Over
## all cities they are.
func _worth_it() -> void:
	var net := [0.0, 0.0]
	for t: Dictionary in _cities():
		var g := _new(t.id)
		for year in [720, 900, 1100, 1300]:
			g.day = VrakiDate.start_of(year)
			var three := Stewards.candidates(g, t.id)
			if three.size() == 3:
				net[0] += three[0].skill - three[0].share
				net[1] += three[2].skill - three[2].share
	var n := _cities().size() * 4.0
	ok(net[1] / n > net[0] / n + 0.03, "of every 100 the dearest hands over %d and the cheapest %d, over all cities" % [roundi(net[1] / n * 100.0), roundi(net[0] / n * 100.0)])


func _by_hand() -> void:
	var g := _new()
	var b := _with(g, "sanbi", "straight")
	var s: Dictionary = g.towns.sanbi.shops[0]
	Lending.lend(g, "sanbi", 0)
	s = g.towns.sanbi.shops[0]
	s.s = "ready"
	s.o = float(s.p) + 100.0
	var before := float(b.kept)
	Lending.collect(g, "sanbi", 0)
	ok(float(b.kept) == before, "what you collect yourself has no share in it")


func _terms() -> void:
	var g := _new()
	var b := _with(g, "sanbi", "lean", "fair")
	g.towns.sanbi.terms = "shark"
	Stewards.work(g)
	ok(g.towns.sanbi.terms == "fair", "a kind steward lends on fair terms")
	_with(g, "sanbi", "lean", "shark")
	Stewards.work(g)
	ok(g.towns.sanbi.terms == "shark" and g.terms != "shark", "a hard one on shark terms, and your own choice for new offices stays")
	g.towns.sanbi.strain = 30.0
	Stewards.work(g)
	ok(g.towns.sanbi.terms == "fair", "but goes back to fair before Forway comes")
	Stewards.set_terms(g, "sanbi", "neutral")
	g.towns.sanbi.strain = 0.0
	Stewards.work(g)
	ok(g.towns.sanbi.terms == "neutral", "what you set stays")
	Stewards.free_terms(g, "sanbi")
	ok(g.towns.sanbi.terms == "shark" and not g.towns.sanbi.has("set"), "until you let them choose")
	ok(b.who != g.stewards.sanbi.who, "and these were two people")
	# Forway's rules and the backer's still count.
	var allowed := Lending.terms_allowed(g)
	ok(g.towns.sanbi.terms in allowed, "nobody goes against the backer")


func _late() -> void:
	var g := _new()
	for case: Array in [["mercy", "forgiven"], ["takes", "seized"]]:
		_with(g, "sanbi", case[0])
		var before := int(g.stats.get(case[1], 0))
		for i in (g.towns.sanbi.shops as Array).size():
			Lending.lend(g, "sanbi", i)
			var s: Dictionary = g.towns.sanbi.shops[i]
			if s.s == "out":
				s.merge({"s": "late", "l": g.day, "d": g.day, "f": true, "t": "neutral"}, true)
				Lending._late(g, "sanbi", i, s)
				g.towns.sanbi.strain = 0.0
				g.forway.ire = {}
		ok(int(g.stats.get(case[1], 0)) > before, "a late loan is %s by the kind that does" % case[1])
	g.away = true
	ok(not Stewards.seizes(g, "sanbi", g.stewards.sanbi), "but nothing is taken while the game is closed")


func _trust() -> void:
	var g := _new()
	_with(g, "sanbi", "lean", "fair")
	g.standing = 80.0
	var liked := Stewards.aim(g, "sanbi")
	g.standing = -80.0
	var hated := Stewards.aim(g, "sanbi")
	ok(liked > hated + 30.0, "a kind steward trusts a kind house (%d) more than a feared one (%d)" % [liked, hated])
	var kinds: Array = Borrowers.rules().remembers.keys().filter(func(k: String) -> bool: return k != "keeps")
	ok(kinds.all(func(k: String) -> bool: return Stewards.rules().trust.kin.has(k)), "everything a family remembers counts for trust %s" % [kinds])
	Stewards.set_terms(g, "sanbi", "shark")
	ok(Stewards.aim(g, "sanbi") < hated and Stewards.reasons(g, "sanbi").any(func(r: Dictionary) -> bool: return r.id == "against"), "and less when told to lend like a shark")
	var b: Dictionary = g.stewards.sanbi
	b.till = 99999999
	b.straight = false
	b.trust = 0.0
	b.earned = 1000.0
	Stewards.year(g)
	ok(b.last.size() == 3 and b.earned == 0.0 and News.steward_words(b.report[0]) != "", "every year they report: %s" % News.steward_words(b.report[0]))
	var town: Dictionary = g.towns.sanbi
	town.loyalty = 0.5
	for i in 60:
		if not Stewards.all_of(g).is_empty():
			g.stewards.sanbi.trust = 0.0
			Stewards.year(g)
	ok(Stewards.all_of(g).is_empty() and town.loyalty < 0.5, "without any trust they leave, and the town hears of it: %s" % News.words(g.news[-1]))
	g = _new()
	_with(g, "sanbi", "lean")
	g.stewards.sanbi.trust = 90.0
	Stewards.new_head(g)
	ok(g.stewards.sanbi.trust < 90.0 and g.stewards.sanbi.trust > 50.0, "a new head of the house has some trust to win back")


func _going() -> void:
	var g := _new()
	_with(g, "sanbi", "lean")
	var b: Dictionary = g.stewards.sanbi
	var all := Stewards.people_of("sanbi")
	ok(int(b.till) > int(g.day) and VrakiDate.year(int(b.till)) <= all.died(int(b.who)), "they stop before they die")


func _family() -> void:
	var over := 0
	var kids := 0
	var ended := 0
	var years := 0
	for t: Dictionary in _cities():
		var g := _new(t.id)
		var three := Stewards.candidates(g, t.id)
		if three.is_empty():
			continue
		Stewards.hire(g, t.id, three[1])
		var all := Stewards.people_of(t.id)
		while not Stewards.all_of(g).is_empty() and VrakiDate.year(int(g.day)) < 1385:
			var before := int(g.stewards[t.id].who)
			g.stewards[t.id].trust = 80.0
			g.day = int(g.stewards[t.id].till)
			Stewards.year(g)
			if Stewards.all_of(g).is_empty():
				ended += 1
			else:
				var now := int(g.stewards[t.id].who)
				over += 1
				kids += 1 if now in all.kids(before) else 0
				if now == before or not all.alive(now, VrakiDate.year(int(g.day))) or int(g.stewards[t.id].till) <= int(g.day) or absf(float(g.stewards[t.id].trust) - 62.0) > 8.0:
					failures += 1
					print("  FAIL  %s: %d follows %d" % [t.id, now, before])
		years += VrakiDate.year(int(g.day)) - 700
	ok(over > 0 and kids > over / 3 and ended > 0, "over %d cities the family took over %d times, %d of them a child, and a family lasts about %d years" % [_cities().size(), over, kids, years / maxi(1, ended)])


func _raise() -> void:
	var g := _new()
	_with(g, "sanbi", "asks")
	var b: Dictionary = g.stewards.sanbi
	Stewards.council(g)
	ok(not b.has("asks"), "nobody asks for more on the first day")
	g.day = int(g.day) + 11 * VrakiDate.YEAR
	Stewards.council(g)
	ok(b.has("asks") and b.asks > b.share, "an ambitious one does after ten years: %s" % News.words(g.news[-1]))
	Stewards.answer(g, "sanbi", true)
	ok(absf(b.share - 0.23) < 0.001 and b.trust > 50.0 and not b.has("asks"), "yes costs a share and wins trust")
	g.day = int(g.day) + 11 * VrakiDate.YEAR
	Stewards.council(g)
	g.day = int(g.day) + VrakiDate.YEAR
	Stewards.council(g)
	ok(absf(b.share - 0.23) < 0.001 and b.trust < 60.0 and not b.has("asks"), "and no answer is a no")


func _growing() -> void:
	var g := _new()
	_with(g, "sanbi", "lean")
	Stewards.work(g)
	ok(int(g.towns.sanbi.level) == 10, "they build nothing you didn't allow")
	Gambits.edit(g, "sanbi", [Gambits.make("price-under", "level")])
	Stewards.work(g)
	ok(int(g.towns.sanbi.level) == 11, "and one level at a time once you do: %s" % News.steward_words(g.stewards.sanbi.report[-1]))


func _saved() -> void:
	var g := _new()
	Stewards.hire(g, "sanbi", Stewards.candidates(g, "sanbi")[1])
	Check.play(g, 700, func(h: Dictionary) -> void:
		if int(h.day) % 10 == 0:
			Stewards.work(h))
	var back := SaveFile.checked(JSON.parse_string(JSON.stringify(g, "", true, true)))
	Mods.dirty()
	var here := g.duplicate(true)
	Sim.run(here, 200)
	Mods.dirty()
	Sim.run(back, 200)
	ok(absf(float(here.money) - float(back.money)) < 0.01 and int(here.rng) == int(back.rng), "a saved steward goes on the same")
	back.stewards["sanbi"].who = 9999999
	back.stewards["nowhere"] = (back.stewards.sanbi as Dictionary).duplicate(true)
	ok(SaveFile.checked(back).stewards.is_empty(), "somebody who isn't in the files, or a town that's gone, is left out")
	g.erase("stewards")
	Mods.dirty()
	var old := SaveFile.checked(JSON.parse_string(JSON.stringify(g, "", true, true)))
	Sim.run(old, 100)
	ok(Stewards.can_hire(old, "sanbi") == "" and Stewards.hire(old, "sanbi", Stewards.candidates(old, "sanbi")[0]), "a save from before stewards plays on, and can hire one")


## In a browser the people arrive after the game: nothing may break before.
func _not_here_yet() -> void:
	var g := _new()
	Stewards.hire(g, "sanbi", Stewards.candidates(g, "sanbi")[1])
	var kept: Dictionary = People._regions.duplicate()
	for r: String in kept:
		People._regions[r] = null
	Stewards.work(g)
	Stewards.year(g)
	Stewards.council(g)
	Sim.run(g, 60)
	ok(Stewards.candidates(g, "sanbi").is_empty() and not Stewards.of(g, "sanbi").is_empty() and Stewards.reasons(g, "sanbi").is_empty(), "without the people's files a steward still works")
	People._regions = kept
