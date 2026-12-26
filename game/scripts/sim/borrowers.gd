class_name Borrowers
extends RefCounted
## Who is behind each counter: a real person of Vraki (People), with a family
## that takes over after them and remembers what you did. A shop keeps
##   who   the person's number in their region's file
##   till  the day they're gone: they died, moved away or stopped working
##   kin   what the family remembers: "forgiven", "seized" or nothing
## and the house keeps `deeds`: "<region>/<person>" -> [what, year].
##
## Picking them rolls none of the game's own dice, so a house does the same
## without its people until a family remembers something. Where a file isn't there yet (a browser is
## still fetching it) or nobody has a name (Cruro), a shop just has no `who`.

const KEYS := ["who", "till", "kin"]


static func rules() -> Dictionary:
	return Db.data("borrowers")


## A shop's new state, with whoever was behind the counter still there.
static func stay(old: Dictionary, new: Dictionary) -> Dictionary:
	for key: String in KEYS:
		if old.has(key):
			new[key] = old[key]
	return new


static func who(s: Dictionary) -> int:
	return int(s.get("who", -1))


## Everybody who can't be picked in a town: they have a shop there, they lost
## one not long ago, they're an adventurer with your money, they have a grant, or
## they work for you as a steward.
static func taken(g: Dictionary, id: String, gone := true) -> Dictionary:
	var out := Adventurers.busy(g, People.region_of(id))
	out.merge(Grants.busy(g, People.region_of(id)))
	var t: Dictionary = g.towns[id]
	for s: Dictionary in t.shops:
		if s.has("who"):
			out[int(s.who)] = true
	if gone:
		for p: Variant in t.get("gone", []):
			out[int(p)] = true
	for seat: String in Stewards.all_of(g):
		if People.region_of(seat) == People.region_of(id):
			out[int(g.stewards[seat].who)] = true
	return out


# ---------------------------------------------------------------- somebody behind the counter

## Makes sure there's somebody in shop `i`, today.
static func look(g: Dictionary, id: String, i: int) -> void:
	var s: Dictionary = g.towns[id].shops[i]
	var day := int(g.day)
	# Whoever dies or leaves with a loan running is followed once it's settled.
	if s.s == "shut" or (s.has("who") and (day < int(s.till) or s.s != "idle")):
		return
	var region := People.region_of(id)
	var all := People.of(region)
	if all == null:
		return
	var year := VrakiDate.year(day)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([g.name, id, i, day, int(g.rng)])
	var before := int(s.get("who", s.get("left", -1)))
	var next := -1
	if before >= 0 and before < all.count and (s.has("who") or dice.randf() < float(rules().family_opens)):
		next = _family(g, id, all, before, year)
	if next < 0:
		next = _somebody(g, id, all, year, dice)
	s.erase("left")
	for key: String in KEYS:
		s.erase(key)
	if next < 0:
		return
	s.who = next
	s.till = VrakiDate.start_of(_until(all, next, year))
	var why := remembers(g, region, next, year)
	if not why.is_empty():
		s.kin = why[0]
		if int(why[1]) != next:
			News.add(g, "good" if s.kin == "forgiven" else "bad", "kin-" + str(s.kin), {"who": all.badge(next, year), "relative": all.called(int(why[1]), year), "town": id, "year": int(why[2])})


## The same for every shop of a town, or of all towns of a region whose people
## have just arrived.
static func look_all(g: Dictionary, id: String) -> void:
	for i in (g.towns[id].shops as Array).size():
		look(g, id, i)


static func arrived(g: Dictionary, region: String) -> void:
	for id: String in g.get("towns", {}):
		if People.region_of(id) == region:
			look_all(g, id)


## The shop is boarded up, and whoever had it is gone from the counter.
static func leave(g: Dictionary, id: String, old: Dictionary, new: Dictionary) -> Dictionary:
	if old.has("who"):
		new.left = old.who
		var t: Dictionary = g.towns[id]
		var gone: Array = t.get_or_add("gone", [])
		gone.append(old.who)
		while gone.size() > int(rules().gone):
			gone.pop_front()
	return new


## Can they stand behind a counter in this town?
static func fits(all: People, p: int, id: String, year: int) -> bool:
	if not all.alive(p, year) or not all.grown(p, year) or all.town(p, year) != id:
		return false
	var trade := all.trade(p, year)
	return trade != "" and not trade in rules().never


## The year they're gone from the counter.
static func _until(all: People, p: int, year: int) -> int:
	var out := all.leaves(p, year)
	for t: Array in all.trades_after(p, year):
		if t[1] in rules().never:
			return mini(out, int(t[0]))
	return out


## The children first, the oldest before the others, then the partner, then
## brothers and sisters.
static func _family(g: Dictionary, id: String, all: People, p: int, year: int) -> int:
	var out := taken(g, id)
	var partner := all.partner(p, mini(year, all.died(p) - 1))
	for next: int in all.kids(p) + ([partner] if partner >= 0 else []) + all.siblings(p):
		if not out.has(next) and fits(all, next, id, year) and _until(all, next, year) > year:
			return next
	return -1


## Somebody of the town, by chance: rather one with a place of their own, who
## stays a while.
static func _somebody(g: Dictionary, id: String, all: People, year: int, dice: RandomNumberGenerator) -> int:
	var list := all.about(id, year)
	if list.is_empty():
		return -1
	var out := taken(g, id)
	var spare := -1
	for turn in 120:
		var p := list[dice.randi() % list.size()]
		if out.has(p) or not fits(all, p, id, year):
			continue
		if all.trade(p, year) in rules().first and _until(all, p, year) >= year + int(rules().stays):
			return p
		if spare < 0:
			spare = p
	if spare >= 0:
		return spare
	# A small place: whoever is left, and in the end those who had to go before.
	for others: Dictionary in [out, taken(g, id, false)]:
		for p in list:
			if not others.has(p) and fits(all, p, id, year):
				return p
	return -1


# ---------------------------------------------------------------- what a family remembers

## Something you did to a borrower yourself: "forgiven" or "seized". Whoever
## does it to many at once writes no line for each, and calls hear() after.
static func remember(g: Dictionary, id: String, s: Dictionary, what: String, one := true) -> void:
	var region := People.region_of(id)
	var all := People.of(region)
	if all == null or not s.has("who"):
		return
	var year := VrakiDate.year(int(g.day))
	var deeds: Dictionary = g.get_or_add("deeds", {})
	var key := "%s/%d" % [region, who(s)]
	deeds.erase(key)   # the last one counts, and is the youngest
	deeds[key] = [what, year]
	while deeds.size() > int(rules().remembers.keeps):
		deeds.erase(deeds.keys()[0])
	if one:
		News.add(g, "good" if what == "forgiven" else "bad", what, {"who": all.badge(who(s), year), "town": id})
		hear(g, region)


## The families of everybody who borrows hear what you did, the same day.
static func hear(g: Dictionary, region := "") -> void:
	var year := VrakiDate.year(int(g.day))
	for id: String in g.towns:
		var here := People.region_of(id)
		for s: Dictionary in g.towns[id].shops if region in ["", here] else []:
			var why := remembers(g, here, who(s), year) if s.has("who") else []
			if why.is_empty():
				s.erase("kin")
			else:
				s.kin = why[0]


## [what you did, to whom, in which year], for the closest of somebody's family
## it happened to, back to the great-grandparents. [] when there's nothing.
static func remembers(g: Dictionary, region: String, p: int, year: int) -> Array:
	var deeds: Dictionary = g.get("deeds", {})
	var all := People.of(region) if not deeds.is_empty() else null
	if all == null:
		return []
	var parents := all.parents(p)
	var partner := all.partner(p, year)
	var near: Array = [p] + ([partner] if partner >= 0 else []) + parents + all.kids(p) + all.siblings(p)
	for turn in 2:
		var older: Array[int] = []
		for q in parents:
			older += all.parents(q)
		near += older
		parents = older
	for q: int in near:
		var deed: Variant = deeds.get("%s/%d" % [region, q])
		if deed != null:
			return [str(deed[0]), q, int(deed[1])]
	return []


## The chance that they pay on the day, for a family that remembers.
static func pays(chance: float, s: Dictionary) -> float:
	return clampf(1.0 - (1.0 - chance) * float(rules().remembers[s.kin].unpaid), 0.05, 1.0) if s.has("kin") else chance
