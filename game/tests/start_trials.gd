extends SceneTree
## How a young house does, over many of them: how often it has nothing left to lend, and when it could pay for its first
## steward. A measurement, not a test: run it after changing what a loan, a loan to the house or an office costs.
##   godot --headless --path game -s res://tests/start_trials.gd -- 30 tolerideme-farm-villages
## The number is how many houses each backer gets, and the names are the backers (all six of the first year, or some of
## them: one for each core is quickest).
## Four players: "careful" keeps a loan for every shop when they buy, "eager" buys as soon as there's enough, and
## "soft" is eager and forgives everybody who's late, and "borrows" is the eager one, who borrows from Forway when dry.

const DAYS := 1080


func _init() -> void:
	var n := 20
	var who: Array = []
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			n = int(a)
		else:
			who.append(a)
	for b: Dictionary in Backers.offers({}, VrakiDate.first_year(), 1):
		if not who.is_empty() and not b.id in who:
			continue
		for how: String in ["careful", "eager", "soft", "borrows"]:
			var dry := 0
			var days := 0
			var steward: Array = []
			var worth: Array = []
			var loan := 0.0
			for i in n:
				var r := _house(b.id, 1000 + i * 77, how)
				dry += int(r.dry > 0)
				days += int(r.dry)
				steward.append(r.steward)
				worth.append(r.worth)
				loan = r.loan
			steward.sort()
			worth.sort()
			print("%-26s %-8s first loan %4d  dry %3d%% (%5.1f days each)  steward day %4d (slowest tenth %4d)  worth after 3 years %6d" % [
				b.id, how, loan, roundi(100.0 * dry / n), float(days) / n, steward[n / 2], steward[n * 9 / 10], worth[n / 2]])
	quit()


func _house(backer: String, seed_: int, how: String) -> Dictionary:
	var g := House.new_game("Trial", backer, seed_)
	var home: String = g.towns.keys()[0]
	if "neutral" in Lending.terms_allowed(g):
		Lending.set_terms(g, home, "neutral")
	var out := {"dry": 0, "steward": DAYS, "loan": Lending.loan_size(g, home)}
	while int(g.day) < DAYS and g.over == "":
		g.notices.clear()
		if g.yearly != "":
			Choices.answer_yearly(g, Choices.safe_option(Choices.yearly(g)))
		var dry := Lending.lent_out(g) < 1.0 and Lending.free_money(g) < Lending.loan_size(g, home)
		out.dry += 5 if dry else 0
		if how == "borrows" and dry:
			Forway.borrow(g)
		for id: String in g.towns:
			Lending.lend_all(g, id)
		for turn in 5:
			Sim.step(g)
		for id: String in g.towns:
			Lending.collect_all(g, id)
			for i in (g.towns[id].shops as Array).size():
				if g.towns[id].shops[i].s == "late" and (how == "soft" or not Lending.extend(g, id, i)):
					if how == "soft":
						Lending.forgive(g, id, i)
					else:
						Lending.knock(g, id, i)
		if out.steward == DAYS and Tutorial.steward_price(g) <= Lending.free_money(g):
			out.steward = int(g.day)
		var keep := 0.0 if how != "careful" else Lending.loan_size(g, home) * (g.towns[home].shops as Array).size()
		if int(g.towns[home].level) < 4 and Lending.level_cost(g, home) + keep <= Lending.free_money(g):
			Lending.level_up(g, home)
	out.worth = Ledger.worth(g)
	return out
