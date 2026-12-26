class_name Adventurers
extends RefCounted
## Lending to adventurers. They are people of Vraki (People) whose trade it is.
## One walks into an office, asks for the money to take a quest, walks there
## by the roads, a circle a day, and pays when they're back. Some die on the
## way and some disappear with the money: then it's a matter for Quests.
##
## Kept in `g.adv`:
##   asks   who is waiting for an answer
##   out    who has your money: `s` is go, home, rest, or quiet when nobody
##          has heard from them. `h` is why ("dead" or "ran"), and no screen
##          tells it before somebody finds out
##   gone   who disappeared with a debt (quests.gd)
##   known  "<region>/<person>" -> how many loans they paid back
##   next   the day something is due here
## Each has a number of its own, `n`.
##
## Their dice are their own (dice()), so a house without them plays the same.


static func rules() -> Dictionary:
	return Db.data("adventurers")


## What the Atlas says about adventurers. Empty when it doesn't yet, and then
## nobody asks for a loan.
static func lore() -> Dictionary:
	return Db.world("adventurers") if FileAccess.file_exists("res://world/adventurers.json") else {}


static func of(g: Dictionary) -> Dictionary:
	if not g.has("adv"):
		g.adv = {"n": 0, "asks": [], "out": [], "gone": [], "known": {}, "handed": {}, "next": int(g.day) + 1}
	return g.adv


## What every game knows about somebody: the year of it, and what it was. {}
## for nearly everybody. They're Vraki Atlas's, and ruled by Deovandski.
static func famous(region: String, who: int) -> Dictionary:
	for f: Dictionary in lore().get("famous", []):
		if f.region == region and int(f.who) == who:
			return f
	return {}


## Is the thing they'll be known for still to come? Then they always come back
## (the Atlas's limit: they're alive and free in that year).
static func has_a_name_to_make(e: Dictionary, year: int) -> bool:
	return year <= int(famous(e.region, int(e.who)).get("year", 0))


static func dice(g: Dictionary, what: String, n := 0) -> float:
	var d := RandomNumberGenerator.new()
	d.seed = hash([g.name, int(g.day), int(g.rng), what, n])
	return d.randf()


static func find(list: Array, n: int) -> Dictionary:
	for e: Dictionary in list:
		if int(e.n) == n:
			return e
	return {}


# ---------------------------------------------------------------- ranks

static func ranks() -> Array:
	return lore().get("ranks", [])


static func rank(id: String) -> Dictionary:
	for r: Dictionary in ranks():
		if r.id == id:
			return r
	return {}


## The rank somebody has in a year, as a place in ranks(), or -1 when they
## aren't an adventurer. As vraki-atlas's src/people/adventurers.ts reads it:
## their trade is the highest they reach, and the years of service decide how
## far they are.
static func rank_in(all: People, p: int, year: int) -> int:
	var list := ranks()
	var trades := list.map(func(r: Dictionary) -> String: return r.trade)
	var most := trades.find(all.trade(p, year)) if all.alive(p, year) and all.grown(p, year) else -1
	if most < 0:
		return -1
	var served := year - all.trade_since(p, year, trades)
	var out := 0
	while out < most and served >= int(list[out + 1].after):
		out += 1
	return out


## Everybody who has something running with the house, in a region.
static func busy(g: Dictionary, region: String) -> Dictionary:
	var out := {}
	var a: Dictionary = g.get("adv", {})
	for list: String in ["asks", "out", "gone"]:
		for e: Dictionary in a.get(list, []):
			if e.region == region:
				out[int(e.who)] = true
			var hunter: Dictionary = e.get("q", {})
			if hunter.get("region", "") == region:
				out[int(hunter.who)] = true
	return out


## An adventurer of a rank at least `least` who lives in a town, or -1.
static func somebody(g: Dictionary, town: String, least: int, most: int, seed_: String) -> int:
	var region := People.region_of(town)
	var all := People.of(region)
	if all == null:
		return -1
	var year := VrakiDate.year(int(g.day))
	var list := all.about(town, year)
	if list.is_empty():
		return -1
	var out := busy(g, region)
	if g.towns.has(town):
		out.merge(Borrowers.taken(g, town))
	var trades := ranks().map(func(r: Dictionary) -> String: return r.trade)
	var d := RandomNumberGenerator.new()
	d.seed = hash([g.name, int(g.day), int(g.rng), seed_])
	for turn in mini(400, list.size() * 3):
		var p := list[d.randi() % list.size()]
		if not all.alive(p, year) or not all.trade(p, year) in trades or out.has(p) or all.town(p, year) != town or all.died(p) <= year + 1:
			continue
		var r := rank_in(all, p, year)
		if r >= least and r <= most:
			return p
	return -1


# ---------------------------------------------------------------- somebody asks

static func most_out(g: Dictionary) -> int:
	return int(rules().asks.out) + (g.towns as Dictionary).size() / int(rules().asks.out_per)


static func month(g: Dictionary) -> void:
	if ranks().is_empty() or int(g.day) < int(rules().asks.from):
		return
	var a := of(g)
	var r: Dictionary = rules().asks
	if (a.asks as Array).size() >= int(r.open) or (a.asks as Array).size() + (a.out as Array).size() >= most_out(g):
		return
	if dice(g, "ask") < minf(float(r.most), float(r.chance) + float(r.more) * (g.towns as Dictionary).size()):
		ask(g)


## Somebody comes in with a quest. {} when nobody did.
static func ask(g: Dictionary) -> Dictionary:
	var a := of(g)
	var towns: Array = (g.towns as Dictionary).keys()
	var town: String = towns[int(dice(g, "town") * towns.size())]
	# The better the office is known, the better they get.
	var want := 0
	for i in ranks().size():
		if int(g.towns[town].level) >= int(rules().level[ranks()[i].id]) and dice(g, "rank", i) < float(rules().share[ranks()[i].id]):
			want = i
	var known := _famous_near(g)
	if not known.is_empty() and dice(g, "famous") < float(rules().asks.famous):
		town = known.town
	var who := int(known.who) if known.get("town", "") == town else somebody(g, town, want, 9, "ask")
	if who < 0:
		who = somebody(g, town, 0, 9, "ask")
	if who < 0:
		return {}
	var region := People.region_of(town)
	var got := rank_in(People.of(region), who, VrakiDate.year(int(g.day)))
	while got > 0 and int(g.towns[town].level) < int(rules().level[ranks()[got].id]):
		got -= 1
	a.n = int(a.n) + 1
	var e := {"n": a.n, "town": town, "region": region, "who": who, "rank": ranks()[got].id, "until": int(g.day) + int(rules().asks.days)}
	if not _quest(g, e):
		return {}
	a.asks.append(e)
	_wake(g, int(e.until))
	return e


## A famous one who lives where the house has an office that's well known enough
## for them, and who has nothing running with it.
static func _famous_near(g: Dictionary) -> Dictionary:
	var year := VrakiDate.year(int(g.day))
	var could: Array = []
	# Only where the house is: asking for a region's people makes a browser fetch them.
	var regions := (g.towns as Dictionary).keys().map(func(t: String) -> String: return People.region_of(t))
	for f: Dictionary in lore().get("famous", []):
		var all := People.of(f.region) if f.region in regions else null
		if all == null or not all.alive(int(f.who), year + 1):
			continue
		var town := all.town(int(f.who), year)
		var r := rank_in(all, int(f.who), year)
		if r < 0 or not g.towns.has(town) or People.region_of(town) != f.region or int(g.towns[town].level) < int(rules().level[ranks()[r].id]):
			continue
		if not busy(g, f.region).has(int(f.who)) and not Borrowers.taken(g, town).has(int(f.who)):
			could.append({"town": town, "who": int(f.who)})
	return could[int(dice(g, "which") * could.size())] if not could.is_empty() else {}


## Gives somebody a quest: what it is, where, and how long it takes.
static func _quest(g: Dictionary, e: Dictionary) -> bool:
	var trip: Dictionary = rules().trip
	var near: Array = []
	for t: Dictionary in Vraki.towns().values():
		if t.id != e.town and Vraki.km(e.town, t.id) < 2600.0:
			near.append(t.id)
	near.sort()
	var to := ""
	for turn in 40:
		if near.is_empty():
			break
		var id: String = near[int(dice(g, "to", int(e.n) * 100 + turn) * near.size())]
		var far := Roads.days(e.town, id)
		if far >= int(trip.near) and far <= int(trip.far):
			to = id
			break
	if to == "":
		return false
	var mine := 0
	var could: Array = []
	for i in ranks().size():
		if ranks()[i].id == e.rank:
			mine = i
	for q: Dictionary in lore().get("quests", []):
		# Looking for people is what you post yourself.
		if q.where != "anywhere" and _tier(q.rank) == mine:
			could.append(q)
	if could.is_empty():
		return false
	var q: Dictionary = could[int(dice(g, "quest", int(e.n)) * could.size())]
	e.quest = q.id
	e.to = to
	e.work = int(trip.work[0]) + int(dice(g, "work", int(e.n)) * (int(trip.work[1]) - int(trip.work[0]) + 1))
	e.erase("spot")
	if q.where == "wild":
		_into_the_wild(e)
	return true


static func _tier(id: String) -> int:
	return ranks().find_custom(func(r: Dictionary) -> bool: return r.id == id)


## The last days lead off the road, into the land around the town.
static func _into_the_wild(e: Dictionary) -> void:
	var t := Vraki.town(e.to)
	for z: Dictionary in Db.world("world").zones:
		if z.id == t.zone:
			var spot := Vector2(z.label[0], z.label[1])
			if spot.distance_to(Vector2(t.x, t.y)) < Roads.DAY * 5.0:
				e.spot = [spot.x, spot.y]


# ---------------------------------------------------------------- the trip

## A point for every day of the way there.
static func way(e: Dictionary) -> PackedVector2Array:
	var points: PackedVector2Array = Roads.way(e.town, e.to).points
	if not e.has("spot"):
		return points
	var end := points[-1]
	return points + Roads.straight(end, Vector2(e.spot[0], e.spot[1])).slice(1)


static func trip_days(e: Dictionary) -> int:
	return (way(e).size() - 1) * 2 + int(e.work)


## 0 to 2: Low, Watch out, High (Lore: the map's danger levels).
static func danger(e: Dictionary) -> int:
	return clampi(roundi(float(Roads.way(e.town, e.to).danger)) - 1, 0, 2)


## Where somebody is on a day, on the map, with a part of a day for walking
## smoothly. Works for an adventurer and for whoever looks for one: both have
## `since`, the day they set out.
static func along(points: PackedVector2Array, days: float) -> Vector2:
	var at := clampf(days, 0.0, points.size() - 1.0)
	var i := mini(int(at), points.size() - 2)
	return points[0] if points.size() < 2 else points[i].lerp(points[i + 1], at - i)


static func spot(e: Dictionary, day: float) -> Vector2:
	var points := way(e)
	match str(e.s):
		"home":
			return along(points, points.size() - 1.0 - (day - float(e.since)))
		"rest":
			return points[0]
		"go":
			return along(points, day - float(e.since))
	return points[-1]


# ---------------------------------------------------------------- the loan

static func size(g: Dictionary, e: Dictionary) -> float:
	return roundf(Lending.unit(g, e.town) * float(rules().sizes[e.rank])) if g.towns.has(e.town) else 0.0


## The chance of something, bent by what they're like: 0 runs, 1 dies.
static func _nature(e: Dictionary, which: int) -> float:
	var all := People.of(e.region)
	var out := 1.0
	if all != null:
		for t: String in all.traits(int(e.who)) + [all.vice(int(e.who), all.died(int(e.who)) - 1)]:
			out *= float(rules().nature.get(t, [1.0, 1.0])[which])
	return out


static func key(e: Dictionary) -> String:
	return "%s/%d" % [e.region, int(e.who)]


static func paid_before(g: Dictionary, e: Dictionary) -> int:
	return int(of(g).known.get(key(e), 0))


## How likely they are to disappear with the money, on these terms.
static func runs(g: Dictionary, e: Dictionary, terms: String) -> float:
	if has_a_name_to_make(e, VrakiDate.year(int(g.day))):
		return 0.0
	var r: Dictionary = rules().runs
	var c := float(r[terms]) * _nature(e, 0) * pow(float(r.again), int(e.get("x", 0))) * pow(float(r.paid), mini(3, paid_before(g, e)))
	if int(g.day) < int(of(g).handed.get(e.region, 0)):
		c *= float(r.handed)
	return minf(float(r.most), c * Mods.mult(g, "flee"))


static func dies(g: Dictionary, e: Dictionary) -> float:
	if has_a_name_to_make(e, VrakiDate.year(int(g.day))):
		return 0.0
	return minf(0.5, float(rules().dies[danger(e)]) * _nature(e, 1))


static func owed(e: Dictionary, day: int) -> float:
	if not e.has("r"):
		return float(e.o)
	return float(e.o) * pow(1.0 + float(e.r), clampi(mini(day, int(e.d)) - int(e.b), 0, int(rules().trip.grows)))


## What adventurers still have of the house's own money.
static func lent_out(g: Dictionary) -> float:
	var sum := 0.0
	var a: Dictionary = g.get("adv", {})
	for list: String in ["out", "gone"]:
		for e: Dictionary in a.get(list, []):
			sum += float(e.get("p", 0.0))
	return sum


static func lend(g: Dictionary, n: int, terms: String) -> bool:
	var a := of(g)
	var e := find(a.asks, n)
	if e.is_empty() or not terms in Lending.terms_allowed(g):
		return false
	var amount := size(g, e)
	if not Lending._spend(g, amount, "out:lent"):
		return false
	Ledger.add(g, "n:lent", 1)
	a.asks.erase(e)
	e.erase("until")
	e.merge({"t": terms, "r": Lending.rate(terms, e.town), "p": amount, "o": amount, "x": 0})
	_set_out(g, e)
	a.out.append(e)
	g.stats.adventures = int(g.stats.get("adventures", 0)) + 1
	return true


static func refuse(g: Dictionary, n: int) -> void:
	var a := of(g)
	a.asks.erase(find(a.asks, n))


static func _set_out(g: Dictionary, e: Dictionary) -> void:
	var day := int(g.day)
	var there := way(e).size() - 1
	e.s = "go"
	e.b = day
	e.since = day
	e.d = day + trip_days(e) + int(rules().trip.slack)
	e.due = day + there + int(e.work)   # the day it turns out how it went
	_wake(g, int(e.due))


# ---------------------------------------------------------------- time

static func _wake(g: Dictionary, on: int) -> void:
	var a := of(g)
	a.next = mini(int(a.next), on)


static func day(g: Dictionary) -> void:
	if not g.has("adv") or int(g.day) < int(g.adv.next):
		return
	var a := of(g)
	var today := int(g.day)
	a.next = Lending.NEVER
	a.asks = a.asks.filter(func(e: Dictionary) -> bool: return today < int(e.until) and g.towns.has(e.town))
	for e: Dictionary in a.out.duplicate():
		if today >= int(e.due):
			_due(g, e)
	Quests.day(g)
	for e: Dictionary in a.asks:
		_wake(g, int(e.until))
	for list: Array in [a.out, a.gone]:
		for e: Dictionary in list:
			_wake(g, int(e.due))


static func _due(g: Dictionary, e: Dictionary) -> void:
	var a := of(g)
	var today := int(g.day)
	match str(e.s):
		"go":
			var roll := dice(g, "fate", int(e.n))
			var ran := runs(g, e, e.t)
			if roll < ran + dies(g, e):
				# Nobody knows yet: they only don't come back.
				e.s = "quiet"
				e.h = "ran" if roll < ran else "dead"
				e.due = int(e.d)
				return
			e.s = "home"
			e.since = today
			e.empty = dice(g, "empty", int(e.n)) < float(rules().empty)
			e.due = today + way(e).size() - 1
		"home":
			var now := owed(e, today)
			if not e.empty:
				a.out.erase(e)
				pay(g, e, now, "in:adventurers")
				_know(g, e)
				g.stats.loans_paid = int(g.stats.get("loans_paid", 0)) + 1
				return
			var share := float(rules().empty_pays)
			pay(g, e, now * share, "in:adventurers")
			_rest(g, e, now * (1.0 - share))
			e.x = int(e.x) + 1
		"rest":
			if not _quest(g, e):
				e.due = today + int(rules().rest)
				return
			_set_out(g, e)
		"quiet":
			a.out.erase(e)
			Quests.missing(g, e)


## Back at the office with a debt, until the next quest.
static func _rest(g: Dictionary, e: Dictionary, owes: float) -> void:
	e.o = owes
	e.b = g.day
	e.d = g.day
	e.s = "rest"
	e.since = g.day
	e.due = int(g.day) + int(rules().rest)
	_wake(g, int(e.due))


static func _know(g: Dictionary, e: Dictionary) -> void:
	var known: Dictionary = of(g).known
	var n := int(known.get(key(e), 0)) + 1
	known.erase(key(e))   # the last one is the youngest
	known[key(e)] = n
	while known.size() > int(rules().known):
		known.erase(known.keys()[0])


## Money from an adventurer, or from somebody who was found: the loan itself
## first, and the rest is profit, less what the backer and the steward keep.
static func pay(g: Dictionary, e: Dictionary, amount: float, what: String) -> float:
	var back := minf(float(e.get("p", 0.0)), amount)
	if back > 0.0:
		e.p = float(e.p) - back
		g.money = float(g.money) + back
		Ledger.add(g, "in:paid-back", back)
	var profit := amount - back
	if profit <= 0.0:
		return 0.0
	Ledger.add(g, what, profit)
	profit = Lending._keeps(g, profit, 1.0 - clampf(Mods.add(g, "cut"), 0.0, 0.6), "backer")
	if g.steward.on:
		profit = Lending._keeps(g, profit, float(Lending.eco().steward), "steward")
	Forway.earn(g, profit, str(Vraki.town(e.town).region), float(Vraki.town(e.town).tax) * Mods.mult(g, "bill"))
	Ledger.add(g, "r:" + str(Vraki.town(e.town).region), profit)
	return profit


## What still hasn't come back never will.
static func lose(g: Dictionary, e: Dictionary) -> void:
	Ledger.add(g, "lost:adventurers", float(e.get("p", 0.0)))
	e.p = 0.0


# ---------------------------------------------------------------- the steward

## Plays safe: lends to those who are likely to come back, and looks for
## whoever is worth the notice.
static func steward(g: Dictionary) -> void:
	if not g.has("adv"):
		return
	for e: Dictionary in of(g).asks.duplicate():
		if not g.towns.has(e.town):
			continue
		var terms := Steward.wanted_terms(g, e.town)
		if size(g, e) <= Lending.free_money(g) * 0.15 and runs(g, e, terms) + dies(g, e) < 0.12:
			lend(g, int(e.n), terms)
	Quests.steward(g)
