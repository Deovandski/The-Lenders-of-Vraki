extends Check
## The gambits a steward follows: which one wins, whose list counts, what each
## of them does, and that every strategy keeps the house alive.


func _init() -> void:
	_files()
	_order()
	_whose()
	_changing()
	_late()
	_money()
	_nature()
	_trust()
	_by_hand()
	_house()
	_saved()
	_shared()
	_strategies()
	done("GAMBITS")


func _new(town := "sanbi") -> Dictionary:
	var g := House.new_game("Test", "flatland-bandit-families", 5)
	g.id = "test"
	g.money = 1e9
	g.forway.aside = false
	Lending.new_office(g, town, 10)
	Stewards.hire(g, town, Stewards.candidates(g, town)[1])
	return g


func _rule(if_: String, do_: String, n := -1) -> Dictionary:
	var r := Gambits.make(if_, do_)
	if n >= 0:
		r.n = n
	return r


## Everything in the file can be used, and every strategy is made of it.
func _files() -> void:
	var bad: Array = []
	var f := Gambits.rules()
	for id: String in f["if"]:
		var c: Dictionary = f["if"][id]
		if c.has("n") and not (c.n >= c.least and c.n <= c.most and int(c.n - c.least) % int(c.step) == 0):
			bad.append(id)
		if not (c["for"] as Array).all(func(k: String) -> bool: return k in ["terms", "late", "money", "trade", "grant"]):
			bad.append(id)
	for w: Dictionary in Gambits.ways():
		if (w.gambits as Array).size() > int(f.slots):
			bad.append(w.id)
		for i in (w.gambits as Array).size():
			var r: Dictionary = w.gambits[i]
			if not f["if"].has(r["if"]) or not f["do"].has(r["do"]) or not Gambits.fits_kind(r["if"], Gambits.kind(r)) or Gambits.never(w.gambits, i):
				bad.append([w.id, i])
	ok(bad.is_empty(), "every gambit in the file makes sense %s" % [bad])
	# Each condition and each action once, in every place it can stand.
	var g := _new()
	var s: Dictionary = g.towns.sanbi.shops[0]
	s.merge({"s": "late", "l": g.day, "d": g.day, "x": 1}, true)
	for if_: String in f["if"]:
		for do_: String in f["do"]:
			if Gambits.fits_kind(if_, f["do"][do_].kind):
				Gambits.edit(g, "sanbi", [_rule(if_, do_)])
				if Gambits.at_work(g, "sanbi").size() != 1:
					bad.append([if_, do_])
	ok(bad.is_empty(), "and all of them can be asked")


func _order() -> void:
	var g := _new()
	var t: Dictionary = g.towns.sanbi
	Gambits.edit(g, "sanbi", [_rule("debt-over", "fair", 20), _rule("always", "shark"), _rule("always", "neutral")])
	ok(t.terms == "shark" and Gambits.for_town(g, "sanbi", "sanbi") == 1, "the first gambit that fits wins, and at once")
	ok(Gambits.never(Gambits.of(g, "sanbi"), 2) and not Gambits.never(Gambits.of(g, "sanbi"), 1), "one below an always never gets a turn, and the game knows")
	t.strain = 25.0
	Stewards.work(g)
	ok(t.terms == "fair", "over 20% of debt the one above it wins")
	var list := Gambits.of(g, "sanbi").duplicate(true)
	list[0].off = true
	Gambits.edit(g, "sanbi", list)
	ok(t.terms == "shark", "switched off, it's passed over")
	ok(Gambits.at_work(g, "sanbi") == [0, 1, 0], "the page knows which one is at work")
	var more := Gambits.added(list, _rule("ire-over", "fair"))
	ok(more[1]["if"] == "ire-over" and more.size() == 4, "a new one goes above the always, so it gets a turn")
	g.backer = "tolerideme-farm-villages"
	Mods.dirty()
	var allowed := Lending.terms_allowed(g)
	ok("shark" in allowed or Gambits.terms(g, "sanbi", "sanbi") in allowed + [""], "terms the backer forbids are passed over too")


func _whose() -> void:
	var g := _new()
	Lending.new_office(g, "gandew", 5)
	Stewards.hire(g, "gandew", Stewards.candidates(g, "gandew")[0])
	Gambits.choose(g, Gambits.HOUSE, "squeeze")
	ok(["sanbi", "gandew"].all(func(id: String) -> bool: return g.towns[id].terms == "shark"), "one strategy for the house reaches every steward")
	Gambits.choose(g, "sanbi", "calm")
	ok(g.towns.sanbi.terms == "fair" and g.towns.gandew.terms == "shark", "a city can have its own")
	ok(Gambits.towns(g, Gambits.HOUSE) == ["gandew"], "and then the house's doesn't count there")
	Gambits.choose(g, "sanbi", "")
	ok(g.towns.sanbi.terms == "shark" and Gambits.own_way(g, "sanbi") == "", "until it follows the house again")


func _changing() -> void:
	var g := _new()
	Gambits.choose(g, Gambits.HOUSE, "grow")
	var n: int = Gambits.about_way("grow").gambits.size()
	var list := Gambits.of(g, Gambits.HOUSE).duplicate(true)
	list.append(_rule("always", "shark"))
	Gambits.edit(g, Gambits.HOUSE, list)
	ok(Gambits.changed(g, Gambits.HOUSE) and Gambits.of(g, Gambits.HOUSE).size() == n + 1 and Gambits.about_way("grow").gambits.size() == n, "the player's list takes the strategy's place, and the file's stays whole")
	Gambits.choose(g, "sanbi", "grow")
	ok(Gambits.of(g, "sanbi").size() == n + 1 and not Gambits.changed(g, "sanbi"), "a city that picks Grow gets the house's Grow")
	Gambits.edit(g, "sanbi", [_rule("always", "fair")])
	ok(Gambits.of(g, "sanbi").size() == 1 and Gambits.of(g, Gambits.HOUSE).size() == n + 1, "and can change it for itself")
	Gambits.choose(g, "sanbi", "save")
	Gambits.choose(g, "sanbi", "grow")
	ok(Gambits.of(g, "sanbi").size() == 1, "a changed list is still there after trying another strategy")
	Gambits.edit(g, "sanbi", list)
	ok(not Gambits.changed(g, "sanbi"), "changed back by hand, it counts as unchanged")
	Gambits.reset(g, Gambits.HOUSE)
	ok(Gambits.of(g, "sanbi").size() == n, "and one press gives the strategy's own list back")
	var h := _new()
	Gambits.edit(h, "sanbi", [_rule("always", "fair")])
	ok(Gambits.own_way(h, "sanbi") == "nature" and Gambits.of(h, Gambits.HOUSE).is_empty(), "changing one in a city that follows the house gives that city its own")
	var r := _rule("debt-over", "fair")
	for i in 40:
		Gambits.step(r, 1)
	ok(r.n == 48, "a number stops where it makes no more sense")


## Lends in every shop and makes all of them late.
func _all_late(g: Dictionary, terms := "neutral") -> void:
	g.towns.sanbi.terms = terms
	for i in (g.towns.sanbi.shops as Array).size():
		g.towns.sanbi.shops[i] = Lending.idle(g.towns.sanbi.shops[i], int(g.day))
		Lending.lend(g, "sanbi", i)
		(g.towns.sanbi.shops[i] as Dictionary).merge({"s": "late", "l": g.day, "d": g.day}, true)


func _deal(g: Dictionary) -> void:
	for i in (g.towns.sanbi.shops as Array).size():
		if g.towns.sanbi.shops[i].s == "late":
			Lending._late(g, "sanbi", i, g.towns.sanbi.shops[i])


func _states(g: Dictionary) -> Array:
	return g.towns.sanbi.shops.map(func(s: Dictionary) -> String: return s.s)


func _late() -> void:
	var g := _new()
	for c: Array in [["wait", "late"], ["forgive", "idle"], ["seize", "shut"]]:
		Gambits.edit(g, "sanbi", [_rule("always", c[0])])
		_all_late(g)
		_deal(g)
		ok(_states(g).all(func(s: String) -> bool: return s == c[1]), "every late loan: %s" % c[0])
	Gambits.edit(g, "sanbi", [_rule("extended", "seize", 1), _rule("always", "extend"), _rule("always", "wait")])
	_all_late(g, "fair")
	_deal(g)
	ok(_states(g).all(func(s: String) -> bool: return s == "out"), "another month first")
	for s: Dictionary in g.towns.sanbi.shops:
		s.merge({"s": "late", "l": g.day, "d": g.day}, true)
	_deal(g)
	ok(_states(g).all(func(s: String) -> bool: return s == "shut"), "and the shop after one")
	Gambits.edit(g, "sanbi", [_rule("always", "extend"), _rule("always", "forgive")])
	_all_late(g)
	for s: Dictionary in g.towns.sanbi.shops:
		s.f = true
	_deal(g)
	ok(_states(g).all(func(s: String) -> bool: return s == "idle"), "who can't pay for a month goes to the next gambit")
	Gambits.edit(g, "sanbi", [_rule("kin-bad", "forgive"), _rule("always", "wait")])
	_all_late(g)
	g.towns.sanbi.shops[0].kin = "seized"
	g.towns.sanbi.shops[1].erase("kin")
	_deal(g)
	ok(g.towns.sanbi.shops[0].s == "idle" and g.towns.sanbi.shops[1].s == "late", "a family with a grudge can be treated apart")
	Gambits.edit(g, "sanbi", [_rule("always", "seize")])
	_all_late(g)
	g.away = true
	_deal(g)
	ok(not "shut" in _states(g), "with the game closed nobody takes a shop")


func _money() -> void:
	var g := _new()
	var level := func() -> int: return int(g.towns.sanbi.level)
	Stewards.work(g)
	ok(level.call() == 10, "without a gambit they buy nothing")
	Gambits.edit(g, "sanbi", [_rule("always", "save"), _rule("always", "level")])
	Stewards.work(g)
	ok(level.call() == 10, "buy nothing keeps the ones below it from buying")
	Gambits.edit(g, "sanbi", [_rule("price-under", "level", 10)])
	g.money = Lending.level_cost(g, "sanbi") * 9.0
	Stewards.work(g)
	ok(level.call() == 10, "a price over 10% of the money is too much")
	g.money = Lending.level_cost(g, "sanbi") * 11.0
	Stewards.work(g)
	ok(level.call() == 11 and News.steward_words(g.stewards.sanbi.report[-1]) != "", "under a tenth they buy, and write it down: %s" % News.steward_words(g.stewards.sanbi.report[-1]))
	g.money = 1e9
	var before: int = g.towns.size()
	Gambits.edit(g, "sanbi", [_rule("always", "open")])
	Stewards.work(g)
	var new: String = g.towns.keys()[-1]
	ok(g.towns.size() == before + 1 and Vraki.town(new).kind == "village" and Stewards.seat_of(g, new) == "sanbi", "they open an office in a village of theirs: %s" % new)
	Gambits.edit(g, "sanbi", [_rule("ire-over", "gift", 40)])
	Stewards.work(g)
	ok(int(g.forway.bribes) == 0, "no gift while everybody is calm")
	g.ire[Vraki.town("sanbi").region] = 60.0
	Stewards.work(g)
	ok(int(g.forway.bribes) == 1 and Forway.most_ire(g) < 60.0, "and one when a region is angry: %s" % News.steward_words(g.stewards.sanbi.report[-1]))
	g.months = [100.0]
	g.money = 500.0
	Gambits.edit(g, "sanbi", [_rule("money-under", "fair", 6), _rule("always", "shark")])
	ok(g.towns.sanbi.terms == "fair", "money can decide the terms too")
	g.money = 700.0
	Stewards.work(g)
	ok(g.towns.sanbi.terms == "shark", "and does so again when it's back")


func _nature() -> void:
	var g := _new()
	var h := g.duplicate(true)
	Gambits.choose(h, Gambits.HOUSE, "nature")
	for one: Dictionary in [g, h]:
		Mods.dirty()
		Check.play(one, 700, func(x: Dictionary) -> void:
			if int(x.day) % 10 == 0:
				Stewards.work(x))
	ok(absf(float(g.money) - float(h.money)) < 0.01 and int(g.rng) == int(h.rng), "Their nature plays just like a steward without gambits")


func _trust() -> void:
	var g := _new()
	var all := Stewards.people_of("sanbi")
	var kind := -1
	for p in all.living_in("sanbi", 700):
		if Stewards._suits(all, p, 700) and Stewards.leaning(all, p) == "fair":
			kind = p
			break
	Stewards._begin(g, "sanbi", kind, 0.9, 0.2, 50.0)
	var before := Stewards.aim(g, "sanbi")
	Gambits.choose(g, "sanbi", "calm")
	ok(Stewards.aim(g, "sanbi") == before, "a kind steward doesn't mind Calm down")
	Gambits.choose(g, "sanbi", "squeeze")
	ok(Stewards.aim(g, "sanbi") < before, "but trusts you less when told to squeeze")
	g.towns.sanbi.strain = 40.0
	Stewards.work(g)
	ok(Stewards.aim(g, "sanbi") == before, "and nobody minds going back to fair before Forway comes")


func _by_hand() -> void:
	var g := _new()
	Gambits.choose(g, Gambits.HOUSE, "squeeze")
	Stewards.set_terms(g, "sanbi", "neutral")
	Stewards.work(g)
	ok(g.towns.sanbi.terms == "neutral", "terms you set by hand win over every gambit")
	Stewards.free_terms(g, "sanbi")
	ok(g.towns.sanbi.terms == "shark", "until you let the steward choose")
	var village: String = Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.kind == "village" and t.region == Vraki.town("sanbi").region)[0].id
	Lending.new_office(g, village, 3)
	Stewards.run_yourself(g, village, true)
	g.towns[village].terms = "neutral"
	Stewards.work(g)
	ok(g.towns[village].terms == "neutral", "and in a town you run yourself nobody reads them")


## The steward who decides for the whole house reads the house's list.
func _house() -> void:
	var g := House.new_game("Test", "flatland-bandit-families", 5)
	g.money = 1e6
	g.steward.on = true
	g.steward.leaning = "shark"
	Gambits.choose(g, Gambits.HOUSE, "hold")
	g.towns.flatland.terms = "neutral"
	for i in 5:
		Steward.work(g)
	ok(g.towns.size() == 1 and int(g.towns.flatland.level) == 1 and g.towns.flatland.terms == "neutral" and not g.towns.flatland.clerk, "Hold: the house's steward buys nothing and changes nothing")
	Gambits.choose(g, Gambits.HOUSE, "grow")
	Steward.work(g)
	ok(g.towns.size() > 1 or int(g.towns.flatland.level) > 1, "Grow: it builds")
	ok(g.towns.flatland.terms == "shark", "and picks the terms by its leaning, where no gambit does")


func _saved() -> void:
	var g := _new()
	Gambits.choose(g, Gambits.HOUSE, "save")
	Gambits.edit(g, "sanbi", [_rule("debt-over", "fair", 12), _rule("always", "shark")])
	var back := SaveFile.checked(JSON.parse_string(JSON.stringify(g, "", true, true)))
	ok(Gambits.way(back, Gambits.HOUSE) == "save" and Gambits._same(Gambits.of(back, "sanbi"), Gambits.of(g, "sanbi")), "a save keeps them")
	Mods.dirty()
	Gambits.edit(back, "sanbi", Gambits.about_way("save").gambits)
	ok(not Gambits.changed(back, "sanbi"), "numbers from a save compare the same")
	back = JSON.parse_string(JSON.stringify(g, "", true, true))
	back.gambits.sanbi.lists.save.append({"if": "the moon is blue", "do": "dance"})
	back.gambits.sanbi.lists.save.append({"if": "extended", "do": "fair"})
	back.gambits.nowhere = {"way": "grow"}
	back.gambits.house.way = "unknown"
	back = SaveFile.checked(back)
	ok(Gambits.of(back, "sanbi").size() == 2 and not back.gambits.has("nowhere") and Gambits.way(back, Gambits.HOUSE) == "nature", "what this version doesn't know is left out")
	var old := _new()
	old.stewards.sanbi.grows = true
	old = SaveFile.checked(JSON.parse_string(JSON.stringify(old, "", true, true)))
	Mods.dirty()
	Stewards.work(old)
	ok(int(old.towns.sanbi.level) == 11 and not old.stewards.sanbi.has("grows"), "somebody who was allowed to make offices bigger still is")


## A list as text, to somebody else and back.
func _shared() -> void:
	var bad: Array = []
	for w: Dictionary in Gambits.ways():
		if w.gambits.is_empty():
			continue
		var back := GambitText.read(GambitText.write(w.id, w.gambits))
		if back.wrong != "" or back.way != w.id or back.left != 0 or not Gambits._same(back.list, w.gambits):
			bad.append(w.id)
	for if_: String in Gambits.rules()["if"]:
		for do_: String in Gambits.rules()["do"]:
			if Gambits.fits_kind(if_, Gambits.rules()["do"][do_].kind):
				var one := _rule(if_, do_)
				one.off = true
				if not Gambits._same(GambitText.read(GambitText.write("nature", [one])).list, [one]):
					bad.append([if_, do_])
	ok(bad.is_empty(), "every strategy and every gambit comes back from its text the same %s" % [bad])
	var text := GambitText.write("squeeze", [_rule("debt-over", "fair", 16), _rule("always", "let-end"), _rule("always", "shark")])
	ok(text == "VRAKI-GAMBITS-1 squeeze / debt-over 16 fair / always let-end / always shark / end", "the text can be read: %s" % text)
	ok(GambitText.read("Try mine!\n" + text.to_upper().replace(" / ", "\n/\n") + " Good luck, it never ends / end").list.size() == 3, "a message around it, line breaks and capitals do no harm")
	for junk in ["", "hello", "VRAKI1:AAAA", "VRAKI-GAMBITS-1", "VRAKI-GAMBITS-1 squeeze / end", "VRAKI-GAMBITS-1 / end", "VRAKI-GAMBITS-1 squeeze / dance / end"]:
		ok(GambitText.read(junk).wrong == "none", "'%s' has no gambits" % junk)
	ok(range(16, text.length() - 1).all(func(n: int) -> bool: return GambitText.read(text.left(n)).wrong == "cut"), "a text cut off anywhere is refused")
	ok(GambitText.read(text.replace("-1 ", "-2 ")).wrong == "newer", "and one from a later version")
	var odd := GambitText.read("VRAKI-GAMBITS-1 moon / debt-over 999 fair / debt-over -5 fair / debt-over 15 fair / debt-over fair / debt-over 99999999999999999999 fair / always 3 fair / extended 1 fair / blue 1 dance / fair / always fair off off / always shark / end")
	ok(odd.way == "nature" and odd.list.map(func(r: Dictionary) -> int: return Gambits.number(r)) == [48, 2, 16, 0] and odd.left == 7, "numbers stay in their limits, and what this version doesn't know is left out and counted")
	var long := GambitText.read("VRAKI-GAMBITS-1 grow" + " / always fair".repeat(20) + " / end")
	ok(long.list.size() == int(Gambits.rules().slots) and long.left == 20 - long.list.size(), "a list never gets longer than the game allows")
	# Taking one.
	var g := _new()
	var theirs: Dictionary = GambitText.read(text)
	Gambits.take(g, Gambits.HOUSE, theirs.way, theirs.list)
	ok(Gambits.way(g, "sanbi") == "squeeze" and g.towns.sanbi.terms == "shark" and Gambits.changed(g, Gambits.HOUSE), "taken for the house, it's at work at once")
	ok(not Gambits.loses(g, Gambits.HOUSE, "squeeze", theirs.list) and Gambits.loses(g, Gambits.HOUSE, "squeeze", []) and not Gambits.loses(g, Gambits.HOUSE, "grow", []), "the game knows when it would replace a list of yours")
	Gambits.take(g, "sanbi", "grow", [_rule("always", "fair")])
	ok(g.towns.sanbi.terms == "fair" and Gambits.way(g, Gambits.HOUSE) == "squeeze", "taken for a city, the house keeps its own")
	Gambits.take(g, "sanbi", "calm", Gambits.about_way("calm").gambits)
	ok(Gambits.way(g, "sanbi") == "calm" and not Gambits.changed(g, "sanbi"), "somebody's unchanged strategy is just that strategy")
	Gambits.take(g, Gambits.HOUSE, "squeeze", theirs.list)
	Gambits.reset(g, Gambits.HOUSE)
	ok(Gambits.of(g, Gambits.HOUSE) == Gambits.about_way("squeeze").gambits, "and one press brings the strategy's own list back")


## Twenty years with each: nobody is exiled, and they differ.
func _strategies() -> void:
	var end := {}
	var began: int = House.new_game("Test", "sundeaths-pharaoh", 7).towns.size()
	for w: Dictionary in Gambits.ways():
		var g := House.new_game("Test", "sundeaths-pharaoh", 7)
		g.steward.on = true
		Gambits.choose(g, Gambits.HOUSE, w.id)
		Check.play(g, VrakiDate.start_of(720) - 5, func(h: Dictionary) -> void:
			if int(h.day) % 30 == 0:
				Stewards.work(h)
				Steward.work(h))
		end[w.id] = g
		print("      %-8s towns %2d  levels %3d  money %8s  lifetime %8s  ire %2d  lost %d" % [w.id, g.towns.size(), g.towns.values().reduce(func(a: int, t: Dictionary) -> int: return a + int(t.level), 0), Balls.number(Vault.all(g)), Balls.number(g.lifetime), Forway.most_ire(g), int(g.stats.get("bled", 0))])
	ok(end.values().all(func(g: Dictionary) -> bool: return g.over == "" and int(g.stats.get("bled", 0)) == 0), "no strategy loses the house or an office in twenty years")
	ok(end.grow.towns.size() > end.save.towns.size() and end.hold.towns.size() == began, "Grow opens more offices than Save, and Hold none")
	ok(Forway.most_ire(end.calm) <= Forway.most_ire(end.squeeze) and float(end.calm.standing) > float(end.squeeze.standing), "Calm down ends calmer and kinder than Squeeze")
