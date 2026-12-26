class_name Rivals
extends RefCounted
## The other loan sharks, and what they and the factions think of the house.
## Plain rules over data/sharks.json (who they are) and data/rivals.json (how
## they behave). The rivals of Constructor gave the idea (white paper 19).
##
## A shark has a set course, like a faction: how strong it is, 0 to 3, year by
## year. The world lives by it as long as nobody interferes. What the sharks do
## to each other moves one off that course for a while (`drift`). What the
## player does on purpose stays, for sharks (`moved`) and for factions (`sway`):
## Deovandski, 2026-12-26, "the word should alter and go alongside their save".
## A shark pushed down to nothing, or bought and closed, is gone for good in
## this game, and so is a faction that was broken. One that was paid for well
## enough outlives its own history.
##
## A mood is a sum of reasons (`reasons()`), and the player sees them all.
##
## `g.rivals`, read with defaults, so an older save has none of it yet:
##   past     what they remember: [{w: who ("*" is everyone), m: which memory, d: day, x: times}]
##   drift    shark -> how far off its course, for a while
##   moved    shark -> how far you moved it, for good
##   gone     shark -> {d: day, how: "ruined" or "bought"}
##   truce    shark -> until which day
##   busy     "shark/gift" -> the day it can be done again
##   trouble  town -> {k: which, from: shark, until: day}: who sits in your office
##   jokes    "shark/bard" -> the day it was last sent there
##   sway     faction -> how far you've moved it, for good
##   since    faction -> the year you began to pay for its plans
##   fate     faction -> {d: day, how: "broken" or "kept"}: its history ended
##            otherwise than the Atlas says
##   got      what your quarters brought in: [this year, last year]
##   stake    shark -> {n: quarters of its business you own, paid: for all of them}
##   ties     "a|b" -> how far two of them moved from how they started

static var _by_id := {}
static var _near := {}       # shark -> every lending town of its region, nearest first
static var _ties := {}       # "a|b" -> how two of them get on at first
static var _cache := {}
static var _for: Dictionary
static var _day := -1


static func rules() -> Dictionary:
	return Db.data("rivals")


static func new_state() -> Dictionary:
	return {"past": [], "drift": {}, "gone": {}, "truce": {}, "busy": {}, "trouble": {}, "jokes": {}, "sway": {}, "ties": {}, "moved": {}, "since": {}, "fate": {}, "stake": {}, "got": [0.0, 0.0]}


static func of(g: Dictionary) -> Dictionary:
	if not g.has("rivals"):
		g.rivals = new_state()
	elif not g.rivals.has("stake"):
		(g.rivals as Dictionary).merge(new_state())
	return g.rivals


## Call when a mood, a strength or a tie changed.
static func dirty() -> void:
	_cache.clear()


## Call when an office earns something else because of it: somebody sits in one,
## a faction was moved, a friend stands guard. Working all of those numbers out
## again takes a while in a big house, so it isn't done for every mood.
static func _bent() -> void:
	dirty()
	Mods.dirty()


static func _kept(g: Dictionary, key: String, work: Callable) -> Variant:
	if _day != int(g.day) or not is_same(_for, g):
		_cache.clear()
		_day = int(g.day)
		_for = g
	if not _cache.has(key):
		_cache[key] = work.call()
	return _cache[key]


# ---------------------------------------------------------------- who they are

static func all() -> Array:
	return Db.data("sharks").get("sharks", [])


## {} for a faction, and for nobody.
static func shark(id: String) -> Dictionary:
	if _by_id.is_empty():
		for s: Dictionary in all():
			_by_id[s.id] = s
	return _by_id.get(id, {})


static func is_shark(id: String) -> bool:
	return not shark(id).is_empty()


## A shark's, a faction's or a backer's name, in the game's language.
static func name_of(id: String) -> String:
	if is_shark(id):
		return Words.named(shark(id).name)
	if not Vraki.faction(id).is_empty():
		return Words.named(Vraki.faction(id).name)
	return Backers.name_of(id) if id != "" else Words.say("Another lender")


static func color(id: String) -> Color:
	if is_shark(id):
		var c := Color(str(shark(id).look.main))
		# Bright enough to tell apart on the map, whatever they wear.
		return Color.from_hsv(c.h, clampf(c.s, 0.25, 0.7), maxf(c.v, 0.78))
	return Color(str(Vraki.faction(id).get("color", "#a899b0")))


## Traits, likes and hates: a shark's own, or the faction's of rivals.json.
static func mind(id: String) -> Dictionary:
	return shark(id) if is_shark(id) else rules().minds.get(id, {"traits": [], "likes": [], "hates": []})


## A trait's number for somebody: both traits, multiplied.
static func trait_times(id: String, what: String) -> float:
	var v := 1.0
	for t: String in mind(id).traits:
		v *= float(rules().traits.get(t, {}).get(what, 1.0))
	return v


static func region(id: String) -> String:
	return str(Vraki.town(shark(id).home).region)


# ---------------------------------------------------------------- how strong they are

## The set course, without this game's changes.
static func course(id: String, year: int) -> float:
	return Vraki.strength(shark(id).years, year)


static func power(g: Dictionary, id: String) -> float:
	var r := of(g)
	if not is_shark(id) or r.gone.has(id):
		return 0.0
	var set_ := course(id, VrakiDate.year(int(g.day)))
	return clampf(set_ + float(r.drift.get(id, 0.0)) + float(r.moved.get(id, 0.0)), 0.0, 3.0) if set_ >= float(rules().power.here) else 0.0


## Every shark lending today, the strongest first.
static func alive(g: Dictionary) -> Array:
	return _kept(g, "alive", func() -> Array:
		var out := all().map(func(s: Dictionary) -> String: return s.id).filter(func(id: String) -> bool: return power(g, id) > 0.0)
		out.sort_custom(func(a: String, b: String) -> bool: return power(g, a) > power(g, b) if power(g, a) != power(g, b) else a < b)
		return out)


## The towns a shark lends in: home, and the nearest of its region.
static func towns(g: Dictionary, id: String) -> Array:
	return _reach(id, power(g, id))


static func _reach(id: String, p: float) -> Array:
	if p <= 0.0:
		return []
	if not _near.has(id):
		var home := str(shark(id).home)
		var there := Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.region == Vraki.town(home).region).map(func(t: Dictionary) -> String: return t.id)
		there.sort_custom(func(a: String, b: String) -> bool: return Vraki.km(home, a) < Vraki.km(home, b))
		_near[id] = there
	var steps: Array = rules().power.towns
	return (_near[id] as Array).slice(0, int(steps[clampi(roundi(p), 0, steps.size() - 1)]))


static func in_town(g: Dictionary, town: String) -> Array:
	return alive(g).filter(func(id: String) -> bool: return town in towns(g, id))


## Is a town closed to the rivals? They ask before anything they do in one.
static func kept_out(g: Dictionary, town: String) -> bool:
	return Influence.keeps_rivals_out(g, Vraki.town(town).region)


## The towns where both of you lend.
static func shared(g: Dictionary, id: String) -> Array:
	return towns(g, id).filter(func(t: String) -> bool: return g.towns.has(t))


## About how much a shark has out on loan, in Pearls: what offices as good as
## its strength could lend in its towns.
static func size(g: Dictionary, id: String) -> float:
	var sum := 0.0
	for t: String in towns(g, id):
		sum += float(Vraki.town(t).size) * int(Vraki.town(t).borrowers)
	return roundf(sum * Lending.level_factor(1 + roundi(power(g, id) * 12.0)))


## A shark's own age, 0 (young) to 1 (the end of its life).
static func age(g: Dictionary, id: String) -> float:
	var s := shark(id)
	return clampf((VrakiDate.year(int(g.day)) - float(s.born)) / (float(s.died) - float(s.born)), 0.0, 1.0)


static func _drift(g: Dictionary, id: String, by: float) -> void:
	var r := of(g)
	r.drift[id] = clampf(float(r.drift.get(id, 0.0)) + by, -3.0, 1.5)
	dirty()


## What you do to one of them on purpose stays that way.
static func _move(g: Dictionary, id: String, by: float) -> void:
	of(g).moved[id] = clampf(float(of(g).moved.get(id, 0.0)) + by, -3.0, 3.0)
	dirty()


## Pushed down to nothing? Then they close, and they don't come back.
static func _fell(g: Dictionary, id: String, by_you: bool) -> bool:
	if course(id, VrakiDate.year(int(g.day))) < float(rules().power.here) or power(g, id) >= float(rules().power.ruined) or of(g).gone.has(id):
		return false
	_out(g, id, "ruined", by_you)
	News.add(g, "rival", "rival-ruined", {"rival": id, "town": shark(id).home})
	return true


static func _out(g: Dictionary, id: String, how: String, by_you: bool) -> void:
	if by_you:
		_heard(g, id)
	of(g).gone[id] = {"d": g.day, "how": how}
	of(g).stake.erase(id)
	for town: String in of(g).trouble.keys():
		if of(g).trouble[town].from == id:
			of(g).trouble.erase(town)
	_bent()


## You finished one of them, or bought them. Their friends and enemies hear.
static func _heard(g: Dictionary, id: String) -> void:
	for o: String in alive(g):
		if o == id or owned(g, o):
			continue
		var t := tie(g, id, o)
		if t >= float(rules().ties.friends_from):
			remember(g, o, "friend_out")
		elif t <= -float(rules().ties.friends_from):
			remember(g, o, "enemy_out")
	g.stats.rivals_out = int(g.stats.get("rivals_out", 0)) + 1


# ---------------------------------------------------------------- how they get on

static func _pair(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a


## The line of sharks.json about two of them, or {}.
static func tie_line(a: String, b: String) -> Dictionary:
	for t: Dictionary in Db.data("sharks").get("ties", []):
		if _pair(t.a, t.b) == _pair(a, b):
			return t
	return {}


static func _opposite(a: String, b: String) -> bool:
	for p: Array in rules().opposites:
		if (a == p[0] and b == p[1]) or (a == p[1] and b == p[0]):
			return true
	return false


## How two sharks get on, -100 to 100: written down, or worked out from who
## they are; and what they did to each other since.
static func tie(g: Dictionary, a: String, b: String) -> float:
	var pair := _pair(a, b)
	if not _ties.has(pair):
		_ties[pair] = _tie_at_first(a, b)
	return clampf(float(_ties[pair]) + float(of(g).ties.get(pair, 0.0)), -100.0, 100.0)


static func _tie_at_first(a: String, b: String) -> float:
	var n: Dictionary = rules().ties
	var v := 0.0
	var line := tie_line(a, b)
	if not line.is_empty():
		v = float(line.points)
	else:
		for x: String in shark(a).traits:
			for y: String in shark(b).traits:
				if x == y:
					v += float(n.same_trait)
				elif _opposite(x, y):
					v += float(n.opposite)
		if shark(a).get("faction", "") != "" and shark(a).get("faction", "") == shark(b).get("faction", ""):
			v += float(n.faction)
		if region(a) == region(b):
			v += float(n.region)
	return v


## Once a year: old friends help, old enemies fight, and either may ruin
## somebody without you.
static func _among_them(g: Dictionary) -> void:
	var n: Dictionary = rules().ties
	var here := alive(g)
	for i in here.size():
		for j in range(i + 1, here.size()):
			var a: String = here[i]
			var b: String = here[j]   # never the stronger one
			var t := tie(g, a, b)
			if t <= float(n.feud_from) and Lending.roll(g) < float(n.feud):
				# Usually the stronger one wins.
				var won: String = a if Lending.roll(g) < 0.65 else b
				var lost: String = b if won == a else a
				_drift(g, won, float(n.wins))
				# They hurt each other, but only you can finish one off.
				_drift(g, lost, -minf(float(n.loses), maxf(0.0, power(g, lost) - 0.6)))
				of(g).ties[_pair(a, b)] = float(of(g).ties.get(_pair(a, b), 0.0)) - 3.0
				News.add(g, "rival", "rivals-fight", {"rival": won, "other": lost})
			elif t >= float(n.friends_from) and Lending.roll(g) < float(n.help):
				_drift(g, b, float(n.wins))
				of(g).ties[_pair(a, b)] = float(of(g).ties.get(_pair(a, b), 0.0)) + 2.0
				News.add(g, "rival", "rivals-help", {"rival": a, "other": b})


# ---------------------------------------------------------------- the mood

static func remember(g: Dictionary, who: String, what: String) -> void:
	of(g).past.append({"w": who, "m": what, "d": g.day, "x": 1.0})
	dirty()


## What a memory still weighs today.
static func _weighs(g: Dictionary, who: String, m: Dictionary) -> float:
	var about: Dictionary = rules().memories[m.m]
	var left := 1.0 - float(int(g.day) - int(m.d)) / (float(about.years) * VrakiDate.YEAR)
	if left <= 0.0:
		return 0.0
	return float(about.points) * left * float(m.x) * trait_times(who, "thanks" if float(about.points) > 0.0 else "grudge")


static func _suits(g: Dictionary, taste: String) -> bool:
	var t: Dictionary = rules().tastes[taste]
	var ire := Forway.most_ire(g)
	return float(g.standing) >= float(t.get("min_standing", -101)) and float(g.standing) <= float(t.get("max_standing", 101)) \
		and (g.towns as Dictionary).size() >= int(t.get("min_towns", 0)) and (g.towns as Dictionary).size() <= int(t.get("max_towns", 9999)) \
		and ire >= float(t.get("min_ire", 0)) and ire <= float(t.get("max_ire", 100)) \
		and int(g.generation) >= int(t.get("min_generation", 0))


## Every reason but what their friends say: [{id, points}], the heaviest first.
static func _own_reasons(g: Dictionary, id: String) -> Array:
	return _kept(g, "own|" + id, func() -> Array:
		var n: Dictionary = rules().mood
		var out := {}
		var nature := 0.0
		for t: String in mind(id).traits:
			nature += float(rules().traits.get(t, {}).get("nature", 0.0))
		out.nature = nature
		for t: String in mind(id).likes:
			if _suits(g, t):
				out["taste-" + t] = float(n.taste)
		for t: String in mind(id).hates:
			if _suits(g, t):
				out["taste-" + t] = -float(n.taste)
		if is_shark(id):
			out.crowd = maxf(float(n.crowd_most), float(n.crowd) * shared(g, id).size())
		var backer := str(Backers.get_one(str(g.backer)).get("faction", ""))
		if backer != "" and backer == (shark(id).get("faction", "") if is_shark(id) else id):
			out.backer = float(n.backer)
		for m: Dictionary in of(g).past:
			if m.w == id or m.w == "*":
				out[str(m.m)] = float(out.get(str(m.m), 0.0)) + _weighs(g, id, m)
		var list: Array = []
		for r: String in out:
			if absf(float(out[r])) >= 0.5:
				list.append({"id": r, "points": float(out[r])})
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.points) > absf(b.points) if absf(a.points) != absf(b.points) else a.id < b.id)
		return list)


static func _sum(list: Array) -> float:
	return clampf(list.reduce(func(a: float, r: Dictionary) -> float: return a + float(r.points), 0.0), -100.0, 100.0)


## All of it, with what their friends and enemies think of you: the friend of
## an enemy is no friend.
static func reasons(g: Dictionary, id: String) -> Array:
	return _kept(g, "all|" + id, func() -> Array:
		var n: Dictionary = rules().mood
		var out := _own_reasons(g, id).duplicate()
		var talk := 0.0
		for o: String in alive(g):
			if is_shark(id):
				talk += 0.0 if o == id else tie(g, id, o) / 100.0 * _sum(_own_reasons(g, o)) * float(n.friends)
			elif shark(o).get("faction", "") == id:
				talk += _sum(_own_reasons(g, o)) * float(n.member)
		talk = clampf(talk, -float(n.friends_most), float(n.friends_most))
		if absf(talk) >= 1.0:
			out.append({"id": "friends", "points": talk})
		return out)


static func mood(g: Dictionary, id: String) -> float:
	return _sum(reasons(g, id))


## friend, friendly, wary, unfriendly or enemy; "yours" for one you own.
static func stance(g: Dictionary, id: String) -> String:
	if owned(g, id):
		return "yours"
	var m := mood(g, id)
	for s: Dictionary in rules().stances:
		if m >= float(s.least):
			return s.id
	return "enemy"


static func friends(g: Dictionary) -> int:
	return alive(g).filter(func(id: String) -> bool: return stance(g, id) == "friend").size()


## An heir takes the chair: a grudge against the last one weighs less.
static func heir(g: Dictionary) -> void:
	for m: Dictionary in of(g).past:
		m.x = float(m.x) * float(rules().mood.heir_keeps)
	dirty()


# ---------------------------------------------------------------- factions, and what you did to them

## Who stands on a ground, with what you did about it in this game. The Atlas
## says where a faction is and when. One you moved is stronger or weaker there
## for good; one you paid for keeps the ground it would have lost; and a broken
## one is nowhere. It never turns up anywhere the Atlas never had it.
static func holders(g: Dictionary, ground: String) -> Array:
	var now := VrakiDate.year(int(g.day))
	if not _changed(g):
		return Vraki.holders(ground, now)
	var r := of(g)
	var best := {}
	for h: Dictionary in Vraki._by_ground().get(ground, []):
		var f := str(h.faction)
		if broken(g, f):
			continue
		var by := float(r.sway.get(f, 0.0))
		var s := Vraki.strength(h.years, now)
		var stays := by >= float(rules().sway.outlives) and now >= int(h.years[0][0]) and int(h.years[-1][0]) >= int(r.since.get(f, 9999))
		if s >= 0.5 or stays:
			best[f] = maxf(float(best.get(f, 0.0)), clampf(s + by, 0.0, 3.0))
	var out: Array = best.keys().filter(func(f: String) -> bool: return best[f] >= 0.5).map(func(f: String) -> Array: return [f, best[f]])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


static func factions_in(g: Dictionary, town: String) -> Array:
	if not _changed(g):
		return Vraki.factions_in(town, VrakiDate.year(int(g.day)))
	var out := holders(g, "place:" + town)
	for h: Array in holders(g, str(Vraki.town(town).zone)):
		if not out.any(func(o: Array) -> bool: return o[0] == h[0]):
			out.append(h)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out


static func _changed(g: Dictionary) -> bool:
	var r: Dictionary = g.get("rivals", {})
	return not (r.get("sway", {}) as Dictionary).is_empty() or not (r.get("fate", {}) as Dictionary).is_empty()


static func fate(g: Dictionary, faction: String) -> String:
	return str(g.get("rivals", {}).get("fate", {}).get(faction, {}).get("how", ""))


## Gone in this game, whatever the Atlas says.
static func broken(g: Dictionary, faction: String) -> bool:
	return fate(g, faction) == "broken"


## Does the Atlas's history still tell what happens to a faction? Not once it's
## broken, and not how it ends when you keep it going.
static func by_the_book(g: Dictionary, faction: String, year_: int) -> bool:
	if faction == "" or not _changed(g):
		return true
	return not broken(g, faction) and (year_ < Vraki.faction_ends(faction) or float(of(g).sway.get(faction, 0.0)) < float(rules().sway.outlives))


## Broken for good, or still there after its time? Once each.
static func _settle(g: Dictionary, faction: String) -> void:
	var r := of(g)
	if r.fate.has(faction):
		return
	var now := VrakiDate.year(int(g.day))
	var by := float(r.sway.get(faction, 0.0))
	var most := Vraki.faction_peak(faction, now)
	var how := ""
	if by < 0.0 and most >= 0.5 and most + by < 0.5:
		how = "broken"
	elif by >= float(rules().sway.outlives) and now >= Vraki.faction_ends(faction) and now < VrakiDate.year(VrakiDate.last_day()):
		how = "kept"
	if how == "":
		return
	r.fate[faction] = {"d": g.day, "how": how}
	g.stats["factions_" + how] = int(g.stats.get("factions_" + how, 0)) + 1
	News.add(g, "rival", "faction-" + how, {"rival": faction})
	_bent()


## What's different in this game because of you: [{who, how}], for the Rivals
## page and the last page. `how` is ruined, bought, yours, broken, kept,
## stronger or weaker.
static func changes(g: Dictionary) -> Array:
	var r := of(g)
	var out: Array = []
	for id: String in r.gone:
		out.append({"who": id, "how": r.gone[id].how})
	for id: String in r.stake:
		if owned(g, id):
			out.append({"who": id, "how": "yours"})
	for f: String in r.fate:
		out.append({"who": f, "how": r.fate[f].how})
	for f: String in r.sway:
		if not r.fate.has(f) and absf(float(r.sway[f])) >= 0.5 and VrakiDate.year(int(g.day)) <= Vraki.faction_ends(f):
			out.append({"who": f, "how": "stronger" if float(r.sway[f]) > 0.0 else "weaker"})
	return out


## The factions in the towns where you have an office, and how many of those.
static func factions_near(g: Dictionary) -> Dictionary:
	return _kept(g, "near", func() -> Dictionary:
		var out := {}
		for t: String in g.towns:
			for h: Array in factions_in(g, t):
				out.get_or_add(h[0], []).append(t)
		return out)


static func _sway(g: Dictionary, faction: String, by: float) -> void:
	var r := of(g)
	var was := float(r.sway.get(faction, 0.0))
	r.sway[faction] = clampf(was + by, -3.0, 3.0)
	if by > 0.0 and was <= 0.0:
		r.since[faction] = VrakiDate.year(int(g.day))
	_bent()
	_settle(g, faction)


# ---------------------------------------------------------------- time

static func month(g: Dictionary) -> void:
	var r := of(g)
	for id: String in r.drift.keys():
		r.drift[id] = float(r.drift[id]) * float(rules().power.fades)
		if absf(float(r.drift[id])) < 0.02:
			r.drift.erase(id)
	var bent := false
	for town: String in r.trouble.keys():
		if int(r.trouble[town].until) <= int(g.day) or not g.towns.has(town):
			r.trouble.erase(town)
			bent = true
	if bent:
		_bent()
	else:
		dirty()
	_shares_pay(g)
	if (g.towns as Dictionary).is_empty():
		return
	if Lending.roll(g) < float(rules().month.chance):
		_somebody_acts(g)


static func year(g: Dictionary) -> void:
	var r := of(g)
	var now := VrakiDate.year(int(g.day))
	r.got = [0.0, float(r.got[0])]
	r.past = r.past.filter(func(m: Dictionary) -> bool: return int(g.day) - int(m.d) < float(rules().memories[m.m].years) * VrakiDate.YEAR)
	for key: String in r.busy.keys():
		if int(r.busy[key]) <= int(g.day):
			r.busy.erase(key)
	for id: String in r.truce.keys():
		if int(r.truce[id]) <= int(g.day):
			r.truce.erase(id)
	dirty()
	g.stats.rival_friends = maxi(int(g.stats.get("rival_friends", 0)), friends(g))
	var least := float(rules().power.here)
	for s: Dictionary in all():
		if r.gone.has(s.id):
			continue
		var was := course(s.id, now - 1)
		var is_ := course(s.id, now)
		if was < least and is_ >= least:
			r.drift.erase(s.id)
			dirty()
			News.add(g, "rival", "rival-arrives", {"rival": s.id, "town": s.home})
		elif was >= least and is_ < least:
			News.add(g, "rival", "rival-leaves", {"rival": s.id, "town": s.home})
			_time_up(g, s.id, was)
	for f: String in r.sway.keys():
		_settle(g, f)
	# A town that trusts you borrows from you, not from them.
	var p: Dictionary = rules().power
	for id: String in alive(g).filter(func(o: String) -> bool: return not owned(g, o)):
		var trusted := shared(g, id).filter(func(t: String) -> bool: return float(g.towns[t].loyalty) >= float(p.trust_from)).size()
		if trusted > 0:
			_drift(g, id, -minf(float(p.trust_most), float(p.trust_wears) * trusted))
		if trusted > 0 or float(r.moved.get(id, 0.0)) < 0.0:
			_fell(g, id, true)
	_among_them(g)


static func _pick(g: Dictionary, from: Array) -> Variant:
	return from[mini(int(Lending.roll(g) * from.size()), from.size() - 1)]


## Picks one by weight: [[thing, weight], …].
static func _weighted(g: Dictionary, from: Array) -> Variant:
	var sum: float = from.reduce(func(a: float, x: Array) -> float: return a + float(x[1]), 0.0)
	var at := Lending.roll(g) * sum
	for x: Array in from:
		at -= float(x[1])
		if at <= 0.0:
			return x[0]
	return from[-1][0]


## Whoever feels strongest about you is the likeliest to do something.
static func _somebody_acts(g: Dictionary) -> void:
	var n: Dictionary = rules().month
	var calm := int(g.day) < int(n.quiet_days)
	var who: Array = []
	for id: String in alive(g):
		if owned(g, id):
			continue
		var m := mood(g, id) / 100.0
		var near := 1.0 if not shared(g, id).is_empty() else float(n.far)
		if m >= 0.15:
			who.append([id, m * trait_times(id, "kind") * power(g, id) / 2.0 * near])
		elif m <= -0.15 and not calm and parts(g, id) < int(rules().shares.quiet_from):
			var w := -m * trait_times(id, "bold") * power(g, id) / 2.0 * near
			if at_truce(g, id):
				w *= clampf(float(n.breaks_word) / trait_times(id, "word"), 0.0, 1.0) if trait_times(id, "word") < 1.0 else 0.0
			if w > 0.0:
				who.append([id, w])
	for f: String in factions_near(g):
		var m := mood(g, f) / 100.0
		if m >= 0.15 or (m <= -0.15 and not calm):
			who.append([f, absf(m) * trait_times(f, "kind" if m > 0.0 else "bold") * float(n.faction)])
	var all_: float = who.reduce(func(a: float, x: Array) -> float: return a + float(x[1]), 0.0)
	# A calm world is quiet: with nobody caring much, often nothing happens.
	if who.is_empty() or Lending.roll(g) > all_:
		return
	var id: String = _weighted(g, who)
	var against := mood(g, id) < 0.0
	if against and at_truce(g, id):
		of(g).truce.erase(id)
		News.add(g, "bad", "rival-broke-truce", {"rival": id})
	var can: Array = []
	for a: Dictionary in rules().acts:
		if a.side == ("against" if against else "for") and a.by in ["both", "shark" if is_shark(id) else "faction"]:
			var w := float(a.weight)
			for t: String in mind(id).traits:
				w *= float(a.traits.get(t, 1.0))
			can.append([a.id, w])
	for turn in 3:
		if act(g, id, str(_weighted(g, can))):
			return


## One of them does something. False when it can't be done just now.
static func act(g: Dictionary, id: String, what: String) -> bool:
	var n: Dictionary = rules().does
	var there: Array = shared(g, id) if is_shark(id) else factions_near(g).get(id, [])
	if is_shark(id) and what in ["poach", "visit", "trouble"]:
		there = there.filter(func(t: String) -> bool: return not kept_out(g, t))
		if there.is_empty():
			return false
	var where: Array = there if not there.is_empty() else g.towns.keys()
	if where.is_empty():
		return false
	var town: String = _pick(g, where)
	var shops: Array = g.towns[town].shops
	match what:
		"poach":
			var out: Array = range(shops.size()).filter(func(i: int) -> bool: return shops[i].s == "out")
			if out.is_empty():
				return false
			var i: int = _pick(g, out)
			g.money = float(g.money) + float(shops[i].p)   # they pay you off first
			Ledger.add(g, "in:paid-back", float(shops[i].p))
			take_shop(g, town, i, int(n.poach_days), id)
			News.add(g, "rival", "rival-poached", {"rival": id, "town": town})
		"whisper":
			Forway.add_ire(g, Vraki.town(town).region, float(n.whisper))
			News.add(g, "bad", "rival-whispers", {"rival": id, "region": Vraki.town(town).region})
		"visit":
			var open: Array = range(shops.size()).filter(func(i: int) -> bool: return shops[i].s in ["out", "idle"])
			if open.is_empty():
				return false
			var i: int = _pick(g, open)
			Ledger.add(g, "lost:rivals", float(shops[i].get("p", 0.0)))
			Lending.shut(g, town, i, int(n.visit_days))
			Lending.fill(g, town)
			News.add(g, "bad", "rival-visits", {"rival": id, "town": town})
		"tip":
			g.forway.extra = float(g.forway.extra) + float(n.tip)
			News.add(g, "bad", "rival-tips", {"rival": id})
		"trouble":
			if of(g).trouble.has(town):
				return false
			var k: String = _pick(g, rules().troubles).id
			if g.towns[town].clerk and Lending.roll(g) < float(n.clerk_stops):
				News.add(g, "good", "trouble-stopped", {"rival": id, "trouble": k, "town": town})
			else:
				of(g).trouble[town] = {"k": k, "from": id, "until": int(g.day) + int(n.trouble_days)}
				_bent()
				News.add(g, "bad", "trouble-came", {"rival": id, "trouble": k, "town": town})
		"shakedown":
			var cost := minf(float(g.money) * 0.1, Choices.year_worth(g) * float(n.shakedown))
			if cost < 1.0:
				return false
			g.money = float(g.money) - cost
			Ledger.add(g, "out:factions", cost)
			News.add(g, "bad", "faction-shakedown", {"rival": id, "town": town, "money": cost})
		"customers":
			g.towns[town].loyalty = minf(1.0, float(g.towns[town].loyalty) + float(n.customers))
			News.add(g, "good", "rival-customers", {"rival": id, "town": town})
		"speak":
			if Forway.ire(g, Vraki.town(town).region) < 1.0:
				return false
			Forway.add_ire(g, Vraki.town(town).region, float(n.speak))
			News.add(g, "good", "rival-speaks", {"rival": id, "region": Vraki.town(town).region})
		"purse":
			var gift := roundf(Choices.year_worth(g) * float(n.purse))
			g.money = float(g.money) + gift
			Ledger.add(g, "in:friends", gift)
			News.add(g, "good", "rival-purse", {"rival": id, "money": gift})
		"page":
			g.forway.extra = maxf(-0.2, float(g.forway.extra) + float(n.page))
			News.add(g, "good", "rival-page", {"rival": id})
		"guard", "doors":
			var name := "unpaid" if what == "guard" else "open"
			g.mods.append({name: float(n[what]), "until": int(g.day) + int(n.mod_years) * VrakiDate.YEAR})
			_bent()
			News.add(g, "good", "faction-guards" if what == "guard" else "faction-doors", {"rival": id})
		_:
			return false
	dirty()
	return true


## A shop goes to another lender for a while. `w` says to whom.
static func take_shop(g: Dictionary, town: String, i: int, days: int, who: String) -> void:
	Lending.shut(g, town, i, days, "rival")
	g.towns[town].shops[i].w = who
	Lending.fill(g, town)


## Who would buy a loan that's been late for too long: the strongest shark in
## town, or else the lending faction of the time. {who, pays}, or {}.
static func buyer(g: Dictionary, town: String) -> Dictionary:
	if kept_out(g, town):
		return {}
	var here := in_town(g, town)
	if not here.is_empty():
		return {"who": here[0], "pays": float(rules().late[stance(g, here[0])])}
	var faction := Backers.rival(g, VrakiDate.year(int(g.day)))
	return {"who": str(faction.id), "pays": float(Lending.eco().late.rival_pays)} if not faction.is_empty() else {}


# ---------------------------------------------------------------- trouble in your office

static func trouble(id: String) -> Dictionary:
	for t: Dictionary in rules().troubles:
		if t.id == id:
			return t
	return {}


static func trouble_in(g: Dictionary, town: String) -> Dictionary:
	return g.get("rivals", {}).get("trouble", {}).get(town, {})


## What it does to one of the office's numbers (Mods asks).
static func trouble_times(g: Dictionary, name: String, town: String) -> float:
	var t := trouble_in(g, town)
	return float(trouble(t.k).get("mods", {}).get(name, 1.0)) if not t.is_empty() else 1.0


## Pays whoever it is to go.
static func pay_off(g: Dictionary, town: String) -> bool:
	if trouble_in(g, town).is_empty() or not _pay(g, price(g, "pay_off")):
		return false
	of(g).trouble.erase(town)
	_bent()
	return true


## Pays more, and it goes back to the one who sent it. That's only fair, so
## nobody holds it against you.
static func send_back(g: Dictionary, town: String) -> bool:
	var t := trouble_in(g, town)
	if t.is_empty() or not _pay(g, price(g, "send_back")):
		return false
	of(g).trouble.erase(town)
	_bent()
	News.add(g, "good", "trouble-back", {"rival": t.from, "trouble": t.k})
	_move(g, t.from, -float(rules().player.sent_back))
	g.stats.pranks = int(g.stats.get("pranks", 0)) + 1
	_fell(g, t.from, true)
	return true


# ---------------------------------------------------------------- what you can do

static func _pay(g: Dictionary, cost: float, what := "out:rivals") -> bool:
	return Lending._spend(g, cost, what)


## What something costs: a share of a year's earnings, more for the strong.
static func price(g: Dictionary, what: String, id := "") -> float:
	var p: Dictionary = rules().prices
	var strong := power(g, id) if is_shark(id) else 1.5
	return roundf(maxf(float(p.least), Choices.year_worth(g) * float(p[what])) * (0.5 + strong / 3.0))


static func at_truce(g: Dictionary, id: String) -> bool:
	return int(g.get("rivals", {}).get("truce", {}).get(id, 0)) > int(g.day)


## The day something can be done again, or 0.
static func waits(g: Dictionary, id: String, what: String) -> int:
	var day := int(of(g).busy.get(id + "/" + what, 0))
	return day if day > int(g.day) else 0


static func _wait(g: Dictionary, id: String, what: String) -> void:
	of(g).busy[id + "/" + what] = int(g.day) + int(rules().player[what + "_waits"])


static func gift(g: Dictionary, id: String) -> bool:
	if waits(g, id, "gift") > 0 or not _pay(g, price(g, "gift", id), "out:rivals" if is_shark(id) else "out:factions"):
		return false
	_wait(g, id, "gift")
	remember(g, id, "gift")
	return true


static func would_truce(g: Dictionary, id: String) -> bool:
	return is_shark(id) and not owned(g, id) and mood(g, id) >= float(rules().player.truce_from)


## Five years in which neither does anything to the other.
static func truce(g: Dictionary, id: String) -> bool:
	if at_truce(g, id) or not would_truce(g, id) or not _pay(g, price(g, "truce", id)):
		return false
	of(g).truce[id] = int(g.day) + int(rules().player.truce_years) * VrakiDate.YEAR
	remember(g, id, "truce")
	News.add(g, "good", "truce", {"rival": id})
	return true


## You did something to somebody you had a truce with: everyone hears of it.
static func _broke(g: Dictionary, id: String) -> void:
	if not at_truce(g, id):
		return
	of(g).truce.erase(id)
	remember(g, id, "broke")
	remember(g, "*", "liar")
	News.add(g, "bad", "you-broke-truce", {"rival": id})


## How well one kind of trouble would work on somebody: 1 is as usual.
static func works(g: Dictionary, id: String, kind: String) -> float:
	var t := trouble(kind)
	var v := 1.0
	for x: String in shark(id).traits:
		v *= float(t.hurts.get(x, 1.0))
		if x in t.dull:
			v *= float(rules().player.trouble_dull)
	var last := int(of(g).jokes.get(id + "/" + kind, -99999999))
	if int(g.day) - last < int(rules().player.joke_years) * VrakiDate.YEAR:
		v *= float(rules().player.trouble_old)
	return v


## "" when it couldn't be sent, else "seen", "unseen" or "ruined".
static func send(g: Dictionary, id: String, kind: String) -> String:
	if power(g, id) <= 0.0 or owned(g, id) or waits(g, id, "trouble") > 0 or not _pay(g, price(g, "trouble", id)):
		return ""
	var hit := float(rules().player.trouble) * works(g, id, kind)
	_wait(g, id, "trouble")
	of(g).jokes[id + "/" + kind] = g.day
	g.stats.pranks = int(g.stats.get("pranks", 0)) + 1
	News.add(g, "rival", "trouble-sent", {"rival": id, "trouble": kind})
	var seen := Lending.roll(g) < float(rules().player.caught) * trait_times(id, "nose")
	if seen:
		remember(g, id, "trouble")
		_broke(g, id)
	_move(g, id, -hit)
	if _fell(g, id, true):
		return "ruined"
	return "seen" if seen else "unseen"


## Forway raids them. Nobody likes a lender who talks.
static func tell(g: Dictionary, id: String) -> bool:
	if waits(g, id, "tell") > 0 or owned(g, id):
		return false
	_wait(g, id, "tell")
	remember(g, id, "told")
	remember(g, "*", "teller")
	News.add(g, "forway", "you-told", {"rival": id})
	Forway.add_ire_everywhere(g, float(rules().player.tell_ire))
	if is_shark(id):
		_broke(g, id)
		_move(g, id, -float(rules().player.tell))
		_fell(g, id, true)
	else:
		_sway(g, id, float(rules().sway.told))
	return true


## Money for a faction, or for a shark who is partly yours: they stand stronger
## where they already are, for good.
static func fund(g: Dictionary, id: String) -> bool:
	if not can_fund(g, id) or waits(g, id, "fund") > 0 or not _pay(g, price(g, "fund", id), "out:shares" if is_shark(id) else "out:factions"):
		return false
	_wait(g, id, "fund")
	remember(g, id, "fund")
	if is_shark(id):
		_move(g, id, float(rules().shares.fund))
	else:
		_sway(g, id, float(rules().sway.fund))
	News.add(g, "rival", "you-funded", {"rival": id})
	return true


static func can_fund(g: Dictionary, id: String) -> bool:
	return not is_shark(id) or (parts(g, id) > 0 and power(g, id) > 0.0)


# ---------------------------------------------------------------- buying one up

## Everybody has a price. A business is sold in quarters: each brings its share
## of what the shark earns, and with all four the shark works for you.
const WHOLE := 4


static func parts(g: Dictionary, id: String) -> int:
	return int(g.get("rivals", {}).get("stake", {}).get(id, {}).get("n", 0))


static func owned(g: Dictionary, id: String) -> bool:
	return parts(g, id) >= WHOLE


## Whoever lends today and doesn't work for you.
static func others(g: Dictionary) -> Array:
	return alive(g).filter(func(id: String) -> bool: return not owned(g, id))


## What a whole business is worth: its loans, or more when your own house has
## grown past it. What rivals pay you doesn't count there, or every rival you
## own would make all of them worth more.
static func worth(g: Dictionary, id: String) -> float:
	var n: Dictionary = rules().shares
	return maxf(size(g, id) * float(n.size), _own_year(g) * float(n.year) * power(g, id))


static func _own_year(g: Dictionary) -> float:
	var got: Array = of(g).got
	return maxf(maxf(float(g.last_year) - float(got[1]), float(g.year_earned) - float(got[0])), 100.0)


## What your quarters of everybody are worth together.
static func shares(g: Dictionary) -> float:
	var sum := 0.0
	for id: String in g.get("rivals", {}).get("stake", {}):
		sum += worth(g, id) * parts(g, id) / WHOLE
	return sum


## What your quarters of one bring in a month.
static func share(g: Dictionary, id: String, n := -1) -> float:
	return worth(g, id) * (parts(g, id) if n < 0 else n) / WHOLE / (float(rules().shares.years) * 12.0)


## What `n` quarters cost. A friend asks less, and everybody asks more once you
## own a few of them.
static func part_price(g: Dictionary, id: String, n := 1) -> float:
	var r: Dictionary = rules().shares
	var mine := alive(g).filter(func(o: String) -> bool: return owned(g, o)).size()
	return roundf(worth(g, id) / WHOLE * n * float(r.stance.get(stance(g, id), 1.0)) * pow(float(r.each), mine))


static func buy_parts(g: Dictionary, id: String, n := 1) -> bool:
	n = mini(n, WHOLE - parts(g, id))
	var cost := part_price(g, id, n)
	if n <= 0 or power(g, id) <= 0.0 or not _pay(g, cost, "out:shares"):
		return false
	var s: Dictionary = of(g).stake.get_or_add(id, {"n": 0, "paid": 0.0})
	s.n = int(s.n) + n
	s.paid = float(s.paid) + cost
	remember(g, id, "partner")
	if owned(g, id):
		of(g).truce.erase(id)
		for town: String in of(g).trouble.keys():
			if of(g).trouble[town].from == id:
				of(g).trouble.erase(town)
		_heard(g, id)
		remember(g, "*", "buyer")
		g.stats.rivals_bought = int(g.stats.get("rivals_bought", 0)) + 1
		News.add(g, "good", "rival-yours", {"rival": id, "town": shark(id).home})
		_bent()
	else:
		News.add(g, "rival", "rival-part", {"rival": id, "n": int(s.n)})
	return true


static func _shares_pay(g: Dictionary) -> void:
	for id: String in of(g).stake:
		var pays := share(g, id)
		if pays > 0.0:
			var home := Vraki.town(shark(id).home)
			of(g).got[0] = float(of(g).got[0]) + pays
			Ledger.add(g, "in:shares", pays)
			Forway.earn(g, pays, str(home.region), float(home.tax))


## The offices you'd get by closing one of yours.
static func free_offices(g: Dictionary, id: String) -> Array:
	return towns(g, id).filter(func(t: String) -> bool: return Lending.can_open(g, t) == "")


## What those offices cost: a part of the usual price, because the door, the desk
## and the queue are there already.
static func close_price(g: Dictionary, id: String) -> float:
	var n: Dictionary = rules().shares
	var sum := 0.0
	for t: String in free_offices(g, id):
		sum += minf(Lending.open_cost(g, t) * float(n.offices), Choices.year_worth(g) * float(n.offices_most))
	return roundf(sum)


## Closes a shark you own: every office of theirs in a town where you have none
## is yours now.
static func close(g: Dictionary, id: String) -> bool:
	if not owned(g, id):
		return false
	var free := free_offices(g, id)
	if not _pay(g, close_price(g, id), "out:offices"):
		return false
	_hand_over(g, id, free)
	return true


static func _hand_over(g: Dictionary, id: String, free: Array) -> void:
	_out(g, id, "bought", false)
	for t: String in free:
		Lending.new_office(g, t)
	if free.is_empty():
		News.add(g, "good", "rival-bought-out", {"rival": id})
	else:
		News.add(g, "good", "rival-hands-over", {"rival": id, "town": free[0], "n": free.size()})


## Their own time is over. A business that's all yours leaves you the office
## nearest its home, and a part is paid back, less than it cost.
static func _time_up(g: Dictionary, id: String, was: float) -> void:
	if owned(g, id):
		_hand_over(g, id, _reach(id, clampf(was + float(of(g).moved.get(id, 0.0)), 1.0, 3.0)).filter(func(t: String) -> bool: return Lending.can_open(g, t) == "").slice(0, 1))
	elif parts(g, id) > 0:
		var back := roundf(float(of(g).stake[id].paid) * float(rules().shares.back))
		of(g).stake.erase(id)
		g.money = float(g.money) + back
		Ledger.add(g, "in:shares", back)
		News.add(g, "good", "rival-pays-parts", {"rival": id, "money": back})


## The first day of the year they stop by themselves, or 0 when they're still
## there at the end.
static func stops(id: String) -> int:
	var least := float(rules().power.here)
	var last: Array = shark(id).years[-1]
	if float(last[1]) >= least:
		return 0
	var y := int(last[0])
	while y > 0 and course(id, y - 1) < least:
		y -= 1
	return VrakiDate.start_of(y)


# ---------------------------------------------------------------- the steward

## Every ten days: whoever sits in an office is paid to go, when that's cheap.
static func steward(g: Dictionary) -> void:
	for town: String in of(g).trouble.keys():
		if price(g, "pay_off") < Lending.free_money(g) * 0.1:
			pay_off(g, town)
