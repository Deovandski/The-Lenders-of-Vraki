extends SceneTree
## What the market is worth to a house, over many short houses: a measurement,
## not a test. Prints one line for each house.
##   godot --headless --path game -s res://tests/trade_trials.gd -- <how> <first seed> <seeds> <until year>
## how: none (stewards only), trained (they get every lesson), player
## (somebody who trades by hand every month), grants (only grants), both.


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var how := a[0]
	for s in range(int(a[1]), int(a[1]) + int(a[2])):
		var g := House.new_game("Trial %d" % s, "sundeaths-pharaoh", s)
		g.steward.on = true
		g.steward.leaning = "neutral"
		var until := VrakiDate.start_of(int(a[3]))
		Check.play(g, until, func(h: Dictionary) -> void: _day(h, how))
		print("%s %d EARN %.0f worth %.0f money %.0f made %.0f grants %d ing %.0f gifts %.0f training %.0f over '%s' towns %d infl %.0f/%d %.0f" % [how, s, _sum(g, "earned"), Ledger.worth(g), Vault.all(g), float(g.get("market", {}).get("made", 0.0)), int(g.stats.get("grants", 0)), _sum(g, "in:grants"), _sum(g, "out:influence"), _sum(g, "out:training"), g.over, g.towns.size(), Influence.of(g, "forway"), Grants.most(g), Market.regions_now(g).values().reduce(func(x: float, e: Dictionary) -> float: return x + e.well, 0.0) * 100])
	quit()


static func _sum(g: Dictionary, n: String) -> float:
	return Ledger.total(Ledger.line(Ledger.rows(g, "all"), n))


static func _day(h: Dictionary, how: String) -> void:
	var d := int(h.day)
	if d % 30 == 0:
		Steward.work(h)
	if d % 10 == 0:
		Stewards.work(h)
	if d % 180 == 0:
		for id: String in h.towns:
			if Stewards.can_hire(h, id) == "":
				for c: Dictionary in Stewards.candidates(h, id).slice(1, 2):
					if float(c.price) < Lending.free_money(h) * 0.5:
						Stewards.hire(h, id, c)
	if d % 30 != 0 or not Market.is_open(h):
		return
	if how == "trained":
		for region: Dictionary in Vraki.regions():
			var seat := Market.trader(h, region.id)
			if seat == "":
				for id: String in Stewards.all_of(h):
					if Vraki.town(id).region == region.id and not h.stewards[id].has("learns"):
						seat = id
						break
			if seat != "" and Market.can_train(h, seat) and Market.train_cost(h, seat) < Lending.free_money(h) * 0.25:
				Market.train(h, seat)
	if how in ["player", "both"]:
		var here := Market.regions_now(h)
		for e: Dictionary in Market.goods():
			var to := Market._heading(Market.reasons(h, e.id, here))
			if Market.steady(e.id):
				# The same with a steady price: before it runs short, and once Forway pays for it.
				match Market._judges(h, e.id, Market.rules().training.levels[2], to):
					"sell": Market.sell(h, e.id, 1.0)
					"buy":
						if Market.room(h, e.id) > 0.0 and Market.cost(h, e.id, 0.5) < Market.purse(h) * 2.0:
							Market.buy(h, e.id, 0.5)
				continue
			var at := Market.index(h, e.id) / to
			if Market.held(h, e.id) > 0.0 and (at > 1.04 or (Market.gain(h, e.id) > 0.06 and at > 0.98)):
				Market.sell(h, e.id, 1.0)
			elif at < 0.93 and Market.room(h, e.id) > 0.0 and Market.cost(h, e.id, 0.5) < Market.purse(h) * 2.0:
				Market.buy(h, e.id, 0.5)
	if how in ["grants", "both"]:
		for x: Dictionary in Grants.all_of(h):
			if x.missed:
				Grants.help(h, x)
			Grants.renew(h, x)
		var wants := false
		if Grants.all_of(h).size() < Grants.most(h):
			var best := []
			for e: Dictionary in Market.goods():
				for c: Dictionary in Grants.clients(h, e.id):
					if Lending.free_money(h) > Grants.stake(h, c.town) * 1.5:
						wants = true
						var brings := Grants.month_of(h, e.id, c.town, c.new, "neutral")
						if Grants.can_win(h, c) and (best.is_empty() or brings > best[0]):
							best = [brings, e.id, c]
			if not best.is_empty():
				Grants.win(h, best[1], best[2], "neutral")
		if wants or Grants.all_of(h).any(func(x: Dictionary) -> bool: return int(x.till) - d < 2 * VrakiDate.YEAR):
			# Forway first, and then the court where most of your people are.
			var most := ""
			for r: Dictionary in Vraki.regions():
				if most == "" or Forway.offices_in(h, r.id) > Forway.offices_in(h, most):
					most = r.id
			for court: String in ["forway", most]:
				if Influence.of(h, court) < (40.0 if court == "forway" else 30.0) and Influence.price(h, court) < Lending.free_money(h) * 0.4:
					Influence.give(h, court)
