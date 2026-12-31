class_name Sim
extends RefCounted
## One day after another. The whole game is a Dictionary (`g`, saved as JSON,
## docs/SAVE_FORMAT.md) and these static functions; no screen is needed, so
## the tests play all 690 years without one.


## Passes one day. False when the clock is stopped: a council, a warning, the
## end.
static func step(g: Dictionary) -> bool:
	if House.waiting(g):
		return false
	Ledger.of(g)
	g.day = int(g.day) + 1
	var day := int(g.day)
	Vault.day(g)
	if day >= int(g.next):
		g.next = Lending.NEVER
		for id: String in g.towns:
			var t: Dictionary = g.towns[id]
			if int(t.next) <= day:
				Lending.run(g, id)
			g.next = mini(int(g.next), int(t.next))
	Adventurers.day(g)
	Debts.day(g)
	if day % 30 == 0:
		_month(g)
	var of_year := day % VrakiDate.YEAR
	if of_year == 0:
		_new_year(g)
	elif of_year == VrakiDate.gathering_day():
		_gathering(g)
	Influence.fest(g)
	Ledger.day(g)
	if VrakiDate.is_council(day) and g.over == "":
		House.start_council(g)
	return true


## Passes up to `days`, and says how many passed.
static func run(g: Dictionary, days: int, away := false) -> int:
	var n := 0
	if away:
		g.away = true
	while n < days and step(g):
		n += 1
	g.erase("away")
	return n


static func _month(g: Dictionary) -> void:
	Lending.month(g)
	if g.over != "":
		return
	Forway.month(g)
	Vault.month(g)
	Rivals.month(g)
	Adventurers.month(g)
	Market.month(g)
	var passive := Mods.add(g, "passive")
	if passive > 0.0:
		for id: String in g.towns:
			Ledger.add(g, "in:passive", Lending.unit(g, id) * (g.towns[id].shops as Array).size() * passive)
			Forway.earn(g, Lending.unit(g, id) * (g.towns[id].shops as Array).size() * passive, str(Vraki.town(id).region), float(Vraki.town(id).tax))
	g.months.append(g.month_earned)
	while (g.months as Array).size() > 6:
		(g.months as Array).pop_front()
	g.month_earned = 0.0


## What a month brings in, over the last half year.
static func monthly(g: Dictionary) -> float:
	var sum := 0.0
	for m: float in g.months:
		sum += m
	return sum / maxf(1.0, (g.months as Array).size())


static func _new_year(g: Dictionary) -> void:
	var year := VrakiDate.year(int(g.day))
	Ledger.new_year(g)
	g.last_year = g.year_earned
	g.year_earned = 0.0
	Stewards.year(g)
	var before := (g.mods as Array).size()
	g.mods = g.mods.filter(func(m: Dictionary) -> bool: return int(m.until) > int(g.day))
	if (g.mods as Array).size() != before:
		Mods.dirty()
	for e: Array in Vraki.events(year):
		if Rivals.by_the_book(g, e[1], year):
			News.tell(g, "world", e[0])
	Rivals.year(g)
	var bank: Dictionary = Mods.rules(g).get("banks_until", {})
	if float(g.get("banked", 0.0)) > 0.0 and (bank.is_empty() or year >= int(bank.year)):
		var won := not bank.is_empty()
		if won:
			Ledger.add(g, "in:banked", float(g.banked) * float(bank.times))
			Forway.earn(g, float(g.banked) * float(bank.times), str(bank.region), 0.1)
			News.add(g, "good", "uprising-won")
		g.banked = 0.0
	for y: Dictionary in Mods.rules(g).get("yearly", []):
		if Lending.roll(g) < float(y.chance) and g.over == "":
			Choices.apply(g, y.effects)
			News.tell(g, "family", str(y.text))


static func _gathering(g: Dictionary) -> void:
	Forway.gathering(g)
	Influence.year(g)
	if g.over != "":
		return
	if g.yearly != "":
		Choices.answer_yearly(g, Choices.safe_option(Choices.yearly(g)))
	g.yearly = Choices.draw(g, "gatherings")
