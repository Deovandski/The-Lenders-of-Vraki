class_name Influence
extends RefCounted
## What the house has to say in Forway and in the four kingdoms: 0 to 100 in
## each court (`g.influence`), bought with gifts, spent on favours, and lost by
## itself, in a scandal, or with a king. The numbers are in data/influence.json.
##
## A kingdom's court counts in its region, for the independent towns too.

const COURTS := ["forway", "sanbi", "tolerideme", "freeish", "gandew"]
const NEVER := 100000


static func rules() -> Dictionary:
	return Db.data("influence")


static func court(id: String) -> Dictionary:
	return rules().courts[id]


static func of(g: Dictionary, id: String) -> float:
	return float(g.get("influence", {}).get(id, 0.0))


static func add(g: Dictionary, id: String, points: float) -> void:
	if not g.has("influence"):
		g.influence = {}
	g.influence[id] = clampf(of(g, id) + points, 0.0, 100.0)
	Mods.dirty()


# ---------------------------------------------------------------- gifts

static func price(g: Dictionary, id: String) -> float:
	var gift_: Dictionary = rules().gift
	var c := court(id)
	var base := maxf(float(gift_.least), Choices.year_worth(g) * float(gift_.earned) + Vault.all(g) * float(gift_.owned))
	var v := base * float(c.price) * pow(float(c.growth), of(g, id) / 10.0)
	if c.has("per_office"):
		v *= maxf(float(c.least), 1.0 - float(c.per_office) * Forway.offices_in(g, id))
	# Two digits: nobody at court counts further, and it doesn't change every day.
	var whole := pow(10.0, floorf(log(v) / log(10.0)) - 1.0)
	return roundf(roundf(v / whole) * whole)


## The day a court takes the next gift.
static func next_gift(g: Dictionary, id: String) -> int:
	return int(g.get("gifted", {}).get(id, -NEVER)) + int(rules().gift.every)



static func can_give(g: Dictionary, id: String) -> bool:
	return of(g, id) < 100.0 and int(g.day) >= next_gift(g, id) and Vault.open(g)


static func give(g: Dictionary, id: String) -> bool:
	var cost := price(g, id)
	if not can_give(g, id) or not Lending._spend(g, cost, "out:influence"):
		return false
	if not g.has("gifted"):
		g.gifted = {}
	g.gifted[id] = g.day
	add(g, id, float(rules().gift.points))
	g.stats.gifts = int(g.stats.get("gifts", 0)) + 1
	return true


# ---------------------------------------------------------------- what it does

static func steps(id: String) -> Array:
	return rules().steps["forway" if id == "forway" else "kingdom"]


## What a court does for the house now: {"open": 0.85, "shield": true}.
static func does(g: Dictionary, id: String) -> Dictionary:
	var out := {}
	for s: Dictionary in steps(id):
		if of(g, id) >= float(s.at):
			out.merge(s.does)
	return out


## For Mods: a kingdom's in its region's towns, Forway's on the whole bill.
static func bends(g: Dictionary, name: String, town: String) -> float:
	if not g.has("influence"):
		return 1.0
	var v: Variant = does(g, "forway" if town == "" else str(Vraki.town(town).region)).get(name, 1.0)
	return float(v)


static func ire_times(g: Dictionary, region: String) -> float:
	return float(does(g, region).get("ire", 1.0))


## Nobody raids there, and nobody there signs.
static func shields(g: Dictionary, region: String) -> bool:
	return bool(does(g, region).get("shield", false))


static func bribe_times(g: Dictionary) -> float:
	return float(does(g, "forway").get("bribe", 1.0))


static func raid_times(g: Dictionary) -> float:
	return float(does(g, "forway").get("raids", 1.0))


# ---------------------------------------------------------------- favours

static func favours(id: String) -> Array:
	return rules().favours.filter(func(f: Dictionary) -> bool: return f["in"] == ("forway" if id == "forway" else "kingdom"))


## The day a favour stops working, or 0.
static func until(g: Dictionary, id: String, favour: String) -> int:
	var day := int(g.get("favours", {}).get(favour + ":" + id, 0))
	return day if day > int(g.day) else 0


## No other lender buys a loan there.
static func keeps_rivals_out(g: Dictionary, region: String) -> bool:
	return until(g, region, "rivals-out") > 0


static func closed_towns(g: Dictionary, region: String) -> Array:
	return g.closed.keys().filter(func(t: String) -> bool: return int(g.closed[t]) > int(g.day) and Vraki.town(t).get("region", "") == region)


## Is there anything to ask for?
static func fits(g: Dictionary, id: String, f: Dictionary) -> bool:
	match f.id:
		"calm": return Forway.ire(g, id) >= 1.0
		"rivals-out": return until(g, id, f.id) == 0
		"reopen": return not closed_towns(g, id).is_empty()
		"discount": return until(g, id, f.id) == 0
		"unsign": return int(g.forway.signatures) > 0
	return false


static func ask(g: Dictionary, id: String, favour: String) -> bool:
	for f: Dictionary in favours(id):
		if f.id == favour and of(g, id) >= float(f.cost) and fits(g, id, f):
			add(g, id, -float(f.cost))
			_done(g, id, f)
			g.stats.favours = int(g.stats.get("favours", 0)) + 1
			return true
	return false


static func _done(g: Dictionary, id: String, f: Dictionary) -> void:
	match f.id:
		"calm":
			Forway.add_ire(g, id, float(f.ire))
		"rivals-out":
			_lasts(g, id, f.id, int(g.day) + int(f.years) * VrakiDate.YEAR)
		"reopen":
			for t: String in closed_towns(g, id):
				g.closed.erase(t)
		"discount":
			g.forway.extra = float(g.forway.extra) + float(f.bill)
			_lasts(g, id, f.id, VrakiDate.next_council(int(g.day)))
		"unsign":
			Forway.take_back(g)


static func _lasts(g: Dictionary, id: String, favour: String, day: int) -> void:
	if not g.has("favours"):
		g.favours = {}
	g.favours[favour + ":" + id] = day


# ---------------------------------------------------------------- how it's lost

## Once a year, at the gathering: it fades, and somebody may find out.
static func year(g: Dictionary) -> void:
	for id: String in COURTS:
		if of(g, id) <= 0.0:
			continue
		if Lending.roll(g) < risk(g, id):
			_scandal(g, id)
		add(g, id, -of(g, id) * float(court(id).fades))
		if of(g, id) < 1.0:
			g.influence.erase(id)


## The chance that it comes out this year.
static func risk(g: Dictionary, id: String) -> float:
	var s: Dictionary = rules().scandal
	if of(g, id) < float(s.from):
		return 0.0
	var ire := Forway.most_ire(g) if id == "forway" else Forway.ire(g, id)
	return (float(s.base) + ire * float(s.ire)) * of(g, id) / 100.0


static func _scandal(g: Dictionary, id: String) -> void:
	var s: Dictionary = rules().scandal
	add(g, id, -of(g, id) * (1.0 - float(s.keeps)))
	if id == "forway":
		Forway.add_ire_everywhere(g, float(s.angers) / 2.0)
		News.add(g, "bad", "scandal-forway")
	else:
		Forway.add_ire(g, id, float(s.angers))
		News.add(g, "bad", "scandal", {"region": id})
	g.stats.scandals = int(g.stats.get("scandals", 0)) + 1
	g.stats.unclean_day = g.day


## The King Fest in Gandew, every Asa.
static func fest(g: Dictionary) -> void:
	for id: String in COURTS:
		var c := court(id)
		if c.has("fest") and of(g, id) > 0.0 and int(g.day) % VrakiDate.YEAR == int(c.fest) and Lending.roll(g) < float(c.new_king):
			add(g, id, -of(g, id) * (1.0 - float(c.keeps)))
			News.add(g, "bad", "new-king")


static func inherit(g: Dictionary) -> void:
	for id: String in g.get("influence", {}):
		g.influence[id] = of(g, id) * float(rules().heir)
	Mods.dirty()
