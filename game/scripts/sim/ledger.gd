class_name Ledger
extends RefCounted
## The house's books: what came in, what went out and how things stood, over
## all 690 years. The stats screen draws its graphs from here, and nothing in
## the rules reads it.
##
##   Ledger.add(g, "in:shark", 120.0)      money that came in
##   Ledger.add(g, "out:gifts", 500.0)     money that went out (a positive number)
##   Ledger.add(g, "lost:raids", 80.0)     lent money that never comes back
##   Ledger.add(g, "n:late", 1)            something to count
##   Ledger.add(g, "r:sanbi", 90.0)        profit in a region
##
## Next to every line that changes `g.money` stands one of these: "in:" and
## "out:" together are all of it, and test_ledger.gd fails when a Pearl moves
## without a name. What the game does show of such money is "in:other" and
## "out:other". How a name looks on the screen is in data/ledger.json.
##
## What has a level instead of coming and going (how much is lent out, the ire
## in a region) is read by today(), once at the end of every month.
##
## It's kept three times over, each one coarser and longer, so a save stays
## small: the last 60 months, the last 90 years, and every five years since
## the first book. Every number is a whole one.

## How many days a row covers, and how many rows are kept (0: all of them).
const SCALES := {"month": [30, 60], "year": [VrakiDate.YEAR, 90], "five": [VrakiDate.YEAR * 5, 0]}
## Counts the game already keeps for the achievements: g.stats, and its name here.
const COUNTED := {"loans_paid": "n:paid", "extensions": "n:extended", "knocks": "n:knocks", "seized": "n:seized", "forgiven": "n:forgiven", "fled": "n:fled", "raids": "n:raids", "bled": "n:closed", "gifts": "n:gifts", "favours": "n:favours", "scandals": "n:scandals", "robbed": "n:robbed"}


static func new_books(g: Dictionary) -> Dictionary:
	var l := {"since": int(g.day), "sum": {}, "heads": [], "counted": {}, "money": float(g.money), "lent": Lending.lent_out(g)}
	for scale: String in SCALES:
		l.sum[scale] = {}
		l[scale] = {"day": []}
	for stat: String in COUNTED:
		l.counted[stat] = int(g.stats.get(stat, 0))
	l.head = _head(g)
	return l


## A house from before there were books starts them today.
static func of(g: Dictionary) -> Dictionary:
	if not g.has("ledger"):
		g.ledger = new_books(g)
	return g.ledger


static func add(g: Dictionary, name: String, amount: float) -> void:
	if amount == 0.0:
		return
	var sum: Dictionary = of(g).sum
	for scale: String in sum:
		var s: Dictionary = sum[scale]
		s[name] = float(s.get(name, 0.0)) + amount


## Money that may have gone either way: `before` is what there was.
static func moved(g: Dictionary, name: String, before: float) -> void:
	moved_by(g, name, float(g.money) - before)


static func moved_by(g: Dictionary, name: String, by: float) -> void:
	add(g, ("in:" if by > 0.0 else "out:") + name, absf(by))


# ---------------------------------------------------------------- how things stand

## Everything the house has, less what it owes: the balls in the chest and with
## Forway, what
## borrowers still have of them, what Forway owes back, and the quarters it owns
## of its rivals.
static func worth(g: Dictionary) -> float:
	return Vault.all(g) + Lending.lent_out(g) + float(g.forway.owes) + Rivals.shares(g) + Market.stock(g) - float(g.forway.loan) - float(g.forway.arrears) - Forway.due(g) - Debts.owed(g)


## Every level there is, today.
static func today(g: Dictionary) -> Dictionary:
	var out := 0.0
	var late := 0.0
	var loans := 0
	var late_loans := 0
	var borrowers := 0
	var strain := 0.0
	var trust := 0.0
	for t: Dictionary in g.towns.values():
		borrowers += (t.shops as Array).size()
		strain += float(t.strain)
		trust += float(t.loyalty)
		for s: Dictionary in t.shops:
			var p := float(s.get("p", 0.0))
			if s.s in ["out", "late", "ready"]:
				loans += 1
				out += p
				if s.s == "late":
					late_loans += 1
					late += p
	var towns := maxf(1.0, (g.towns as Dictionary).size())
	var now := {
		"money": float(g.money), "stash": Vault.stored(g), "lent": out, "worth": worth(g), "late": late,
		"debt": float(g.forway.loan) + float(g.forway.arrears), "debt-rival": Debts.owed(g), "owed": float(g.forway.owes), "shares": Rivals.shares(g), "bill": Forway.due(g),
		"loans": loans, "late-loans": late_loans, "borrowers": borrowers, "offices": (g.towns as Dictionary).size(),
		"strain": strain / towns, "trust": trust / towns * 100.0, "standing": float(g.standing), "renown": float(g.renown) * 100.0,
		"head": int(g.generation), "goods": Market.stock(g), "grants": Grants.lent_out(g),
	}
	for r: Dictionary in Vraki.regions():
		now["ire:" + str(r.id)] = Forway.ire(g, r.id)
	for court: String in Influence.COURTS:
		now["influence:" + court] = Influence.of(g, court)
	for id: String in Rivals.alive(g):
		now["rival:" + id] = Rivals.size(g, id)
	return now


# ---------------------------------------------------------------- time

## At the end of every day: closes the months, years and councils that are over.
static func day(g: Dictionary) -> void:
	var on := int(g.day)
	var over: Array = SCALES.keys().filter(func(s: String) -> bool: return on % int(SCALES[s][0]) == 0)
	if over.is_empty():
		return
	settle(g)
	var levels := today(g)
	for scale: String in over:
		_close(g.ledger, scale, on, levels)


## Counts what's counted elsewhere, and gives money that moved without a name
## one.
static func settle(g: Dictionary) -> void:
	var l := of(g)
	for stat: String in COUNTED:
		var n := int(g.stats.get(stat, 0))
		add(g, COUNTED[stat], n - int(l.counted.get(stat, 0)))
		l.counted[stat] = n
	# Since the last time: what there should be, and what there is.
	var names: Dictionary = l.sum.month
	var held := float(l.money)
	var lent := float(l.lent)
	var done: Dictionary = l.get("done", {})
	for name: String in names:
		var by := float(names[name]) - float(done.get(name, 0.0))
		if name.begins_with("in:"):
			held += by
		elif name.begins_with("out:"):
			held -= by
		if name == "out:lent":
			lent += by
		elif name == "in:paid-back" or name.begins_with("lost:"):
			lent -= by
	var out := Lending.lent_out(g)
	var small := 0.5 + absf(held) * 1e-6
	if absf(float(g.money) - held) > small:
		add(g, "in:other" if float(g.money) > held else "out:other", absf(float(g.money) - held))
	if lent - out > 0.5 + lent * 1e-6:
		add(g, "lost:other", lent - out)
	l.money = float(g.money)
	l.lent = out
	l.done = (l.sum.month as Dictionary).duplicate()


static func _close(l: Dictionary, scale: String, on: int, levels: Dictionary) -> void:
	var rows: Dictionary = l[scale]
	var sum: Dictionary = l.sum[scale]
	var before := (rows.day as Array).size()
	rows.day.append(on)
	for from: Dictionary in [sum, levels]:
		for name: String in from:
			# A name that is new has nothing for the rows before it.
			if not rows.has(name):
				rows[name] = []
				(rows[name] as Array).resize(before)
				(rows[name] as Array).fill(0)
			rows[name].append(roundi(float(from[name])))
	var keep := int(SCALES[scale][1])
	for name: String in rows:
		if (rows[name] as Array).size() <= before:
			rows[name].append(0)
		while keep > 0 and (rows[name] as Array).size() > keep:
			(rows[name] as Array).pop_front()
	l.sum[scale] = {}
	if scale == "month":
		l.done = {}


## What each town earned last year, for the list of towns.
static func new_year(g: Dictionary) -> void:
	for t: Dictionary in g.towns.values():
		t.year = roundf(float(t.get("earned", 0.0)) - float(t.get("then", 0.0)))
		t.then = float(t.get("earned", 0.0))


# ---------------------------------------------------------------- the heads of the family

static func _head(g: Dictionary) -> Dictionary:
	return {"n": int(g.generation), "backer": str(g.backer), "from": int(g.day), "lifetime": float(g.lifetime)}


## The head that is leaving gets a line of their own. Before anything is
## handed over.
static func head_leaves(g: Dictionary) -> void:
	var l := of(g)
	l.heads.append(head_now(g))


static func head_arrives(g: Dictionary) -> void:
	of(g).head = _head(g)


## The head in the chair, as they'd be written down today.
static func head_now(g: Dictionary) -> Dictionary:
	var h: Dictionary = of(g).head
	return {"n": h.n, "backer": h.backer, "from": h.from, "to": int(g.day), "earned": roundf(float(g.lifetime) - float(h.lifetime)), "worth": roundf(worth(g)), "standing": roundi(float(g.standing)), "offices": (g.towns as Dictionary).size()}


# ---------------------------------------------------------------- reading it

## The rows for a span: "5y" (by month), "60y" (by year) or "all" (by five
## years, or finer while the house is young). {"scale", "day": [...], "n",
## "open": how much of the running row has passed, 0 to 1}. The last row is
## today's: the levels as they are, and what came and went so far.
static func rows(g: Dictionary, span: String) -> Dictionary:
	settle(g)
	var l: Dictionary = g.ledger
	var age := int(g.day) - int(l.since)
	var scale := "month"
	if span == "60y" or (span == "all" and age <= 90 * VrakiDate.YEAR):
		scale = "year"
	elif span == "all":
		scale = "five"
	if span != "5y" and age <= 60 * 30:
		scale = "month"
	var skip := maxi(0, (l[scale].day as Array).size() - 60) if span == "60y" else 0
	var out := {}
	for name: String in l[scale]:
		out[name] = (l[scale][name] as Array).slice(skip)
	var n := (out.day as Array).size()
	var every := int(SCALES[scale][0])
	var part := fposmod(float(int(g.day)), every) / every
	if part > 0.0 or n == 0 or not (l.sum[scale] as Dictionary).is_empty():
		out.day.append(int(g.day))
		for from: Dictionary in [l.sum[scale], today(g)]:
			for name: String in from:
				if not out.has(name):
					out[name] = []
					(out[name] as Array).resize(n)
					(out[name] as Array).fill(0)
				if (out[name] as Array).size() == n:
					out[name].append(float(from[name]))
		n += 1
		for name: String in out:
			if (out[name] as Array).size() < n:
				out[name].append(0.0)
	return {"scale": scale, "n": n, "open": part, "rows": out, "day": out.day}


## One name's numbers, zeros when there's nothing under it.
static func line(r: Dictionary, name: String) -> Array:
	if r.rows.has(name):
		return r.rows[name]
	var none: Array = []
	none.resize(int(r.n))
	none.fill(0.0)
	return none


## Several names added up, row by row.
static func sum(r: Dictionary, names: Array) -> Array:
	var out := line(r, "").duplicate()
	for name: String in names:
		var add_ := line(r, name)
		for i in out.size():
			out[i] = float(out[i]) + float(add_[i])
	return out


static func total(values: Array) -> float:
	var t := 0.0
	for v: Variant in values:
		t += float(v)
	return t


## The names that belong to a group of data/ledger.json, in its order.
static func names(group: String) -> Array:
	var all: Dictionary = Db.data("ledger").names
	return all.keys().filter(func(name: String) -> bool: return all[name].get("group", "") == group)


## What the rows have under a start such as "in:", named or not.
static func starting(r: Dictionary, start: String) -> Array:
	return (r.rows as Dictionary).keys().filter(func(name: String) -> bool: return name.begins_with(start))
