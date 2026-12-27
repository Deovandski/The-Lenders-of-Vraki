extends Check
## Chips: every number the rules can bend, every answer and every backer has a
## word and a sentence for what it does, and every sign can be drawn.


func _init() -> void:
	_kinds()
	_answers()
	_backers()
	_at_work()
	_deals()
	done("CHIPS")


static func _known(e: Dictionary) -> bool:
	return not Effects.about_kind(str(e.get("kind", ""))).is_empty()


## The signs glyph.gd draws, read from its file.
static func _signs() -> Array:
	var out: Array = []
	for m in RegEx.create_from_string("(?m)^\t\t(\"[a-z\", -]+\"):$").search_all(FileAccess.get_file_as_string("res://scripts/ui/glyph.gd")):
		out += Array(m.get_string(1).replace("\"", "").split(", "))
	return out


func _kinds() -> void:
	var chips: Dictionary = Db.data("chips").chips
	var signs := _signs()
	var bad: Array = chips.keys().filter(func(id: String) -> bool: return not chips[id].icon in signs or str(chips[id].name) == "" or not str(chips[id].about).ends_with("."))
	ok(bad.is_empty(), "every kind of chip has a sign, a word and a sentence%s" % ("" if bad.is_empty() else ", except %s" % [bad]))
	var long: Array = chips.keys().filter(func(id: String) -> bool: return str(chips[id].name).length() > 24)
	ok(long.is_empty(), "and no word is too long for a phone %s" % [long])


func _answers() -> void:
	var bad: Array = []
	for kind: String in ["councils", "gatherings"]:
		for e: Dictionary in Db.data(kind).events:
			for o: Dictionary in e.options:
				if not Effects.of_answer(o.effects).all(_known):
					bad.append(e.id)
	ok(bad.is_empty(), "every answer says with chips what it does %s" % [bad])
	var g := House.new_game("Chips", "flatland-bandit-families", 3)
	g.money = 1000.0
	var seen := Effects.of_answer({"money_share": -0.1, "ire": 12, "mod": {"size": 1.25, "years": 5}}, g)
	ok(seen.size() == 3 and is_equal_approx(seen[0].pearls, -100.0) and seen[1].tone == "bad" and seen[2].value == "+25%" and seen[2].until == 5 * VrakiDate.YEAR, "what it costs in money, and until when it lasts")
	ok(Effects.of_answer({})[0].kind == "nothing", "or that it does nothing")


func _backers() -> void:
	var bad: Array = []
	for b: Dictionary in Backers.all():
		if Backers.joinable(b):
			for year: int in [700, 1039, 1389]:
				var list := Effects.of_backer(b.id, year)
				if list.is_empty() or not list.all(_known):
					bad.append(b.id)
	ok(bad.is_empty(), "every backer says with chips what they give and take %s" % [bad])
	var t := Effects.of_backer("tolerideme-farm-villages", 700)
	ok(t[0].kind == "mod-unpaid" and t[0].value == "−80%" and t[0].tone == "good" and t[-1].kind in ["no-extensions"], "the good first, the catch last")
	ok(Effects.of_backer("flatland-bandit-families", 700).any(func(e: Dictionary) -> bool: return e.kind == "add-cut" and e.value == "+8%"), "a cut at the start")
	ok(Effects.of_backer("flatland-bandit-families", 720, 20.0).any(func(e: Dictionary) -> bool: return e.kind == "add-cut" and e.value == "+24%"), "and twenty years on")
	for tradition: Dictionary in Mods.traditions():
		if not Effects.of_tradition(tradition).all(func(e: Dictionary) -> bool: return _known(e) and e.tone == "good"):
			ok(false, "%s is a good thing to learn" % tradition.id)


func _at_work() -> void:
	var g := House.new_game("Chips", "flatland-bandit-families", 3)
	ok(Effects.house(g).is_empty(), "nothing is at work on a new house")
	g.forway.called_in = true
	g.forway.signatures = 2
	g.ire.gandew = 85.0
	g.mods.append({"size": 1.2, "until": 700})
	var kinds := Effects.house(g).map(func(e: Dictionary) -> String: return e.kind)
	ok(kinds == ["called-in", "exile", "signs", "mod-size"], "the most urgent first: %s" % [kinds])
	g.towns.flatland.strain = 35.0
	ok("worries" in Effects.town(g, "flatland").map(func(e: Dictionary) -> String: return e.kind), "a town close to a battalion says so")


static func _late(terms: String) -> Dictionary:
	return {"s": "late", "t": terms, "r": 0.01, "p": 50.0, "o": 50.0, "b": 0, "d": 30, "l": 30, "x": 0, "k": 0.0}


## A button's chips say what then happens, whoever stands behind the house.
func _deals() -> void:
	var bad: Array = []
	var tried := {}
	for backer: String in ["flatland-bandit-families", "tolerideme-farm-villages"]:
		for terms: String in ["neutral", "shark"]:
			var g := House.new_game("Chips", backer, 3)
			g.money = 100000.0
			var id: String = g.towns.keys()[0]
			g.towns[id].terms = terms
			g.towns[id].strain = 20.0
			g.towns[id].loyalty = 0.5
			g.day = 40
			for i in 2:
				g.towns[id].shops[i] = _late(terms)
				g.forway.called_in = i % 2 == 0
				g.forway.arrears = 1000000.0 if g.forway.called_in else 0.0
				for what: String in ["extend", "knock", "seize", "forgive"]:
					var was := JSON.stringify(g)
					var says := Effects.of_deal(g, id, i, what)
					if JSON.stringify(g) != was:
						bad.append("%s was done to the house" % what)
					var then: Dictionary = g.duplicate(true)
					match what:
						"extend": Lending.grant(then, id, i)
						"knock": Lending.knock(then, id, i)
						"seize": Lending.seize(then, id, i)
						"forgive": Lending.forgive(then, id, i)
					var money: Array = says.filter(func(e: Dictionary) -> bool: return e.kind == "money")
					var got := float(then.money) - float(g.money)
					if not is_equal_approx(got, float(money[0].pearls) if not money.is_empty() else 0.0):
						bad.append("%s brought %.2f" % [what, got])
					tried[what] = true
	ok(tried.size() == 4, "late loans to try it on: %s" % [tried.keys()])
	ok(bad.is_empty(), "what a button promises is what happens %s" % [bad])
	# The last knock ends the loan and lends again: that isn't a cost.
	var g := House.new_game("Chips", "flatland-bandit-families", 3)
	g.money = 100000.0
	var id: String = g.towns.keys()[0]
	g.towns[id].shops[0] = _late("shark")
	g.towns[id].shops[0].k = 0.9
	g.day = 40
	var last := Effects.of_deal(g, id, 0, "knock")
	ok(last[0].kind == "money" and last[0].pearls > 0.0, "and the last knock brings money in")
