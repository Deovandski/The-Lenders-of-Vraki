extends Check
## The house's books: every Pearl that moves has a name, what's lent out adds
## up, and 690 years stay small in a save.


func _init() -> void:
	_names()
	_adds_up()
	_by_hand()
	_hired()
	var g := _heirs()
	_old_house()
	_size(g)
	done("LEDGER")


## Every name the rules write is in data/ledger.json, and looks like something.
func _names() -> void:
	var known: Dictionary = Db.data("ledger").names
	var groups: Dictionary = Db.data("ledger").groups
	var used := {}
	for file: String in DirAccess.get_files_at("res://scripts/sim"):
		if file.ends_with(".gd"):
			for m in RegEx.create_from_string("\"((?:in|out|lost|n):[a-z][a-z-]*)\"|_keeps\\(.*\"([a-z-]+)\"\\)").search_all(FileAccess.get_file_as_string("res://scripts/sim/" + file)):
				used[m.get_string(1) if m.get_string(1) != "" else "out:" + m.get_string(2)] = file
	var missing: Array = used.keys().filter(func(n: String) -> bool: return not known.has(n))
	ok(used.size() > 30 and missing.is_empty(), "every name of the books has a line in data/ledger.json %s" % [missing])
	var signs := _signs()
	var bad: Array = known.keys().filter(func(n: String) -> bool: return not known[n].icon in signs or str(known[n].name) == "" or not groups.has(known[n].get("group", groups.keys()[0])))
	ok(bad.is_empty(), "with a sign that can be drawn, a word and a colour %s" % [bad])


static func _signs() -> Array:
	var out: Array = []
	for m in RegEx.create_from_string("(?m)^\t\t(\"[a-z\", -]+\"):$").search_all(FileAccess.get_file_as_string("res://scripts/ui/glyph.gd")):
		out += Array(m.get_string(1).replace("\"", "").split(", "))
	return out


## What the rows of a scale add up to, with today's.
static func _all(g: Dictionary, start: String) -> float:
	var r := Ledger.rows(g, "all")
	var t := 0.0
	for name: String in Ledger.starting(r, start):
		t += Ledger.total(Ledger.line(r, name))
	return t


## `began`: the money the books started with.
func _check(g: Dictionary, began: float, what: String, lent_then := 0.0) -> void:
	var r := Ledger.rows(g, "all")
	var other: Array = ["in:other", "out:other", "lost:other"].filter(func(n: String) -> bool: return Ledger.total(Ledger.line(r, n)) > 0.0)
	ok(other.is_empty(), "%s: no money moved without a name. If this fails, put Ledger.add(g, \"in:…\" or \"out:…\", amount) next to the line that changes g.money %s" % [what, other.map(func(n: String) -> String: return "%s %d" % [n, Ledger.total(Ledger.line(r, n))])])
	# Each row is rounded, so a few Pearls may be missing, and at the big numbers' own size a few more.
	var most := 1.0 + 0.5 * int(r.n) * (r.rows as Dictionary).size()
	var in_ := _all(g, "in:")
	ok(absf(began + in_ - _all(g, "out:") - float(g.money)) < most + in_ * 1e-6, "%s: what came in less what went out is the money there is" % what)
	var lent := Ledger.total(Ledger.line(r, "out:lent"))
	ok(absf(lent_then + lent - Ledger.total(Ledger.line(r, "in:paid-back")) - _all(g, "lost:") - Lending.lent_out(g)) < most + lent * 1e-6, "%s: what was lent is back, lost or still out" % what)


func _adds_up() -> void:
	for house: Array in [["fair", "tolerideme-farm-villages"], ["shark", "flatland-bandit-families"], ["neutral", "sundeaths-pharaoh"]]:
		var g := House.new_game("Books", house[1], 11)
		var began := float(g.money)
		g.steward.on = true
		g.steward.leaning = house[0]
		Check.play(g, VrakiDate.start_of(725) + 100, func(h: Dictionary) -> void:
			if int(h.day) % 30 == 0:
				Steward.work(h))
		_check(g, began, "25 years of %s loans" % house[0])
		var r := Ledger.rows(g, "all")
		ok(absf(Ledger.total(Ledger.line(r, "earned")) - float(g.lifetime)) < 0.5 * int(r.n) + float(g.lifetime) * 1e-6, "and every year's earnings are in")
		ok((g.ledger.month.day as Array).size() == 60 and (g.ledger.year.day as Array).size() == 25 and (g.ledger.five.day as Array).size() == 5, "the last 60 months, and every year and council")
		var again := SaveFile.from_text(SaveFile.to_text(g))
		Sim.run(again, 400)
		again.notices.clear()
		ok((again.ledger.year.day as Array).size() == 26, "the books go on after a save is opened")


## Stewards you hired: their price, their share and what they lose.
func _hired() -> void:
	var g := House.new_game("Hired", "sundeaths-pharaoh", 11)
	var began := float(g.money) + 1e6
	g.money = began
	g.ledger.money = began
	Lending.open_office(g, "sanbi")
	Stewards.hire(g, "sanbi", Stewards.candidates(g, "sanbi")[0])
	Check.play(g, 1500, func(h: Dictionary) -> void:
		if int(h.day) % 10 == 0:
			Stewards.work(h))
	_check(g, began, "with a steward hired")
	var r := Ledger.rows(g, "5y")
	ok(["out:hired", "out:hired-share", "out:hired-lost"].all(func(n: String) -> bool: return Ledger.total(Ledger.line(r, n)) > 0.0), "and what they cost can be seen")


## What only a player does: knocking, taking shops, gifts, and Forway's loan.
func _by_hand() -> void:
	var g := House.new_game("Hands", "flatland-bandit-families", 5)
	var began := float(g.money)
	Forway.borrow(g)
	Lending.set_terms(g, "flatland", "shark")
	var seized := 0
	var forgiven := false
	for day in 900:
		if House.waiting(g):
			g.notices.clear()
		Sim.step(g)
		g.ire = {}
		if g.towns.has("flatland"):
			g.towns.flatland.strain = 0.0   # or the battalion closes it before the end
		for i in (g.towns.flatland.shops as Array).size() if g.towns.has("flatland") else 0:
			var s: Dictionary = g.towns.flatland.shops[i]
			match str(s.s):
				"idle": Lending.lend(g, "flatland", i)
				"ready": Lending.collect(g, "flatland", i)
				"late":
					if seized < 2:
						Lending.knock(g, "flatland", i)
						Lending.seize(g, "flatland", i)
						seized += 1
					elif not forgiven:
						# Before anything was paid back on it, so that there is something to lose.
						Lending.forgive(g, "flatland", i)
						forgiven = true
					elif not Lending.extend(g, "flatland", i):
						Lending.forgive(g, "flatland", i)
	# One that is surely late, and surely forgiven, whatever the dice said.
	Ledger.add(g, "lost:choices", float(g.towns.flatland.shops[0].get("p", 0.0)))
	g.towns.flatland.shops[0] = {"s": "idle", "d": g.day}
	Lending.lend(g, "flatland", 0)
	g.towns.flatland.shops[0].merge({"s": "late", "l": g.day}, true)
	Lending.forgive(g, "flatland", 0)
	Forway.pay_loan(g)
	g.money = float(g.money) + 10000.0
	Ledger.add(g, "in:choices", 10000.0)
	Forway.bribe(g)
	Choices.apply(g, {"money_share": -0.1, "cancel_loans": 2, "shut_shops": 1})
	g.generation = 9
	Forway.lend(g)
	_check(g, began, "a house run by hand")
	var r := Ledger.rows(g, "5y")
	ok(["out:gifts", "in:knocks", "in:seized", "in:borrowed", "out:loan", "out:to-forway", "n:late", "n:seized", "lost:forgiven", "out:backer"].all(func(n: String) -> bool: return Ledger.total(Ledger.line(r, n)) > 0.0), "and all of it can be seen")
	g.money = float(g.money) + 5000.0
	ok(absf(Ledger.total(Ledger.line(Ledger.rows(g, "5y"), "in:other")) - 5000.0) < 1.0, "money nobody wrote down shows as \"other\"")


func _heirs() -> Dictionary:
	var g := House.new_game("Heirs", "sundeaths-pharaoh", 7)
	g.steward.on = true
	Check.play(g, VrakiDate.start_of(735), func(h: Dictionary) -> void:
		if int(h.day) % 30 == 0:
			Steward.work(h))
	var heads: Array = g.ledger.heads
	ok(heads.size() == 1 and int(heads[0].n) == 1 and int(heads[0].to) == VrakiDate.start_of(730) and heads[0].backer == "sundeaths-pharaoh", "the first head of the family has a line of their own")
	var now := Ledger.head_now(g)
	ok(int(now.n) == 2 and absf(float(heads[0].earned) + float(now.earned) - float(g.lifetime)) < 2.0, "and what each one earned adds up to everything")
	return g


## A save from before there were books.
func _old_house() -> void:
	var g := SaveFile.from_text(FileAccess.get_file_as_string("res://tests/save_v1.txt"))
	g.council = {}
	g.notices = []
	var began := float(g.money)
	var lent := Lending.lent_out(g)
	var from := int(g.day)
	Sim.run(g, 200)
	ok(int(g.ledger.since) == from, "the books of an old save start on the day it's opened")
	_check(g, began, "an old save", lent)
	ok(Ledger.rows(g, "all").scale == "month", "and a young book shows its months")


func _size(g: Dictionary) -> void:
	# The other 655 years as numbers as long as they get.
	var levels := Ledger.today(g)
	for name: String in levels:
		levels[name] = 123456789012.0 if name in ["money", "lent", "worth", "bill", "late"] else 100.0
	var sums := {}
	for name: String in Db.data("ledger").names:
		sums[name] = 12345678901.0
	while (g.ledger.five.day as Array).size() < 138:
		for scale: String in Ledger.SCALES:
			g.ledger.sum[scale] = sums.duplicate()
			Ledger._close(g.ledger, scale, int(g.day), levels)
	var long := JSON.stringify(g.ledger).length()
	ok(long < 400000, "690 years of books are %d KB in a save" % (long / 1000))
