class_name TestHouses
extends RefCounted
## Dev Mode's ready-made houses, each a few days before a big moment: every
## ending, every way to lose, and a few more. Sinoi the Fisherman's DebugSaves
## does the same. They're built from a new game with the rules of today, never
## kept as files, so they always fit the save format and the numbers.
##
##   Game.try_out(TestHouses.build("trusted-house"))
##
## An ending or a game over added to data/endings.json needs a house here
## (tests/test_dev.gd fails without one).

## How long there is to look around first: ten seconds.
const DAYS := 10


## The ones that aren't about an ending.
static func moments() -> Array:
	return ["guide", "broke", "council", "heir", "signature", "called-in", "rich"]


## {} for an id there's no house for.
static func build(id: String) -> Dictionary:
	var end := VrakiDate.last_day()
	var g := {}
	match id:
		# ---- the endings
		"one-nation":
			g = _house("black-sapphires", end, _towns(6))
		"forway-owes-you":
			g = _house("triangle-lovers", end, _towns(6))
			g.standing = -60.0
			g.forway.owes = 5e6
		"trusted-house":
			g = _house("tolerideme-farm-villages", end, _towns(12))
			g.standing = 70.0
			for t: Dictionary in g.towns.values():
				t.loyalty = 0.9
		"last-lender":
			g = _house("sundeaths-pharaoh", end, _towns(10))
			for rival: String in Rivals.alive(g):
				Rivals.of(g).gone[rival] = {"d": g.day, "how": "ruined"}
			Rivals.dirty()
		"the-table":
			g = _house("sundeaths-pharaoh", end, _towns(10))
			for rival: String in Rivals.alive(g):
				for i in 5:
					Rivals.remember(g, rival, "gift")
		"never-noticed":
			g = _house("sundeaths-pharaoh", end, _towns(12))
		"survived":
			g = _house("flatland-bandit-families", end, [])
		# ---- the ways to lose
		"exile":
			g = _house("flatland-bandit-families", VrakiDate.start_of(745) + VrakiDate.gathering_day(), _towns(6))
			_three_signatures(g)
			for r: String in _regions(g):
				g.ire[r] = 100.0
		"debt":
			g = _house("flatland-bandit-families", VrakiDate.start_of(745), _towns(3))
			_called_in(g, 1e6)
		"bled-dry":
			# Towns are looked at once a month.
			g = _house("flatland-bandit-families", ceili(VrakiDate.start_of(745) / 30.0) * 30, [])
			g.towns.values()[0].strain = 60.0
		"no-name":
			g = _house("flatland-bandit-families", VrakiDate.start_of(730), [])
			g.money = 100.0
		# ---- the rest
		"guide":
			g = House.new_game(Words.say("Test house"), "flatland-bandit-families", 7)
			Tutorial.begin(g, true)
		"broke":
			# What Deovandski's own house looked like on 2026-12-31: 345 Pearls, and nobody owed it any.
			g = House.new_game(Words.say("Test house"), "tolerideme-farm-villages", 7)
			g.day = VrakiDate.start_of(701) + 71
			g.next = int(g.day) + 1
			for t: Dictionary in g.towns.values():
				t.next = int(g.day) + 1
			g.money = 45.0
			g.erase("ledger")
			Tutorial.begin(g, true)
		"council":
			g = _house("sundeaths-pharaoh", VrakiDate.start_of(745), _towns(4))
		"heir":
			g = _house("sundeaths-pharaoh", VrakiDate.start_of(760), _towns(6))
		"signature":
			g = _house("sundeaths-pharaoh", VrakiDate.start_of(745) + VrakiDate.gathering_day(), _towns(6))
			_three_signatures(g)
		"called-in":
			g = _house("sundeaths-pharaoh", VrakiDate.start_of(742), _towns(6))
			_called_in(g, 20000.0)
		"rich":
			g = _house("sundeaths-pharaoh", VrakiDate.start_of(1039), _towns(999))
			g.money = 5e8
	return g


## A house where a question of councils.json or gatherings.json has just been
## asked.
static func asked(kind: String, id: String) -> Dictionary:
	var e := Choices.event(kind, id)
	var year := int(e.get("year", 745))
	if kind == "gatherings":
		var g := _house("sundeaths-pharaoh", VrakiDate.start_of(year) + VrakiDate.gathering_day(), _towns(6), 0)
		g.yearly = id
		return g
	var g := _house("sundeaths-pharaoh", VrakiDate.start_of(year), _towns(6), 0)
	House.start_council(g)
	g.council.event = id
	g.council.answered = false
	return g


## A copy of a house as it is today, a few days before 1390: which ending
## would it get?
static func at_the_end(from: Dictionary) -> Dictionary:
	var g := from.duplicate(true)
	var skipped := VrakiDate.last_day() - DAYS - int(g.day)
	if skipped <= 0:
		return g
	var clean := int(g.day) - int(g.stats.get("unclean_day", 0))
	g.day = int(g.day) + skipped
	g.stats.unclean_day = int(g.day) - clean
	g.backed_since = int(g.backed_since) + skipped
	g.next = int(g.day) + 1
	g.closed = {}
	g.council = {}
	g.notices = []
	g.yearly = ""
	for m: Dictionary in g.mods:
		m.until = int(m.until) + skipped
	# What the rivals think of the house is weighed as it is today, too.
	for m: Dictionary in Rivals.of(g).past:
		m.d = int(m.d) + skipped
	Rivals.of(g).erase("debt")
	g.forway.signed = int(g.forway.get("signed", 0)) + skipped
	Rivals.of(g).trouble.clear()
	for t: Dictionary in g.towns.values():
		t.next = int(g.day) + 1
		t.since = int(t.since) + skipped
		# What's lent comes home: nobody waits centuries for a loan.
		for i in (t.shops as Array).size():
			g.money = float(g.money) + float(t.shops[i].get("p", 0.0))
			t.shops[i] = Lending.idle(t.shops[i], int(g.day))
	# The last bill comes again, so what Forway owes is weighed as it is today.
	var bill := float(g.forway.last_bill)
	Mods.dirty()
	if bill > 0.0 and not g.towns.is_empty():
		var region := str(Vraki.town(g.towns.keys()[0]).region)
		g.forway.base = {region: bill}
		g.forway.base = {region: bill * bill / maxf(1.0, Forway.due(g))}
	g.erase("ledger")   # nobody played the years in between
	return g


# ---------------------------------------------------------------- the pieces

## A house as it could stand `before` days ahead of `day`, with offices in its
## backer's town and in `towns`.
static func _house(backer: String, day: int, towns: Array, before := DAYS) -> Dictionary:
	# i18n: The name of a house made only for testing the game
	var g := House.new_game(Words.say("Test house"), backer, 7)
	g.day = day - before
	g.next = int(g.day) + 1
	g.backed_since = maxi(0, int(g.day) - 5 * VrakiDate.YEAR)
	g.generation = int(g.day) / (int(VrakiDate.config().generation_years) * VrakiDate.YEAR) + 1
	g.renown = 1.0 + 0.2 * (int(g.generation) - 1)
	g.money = 1e6
	g.lifetime = 2e6 * int(g.generation)
	Mods.dirty()
	var open: Array = g.towns.keys()
	for id: String in towns:
		if not id in open and not id in Mods.rules(g).get("closed", []):
			open.append(id)
	for id: String in open:
		Lending.new_office(g, id, mini(10, int(Vraki.town(id).levels)))
	g.erase("ledger")   # its books start on the day it does
	return g


## The biggest towns, one region after the other, so four are in four regions.
static func _towns(n: int) -> Array:
	var by_region := {}
	var all := Vraki.lending_towns()
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pop > b.pop if a.pop != b.pop else a.id < b.id)
	for t: Dictionary in all:
		by_region.get_or_add(t.region, []).append(t.id)
	var out: Array = []
	while out.size() < mini(n, all.size()):
		for r: String in by_region:
			if not (by_region[r] as Array).is_empty() and out.size() < n:
				out.append(by_region[r].pop_front())
	return out


static func _regions(g: Dictionary) -> Array:
	return Vraki.regions().map(func(r: Dictionary) -> String: return r.id).filter(func(r: String) -> bool: return Forway.offices_in(g, r) > 0)


static func _three_signatures(g: Dictionary) -> void:
	g.forway.signatures = int(Forway.rules().signature.exile) - 1


static func _called_in(g: Dictionary, amount: float) -> void:
	g.money = 500.0
	g.forway.called_in = true
	g.forway.arrears = amount
	g.stats.unclean_day = g.day
