extends Check
## Plays all 690 years three times, once for each leaning, and once by a
## player who knocks on doors: a measurement (a table of every 30 years) and a
## test that nothing breaks and the money neither stalls nor runs away.
##   godot --headless --path game -s res://tests/full_run.gd -- shark active
## With way=grow (or another strategy of data/gambits.json) every steward
## follows its gambits.
## With "hired" it has a steward of its own in every city it can pay for. With
## "buys" it buys up every rival it can afford, and closes them when it can, and with "meddles" it pays for
## the plans of one faction in two and tells Forway about the other. "seed=3"
## plays another game.


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var leaning: String = args[0] if not args.is_empty() else "neutral"
	var active := "active" in args
	var hired := "hired" in args
	var backer: String = {"fair": "tolerideme-farm-villages", "neutral": "sundeaths-pharaoh", "shark": "flatland-bandit-families"}[leaning]
	var seed_ := 7
	for a in args:
		if a.begins_with("seed="):
			seed_ = int(a.trim_prefix("seed="))
	for a in args:
		if not Backers.get_one(a).is_empty():
			backer = a
	var g := House.new_game("Test", backer, seed_)
	g.steward.on = not active
	g.steward.leaning = leaning
	for a in args:
		if a.begins_with("way="):
			Gambits.choose(g, Gambits.HOUSE, a.trim_prefix("way="))
	var buys := "buys" in args
	var meddles := "meddles" in args
	var until := 999999999
	for a in args:
		if a.begins_with("until="):
			until = VrakiDate.start_of(int(a.trim_prefix("until=")))
	var began := Time.get_ticks_msec()
	var last := {"gen": 0}
	Check.play(g, until, func(h: Dictionary) -> void:
		var d := int(h.day)
		if d % (30 if d < 7300 or h.has("gambits") else 120) == 0:
			Steward.work(h)
		if hired and d % 10 == 0:
			Stewards.work(h)
			if d % 180 == 0:
				for id: String in h.towns:
					if Stewards.can_hire(h, id) == "":
						for c: Dictionary in Stewards.candidates(h, id).slice(1, 2):
							if float(c.price) < Lending.free_money(h) * 0.5:
								Stewards.hire(h, id, c)
		if buys and d % 90 == 0:
			for id: String in Rivals.others(h):
				if Rivals.part_price(h, id, 4) < Lending.free_money(h) * 0.4:
					Rivals.buy_parts(h, id, 4)
			for id: String in Rivals.alive(h):
				if Rivals.owned(h, id) and not Rivals.free_offices(h, id).is_empty() and Rivals.close_price(h, id) < Lending.free_money(h) * 0.4:
					Rivals.close(h, id)
		if meddles and d % 90 == 0:
			for f: String in Rivals.factions_near(h):
				if f.length() % 2 == 0:
					Rivals.tell(h, f)
				elif Rivals.price(h, "fund", f) < Lending.free_money(h) * 0.2:
					Rivals.fund(h, f)
		if active and d % 5 == 0 and int(h.forway.signatures) < 2:   # after two signatures anyone would stop
			for id: String in h.towns:
				for i in (h.towns[id].shops as Array).size():
					var s: Dictionary = h.towns[id].shops[i]
					if s.s == "ready":
						Lending.collect(h, id, i)
					elif s.s == "late" and not Lending.extend(h, id, i):
						for k in 6:
							Lending.knock(h, id, i)
		if d in [30, 90, 180, 365, 730, 1825, 3650] or d % 10950 == 10949:
			var strains: Array = h.towns.values().map(func(t: Dictionary) -> float: return float(t.strain))
			print("%d  gen %2d  %-26s money %9s  month %9s  towns %2d  levels %4d  ire %3d  strain %2d  standing %4d  renown %.1f  raids %d bled %d sig %d bill %s" % [
				VrakiDate.year(d), h.generation, h.backer, Balls.number(h.money), Balls.number(Sim.monthly(h)), h.towns.size(), h.towns.values().reduce(func(a: int, t: Dictionary) -> int: return a + int(t.level), 0),
				Forway.most_ire(h), strains.max(), h.standing, h.renown, h.stats.get("raids", 0), h.stats.get("bled", 0), h.forway.signatures, Balls.number(h.forway.last_bill)]))
	print("ended %s over '%s' ending '%s' in %.1f s, stats %s" % [VrakiDate.words(int(g.day)), g.over, g.ending, (Time.get_ticks_msec() - began) / 1000.0, g.stats])
	print("changed: %s" % [Rivals.changes(g).map(func(c: Dictionary) -> String: return "%s %s" % [c.who, c.how])])
	ok(g.ending != "" or (until < 999999999 and g.over == ""), "the house reaches 1390 with a steward")
	ok(is_finite(float(g.money)) and float(g.money) < 1e15, "the money stays a number people can read")
	var books := Ledger.rows(g, "all")
	ok(["in:other", "out:other", "lost:other"].all(func(n: String) -> bool: return Ledger.total(Ledger.line(books, n)) <= 0.0), "every Pearl that moved is in the books under a name")
	done("FULL RUN")
