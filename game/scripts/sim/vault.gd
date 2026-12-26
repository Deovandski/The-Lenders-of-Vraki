class_name Vault
extends RefCounted
## Money stored with Forway (`g.vault`), at any embassy (Lore, Embassies &
## Guilds > Banking Services): half a percent a month, no fee and no limit, two
## days to take out, safe from thieves, and Forway's first stop when the house
## owes it. The numbers are in data/forway.json under "vault" and "thieves".
##
##   in     what is stored
##   out    what is on its way back to the house, there on day `ready`
##   old    the least that was stored since the last council: heirs get it whole
##   keep   0, or how many months of earnings stay in the house: the rest is
##          stored by itself every month


static func rules() -> Dictionary:
	return Forway.rules().vault


## A save from before there was a vault gets an empty one.
static func of(g: Dictionary) -> Dictionary:
	if not g.has("vault"):
		g.vault = new_state()
	return g.vault


static func new_state() -> Dictionary:
	return {"in": 0.0, "out": 0.0, "ready": 0, "old": 0.0, "keep": 0}


## What Forway holds for the house, also what is on its way back.
static func stored(g: Dictionary) -> float:
	return float(of(g)["in"]) + float(of(g).out)


## All the money there is: in the house and with Forway.
static func all(g: Dictionary) -> float:
	return float(g.money) + stored(g)


## Once the debt is called in, the embassies are closed to the house (Lore).
static func open(g: Dictionary) -> bool:
	return not g.forway.called_in


static func store(g: Dictionary, amount: float) -> bool:
	amount = minf(roundf(amount), float(g.money))
	if amount < 1.0 or not open(g):
		return false
	g.money = float(g.money) - amount
	of(g)["in"] = float(of(g)["in"]) + amount
	Ledger.add(g, "out:stash", amount)
	return true


## Asks for money back. It's in the house `days` later.
static func take(g: Dictionary, amount: float) -> bool:
	var v := of(g)
	amount = minf(roundf(amount), float(v["in"]))
	if amount < 1.0 or not open(g):
		return false
	_lift(v, amount)
	v.out = float(v.out) + amount
	v.ready = int(g.day) + int(rules().days)
	return true


static func _lift(v: Dictionary, amount: float) -> void:
	v["in"] = maxf(0.0, float(v["in"]) - amount)
	v.old = minf(float(v.old), float(v["in"]))


## Pays something out of the house first and out of what's stored for the rest,
## and says how much of it was paid. `what`: its name in the ledger.
static func pay(g: Dictionary, amount: float, what: String) -> float:
	var cash := minf(amount, maxf(0.0, float(g.money)))
	g.money = float(g.money) - cash
	Ledger.add(g, what, cash)
	return cash + seize(g, amount - cash, what)


## Forway helps itself to what the house stored with it. How much it got.
static func seize(g: Dictionary, amount: float, what: String) -> float:
	var v := of(g)
	var coming := minf(maxf(0.0, amount), float(v.out))
	v.out = float(v.out) - coming
	var rest := minf(maxf(0.0, amount) - coming, float(v["in"]))
	_lift(v, rest)
	Ledger.add(g, "in:stash", coming + rest)
	Ledger.add(g, what, coming + rest)
	return coming + rest


# ---------------------------------------------------------------- time

static func day(g: Dictionary) -> void:
	if not g.has("vault"):
		return
	var v: Dictionary = g.vault
	if float(v.out) > 0.0 and int(g.day) >= int(v.ready):
		g.money = float(g.money) + float(v.out)
		Ledger.add(g, "in:stash", float(v.out))
		v.out = 0.0


static func month(g: Dictionary) -> void:
	var v := of(g)
	var more := interest(g)
	v["in"] = float(v["in"]) + more
	Ledger.add(g, "in:deposit-interest", more)
	Ledger.add(g, "out:stash", more)
	_rob(g)
	if int(v.keep) > 0 and int(g.day) >= int(rules().keep_after):
		balance(g, int(v.keep))


## Leaves so many months of earnings in the house and stores the rest, or asks
## for what's missing. Never less than a loan for every shop: a house that stored
## its last Pearl in a bad month would have nothing left to lend.
static func balance(g: Dictionary, months: float, at_least := 0.0) -> void:
	if float(of(g).out) > 0.0:
		return
	var loans := 0.0
	for id: String in g.towns:
		loans += Lending.loan_size(g, id) * (g.towns[id].shops as Array).size()
	var here := maxf(maxf(Sim.monthly(g) * months, loans), at_least)
	var free := Lending.free_money(g)
	if free > here:
		store(g, free - here)
	elif float(g.money) < loans:
		# Only what the shops need: the rest of the months fills up by itself.
		take(g, loans - float(g.money))


## Half a percent a month (Lore), on as much as two years of earnings (Game):
## without that, a chest left alone for six centuries would own the world.
static func interest(g: Dictionary) -> float:
	return minf(float(of(g)["in"]), Choices.year_worth(g) * float(rules().pays_on_years)) * float(rules().rate)


## Thieves only find what lies in the house, and only a pile is worth the
## trouble: more than some months of earnings.
static func _rob(g: Dictionary) -> void:
	var r: Dictionary = Forway.rules().thieves
	var pile := idle(g)
	if pile <= 0.0 or int(g.day) < int(r.after) or Lending.roll(g) >= float(r.chance):
		return
	var gone := roundf(pile * float(r.takes))
	if gone < 1.0:
		return
	g.money = float(g.money) - gone
	Ledger.add(g, "out:robbed", gone)
	g.stats.robbed = int(g.stats.get("robbed", 0)) + 1
	News.add(g, "bad", "robbed", {"money": gone})


## How much of the money in the house a thief would come for.
static func idle(g: Dictionary) -> float:
	return maxf(0.0, float(g.money) - Sim.monthly(g) * float(Forway.rules().thieves.months) - float(Lending.eco().start_money))


# ---------------------------------------------------------------- the heir

## What was stored through the whole last five years goes on as it is. The rest
## is shared like the money in the house.
static func inherit(g: Dictionary, share: float) -> void:
	var v := of(g)
	v["in"] = goes_on(g, share)
	v.out = 0.0
	v.old = v["in"]


static func goes_on(g: Dictionary, share: float) -> float:
	var v := of(g)
	return float(v.old) + (stored(g) - float(v.old)) * share


## A council is over: what's stored now has five years to grow old.
static func turn_page(g: Dictionary) -> void:
	of(g).old = float(of(g)["in"])
