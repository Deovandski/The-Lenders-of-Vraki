class_name House
extends RefCounted
## The guild across the generations: a new game, the council every five
## years, the heir every thirty, how it ends and how it's lost.


static func new_game(name: String, backer: String, seed_ := 0) -> Dictionary:
	var g := {
		"version": SaveFile.VERSION, "id": str(Time.get_unix_time_from_system()).md5_text().left(8), "name": name, "seconds": 0.0,
		"day": 0, "next": 1, "rng": seed_ if seed_ > 0 else randi() & 0x7fffffff,
		"money": 0.0, "lifetime": 0.0, "council_earned": 0.0, "year_earned": 0.0, "month_earned": 0.0, "last_year": 0.0, "months": [],
		"generation": 1, "backer": "", "backed_since": 0, "traditions": {}, "standing": 0.0, "renown": 1.0, "terms": "neutral",
		"ire": {}, "forway": Forway.new_state(), "towns": {}, "closed": {}, "mods": [], "asked": {},
		"yearly": "", "council": {}, "notices": [], "news": [], "stats": {},
		"steward": {"on": false, "leaning": "neutral", "report": []}, "over": "", "ending": "",
	}
	g.money = float(Lending.eco().start_money)
	_take_backer(g, backer)
	News.add(g, "family", "%s opened its first book in %s." % [name, Vraki.town(g.towns.keys()[0]).name])
	return g


static func _take_backer(g: Dictionary, id: String) -> void:
	g.backer = id
	g.backed_since = g.day
	g.angry = false
	g.extended = 0
	Mods.dirty()
	var e := Backers.effects(id)
	for town: String in [str(e.get("start", ""))] + e.get("also", []):
		if town != "" and not g.towns.has(town) and Vraki.town(town).get("lends", false):
			g.closed.erase(town)
			Lending.new_office(g, town)
	var allowed := Lending.terms_allowed(g)
	for town: String in g.towns.keys():
		if town in e.get("closed", []) and g.towns.size() > 1:
			Lending.lose_office(g, town)
		elif not g.towns[town].terms in allowed:
			g.towns[town].terms = allowed[0]
	if not g.terms in allowed:
		g.terms = allowed[0]
	g.money = float(g.money) * float(e.get("start_money", 1.0))
	g.forway.signatures = mini(3, int(g.forway.signatures) + int(e.get("signatures", 0)))


## Something the player has to see before the clock goes on.
static func warn(g: Dictionary, title: String, text: String) -> void:
	g.notices.append({"title": title, "text": text})


static func lose(g: Dictionary, why: String) -> void:
	if g.over == "" and g.ending == "":
		g.over = why


static func waiting(g: Dictionary) -> bool:
	return not (g.council as Dictionary).is_empty() or not (g.notices as Array).is_empty() or g.over != "" or g.ending != ""


# ---------------------------------------------------------------- the council

## The clock stops here. `council`: what was earned, the question, whether an
## heir takes over, and what is settled so far.
static func start_council(g: Dictionary) -> void:
	var day := int(g.day)
	var rules := Mods.rules(g)
	var b := Backers.get_one(str(g.backer))
	var gone := not Backers.there(b, VrakiDate.year(day))
	var early: bool = (gone and rules.get("ends_with", false)) or int(g.get("extended", 0)) > int(rules.get("ends_after_extensions", 99999999))
	g.council = {
		"event": Choices.draw(g, "councils"), "answered": false, "settled": false,
		"heir": VrakiDate.is_succession(day) or (early and day < VrakiDate.last_day()), "early": early and not VrakiDate.is_succession(day),
		"earned": g.council_earned, "offers": [], "last": day >= VrakiDate.last_day(),
	}
	if g.council.event == "":
		g.council.answered = true
	if g.council.heir:
		g.council.offers = tradition_offers(g)


static func answer(g: Dictionary, i: int) -> void:
	var c: Dictionary = g.council
	if c.is_empty() or c.answered:
		return
	c.answered = true
	Choices.apply(g, Choices.event("councils", c.event).options[i].effects)


static func settle(g: Dictionary, pay: bool) -> void:
	var c: Dictionary = g.council
	if c.is_empty() or c.settled:
		return
	c.settled = true
	if pay:
		Forway.pay(g)
	else:
		Forway.skip(g)


## The council is over once the question is answered and the bill settled, and
## the heir is in the chair.
static func end_council(g: Dictionary) -> bool:
	var c: Dictionary = g.council
	if c.is_empty() or not c.answered or not c.settled or c.heir:
		return false
	g.council = {}
	g.council_earned = 0.0
	if c.last and g.over == "":
		g.ending = which_ending(g)
	return true


# ---------------------------------------------------------------- heirs

static func tradition_offers(g: Dictionary) -> Array:
	var left := Mods.traditions().filter(func(t: Dictionary) -> bool: return int(g.traditions.get(t.id, 0)) < int(t.ranks))
	var out: Array = []
	while out.size() < int(Db.data("traditions").offer) and not left.is_empty():
		out.append(left.pop_at(int(Lending.roll(g) * left.size())).id)
	return out


static func fee() -> float:
	return float(Lending.eco().guild_fee)


static func inherits(g: Dictionary) -> float:
	return clampf(float(Lending.eco().inherit) + Mods.add(g, "inherit"), 0.1, 0.95)


## What the family name will be worth: everything ever earned, by its square
## root, never less than now.
static func next_renown(g: Dictionary) -> float:
	var r: Dictionary = Lending.eco().renown
	return maxf(float(g.renown), 1.0 + float(r.worth) * sqrt(float(g.lifetime) / float(r.per)) * Mods.mult(g, "renown"))


## An heir takes the chair: pays the guild's Sapphire, keeps a part of
## everything, adds a tradition and picks who stands behind the house.
static func succeed(g: Dictionary, backer: String, tradition: String) -> bool:
	var c: Dictionary = g.council
	if c.is_empty() or not c.heir or not c.settled or g.over != "":
		return false
	var by_hand: bool = Mods.rules(g).get("late_by_hand", false)
	for id: String in g.towns:
		for i in (g.towns[id].shops as Array).size():
			var s: Dictionary = g.towns[id].shops[i]
			if s.s in ["out", "ready"] or (s.s == "late" and not by_hand):
				g.money = float(g.money) + float(s.p)
			if not s.s in ["shut", "rival"]:
				g.towns[id].shops[i] = {"s": "idle", "d": int(g.day) + 1}
	if float(g.money) < fee():
		lose(g, "no-name")
		return false
	var share := inherits(g)
	g.money = maxf((float(g.money) - fee()) * share, float(Lending.eco().start_money) * float(g.renown))
	g.renown = next_renown(g)
	if tradition != "":
		g.traditions[tradition] = int(g.traditions.get(tradition, 0)) + 1
	var levels := minf(1.0, float(Lending.eco().inherit_levels) + share - float(Lending.eco().inherit))
	for id: String in g.towns:
		var t: Dictionary = g.towns[id]
		t.level = maxi(1, ceili(int(t.level) * levels))
		t.shops = (t.shops as Array).slice(0, Lending.open_shops(id, t.level))
		t.loyalty = float(t.loyalty) * 0.8
	for r: String in g.ire:
		g.ire[r] = float(g.ire[r]) * 0.5
	g.standing = float(g.standing) * 0.7
	g.forway.bribes = 0
	g.generation = int(g.generation) + 1
	_take_backer(g, backer)
	for id: String in g.towns:
		Lending.fill(g, id)
	c.heir = false
	News.add(g, "family", "The %s head of %s took the chair, with %s behind the house." % [VrakiDate.ordinal(int(g.generation)), g.name, Backers.get_one(backer).name])
	return true


# ---------------------------------------------------------------- the end

static func thriving(g: Dictionary) -> int:
	var n := 0
	for t: Dictionary in g.towns.values():
		if float(t.strain) < float(Lending.eco().strain.thrives_under) and float(t.loyalty) >= 0.35:
			n += 1
	return n


static func which_ending(g: Dictionary) -> String:
	for e: Dictionary in Db.data("endings").endings:
		if _reached(g, e):
			return e.id
	return "survived"


static func _reached(g: Dictionary, e: Dictionary) -> bool:
	var towns := (g.towns as Dictionary).size()
	if e.has("backer") and g.backer != e.backer:
		return false
	if e.has("owes_over_bill") and float(g.forway.owes) <= float(g.forway.last_bill) * float(e.owes_over_bill):
		return false
	if e.has("standing_under") and float(g.standing) >= float(e.standing_under):
		return false
	if e.has("standing_over") and float(g.standing) < float(e.standing_over):
		return false
	if towns < int(e.get("min_towns", 0)) or (e.has("thriving_share") and thriving(g) < towns * float(e.thriving_share)):
		return false
	if e.get("every_region", false) and Vraki.regions().any(func(r: Dictionary) -> bool: return Forway.offices_in(g, r.id) == 0):
		return false
	if e.has("ire_under") and Forway.most_ire(g) >= float(e.ire_under):
		return false
	return int(g.day) - int(g.stats.get("unclean_day", 0)) >= int(e.get("clean_years", 0)) * VrakiDate.YEAR


static func ending(id: String) -> Dictionary:
	for e: Dictionary in Db.data("endings").endings:
		if e.id == id:
			return e
	return {}
