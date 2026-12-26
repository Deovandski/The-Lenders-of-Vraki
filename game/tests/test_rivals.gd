extends Check
## The rival sharks: who is there in every year, how moods add up, what they
## do and what you can do to them, and that a long game stays playable.


func _init() -> void:
	_cast()
	_moods()
	_player()
	_acts()
	_factions()
	_among_them()
	_old_save()
	_centuries()
	done("RIVALS")


func _house(year := 740, backer := "sundeaths-pharaoh") -> Dictionary:
	var g := House.new_game("Test", backer, 7)
	g.day = VrakiDate.start_of(year)
	g.next = int(g.day) + 1
	g.money = 1e6
	g.last_year = 20000.0
	Rivals.dirty()
	return g


func _cast() -> void:
	var known: Array = Rivals.rules().traits.keys()
	var tastes: Array = Rivals.rules().tastes.keys()
	var ids := {}
	for s: Dictionary in Rivals.all():
		ids[s.id] = true
		var good: bool = Vraki.town(s.home).get("lends", false) and s.traits.size() == 2 and s.traits.all(func(t: String) -> bool: return t in known)
		good = good and (s.likes + s.hates).all(func(t: String) -> bool: return t in tastes) and int(s.born) + 18 < int(s.years[0][0]) and int(s.died) >= int(s.years[-1][0])
		if s.has("faction"):
			good = good and not Vraki.faction(s.faction).is_empty()
		if not good:
			ok(false, "%s has a home, two known traits, tastes and a life that fits its years" % s.id)
	ok(ids.size() == Rivals.all().size(), "%d sharks, each with an id of its own" % ids.size())
	ok(Db.data("sharks").ties.all(func(t: Dictionary) -> bool: return ids.has(t.a) and ids.has(t.b)), "every tie is between two of them")
	var least := 99
	var most := 0
	for year in range(700, 1391):
		var n := Rivals.all().filter(func(s: Dictionary) -> bool: return Rivals.course(s.id, year) >= 0.5).size()
		least = mini(least, n)
		most = maxi(most, n)
	ok(least >= 3 and most <= 8, "between %d and %d of them lend in any year" % [least, most])
	for f: Dictionary in Db.world("factions").factions:
		if not Rivals.rules().minds.has(f.id):
			ok(false, "%s has a mind" % f.id)
	var pictures: Texture2D = load("res://assets/sharks.png")
	ok(pictures.get_height() == Rivals.all().size() * 48 and pictures.get_width() == 9 * 48, "everyone has nine portraits (run tools/shark_portraits.py after a change)")


func _moods() -> void:
	var g := _house()
	var here := Rivals.alive(g)
	ok(here.size() >= 3 and Rivals.power(g, here[0]) >= Rivals.power(g, here[-1]), "in 740: %s" % [here])
	var id := "baltazar"
	var before := Rivals.mood(g, id)
	ok(Rivals.gift(g, id) and Rivals.mood(g, id) > before + 15.0, "a gift is liked (%d to %d)" % [before, Rivals.mood(g, id)])
	ok(not Rivals.gift(g, id), "and not twice in a year")
	ok(absf(Rivals.mood(g, id) - clampf(Rivals.reasons(g, id).reduce(func(a: float, r: Dictionary) -> float: return a + r.points, 0.0), -100.0, 100.0)) < 0.01, "a mood is the sum of its reasons")
	var after := Rivals.mood(g, id)
	g.day = int(g.day) + 7 * 365
	ok(Rivals.mood(g, id) < after, "a gift is forgotten")
	g = _house(1280)
	Rivals.remember(g, "marilene", "trouble")
	var hers := -Rivals._weighs(g, "marilene", g.rivals.past[0])
	Rivals.remember(g, "toshiro", "trouble")
	ok(hers > -Rivals._weighs(g, "toshiro", g.rivals.past[1]), "the vengeful hold a longer grudge")
	Rivals.heir(g)
	ok(-Rivals._weighs(g, "marilene", g.rivals.past[0]) < hers, "an heir is blamed less")
	for r: Dictionary in [{"id": "nature"}, {"id": "friends"}, {"id": "crowd"}, {"id": "backer"}] + Rivals.rules().memories.keys().map(func(m: String) -> Dictionary: return {"id": m}) + Rivals.rules().tastes.keys().map(func(t: String) -> Dictionary: return {"id": "taste-" + t}):
		if Effects.about_kind("why-" + str(r.id).replace("_", "-")).is_empty():
			ok(false, "there's a chip for the reason '%s'" % r.id)


func _player() -> void:
	var g := _house()
	var was := Rivals.power(g, "baltazar")
	var said := Rivals.send(g, "baltazar", "accountant")
	ok(said in ["seen", "unseen"] and Rivals.power(g, "baltazar") < was, "an accountant wears a shark down (%.2f to %.2f)" % [was, Rivals.power(g, "baltazar")])
	ok(Rivals.send(g, "baltazar", "bard") == "", "the next one has to wait")
	ok(Rivals.works(g, "baltazar", "accountant") < Rivals.works(_house(), "baltazar", "accountant"), "the same joke works less well twice")
	g = _house()
	ok(Rivals.works(g, "raoni", "bard") > 1.0 and Rivals.works(g, "baltazar", "bard") <= 1.0, "a bard is worse for the proud")
	ok(Rivals.truce(g, "walter") and Rivals.at_truce(g, "walter"), "a truce")
	var mood := Rivals.mood(g, "walter")
	Rivals.tell(g, "walter")
	ok(not Rivals.at_truce(g, "walter") and Rivals.mood(g, "walter") < mood - 50.0 and Rivals.reasons(g, "genzo").any(func(r: Dictionary) -> bool: return r.id == "liar"), "breaking one is remembered by everyone")
	g = _house()
	ok(not Rivals.would_sell(g, "genzo"), "a strong shark doesn't sell")
	Rivals._drift(g, "genzo", -1.5)
	var offices: int = g.towns.size()
	ok(Rivals.buy_out(g, "genzo") and not "genzo" in Rivals.alive(g) and g.towns.size() == offices + 1, "a weak one does, with the office")
	Sim.run(g, 400)
	ok(not "genzo" in Rivals.alive(g), "and doesn't come back")
	g = _house()
	Rivals._drift(g, "walter", -9.0)
	ok(Rivals._fell(g, "walter", true) and int(g.stats.rivals_out) == 1, "pushed to nothing, they close")
	ok(Rivals.size(g, "genzo") > 1000.0 and Rivals.size(g, "walter") == 0.0, "a size in Pearls (%s)" % Balls.words(Rivals.size(g, "genzo")))


func _acts() -> void:
	for a: Dictionary in Rivals.rules().acts:
		var g := _house(790)
		for t: String in ["flatland", "gandew", "freeish", "blood", "tolerideme"]:
			if not g.towns.has(t):
				Lending.new_office(g, t, 5)
			Lending.lend_all(g, t)
		g.ire.sanbi = 50.0
		g.ire.gandew = 50.0
		g.ire.freeish = 50.0
		Rivals.dirty()
		var who := "genzo" if a.by != "faction" else str(Rivals.factions_near(g).keys()[0])
		var news: int = g.news.size()
		var did := false
		for turn in 8:
			did = did or Rivals.act(g, who, a.id)
		ok(did and (g.news as Array).size() > news and not "{" in News.words(g.news[-1]), "%s: %s" % [a.id, News.words(g.news[-1])])
	var g := _house()
	var town: String = g.towns.keys()[0]
	var size := Lending.loan_size(g, town)
	Rivals.of(g).trouble[town] = {"k": "bard", "from": "genzo", "until": int(g.day) + 300}
	Rivals.dirty()
	ok(Lending.loan_size(g, town) < size, "a bard at the office makes loans smaller")
	var was := Rivals.power(g, "genzo")
	ok(Rivals.send_back(g, town) and Rivals.power(g, "genzo") < was and is_equal_approx(Lending.loan_size(g, town), size), "sent back, he sings for them")
	# A late loan goes to whoever lends in that town.
	Lending.lend_all(g, town)
	g.towns[town].shops[0].s = "late"
	ok(Rivals.buyer(_with(g, "gandew"), "gandew").who == "genzo", "the shark in town buys late loans")
	ok(Rivals.buyer(g, "forway").who in ["cornelia", "fine-print"], "and where there's none, the lending faction")


func _with(g: Dictionary, town: String) -> Dictionary:
	if not g.towns.has(town):
		Lending.new_office(g, town)
	return g


func _factions() -> void:
	var g := _house(1100)
	var ground := "place:triangle"
	var before: float = Rivals.holders(g, ground).filter(func(h: Array) -> bool: return h[0] == "triangle-lovers")[0][1]
	Rivals.tell(g, "triangle-lovers")
	var after: float = Rivals.holders(g, ground).filter(func(h: Array) -> bool: return h[0] == "triangle-lovers")[0][1]
	ok(after < before, "telling Forway on a faction sets it back (%.1f to %.1f)" % [before, after])
	ok(Rivals.fund(g, "sand-toll") == false or Rivals.mood(g, "sand-toll") > 0.0, "money for a faction is remembered")
	for i in 130:
		Rivals.month(g)
	ok((g.rivals.sway as Dictionary).size() == 0 or absf(float(g.rivals.sway.get("triangle-lovers", 0.0))) < 0.25, "and in ten years it finds its own course again")


func _among_them() -> void:
	var g := _house(790)
	ok(Rivals.tie(g, "raoni", "edna") < -40.0 and Rivals.tie(g, "edna", "raoni") == Rivals.tie(g, "raoni", "edna"), "two who hate each other, both ways round")
	var alone := Rivals.mood(g, "edna")
	for i in 3:
		Rivals.remember(g, "raoni", "gift")
	ok(Rivals.mood(g, "edna") < alone, "a friend of her enemy is no friend of hers")
	var fights := 0
	for i in 60:
		Rivals._among_them(g)
	fights = (g.news as Array).filter(func(n: Dictionary) -> bool: return n.get("id", "") == "rivals-fight").size()
	ok(fights > 0 and "raoni" in Rivals.alive(g) and "edna" in Rivals.alive(g), "they fight (%d times), and neither finishes the other" % fights)


func _old_save() -> void:
	var g := _house()
	g.erase("rivals")
	var back := SaveFile.from_text(SaveFile.to_text(g))
	Sim.run(back, 400)
	ok(not back.rivals.is_empty() and Rivals.alive(back).size() >= 3, "a save from before the rivals opens, and they move in")
	var again := SaveFile.from_text(SaveFile.to_text(back))
	ok(is_equal_approx(Rivals.mood(again, "genzo"), Rivals.mood(back, "genzo")), "and what they remember is saved")


## A hundred years with a steward: something happens every year or so, and
## it's never the end of anybody who plays calmly.
func _centuries() -> void:
	var g := House.new_game("Test", "sundeaths-pharaoh", 7)
	g.steward.on = true
	var counts := {}
	var last := {"d": -1}
	Check.play(g, VrakiDate.start_of(800), func(h: Dictionary) -> void:
		if int(h.day) % 30 == 0:
			Steward.work(h)
			for n: Dictionary in h.news:
				if int(n.d) == int(h.day) and n.has("id"):
					counts[n.id] = int(counts.get(n.id, 0)) + 1)
	var by_rivals := 0
	for id: String in counts:
		if id.begins_with("rival") or id.begins_with("faction") or id.begins_with("trouble"):
			by_rivals += int(counts[id])
	ok(g.over == "" and by_rivals > 25 and by_rivals < 400, "a hundred years: %d things they did: %s" % [by_rivals, counts])
