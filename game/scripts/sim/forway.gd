class_name Forway
extends RefCounted
## Forway: taxes, ire, bribes, its loans, the signatures for exile, and the
## debt it calls in (data/forway.json).


static func rules() -> Dictionary:
	return Db.data("forway")


static func new_state() -> Dictionary:
	return {"base": {}, "extra": 0.0, "aside": true, "arrears": 0.0, "called_in": false, "signatures": 0, "bribes": 0, "loan": 0.0, "borrowed": 0.0, "paid": 0.0, "signed": 0, "owes": 0.0, "last_bill": 0.0}


## Profit comes in: Forway's share is counted, and taken at once when the
## house owes it.
static func earn(g: Dictionary, profit: float, region: String, tax: float) -> void:
	var f: Dictionary = g.forway
	var kept := profit
	if f.called_in:
		var taken := minf(float(f.arrears), profit * float(rules().called_in.takes))
		f.arrears = float(f.arrears) - taken
		kept -= taken
		Ledger.add(g, "out:forway", taken)
		if float(f.arrears) < 1.0:
			f.called_in = false
			f.arrears = 0.0
			News.add(g, "good", "debt-paid")
	elif float(f.loan) > 0.0:
		var taken := minf(float(f.loan), profit * float(rules().loan.takes))
		f.loan = float(f.loan) - taken
		f.paid = float(f.get("paid", 0.0)) + taken
		kept -= taken
		Ledger.add(g, "out:loan", taken)
		if float(f.loan) < 1.0:
			f.loan = 0.0
			News.add(g, "good", "loan-paid")
	g.money = float(g.money) + kept
	f.base[region] = float(f.base.get(region, 0.0)) + profit * tax
	g.lifetime = float(g.lifetime) + profit
	g.council_earned = float(g.council_earned) + profit
	g.year_earned = float(g.year_earned) + profit
	g.month_earned = float(g.month_earned) + profit
	Ledger.add(g, "earned", profit)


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
	g.ire[region] = clampf(ire(g, region) + points * (Mods.mult(g, "ire") * Influence.ire_times(g, region) if points > 0.0 else 1.0), 0.0, 100.0)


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
		# It stops growing once twice the loan is owed and paid together.
		var most := maxf(0.0, float(f.borrowed) * float(rules().loan.most) - float(f.get("paid", 0.0)))
		f.loan = minf(most, float(f.loan) * pow(1.0 + float(rules().loan.rate), 30))
	var raid: Dictionary = rules().raid
	for region: String in g.ire:
		var over := ire(g, region) - float(raid.from)
		if over > 0.0 and not Influence.shields(g, region) and Lending.roll(g) < over * float(raid.chance) * Influence.raid_times(g):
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
			Ledger.add(g, "lost:raids", float(s.p))
			t.shops[i] = Lending.idle(s, int(g.day) + 5)
	Lending.fill(g, id)
	add_ire(g, region, -float(rules().raid.calms))
	g.stats.raids = int(g.stats.get("raids", 0)) + 1
	g.stats.unclean_day = g.day
	News.add(g, "bad", "raid", {"town": id, "region": region, "money": lost})


## The yearly gathering: angry regions sign for exile, one signature a year,
## and a calm year takes one back.
static func gathering(g: Dictionary) -> void:
	var f: Dictionary = g.forway
	var at := float(rules().signature.at)
	if g.ire.keys().any(func(r: String) -> bool: return ire(g, r) >= at and not Influence.shields(g, r)):
		sign_exile(g, 1)
	elif most_ire(g) < float(rules().signature.clears) and int(f.signatures) > 0:
		take_back(g)


static func take_back(g: Dictionary) -> void:
	var f: Dictionary = g.forway
	if int(f.signatures) >= 3:
		g.stats.saved_from_exile = 1
	f.signatures = int(f.signatures) - 1
	News.add(g, "good", "signature-back", {"n": f.signatures})


static func sign_exile(g: Dictionary, n: int) -> void:
	var f: Dictionary = g.forway
	var need := int(rules().signature.exile)
	# Never past the last warning in one step: a loss is never a surprise.
	f.signatures = int(f.signatures) + 1 if n > 0 else int(f.signatures)
	g.stats.unclean_day = g.day
	if int(f.signatures) >= need:
		House.lose(g, "exile")
		return
	News.add(g, "bad", "signature", {"n": f.signatures, "need": need})
	if int(f.signatures) == need - 1:
		House.warn(g, "signatures", {"n": int(rules().signature.at)})


# ---------------------------------------------------------------- the bill

## Pays the bill at a council, or as much of it as there is: from the house
## first, then from what is stored with Forway. What's missing is called in.
static func pay(g: Dictionary) -> void:
	var f: Dictionary = g.forway
	var bill := due(g) + float(f.arrears)
	var paid := Vault.pay(g, bill, "out:forway")
	f.last_bill = due(g)
	_settle(g, bill - paid)


## Not paying: Forway still takes what the house stored with it (Lore).
static func skip(g: Dictionary) -> void:
	g.forway.last_bill = due(g)
	var bill := due(g) + float(g.forway.arrears)
	var taken := Vault.seize(g, bill, "out:forway")
	if taken >= 1.0:
		News.add(g, "forway", "stash-pays")
	_settle(g, bill - taken)


static func _settle(g: Dictionary, missing: float) -> void:
	var f: Dictionary = g.forway
	f.base = {}
	f.extra = 0.0
	var was := bool(f.called_in)
	f.called_in = false
	f.arrears = 0.0
	if missing < 1.0:
		News.add(g, "forway", "bill-paid")
	elif was:
		House.lose(g, "debt")
	else:
		call_in(g, missing, "called-in-bill")
	_loan_due(g)


## A loan that is older than a year at a council is called in: first out of what the house stored with Forway.
static func _loan_due(g: Dictionary) -> void:
	var f: Dictionary = g.forway
	if float(f.loan) <= 0.0 or g.over != "" or int(g.day) < called_in_from(g):
		return
	var missing := float(f.loan) - Vault.pay(g, float(f.loan), "out:loan")
	f.loan = 0.0
	if missing >= 1.0:
		call_in(g, missing, "called-in-loan")
	else:
		News.add(g, "good", "loan-paid")


## The first day on which a council calls the loan in.
static func called_in_from(g: Dictionary) -> int:
	return int(g.forway.get("signed", 0)) + int(rules().loan.years) * VrakiDate.YEAR


## The council that calls it in.
static func loan_until(g: Dictionary) -> int:
	return VrakiDate.next_council(maxi(int(g.day), called_in_from(g) - 1))


## `why`: "called-in-bill" or "called-in-loan" (data/news.json).
static func call_in(g: Dictionary, amount: float, why: String) -> void:
	var f: Dictionary = g.forway
	f.called_in = true
	f.arrears = float(f.arrears) + amount
	g.stats.unclean_day = g.day
	News.add(g, "bad", why, {"money": amount})
	House.warn(g, why, {"money": f.arrears})


static func bribe_cost(g: Dictionary) -> float:
	var b: Dictionary = rules().bribe
	return roundf(maxf(float(b.least), float(g.council_earned) * float(b.share)) * pow(float(b.grows), int(g.forway.bribes)) * Influence.bribe_times(g))


static func bribe(g: Dictionary) -> bool:
	var cost := bribe_cost(g)
	if float(g.money) < cost:
		return false
	g.money = float(g.money) - cost
	Ledger.add(g, "out:gifts", cost)
	g.forway.bribes = int(g.forway.bribes) + 1
	add_ire_everywhere(g, -float(rules().bribe.calms))
	News.add(g, "forway", "gift")
	return true


# ---------------------------------------------------------------- loans, both ways

## A few months of earnings, and never less than a loan for every borrower: what it takes to get going again.
static func loan_offer(g: Dictionary) -> float:
	return roundf(maxf(maxf(float(rules().loan.least), Debts.round_of_loans(g)), Sim.monthly(g) * float(rules().loan.months)))


static func can_borrow(g: Dictionary) -> bool:
	return float(g.forway.loan) <= 0.0 and not g.forway.called_in


static func borrow(g: Dictionary) -> bool:
	if not can_borrow(g):
		return false
	var amount := loan_offer(g)
	g.forway.loan = amount
	g.forway.borrowed = amount
	g.forway.paid = 0.0
	g.forway.signed = int(g.day)
	g.money = float(g.money) + amount
	Ledger.add(g, "in:borrowed", amount)
	News.add(g, "forway", "loan-signed", {"money": amount, "n": roundi(float(rules().loan.takes) * 100)})
	return true


static func pay_loan(g: Dictionary) -> bool:
	var paid := minf(float(g.forway.loan), float(g.money))
	g.forway.loan = float(g.forway.loan) - paid
	g.forway.paid = float(g.forway.get("paid", 0.0)) + paid
	g.money = float(g.money) - paid
	Ledger.add(g, "out:loan", paid)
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
	Ledger.add(g, "out:to-forway", amount)
	g.forway.owes = float(g.forway.owes) + amount
	add_ire_everywhere(g, -float(rules().lend.calms))
	News.add(g, "forway", "lent-to-forway", {"money": amount})
	return true
