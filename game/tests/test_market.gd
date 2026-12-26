extends Check
## The commodity market: prices come from the state of the game plus chance,
## buying and selling, the books, and a steward who trades.


func _init() -> void:
	if Market.lore().is_empty():
		print("  ok  no trade on the Atlas yet: no market")
		done("MARKET")
		return
	_data()
	_opens()
	_state()
	_same_twice()
	_trades()
	_way()
	_word()
	_lessons()
	_gambits()
	_optional()
	done("MARKET")


static func house(name_ := "Test", day := 800) -> Dictionary:
	var g := House.new_game(name_, "flatland-bandit-families", 7)
	g.steward.on = false
	g.day = day
	g.money = 1e7
	return g


static func open(g: Dictionary, towns: Array) -> void:
	for id: String in towns:
		if not g.towns.has(id):
			Lending.new_office(g, id)
			g.towns[id].clerk = true


## Some towns of a region, the nearest to nothing in particular.
static func towns_in(region: String, n: int) -> Array:
	return Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.region == region).map(func(t: Dictionary) -> String: return t.id).slice(0, n)


func _data() -> void:
	var ids: Array = Market.goods().map(func(e: Dictionary) -> String: return e.id)
	var r := Market.rules()
	ok(ids.size() >= 10, "the Atlas has %d goods" % ids.size())
	ok(ids.all(func(id: String) -> bool: return r.signs.has(id)), "every good has a sign")
	var named: Array = r.rots.keys() + r.signs.keys()
	for list: Array in r.groups.values():
		named += list
	ok(named.all(func(id: String) -> bool: return id in ids), "and this game only names goods that are there")
	var factions: Array = Db.world("factions").factions.map(func(f: Dictionary) -> String: return f.id)
	ok(r.robbers.all(func(id: String) -> bool: return id in factions), "the robbers are factions of the Atlas")
	ok(r.events.all.all(func(v: Dictionary) -> bool: return v.group == "" or r.groups.has(v.group)), "every event has its goods")


func _opens() -> void:
	var g := house("Test", 700)
	ok(not Market.is_open(g) and not Market.buy(g, "iron", 0.1), "it's closed in the first two years")
	g.day = 750
	var m := Market.of(g)
	ok(Market.is_open(g) and (m.past.iron as Array).size() == int(Market.rules().price.before), "and opens with a past to look at")


## The same good costs something else when the game goes another way.
func _state() -> void:
	var calm := house()
	open(calm, towns_in("sanbi", 6))
	var torn := calm.duplicate(true)
	for id: String in towns_in("sanbi", 6):
		calm.towns[id].loyalty = 0.9
		calm.towns[id].strain = 0.0
		torn.towns[id].loyalty = 0.0
		torn.towns[id].strain = 45.0
	torn.ire.sanbi = 60.0
	ok(Market.heading(torn, "lonllow") > Market.heading(calm, "lonllow") * 1.15, "it gets dear where those who make it are in debt and angry (%.2f and %.2f)" % [Market.heading(torn, "lonllow"), Market.heading(calm, "lonllow")])
	ok(Market.heading(torn, "beer") < Market.heading(calm, "beer"), "and cheaper where they were only buying")
	calm.closed["sanbi"] = 99999
	ok(Market.reasons(calm, "lonllow").any(func(e: Dictionary) -> bool: return e.id == "closed"), "a closed town is a reason")
	Market.of(calm).holders["beer"] = ["sanbi"]
	ok("sanbi" in Market.holders(calm, "beer") and Market.reasons(calm, "beer").any(func(e: Dictionary) -> bool: return e.id == "holders" and e.n < 0.0), "one more region that makes it brings the price down")
	var season := house("Test", VrakiDate.start_of(705) + 20)
	var tasty: Array = []
	for month_ in 12:
		season.day = VrakiDate.start_of(705) + month_ * 30 + 15
		tasty.append(Market.heading(season, "tastyleaf"))
	ok(tasty.max() > tasty.min() * 1.3, "what grows once a year is cheap once a year")


func _same_twice() -> void:
	var a := house("One")
	var again := house("One")
	var b := house("Two")
	for g: Dictionary in [a, again, b]:
		for i in 60:
			g.day += 30
			Market.month(g)
	ok(JSON.stringify(a.market) == JSON.stringify(again.market), "the same house has the same prices")
	ok(JSON.stringify(a.market.past) != JSON.stringify(b.market.past), "and another house has others")
	var seen: Array = []
	for list: Array in a.market.past.values() + b.market.past.values():
		seen += list
	var r: Dictionary = Market.rules().price
	ok(seen.min() >= r.least * 100.0 and seen.max() <= r.most * 100.0, "never under the floor or over the Treaty's ceiling (%d to %d)" % [seen.min(), seen.max()])
	ok(seen.min() < 85 and seen.max() > 115, "and they move enough to be worth it")


func _trades() -> void:
	var g := house()
	open(g, towns_in("gandew", 3))
	Market.of(g)
	ok(not Market.buy(g, "beer", 0.1), "you can't buy where you have no office")
	var before := float(g.money)
	var worth := Ledger.worth(g)
	ok(Market.buy(g, "iron", 0.5) and Market.buy(g, "iron", 0.5), "buying works")
	ok(absf(before - float(g.money) - Market.paid(g, "iron")) < 0.01, "what it cost is what was paid")
	ok(not Market.buy(g, "iron", 0.5), "and the barns are full at some point")
	ok(Ledger.worth(g) > worth * 0.98, "goods count in what the house is worth")
	ok(Market.index(g, "iron") > float(g.market.p.iron), "buying a lot makes it dearer")
	var spent := Market.paid(g, "iron")
	g.market.push.clear()
	Market.sell(g, "iron", 1.0)
	ok(Market.held(g, "iron") == 0.0 and float(g.money) < before, "bought and sold at once only costs the fee and the push")
	Market.buy(g, "iron", 1.0)
	g.market.push.clear()
	g.market.p.iron = float(g.market.p.iron) * 1.4
	var then := float(g.money)
	var paid := Market.paid(g, "iron")
	Market.sell(g, "iron", 1.0)
	ok(float(g.money) > then + paid and spent > 0.0, "and sold later, when it's dear, it brings a profit")
	ok(float(g.market.made) != 0.0 and Ledger.total(Ledger.line(Ledger.rows(g, "all"), "in:goods")) > 0.0, "which is in the books")
	g.market.p.purplebread = 0.9
	Market.buy(g, "purplebread", 1.0)
	var kept := Market.held(g, "purplebread")
	g.day += 30
	Market.month(g)
	ok(Market.held(g, "purplebread") < kept, "food rots")
	Market.inherit(g, 0.5)
	ok(Market.held(g, "purplebread") < kept * 0.51, "an heir gets a share of the goods too")
	var saved := SaveFile.from_text(SaveFile.to_text(g))
	ok(absf(Market.index(saved, "iron") - Market.index(g, "iron")) < 1e-6, "a save keeps the market")


func _way() -> void:
	var g := house()
	Market.of(g)
	var iron := Market.good("iron")
	ok(absf(Market.price_in(g, "iron", "gandew") - float(iron.price) * Market.index(g, "iron")) < 0.01, "no way to pay for where it's made")
	ok(Market.price_in(g, "iron", "tolerideme") > Market.price_in(g, "iron", "sanbi") + 1.0, "and somebody carries it to the rest")


func _word() -> void:
	var g := house()
	Market.of(g)
	ok(not Market.word(g, "iron", true), "nobody at court listens to a stranger")
	Influence.add(g, "gandew", 40.0)
	var now := Market.heading(g, "iron")
	ok(Market.word(g, "iron", true) and Market.heading(g, "iron") > now * 1.2, "a word at court pushes a price")
	ok(Influence.of(g, "gandew") == 40.0 - float(Market.rules().word.cost) and not Market.word(g, "iron", false), "for some influence, one at a time")


func _lessons() -> void:
	var g := house()
	open(g, towns_in("gandew", 5) + ["gandew"])
	var c: Dictionary = {}
	for who: Dictionary in Stewards.candidates(g, "gandew"):
		c = who
		break
	if c.is_empty():
		ok(false, "somebody wants to run Gandew")
		return
	Stewards.hire(g, "gandew", c)
	Market.of(g)
	ok(not Market.steward(g, "gandew"), "a steward without lessons leaves the market alone")
	var costs := Market.train_cost(g, "gandew")
	var then := float(g.money)
	ok(costs > 0.0 and Market.train(g, "gandew") and absf(then - float(g.money) - costs) < 1.0, "you pay for the lessons")
	ok(not Market.can_train(g, "gandew"), "one lesson at a time")
	g.day = int(g.stewards.gandew.learns)
	Market.steward(g, "gandew")
	ok(Market.level(g.stewards.gandew) == 1, "and after some months they can trade")
	for i in 2:
		Market.train(g, "gandew")
		g.day = int(g.stewards.gandew.learns)
		Market._learn(g, g.stewards.gandew)
	ok(Market.level(g.stewards.gandew) == 3 and Market.train_cost(g, "gandew") == 0.0, "three times")
	var bought := int(g.stats.get("goods_bought", 0))
	var free := Lending.free_money(g)
	for i in 360:
		g.day += 10
		if int(g.day) % 30 == 0:
			Market.month(g)
		Market.steward(g, "gandew")
	ok(int(g.stats.goods_bought) > bought and int(g.stats.get("goods_sold", 0)) > 0, "they buy and sell (%d and %d times in ten years)" % [g.stats.goods_bought, g.stats.goods_sold])
	ok(float(g.market.made) > 0.0 and free > 0.0, "and make something of it: %s" % Balls.number(float(g.market.made)))
	ok(g.market.hold.keys().all(func(id: String) -> bool: return "gandew" in Market.holders(g, id)), "only with what their region makes")
	Market.let_trade(g, "gandew", false)
	ok(Market.trader(g, "gandew") == "", "and you can tell them to leave the market to you")
	g.money = 10.0
	ok(Market.purse(g) == 0.0, "never with the money that the shops need")


## Gambits about goods and grants, for a steward who had the lessons.
func _gambits() -> void:
	var g := house()
	open(g, towns_in("gandew", 5) + ["gandew"])
	Stewards.hire(g, "gandew", Stewards.candidates(g, "gandew")[0])
	Market.of(g)
	var b: Dictionary = g.stewards.gandew
	var mine: Array = Market.goods().map(func(e: Dictionary) -> String: return e.id).filter(func(id: String) -> bool: return "gandew" in Market.holders(g, id))
	# Here every price moves. What a steady one does is test_dual.gd's.
	for id: String in mine:
		Market.good(id).erase("prices")
	var all := func(at: float) -> void:
		for id: String in mine:
			g.market.p[id] = at
		g.market.push = {}
	Gambits.edit(g, "gandew", [Gambits.make("always", "buy")])
	ok(not Market.steward(g, "gandew") and Gambits.at_work(g, "gandew") == [0] and not Gambits.taught(g, "gandew", "trade"), "without lessons a gambit about goods does nothing, and the page says why")
	b.trade = 1
	all.call(1.3)
	ok(Gambits.at_work(g, "gandew") == [mine.size()] and Gambits.taught(g, Gambits.HOUSE, "terms") and not Gambits.taught(g, "gandew", "grant"), "with one lesson it counts for every good of the region")
	ok(Market.steward(g, "gandew") and Market.stock(g) > 0.0, "and they buy, dear as it is, because you said so")
	Gambits.edit(g, "gandew", [Gambits.make("always", "leave")])
	var had := Market.stock(g)
	all.call(0.5)
	ok(not Market.steward(g, "gandew") and g.market.hold.size() == mine.size() and Market.stock(g) < had, "told to leave them alone, they don't touch the cheapest goods")
	Gambits.edit(g, "gandew", [{"if": "good-loss", "n": 20, "do": "sell"}, Gambits.make("always", "leave")])
	ok(Market.steward(g, "gandew") and int(g.stats.goods_sold) == mine.size(), "they sell at a loss when you want out")
	g.market.hold = {}
	Gambits.edit(g, "gandew", [{"if": "good-cheap", "n": 20, "do": "buy"}, {"if": "good-gain", "n": 15, "do": "sell"}, Gambits.make("always", "leave")])
	all.call(0.9)
	ok(not Market.steward(g, "gandew"), "10% cheaper isn't 20%")
	all.call(0.7)
	ok(Market.steward(g, "gandew") and g.market.hold.size() == mine.size(), "30% is")
	all.call(1.2)
	var sold := int(g.stats.goods_sold)
	Market.steward(g, "gandew")
	ok(int(g.stats.goods_sold) == sold + mine.size(), "and a good profit is sold")
	g.money = 10.0
	g.market.hold = {}
	Gambits.edit(g, "gandew", [Gambits.make("always", "buy")])
	Market.steward(g, "gandew")
	ok(Market.stock(g) == 0.0, "never with the money that the shops need, whatever a gambit says")
	g.money = 1e9
	Market.let_trade(g, "gandew", false)
	ok(not Market.steward(g, "gandew") and Gambits.at_work(g, "gandew") == [0], "the switch on their page wins over the gambits")
	Market.let_trade(g, "gandew", true)
	_renewing(g, b)


func _renewing(g: Dictionary, b: Dictionary) -> void:
	for court: String in ["forway", "gandew"]:
		Influence.add(g, court, 100.0)
	var c := {}
	var good := ""
	for e: Dictionary in Market.goods():
		for one: Dictionary in Grants.clients(g, e.id):
			if one.region == "gandew":
				c = one
				good = e.id
	# In a town they run: a client in one you run yourself is yours to renew.
	c.town = "gandew"
	ok(good != "" and Grants.win(g, good, c, "neutral"), "a client in the region gets a grant")
	var x: Dictionary = Grants.all_of(g)[0]
	var till := int(x.till)
	g.day = till - 100
	Gambits.edit(g, "gandew", [Gambits.make("always", "renew")])
	Market.steward(g, "gandew")
	ok(int(x.till) == till, "renewing it takes all three lessons")
	b.trade = 3
	Gambits.edit(g, "gandew", [Gambits.make("always", "let-end")])
	ok(Gambits.at_work(g, "gandew") == [1], "in its last year a gambit decides about it")
	Market.steward(g, "gandew")
	ok(int(x.till) == till, "told to let it run out, they do")
	Gambits.edit(g, "gandew", [Gambits.make("always", "renew")])
	Market.steward(g, "gandew")
	ok(int(x.till) > till, "told to renew it, they do")


## A house that never opens the market plays the same as without one.
func _optional() -> void:
	var a := House.new_game("Same", "sundeaths-pharaoh", 7)
	Check.play(a, 3000)
	ok(Market.stock(a) == 0.0 and Grants.all_of(a).is_empty() and Ledger.starting(Ledger.rows(a, "all"), "in:goods").is_empty(), "who doesn't look at the market has nothing to do with it")
	ok((a.news as Array).all(func(n: Dictionary) -> bool: return not str(n.get("id", "")).begins_with("trade") and not str(n.get("id", "")).begins_with("grant")), "and hears nothing about it")
