class_name Lending
extends RefCounted
## Loans, shop by shop. A town in the game's state (`g.towns[id]`) has a
## level, terms, a clerk or not, strain, loyalty and its shops. A shop is one
## borrower:
##   s  idle, out (lent), ready (money on the counter), late, shut, rival
##   t  the terms it was lent on, r the rate a day
##   p  what of the loan itself hasn't come back yet
##   o  what was owed on day b; it grows from there
##   d  the day something happens next
##   x  extensions so far, k knocks, l the day it went late, f can't pay more
##   w  whose it is, while a rival has it
## and who, till and kin: the person behind the counter (borrowers.gd). They
## stay when the state changes, so a shop is never written as a bare
## Dictionary: use idle(), shut() and lend().

const TERMS := ["fair", "neutral", "shark"]
const NEVER := 99999999


static func eco() -> Dictionary:
	return Db.data("economy")


# ---------------------------------------------------------------- numbers

## The same dice for the same game: kept in the save.
static func roll(g: Dictionary) -> float:
	g.rng = (int(g.rng) * 1103515245 + 12345) & 0x7fffffff
	return float(int(g.rng) >> 8) / 8388608.0


static func rate(terms: String, id: String) -> float:
	return float(eco().terms[terms].rate) if terms != "shark" else float(Db.data("regions").shark_rate[Vraki.town(id).region])


static func terms_allowed(g: Dictionary) -> Array:
	return Mods.rules(g).get("terms", TERMS)


static func level_factor(level: int) -> float:
	var v := 1.0 + float(eco().office.per_level) * (level - 1)
	for at: float in eco().office.double_at:
		if level >= int(at):
			v *= 2.0
	return v


## A usual loan in a town, before the terms: the size profits are measured by.
static func unit(g: Dictionary, id: String) -> float:
	var level := int(g.towns[id].level)
	return float(Vraki.town(id).size) * level_factor(level) * young(id, level) * float(g.renown) * Mods.mult(g, "size", id)


## A young office lends less to each and has more borrowers for it: together they get what `as_if` of them would. So
## one that doesn't pay is no disaster (Deovandski, 2026-12-31: "start with lesser loans"). 1 once the town is full.
static func young(id: String, level: int) -> float:
	var o: Dictionary = eco().office
	return minf(float(Vraki.town(id).borrowers), float(o.as_if) + level - 1) / open_shops(id, level)


static func loan_size(g: Dictionary, id: String, terms := "") -> float:
	var t: Dictionary = g.towns[id]
	var loyal := 1.0 + float(t.loyalty) * float(eco().loyalty.size)
	return roundf(unit(g, id) * float(eco().terms[terms if terms != "" else t.terms].size) * loyal)


## What the next borrower gets. With nothing lent anywhere and too little for a loan, all there is: a house can always
## lend its last Pearls, so it never just sits there.
static func next_loan(g: Dictionary, id: String) -> float:
	var size := loan_size(g, id)
	var free := floorf(free_money(g))
	return free if free < size and lent_out(g) < 1.0 else size


static func open_shops(id: String, level: int) -> int:
	return mini(int(Vraki.town(id).borrowers), int(eco().office.first_borrowers) + level - 1)


## How many in a hundred pay on the day.
static func pays(g: Dictionary, id: String, terms: String) -> float:
	var t: Dictionary = g.towns[id]
	var miss := (1.0 - float(eco().terms[terms].pays)) * Mods.mult(g, "unpaid", id)
	if _other_side_angry(g, id):
		miss *= 3.0
	return clampf(1.0 - miss, 0.05, 1.0) * (1.0 - maxf(0.0, float(t.strain) - 10.0) / 80.0)


## What a shop owes today.
static func owed(s: Dictionary, day: int) -> float:
	if not s.s in ["out", "late", "ready"]:
		return 0.0
	if s.s == "ready":
		return float(s.o)
	var now := float(s.o) * pow(1.0 + float(s.r), maxi(0, day - int(s.b)))
	if s.s == "late":
		now = minf(now, float(s.o) * pow(1.0 + float(s.r), maxi(0, int(s.l) - int(s.b))) * float(eco().late.most))
	return now


## What everyone still has of the house's own money.
static func lent_out(g: Dictionary) -> float:
	var sum := 0.0
	for id: String in g.towns:
		for s: Dictionary in g.towns[id].shops:
			sum += float(s.get("p", 0.0))
	return sum + Adventurers.lent_out(g) + Grants.lent_out(g)


## Freeish's two groups: Soil lives in the middle, Blood on the outskirts
## (Kingdoms, "Blood & Soil"). Lend much more to one, and the other stops
## paying.
static func side(id: String) -> String:
	if not "freeish" in Vraki.town(id).regions:
		return ""
	return "soil" if Vraki.km(id, "freeish") < 420.0 else "blood"


static func _other_side_angry(g: Dictionary, id: String) -> bool:
	var most := float(Mods.rules(g).get("two_sides", 0.0))
	if most <= 0.0 or side(id) == "":
		return false
	var lent := sides(g)
	var all: float = lent.soil + lent.blood
	if lent.soil == 0.0 or lent.blood == 0.0:
		return false
	return absf(lent.soil - lent.blood) / all > most and lent[side(id)] < all / 2.0


static func sides(g: Dictionary) -> Dictionary:
	var lent := {"soil": 0.0, "blood": 0.0}
	for id: String in g.towns:
		if side(id) != "":
			lent[side(id)] += (g.towns[id].shops as Array).size()
	return lent


# ---------------------------------------------------------------- offices

static func new_office(g: Dictionary, id: String, level := 1) -> void:
	var allowed := terms_allowed(g)
	var terms := str(g.terms) if g.terms in allowed else str(allowed[0])
	g.towns[id] = {"level": level, "terms": terms, "clerk": false, "strain": 0.0, "loyalty": 0.0, "since": g.day, "shops": [], "next": int(g.day) + 1}
	fill(g, id)
	Mods.dirty()


## Gives a town as many shops as its office has borrowers.
static func fill(g: Dictionary, id: String) -> void:
	var t: Dictionary = g.towns[id]
	if (t.shops as Array).size() < open_shops(id, int(t.level)):
		while (t.shops as Array).size() < open_shops(id, int(t.level)):
			t.shops.append({"s": "idle", "d": g.day})
		Mods.dirty()
		Borrowers.look_all(g, id)
	t.next = int(g.day) + 1
	wake(g, int(t.next))


## A shop that isn't borrowing, with the same person in it.
static func idle(s: Dictionary, day: int) -> Dictionary:
	return Borrowers.stay(s, {"s": "idle", "d": day})


static func wake(g: Dictionary, day: int) -> void:
	g.next = mini(int(g.next), day)


## "" when an office can open there, or else why not, in words.
static func can_open(g: Dictionary, id: String) -> String:
	var t := Vraki.town(id)
	if g.towns.has(id):
		return Words.say("You have an office here.")
	if not t.lends:
		return Words.say("Nobody borrows here.")
	if id in Mods.rules(g).get("closed", []):
		return Words.say("They'd never borrow from anyone your backer knows.")
	if int(g.closed.get(id, 0)) > int(g.day):
		return Words.say("Forway's battalion is here for another {time}.", {"time": VrakiDate.span(int(g.closed[id]) - int(g.day))})
	return ""


static func open_cost(g: Dictionary, id: String) -> float:
	var o: Dictionary = eco().office
	var nearest := Mods.nearest_office(g, id)
	var far := 1.0 + (nearest / float(o.distance) if nearest < INF else 0.0)
	return roundf(float(o.open) * float(Vraki.town(id).size) / 40.0 * pow(float(o.open_growth), maxi(0, g.towns.size() - 1)) * far * Mods.mult(g, "open", id))


static func level_cost(g: Dictionary, id: String) -> float:
	var o: Dictionary = eco().office
	return roundf(float(o.cost) * float(Vraki.town(id).size) / 40.0 * pow(float(o.cost_growth), int(g.towns[id].level) - 1) * Mods.mult(g, "level", id))


static func clerk_cost(g: Dictionary, id: String) -> float:
	var o: Dictionary = eco().office
	return roundf(float(o.cost) * float(o.clerk) * float(Vraki.town(id).size) / 40.0 * Mods.mult(g, "clerk", id))


## Money in the house that isn't put aside for Forway. What's stored with Forway
## pays the bill too, so only the rest of the bill is kept back.
static func free_money(g: Dictionary) -> float:
	return maxf(0.0, float(g.money) - (maxf(0.0, Forway.due(g) - Vault.stored(g)) if g.forway.aside else 0.0))


## `what`: its name in the ledger.
static func _spend(g: Dictionary, cost: float, what := "out:other") -> bool:
	if free_money(g) < cost:
		return false
	g.money = float(g.money) - cost
	Ledger.add(g, what, cost)
	return true


static func open_office(g: Dictionary, id: String) -> bool:
	if can_open(g, id) != "" or not _spend(g, open_cost(g, id), "out:offices"):
		return false
	new_office(g, id)
	News.add(g, "office", "office-opened", {"town": id})
	return true


static func level_up(g: Dictionary, id: String) -> bool:
	var t: Dictionary = g.towns[id]
	if int(t.level) >= int(Vraki.town(id).levels) or not _spend(g, level_cost(g, id), "out:levels"):
		return false
	t.level = int(t.level) + 1
	fill(g, id)
	return true


static func hire_clerk(g: Dictionary, id: String) -> bool:
	var t: Dictionary = g.towns[id]
	if t.clerk or not _spend(g, clerk_cost(g, id), "out:clerks"):
		return false
	t.clerk = true
	collect_all(g, id, "clerk")
	fill(g, id)
	return true


static func set_terms(g: Dictionary, id: String, terms: String) -> bool:
	if not terms in terms_allowed(g):
		return false
	g.towns[id].terms = terms
	g.terms = terms
	fill(g, id)
	return true


## Closes an office. What's lent there is lost with it, and a city's steward
## has nothing left to run.
static func lose_office(g: Dictionary, id: String) -> void:
	for s: Dictionary in g.towns[id].shops:
		Ledger.add(g, "lost:offices", float(s.get("p", 0.0)))
	Grants.lose_town(g, id)
	g.towns.erase(id)
	Stewards.all_of(g).erase(id)
	Mods.dirty()


# ---------------------------------------------------------------- the loan

static func lend(g: Dictionary, id: String, i: int) -> bool:
	var t: Dictionary = g.towns[id]
	var s: Dictionary = t.shops[i]
	if s.s != "idle":
		return false
	var size := next_loan(g, id)
	if size < 1.0 or not _spend(g, size, "out:lent"):
		return false
	Ledger.add(g, "n:lent", 1)
	Borrowers.look(g, id, i)   # they may have died since the last one
	t.shops[i] = Borrowers.stay(s, {"s": "out", "t": t.terms, "r": rate(t.terms, id), "p": size, "o": size, "b": g.day, "d": int(g.day) + int(eco().loan_days), "x": 0, "k": 0.0})
	wake(g, int(t.shops[i].d))
	t.next = mini(int(t.next), int(t.shops[i].d))
	return true


## Lends to every shop that isn't borrowing. How many said yes.
static func lend_all(g: Dictionary, id: String) -> int:
	var n := 0
	for i in (g.towns[id].shops as Array).size():
		if lend(g, id, i):
			n += 1
	return n


## Money comes back. `how`: "door" (they brought it), "clerk", "steward" or
## "hand".
## What's left of the loan itself comes first, the rest is profit. `what`: its
## name in the ledger, or else the terms.
static func receive(g: Dictionary, id: String, s: Dictionary, amount: float, how: String, what := "") -> float:
	var t: Dictionary = g.towns[id]
	var back := minf(float(s.p), amount)
	s.p = float(s.p) - back
	g.money = float(g.money) + back
	Ledger.add(g, "in:paid-back", back)
	var raw := amount - back
	if raw <= 0.0:
		return 0.0
	Ledger.add(g, what if what != "" else "in:" + str(s.t), raw)
	var profit := _keeps(g, raw, 1.0 - clampf(Mods.add(g, "cut"), 0.0, 0.6), "backer")
	var boss := Stewards.of(g, id)
	if how == "clerk" and boss.is_empty():
		profit = _keeps(g, profit, 1.0 - float(eco().office.clerk_wage) * Mods.mult(g, "clerk"), "wages")
	if g.get("away", false):
		profit = _keeps(g, profit, float(eco().away) * Mods.mult(g, "away"), "away")
	if boss.is_empty():
		if g.steward.on:
			profit = _keeps(g, profit, float(eco().steward), "steward")
	elif how != "hand":   # what you do yourself, you keep
		profit = Stewards.hands_over(g, boss, profit)
	_weigh(g, id, str(s.t), raw / unit(g, id))
	var bank: Dictionary = Mods.rules(g).get("banks_until", {})
	if not bank.is_empty() and VrakiDate.year(int(g.day)) < int(bank.year) and Vraki.town(id).region == bank.region:
		g.banked = float(g.get("banked", 0.0)) + profit
		Ledger.add(g, "out:banked", profit)
		return 0.0
	Forway.earn(g, profit, str(Vraki.town(id).region), float(Vraki.town(id).tax) * Mods.mult(g, "bill", id))
	t.earned = float(t.get("earned", 0.0)) + profit
	Ledger.add(g, "r:" + str(Vraki.town(id).region), profit)
	return profit


## The part of a payment that reaches the house. The rest goes to `who`.
static func _keeps(g: Dictionary, amount: float, share: float, who: String) -> float:
	Ledger.moved_by(g, who, amount * (share - 1.0))
	return amount * share


## What a payment does to the town, the region and the family's name. `r` is
## the profit, in usual loans.
static func _weigh(g: Dictionary, id: String, terms: String, r: float) -> void:
	var t: Dictionary = g.towns[id]
	var n := float((t.shops as Array).size())
	var st: Dictionary = eco().strain
	if terms == "fair":
		t.loyalty = minf(float(eco().loyalty.most), float(t.loyalty) + float(eco().loyalty.per_loan) / n * Mods.mult(g, "loyal", id))
		t.strain = maxf(0.0, float(t.strain) - 0.3 / n)
	else:
		add_strain(g, id, maxf(0.0, r - float(st.free)) * float(st.gain))
		if terms == "shark":
			t.loyalty = maxf(0.0, float(t.loyalty) - float(eco().loyalty.loses) / n)
	Forway.offend(g, str(Vraki.town(id).region), (float(Db.data("forway").ire.fair) if terms == "fair" else maxf(0.0, r - float(Db.data("forway").ire.free)) * float(Db.data("forway").ire.gain)))
	# The name drifts toward the terms you lend on, over about ten years.
	g.standing = float(g.standing) + (float(eco().terms[terms].standing) - float(g.standing)) * float(eco().standing_drift) / maxf(1.0, Mods.borrowers(g))


static func add_strain(g: Dictionary, id: String, points: float) -> void:
	var t: Dictionary = g.towns[id]
	t.strain = maxf(0.0, float(t.strain) + points / float((t.shops as Array).size()) * (Mods.mult(g, "strain", id) if points > 0.0 else 1.0))


static func collect(g: Dictionary, id: String, i: int, how := "hand") -> float:
	var s: Dictionary = g.towns[id].shops[i]
	if s.s != "ready":
		return 0.0
	var got := receive(g, id, s, float(s.o), how)
	g.stats.loans_paid = int(g.stats.get("loans_paid", 0)) + 1
	g.towns[id].shops[i] = idle(s, int(g.day))
	lend(g, id, i)
	return got


static func collect_all(g: Dictionary, id: String, how := "hand") -> float:
	var got := 0.0
	for i in (g.towns[id].shops as Array).size():
		got += collect(g, id, i, how)
	return got


# ---------------------------------------------------------------- late loans

static func extensions_allowed(g: Dictionary, terms: String) -> int:
	if Mods.rules(g).get("no_extensions", false):
		return 0
	var n := int(eco().terms[terms].extensions)
	return n if n >= 0 else 999


static func extension_price(s: Dictionary, day: int) -> float:
	var share: Array = eco().extension_share
	return 0.0 if s.t == "fair" else owed(s, day) * float(share[mini(int(s.x), share.size() - 1)])


static func can_extend(g: Dictionary, s: Dictionary) -> bool:
	return s.s == "late" and not s.get("f", false) and int(s.x) < extensions_allowed(g, str(s.t))


## Sells another month: a part of what's owed now, and the rest keeps growing
## (Lore: a fifth, two fifths, three fifths, four fifths). False when they
## can't pay for it.
static func extend(g: Dictionary, id: String, i: int, how := "hand") -> bool:
	var s: Dictionary = g.towns[id].shops[i]
	if not can_extend(g, s):
		return false
	var chances: Array = eco().extension_chance
	var chance := 1.0 if s.t == "fair" else float(chances[mini(int(s.x), chances.size() - 1)]) + (0.1 if how == "hand" else 0.0)
	if roll(g) > chance:
		s.f = true
		return false
	grant(g, id, i, how)
	return true


## The extra month itself, once they've said yes.
static func grant(g: Dictionary, id: String, i: int, how := "hand") -> void:
	var s: Dictionary = g.towns[id].shops[i]
	var now := owed(s, int(g.day))
	var price := extension_price(s, int(g.day))
	s.x = int(s.x) + 1
	s.o = now - price
	s.b = g.day
	s.s = "out"
	s.k = 0.0
	s.d = int(g.day) + int(eco().loan_days)
	if s.t == "fair":
		s.r = 0.0   # a fair lender's extra month is free
	else:
		receive(g, id, s, price, how, "in:extensions")
		Forway.offend(g, str(Vraki.town(id).region), float(Db.data("forway").ire.extension) * int(s.x))
		g.stats.extensions = int(g.stats.get("extensions", 0)) + 1
		g.extended = int(g.get("extended", 0)) + 1
		g.stats.longest_extension = maxi(int(g.stats.get("longest_extension", 0)), int(s.x))
	wake(g, int(s.d))
	g.towns[id].next = mini(int(g.towns[id].next), int(s.d))


## One knock on a late borrower's door: some of the debt comes out.
static func knock(g: Dictionary, id: String, i: int) -> float:
	var s: Dictionary = g.towns[id].shops[i]
	if s.s != "late" or Mods.rules(g).get("no_knocking", false):
		return 0.0
	var late: Dictionary = eco().late
	var share := minf(1.0 - float(s.k), float(late.knock) + Mods.add(g, "knock"))
	s.k = float(s.k) + share
	var got := owed(s, int(g.day)) * share * float(late.hand_bonus) * Mods.mult(g, "hand", id)
	receive(g, id, s, got, "hand", "in:knocks")
	Forway.offend(g, str(Vraki.town(id).region), float(late.knock_ire))
	g.stats.knocks = int(g.stats.get("knocks", 0)) + 1
	_threatened(g)
	if float(s.k) >= 0.999:
		g.stats.loans_paid = int(g.stats.get("loans_paid", 0)) + 1
		g.towns[id].shops[i] = idle(s, int(g.day))
		lend(g, id, i)
	return got


## Takes the shop for the debt. Belongings count at half their worth (Lore).
static func seize(g: Dictionary, id: String, i: int, how := "hand") -> float:
	var s: Dictionary = g.towns[id].shops[i]
	if s.s != "late" or Mods.rules(g).get("no_seizing", false):
		return 0.0
	var late: Dictionary = eco().late
	var got := owed(s, int(g.day)) * (1.0 - float(s.k)) * minf(1.2, float(eco().seize_share) + Mods.add(g, "seize"))
	receive(g, id, s, got, how, "in:seized")
	Ledger.add(g, "lost:seized", float(s.p))
	Forway.offend(g, str(Vraki.town(id).region), float(late.seize_ire) * Mods.mult(g, "seize_ire"))
	add_strain(g, id, float(late.seize_strain))
	g.stats.seized = int(g.stats.get("seized", 0)) + 1
	_threatened(g)
	Borrowers.remember(g, id, s, "seized")
	shut(g, id, i, int(late.shut_days))
	return got


## `how`: "hand", "clerk", or "all" when one answer forgives everybody at once.
static func forgive(g: Dictionary, id: String, i: int, how := "hand") -> void:
	var s: Dictionary = g.towns[id].shops[i]
	if s.s != "late":
		return
	Ledger.add(g, "lost:forgiven", float(s.p))
	if how != "clerk":   # a clerk forgives by the rules, and nobody tells their children
		Borrowers.remember(g, id, s, "forgiven", how == "hand")
	g.towns[id].shops[i] = idle(s, int(g.day))
	Forway.offend(g, str(Vraki.town(id).region), -2.0)
	add_strain(g, id, -2.0)
	g.towns[id].loyalty = minf(1.0, float(g.towns[id].loyalty) + 0.02)
	g.standing = clampf(float(g.standing) + 2.0 / maxf(1.0, Mods.borrowers(g)), -100.0, 100.0)
	g.stats.forgiven = int(g.stats.get("forgiven", 0)) + 1


## The PPs look out for families: one threat and they turn on the house.
static func _threatened(g: Dictionary) -> void:
	if Mods.rules(g).get("angry_after", "") == "threat" and not g.get("angry", false):
		g.angry = true
		Mods.dirty()
		News.add(g, "bad", "threatened")


static func shut(g: Dictionary, id: String, i: int, days: int, state := "shut") -> void:
	var s: Dictionary = g.towns[id].shops[i]
	var next := {"s": state, "d": int(g.day) + days}
	g.towns[id].shops[i] = Borrowers.leave(g, id, s, next) if state == "shut" else Borrowers.stay(s, next)


# ---------------------------------------------------------------- time

## Everything due in a town today.
static func run(g: Dictionary, id: String) -> void:
	var t: Dictionary = g.towns[id]
	var day := int(g.day)
	var next := NEVER
	for i in (t.shops as Array).size():
		var s: Dictionary = t.shops[i]
		if int(s.d) <= day:
			_due(g, id, i, s)
			s = t.shops[i]
		if s.s != "ready":
			next = mini(next, maxi(int(s.d), day + 1))
	t.next = next


## Is there a clerk, or a steward who does a clerk's work?
static func minded(g: Dictionary, id: String) -> bool:
	return g.towns[id].clerk or not Stewards.of(g, id).is_empty()


## Does somebody deal with this loan when you don't?
static func by_itself(g: Dictionary, terms: String) -> bool:
	return bool(eco().terms[terms].by_itself) or bool(Mods.rules(g).get("all_by_itself", false))


static func _due(g: Dictionary, id: String, i: int, s: Dictionary) -> void:
	var t: Dictionary = g.towns[id]
	var day := int(g.day)
	match str(s.s):
		"idle":
			Borrowers.look(g, id, i)
			if not ((minded(g, id) or by_itself(g, t.terms)) and lend(g, id, i)):
				s.d = day + 3
		"shut", "rival":
			t.shops[i] = idle(s, day + 1)
			if s.has("left"):
				t.shops[i].left = s.left
			Borrowers.look(g, id, i)
		"out":
			if roll(g) < Borrowers.pays(pays(g, id, str(s.t)), s):
				s.o = owed(s, day)
				s.s = "ready"
				s.d = NEVER
				if by_itself(g, str(s.t)):
					collect(g, id, i, "door")
				elif minded(g, id):
					collect(g, id, i, "clerk")
			else:
				s.s = "late"
				Ledger.add(g, "n:late", 1)
				s.l = day
				s.d = day + (5 if minded(g, id) or by_itself(g, str(s.t)) else int(eco().late.flees_after))
		"late":
			_late(g, id, i, s)


## A late loan nobody dealt with by hand: the clerk tries, and in the end the
## borrower is gone.
static func _late(g: Dictionary, id: String, i: int, s: Dictionary) -> void:
	var day := int(g.day)
	var flees := int(s.l) + int(eco().late.flees_after)
	if day >= flees:
		if Mods.mult(g, "flee") <= 0.0:
			receive(g, id, s, owed(s, day) * 0.5, "door")
			Ledger.add(g, "lost:fled", float(s.p))
			g.towns[id].shops[i] = idle(s, day + 1)
			return
		g.stats.fled = int(g.stats.get("fled", 0)) + 1
		Ledger.add(g, "lost:fled", float(s.p))
		Quests.vanished(g, id, s)
		shut(g, id, i, int(eco().late.shut_days) / 2)
		return
	s.d = flees
	if Mods.rules(g).get("late_by_hand", false):
		return
	var boss := Stewards.of(g, id)
	# Gambits go first. With the game closed nobody decides anything.
	if not g.get("away", false) and (g.steward.on or not boss.is_empty()):
		if Gambits.late(g, Gambits.HOUSE if boss.is_empty() else Stewards.seat_of(g, id), id, i):
			return
	if not boss.is_empty() and Stewards.forgives(g, id, boss):
		forgive(g, id, i, "clerk")
		return
	if extend(g, id, i, "clerk"):
		return
	if not boss.is_empty() and Stewards.seizes(g, id, boss):
		seize(g, id, i, "steward")
	elif s.t != "shark":
		forgive(g, id, i, "clerk")


## Once a month: towns climb out of debt, or don't.
static func month(g: Dictionary) -> void:
	var st: Dictionary = eco().strain
	var none: bool = Mods.rules(g).get("no_rivals", false)
	var bought := {}   # who -> [how many, the last town]
	for id: String in g.towns.keys():
		var t: Dictionary = g.towns[id]
		t.strain = maxf(0.0, float(t.strain) - float(st.recovers) * 30.0 * (1.0 + float(t.strain) / 25.0))
		for i in (t.shops as Array).size():
			var s: Dictionary = t.shops[i]
			if s.s != "late" or none or int(g.day) - int(s.l) <= int(eco().late.rival_after):
				continue
			var rival := Rivals.buyer(g, id)
			if not rival.is_empty() and roll(g) < float(eco().late.rival_chance):
				g.money = float(g.money) + float(s.p) * float(rival.pays)
				Ledger.add(g, "in:rival-bought", float(s.p) * float(rival.pays))
				Ledger.add(g, "lost:rivals", float(s.p))
				Rivals.take_shop(g, id, i, int(eco().late.rival_days), rival.who)
				bought[rival.who] = [int(bought.get(rival.who, [0])[0]) + 1, id]
		if float(t.strain) >= float(st.most):
			_battalion(g, id)
	for who: String in bought:
		News.add(g, "rival", "rival-bought", {"rival": who, "n": bought[who][0], "town": bought[who][1]})


## The treaty, Section #5: at half of what a town earns, Forway takes it back.
static func _battalion(g: Dictionary, id: String) -> void:
	lose_office(g, id)
	g.closed[id] = int(g.day) + int(eco().strain.closed_years) * VrakiDate.YEAR
	g.stats.bled = int(g.stats.get("bled", 0)) + 1
	g.stats.unclean_day = g.day
	News.add(g, "bad", "battalion", {"town": id})
	if g.towns.is_empty():
		House.lose(g, "bled-dry")
