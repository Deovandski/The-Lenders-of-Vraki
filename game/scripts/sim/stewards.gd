class_name Stewards
extends RefCounted
## The stewards you hire (white paper 20): real people of Vraki (People), one
## for each city or kingdom with an office. The villages of the region follow
## the nearest city that has one. They do a clerk's work, choose the terms
## where you haven't, and take a share; what somebody is like at it comes from
## their trade, traits and vice (data/stewards.json), and from how much they
## trust you. When they stop working, their family follows.
##
## `g.stewards`: the city's id -> {
##   who    the person's number in their region's file
##   since  the day they began, and `till` the day they stop
##   skill  share  trust  short     see data/stewards.json
##   earned kept lost               this year, in Pearls
##   last   the same three for the year before
##   asks   the share they ask for, until the next council; `asked` the day
##   report what they did, like the house steward's }
## What you tell them to do is a list of gambits (gambits.gd). Where none fits
## they go by their nature.
## In a town, `set` is true where you chose the terms yourself, and `mine`
## where you run it without the steward.
##
## Not the house steward of steward.gd, which is a switch and holds councils.

const REPORT := 12


static func rules() -> Dictionary:
	return Db.data("stewards")


static func all_of(g: Dictionary) -> Dictionary:
	return g.get("stewards", {})


## The city whose steward runs a town, or "".
static func seat_of(g: Dictionary, town: String) -> String:
	return "" if all_of(g).is_empty() or not g.towns.has(town) or g.towns[town].get("mine", false) else Mods.nearest_steward(g, town)


## The steward who runs a town, or {}.
static func of(g: Dictionary, town: String) -> Dictionary:
	return all_of(g).get(seat_of(g, town), {})


## Every town a city's steward runs.
static func towns_of(g: Dictionary, seat: String) -> Array:
	return (g.towns as Dictionary).keys().filter(func(id: String) -> bool: return seat_of(g, id) == seat)


static func people_of(seat: String) -> People:
	return People.of(People.region_of(seat))


# ---------------------------------------------------------------- what somebody is like at work

static func _of_traits(all: People, p: int, key: String) -> Array:
	var out: Array = []
	for t in all.traits(p):
		var here: Dictionary = rules().traits.get(t, {})
		if here.has(key):
			out.append(here[key])
	return out


static func _sum(all: People, p: int, key: String) -> float:
	return _of_traits(all, p, key).reduce(func(a: float, b: float) -> float: return a + b, 0.0)


static func is_(all: People, p: int, key: String) -> bool:
	return not _of_traits(all, p, key).is_empty()


## The terms somebody chooses when nobody tells them.
static func leaning(all: People, p: int) -> String:
	var sum := _sum(all, p, "lean")
	return "fair" if sum < 0.0 else ("shark" if sum > 0.0 else "neutral")


static func skill(all: People, p: int, year: int) -> float:
	var r: Dictionary = rules().skill
	var vice: Dictionary = rules().vices.get(all.vice(p, year), {})
	return clampf(float(r.base) + float(rules().trades.get(all.trade(p, year), -0.03)) + _sum(all, p, "skill") + float(vice.get("skill", 0.0)), float(r.least), float(r.most))


## The share they ask for.
static func share(all: People, p: int, skill_: float) -> float:
	var r: Dictionary = rules().share
	return snappedf(clampf(float(r.from) + (skill_ - float(rules().skill.least)) * float(r.per_skill) + _sum(all, p, "share"), float(r.least), float(r.most)), 0.01)


## What it costs to hire somebody: some months of what the town brings.
static func price(g: Dictionary, seat: String, skill_: float) -> float:
	var r: Dictionary = rules().skill
	var months := lerpf(rules().price[0], rules().price[1], inverse_lerp(float(r.least), float(r.most), skill_))
	var month := Lending.unit(g, seat) * (g.towns[seat].shops as Array).size() * (pow(1.0 + Lending.rate("neutral", seat), 30.0) - 1.0)
	return roundf(maxf(Lending.clerk_cost(g, seat), month * months))


## The year somebody stops working.
static func stops(all: People, p: int) -> int:
	return all.born(p) + int((all.died(p) - all.born(p)) * float(rules().works_until))


# ---------------------------------------------------------------- hiring

## "" when a steward can be hired here, or else why not, in words.
static func can_hire(g: Dictionary, town: String) -> String:
	if Vraki.town(town).kind == "village":
		return Words.say("A village follows the steward of the nearest city in its region.")
	if not g.towns.has(town):
		return Words.say("Open an office here first.")
	if all_of(g).has(town):
		return Words.say("You have a steward here.")
	return ""


## Three people of the town, from the cheapest to the best: [{who, skill,
## share, price, leaning}]. The same three all year. Where the town has too
## few, they come from the nearest ones. Empty while a browser still fetches
## the people.
static func candidates(g: Dictionary, seat: String) -> Array:
	var all := people_of(seat)
	if all == null or can_hire(g, seat) != "":
		return []
	var year := VrakiDate.year(int(g.day))
	var busy := _busy(g, People.region_of(seat))
	for p: Variant in g.towns[seat].get("asked", []):
		busy[int(p)] = true
	var found: Array = []
	for town: String in _nearest(all, seat):
		for p in all.living_in(town, year):
			if not busy.has(p) and _suits(all, p, year):
				found.append(p)
		if found.size() >= 3:
			break
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([g.name, g.get("id", ""), seat, year, (g.towns[seat].get("asked", []) as Array).size()])
	var some: Array = []
	while some.size() < 9 and not found.is_empty():
		some.append(found.pop_at(dice.randi() % found.size()))
	var known := {}
	for p: int in some:
		known[p] = skill(all, p, year)
	some.sort_custom(func(a: int, b: int) -> bool: return known[a] < known[b] or (known[a] == known[b] and a < b))
	var three := some if some.size() <= 3 else [some[0], some[some.size() / 2], some[-1]]
	return three.map(func(p: int) -> Dictionary: return {"who": p, "skill": known[p], "share": share(all, p, known[p]), "price": price(g, seat, known[p]), "leaning": leaning(all, p)})


static func _suits(all: People, p: int, year: int) -> bool:
	return all.grown(p, year) and all.age(p, year) >= int(rules().youngest) and all.trade(p, year) in rules().trades \
		and all.age(p, year) <= (all.died(p) - all.born(p)) * float(rules().ages) and stops(all, p) > year + 3


## Who can't be asked: everybody who borrows in the region, and its stewards.
static func _busy(g: Dictionary, region: String) -> Dictionary:
	var out := {}
	for id: String in g.towns:
		if People.region_of(id) == region:
			out.merge(Borrowers.taken(g, id))
	return out


## The towns of a region that have people, the nearest first.
static func _nearest(all: People, seat: String) -> Array:
	var out: Array = all.towns().filter(func(t: String) -> bool: return not Vraki.town(t).is_empty())
	out.sort_custom(func(a: String, b: String) -> bool: return Vraki.km(a, seat) < Vraki.km(b, seat))
	return out


## `c`: one of candidates(). False when there isn't enough money.
static func hire(g: Dictionary, seat: String, c: Dictionary) -> bool:
	if can_hire(g, seat) != "" or people_of(seat) == null or Lending.free_money(g) < float(c.price):
		return false
	g.money = float(g.money) - float(c.price)
	Ledger.add(g, "out:hired", float(c.price))
	_begin(g, seat, int(c.who), float(c.skill), float(c.share), float(rules().trust.starts))
	g.stats.stewards = int(g.stats.get("stewards", 0)) + 1
	News.add(g, "office", "steward-hired", {"who": people_of(seat).badge(int(c.who), VrakiDate.year(int(g.day))), "town": seat})
	take_over(g, seat)
	return true


static func _begin(g: Dictionary, seat: String, p: int, skill_: float, share_: float, trust: float) -> Dictionary:
	var all := people_of(seat)
	var year := VrakiDate.year(int(g.day))
	var vice: Dictionary = rules().vices.get(all.vice(p, year), {})
	var b := {
		"who": p, "since": g.day, "till": VrakiDate.start_of(mini(stops(all, p), all.died(p) - 1)), "skill": skill_, "share": share_, "trust": trust,
		"short": float(vice.get("short", 0.0)), "earned": 0.0, "kept": 0.0, "lost": 0.0, "last": [], "straight": is_(all, p, "straight"), "asked": g.day, "report": [],
	}
	if not g.has("stewards"):
		g.stewards = {}
	g.stewards[seat] = b
	Mods.dirty()
	return b


## What waits on the counters is theirs to deal with now.
static func take_over(g: Dictionary, seat: String) -> void:
	for id: String in towns_of(g, seat):
		Lending.collect_all(g, id, "steward")
		Lending.lend_all(g, id)


## You let them go.
static func dismiss(g: Dictionary, seat: String) -> void:
	if not all_of(g).has(seat):
		return
	News.add(g, "office", "steward-dismissed", {"who": badge(g, seat), "town": seat})
	_end(g, seat)


static func _end(g: Dictionary, seat: String) -> void:
	# Whoever left or was let go isn't among the next ones to choose from.
	if g.towns.has(seat):
		var asked: Array = g.towns[seat].get_or_add("asked", [])
		asked.append(int(g.stewards[seat].who))
		while asked.size() > 6:
			asked.pop_front()
	g.stewards.erase(seat)
	Mods.dirty()


static func badge(g: Dictionary, seat: String) -> String:
	var all := people_of(seat)
	return all.badge(int(g.stewards[seat].who), VrakiDate.year(int(g.day))) if all != null else ""


# ---------------------------------------------------------------- what you tell them

## You choose the terms of a town, and they stay.
static func set_terms(g: Dictionary, town: String, terms: String) -> bool:
	if not Lending.set_terms(g, town, terms):
		return false
	if not of(g, town).is_empty():
		g.towns[town].set = true
	return true


## The steward chooses again.
static func free_terms(g: Dictionary, town: String) -> void:
	g.towns[town].erase("set")
	choose_terms(g, town)


## You run a town yourself, or give it back.
static func run_yourself(g: Dictionary, town: String, yes: bool) -> void:
	if yes:
		g.towns[town].mine = true
	else:
		g.towns[town].erase("mine")
	Mods.dirty()
	var seat := seat_of(g, town)
	if not yes and seat != "":
		take_over(g, seat)


## Yes or no to a raise.
static func answer(g: Dictionary, seat: String, yes: bool) -> void:
	var b: Dictionary = all_of(g).get(seat, {})
	if not b.has("asks"):
		return
	if yes:
		b.share = float(b.asks)
	b.trust = clampf(float(b.trust) + float(rules().raise.yes if yes else rules().raise.no), 0.0, 100.0)
	b.erase("asks")
	_wrote(g, b, "raise-yes" if yes else "raise-no")


# ---------------------------------------------------------------- their work

static func _wrote(g: Dictionary, b: Dictionary, id: String, values := {}) -> void:
	b.report.append({"d": g.day, "id": id, "v": values})
	while (b.report as Array).size() > REPORT:
		(b.report as Array).pop_front()


static func trusts(b: Dictionary) -> bool:
	return float(b.trust) >= float(rules().trust.high)


static func share_now(b: Dictionary) -> float:
	return maxf(0.05, float(b.share) + (float(rules().trust.high_share) if trusts(b) else 0.0))


static func skill_now(g: Dictionary, b: Dictionary) -> float:
	var r: Dictionary = rules().skill
	var learned := minf(float(r.learns_most), (int(g.day) - int(b.since)) / float(VrakiDate.YEAR) * float(r.learns))
	return minf(0.99, float(b.skill) + learned + (float(rules().trust.high_skill) if trusts(b) else 0.0))


## Money that goes missing: a vice, or somebody who doesn't trust you.
static func missing(b: Dictionary) -> float:
	var t: Dictionary = rules().trust
	return 0.0 if b.get("straight", false) else float(b.short) + maxf(0.0, float(t.low) - float(b.trust)) / float(t.low) * float(t.short)


## What of a profit reaches the house. The rest is their share, and what's
## lost on the way.
static func hands_over(g: Dictionary, b: Dictionary, profit: float) -> float:
	var kept := profit * share_now(b)
	var lost := profit * (1.0 - skill_now(g, b) + missing(b))
	var rest := maxf(0.0, profit - kept - lost)
	b.earned = float(b.earned) + rest
	b.kept = float(b.kept) + kept
	b.lost = float(b.lost) + lost
	Ledger.add(g, "out:hired-share", kept)
	Ledger.add(g, "out:hired-lost", profit - rest - kept)
	return rest


## Every ten days, while the game is open: a steward only decides then, as the
## house steward does. What a clerk does goes on while it's closed.
static func work(g: Dictionary) -> void:
	for seat: String in all_of(g):
		Market.steward(g, seat)
		var b: Dictionary = g.stewards[seat]
		var mine := towns_of(g, seat)
		for id: String in mine:
			choose_terms(g, id)
			Lending.lend_all(g, id)
		Gambits.spend(g, seat)


## What a gambit says, or else their nature. What you set yourself stays.
static func choose_terms(g: Dictionary, id: String) -> void:
	var seat := seat_of(g, id)
	if seat == "" or g.towns[id].get("set", false):
		return
	var want := Gambits.terms(g, seat, id)
	if want == "":
		want = by_nature(g, id)
	if want != "" and g.towns[id].terms != want:
		g.towns[id].terms = want
		Lending.fill(g, id)


## The terms their steward would choose in a town, or "" while the people are
## still on the way.
static func by_nature(g: Dictionary, id: String) -> String:
	var all := People.of(People.region_of(id))
	if all == null:
		return ""
	var p := int(of(g, id).who)
	var care: float = _of_traits(all, p, "care").reduce(func(x: float, y: float) -> float: return x * y, 1.0)
	return Steward.wanted_terms(g, id, leaning(all, p), care)


## Would they tear up a late loan at once? With the game closed nobody decides
## anything, and a clerk's rules count.
static func forgives(g: Dictionary, town: String, b: Dictionary) -> bool:
	var all := People.of(People.region_of(town))
	return all != null and not g.get("away", false) and is_(all, int(b.who), "mercy")


## Somebody hard takes the shop, as long as nobody is angry yet.
static func seizes(g: Dictionary, town: String, b: Dictionary) -> bool:
	var most := float(rules().seizes_under)
	var all := People.of(People.region_of(town))
	return all != null and not g.get("away", false) and is_(all, int(b.who), "takes") and float(g.towns[town].strain) < most and Forway.ire(g, str(Vraki.town(town).region)) < most and not Mods.rules(g).get("no_seizing", false)


# ---------------------------------------------------------------- the years

static func year(g: Dictionary) -> void:
	var now := VrakiDate.year(int(g.day))
	for seat: String in all_of(g).keys():
		var b: Dictionary = g.stewards[seat]
		var all := people_of(seat)
		if all == null:
			continue   # still on the way to this browser: next year, then
		_wrote(g, b, "year", {"money": float(b.earned), "kept": float(b.kept)})
		var gone := missing(b) * (float(b.earned) + float(b.kept) + float(b.lost))
		if gone >= 1.0 and not is_(all, int(b.who), "silent"):
			_wrote(g, b, "short", {"money": gone})
		b.last = [b.earned, b.kept, b.lost]
		b.earned = 0.0
		b.kept = 0.0
		b.lost = 0.0
		b.trust = clampf(lerpf(float(b.trust), aim(g, seat), float(rules().trust.moves)), 0.0, 100.0)
		if int(g.day) >= int(b.till):
			_follow(g, seat, all, now)
		elif float(b.trust) < float(rules().trust.leaves) and Lending.roll(g) < float(rules().trust.leaves_chance):
			News.add(g, "bad", "steward-left", {"who": badge(g, seat), "town": seat})
			for id: String in towns_of(g, seat):
				g.towns[id].loyalty = maxf(0.0, float(g.towns[id].loyalty) + float(rules().trust.leaves_loyalty))
			_end(g, seat)


## Why their trust goes where it goes: [{id, n}], the biggest first. Their page
## shows it.
static func reasons(g: Dictionary, seat: String) -> Array:
	var b: Dictionary = all_of(g)[seat]
	var all := people_of(seat)
	if all == null:
		return []
	var r: Dictionary = rules().trust
	var p := int(b.who)
	var out: Array = []
	var lean: int = ["shark", "neutral", "fair"].find(leaning(all, p)) - 1
	var name_ := 0 if absf(float(g.standing)) <= 33.0 else int(signf(float(g.standing)))
	if name_ == lean:
		out.append({"id": "name", "n": float(r.name)})
	elif name_ == -lean:
		out.append({"id": "name-against", "n": float(r.name_against)})
	out.append({"id": "years", "n": minf(float(r.years_most), (int(g.day) - int(b.since)) / float(VrakiDate.YEAR) * float(r.years))})
	var mine := towns_of(g, seat)
	var against := mine.filter(func(id: String) -> bool: return _against(g, seat, id, leaning(all, p))).size()
	if against > 0:
		var hard: float = _of_traits(all, p, "against").reduce(func(x: float, y: float) -> float: return x * y, 1.0)
		out.append({"id": "against", "n": float(r.against) * against / mine.size() * hard})
	var kin := Borrowers.remembers(g, all.region, p, VrakiDate.year(int(g.day)))
	if not kin.is_empty():
		out.append({"id": "kin-" + str(kin[0]), "n": float(r.kin[kin[0]])})
	var nature := _sum(all, p, "trust")
	if nature != 0.0:
		out.append({"id": "nature" if nature > 0.0 else "nature-against", "n": nature})
	out = out.filter(func(e: Dictionary) -> bool: return absf(e.n) >= 1.0)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return absf(x.n) > absf(y.n))
	return out


## Do they lend there against their nature, because you said so? Going back to
## fair terms where they would too doesn't count.
static func _against(g: Dictionary, seat: String, id: String, lean: String) -> bool:
	if g.towns[id].get("set", false):
		return g.towns[id].terms != lean
	var i := Gambits.for_town(g, seat, id)
	var told := Gambits.terms(g, seat, id)
	return i >= 0 and Gambits.of(g, seat)[i]["do"] != "keep" and told != lean and told != by_nature(g, id)


static func aim(g: Dictionary, seat: String) -> float:
	return clampf(reasons(g, seat).reduce(func(sum: float, e: Dictionary) -> float: return sum + float(e.n), float(rules().trust.aim)), 0.0, 100.0)


## The family takes over: a child, or else a grandchild, a brother or sister, a
## niece or nephew. Nobody asks you, so the clock never waits for it, and you
## can always let them go.
static func _follow(g: Dictionary, seat: String, all: People, now: int) -> void:
	var b: Dictionary = g.stewards[seat]
	var before := badge(g, seat)
	var next := heir(g, seat, now)
	if next < 0:
		News.add(g, "family", "steward-last", {"who": before, "town": seat})
		_end(g, seat)
		return
	var starts := float(rules().trust.starts)
	var skill_ := skill(all, next, now)
	var new := _begin(g, seat, next, skill_, share(all, next, skill_), lerpf(starts, float(b.trust), float(rules().trust.inherits)))
	new.line = int(b.get("line", 1)) + 1
	Market.follow(b, new)
	g.stats.steward_line = maxi(int(g.stats.get("steward_line", 1)), int(new.line))
	News.add(g, "family", "steward-follows", {"who": all.badge(next, now), "before": before, "town": seat})


## Who would take over today, or -1. The oldest child with a trade that fits
## comes first.
static func heir(g: Dictionary, seat: String, now: int) -> int:
	var all := people_of(seat)
	if all == null:
		return -1
	var p := int(g.stewards[seat].who)
	var busy := _busy(g, all.region)
	var kids := all.kids(p)
	var younger: Array = []
	for k in kids:
		younger += all.kids(k)
	var siblings := all.siblings(p)
	var nieces: Array = []
	for s in siblings:
		nieces += all.kids(s)
	for group: Array in [kids, younger, siblings, nieces]:
		var can := group.filter(func(q: int) -> bool:
			return not busy.has(q) and all.alive(q, now) and all.grown(q, now) and all.age(q, now) >= int(rules().youngest) and stops(all, q) > now + 3 and all.trade(q, now) != "" and not all.trade(q, now) in rules().never)
		for q: int in can:
			if all.trade(q, now) in rules().trades:
				return q
		if not can.is_empty():
			return can[0]
	return -1


## At a council, one of them may ask for a raise: whoever has waited longest.
static func council(g: Dictionary) -> void:
	var r: Dictionary = rules().raise
	var who := ""
	for seat: String in all_of(g):
		var b: Dictionary = g.stewards[seat]
		if b.has("asks"):
			answer(g, seat, false)   # nothing said since the last one
		var all := people_of(seat)
		var wait := float(r.years) * (1.0 if all != null and is_(all, int(b.who), "asks") else 2.0) * VrakiDate.YEAR
		if float(b.share) + float(r.more) <= float(rules().share.most) and int(g.day) - int(b.asked) >= wait and (who == "" or int(b.asked) < int(g.stewards[who].asked)):
			who = seat
	if who != "":
		g.stewards[who].asks = float(g.stewards[who].share) + float(r.more)
		g.stewards[who].asked = g.day
		News.add(g, "office", "steward-asks", {"who": badge(g, who), "town": who})


## A new head of the house has to earn some of the trust again.
static func new_head(g: Dictionary) -> void:
	for b: Dictionary in all_of(g).values():
		b.trust = lerpf(float(b.trust), float(rules().trust.starts), float(rules().trust.new_head))
