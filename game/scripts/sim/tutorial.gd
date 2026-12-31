class_name Tutorial
extends RefCounted
## The guide through the first months of a house: a few small quests, from the
## first loan to the first steward and a minute of doing nothing (white paper
## 24). The words are in data/tutorial.json; this says which quest is on, and
## when each is done. Guide (scripts/ui/guide.gd) shows it.
##
## `g.guide`, only while the guide is on:
##   done    the ids of the quests that are done
##   from    the day it began
##   held    true when the clock was stopped for it
##   dealt   how many late loans had been dealt with when it began
##   broke   true once the house had nothing left to lend
##   chose   true once the player pressed any of the terms
##   idle    the day there was a steward, and `earned` the lifetime's money then
##
## It never changes the game itself: no quest pays anything, so whoever closes
## the guide misses nothing.

static var _asks := {}   # the price of the cheapest steward: what it was worked out from


static func data() -> Dictionary:
	return Db.data("tutorial")


static func quests() -> Array:
	return data().quests


static func about(id: String) -> Dictionary:
	for q: Dictionary in data().side + quests():
		if q.id == id:
			return q
	return {}


# ---------------------------------------------------------------- on and off

## `hold`: the clock is stopped until the player starts it, which is one of the
## quests.
static func begin(g: Dictionary, hold := false) -> void:
	g.guide = {"done": [], "from": g.day, "held": hold, "dealt": _dealt(g)}
	if hold:
		g.paused = true
	look(g)


static func on(g: Dictionary) -> bool:
	return g.has("guide") and g.over == "" and g.ending == ""


static func leave(g: Dictionary) -> void:
	g.erase("guide")


## The clock still stands still only because the guide stopped it.
static func holds(g: Dictionary) -> bool:
	return on(g) and g.guide.get("held", false) and int(g.day) == int(g.guide.from)


## The player pressed one of the terms, also the ones they had.
static func chose(g: Dictionary) -> void:
	if on(g):
		g.guide.chose = true


# ---------------------------------------------------------------- the quests

## The town it's about: the first where a steward can work.
static func town(g: Dictionary) -> String:
	for id: String in g.towns:
		if Vraki.town(id).kind != "village":
			return id
	return "" if g.towns.is_empty() else str(g.towns.keys()[0])


## Some quests make no sense for some houses: a backer with one kind of terms
## leaves nothing to choose.
static func fits(g: Dictionary, id: String) -> bool:
	match id:
		"terms":
			return Lending.terms_allowed(g).size() > 1
		"steward", "idle":
			return not Stewards.all_of(g).is_empty() or (town(g) != "" and Vraki.town(town(g)).kind != "village")
	return true


static func met(g: Dictionary, id: String) -> bool:
	match id:
		"lend":
			return int(g.stats.get("loans_paid", 0)) > 0 or _shops(g).any(func(s: Dictionary) -> bool: return s.s in ["out", "ready", "late"])
		"clock":
			return int(g.day) > int(g.guide.from)
		"collect":
			return int(g.stats.get("loans_paid", 0)) > 0
		"terms":
			return g.guide.get("chose", false)
		"bigger":
			return (g.towns as Dictionary).values().any(func(t: Dictionary) -> bool: return int(t.level) > 1)
		"steward":
			return not Stewards.all_of(g).is_empty()
		"idle":
			return int(g.day) >= int(g.guide.get("idle", g.day)) + int(data().idle_days)
		"late":
			return _dealt(g) > int(g.guide.dealt)
		"broke":
			return g.guide.get("broke", false) and not Debts.dry(g)
	return true


## A quest that only comes up when something goes wrong.
static func side(id: String) -> bool:
	return data().side.any(func(q: Dictionary) -> bool: return q.id == id)


## Ticks off what is done, in order. Says which are new.
static func look(g: Dictionary) -> Array:
	var fresh: Array = []
	if not on(g):
		return fresh
	var done: Array = g.guide.done
	if Debts.dry(g):
		g.guide.broke = true
	for q: Dictionary in data().side:
		if not q.id in done and met(g, q.id):
			done.append(q.id)
			fresh.append(q.id)
	for q: Dictionary in quests():
		if q.id in done or not fits(g, q.id):
			continue
		if not met(g, q.id):
			break
		done.append(q.id)
		fresh.append(q.id)
		if q.id == "steward":
			g.guide.idle = g.day
			g.guide.earned = g.lifetime
	return fresh


## The quest that is on: a house with nothing to lend and the first late loan
## before anything else. "" when everything is done.
static func now(g: Dictionary) -> String:
	if not on(g):
		return ""
	if Debts.dry(g):
		return "broke"
	if not late(g).is_empty() and not "late" in g.guide.done:
		return "late"
	for q: Dictionary in quests():
		if not q.id in g.guide.done and fits(g, q.id):
			return q.id
	return ""


## Which one it is, and of how many: [3, 7]. The side quest isn't counted.
static func place(g: Dictionary, id: String) -> Array:
	var all := quests().filter(func(q: Dictionary) -> bool: return fits(g, q.id)).map(func(q: Dictionary) -> String: return q.id)
	return [all.find(id) + 1, all.size()]


static func text(g: Dictionary, id: String) -> String:
	var q := about(id)
	return Words.of(q.by_itself) if q.has("by_itself") and _by_itself(g) else Words.of(q.text)


# ---------------------------------------------------------------- how far it is

## {} where there's nothing to count, or {share, 0 to 1} with what it's
## counted in: `left` days, `have` and `want` days, or `price`
## and `have` in Pearls.
static func progress(g: Dictionary, id: String) -> Dictionary:
	match id:
		"collect":
			var least := Lending.NEVER
			for s: Dictionary in _shops(g):
				if s.s == "ready":
					return {"share": 1.0}
				if s.s == "out":
					least = mini(least, int(s.d) - int(g.day))
			return {} if least == Lending.NEVER else {"share": clampf(1.0 - least / float(Lending.eco().loan_days), 0.0, 1.0), "left": maxi(0, least)}
		"bigger":
			return _saved(g, Lending.level_cost(g, town(g)))
		"steward":
			return _saved(g, steward_price(g))
		"idle":
			var days := int(data().idle_days)
			var gone := clampi(int(g.day) - int(g.guide.get("idle", g.day)), 0, days)
			return {"share": gone / float(days), "have": gone, "want": days}
	return {}


static func _saved(g: Dictionary, price: float) -> Dictionary:
	var have := minf(Lending.free_money(g), price)
	return {"share": clampf(have / maxf(1.0, price), 0.0, 1.0), "have": have, "price": price}


## What the cheapest steward asks. Going through everybody in town takes a
## moment, so who that is gets looked up once a month.
static func steward_price(g: Dictionary) -> float:
	var seat := town(g)
	var key := [g.id, seat, int(g.day) / 30, Stewards.people_of(seat) != null]
	if _asks.get("key") != key:
		var three := Stewards.candidates(g, seat)
		_asks = {"key": key, "skill": -1.0 if three.is_empty() else float(three[0].skill)}
	return Lending.clerk_cost(g, seat) if _asks.skill < 0.0 else Stewards.price(g, seat, _asks.skill)


# ---------------------------------------------------------------- small things

static func _shops(g: Dictionary) -> Array:
	var out: Array = []
	for t: Dictionary in g.towns.values():
		out.append_array(t.shops)
	return out


## The first shop in a state, the guide's own town first: [town, shop], or [].
static func shop(g: Dictionary, state: String) -> Array:
	for id: String in [town(g)] + g.towns.keys():
		if id != "":
			var i: int = (g.towns[id].shops as Array).find_custom(func(s: Dictionary) -> bool: return s.s == state)
			if i >= 0:
				return [id, i]
	return []


## A late loan that waits for the player: [town, shop], or []. On fair terms,
## and where somebody works, it's dealt with in five days.
static func late(g: Dictionary) -> Array:
	for id: String in g.towns:
		var shops: Array = g.towns[id].shops
		for i in shops.size():
			if shops[i].s == "late" and not Lending.minded(g, id) and not Lending.by_itself(g, shops[i].t):
				return [id, i]
	return []


## Is all the money that's out brought to the door?
static func _by_itself(g: Dictionary) -> bool:
	var out := _shops(g).filter(func(s: Dictionary) -> bool: return s.s in ["out", "ready"])
	return not out.is_empty() and out.all(func(s: Dictionary) -> bool: return Lending.by_itself(g, s.t))


static func _dealt(g: Dictionary) -> int:
	var n := 0
	for what: String in ["knocks", "extensions", "seized", "forgiven"]:
		n += int(g.stats.get(what, 0))
	return n
