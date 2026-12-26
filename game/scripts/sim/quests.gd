class_name Quests
extends RefCounted
## Whoever disappears with a debt, and the quests you post to find them:
## adventurers who didn't come back, and ordinary borrowers who ran away with
## a new face (Lore: the nari gel Fake Skin). Kept in `g.adv.gone`:
##   kind   "adv" or "shop"
##   seen   the town they were last seen in, `day` the day they were missed
##   h      "dead" or "ran": the truth, which no screen tells until it's found
##          out. `at` is the town a runaway hides in
##   s      missing, hunt (somebody is looking), found, body
##   tried  Forway's own party looked for a body and found none
##   lost   Presumed Soul Dead (Lore)
##   q      who is looking: who, region, rank, post, s (wait, go, back), since,
##          to, and ok when they bring somebody back


static func rules() -> Dictionary:
	return Adventurers.rules()


static func gone(g: Dictionary) -> Array:
	return Adventurers.of(g).gone


# ---------------------------------------------------------------- somebody is missing

## An adventurer's deadline passed, and nobody has heard from them.
static func missing(g: Dictionary, e: Dictionary) -> void:
	var today := int(g.day)
	var m := {"n": e.n, "kind": "adv", "town": e.town, "region": e.region, "who": e.who, "rank": e.rank, "p": e.p, "o": Adventurers.owed(e, today), "t": e.t, "seen": e.to, "day": today, "h": e.h, "s": "missing", "due": today + int(rules().search.days)}
	if e.h == "ran":
		m.at = _hides(g, e.to, int(e.n))
	gone(g).append(m)
	Ledger.add(g, "n:vanished", 1)
	News.add(g, "bad", "adv-missing", {"who": badge(g, m), "town": m.seen, "money": m.o})


## A borrower ran away with what they owe (Lending._late). Their loan is
## already written off, so what they still bring is a bonus.
static func vanished(g: Dictionary, town: String, s: Dictionary) -> void:
	if not s.has("who"):
		return
	var a := Adventurers.of(g)
	a.n = int(a.n) + 1
	var today := int(g.day)
	var owes := Lending.owed(s, today) * (1.0 - float(s.k))
	a.gone.append({"n": a.n, "kind": "shop", "town": town, "region": People.region_of(town), "who": Borrowers.who(s), "p": 0.0, "o": owes, "t": s.t, "seen": town, "day": today, "h": "ran", "at": _hides(g, town, int(a.n)), "s": "missing", "due": today + int(rules().shops.days)})
	Adventurers._wake(g, today + int(rules().shops.days))
	# Only the last few, and never one somebody is looking for.
	var shops: Array = a.gone.filter(func(m: Dictionary) -> bool: return m.kind == "shop" and m.s == "missing")
	for m: Dictionary in shops.slice(0, maxi(0, shops.size() - int(rules().shops.keeps))):
		a.gone.erase(m)


## Another town, not too far, where nobody knows them.
static func _hides(g: Dictionary, from: String, n: int) -> String:
	var near: Array = Vraki.towns().values().filter(func(t: Dictionary) -> bool: return t.id != from and float(t.pop) > 0.0)
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vraki.km(from, a.id) < Vraki.km(from, b.id))
	return near[1 + int(Adventurers.dice(g, "hides", n) * 9)].id


static func badge(g: Dictionary, m: Dictionary) -> String:
	var all := People.of(m.region) if int(m.who) >= 0 else null
	# i18n: Somebody whose name nobody knows, instead of a name
	return all.badge(int(m.who), VrakiDate.year(int(g.day))) if all != null else Words.say("Somebody")


# ---------------------------------------------------------------- a quest to find them

static func posts() -> Array:
	return rules().posts if not Adventurers.lore().is_empty() else []


## The notice of a post, from the Atlas: its name and what it costs.
static func notice(post: Dictionary) -> Dictionary:
	for n: Dictionary in Adventurers.lore().get("notices", []):
		if n.id == post.notice:
			return n
	return {"id": post.notice, "name": "", "costs": 0}


## Paid only to whoever brings somebody back.
static func reward(m: Dictionary, post: Dictionary) -> float:
	return roundf(float(m.o) * float(post.reward))


static func chance(g: Dictionary, m: Dictionary, post: Dictionary) -> float:
	return maxf(0.05, float(post.chance) - float(rules().fades) * (int(g.day) - int(m.day)) / 30.0)


static func post(g: Dictionary, n: int, i: int) -> bool:
	var m := Adventurers.find(gone(g), n)
	if m.is_empty() or m.s != "missing" or i >= posts().size():
		return false
	var p: Dictionary = posts()[i]
	if not Lending._spend(g, float(notice(p).costs), "out:quests"):
		return false
	m.s = "hunt"
	m.wait = m.due   # what Forway does goes on where it was, if they aren't found
	m.q = {"who": -1, "region": m.region, "rank": p.rank, "post": i, "s": "wait", "since": g.day}
	m.due = int(g.day) + int(p.takes)
	Adventurers._wake(g, int(m.due))
	g.stats.quests = int(g.stats.get("quests", 0)) + 1
	return true


## Nobody looks any more, and the loan is lost.
static func give_up(g: Dictionary, n: int) -> void:
	var m := Adventurers.find(gone(g), n)
	if not m.is_empty() and m.s == "missing":
		_close(g, m)


static func _close(g: Dictionary, m: Dictionary) -> void:
	Adventurers.lose(g, m)
	gone(g).erase(m)


# ---------------------------------------------------------------- time

static func day(g: Dictionary) -> void:
	for m: Dictionary in gone(g).duplicate():
		if int(g.day) >= int(m.due):
			_due(g, m)


static func _due(g: Dictionary, m: Dictionary) -> void:
	var today := int(g.day)
	var search: Dictionary = rules().search
	match str(m.s):
		"missing":
			if m.kind == "shop":
				_close(g, m)
			elif not m.get("tried", false):
				m.tried = true
				m.due = int(m.day) + int(search.soul_dead)
				if m.h == "dead" and Adventurers.dice(g, "search", int(m.n)) < float(search.finds):
					_body(g, m)
			elif not m.get("lost", false):
				m.lost = true
				m.due = int(m.day) + int(search.cold)
				Ledger.add(g, "n:soul-dead", 1)
				News.add(g, "bad", "adv-soul-dead", {"who": badge(g, m)})
			else:
				_close(g, m)
		"hunt":
			_hunt(g, m)
		"found":
			decide(g, int(m.n), "pay")
		"body":
			decide(g, int(m.n), "forway")


static func _body(g: Dictionary, m: Dictionary) -> void:
	m.s = "body"
	m.due = int(g.day) + int(rules().found.days)
	News.add(g, "family", "adv-body", {"who": badge(g, m), "town": m.seen})


static func _hunt(g: Dictionary, m: Dictionary) -> void:
	var q: Dictionary = m.q
	var p: Dictionary = posts()[int(q.post)] if int(q.post) < posts().size() else {}
	var today := int(g.day)
	match str(q.s):
		"wait":
			q.who = Adventurers.somebody(g, m.town, Adventurers._tier(q.rank), 9, "hunter")
			if int(q.who) < 0:
				q.who = Adventurers.somebody(g, m.town, 0, 9, "hunter")
			q.ok = not p.is_empty() and Adventurers.dice(g, "finds", int(m.n)) < chance(g, m, p)
			q.to = m.at if q.ok and m.h == "ran" else m.seen
			if q.to == m.town:   # a borrower who ran is asked about at home first
				q.to = m.at
			q.s = "go"
			q.since = today
			m.due = today + maxi(1, Roads.days(m.town, q.to)) + 2
		"go":
			q.s = "back"
			q.since = today
			m.due = today + maxi(1, Roads.days(m.town, q.to))
		"back":
			m.erase("q")
			m.due = maxi(int(m.wait), today + 1)
			m.erase("wait")
			m.s = "missing"
			if not q.ok:
				News.add(g, "bad", "hunt-empty", {"who": badge(g, m)})
				return
			var pays := minf(reward(m, p), maxf(0.0, float(g.money)))
			g.money = float(g.money) - pays
			Ledger.add(g, "out:quests", pays)
			Ledger.add(g, "n:found", 1)
			g.stats.found = int(g.stats.get("found", 0)) + 1
			if m.h == "dead":
				if m.get("lost", false):   # too late for a revival
					News.add(g, "bad", "adv-grave", {"who": badge(g, m), "town": m.seen})
					_close(g, m)
				else:
					_body(g, m)
				return
			m.s = "found"
			m.hid = q.to
			m.due = today + int(rules().found.days)
			News.add(g, "good", "found", {"who": badge(g, m), "town": q.to})


## Where whoever is looking for somebody is, on the map.
static func hunter_spot(m: Dictionary, day_: float) -> Vector2:
	var q: Dictionary = m.q
	if q.s == "wait":
		return Roads._point(m.town)
	var points: PackedVector2Array = Roads.way(m.town, q.to).points
	var gone_ := day_ - float(q.since)
	return Adventurers.along(points, gone_ if q.s == "go" else points.size() - 1.0 - gone_)


# ---------------------------------------------------------------- found

static func revival(m: Dictionary) -> float:
	return roundf(maxf(float(rules().revival.least), float(m.o) * float(rules().revival.share)))


## What a choice brings now.
static func worth(m: Dictionary, what: String) -> float:
	var f: Dictionary = rules().found
	match what:
		"pay":
			return float(m.o) * float(f.pay if m.kind == "adv" else f.shop_pays)
		"hand":
			return float(m.o) * float(f.forway)
	return 0.0


## Somebody was found alive: "pay", "forgive" or "hand" them to Forway. Or
## their body was: "revive" them at your cost, or let "forway" do it.
static func decide(g: Dictionary, n: int, what: String) -> bool:
	var m := Adventurers.find(gone(g), n)
	if m.is_empty() or not what in (["pay", "forgive", "hand"] if m.s == "found" else (["revive", "forway"] if m.s == "body" else [])):
		return false
	var region := str(Vraki.town(m.town).region)
	match what:
		"pay":
			Adventurers.pay(g, m, worth(m, what), "in:found")
			Forway.offend(g, region, 1.0)
		"forgive":
			Borrowers.remember(g, m.town, m, "forgiven")
			Forway.offend(g, region, -4.0)
			g.stats.forgiven = int(g.stats.get("forgiven", 0)) + 1
		"hand":
			Adventurers.pay(g, m, worth(m, what), "in:found")
			Borrowers.remember(g, m.town, m, "handed")
			Adventurers.of(g).handed[m.region] = int(g.day) + int(rules().runs.handed_years) * VrakiDate.YEAR
		"revive", "forway":
			if what == "revive" and not Lending._spend(g, revival(m), "out:revival"):
				return false
			_again(g, m, float(m.o) + revival(m) if what == "revive" else float(m.o) * 0.5)
			return true
	_close(g, m)
	return true


## Back among the living, with a debt and the next quest.
static func _again(g: Dictionary, m: Dictionary, owes: float) -> void:
	gone(g).erase(m)
	var e := {"n": m.n, "town": m.town, "region": m.region, "who": m.who, "rank": m.rank, "p": m.p, "t": m.t, "r": Lending.rate(m.t, m.town), "x": 0, "to": m.seen, "work": 1, "empty": false, "again": true}
	if float(e.p) > owes:
		Ledger.add(g, "lost:adventurers", float(e.p) - owes)
		e.p = owes
	Adventurers.of(g).out.append(e)
	Adventurers._rest(g, e, owes)


# ---------------------------------------------------------------- the steward

## The cheapest notice, and only when it's worth it.
static func steward(g: Dictionary) -> void:
	for m: Dictionary in gone(g).duplicate():
		match str(m.s):
			"missing":
				if posts().is_empty() or m.get("lost", false):
					continue
				var p: Dictionary = posts()[0]
				if worth(m, "pay") * chance(g, m, p) > (float(notice(p).costs) + reward(m, p)) * 2.0:
					post(g, int(m.n), 0)
			"found":
				decide(g, int(m.n), "pay")
			"body":
				if revival(m) > Lending.free_money(g) * 0.1 or not decide(g, int(m.n), "revive"):
					decide(g, int(m.n), "forway")
