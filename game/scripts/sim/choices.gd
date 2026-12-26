class_name Choices
extends RefCounted
## The questions the game asks: a small one at every yearly gathering
## (data/gatherings.json) and one at every council (data/councils.json), and
## what an answer does. Backers' yearly surprises use the same effects.
##
## Effects: money_share (of all the money, also what's stored with Forway),
## stolen_share (of the money in the house), earn_share (of last
## year's earnings), due_share (of the next bill), ire, strain, loyalty,
## standing, signatures, mod ({name: times, years}), cancel_loans, shut_shops
## (with an optional region), lose_office, lose_village, lose_clerk,
## free_village, forgive_late, gamble ({chance, earn, won, lost}).


static func event(kind: String, id: String) -> Dictionary:
	for e: Dictionary in Db.data(kind).get("events", []):
		if e.id == id:
			return e
	return {}


static func fits(g: Dictionary, e: Dictionary) -> bool:
	var year := VrakiDate.year(int(g.day))
	if year < int(e.get("from", 0)) or year > int(e.get("to", 9999)):
		return false
	var n: Dictionary = e.get("needs", {})
	if (g.towns as Dictionary).size() < int(n.get("min_towns", 0)) or Forway.most_ire(g) < float(n.get("min_ire", 0)) or Forway.most_ire(g) > float(n.get("max_ire", 100)):
		return false
	if n.get("shark", false) and float(g.standing) > -5.0:
		return false
	if n.get("fair", false) and float(g.standing) < 10.0:
		return false
	if n.get("strained", false) and not (g.towns as Dictionary).values().any(func(t: Dictionary) -> bool: return float(t.strain) >= 25.0):
		return false
	return true


## Picks a question that wasn't asked lately. `g.asked[kind]` remembers.
static func draw(g: Dictionary, kind: String) -> String:
	var year := VrakiDate.year(int(g.day))
	var asked: Array = g.asked.get_or_add(kind, [])
	for e: Dictionary in Db.data(kind).events:
		if e.has("year") and year >= int(e.year) and year < int(e.year) + 5 and not e.id in asked:
			asked.append(e.id)
			return e.id
	var fitting: Array = Db.data(kind).events.filter(func(e: Dictionary) -> bool: return not e.has("year") and fits(g, e))
	var fresh := fitting.filter(func(e: Dictionary) -> bool: return not e.id in asked.slice(-6))
	var pool := fresh if not fresh.is_empty() else fitting
	if pool.is_empty():
		return ""
	var picked: Dictionary = pool[int(Lending.roll(g) * pool.size())]
	asked.append(picked.id)
	while asked.size() > 12:
		asked.pop_front()
	return picked.id


static func safe_option(e: Dictionary) -> int:
	for i in (e.options as Array).size():
		if e.options[i].get("safe", false):
			return i
	return 0


## The yearly question, or {}: it waits, and the clock goes on.
static func yearly(g: Dictionary) -> Dictionary:
	return event("gatherings", str(g.yearly)) if g.yearly != "" else {}


static func answer_yearly(g: Dictionary, i: int) -> void:
	var e := yearly(g)
	if e.is_empty():
		return
	g.yearly = ""
	apply(g, e.options[i].effects)


## Last year's earnings, or this year's while there is no last one.
static func year_worth(g: Dictionary) -> float:
	return maxf(maxf(float(g.last_year), float(g.year_earned)), 100.0)


static func apply(g: Dictionary, effects: Dictionary) -> void:
	var had := float(g.money)
	var region := str(effects.get("region", ""))
	var stake := 0.0
	for key: String in effects:
		var v: Variant = effects[key]
		match key:
			"money_share":
				stake = _money(g, Vault.all(g) * float(v))
			"stolen_share":
				var gone := float(g.money) * minf(1.0, -float(v))
				g.money = float(g.money) - gone
				Ledger.add(g, "out:robbed", gone)
			"earn_share":
				_money(g, year_worth(g) * float(v))
			"due_share":
				g.forway.extra = float(g.forway.extra) + float(v)
			"ire":
				Forway.add_ire_everywhere(g, float(v))
			"strain":
				for t: Dictionary in g.towns.values():
					t.strain = clampf(float(t.strain) + float(v), 0.0, 49.0)
			"loyalty":
				for t: Dictionary in g.towns.values():
					t.loyalty = clampf(float(t.loyalty) + float(v), 0.0, 1.0)
			"standing":
				g.standing = clampf(float(g.standing) + float(v), -100.0, 100.0)
			"signatures":
				# Only an angry region brings the last one: a loss is never bad luck.
				if int(g.forway.signatures) < int(Forway.rules().signature.exile) - 1:
					Forway.sign_exile(g, int(v))
			"mod":
				var m: Dictionary = (v as Dictionary).duplicate()
				m.until = int(g.day) + int(m.years) * VrakiDate.YEAR
				m.erase("years")
				g.mods.append(m)
				Mods.dirty()
			"cancel_loans", "shut_shops":
				_hit_shops(g, int(v), key == "shut_shops", region)
			"lose_office", "lose_village":
				_lose_office(g, key == "lose_village")
			"lose_clerk":
				var with_clerk: Array = g.towns.keys().filter(func(id: String) -> bool: return g.towns[id].clerk)
				if not with_clerk.is_empty():
					g.towns[_pick(g, with_clerk)].clerk = false
			"free_village":
				var free: Array = Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.kind == "village" and Lending.can_open(g, t.id) == "")
				if not free.is_empty():
					var id: String = _pick(g, free).id
					Lending.new_office(g, id)
					g.towns[id].clerk = true
			"forgive_late":
				for id: String in g.towns:
					for i in (g.towns[id].shops as Array).size():
						Lending.forgive(g, id, i, "all")
				Borrowers.hear(g)
			"gamble":
				# The stake is what the option already took (money_share).
				if Lending.roll(g) < float(v.chance):
					g.money = float(g.money) + stake * float(v.earn)
					News.tell(g, "good", str(v.won))
				else:
					News.tell(g, "bad", str(v.lost))
	Ledger.moved(g, "choices", had)


## Money in, or a price that's paid. What was paid.
static func _money(g: Dictionary, amount: float) -> float:
	if amount < 0.0:
		var cash := minf(-amount, float(g.money))
		g.money = float(g.money) - cash
		return cash + Vault.seize(g, -amount - cash, "out:choices")
	g.money = float(g.money) + amount
	return 0.0


static func _pick(g: Dictionary, from: Array) -> Variant:
	return from[int(Lending.roll(g) * from.size())]


static func _hit_shops(g: Dictionary, n: int, close: bool, region: String) -> void:
	for turn in n:
		var ids: Array = g.towns.keys().filter(func(id: String) -> bool: return region == "" or Vraki.town(id).region == region)
		if ids.is_empty():
			return
		var id: String = _pick(g, ids)
		var i := int(Lending.roll(g) * (g.towns[id].shops as Array).size())
		if g.towns[id].shops[i].s in ["shut", "rival"]:
			continue
		if close:
			Ledger.add(g, "lost:choices", float(g.towns[id].shops[i].get("p", 0.0)))
			Lending.shut(g, id, i, 180)
		else:
			Ledger.add(g, "lost:choices", float(g.towns[id].shops[i].get("p", 0.0)))
			g.towns[id].shops[i] = Lending.idle(g.towns[id].shops[i], int(g.day) + 5)
		Lending.fill(g, id)


## Never the last office: an event alone doesn't end the house.
static func _lose_office(g: Dictionary, village: bool) -> void:
	var ids: Array = g.towns.keys().filter(func(id: String) -> bool: return not village or Vraki.town(id).kind == "village")
	if (g.towns as Dictionary).size() < 2 or ids.is_empty():
		return
	Lending.lose_office(g, _pick(g, ids))
