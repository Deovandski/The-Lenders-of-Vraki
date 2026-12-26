class_name Vraki
extends RefCounted
## The world the house lends in: towns, zones, roads and the faction history,
## read from world/ (gathered by tools/world.ts). Nothing here is the game's
## own except how a town's population turns into borrowers and loan sizes
## (data/economy.json) and which region counts for a town on a border
## (data/regions.json).

static var _ends := {}       # faction -> its last year
static var _towns := {}
static var _holds := {}   # ground -> Array of {faction, years}


## Every town, by id. Each: id, name, kind (kingdom, city, village), x, y,
## pop, zone, region, regions, coast, lends, borrowers, size, levels, tax.
static func towns() -> Dictionary:
	if _towns.is_empty():
		var regions := Db.data("regions")
		var eco: Dictionary = Db.data("economy").towns
		for raw: Dictionary in Db.world("world").get("towns", []):
			var t := raw.duplicate()
			var id := str(t.id)
			var city := str(t.kind) == "city"
			t.kind = "kingdom" if id in regions.kingdoms else str(t.kind)
			var pop := float(t.pop) if float(t.pop) > 0.0 else (0.0 if city else float(eco.village_pop))
			t.pop = pop
			t.regions = t.economy
			t.region = str(regions.home.get(id, t.economy[0] if not (t.economy as Array).is_empty() else ""))
			t.lends = pop > 0.0 and t.region != "" and not id in regions.no_lending
			t.borrowers = clampi(roundi(float(eco.borrowers) + float(eco.borrowers_per_doubling) * log(maxf(pop, 1.0) / 300.0) / log(2.0)), 2, int(eco.most_borrowers))
			t.size = float(eco.size) * pow(maxf(pop, 1.0) / 1000.0, float(eco.size_power))
			t.levels = int(Db.data("economy").office["city_levels" if city else "village_levels"])
			t.tax = float(regions.tax[t.kind])
			_towns[id] = t
	return _towns


static func town(id: String) -> Dictionary:
	return towns().get(id, {})


static func lending_towns() -> Array:
	return towns().values().filter(func(t: Dictionary) -> bool: return t.lends)


static func regions() -> Array:
	return Db.world("world").get("regions", [])


## A town's name, in the game's language.
static func town_name(id: String) -> String:
	return Words.named(town(id).get("name", id))


## "Sanbi Region", in the game's language.
static func region_name(id: String) -> String:
	for r: Dictionary in regions():
		if r.id == id:
			return Words.named(r.name)
	return id


## Only "Sanbi", where there's little room.
static func region_short(id: String) -> String:
	for r: Dictionary in regions():
		if r.id == id:
			return Words.named(str(r.name).trim_suffix(" Region"))
	return id


## How far apart two towns are, in the map's own km.
static func km(a: String, b: String) -> float:
	var ta := town(a)
	var tb := town(b)
	return Vector2(ta.x, ta.y).distance_to(Vector2(tb.x, tb.y)) * float(Db.world("world").km_per_px)


# ---------------------------------------------------------------- factions

static func faction(id: String) -> Dictionary:
	for f: Dictionary in Db.world("factions").get("factions", []):
		if f.id == id:
			return f
	return {}


static func _by_ground() -> Dictionary:
	if _holds.is_empty():
		for h: Dictionary in Db.world("factions").get("holds", []):
			_holds.get_or_add(str(h.ground), []).append(h)
	return _holds


## How strongly a hold stands in a year: 0 none, 1 present, 2 strong, 3 runs
## it. Between two steps it moves in a straight line (factions.json, _about).
static func strength(years: Array, at: float) -> float:
	if years.is_empty() or at < float(years[0][0]) or at > float(years[-1][0]):
		return 0.0
	for i in years.size() - 1:
		var a: Array = years[i]
		var b: Array = years[i + 1]
		if at <= float(b[0]):
			return lerpf(float(a[1]), float(b[1]), 0.0 if b[0] == a[0] else (at - float(a[0])) / (float(b[0]) - float(a[0])))
	return float(years[-1][1])


## Who stands on a ground (a zone id, or "place:<town id>"), strongest first:
## [[faction id, strength], …].
static func holders(ground: String, at: float) -> Array:
	var out: Array = []
	for h: Dictionary in _by_ground().get(ground, []):
		var s := strength(h.years, at)
		if s >= 0.5:
			out.append([str(h.faction), s])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


## The last year a faction stands anywhere.
static func faction_ends(id: String) -> int:
	if _ends.is_empty():
		for h: Dictionary in Db.world("factions").get("holds", []):
			_ends[str(h.faction)] = maxi(int(_ends.get(str(h.faction), 0)), int(h.years[-1][0]))
	return int(_ends.get(id, 0))


## How strong it is where it's strongest, 0 when it's nowhere.
static func faction_peak(id: String, at: float) -> float:
	var most := 0.0
	for h: Dictionary in Db.world("factions").get("holds", []):
		if str(h.faction) == id:
			most = maxf(most, strength(h.years, at))
	return most


## Everyone in a town: those who hold the town itself, then the land around it.
static func factions_in(id: String, at: float) -> Array:
	var out := holders("place:" + id, at)
	for h: Array in holders(str(town(id).zone), at):
		if not out.any(func(o: Array) -> bool: return o[0] == h[0]):
			out.append(h)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


## What the world tells in a year: [[text, faction id or ""], …].
static func events(year: int) -> Array:
	var out: Array = []
	for e: Dictionary in Db.world("factions").get("world", []):
		if int(e.year) == year:
			out.append([str(e.text), ""])
	for e: Dictionary in Db.world("factions").get("events", []):
		if int(e.year) == year:
			out.append([str(e.text), str(e.faction)])
	return out


## What happened, up to a year, to the factions that have ever stood in a
## town: [{year, faction, text}, …], newest first.
static func history(id: String, year: int) -> Array:
	var here := {}
	for ground: String in ["place:" + id, str(town(id).get("zone", ""))]:
		for h: Dictionary in _by_ground().get(ground, []):
			if not (h.years as Array).is_empty() and float(h.years[0][0]) <= year:
				here[str(h.faction)] = true
	var out: Array = Db.world("factions").get("events", []).filter(func(e: Dictionary) -> bool: return int(e.year) <= year and here.has(str(e.faction)))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.year) > int(b.year) if a.year != b.year else str(a.text) < str(b.text))
	return out


## Whose history a line of the book is, or "": the book keeps only the line.
static func faction_told(english: String) -> String:
	for e: Dictionary in Db.world("factions").get("events", []):
		if e.text == english:
			return str(e.faction)
	return ""
