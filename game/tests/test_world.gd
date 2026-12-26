extends Check
## The world the game reads (tools/world.ts) and the game's own files fit
## together: a town, a zone, a backer or a layout that changes in the other
## repositories either works or is named here.


func _init() -> void:
	var zones: Array = Db.world("world").zones.map(func(z: Dictionary) -> String: return z.id)
	var lost: Array = Vraki.towns().values().filter(func(t: Dictionary) -> bool: return not t.zone in zones).map(func(t: Dictionary) -> String: return t.id)
	ok(lost.is_empty(), "every town stands in a zone %s" % [lost])
	ok(Vraki.lending_towns().size() > 50, "%d towns to lend in" % Vraki.lending_towns().size())
	for id: String in Db.data("regions").home.keys() + Db.data("regions").kingdoms + Db.data("regions").no_lending:
		if Vraki.town(id).is_empty():
			ok(false, "regions.json names %s, and the map doesn't have it" % id)
	_plans()
	_backers()
	_factions()
	_questions()
	ok(Achievements.all().size() > 10 and Mods.traditions().size() >= 6, "achievements and traditions are there")
	done("WORLD")


## Every town can be entered on the map, and there's room for its shops.
func _plans() -> void:
	var layer := TownLayer.new()
	layer._ready()
	var size: Array = Db.world("world").size
	var whole := Rect2(0, 0, size[0], size[1])
	var bad: Array = []
	var bare: Array = []
	for t: Dictionary in Vraki.lending_towns():
		var fine := whole.intersects(layer.area(t.id)) and layer.area(t.id).grow(30.0).has_point(Vector2(t.x, t.y))
		if layer._views[t.id].has("bare"):
			bare.append(t.id)
		elif not FileAccess.file_exists("res://world/towns/%s.png" % layer.whose(t.id)):
			fine = false
		var view: Dictionary = layer._views[t.id]
		fine = fine and (view.spots as Array).size() > int(t.borrowers)
		var spots: Array = (view.spots as Array).slice(0, int(t.borrowers) + 1).map(func(s: Array) -> Vector2: return Vector2(s[0], s[1]))
		for i in spots.size():
			fine = fine and Rect2(Vector2.ZERO, Vector2(view.units[0], view.units[1])).has_point(spots[i])
			for j in range(i + 1, spots.size()):
				# Close enough to tap the wrong one.
				fine = fine and spots[i].distance_to(spots[j]) * TownLayer.DOT_INSIDE > 26.0
		if not fine:
			bad.append(t.id)
	ok(bad.is_empty(), "every town can be entered on the map, with room for its shops %s" % [bad])
	ok(bare.is_empty(), "and every one has its picture %s" % [bare])
	ok((TownLayer._bare(Vraki.lending_towns()[0]).spots as Array).size() == 13, "a town with no picture gets its shops on the bare map")
	layer.free()


func _backers() -> void:
	var wrong: Array = []
	for b: Dictionary in Backers.all():
		var e := Backers.effects(b.id)
		if b.lane != "rival" and e.is_empty():
			wrong.append(b.id + " does nothing")
		for town: String in ([e.start] if e.has("start") else []) + e.get("also", []) + e.get("closed", []):
			if not Vraki.town(town).get("lends", false):
				wrong.append("%s starts in %s" % [b.id, town])
	ok(wrong.is_empty(), "every approved backer has its effects, and starts in a town that lends %s" % [wrong])
	for id: String in Db.data("backer_effects").backers:
		if Backers.get_one(id).is_empty():
			ok(false, "backer_effects.json has %s, and data/backers.json doesn't" % id)
	ok(Backers.offers({}, 700, 1).size() == 6, "six backers to start with")
	var g := House.new_game("Test", "flatland-bandit-families", 3)
	var empty: Array = range(700, 1390, 30).filter(func(y: int) -> bool: return Backers.offers(g, y, 2).is_empty())
	ok(empty.is_empty(), "somebody will back the house in every generation")
	ok(Backers.years({"years": "955 to 1085, back from 1200"}) == [[955, 1085], [1200, 9999]], "years are read from the words")


func _factions() -> void:
	ok(is_equal_approx(Vraki.strength([[700, 0], [800, 2], [900, 2]], 750), 1.0), "a faction's strength moves in a straight line")
	ok(Vraki.strength([[700, 1], [800, 2]], 801) == 0.0, "and is gone after its last year")
	ok(not Vraki.holders("place:triangle", 1039).is_empty(), "somebody runs Triangle in 1039")
	var notes: Array = []
	for y in range(700, 1391):
		for e: Array in Vraki.events(y):
			if "approved" in e[0]:
				notes.append(e[0])
	ok(notes.is_empty(), "no working notes in the news %s" % [notes])


func _questions() -> void:
	var known := ["money_share", "stolen_share", "earn_share", "due_share", "ire", "strain", "loyalty", "standing", "signatures", "mod", "cancel_loans", "shut_shops", "region", "lose_office", "lose_village", "lose_clerk", "free_village", "forgive_late", "gamble"]
	var wrong: Array = []
	for kind in ["gatherings", "councils"]:
		for e: Dictionary in Db.data(kind).events:
			if not e.options.any(func(o: Dictionary) -> bool: return o.get("safe", false)):
				wrong.append(e.id + " has no safe answer")
			for o: Dictionary in e.options:
				for k: String in o.effects:
					if not k in known:
						wrong.append("%s: %s" % [e.id, k])
	ok(wrong.is_empty(), "every question has a safe answer and effects that exist %s" % [wrong])
