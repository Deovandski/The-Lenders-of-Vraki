extends Check
## The dual economy (white paper 27): Forway's board of steady prices next to
## the prices that move. The Atlas says which goods are which. While it doesn't
## yet, this test says it for a few of them, so the rules are always tried.

const STEADY := ["greenbread", "beer", "lonllow"]


func _init() -> void:
	if Market.lore().is_empty():
		print("  ok  no trade on the Atlas yet: no market")
		done("DUAL")
		return
	_without()
	if Market.lore().get("prices", {}).is_empty():
		Market.lore().prices = {"since": 1000, "years": 100, "rise": 0.1}
		for e: Dictionary in Market.goods():
			e.prices = "steady" if e.id in STEADY else "moving"
	_board()
	_shelves()
	_trades()
	_new_board()
	_grants()
	_word()
	_steward()
	done("DUAL")


static func house(year := 805, towns := ["sanbi", "gandew", "tolerideme"]) -> Dictionary:
	var g := House.new_game("Dual", "flatland-bandit-families", 7)
	g.steward.on = false
	g.day = VrakiDate.start_of(year) + 200
	g.money = 1e7
	for region: String in towns:
		for t: Dictionary in Vraki.lending_towns().filter(func(t: Dictionary) -> bool: return t.region == region).slice(0, 5):
			if not g.towns.has(t.id):
				Lending.new_office(g, t.id)
	Market.of(g)
	return g


static func first(steady: bool) -> String:
	return Market.goods().filter(func(e: Dictionary) -> bool: return Market.steady(e.id) == steady)[0].id


## A steady good that this house may hold.
static func food(g: Dictionary) -> String:
	return Market.goods().map(func(e: Dictionary) -> String: return e.id).filter(func(id: String) -> bool: return Market.steady(id) and Market.room(g, id) > 0.0)[0]


## Sets what the price would be if nobody held it: 0.8 is full shelves.
static func press(g: Dictionary, id: String, at: float) -> void:
	g.market.p[id] = at
	g.market.push.erase(id)


## An Atlas without the two kinds: every price moves, as before.
func _without() -> void:
	var was: Dictionary = Market.lore().get("prices", {})
	var kinds: Array = Market.goods().map(func(e: Dictionary) -> Variant: return e.get("prices"))
	Market.lore().erase("prices")
	for e: Dictionary in Market.goods():
		e.erase("prices")
	var g := house()
	ok(Market.goods().all(func(e: Dictionary) -> bool: return not Market.steady(e.id) and Market.usual(g, e.id) == float(e.price)) and Market.next_board(g) == 0, "an Atlas that says nothing about it has only moving prices")
	if was.is_empty():
		return
	Market.lore().prices = was
	for i in kinds.size():
		Market.goods()[i].prices = kinds[i]


func _board() -> void:
	var id := first(true)
	var price := float(Market.good(id).price)
	var b: Dictionary = Market.lore().prices
	ok(Market.board(id, int(b.since)) == price and Market.board(id, int(b.since) + int(b.years) - 1) == price, "the Atlas's price holds for %d years" % int(b.years))
	ok(Market.board(id, 1300) == maxf(1.0, roundf(price * pow(1.0 + float(b.rise), 3))), "and every new board is worked out from it, so nothing adds up wrong")
	ok(Market.board(first(false), 1300) == float(Market.good(first(false)).price), "a moving good isn't on it")
	var g := house(899)
	g.day = VrakiDate.start_of(900) + VrakiDate.gathering_day() - 1
	ok(Market.next_board(g) == int(g.day) + 1 and Market.board_year(int(g.day)) == 899, "the old board hangs until the gathering in Paulin")
	g.day += 1
	ok(Market.board_year(int(g.day)) == 900 and Market.next_board(g) == int(g.day) + 100 * VrakiDate.YEAR, "and the new one for a hundred years after")


func _shelves() -> void:
	var g := house()
	var id := food(g)
	var seen: Array = []
	var prices := {}
	for i in 240:
		g.day += 30
		Market.month(g)
		seen.append(Market.shelves(g, id))
		prices[Market.price_in(g, id, Market.holders(g, id)[0])] = true
	ok(prices.size() == 1, "twenty years, and the price didn't move once")
	ok(seen.min() < 0.85 and seen.max() > 1.15, "but the shelves did (%.0f%% to %.0f%%)" % [seen.min() * 100.0, seen.max() * 100.0])
	press(g, id, 1.0)
	ok(Market.bonus(g, id) == 0.0 and Market.index(g, id) == 1.0, "with enough for everybody Forway adds nothing")
	press(g, id, 1.25)
	var some := Market.bonus(g, id)
	press(g, id, 1.9)
	ok(some > 0.0 and Market.bonus(g, id) > some and Market.bonus(g, id) <= float(Market.rules().steady.most), "the less there is, the more it adds, up to %d%%" % roundi(float(Market.rules().steady.most) * 100.0))
	ok(Market.bonus(g, first(false)) == 0.0, "and never for a moving good")


func _trades() -> void:
	var g := house()
	var id := food(g)
	press(g, id, 1.4)
	ok(not Market.can_buy(g, id) and not Market.buy(g, id, 0.5), "nobody fills their barns while it's short")
	press(g, id, 0.6)
	var full := Market.cost(g, id, 0.5)
	press(g, id, 1.0)
	ok(is_equal_approx(full, Market.cost(g, id, 0.5)), "full shelves don't make it cheaper")
	ok(Market.buy(g, id, 0.5), "with enough on them you can buy")
	press(g, id, 1.0)
	var paid := Market.paid(g, id)
	ok(Market.brings(g, id, INF) < paid and Market.brings(g, id, INF) > paid * 0.95, "sold again at once, only the fees are gone")
	press(g, id, 0.4)
	ok(Market.brings(g, id, INF) > paid * 0.95, "and full shelves never take more than that")
	press(g, id, 1.5)
	var short := Market.brings(g, id, INF)
	ok(short > paid * 1.15, "sold when it's short, it brings a profit (%d%%)" % roundi((short / paid - 1.0) * 100.0))
	Market.sell(g, id, INF)
	ok(Market.pressure(g, id) < 1.5, "and what you bring fills the shelves a little")


func _new_board() -> void:
	var g := house(998)
	var up: Array = Market.goods().map(func(e: Dictionary) -> String: return e.id).filter(func(id: String) -> bool: return Market.room(g, id) > 0.0 and Market.steady(id) and Market.next_step(g, id) > 1.0)
	if up.is_empty():
		ok(false, "some steady good gets dearer in 1000")
		return
	var id: String = up[0]
	var step := Market.next_step(g, id)
	press(g, id, 0.9)
	Market.buy(g, id, 0.5)
	ok(not Market.reasons(g, id).any(func(e: Dictionary) -> bool: return e.id == "board"), "two years before a new board nobody thinks about it")
	while Market.next_board(g) - int(g.day) > 300:
		g.day += 30
		Market.month(g)
	ok(Market.reasons(g, id).any(func(e: Dictionary) -> bool: return e.id == "board"), "in the last year everybody stocks up")
	while Market.board_year(int(g.day) + 30) < 1000:
		g.day += 30
		Market.month(g)
	var had := Market.held(g, id)
	g.day += 30
	Market.month(g)
	ok(Market.held(g, id) > had * step * 0.98, "at the new board what's in your barns is worth %d%% more" % roundi((step - 1.0) * 100.0))
	ok((g.news as Array).any(func(n: Dictionary) -> bool: return str(n.get("id", "")) == "trade-board"), "and you hear about it")
	var none := house(999)
	none.day = Market.next_board(none) - 10
	none.day += 30
	Market.month(none)
	ok(not (none.news as Array).any(func(n: Dictionary) -> bool: return str(n.get("id", "")) == "trade-board"), "but not when you have nothing of it")


func _grants() -> void:
	var g := house()
	var id := food(g)
	var town: String = g.towns.keys()[0]
	var other := first(false)
	press(g, other, 1.0)
	press(g, id, 0.6)
	var even := Grants.month_of(g, id, town, false, "neutral")
	ok(even < Grants.month_of(g, other, town, false, "neutral"), "a client with a steady good pays a little less")
	press(g, id, 1.0)
	ok(is_equal_approx(even, Grants.month_of(g, id, town, false, "neutral")), "and the same in every month")
	press(g, id, 1.5)
	ok(Grants.month_of(g, id, town, false, "neutral") > even, "or more, when Forway adds something")
	var e := {"good": id, "town": town, "t": "neutral"}
	press(g, id, 1.0)
	ok(Grants.risk(g, e) < Grants.risk(g, e.merged({"good": other}, true)), "and misses the quota less often")


func _word() -> void:
	var g := house()
	var id := food(g)
	var court := Market.court(g, id)
	Influence.add(g, court, 60.0)
	var ire := Forway.ire(g, court)
	var now := Market.heading(g, id)
	ok(Market.word(g, id, true) and Market.heading(g, id) > now * 1.2, "a word at court empties the shelves")
	ok(Forway.ire(g, court) > ire, "and people know who did it")


## What a steward does by themselves, and what a gambit makes them do.
func _steward() -> void:
	var g := house()
	var id := food(g)
	var how: Dictionary = Market.rules().training.levels[2]
	press(g, id, 0.9)
	ok(Market._judges(g, id, how, 1.4) == "buy" and Market._judges(g, id, how, 0.9) == "leave", "a steward buys before it runs short, and not when it won't")
	Market.buy(g, id, 0.5)
	press(g, id, 1.4)
	ok(Market._judges(g, id, how, 1.35) == "sell", "sells when Forway pays for it")
	press(g, id, 0.9)
	ok(Market._judges(g, id, how, 1.3) == "leave" or Market._judges(g, id, how, 1.3) == "buy", "and waits for that")
	var about := {"seat": "gandew", "good": id}
	press(g, id, 0.8)
	ok(Gambits._fits(g, {"if": "shelves-over", "n": 105}, about) and not Gambits._fits(g, {"if": "shelves-under", "n": 85}, about), "a gambit can look at full shelves")
	press(g, id, 1.4)
	ok(Gambits._fits(g, {"if": "shelves-under", "n": 85}, about), "or at empty ones")
	about.good = first(false)
	press(g, about.good, 1.4)
	ok(not Gambits._fits(g, {"if": "shelves-under", "n": 85}, about) and not Gambits._fits(g, {"if": "shelves-over", "n": 60}, about), "but not for a price that moves")
