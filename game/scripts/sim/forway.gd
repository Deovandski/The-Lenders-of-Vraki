class_name Forway
extends RefCounted
## Forway: taxes, ire, bribes, its loans, the signatures for exile, and the
## debt it calls in (data/forway.json).


static func rules() -> Dictionary:
	return Db.data("forway")


static func new_state() -> Dictionary:
	return {"base": {}, "extra": 0.0, "aside": true, "arrears": 0.0, "called_in": false, "signatures": 0, "bribes": 0, "loan": 0.0, "borrowed": 0.0, "owes": 0.0, "last_bill": 0.0}


## Profit comes in: Forway's share is counted, and taken at once when the
## house owes it.
static func earn(g: Dictionary, profit: float, region: String, tax: float) -> void:
	var f: Dictionary = g.forway
	var kept := profit
	if f.called_in:
		var taken := minf(float(f.arrears), profit * float(rules().called_in.takes))
		f.arrears = float(f.arrears) - taken
		kept -= taken
		if float(f.arrears) < 1.0:
			f.called_in = false
			f.arrears = 0.0
			News.add(g, "good", "Forway's debt is paid. The embassies open their doors again.")
	elif float(f.loan) > 0.0:
		var taken := minf(float(f.loan), profit * float(rules().loan.takes))
		f.loan = float(f.loan) - taken
		kept -= taken
		if float(f.loan) < 1.0:
			f.loan = 0.0
			News.add(g, "good", "Forway's loan is paid back.")
	g.money = float(g.money) + kept
	f.base[region] = float(f.base.get(region, 0.0)) + profit * tax
	g.lifetime = float(g.lifetime) + profit
	g.council_earned = float(g.council_earned) + profit
	g.year_earned = float(g.year_earned) + profit
	g.month_earned = float(g.month_earned) + profit


## What the bill comes to today: the tax, more where there is ire.
static func due(g: Dictionary) -> float:
	var f: Dictionary = g.forway
	var sum := 0.0
	for region: String in f.base:
		sum += float(f.base[region]) * (1.0 + ire(g, region) / 100.0 * float(rules().ire_bill))
	return roundf(maxf(0.0, sum * Mods.mult(g, "bill") * (1.0 + float(f.extra))))


static func ire(g: Dictionary, region: String) -> float:
	return float(g.ire.get(region, 0.0))


static func most_ire(g: Dictionary) -> float:
	var most := 0.0
	for r: String in g.ire:
		most = maxf(most, float(g.ire[r]))
	return most


## Ire goes up or down in a region, spread over the borrowers there: a second
## office doesn't make the first one worse.
static func offend(g: Dictionary, region: String, points: float) -> void:
	if points == 0.0:
		return
	add_ire(g, region, points / maxf(1.0, Mods.borrowers(g, region)))


static func add_ire(g: Dictionary, region: String, points: float) -> void:
	g.ire[region] = clampf(ire(g, region) + points * (Mods.mult(g, "ire") if points > 0.0 else 1.0), 0.0, 100.0)


static func add_ire_everywhere(g: Dictionary, points: float) -> void:
	for r: Dictionary in Vraki.regions():
		if points < 0.0 or offices_in(g, r.id) > 0:
			add_ire(g, r.id, points)


static func offices_in(g: Dictionary, region: String) -> int:
	return g.towns.keys().filter(func(id: String) -> bool: return Vraki.town(id).region == region).size()


# ---------------------------------------------------------------- time

static func month(g: Dictionary) -> void:
	var f: Dictionary = g.forway
	for region: String in g.ire:
		g.ire[region] = maxf(0.0, ire(g, region) * (1.0 - float(rules().ire.fades) * 30.0 * Mods.mult(g, "calm")))
	if float(f.loan) > 0.0:
		f.loan = float(f.loan) * pow(1.0 + float(rules().loan.rate), 30)
		if float(f.loan) >= float(f.borrowed) * float(rules().loan.bad_at) * 4.0 and not f.called_in:
			call_in(g, float(f.loan), "The loan from Forway has grown past anything it was.")
			f.loan = 0.0
	var raid: Dictionary = rules().raid
	for region: String in g.ire:
		var over := ire(g, region) - float(raid.from)
		if over > 0.0 and Lending.roll(g) < over * float(raid.chance):
			_raid(g, region)


static func _raid(g: Dictionary, region: String) -> void:
	var safe: Dictionary = Mods.rules(g).get("near", {})
	var open: Array = g.towns.keys().filter(func(id: String) -> bool:
		return Vraki.town(id).region == region and not (safe.get("safe", false) and Backers.within(safe, id)))
	if open.is_empty():
		return
	var id: String = open[int(Lending.roll(g) * open.size())]
	var t: Dictionary = g.towns[id]
	var lost := 0.0
	for i in (t.shops as Array).size():
		var s: Dictionary = t.shops[i]
		if s.s in ["out", "ready", "late"] and Lending.roll(g) < float(rules().raid.takes):
			lost += float(s.p)
			t.shops[i] = {"s": "idle", "d": int(g.day) + 5}
	Lending.fill(g, id)
	add_ire(g, region, -float(rules().raid.calms))
	g.stats.raids = int(g.stats.get("raids", 0)) + 1
	g.stats.unclean_day = g.day
	News.add(g, "bad", "Forway raided the office in %s, because people in the %s are angry with you. Contracts over %s are gone." % [Vraki.town(id).name, Vraki.region_name(region), Balls.words(lost)])


## The yearly gathering: angry regions sign for exile, one signature a year,
## and a calm year takes one back.
static func gathering(g: Dictionary) -> void:
	var f: Dictionary = g.forway
	var most := most_ire(g)
	if most >= float(rules().signature.at):
		sign_exile(g, 1)
	elif most < float(rules().signature.clears) and int(f.signatures) > 0:
		if int(f.signatures) >= 3:
			g.stats.saved_from_exile = 1
		f.signatures = int(f.signatures) - 1
		News.add(g, "good", "An authority took its signature back. %d left on the paper for your exile." % f.signatures)


static func sign_exile(g: Dictionary, n: int) -> void:
	var f: Dictionary = g.forway
	var need := int(rules().signature.exile)
	# Never past the last warning in one step: a loss is never a surprise.
	f.signatures = int(f.signatures) + 1 if n > 0 else int(f.signatures)
	g.stats.unclean_day = g.day
	if int(f.signatures) >= need:
		House.lose(g, "exile")
		return
	News.add(g, "bad", "An authority signed for your exile to Hifuna. That makes %d of %d." % [f.signatures, need])
	if int(f.signatures) == need - 1:
		House.warn(g, "One signature left", "Three of the four authorities have signed for your exile to Hifuna. The next signature ends the house, and it's a final end. Bring the ire under %d in every region before the next gathering: lend fairly, forgive, or pay a bribe at the council." % int(rules().signature.at))


# ---------------------------------------------------------------- the bill

## Pays the bill at a council, or as much of it as there is. What's missing is
## called in.
static func pay(g: Dictionary) -> void:
	var f: Dictionary = g.forway
	var bill := due(g) + float(f.arrears)
	var paid := minf(bill, float(g.money))
	g.money = float(g.money) - paid
	f.last_bill = due(g)
	_settle(g, bill - paid)


static func skip(g: Dictionary) -> void:
	g.forway.last_bill = due(g)
	_settle(g, due(g) + float(g.forway.arrears))


static func _settle(g: Dictionary, missing: float) -> void:
	var f: Dictionary = g.forway
	f.base = {}
	f.extra = 0.0
	var was := bool(f.called_in)
	f.called_in = false
	f.arrears = 0.0
	if missing < 1.0:
		News.add(g, "forway", "Forway's bill is paid.")
	elif was:
		House.lose(g, "debt")
	else:
		call_in(g, missing, "The bill wasn't paid.")


static func call_in(g: Dictionary, amount: float, why: String) -> void:
	var f: Dictionary = g.forway
	f.called_in = true
	f.arrears = float(f.arrears) + amount
	g.stats.unclean_day = g.day
	News.add(g, "bad", "%s Forway called the debt in: %s." % [why, Balls.words(amount)])
	House.warn(g, "Forway calls in the debt", "%s You owe %s. Until it's paid, Forway takes nine tenths of everything you earn. If any of it is still owed after the next council, the house is finished, and it's a final end." % [why, Balls.words(float(f.arrears))])


static func bribe_cost(g: Dictionary) -> float:
	var b: Dictionary = rules().bribe
	return roundf(maxf(float(b.least), float(g.council_earned) * float(b.share)) * pow(float(b.grows), int(g.forway.bribes)))


static func bribe(g: Dictionary) -> bool:
	var cost := bribe_cost(g)
	if float(g.money) < cost:
		return false
	g.money = float(g.money) - cost
	g.forway.bribes = int(g.forway.bribes) + 1
	add_ire_everywhere(g, -float(rules().bribe.calms))
	News.add(g, "forway", "A small gift reached the right desk. People are less angry than they were this morning.")
	return true


# ---------------------------------------------------------------- loans, both ways

static func loan_offer(g: Dictionary) -> float:
	return roundf(maxf(float(rules().loan.least), Sim.monthly(g) * float(rules().loan.months)))


static func can_borrow(g: Dictionary) -> bool:
	return float(g.forway.loan) <= 0.0 and not g.forway.called_in


static func borrow(g: Dictionary) -> bool:
	if not can_borrow(g):
		return false
	var amount := loan_offer(g)
	g.forway.loan = amount
	g.forway.borrowed = amount
	g.money = float(g.money) + amount
	News.add(g, "forway", "You signed for a loan of %s from Forway. It takes %d%% of what you earn until it's paid." % [Balls.words(amount), roundi(float(rules().loan.takes) * 100)])
	return true


static func pay_loan(g: Dictionary) -> bool:
	var paid := minf(float(g.forway.loan), float(g.money))
	g.forway.loan = float(g.forway.loan) - paid
	g.money = float(g.money) - paid
	return float(g.forway.loan) <= 0.0


## Late in the game the house can lend to Forway itself, at a council.
static func can_lend(g: Dictionary) -> bool:
	return int(g.generation) >= int(rules().lend.from_generation)


static func lend_offer(g: Dictionary) -> float:
	return roundf(maxf(0.0, float(g.money) - due(g) - float(g.forway.arrears)) * float(rules().lend.share))


static func lend(g: Dictionary) -> bool:
	var amount := lend_offer(g)
	if not can_lend(g) or amount < 1.0:
		return false
	g.money = float(g.money) - amount
	g.forway.owes = float(g.forway.owes) + amount
	add_ire_everywhere(g, -float(rules().lend.calms))
	News.add(g, "forway", "Forway borrowed %s from you. It asked you not to mention it." % Balls.words(amount))
	return true
