extends Check
## Adventurers: who they are, the way they walk, what a loan to one can come
## to, and the quests to find whoever disappears.


func _init() -> void:
	if Adventurers.ranks().is_empty():
		ok(FileAccess.file_exists("res://world/world.json"), "vraki-atlas has no people/adventurers.json yet, so there's nobody to lend to")
		var quiet := House.new_game("Quiet", "flatland-bandit-families", 1)
		Sim.run(quiet, 400)
		ok((quiet.get("adv", {}).get("asks", []) as Array).is_empty(), "and the game goes on without them")
		done("ADVENTURERS")
		return
	_ranks()
	_roads()
	_lending()
	_missing()
	_borrower()
	_famous()
	_years()
	done("ADVENTURERS")


func _ranks() -> void:
	var all := People.of("sanbi")
	var found := [0, 0, 0, 0]
	for p in all.count:
		if all.alive(p, 1015) and all.town(p, 1015) != "":
			var r := Adventurers.rank_in(all, p, 1015)
			if r >= 0:
				found[r] += 1
	# On the Atlas's page it's 251, 88, 21 and 3. A single person may change there, so this isn't exact.
	ok(absi(found[0] - 251) < 13 and absi(found[1] - 88) < 6 and absi(found[2] - 21) < 4 and absi(found[3] - 3) < 3, "the ranks in the Sanbi Region in 1015 are the ones on the Atlas's page %s" % [found])
	var no_quest: Array = Adventurers.ranks().filter(func(r: Dictionary) -> bool: return not Adventurers.lore().quests.any(func(q: Dictionary) -> bool: return q.rank == r.id and q.where != "anywhere"))
	ok(no_quest.is_empty(), "there's a quest for every rank")
	var rules := Adventurers.rules()
	for what: String in ["sizes", "level", "share"]:
		ok(Adventurers.ranks().all(func(r: Dictionary) -> bool: return rules[what].has(r.id)), "every rank has its %s" % what)
	var words: Dictionary = Db.world("people")
	ok((rules.nature as Dictionary).keys().all(func(t: String) -> bool: return t in words.traits or t in words.vices), "every trait and vice in the rules is one people have")
	ok(Quests.posts().all(func(p: Dictionary) -> bool: return Quests.notice(p).name != "" and Adventurers._tier(p.rank) >= 0), "every notice is one of the Atlas's")


func _roads() -> void:
	var far: Array = Vraki.towns().keys().filter(func(id: String) -> bool: return Roads.days("forway", id) > 90 or (id != "forway" and Roads.days("forway", id) < 1))
	ok(far.is_empty(), "there's a way from Forway to every town %s" % [far])
	var w := Roads.way("sanbi", "blood")
	var back := Roads.way("blood", "sanbi")
	ok(w.points.size() == back.points.size() and w.points[0].distance_to(Vector2(Vraki.town("sanbi").x, Vraki.town("sanbi").y)) < 1.0, "and it's as long both ways")
	ok(w.danger >= 1.0 and w.danger <= 3.0, "with a danger")
	var world: Dictionary = Db.world("world")
	ok(world.roads.all(func(r: Dictionary) -> bool: return r.danger.size() == r.points.size()), "every circle has its own")
	ok(Roads.straight(Vector2.ZERO, Vector2(200, 0)).size() == 4, "off the roads, a day is as long as a circle")


func _house(name_ := "Adventure") -> Dictionary:
	var g := House.new_game(name_, "sundeaths-pharaoh", 7)
	g.money = 100000.0
	g.day = 200
	g.ledger = Ledger.new_books(g)
	return g


static func _an_ask(g: Dictionary) -> Dictionary:
	for turn in 60:
		var e := Adventurers.ask(g)
		if not e.is_empty():
			return e
		g.rng = int(g.rng) + 1
	return {}


## Passes days without the rest of the house: only the adventurers.
static func _days(g: Dictionary, n: int, until := Callable()) -> void:
	for i in n:
		if until.is_valid() and until.call():
			return
		g.day = int(g.day) + 1
		Adventurers.day(g)


func _lending() -> void:
	var seen := {}
	var walked := true
	var all_paid := true
	for turn in 60:
		var g := _house("House %d" % turn)
		var e := _an_ask(g)
		if e.is_empty():
			ok(false, "somebody asks")
			return
		if turn == 0:
			ok(g.towns.has(e.town) and int(e.who) >= 0 and Roads.days(e.town, e.to) >= 3, "somebody comes in and asks, with a quest somewhere else")
			ok(not Borrowers.taken(g, e.town).is_empty() and Borrowers.taken(g, e.town).has(int(e.who)), "who can't be behind a counter as well")
			ok(Adventurers.runs(g, e, "shark") > Adventurers.runs(g, e, "fair"), "sharks see more of them disappear")
			ok(not Adventurers.lend(g, 9999, "fair"), "nobody else gets the money")
		var before := float(g.money)
		var lent := Adventurers.size(g, e)
		Adventurers.lend(g, int(e.n), "neutral")
		if absf(before - float(g.money) - lent) > 0.5 or absf(Adventurers.lent_out(g) - lent) > 0.5:
			all_paid = false
		var from := Adventurers.spot(e, g.day)
		var a: Dictionary = g.adv
		for i in 200:
			if (a.out as Array).is_empty() or int(e.x) > 0 or e.s == "rest":
				break
			var here := Adventurers.spot(e, int(g.day))
			_days(g, 1)
			if not (a.out as Array).is_empty() and e.s in ["go", "home"] and here.distance_to(Adventurers.spot(e, int(g.day))) > 700.0:
				walked = false
		if not (a.gone as Array).is_empty():
			seen[a.gone[0].h] = true
			seen.missing = true
		elif int(e.x) > 0:
			seen.empty = true
		else:
			seen.paid = true
			if float(g.money) < before or Adventurers.lent_out(g) > 0.0 or Adventurers.paid_before(g, e) != 1:
				all_paid = false
		if turn == 0:
			ok(from.distance_to(Vector2(Vraki.town(e.town).x, Vraki.town(e.town).y)) < 1.0, "they set out from the office")
	ok(walked, "and are always somewhere on the way, never far from where they were the day before")
	ok(all_paid, "the money goes out once, and comes back with more")
	ok(seen.has("paid") and seen.has("empty") and seen.has("missing"), "some pay, some come back with nothing, and some don't come back %s" % [seen.keys()])


## An adventurer who disappeared, for a reason of the test's own.
func _gone(h: String) -> Array:
	var g := _house("Gone " + h)
	var e := _an_ask(g)
	Adventurers.lend(g, int(e.n), "neutral")
	e.s = "quiet"
	e.h = h
	e.due = int(e.d)
	_days(g, 300, func() -> bool: return not (g.adv.gone as Array).is_empty())
	return [g, g.adv.gone[0]]


func _missing() -> void:
	for h: String in ["ran", "dead"]:
		var made := _gone(h)
		var g: Dictionary = made[0]
		var m: Dictionary = made[1]
		ok(m.s == "missing" and float(m.o) > float(m.p) and g.news[-1].id == "adv-missing", "%s: they're missed after the deadline" % h)
		ok(not Quests.decide(g, int(m.n), "pay"), "%s: nobody can be made to pay before they're found" % h)
		var brought := false
		var tries := 0
		while not brought and tries < 12 and g.adv.gone.has(m) and m.s in ["missing"]:
			tries += 1
			g.money = 100000.0
			var had := float(g.money)
			if not Quests.post(g, int(m.n), 1):
				break
			ok(tries > 1 or float(g.money) <= had - 500.0, "%s: a Kingdom Alert costs its Aquamarine" % h)
			_days(g, 200, func() -> bool: return m.s != "hunt")
			brought = m.s in ["found", "body"]
		if h == "ran":
			ok(m.s == "found" and m.hid == m.at, "ran: somebody brings them back from where they hid, after %d quests" % tries)
			_choices(g, m)
		else:
			ok(m.s == "body" or not g.adv.gone.has(m), "dead: the body is found, or it's too late")
			if m.s == "body":
				var owes := float(m.o)
				ok(Quests.decide(g, int(m.n), "revive") and float(g.adv.out[-1].o) > owes, "dead: a revival you pay for goes on top of the debt")
				_days(g, 400, func() -> bool: return (g.adv.out as Array).is_empty())
				ok((g.adv.out as Array).is_empty(), "and they walk again until it's paid, or they're gone")
	# Nobody looks: in the end it's lost.
	var alone := _gone("ran")
	var g2: Dictionary = alone[0]
	_days(g2, 1000)
	ok((g2.adv.gone as Array).is_empty() and Adventurers.lent_out(g2) == 0.0 and g2.news.any(func(n: Dictionary) -> bool: return n.get("id", "") == "adv-soul-dead"), "when nobody looks they're Presumed Soul Dead, and the loan is lost")


func _choices(g: Dictionary, m: Dictionary) -> void:
	var text := SaveFile.to_text(g)
	for what: String in ["pay", "forgive", "hand"]:
		var h := SaveFile.from_text(text)
		var before := float(h.money)
		ok(Quests.decide(h, int(m.n), what) and (h.adv.gone as Array).is_empty() and Adventurers.lent_out(h) == 0.0, "found: %s settles it, also after a save is opened" % what)
		ok((float(h.money) > before) == (what != "forgive"), "found: and %s" % ("no money comes back" if what == "forgive" else "some of the money is back"))
		if what != "pay":
			ok(Borrowers.remembers(h, m.region, int(m.who), VrakiDate.year(int(h.day)))[0] == {"forgive": "forgiven", "hand": "handed"}[what], "and the family remembers it")


func _borrower() -> void:
	var g := _house("Runaway")
	Lending.set_terms(g, g.towns.keys()[0], "neutral")
	var town: String = g.towns.keys()[0]
	Lending.lend(g, town, 0)
	var s: Dictionary = g.towns[town].shops[0]
	var who := Borrowers.who(s)
	s.s = "late"
	s.l = int(g.day) - 95
	s.d = g.day
	Lending._late(g, town, 0, s)
	ok((g.adv.gone as Array).size() == 1 and int(g.adv.gone[0].who) == who and g.adv.gone[0].kind == "shop", "a borrower who runs away can be looked for too")
	ok(g.towns[town].shops[0].s == "shut" and Borrowers.taken(g, town).has(who), "and their shop is boarded up")
	for i in 20:
		Quests.vanished(g, town, s)
	ok((g.adv.gone as Array).size() == int(Adventurers.rules().shops.keeps), "but only the last few")
	_days(g, 400)
	ok((g.adv.gone as Array).is_empty(), "for a year")


## The ones every game knows, from Vraki Atlas.
func _famous() -> void:
	var list: Array = Adventurers.lore().get("famous", [])
	if list.is_empty():
		print("  nobody famous on Vraki Atlas is approved yet")
		return
	var wrong: Array = []
	for f: Dictionary in list:
		var all := People.of(f.region)
		if Adventurers.rank_in(all, int(f.who), int(f.year)) < 0 or str(f.says) == "":
			wrong.append(f)
	ok(wrong.is_empty(), "the %d famous ones are adventurers in the year they're known for %s" % [list.size(), wrong.slice(0, 3)])
	# One of them, some years before, with an office where they live.
	var f: Dictionary = list.filter(func(x: Dictionary) -> bool: return x.region == "sanbi")[0]
	var g := _house("Famous")
	var year := int(f.year) - 5
	g.day = VrakiDate.start_of(year) + 10
	var town := People.of(f.region).town(int(f.who), year)
	if not g.towns.has(town):
		Lending.new_office(g, town)
	g.towns[town].level = 99
	var came := {}
	for turn in 200:
		g.rng = int(g.rng) + 1
		var e := Adventurers.ask(g)
		if not e.is_empty() and int(e.who) == int(f.who) and e.region == f.region:
			came = e
			break
		Adventurers.of(g).asks = []
	ok(not came.is_empty(), "a famous one walks in where they live")
	if came.is_empty():
		return
	ok(Adventurers.runs(g, came, "shark") == 0.0 and Adventurers.dies(g, came) == 0.0, "and always comes back before the year they're known for")
	g.day = VrakiDate.start_of(int(f.year) + 1)
	ok(Adventurers.runs(g, came, "shark") > 0.0 and Adventurers.dies(g, came) > 0.0, "but not after it")


func _years() -> void:
	for house: Array in [["neutral", "sundeaths-pharaoh"], ["shark", "flatland-bandit-families"]]:
		var g := House.new_game("Years", house[1], 11)
		g.steward.on = true
		g.steward.leaning = house[0]
		Check.play(g, VrakiDate.start_of(730), func(h: Dictionary) -> void:
			if int(h.day) % 10 == 0:
				Steward.work(h))
		var r := Ledger.rows(g, "all")
		var line := func(n: String) -> float: return Ledger.total(Ledger.line(r, n))
		var share: float = line.call("in:adventurers") / maxf(1.0, line.call("earned"))
		print("  %s: %d loans to adventurers, %d missing, %d found, %d soul dead; %d%% of what was earned, lost %d of %d lent" % [house[0], g.stats.get("adventures", 0), line.call("n:vanished"), line.call("n:found"), line.call("n:soul-dead"), share * 100, line.call("lost:adventurers"), line.call("out:lent")])
		ok(int(g.stats.get("adventures", 0)) > 30 and share > 0.005 and share < 0.35, "30 years with a %s steward: adventurers are a part of the business, not all of it" % house[0])
		ok(line.call("in:other") == 0.0 and line.call("out:other") == 0.0 and line.call("lost:other") == 0.0, "and every Pearl has a name")
		ok(Lending.lent_out(g) >= Adventurers.lent_out(g), "what they have is part of what's lent out")
