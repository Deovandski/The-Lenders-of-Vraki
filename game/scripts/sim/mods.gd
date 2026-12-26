class_name Mods
extends RefCounted
## Everything that bends a number, in one place: the family's traditions, the
## backer's bonus and catch, choices that last a few years, the ground the
## backer's faction holds, who a rival sent to sit in an office, and
## influence in a kingdom or in Forway.
##
## Names that multiply (`mult`): size (loans), unpaid (who misses the day),
## hand (knocking), ire, bill, open and level (what offices cost), away,
## loyal, clerk, strain, renown, seize_ire, flee, calm (how fast ire fades).
## Names that add (`add`): inherit, cut (a share of every collection), passive
## (a share of a month's lending, from nowhere), seize, knock.

static var _cache := {}
static var _for: Dictionary
static var _year := -1


## Call when something above changed. A new year does it by itself.
static func dirty() -> void:
	_cache.clear()


static func _fresh(g: Dictionary) -> void:
	var year := VrakiDate.year(int(g.day))
	if year != _year or not is_same(_for, g):
		_cache.clear()
		_year = year
		_for = g


static func mult(g: Dictionary, name: String, town := "") -> float:
	_fresh(g)
	var key := name + "|" + town
	if not _cache.has(key):
		_cache[key] = _mult(g, name, town) * Influence.bends(g, name, town)
	return _cache[key]


static func add(g: Dictionary, name: String) -> float:
	_fresh(g)
	var key := "+" + name
	if not _cache.has(key):
		_cache[key] = _add(g, name)
	return _cache[key]


static func rules(g: Dictionary) -> Dictionary:
	_fresh(g)
	if not _cache.has("rules"):
		_cache["rules"] = Backers.rules(str(g.backer), VrakiDate.year(int(g.day)))
	return _cache["rules"]


static func traditions() -> Array:
	return Db.data("traditions").get("traditions", [])


static func _mult(g: Dictionary, name: String, town: String) -> float:
	var v := 1.0
	for t: Dictionary in traditions():
		var rank := int(g.traditions.get(t.id, 0))
		if rank > 0:
			v *= pow(float(t.get("mods", {}).get(name, 1.0)), rank)
	for m: Dictionary in g.mods:
		v *= float(m.get(name, 1.0)) if name != "inherit" else 1.0
	if town != "":
		v *= Rivals.trouble_times(g, name, town)
	var r := rules(g)
	if g.get("angry", false):
		return v * float(r.get("angry", {}).get("mods", {}).get(name, 1.0))
	v *= float(r.get("mods", {}).get(name, 1.0))
	if town == "":
		return v
	var near: Dictionary = r.get("near", {})
	if not near.is_empty() and Backers.within(near, town):
		var here := float(near.get("mods", {}).get(name, 1.0))
		if name == "bill" and r.get("grows", {}).has("bill_near"):
			here = minf(1.0, here + float(r.grows.bill_near) * years_backed(g))
		v *= here
	var beyond: Dictionary = r.get("beyond", {})
	if not beyond.is_empty() and not Backers.within(beyond, town):
		v *= float(beyond.get("mods", {}).get(name, 1.0))
	if name == "size":
		v *= 1.0 + float(r.get("per_village", 0.0)) * villages(g)
		if on_ground(g, town):
			v *= 1.0 + float(Db.data("economy").ground_bonus)
	return v


static func _add(g: Dictionary, name: String) -> float:
	var v := 0.0
	for t: Dictionary in traditions():
		v += float(t.get("add", {}).get(name, 0.0)) * int(g.traditions.get(t.id, 0))
	if name == "inherit":
		for m: Dictionary in g.mods:
			v += float(m.get("inherit", 0.0))
	var r := rules(g)
	if g.get("angry", false):
		return v
	return v + float(r.get("add", {}).get(name, 0.0)) + float(r.get("grows", {}).get(name, 0.0)) * years_backed(g)


## How far a town is from the closest office, in km.
static func nearest_office(g: Dictionary, town: String) -> float:
	_fresh(g)
	var key := "km|" + town
	if not _cache.has(key):
		var nearest := INF
		for other: String in g.towns:
			nearest = minf(nearest, Vraki.km(town, other))
		_cache[key] = nearest
	return _cache[key]


## The city whose steward a town has, or "": its own in a city or kingdom, the
## nearest one of the region in a village. Stewards.seat() is "" where the
## player took the town back.
static func nearest_steward(g: Dictionary, town: String) -> String:
	_fresh(g)
	var key := "steward|" + town
	if not _cache.has(key):
		var seat := ""
		var stewards: Dictionary = g.get("stewards", {})
		if not stewards.is_empty():
			if Vraki.town(town).kind != "village":
				seat = town if stewards.has(town) else ""
			else:
				var nearest := INF
				for other: String in stewards:
					if Vraki.town(other).region == Vraki.town(town).region and Vraki.km(town, other) < nearest:
						nearest = Vraki.km(town, other)
						seat = other
		_cache[key] = seat
	return _cache[key]


## How many borrowers the house has, in a region or everywhere.
static func borrowers(g: Dictionary, region := "") -> int:
	_fresh(g)
	var key := "n|" + region
	if not _cache.has(key):
		var n := 0
		for id: String in g.towns:
			if region == "" or Vraki.town(id).region == region:
				n += (g.towns[id].shops as Array).size()
		_cache[key] = n
	return _cache[key]


static func years_backed(g: Dictionary) -> float:
	return maxf(0.0, float(int(g.day) - int(g.backed_since)) / VrakiDate.YEAR)


static func villages(g: Dictionary) -> int:
	var n := 0
	for id: String in g.towns:
		if Vraki.town(id).kind == "village":
			n += 1
	return n


## Does the backer's own faction stand in this town? Then people borrow more.
static func on_ground(g: Dictionary, town: String) -> bool:
	var faction := str(Backers.get_one(str(g.backer)).get("faction", ""))
	return faction != "" and Rivals.factions_in(g, town).any(func(h: Array) -> bool: return h[0] == faction and h[1] >= 1.0)
