extends Check
## The people behind the counters: that they're real people of their town, that
## families take over and remember, and that a save keeps them.


func _init() -> void:
	_people()
	_cliff()
	_everywhere()
	_after_them()
	_remembering()
	_old_saves()
	_not_here_yet()
	done("BORROWERS")


func _new(town := "sanbi") -> Dictionary:
	var g := House.new_game("Test", "flatland-bandit-families", 5)
	g.money = 1e9
	Lending.new_office(g, town, 10)
	return g


func _people() -> void:
	for r: Dictionary in Vraki.regions():
		var all := People.of(r.id)
		ok(all != null and all.count > 50000, "%s: its people open" % r.id)
		var town: String = all._towns[0]
		var here := all.living_in(town, 1015)
		var good := true
		for p in here:
			for q in all.parents(p):
				good = good and p in all.kids(q) and all.born(q) < all.born(p)
			good = good and all.badge(p, 1015) != "" and all.town(p, 1015) == town and all.leaves(p, 1015) > 1015
		ok(here.size() > 1000 and good, "%s: %d people in %s in 1015, with names and families that fit" % [r.id, here.size(), town])
	ok(People.take("nowhere", PackedByteArray([1, 2, 3])) == null, "something else isn't taken for a file of people")


## Nobody around a baby from the Goodbye Cliff knows whose it is (Lore).
func _cliff() -> void:
	var all := People.of("gandew")
	var n := 0
	var told := 0
	for p in all.count:
		if all.thrown(p):
			n += 1
			if not all.parents(p).is_empty() or p in all.kids(all._mother[p]):
				told += 1
	ok(n > 100 and told == 0, "%d babies thrown from the Goodbye Cliff, and no family tree tells" % n)


func _everywhere() -> void:
	var g := _new()
	for t: Dictionary in Vraki.lending_towns():
		if not g.towns.has(t.id):
			Lending.new_office(g, t.id, 50)
	var wrong: Array = []
	var empty: Array = []
	for year in [700, 1039, 1380]:
		g.day = VrakiDate.start_of(year)
		for id: String in g.towns:
			Borrowers.look_all(g, id)
			var all := People.of(People.region_of(id))
			var seen := {}
			for s: Dictionary in g.towns[id].shops:
				if not s.has("who"):
					empty.append(id)
				elif seen.has(s.who) or not Borrowers.fits(all, s.who, id, year) or all.age(s.who, year) < 18 or all.race(s.who) == "sorefaries" or int(s.till) <= int(g.day):
					wrong.append([id, s])
				seen[s.get("who", -1)] = true
	ok(wrong.is_empty(), "every borrower is a grown person who lives there and works, once each")
	# Nobody in Cruro has a name, and two people live on Rich Island (both Lore).
	ok(empty.all(func(id: String) -> bool: return id in ["cruro", "rich-island"]), "and every town has enough of them, except %s" % str(empty.filter(func(id: String) -> bool: return not id in ["cruro", "rich-island"])))


func _after_them() -> void:
	var g := _new("tobame")
	var all := People.of("tolerideme")
	var shops: Array = g.towns.tobame.shops
	var changes := 0
	var family := 0
	for year in range(701, 1390):
		g.day = VrakiDate.start_of(year)
		for i in shops.size():
			var before := Borrowers.who(shops[i])
			Borrowers.look(g, "tobame", i)
			var now := Borrowers.who(shops[i])
			if now != before:
				changes += 1
				if now in all.kids(before) + all.siblings(before) or now == all.partner(before, all.died(before) - 1):
					family += 1
	ok(changes > 20 and family * 2 > changes, "over 690 years %d people came after another, %d of them family" % [changes, family])
	g.day = 0
	var h := _new("tobame")
	var first := Borrowers.who(h.towns.tobame.shops[0])
	for i in 8:
		Lending.lend(h, "tobame", 0)
		h.towns.tobame.shops[0].s = "ready"
		Lending.collect(h, "tobame", 0)
	ok(Borrowers.who(h.towns.tobame.shops[0]) == first, "the same person borrows again and again")


func _late(g: Dictionary, town: String, i: int) -> void:
	var s: Dictionary = g.towns[town].shops[i]
	s.merge({"s": "late", "t": "shark", "r": 0.04, "p": 100.0, "o": 100.0, "b": int(g.day) - 30, "d": int(g.day) + 90, "l": int(g.day), "x": 0, "k": 0.0}, true)


func _remembering() -> void:
	var g := _new("tobame")
	var all := People.of("tolerideme")
	var shops: Array = g.towns.tobame.shops
	var i := 0
	var mother := -1
	# Somebody with a grown child who can take over.
	for p in all.living_in("tobame", 700):
		var kids := all.kids(p).filter(func(k: int) -> bool: return Borrowers.fits(all, k, "tobame", all.died(p)))
		if Borrowers.fits(all, p, "tobame", 700) and all.leaves(p, 700) == all.died(p) and not kids.is_empty():
			mother = p
			break
	shops[i] = {"s": "idle", "d": 1, "who": mother, "till": VrakiDate.start_of(all.died(mother))}
	for n in range(1, shops.size()):
		shops[n] = {"s": "shut", "d": Lending.NEVER}
	_late(g, "tobame", i)
	Lending.forgive(g, "tobame", i)
	ok(shops[i].kin == "forgiven" and Borrowers.who(shops[i]) == mother and News.words(g.news[-1]).contains(all.badge(mother, 700)), "a forgiven borrower remembers it: %s" % News.words(g.news[-1]))
	ok(Borrowers.pays(0.6, shops[i]) > 0.6 and Borrowers.pays(0.6, {}) == 0.6, "and pays more often")
	g.day = int(shops[i].till)
	Borrowers.look(g, "tobame", i)
	var child := Borrowers.who(shops[i])
	ok(child in all.kids(mother) and shops[i].kin == "forgiven", "so does the child who takes over: %s" % News.words(g.news[-1]))
	_late(g, "tobame", i)
	Lending.seize(g, "tobame", i)
	ok(shops[i].s == "shut" and not shops[i].has("who") and int(shops[i].left) == child and Borrowers.taken(g, "tobame").has(child), "whoever loses the shop is gone from the counter")
	var why := Borrowers.remembers(g, "tolerideme", child, VrakiDate.year(int(g.day)))
	ok(why[0] == "seized" and why[1] == child, "and that is what they remember now, not the kindness to their parent")
	_late(g, "tobame", 1)
	shops[1].who = mother
	Lending.forgive(g, "tobame", 1, "clerk")
	ok(g.deeds.size() == 2, "what a clerk does by the rules isn't remembered")
	for n in 600:
		g.deeds["sanbi/%d" % n] = ["forgiven", 700]
	Borrowers.remember(g, "tobame", {"who": child}, "forgiven")
	ok(g.deeds.size() == int(Borrowers.rules().remembers.keeps) and g.deeds.has("tolerideme/%d" % child), "the oldest deeds are forgotten first")


func _old_saves() -> void:
	var g := _new()
	var before: Array = g.towns.sanbi.shops.map(func(s: Dictionary) -> Array: return [int(s.who), int(s.till)])
	Borrowers.remember(g, "sanbi", g.towns.sanbi.shops[0], "forgiven")
	var back := SaveFile.from_text(SaveFile.to_text(g))
	Borrowers.look_all(back, "sanbi")
	ok(back.towns.sanbi.shops.map(func(s: Dictionary) -> Array: return [int(s.who), int(s.till)]) == before and back.towns.sanbi.shops[0].kin == "forgiven", "a save keeps who borrows, and what they remember")
	var old := SaveFile.from_text(FileAccess.get_file_as_string("res://tests/save_v1.txt"))
	for id: String in old.towns:   # as Game does when it opens one
		Borrowers.look_all(old, id)
	var known := 0
	for id: String in old.towns:
		known += (old.towns[id].shops as Array).filter(func(s: Dictionary) -> bool: return s.has("who")).size()
	ok(known > 0, "in a save from before, %d borrowers get their names" % known)


## In a browser the file comes later: the same house, day for day, as long as
## no family has anything to remember.
func _not_here_yet() -> void:
	var with := _new()
	var kept := People._regions.duplicate()
	People._regions = {"sanbi": null, "tolerideme": null, "freeish": null, "gandew": null}
	var without := _new()
	for g: Dictionary in [without, with]:
		for id: String in g.towns:
			g.towns[id].clerk = true
		Sim.run(g, 700)
		if g == without:
			People._regions = kept
	ok(not without.towns.sanbi.shops[0].has("who") and without.money == with.money and without.rng == with.rng, "without its people a house does exactly the same")
	Borrowers.arrived(without, "sanbi")
	ok(without.towns.sanbi.shops.any(func(s: Dictionary) -> bool: return s.has("who")), "and they get their names when the file is there")
