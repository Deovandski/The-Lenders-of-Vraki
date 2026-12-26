class_name Grants
extends RefCounted
## Comparative advantage for one of your clients (white paper 26). Only Forway
## grants it, for five years at a time, with a ceiling price and a quota (Lore,
## Prosperity Treaty, Section 6). You talk Forway and the region into it, and
## put a big loan next to it that pays by the price of the good.
##
## Kept in `g.grants`, one line for each:
##   n       a number of its own
##   good, town, region
##   who     the client's number in the region's file of people
##   new     true where Forway had to make an exception: the region didn't have
##           the advantage
##   p       the loan, which comes back at the end
##   pays    what a month brings at the usual price
##   t       the terms: fair, neutral or shark
##   since, till, times: when it began, when it ends, how often it was renewed
##   missed  true after a year under the quota: a second one ends it
##   got     what it brought so far


static func rules() -> Dictionary:
	return Market.rules().grants


static func all_of(g: Dictionary) -> Array:
	return g.get("grants", [])


static func find(g: Dictionary, n: int) -> Dictionary:
	for e: Dictionary in all_of(g):
		if int(e.n) == n:
			return e
	return {}


## What clients still have of your money. Part of Lending.lent_out().
static func lent_out(g: Dictionary) -> float:
	return all_of(g).reduce(func(sum: float, e: Dictionary) -> float: return sum + float(e.p), 0.0)


static func most(g: Dictionary) -> int:
	var m: Dictionary = rules().most
	return mini(int(m.most), int(m.from) + (g.towns as Dictionary).size() / int(m.per_offices))


# ---------------------------------------------------------------- winning one

static func is_new(g: Dictionary, good: String, region: String) -> bool:
	return not region in Market.holders(g, good)


## The people behind your counters who live from a good: [{town, region, who,
## new}], the biggest towns first, one for each region.
static func clients(g: Dictionary, good: String) -> Array:
	var trades: Array = Market.good(good).get("makers", [])
	var year := VrakiDate.year(int(g.day))
	var best := {}
	for id: String in g.towns:
		var region := str(Vraki.town(id).region)
		var all := People.of(region)
		if all == null or all_of(g).any(func(e: Dictionary) -> bool: return e.good == good and e.region == region):
			continue
		var worth := size(g, id)
		if best.has(region) and best[region].worth >= worth:
			continue
		for s: Dictionary in g.towns[id].shops:
			if s.has("who") and s.s in ["idle", "out", "ready"] and all.alive(int(s.who), year + 1) and all.trade(int(s.who), year) in trades and not busy(g, region).has(int(s.who)):
				best[region] = {"town": id, "region": region, "who": int(s.who), "new": is_new(g, good, region), "worth": worth}
				break
	var out := best.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.worth > b.worth)
	return out


## Whoever has a grant already.
static func busy(g: Dictionary, region: String) -> Dictionary:
	var out := {}
	for e: Dictionary in all_of(g):
		if e.region == region:
			out[int(e.who)] = true
	return out


## What a town's loans come to together.
static func size(g: Dictionary, town: String) -> float:
	return Lending.unit(g, town) * (g.towns[town].shops as Array).size()


static func stake(g: Dictionary, town: String) -> float:
	return roundf(size(g, town) * float(rules().stake))


## What it takes in the courts: {"forway": 40, "sanbi": 25}.
static func influence(region: String, new: bool, times := 1.0) -> Dictionary:
	var i: Dictionary = rules().influence["new" if new else "in"]
	return {"forway": roundf(float(i.forway) * times), region: roundf(float(i.region) * times)}


static func has_influence(g: Dictionary, costs: Dictionary) -> bool:
	return costs.keys().all(func(c: String) -> bool: return Influence.of(g, c) >= float(costs[c]))


## What a month brings on some terms, at today's price.
static func month_of(g: Dictionary, good: String, town: String, new: bool, terms: String) -> float:
	return _pays(g, good, town, new, terms) * Market.index(g, good)


## The same at the usual price: by the town, and by how much the house does
## without its grants, or they would feed each other.
## A steady good pays a little less, and the same every month.
static func _pays(g: Dictionary, good: String, town: String, new: bool, terms: String) -> float:
	var kind := "new" if new else "in"
	var others: float = all_of(g).reduce(func(sum: float, e: Dictionary) -> float: return sum + float(e.pays), 0.0)
	var house := maxf(0.0, Choices.year_worth(g) / 12.0 - others)
	return (size(g, town) * float(rules().pays[kind]) + house * float(rules().of_house[kind])) * float(rules().terms[terms]) * (float(rules().steady.pays) if Market.steady(good) else 1.0)


## What a running one brings this month.
static func pays_now(g: Dictionary, e: Dictionary) -> float:
	return float(e.pays) * Market.index(g, e.good)


static func can_win(g: Dictionary, c: Dictionary) -> bool:
	return Market.is_open(g) and all_of(g).size() < most(g) and has_influence(g, influence(c.region, c.new)) and Lending.free_money(g) >= stake(g, c.town)


## `c`: one of clients().
static func win(g: Dictionary, good: String, c: Dictionary, terms: String) -> bool:
	if not can_win(g, c) or not terms in Lending.terms_allowed(g):
		return false
	var p := stake(g, c.town)
	if not Lending._spend(g, p, "out:lent"):
		return false
	var costs := influence(c.region, c.new)
	for court: String in costs:
		Influence.add(g, court, -float(costs[court]))
	g.grant_n = int(g.get("grant_n", 0)) + 1
	g.get_or_add("grants", []).append({
		"n": g.grant_n, "good": good, "town": c.town, "region": c.region, "who": int(c.who), "new": c.new, "p": p,
		"pays": _pays(g, good, c.town, c.new, terms), "t": terms,
		"since": g.day, "till": int(g.day) + int(rules().years) * VrakiDate.YEAR, "times": 0, "missed": false, "got": 0.0,
	})
	g.stats.grants = int(g.stats.get("grants", 0)) + 1
	News.add(g, "good", "grant-won", {"who": badge(g, g.grants[-1]), "good": good, "town": c.town})
	return true


static func badge(g: Dictionary, e: Dictionary) -> String:
	var all := People.of(e.region)
	return all.badge(int(e.who), VrakiDate.year(int(g.day))) if all != null else Vraki.town_name(e.town)


# ---------------------------------------------------------------- the five years

static func month(g: Dictionary) -> void:
	for e: Dictionary in all_of(g).duplicate():
		var got := pays_now(g, e)
		e.got = float(e.got) + got
		Ledger.add(g, "in:grants", got)
		Ledger.add(g, "r:" + str(e.region), got)
		Forway.earn(g, got, e.region, float(Vraki.town(e.town).tax))
		if e.t == "shark":
			Lending.add_strain(g, e.town, 1.0)
		if int(g.day) >= int(e.till):
			_ends(g, e)
		elif (int(g.day) - int(e.since)) / VrakiDate.YEAR > (int(g.day) - 30 - int(e.since)) / VrakiDate.YEAR:
			_year(g, e)


## The chance to miss the quota this year.
static func risk(g: Dictionary, e: Dictionary) -> float:
	var r: Dictionary = rules().misses
	var out := float(r.base) + float(r.terms[e.t]) + float(g.towns[e.town].strain) * float(r.strain)
	if Market.steady(e.good):
		out += float(rules().steady.misses)   # Forway sees to it that they have what they need
	if Market.index(g, e.good) < float(r.cheap_under):
		out += float(r.cheap)   # nobody works hard for that price
	return clampf(out, 0.01, 0.6)


static func _year(g: Dictionary, e: Dictionary) -> void:
	_person(g, e)
	if Market.dice(g, "quota", int(e.n)) >= risk(g, e):
		return
	if not e.missed:
		e.missed = true
		News.add(g, "bad", "grant-missed", {"who": badge(g, e), "good": e.good, "town": e.town})
		return
	var lost := float(e.p) * float(rules().loses)
	Ledger.add(g, "lost:grants", lost)
	e.p = float(e.p) - lost
	News.add(g, "bad", "grant-taken", {"who": badge(g, e), "good": e.good, "town": e.town, "money": lost})
	_back(g, e)


## The client died: the family goes on with it.
static func _person(g: Dictionary, e: Dictionary) -> void:
	var all := People.of(e.region)
	var year := VrakiDate.year(int(g.day))
	if all == null or all.alive(int(e.who), year):
		return
	var next := Borrowers._family(g, e.town, all, int(e.who), year)
	if next >= 0:
		e.who = next


static func help_cost(e: Dictionary) -> float:
	return roundf(float(e.p) * float(rules().help))


## Hands and tools for a client who missed the quota, so the year is forgotten.
static func help(g: Dictionary, e: Dictionary) -> bool:
	if not e.missed or not Lending._spend(g, help_cost(e), "out:grants"):
		return false
	e.missed = false
	return true


static func renew_costs(e: Dictionary) -> Dictionary:
	return influence(e.region, e.new, float(rules().renews))


## In its last year?
static func runs_out(g: Dictionary, e: Dictionary) -> bool:
	return int(e.till) - int(g.day) <= int(rules().renew_days)


static func can_renew(g: Dictionary, e: Dictionary) -> bool:
	return runs_out(g, e) and has_influence(g, renew_costs(e))


## Five more years, for as much as the town is worth by now. After a few times nobody remembers that it was an
## exception, and the region keeps the advantage in this game.
static func renew(g: Dictionary, e: Dictionary) -> bool:
	if not can_renew(g, e):
		return false
	var costs := renew_costs(e)
	for court: String in costs:
		Influence.add(g, court, -float(costs[court]))
	e.till = int(e.till) + int(rules().years) * VrakiDate.YEAR
	e.times = int(e.times) + 1
	# The town may have grown since, and the client with it.
	e.pays = maxf(float(e.pays), _pays(g, e.good, e.town, e.new, e.t))
	if e.new and int(e.times) >= int(rules().stays):
		e.new = false
		Market.of(g).holders.get_or_add(e.good, []).append(e.region)
		g.stats.advantages = int(g.stats.get("advantages", 0)) + 1
		News.add(g, "good", "grant-stays", {"region": e.region, "good": e.good})
	return true


static func _ends(g: Dictionary, e: Dictionary) -> void:
	News.add(g, "good", "grant-over", {"who": badge(g, e), "good": e.good, "town": e.town, "money": float(e.p)})
	_back(g, e)


## What's left of the loan comes back.
static func _back(g: Dictionary, e: Dictionary) -> void:
	g.money = float(g.money) + float(e.p)
	Ledger.add(g, "in:paid-back", float(e.p))
	g.grants.erase(e)


## The office in their town is gone, and the loan with it.
static func lose_town(g: Dictionary, town: String) -> void:
	for e: Dictionary in all_of(g).duplicate():
		if e.town == town:
			Ledger.add(g, "lost:offices", float(e.p))
			g.grants.erase(e)
