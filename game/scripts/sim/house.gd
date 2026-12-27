class_name House
extends RefCounted
## The guild across the generations: a new game, the council every five
## years, the heir every thirty, how it ends and how it's lost.


## With a `seed_` it is the same game every time (tests and Dev Mode's test houses): the id follows it too, because who
## asks for a steward's job is drawn with the id. Without one, both are new.
static func new_game(name: String, backer: String, seed_ := 0) -> Dictionary:
	var g := {
		"version": SaveFile.VERSION, "id": (str(Time.get_unix_time_from_system()) if seed_ <= 0 else "seed %d" % seed_).md5_text().left(8), "name": name, "seconds": 0.0,
		"day": 0, "next": 1, "rng": seed_ if seed_ > 0 else randi() & 0x7fffffff,
		"money": 0.0, "lifetime": 0.0, "council_earned": 0.0, "year_earned": 0.0, "month_earned": 0.0, "last_year": 0.0, "months": [],
		"generation": 1, "backer": "", "backed_since": 0, "traditions": {}, "standing": 0.0, "renown": 1.0, "terms": "neutral",
		"ire": {}, "forway": Forway.new_state(), "towns": {}, "closed": {}, "mods": [], "asked": {},
		"vault": Vault.new_state(), "influence": {}, "gifted": {}, "favours": {},
		"yearly": "", "council": {}, "notices": [], "news": [], "stats": {}, "stewards": {},
		"steward": {"on": false, "leaning": "neutral", "report": []}, "over": "", "ending": "",
	}
	g.money = float(Lending.eco().start_money)
	_take_backer(g, backer)
	g.ledger = Ledger.new_books(g)
	News.add(g, "family", "first-book", {"house": name, "town": g.towns.keys()[0]})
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
	var had := float(g.money)
	g.money = had * float(e.get("start_money", 1.0))
	Ledger.moved(g, "backer", had)
	g.forway.signatures = mini(3, int(g.forway.signatures) + int(e.get("signatures", 0)))


## Something the player has to see before the clock goes on: a warning of
## data/news.json.
static func warn(g: Dictionary, id: String, values := {}) -> void:
	g.notices.append({"id": id, "v": values})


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
	var gone := not Backers.stands(g, b, VrakiDate.year(day))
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
	Stewards.council(g)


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
	Vault.turn_page(g)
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
	Ledger.head_leaves(g)
	var by_hand: bool = Mods.rules(g).get("late_by_hand", false)
	for id: String in g.towns:
		for i in (g.towns[id].shops as Array).size():
			var s: Dictionary = g.towns[id].shops[i]
			if s.s in ["out", "ready"] or (s.s == "late" and not by_hand):
				g.money = float(g.money) + float(s.p)
				Ledger.add(g, "in:paid-back", float(s.p))
			elif s.s == "late":
				Ledger.add(g, "lost:heirs", float(s.p))
			if not s.s in ["shut", "rival"]:
				g.towns[id].shops[i] = Lending.idle(s, int(g.day) + 1)
	if Vault.all(g) < fee():
		lose(g, "no-name")
		return false
	Vault.pay(g, fee(), "out:guild")
	var left := float(g.money)
	var share := inherits(g)
	Vault.inherit(g, share)
	Influence.inherit(g)
	Market.inherit(g, share)
	g.money = maxf(left * share, float(Lending.eco().start_money) * float(g.renown))
	Ledger.moved(g, "inheritance", left)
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
	Rivals.heir(g)
	g.standing = float(g.standing) * 0.7
	g.forway.bribes = 0
	g.generation = int(g.generation) + 1
	Stewards.new_head(g)
	_take_backer(g, backer)
	Ledger.head_arrives(g)
	for id: String in g.towns:
		Lending.fill(g, id)
	c.heir = false
	News.add(g, "family", "heir", {"n": g.generation, "house": g.name, "backer": backer})
	return true


# ---------------------------------------------------------------- the end

static func does_well(t: Dictionary) -> bool:
	return float(t.strain) < float(Lending.eco().strain.thrives_under) and float(t.loyalty) >= 0.35


static func thriving(g: Dictionary) -> int:
	return (g.towns as Dictionary).values().filter(does_well).size()


static func which_ending(g: Dictionary) -> String:
	for e: Dictionary in Db.data("endings").endings:
		if _reached(g, e):
			return e.id
	return "survived"


static func _reached(g: Dictionary, e: Dictionary) -> bool:
	return needs(g, e).all(func(n: Dictionary) -> bool: return n.met)


## What an ending asks for and what the house has today: [{id, have, want,
## met}], by the names data/endings.json uses. Dev Mode shows them.
static func needs(g: Dictionary, e: Dictionary) -> Array:
	var out: Array = []
	var ask := func(id: String, have: Variant, want: Variant, met: bool) -> void:
		out.append({"id": id, "have": have, "want": want, "met": met})
	var towns := (g.towns as Dictionary).size()
	if e.has("backer"):
		ask.call("backer", str(g.backer), str(e.backer), g.backer == e.backer)
	if e.has("owes_over_bill"):
		var over := float(g.forway.last_bill) * float(e.owes_over_bill)
		ask.call("owes_over_bill", float(g.forway.owes), over, float(g.forway.owes) > over)
	if e.has("standing_under"):
		ask.call("standing_under", float(g.standing), float(e.standing_under), float(g.standing) < float(e.standing_under))
	if e.has("standing_over"):
		ask.call("standing_over", float(g.standing), float(e.standing_over), float(g.standing) >= float(e.standing_over))
	if e.get("no_rivals_left", false):
		ask.call("no_rivals_left", Rivals.others(g).size(), 0, Rivals.others(g).is_empty())
	if e.has("rival_friends"):
		ask.call("rival_friends", Rivals.friends(g), int(e.rival_friends), Rivals.friends(g) >= int(e.rival_friends))
	if e.has("min_towns"):
		ask.call("min_towns", towns, int(e.min_towns), towns >= int(e.min_towns))
	if e.has("thriving_share"):
		var most := ceili(towns * float(e.thriving_share))
		ask.call("thriving_share", thriving(g), most, thriving(g) >= most)
	if e.get("every_region", false):
		var reached := Vraki.regions().filter(func(r: Dictionary) -> bool: return Forway.offices_in(g, r.id) > 0).size()
		ask.call("every_region", reached, Vraki.regions().size(), reached >= Vraki.regions().size())
	if e.has("ire_under"):
		ask.call("ire_under", Forway.most_ire(g), float(e.ire_under), Forway.most_ire(g) < float(e.ire_under))
	if e.has("clean_years"):
		var clean := int(g.day) - int(g.stats.get("unclean_day", 0))
		ask.call("clean_years", clean / VrakiDate.YEAR, int(e.clean_years), clean >= int(e.clean_years) * VrakiDate.YEAR)
	return out


static func ending(id: String) -> Dictionary:
	for e: Dictionary in Db.data("endings").endings:
		if e.id == id:
			return e
	return {}
