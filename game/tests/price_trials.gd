extends SceneTree
## What each good is worth to somebody who trades it with care, over ten houses
## of eighty years with plenty of money: a measurement, not a test. It holds
## the steady prices next to the moving ones (white paper 27).
##   godot --headless --path game -s res://tests/price_trials.gd


func _init() -> void:
	var how: Dictionary = Market.rules().training.levels[2]
	var short := {}   # good -> how many months Forway paid extra
	var trips := {true: [], false: []}
	var months := 0
	for s in 10:
		var g := House.new_game("House %d" % s, "flatland-bandit-families", s)
		g.day = 760
		for t: Dictionary in Vraki.lending_towns().slice(s, s + 20):
			if not g.towns.has(t.id):
				Lending.new_office(g, t.id)
		for id: String in g.towns:
			g.towns[id].loyalty = 0.1 * s
			g.towns[id].strain = float(s * 7 % 35)
		for m in 12 * 80:
			g.day += 30
			g.money = 1e9
			months += 1
			Market.month(g)
			var here := Market.regions_now(g)
			for e: Dictionary in Market.goods():
				var id := str(e.id)
				if Market.bonus(g, id) > 0.0:
					short[id] = int(short.get(id, 0)) + 1
				match Market._judges(g, id, how, Market._heading(Market.reasons(g, id, here))):
					"buy":
						Market.buy(g, id, 0.2)
					"sell":
						trips[Market.steady(id)].append(Market.brings(g, id, INF) / Market.paid(g, id) - 1.0)
						Market.sell(g, id, INF)
	for id: String in short:
		print("%s: Forway pays extra in %.0f%% of the months" % [id, 100.0 * short[id] / months])
	for steady: bool in [true, false]:
		var all: Array = trips[steady]
		if all.is_empty():
			continue
		all.sort()
		var at := func(part: float) -> float: return 100.0 * all[int(part * (all.size() - 1))]
		print("%s prices: %d trades, one in %d years for each good, %.0f%% at a loss, worst %+.0f%%, one in ten under %+.0f%%, middle %+.0f%%, one in ten over %+.0f%%, best %+.0f%%" % ["steady" if steady else "moving", all.size(),
			roundi(float(months) / 12.0 * Market.goods().filter(func(e: Dictionary) -> bool: return Market.steady(e.id) == steady).size() / all.size()),
			100.0 * all.filter(func(x: float) -> bool: return x < 0.0).size() / all.size(), at.call(0.0), at.call(0.1), at.call(0.5), at.call(0.9), at.call(1.0)])
	quit()
