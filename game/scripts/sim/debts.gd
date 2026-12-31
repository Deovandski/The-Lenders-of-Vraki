class_name Debts
extends RefCounted
## What the house itself borrows, so that it never sits there with nothing to lend (Deovandski, 2026-12-31: "We need to
## introduce a mechanic to allow borrowing from Forway, rivals."). Forway's loan is in forway.gd. This is the other
## door: a rival shark's, with the rules in data/rivals.json ("lends"). The two are each other's opposite: Forway asks
## for a part of every Pearl you earn and waits, a shark asks for nothing until the day, and then for all of it.
##
## `g.rivals.debt`, {} when nothing is owed:
##   who   the shark
##   got   what was borrowed, on day `from`
##   o     what was owed on day b; it grows by r a day until day d
##   d     the day it's due. `waits` days later they come for it
##   x     how many extra months were bought
##
## A house can always get out: every living shark lends, an enemy too, and when they come and there isn't enough, they
## leave with borrowers and the debt is over.


static func rules() -> Dictionary:
	return Rivals.rules().lends


static func now(g: Dictionary) -> Dictionary:
	return g.get("rivals", {}).get("debt", {})


# ---------------------------------------------------------------- nothing to lend

## Is there somebody to lend to, and not enough money for it, with nothing on its way back?
static func dry(g: Dictionary) -> bool:
	return Lending.lent_out(g) < 1.0 and short(g)


## Is somebody waiting for a loan the house has no money for?
static func short(g: Dictionary) -> bool:
	var free := Lending.free_money(g)
	for id: String in g.towns:
		if free < Lending.loan_size(g, id) and (g.towns[id].shops as Array).any(func(s: Dictionary) -> bool: return s.s == "idle"):
			return true
	return false


## One loan for every borrower the house has: what it takes to get going again.
static func round_of_loans(g: Dictionary) -> float:
	var sum := 0.0
	for id: String in g.towns:
		sum += Lending.loan_size(g, id) * (g.towns[id].shops as Array).filter(func(s: Dictionary) -> bool: return not s.s in ["shut", "rival"]).size()
	return sum


# ---------------------------------------------------------------- a shark's loan

static func owed(g: Dictionary) -> float:
	var d := now(g)
	if d.is_empty():
		return 0.0
	return float(d.o) * pow(1.0 + float(d.r), maxi(0, mini(int(g.day), int(d.d)) - int(d.b)))


## What a shark asks a day: its region's own rate, and a part of that for somebody it likes.
static func rate(g: Dictionary, who: String) -> float:
	return float(Db.data("regions").shark_rate[Rivals.region(who)]) * float(rules().rate[Rivals.stance(g, who)])


static func offer(g: Dictionary, who: String) -> float:
	return roundf(maxf(float(rules().least), round_of_loans(g) * float(rules().size[Rivals.stance(g, who)])))


## What goes back on the day, for what's borrowed today.
static func back(g: Dictionary, who: String) -> float:
	return roundf(offer(g, who) * pow(1.0 + rate(g, who), int(rules().days)))


static func can_borrow(g: Dictionary, who: String) -> bool:
	return now(g).is_empty() and Rivals.power(g, who) > 0.0 and not Rivals.owned(g, who)


## Who the house can ask: the sharks of its own regions first, then those from farther away, and the cheapest first.
static func lenders(g: Dictionary) -> Array:
	var out: Array = Rivals.others(g).map(func(id: String) -> Array: return [id, Forway.offices_in(g, Rivals.region(id)) > 0, rate(g, id)])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		if a[1] != b[1]:
			return a[1]
		return a[2] < b[2] if a[2] != b[2] else a[0] < b[0])
	return out.slice(0, int(rules().shown)).map(func(a: Array) -> String: return a[0])


static func borrow(g: Dictionary, who: String) -> bool:
	if not can_borrow(g, who):
		return false
	var got := offer(g, who)
	Rivals.of(g).debt = {"who": who, "got": got, "o": got, "r": rate(g, who), "b": int(g.day), "from": int(g.day), "d": int(g.day) + int(rules().days), "x": 0}
	g.money = float(g.money) + got
	Ledger.add(g, "in:borrowed-rival", got)
	News.add(g, "rival", "rival-lent", {"rival": who, "money": got, "back": owed_on_the_day(g)})
	return true


static func owed_on_the_day(g: Dictionary) -> float:
	var d := now(g)
	return 0.0 if d.is_empty() else float(d.o) * pow(1.0 + float(d.r), int(d.d) - int(d.b))


## The day they come, if it isn't paid before.
static func comes(g: Dictionary) -> int:
	return int(now(g).d) + int(rules().waits)


## By hand, all of it, whenever there's enough.
static func pay(g: Dictionary) -> bool:
	var all := owed(g)
	if now(g).is_empty() or float(g.money) < all:
		return false
	_paid(g, all)
	return true


static func _paid(g: Dictionary, all: float) -> void:
	var who: String = now(g).who
	g.money = float(g.money) - all
	Ledger.add(g, "out:rival-debt", all)
	Rivals.of(g).erase("debt")
	News.add(g, "good", "rival-repaid", {"rival": who, "money": all})
	# Once a year at most, or borrowing would be a way to make a friend.
	if Rivals.waits(g, who, "repaid") == 0:
		Rivals._wait(g, who, "repaid")
		Rivals.remember(g, who, "repaid")


## Another month, for the same price this house asks of others (Lore): a fifth of what is owed, then two fifths, and
## the rest goes on growing. Only once it's nearly due.
static func can_extend(g: Dictionary) -> bool:
	var d := now(g)
	return not d.is_empty() and int(d.x) < (Lending.eco().extension_share as Array).size() and int(g.day) >= int(d.d) - int(rules().waits)


static func extension_price(g: Dictionary) -> float:
	var share: Array = Lending.eco().extension_share
	return owed(g) * float(share[mini(int(now(g).x), share.size() - 1)])


static func extend(g: Dictionary) -> bool:
	if not can_extend(g) or float(g.money) < extension_price(g):
		return false
	var d := now(g)
	var price := extension_price(g)
	d.o = owed(g) - price
	d.b = int(g.day)
	d.d = int(g.day) + int(rules().days)
	d.x = int(d.x) + 1
	g.money = float(g.money) - price
	Ledger.add(g, "out:rival-debt", price)
	return true


# ---------------------------------------------------------------- the day they come

static func day(g: Dictionary) -> void:
	var d := now(g)
	if d.is_empty():
		return
	# Whoever is ruined, dead or works for you asks for nothing.
	if Rivals.power(g, str(d.who)) <= 0.0 or Rivals.owned(g, str(d.who)):
		Rivals.of(g).erase("debt")
		News.add(g, "good", "rival-debt-gone", {"rival": d.who})
	elif int(g.day) == int(d.d) and float(g.money) < owed(g):
		News.add(g, "bad", "rival-debt-due", {"rival": d.who, "money": owed(g), "days": int(rules().waits)})
	elif int(g.day) >= comes(g):
		_come(g)


static func _come(g: Dictionary) -> void:
	var all := owed(g)
	if float(g.money) >= all:
		_paid(g, all)
		return
	var who: String = now(g).who
	# They leave enough for one small loan: a house with nothing can't pay anybody.
	var got := maxf(0.0, float(g.money) - smallest_loan(g))
	g.money = float(g.money) - got
	Ledger.add(g, "out:rival-debt", got)
	var taken := _take_borrowers(g, who, all - got)
	Rivals.of(g).erase("debt")
	Rivals.remember(g, who, "unpaid")
	News.add(g, "bad", "rival-collected", {"rival": who, "money": got, "n": taken[0], "town": taken[1]})
	House.warn(g, "rival-collected", {"rival": who, "money": got, "n": taken[0]})


static func smallest_loan(g: Dictionary) -> float:
	var least := INF
	for id: String in g.towns:
		least = minf(least, Lending.loan_size(g, id))
	return 0.0 if least == INF else least


## Borrowers go with them for a year, never more than half of them. Those with the biggest loans first, in the town
## where the shark is, if the house is there too. [how many, the last town].
static func _take_borrowers(g: Dictionary, who: String, missing: float) -> Array:
	var mine: Array = []
	var here := Rivals.shared(g, who)
	for id: String in g.towns:
		for i in (g.towns[id].shops as Array).size():
			if g.towns[id].shops[i].s in ["idle", "out", "late", "ready"]:
				mine.append([id, i, Lending.loan_size(g, id) * (4.0 if id in here else 1.0)])
	mine.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2] if a[2] != b[2] else str(a[0]) + str(a[1]) < str(b[0]) + str(b[1]))
	var n := 0
	var town := "" if (g.towns as Dictionary).is_empty() else str(g.towns.keys()[0])
	for m: Array in mine.slice(0, mine.size() / 2):
		if missing <= 0.0:
			break
		town = m[0]
		var s: Dictionary = g.towns[town].shops[m[1]]
		missing -= maxf(Lending.loan_size(g, town), Lending.owed(s, int(g.day)))
		Ledger.add(g, "lost:rivals", float(s.get("p", 0.0)))
		Rivals.take_shop(g, town, m[1], int(rules().takes_days), who)
		n += 1
	return [n, town]
