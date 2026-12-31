class_name Gambits
extends RefCounted
## What you tell a steward to do (white paper 25), after Final Fantasy XII: a
## list of "if this, then that", read from the top. Every strategy (a "way")
## comes with a list of its own, and the player can change it. The lists, the
## conditions and the actions are data/gambits.json.
##
## There are five kinds of decision: the terms of a town, a late loan, money to
## spend, and for a steward who learned to trade (market.gd) a good, and a
## client's grant that runs out. For each, the first gambit that fits and can be
## done wins. When none does, the steward goes by their nature, as without
## gambits.
##
## `g.gambits`: HOUSE or a city's id -> {
##   way    the strategy. A city without one follows the house's
##   lists  way -> the player's own list for it, in place of the file's }
## A gambit: {if, n, do}, and `off` true while it's switched off. The closest
## list wins: the city's, then the house's, then the file's.
##
## They belong to the city, not to the steward, so whoever takes over goes on
## with them. They work while a steward does: never in a town you run yourself,
## never against terms you set, and only while the game is open.

const HOUSE := "house"


static func rules() -> Dictionary:
	return Db.data("gambits")


static func condition(r: Dictionary) -> Dictionary:
	return rules()["if"].get(str(r["if"]), {})


static func action(r: Dictionary) -> Dictionary:
	return rules()["do"].get(str(r["do"]), {})


static func kind(r: Dictionary) -> String:
	return str(action(r).get("kind", ""))


static func ways() -> Array:
	return rules().ways


static func about_way(id: String) -> Dictionary:
	for w: Dictionary in ways():
		if w.id == id:
			return w
	return ways()[0]


# ---------------------------------------------------------------- whose list

static func _of(g: Dictionary, seat: String) -> Dictionary:
	return g.get("gambits", {}).get(seat, {})


## A city's own strategy, or "" where it follows the house.
static func own_way(g: Dictionary, seat: String) -> String:
	return str(_of(g, seat).get("way", ""))


static func way(g: Dictionary, seat: String) -> String:
	var here := own_way(g, seat)
	if here == "" and seat != HOUSE:
		here = own_way(g, HOUSE)
	return here if here != "" else str(ways()[0].id)


## The list a steward reads.
static func of(g: Dictionary, seat: String) -> Array:
	return _list(g, HOUSE if own_way(g, seat) == "" else seat, way(g, seat))


static func _list(g: Dictionary, seat: String, id: String) -> Array:
	var lists: Dictionary = _of(g, seat).get("lists", {})
	return lists[id] if lists.has(id) else _before(g, seat, id)


## The list there would be without the player's changes here.
static func _before(g: Dictionary, seat: String, id: String) -> Array:
	return about_way(id).gambits if seat == HOUSE else _list(g, HOUSE, id)


## Did the player change this list, at this place?
static func changed(g: Dictionary, seat: String) -> bool:
	return own_way(g, seat) != "" and _of(g, seat).get("lists", {}).has(way(g, seat))


## Picks a strategy. "" for a city: the house's again. A list the player
## changed is kept for when they come back to it.
static func choose(g: Dictionary, seat: String, id: String) -> void:
	var here := _here(g, seat)
	if id == "" and seat != HOUSE:
		here.erase("way")
	else:
		here.way = id
	_work_now(g)


## The player's own list for the strategy of today. Changing one in a city that
## follows the house gives that city its own.
static func edit(g: Dictionary, seat: String, list: Array) -> void:
	var id := way(g, seat)
	var here := _here(g, seat)
	here.way = id
	var lists: Dictionary = here.get_or_add("lists", {})
	lists[id] = list.slice(0, int(rules().slots)).map(func(r: Dictionary) -> Dictionary: return r.duplicate())
	if _same(lists[id], _before(g, seat, id)):
		lists.erase(id)
	_work_now(g)


## Somebody else's list for a strategy (GambitText), which is picked with it.
static func take(g: Dictionary, seat: String, id: String, list: Array) -> void:
	_here(g, seat).way = id
	edit(g, seat, list)


## Would taking it throw away a list the player made for that strategy?
static func loses(g: Dictionary, seat: String, id: String, list: Array) -> bool:
	var lists: Dictionary = _of(g, seat).get("lists", {})
	return lists.has(id) and not _same(lists[id], list)


## Back to how the strategy came.
static func reset(g: Dictionary, seat: String) -> void:
	_here(g, seat).get("lists", {}).erase(way(g, seat))
	_work_now(g)


static func _here(g: Dictionary, seat: String) -> Dictionary:
	return (g.get_or_add("gambits", {}) as Dictionary).get_or_add(seat, {})


static func _same(a: Array, b: Array) -> bool:
	return a.map(_plain) == b.map(_plain)


static func _plain(r: Dictionary) -> Array:
	return [str(r["if"]), number(r), str(r["do"]), bool(r.get("off", false))]


## The terms follow at once, so the player sees what they did. Everything else
## waits for the steward's next round.
static func _work_now(g: Dictionary) -> void:
	for town: String in g.towns:
		if Stewards.seat_of(g, town) != "":
			Stewards.choose_terms(g, town)
		elif g.steward.on:
			Steward.choose_terms(g, town)


# ---------------------------------------------------------------- one gambit

static func number(r: Dictionary) -> int:
	return int(r.get("n", condition(r).get("n", 0)))


static func make(if_: String, do_: String) -> Dictionary:
	var r := {"if": if_, "do": do_}
	if condition(r).has("n"):
		r.n = int(condition(r).n)
	return r


## One step up or down, inside what makes sense.
static func step(r: Dictionary, by: int) -> void:
	var c := condition(r)
	r.n = clampi(number(r) + by * int(c.step), int(c.least), int(c.most))


static func fits_kind(if_: String, kind_: String) -> bool:
	return kind_ in rules()["if"][if_]["for"]


## Adds one where it gets a turn: above the first "always" of its kind.
static func added(list: Array, r: Dictionary) -> Array:
	var out := list.duplicate(true)
	var at := out.size()
	for i in out.size():
		if out[i]["if"] == "always" and kind(out[i]) == kind(r):
			at = i
			break
	out.insert(at, r)
	return out


## Gambits that never get a turn, because an "always" above them takes it. An
## extension, a shop or a buy can fail, so those let the next one try.
static func never(list: Array, i: int) -> bool:
	return list.slice(0, i).any(func(r: Dictionary) -> bool:
		return r["if"] == "always" and not r.get("off", false) and kind(r) == kind(list[i]) and r["do"] in ["fair", "neutral", "shark", "keep", "forgive", "wait", "save", "leave", "let-end"])


# ---------------------------------------------------------------- does it fit?

## `about`: what's being decided: `town`, `shop` for a late loan, `seat` and
## `money` for what can be spent, `seat` and `good` for the market, and `grant`
## for a client's.
static func _fits(g: Dictionary, r: Dictionary, about: Dictionary) -> bool:
	var n := float(number(r))
	match str(r["if"]):
		"always": return true
		"debt-over": return float(g.towns[about.town].strain) > n
		"debt-under": return float(g.towns[about.town].strain) < n
		"trust-over": return float(g.towns[about.town].loyalty) * 100.0 > n
		"trust-under": return float(g.towns[about.town].loyalty) * 100.0 < n
		"ire-over": return _ire(g, about) > n
		"ire-under": return _ire(g, about) < n
		"signed": return int(g.forway.signatures) >= int(n)
		"extended": return int(about.shop.get("x", 0)) >= int(n)
		"kin-good": return str(about.shop.get("kin", "")) == "forgiven"
		"kin-bad": return about.shop.has("kin") and str(about.shop.kin) != "forgiven"
		"money-over": return Vault.all(g) > Sim.monthly(g) * n
		"money-under": return Vault.all(g) < Sim.monthly(g) * n
		"price-under": return true   # _buys() looks at the price
		"good-cheap": return (1.0 - Market.index(g, about.good)) * 100.0 > n
		"good-dear": return (Market.index(g, about.good) - 1.0) * 100.0 > n
		"shelves-over": return Market.steady(about.good) and Market.shelves(g, about.good) * 100.0 > n
		"shelves-under": return Market.steady(about.good) and Market.shelves(g, about.good) * 100.0 < n
		"good-gain": return Market.held(g, about.good) > 0.0 and Market.gain(g, about.good) * 100.0 > n
		"good-loss": return Market.held(g, about.good) > 0.0 and -Market.gain(g, about.good) * 100.0 > n
	return false


static func _ire(g: Dictionary, about: Dictionary) -> float:
	return Forway.ire(g, str(Vraki.town(about.town).region)) if about.has("town") else Forway.most_ire(g)


## Can it be done at all? Otherwise the next one gets a turn.
static func _can(g: Dictionary, r: Dictionary, about: Dictionary) -> bool:
	match str(r["do"]):
		"fair", "neutral", "shark": return r["do"] in Lending.terms_allowed(g)
		"extend": return Lending.can_extend(g, about.shop)
		"seize": return not Mods.rules(g).get("no_seizing", false)
		"best", "level", "open": return not _buys(g, r, about).is_empty()
		"gift": return Forway.bribe_cost(g) <= _most(r, about)
		"buy": return Market.steward_buys(g, about.seat, about.good) > 0.0
		"sell": return Market.held(g, about.good) > 0.0
		"renew": return Grants.can_renew(g, about.grant)
	return true


## The first one that fits, from `from` on, or -1.
static func _pick(g: Dictionary, seat: String, kind_: String, about: Dictionary, from := 0) -> int:
	var list := of(g, seat)
	for i in range(from, list.size()):
		var r: Dictionary = list[i]
		if not r.get("off", false) and kind(r) == kind_ and _fits(g, r, about) and _can(g, r, about):
			return i
	return -1


# ---------------------------------------------------------------- the terms

## Which gambit decides a town's terms, or -1.
static func for_town(g: Dictionary, seat: String, town: String) -> int:
	return _pick(g, seat, "terms", {"town": town})


## The terms a gambit asks for, or "" when none does.
static func terms(g: Dictionary, seat: String, town: String) -> String:
	var i := for_town(g, seat, town)
	if i < 0:
		return ""
	var want := str(of(g, seat)[i]["do"])
	return str(g.towns[town].terms) if want == "keep" else want


# ---------------------------------------------------------------- late loans

## Deals with a late loan. False when no gambit fits.
static func late(g: Dictionary, seat: String, town: String, i: int) -> bool:
	var at := -1
	while true:
		at = _pick(g, seat, "late", {"town": town, "shop": g.towns[town].shops[i]}, at + 1)
		if at < 0:
			return false
		match str(of(g, seat)[at]["do"]):
			"extend":
				if Lending.extend(g, town, i, "clerk"):
					return true
			"forgive":
				Lending.forgive(g, town, i, "clerk")
				return true
			"seize":
				Lending.seize(g, town, i, "steward")
				return true
			"wait":
				return true
	return false


# ---------------------------------------------------------------- money

## What a steward may look at when they spend. The house's sees everything, a
## city's own only what's in the chest, for their own towns.
static func _money(g: Dictionary, seat: String) -> Dictionary:
	return {"seat": seat, "money": Lending.free_money(g) if seat != HOUSE else Steward.money(g)}


static func _most(r: Dictionary, about: Dictionary) -> float:
	var share := float(rules().gift if r["do"] == "gift" else rules().most)
	if r["if"] == "price-under":
		share = minf(share, number(r) / 100.0)
	return float(about.money) * share


## [what, town, cost] of what this gambit would buy now, or [].
static func _buys(g: Dictionary, r: Dictionary, about: Dictionary) -> Array:
	var what: Array = ["level", "open"] if r["do"] == "best" else [r["do"]]
	var towns: Array = g.towns.keys()
	var new: Array = Vraki.lending_towns().map(func(t: Dictionary) -> String: return t.id)
	if about.seat == HOUSE:
		if r["do"] == "best":
			what.append("clerk")
	else:
		towns = Stewards.towns_of(g, about.seat)
		new = new.filter(func(id: String) -> bool: return Mods.nearest_steward(g, id) == about.seat)
	return Steward.best(g, _most(r, about), what, towns, new)


## One round of spending. "" when no gambit fits, "bought", or "kept" when the
## money stays where it is.
static func spend(g: Dictionary, seat: String) -> String:
	var about := _money(g, seat)
	var i := _pick(g, seat, "money", about)
	if i < 0:
		return ""
	var r: Dictionary = of(g, seat)[i]
	if r["do"] == "save":
		return "kept"
	var report: Array = g.steward.report if seat == HOUSE else g.stewards[seat].report
	if r["do"] == "gift":
		var cost := Forway.bribe_cost(g)
		if not Steward.has_here(g, cost) or not Forway.bribe(g):
			return "kept"
		_wrote(g, report, "gift", {"money": cost})
		return "bought"
	var buy := _buys(g, r, about)
	if not Steward.has_here(g, buy[2]) or not Steward.buy(g, buy):
		return "kept"
	if buy[0] == "level":
		_wrote(g, report, "level", {"town": buy[1], "n": int(g.towns[buy[1]].level)})
	elif buy[0] == "open":
		_wrote(g, report, "opened", {"town": buy[1]})
	return "bought"


static func _wrote(g: Dictionary, report: Array, id: String, values: Dictionary) -> void:
	report.append({"d": g.day, "id": id, "v": values})
	while report.size() > 30:
		report.pop_front()


# ---------------------------------------------------------------- the market

## What a steward is told to do with a good, or "" when it's up to them.
static func trade(g: Dictionary, seat: String, good: String) -> String:
	return _said(g, seat, "trade", {"seat": seat, "good": good})


## The same for a client's grant in its last year.
static func grant(g: Dictionary, seat: String, e: Dictionary) -> String:
	return _said(g, seat, "grant", {"seat": seat, "good": e.good, "town": e.town, "grant": e})


static func _said(g: Dictionary, seat: String, kind_: String, about: Dictionary) -> String:
	var i := _pick(g, seat, kind_, about)
	return str(of(g, seat)[i]["do"]) if i >= 0 else ""


## The hired stewards who read this list.
static func readers(g: Dictionary, seat: String) -> Array:
	return Stewards.all_of(g).keys().filter(func(id: String) -> bool: return id == seat if seat != HOUSE else own_way(g, id) == "")


## Did anybody who reads this list have the lessons for this kind of decision?
static func taught(g: Dictionary, seat: String, kind_: String) -> bool:
	return not kind_ in ["trade", "grant"] or readers(g, seat).any(func(id: String) -> bool: return Market.knows(g.stewards[id], kind_))


# ---------------------------------------------------------------- what they're doing now

## The towns that read this list today.
static func towns(g: Dictionary, seat: String) -> Array:
	return (g.towns as Dictionary).keys().filter(func(id: String) -> bool:
		var boss := Stewards.seat_of(g, id)
		if seat != HOUSE:
			return boss == seat
		return own_way(g, boss) == "" if boss != "" else g.steward.on and not g.towns[id].get("mine", false))


## For each gambit, how much it decides right now: towns, late loans, goods,
## grants, or 1 for the one that has the money.
static func at_work(g: Dictionary, seat: String) -> Array:
	var out: Array = []
	out.resize(of(g, seat).size())
	out.fill(0)
	var here := towns(g, seat)
	for town: String in here:
		var i := for_town(g, seat, town)
		if i >= 0 and not g.towns[town].get("set", false):
			out[i] += 1
		for s: Dictionary in g.towns[town].shops:
			if s.s == "late":
				i = _pick(g, seat, "late", {"town": town, "shop": s})
				if i >= 0:
					out[i] += 1
	if not here.is_empty() and (seat != HOUSE or g.steward.on):
		var i := _pick(g, seat, "money", _money(g, seat))
		if i >= 0:
			out[i] = 1
	for id: String in readers(g, seat):
		for good: String in Market.traded_by(g, id):
			var i := _pick(g, id, "trade", {"seat": id, "good": good})
			if i >= 0:
				out[i] += 1
		for e: Dictionary in Market.renewed_by(g, id):
			var i := _pick(g, id, "grant", {"seat": id, "good": e.good, "town": e.town, "grant": e})
			if i >= 0:
				out[i] += 1
	return out


# ---------------------------------------------------------------- saves

## What a save holds, without what this version doesn't know. A steward who
## "may make offices bigger", from before there were gambits, gets the gambit
## for it.
static func check(g: Dictionary) -> void:
	for seat: String in Stewards.all_of(g):
		var b: Dictionary = g.stewards[seat]
		if b.get("grows", false) and _of(g, seat).is_empty():
			_give(g, seat, [{"if": "price-under", "n": 25, "do": "level"}])
		b.erase("grows")
	if not g.has("gambits"):
		return
	if typeof(g.gambits) != TYPE_DICTIONARY:
		g.erase("gambits")
		return
	var known := ways().map(func(w: Dictionary) -> String: return w.id)
	for seat: String in g.gambits.keys():
		var here: Variant = g.gambits[seat]
		if typeof(here) != TYPE_DICTIONARY or (seat != HOUSE and not Vraki.town(seat).get("lends", false)):
			g.gambits.erase(seat)
			continue
		if here.has("way") and not here.way in known:
			here.erase("way")
		var lists: Dictionary = here.get("lists", {})
		for id: String in lists.keys():
			if not id in known:
				lists.erase(id)
			else:
				lists[id] = (lists[id] as Array).filter(func(r: Dictionary) -> bool:
					return rules()["if"].has(r.get("if")) and rules()["do"].has(r.get("do")) and fits_kind(r["if"], kind(r))).slice(0, int(rules().slots))


## A list of one's own under the strategy without any, for check().
static func _give(g: Dictionary, seat: String, list: Array) -> void:
	var here := _here(g, seat)
	here.way = str(ways()[0].id)
	here.lists = {here.way: list}
