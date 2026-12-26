class_name Market
extends RefCounted
## Goods that the four regions trade, and what they cost today (white paper
## 26). What is traded and who has the comparative advantage in it comes from
## Vraki Atlas (world/trade.json), and how the prices move from
## data/market.json: the seasons, how the towns do, robbers on the roads, what
## you do yourself, and some chance.
##
##   Market.index(g, "iron")            1.0 is the usual price
##   Market.reasons(g, "iron")          why it goes where it goes
##   Market.buy(g, "iron", 0.1)         a tenth of all you may hold
##
## There are two kinds of prices (white paper 27). A moving price goes where the
## reasons push it. A steady one is on Forway's board and stays there for a
## hundred years: the same reasons fill and empty the shelves instead, and when
## too little is there, Forway pays whoever brings some a little on top.
##
## Kept in `g.market`, from the first month it's open:
##   p       good -> its price as a share of the usual one. For a steady good,
##           what the price would be if nobody held it: shelves() reads it
##   past    good -> the last months of it, in percent
##   hold    good -> {q: what it's worth at the usual price, c: what it cost}
##   push    good -> what your own deals did to the price, and fades
##   words   good -> {by, till}: a word at court
##   events  [{id, good, till}]
##   holders good -> regions that keep the advantage in this game, on top of
##           the Atlas's
##   made    what all the deals brought together
##
## It reads the game, and nothing in the game reads it: a house that never
## opens the market plays the same without it. Its dice are its own.


static func rules() -> Dictionary:
	return Db.data("market")


## Empty when the Atlas has no trade yet, and then there is no market.
static func lore() -> Dictionary:
	return Db.world("trade") if FileAccess.file_exists("res://world/trade.json") else {}


static func goods() -> Array:
	return lore().get("goods", [])


static func good(id: String) -> Dictionary:
	for e: Dictionary in goods():
		if e.id == id:
			return e
	return {}


static func name_of(id: String) -> String:
	return Words.named(str(good(id).get("name", id)))


static func is_open(g: Dictionary) -> bool:
	return int(g.day) >= int(rules().from) and not goods().is_empty()


static func of(g: Dictionary) -> Dictionary:
	if not g.has("market"):
		g.market = {"p": {}, "past": {}, "hold": {}, "push": {}, "words": {}, "events": [], "holders": {}, "made": 0.0}
	if (g.market.p as Dictionary).is_empty():
		for i in int(rules().price.before):
			_turn(g, i - int(rules().price.before))
	# A good that the Atlas got since the last time.
	for e: Dictionary in goods():
		if not g.market.p.has(e.id):
			g.market.p[e.id] = 1.0
			g.market.past[e.id] = [100]
	return g.market


static func dice(g: Dictionary, what: String, turn := 0) -> float:
	var d := RandomNumberGenerator.new()
	d.seed = hash([g.name, int(g.day), int(g.rng), "market", what, turn])
	return d.randf()


# ---------------------------------------------------------------- who makes it

## The regions with the comparative advantage in a good, in this game.
static func holders(g: Dictionary, id: String) -> Array:
	var out: Array = (good(id).get("holders", []) as Array).duplicate()
	for r: String in g.get("market", {}).get("holders", {}).get(id, []):
		if not r in out:
			out.append(r)
	for e: Dictionary in Grants.all_of(g):
		if e.good == id and not e.region in out:
			out.append(e.region)
	return out


## The towns where you can buy it: your offices in the regions that make it.
## A border town counts in both of its regions (Lore, Economy).
static func makers(g: Dictionary, id: String) -> Array:
	var who := holders(g, id)
	return (g.towns as Dictionary).keys().filter(func(t: String) -> bool: return (Vraki.town(t).regions as Array).any(func(r: String) -> bool: return r in who))


static func carry(tier: int, from: String, to: String) -> float:
	if from == to:
		return 0.0
	for r: Dictionary in lore().get("routes", []):
		if (r.from == from and r.to == to) or (r.from == to and r.to == from):
			return float(r.costs[tier - 1])
	return 0.0


## What one of it costs in a region today: the price where it's made, and the
## way from the nearest region that makes it.
static func price_in(g: Dictionary, id: String, region: String) -> float:
	var e := good(id)
	var way := INF
	for h: String in holders(g, id):
		way = minf(way, carry(int(e.tier), h, region))
	return usual(g, id) * (1.0 if steady(id) else index(g, id)) + way


# ---------------------------------------------------------------- steady prices

## Is it on Forway's board? The Atlas says so; a good without the word moves.
static func steady(id: String) -> bool:
	return good(id).get("prices", "") == "steady"


## The price on the board in a year, in Pearls. A moving good has its usual one.
static func board(id: String, year: int) -> float:
	var price := float(good(id).price)
	var b: Dictionary = lore().get("prices", {})
	if b.is_empty() or not steady(id):
		return price
	return maxf(1.0, roundf(price * pow(1.0 + float(b.rise), floorf((year - float(b.since)) / float(b.years)))))


## The year whose board hangs in the markets on a day: a new one goes up at the
## gathering in Paulin, so before it the last year's still counts.
static func board_year(day: int) -> int:
	return VrakiDate.first_year() + floori(float(day - VrakiDate.gathering_day()) / VrakiDate.YEAR)


static func usual(g: Dictionary, id: String) -> float:
	return board(id, board_year(int(g.day)))


## The day the next board goes up, or 0 while the Atlas has none.
static func next_board(g: Dictionary) -> int:
	var b: Dictionary = lore().get("prices", {})
	if b.is_empty():
		return 0
	var years := int(b.years)
	var turns := floori(float(board_year(int(g.day)) - int(b.since)) / years) + 1
	return VrakiDate.start_of(int(b.since) + turns * years) + VrakiDate.gathering_day()


## What the next board does to a price: 1.2 is a fifth more.
static func next_step(g: Dictionary, id: String) -> float:
	return board(id, board_year(next_board(g))) / usual(g, id) if next_board(g) > 0 else 1.0


## How full the shelves are with a steady good: 1.0 is enough for everybody.
static func shelves(g: Dictionary, id: String) -> float:
	return 1.0 / pressure(g, id)


## What Forway pays on top of the board's price, to whoever brings some while
## there is too little.
static func bonus(g: Dictionary, id: String) -> float:
	return _bonus(pressure(g, id)) if steady(id) else 0.0


static func _bonus(at: float) -> float:
	var s: Dictionary = rules().steady
	return clampf((float(s.short) - 1.0 / at) * float(s.pays), 0.0, float(s.most))


## Nobody may fill their barns with a steady good while Forway pays extra for it.
static func can_buy(g: Dictionary, id: String) -> bool:
	return is_open(g) and not good(id).is_empty() and bonus(g, id) <= 0.0


## A new board goes up: what you hold and what your clients pay goes with it.
static func _new_board(g: Dictionary) -> void:
	var was := board_year(int(g.day) - 30)
	var now := board_year(int(g.day))
	var yours := false
	for e: Dictionary in goods() if was != now else []:
		var id := str(e.id)
		var by := board(id, now) / board(id, was)
		if is_equal_approx(by, 1.0):
			continue
		if g.market.hold.has(id):
			g.market.hold[id].q = float(g.market.hold[id].q) * by
			yours = true
		for x: Dictionary in Grants.all_of(g):
			if x.good == id:
				x.pays = float(x.pays) * by
				yours = true
	if yours:
		News.add(g, "good", "trade-board", {"year": VrakiDate.year(next_board(g))})


# ---------------------------------------------------------------- the price

## What you get for it today, as a share of the usual price.
static func index(g: Dictionary, id: String) -> float:
	return 1.0 + bonus(g, id) if steady(id) else pressure(g, id)


## Where the reasons and your own deals have pushed it. For a moving good that
## is the price.
static func pressure(g: Dictionary, id: String) -> float:
	return _within(float(of(g).p.get(id, 1.0)) * (1.0 + float(g.market.push.get(id, 0.0))))


static func _within(v: float) -> float:
	return clampf(v, float(rules().price.least), float(rules().price.most))


## Where the price is heading: 1.0, times every reason. For a steady good, the
## shelves are heading for one over this.
static func heading(g: Dictionary, id: String) -> float:
	return _heading(reasons(g, id))


static func _heading(why: Array) -> float:
	return _within(exp(why.reduce(func(sum: float, e: Dictionary) -> float: return sum + (float(e.n) if e.id != "you" else 0.0), 0.0)))


## Why a price goes where it goes: [{id, n, …}], the strongest first. `n` is
## how hard it pushes: 0.1 is about a tenth dearer.
static func reasons(g: Dictionary, id: String, state := {}) -> Array:
	var r: Dictionary = rules().reasons
	var e := good(id)
	var who := holders(g, id)
	var here := state if not state.is_empty() else regions_now(g)
	var out: Array = []
	if e.has("season"):
		var now: bool = VrakiDate.month(int(g.day))[2] == e.season
		out.append({"id": "season" if now else "no-season", "n": float(r.season[0 if now else 1])})
	var made := 0.0
	var bought := 0.0
	var roads := 0.0
	var shut := 0.0
	var others := 0
	for region: String in here:
		if region in who:
			made += here[region].well / who.size()
			roads += here[region].roads / who.size()
			shut += here[region].shut / who.size()
		else:
			bought += here[region].well
			others += 1
	out.append({"id": "makers", "n": -made * float(r.makers)})
	out.append({"id": "buyers", "n": bought / maxi(1, others) * float(r.buyers)})
	out.append({"id": "roads", "n": roads * float(r.roads)})
	out.append({"id": "closed", "n": minf(float(r.closed_most), shut * float(r.closed))})
	out.append({"id": "holders", "n": -float(r.holders) * maxi(0, who.size() - (e.holders as Array).size())})
	var said: Dictionary = g.market.words.get(id, {}) if g.has("market") else {}
	if int(said.get("till", 0)) > int(g.day):
		out.append({"id": "word", "n": float(said.by), "until": int(said.till)})
	for v: Dictionary in g.market.events if g.has("market") else []:
		if v.good == id and int(v.till) > int(g.day):
			out.append({"id": "event", "event": v.id, "n": float(event(v.id).get("by", 0.0)), "until": int(v.till)})
	if steady(id) and next_step(g, id) > 1.0 and next_board(g) - int(g.day) <= int(rules().steady.hoards_days):
		out.append({"id": "board", "n": float(rules().steady.hoards), "until": next_board(g)})
	out.append({"id": "you", "n": float(g.get("market", {}).get("push", {}).get(id, 0.0))})
	out = out.filter(func(x: Dictionary) -> bool: return absf(x.n) >= 0.01)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.n) > absf(b.n))
	return out


static func event(id: String) -> Dictionary:
	for v: Dictionary in rules().events.all:
		if v.id == id:
			return v
	return {}


## How each region does today: `well` -1 to 1, by how your own towns there do
## and how much of the region you lend to; `roads` 0 to 1, by the factions that
## rob people; `shut` the towns with Forway's battalion in them.
static func regions_now(g: Dictionary) -> Dictionary:
	var out := {}
	var year := VrakiDate.year(int(g.day))
	for region: Dictionary in Vraki.regions():
		out[region.id] = {"well": 0.0, "roads": 0.0, "shut": 0.0, "offices": 0, "towns": 0}
	for t: Dictionary in Vraki.lending_towns():
		var at: Dictionary = out[t.region]
		at.towns += 1
		at.roads += _robbers(g, t.id, year)
		if int(g.closed.get(t.id, 0)) > int(g.day):
			at.shut += 1.0
		if g.towns.has(t.id):
			at.offices += 1
			at.well += clampf(float(g.towns[t.id].loyalty) + (10.0 - float(g.towns[t.id].strain)) / 30.0, -1.0, 1.0)
	for id: String in out:
		var at: Dictionary = out[id]
		at.roads = at.roads / maxi(1, at.towns)
		if at.offices > 0:
			at.well = clampf(at.well / at.offices - Forway.ire(g, id) / 100.0, -1.0, 1.0) * sqrt(float(at.offices) / at.towns)
	return out


static func _robbers(g: Dictionary, town: String, _year: int) -> float:
	for h: Array in Rivals.factions_in(g, town):   # the strongest first
		if h[0] in rules().robbers:
			return minf(1.0, float(h[1]) / 3.0)
	return 0.0


# ---------------------------------------------------------------- a month

static func month(g: Dictionary) -> void:
	if not is_open(g):
		return
	var m := of(g)
	_turn(g)
	_new_board(g)
	for id: String in m.hold.keys():
		var h: Dictionary = m.hold[id]
		h.q = float(h.q) * (1.0 - float(rules().rots.get(id, 0.0)))
	for id: String in m.push.keys():
		m.push[id] = float(m.push[id]) * (1.0 - float(rules().trade.settles))
		if absf(m.push[id]) < 0.002:
			m.push.erase(id)
	for id: String in m.words.keys():
		if int(m.words[id].till) <= int(g.day):
			m.words.erase(id)
	Grants.month(g)


## Every price takes a step. `turn`: which one, for the months before the
## market opened.
static func _turn(g: Dictionary, turn := 0) -> void:
	var m: Dictionary = g.market
	var r: Dictionary = rules().price
	m.events = m.events.filter(func(v: Dictionary) -> bool: return int(v.till) > int(g.day))
	var here := regions_now(g)
	for e: Dictionary in goods():
		var id := str(e.id)
		if turn == 0 and dice(g, "event " + id) < float(rules().events.chance):
			_happens(g, id)
		var now := float(m.p.get(id, 1.0))
		var to := log(_heading(reasons(g, id, here)))
		# Two dice together: a small step is likelier than a big one.
		var chance := (dice(g, id, turn) + dice(g, id + "+", turn) - 1.0) * float(r.wobble) * 2.4
		m.p[id] = _within(exp(lerpf(log(now), to, float(r.pull)) + chance))
		var past: Array = m.past.get_or_add(id, [])
		past.append(roundi(index_of(m, id) * 100.0))
		while past.size() > int(r.keeps):
			past.pop_front()


## The last months, in percent: of the usual price, or of full shelves.
static func months(g: Dictionary, id: String) -> Array:
	var past: Array = of(g).past.get(id, [])
	return past.map(func(v: float) -> int: return roundi(10000.0 / v)) if steady(id) else past


static func index_of(m: Dictionary, id: String) -> float:
	return _within(float(m.p[id]) * (1.0 + float(m.push.get(id, 0.0))))


## Something nobody saw coming. One at a time for each good.
static func _happens(g: Dictionary, id: String) -> void:
	if (g.market.events as Array).any(func(v: Dictionary) -> bool: return v.good == id):
		return
	var could: Array = rules().events.all.filter(func(v: Dictionary) -> bool: return v.group == "" or id in rules().groups[v.group])
	var v: Dictionary = could[int(dice(g, "which " + id) * could.size())]
	var long := int(lerpf(float(v.months[0]), float(v.months[1]) + 1.0, dice(g, "long " + id)))
	g.market.events.append({"id": v.id, "good": id, "till": int(g.day) + long * 30})
	if held(g, id) > 0.0 or Grants.all_of(g).any(func(x: Dictionary) -> bool: return x.good == id):
		News.add(g, "good" if float(v.by) > 0.0 else "bad", "trade-event", {"good": id, "event": v.id})


# ---------------------------------------------------------------- buying and selling

## What you have of it, at the usual price.
static func held(g: Dictionary, id: String) -> float:
	return float(g.get("market", {}).get("hold", {}).get(id, {}).get("q", 0.0))


## What it cost you.
static func paid(g: Dictionary, id: String) -> float:
	return float(g.get("market", {}).get("hold", {}).get(id, {}).get("c", 0.0))


## What it's worth today.
static func value(g: Dictionary, id: String) -> float:
	return held(g, id) * index(g, id)


## Everything in your barns, today.
static func stock(g: Dictionary) -> float:
	return (g.get("market", {}).get("hold", {}) as Dictionary).keys().reduce(func(sum: float, id: String) -> float: return sum + value(g, id), 0.0)


## How much of it you may hold, at the usual price: what the towns that make it
## can put aside for you. Bigger offices, more of it.
static func room(g: Dictionary, id: String) -> float:
	var sum := 0.0
	for t: String in makers(g, id):
		sum += Lending.unit(g, t) * (g.towns[t].shops as Array).size()
	return sum * float(rules().trade.room)


## 0 to 1: how full your barns are with it.
static func share(g: Dictionary, id: String) -> float:
	var most := room(g, id)
	return minf(1.0, held(g, id) / most) if most > 0.0 else (1.0 if held(g, id) > 0.0 else 0.0)


## What you made with it so far, if you sold today: 0.2 is a fifth more than it
## cost.
static func gain(g: Dictionary, id: String) -> float:
	return value(g, id) / paid(g, id) - 1.0 if paid(g, id) > 0.0 else 0.0


## How much a deal of this share of the room would be, at the usual price.
static func _size(g: Dictionary, id: String, part: float, buys: bool) -> float:
	var most := room(g, id)
	return maxf(0.0, minf(most * part, most - held(g, id))) if buys else minf(held(g, id), (most if most > 0.0 else held(g, id)) * part)


## Your own deal moves the price, so all of it costs what the middle does.
static func _deal(g: Dictionary, id: String, q: float, buys: bool) -> float:
	var t: Dictionary = rules().trade
	var most := room(g, id)
	var by := float(t.moves) * (q / most if most > 0.0 else 1.0) * (1.0 if buys else -1.0)
	var push := float(of(g).push.get(id, 0.0))
	var at := _within(float(g.market.p[id]) * (1.0 + push + by / 2.0))
	if steady(id):
		at = 1.0 if buys else 1.0 + _bonus(at)
	return q * at * (1.0 + (float(t.fee) if buys else -float(t.fee)))


static func _pushed(g: Dictionary, id: String, q: float, by: float) -> void:
	var most := room(g, id)
	g.market.push[id] = clampf(float(g.market.push.get(id, 0.0)) + by * float(rules().trade.moves) * (q / most if most > 0.0 else 1.0), -0.5, 0.5)


## What a share of the room costs today.
static func cost(g: Dictionary, id: String, part: float) -> float:
	return _deal(g, id, _size(g, id, part, true), true)


## What selling a share of the room brings today.
static func brings(g: Dictionary, id: String, part: float) -> float:
	return _deal(g, id, _size(g, id, part, false), false)


static func buy(g: Dictionary, id: String, part: float) -> bool:
	if not can_buy(g, id):
		return false
	var q := _size(g, id, part, true)
	if q < 0.5 or not Lending._spend(g, _deal(g, id, q, true), "out:goods"):
		return false
	# _spend() took what _deal() says, and the price moves after that.
	var h: Dictionary = g.market.hold.get_or_add(id, {"q": 0.0, "c": 0.0})
	h.c = float(h.c) + _deal(g, id, q, true)
	h.q = float(h.q) + q
	_pushed(g, id, q, 1.0)
	g.stats.goods_bought = int(g.stats.get("goods_bought", 0)) + 1
	return true


## `b`: the steward who sells it, and takes a share of the profit.
static func sell(g: Dictionary, id: String, part: float, b := {}) -> bool:
	var q := _size(g, id, part, false) if held(g, id) > 0.0 else 0.0
	if q <= 0.0:
		return false
	var h: Dictionary = g.market.hold[id]
	var got := _deal(g, id, q, false)
	var cost_ := float(h.c) * q / float(h.q)
	var profit := got - cost_
	# What it cost comes back, and only the rest was earned or lost.
	Ledger.add(g, "in:goods-back", cost_)
	Ledger.add(g, "in:goods", profit)
	Ledger.add(g, "out:goods-lost", -profit)
	g.money = float(g.money) + minf(got, cost_)
	if profit > 0.0:
		var region := _sold_in(g, id)
		var mine := profit if b.is_empty() else Stewards.hands_over(g, b, profit)
		Forway.earn(g, mine, region, float(rules().trade.tax))
		Ledger.add(g, "r:" + region, mine)
		profit = mine
	g.market.made = float(g.market.made) + profit
	h.c = float(h.c) - cost_
	h.q = float(h.q) - q
	if float(h.q) < 0.5:
		g.market.hold.erase(id)
	_pushed(g, id, q, -1.0)
	g.stats.goods_sold = int(g.stats.get("goods_sold", 0)) + 1
	return true


## The region that taxes a sale: one that makes it, where you have an office.
static func _sold_in(g: Dictionary, id: String) -> String:
	var towns := makers(g, id)
	return str(Vraki.town(towns[0]).region) if not towns.is_empty() else str(holders(g, id)[0])


## An heir gets the same share of the goods as of the money.
static func inherit(g: Dictionary, share_: float) -> void:
	for h: Dictionary in g.get("market", {}).get("hold", {}).values():
		h.q = float(h.q) * share_
		h.c = float(h.c) * share_


# ---------------------------------------------------------------- a word at court

## The court that could help with a good: of a region that makes it, where you
## have the most to say.
static func court(g: Dictionary, id: String) -> String:
	var who := holders(g, id)
	who.sort_custom(func(a: String, b: String) -> bool: return Influence.of(g, a) > Influence.of(g, b))
	return who[0]


static func can_word(g: Dictionary, id: String) -> bool:
	return is_open(g) and Influence.of(g, court(g, id)) >= float(rules().word.cost) and not of(g).words.has(id)


## Makes a good dearer or cheaper for a year. A steady one gets scarce or
## plentiful instead, and people don't forgive whoever emptied the shelves.
static func word(g: Dictionary, id: String, up: bool) -> bool:
	if not can_word(g, id):
		return false
	Influence.add(g, court(g, id), -float(rules().word.cost))
	if up and steady(id):
		Forway.offend(g, court(g, id), float(rules().word.ire))
	g.market.words[id] = {"by": float(rules().word.by) * (1.0 if up else -1.0), "till": int(g.day) + int(rules().word.days)}
	return true


# ---------------------------------------------------------------- a steward who trades

static func level(b: Dictionary) -> int:
	return int(b.get("trade", 0))


static func lesson(b: Dictionary) -> Dictionary:
	return rules().training.levels[level(b) - 1] if level(b) > 0 else {}


## What the next lesson costs: some months of what their towns bring.
static func train_cost(g: Dictionary, seat: String) -> float:
	var b: Dictionary = g.stewards[seat]
	if level(b) >= (rules().training.levels as Array).size():
		return 0.0
	var month_ := 0.0
	for id: String in Stewards.towns_of(g, seat):
		month_ += Lending.unit(g, id) * (g.towns[id].shops as Array).size() * (pow(1.0 + Lending.rate("neutral", id), 30.0) - 1.0)
	return roundf(maxf(Lending.clerk_cost(g, seat), month_) * float(rules().training.levels[level(b)].price))


static func can_train(g: Dictionary, seat: String) -> bool:
	var b: Dictionary = Stewards.all_of(g).get(seat, {})
	return is_open(g) and not b.is_empty() and not b.has("learns") and level(b) < (rules().training.levels as Array).size()


## You pay for the lessons, and they know it some months later.
static func train(g: Dictionary, seat: String) -> bool:
	if not can_train(g, seat) or not Lending._spend(g, train_cost(g, seat), "out:training"):
		return false
	var b: Dictionary = g.stewards[seat]
	b.learns = int(g.day) + int(rules().training.levels[level(b)].days)
	return true


## A trained steward can be told to leave the market to you.
static func let_trade(g: Dictionary, seat: String, yes: bool) -> void:
	if yes:
		g.stewards[seat].erase("no_trade")
	else:
		g.stewards[seat].no_trade = true


## Lessons go on while the game is closed.
static func _learn(g: Dictionary, b: Dictionary) -> void:
	if b.has("learns") and int(g.day) >= int(b.learns):
		b.erase("learns")
		b.trade = level(b) + 1
		Stewards._wrote(g, b, "trade-learned", {"n": int(b.trade)})


## The heir of a steward learned most of it at home.
static func follow(old: Dictionary, new: Dictionary) -> void:
	if level(old) > 1:
		new.trade = level(old) - 1


## The city whose steward trades for a region: the best trained one, or "".
static func trader(g: Dictionary, region: String) -> String:
	var best := ""
	for seat: String in Stewards.all_of(g):
		var b: Dictionary = g.stewards[seat]
		if level(b) > 0 and not b.has("no_trade") and Vraki.town(seat).region == region and (best == "" or level(b) > level(g.stewards[best])):
			best = seat
	return best


## Can they do this kind of decision? "trade" from the first lesson on, "grant"
## (renewing a client's) from the last.
static func knows(b: Dictionary, kind: String) -> bool:
	return level(b) > 0 and (kind == "trade" or lesson(b).get("renews", false))


## The goods a city's steward trades today: those their own region makes best.
static func traded_by(g: Dictionary, seat: String) -> Array:
	var region := str(Vraki.town(seat).region)
	if not is_open(g) or trader(g, region) != seat:
		return []
	return goods().map(func(e: Dictionary) -> String: return e.id).filter(func(id: String) -> bool: return region in holders(g, id))


## The clients' grants in their last year that a city's steward looks after.
static func renewed_by(g: Dictionary, seat: String) -> Array:
	if not is_open(g) or not knows(g.stewards[seat], "grant") or trader(g, str(Vraki.town(seat).region)) != seat:
		return []
	return Grants.all_of(g).filter(func(x: Dictionary) -> bool: return Stewards.seat_of(g, x.town) == seat and Grants.runs_out(g, x))


## Every ten days while the game is open, like the rest of a steward's work.
## A gambit decides first. Where none does, they buy what is cheap against where
## its price is heading, and sell what is dear. Only goods their own region
## makes, and never with the money that the shops need.
static func steward(g: Dictionary, seat: String) -> bool:
	var b: Dictionary = g.stewards[seat]
	_learn(g, b)
	var mine := traded_by(g, seat)
	if mine.is_empty():
		return false
	var did := false
	var here := regions_now(g)
	for id: String in mine:
		var what := Gambits.trade(g, seat, id)
		if what == "":
			what = _judges(g, id, lesson(b), _heading(reasons(g, id, here)))
		match what:
			"sell":
				did = sell(g, id, 0.34, b) or did
			"buy":
				var part := steward_buys(g, seat, id)
				did = (part > 0.0 and buy(g, id, part)) or did
	for x: Dictionary in renewed_by(g, seat):
		if Gambits.grant(g, seat, x) != "let-end":
			did = Grants.renew(g, x) or did
	return did


## What they would do with a good by themselves.
static func _judges(g: Dictionary, id: String, how: Dictionary, to: float) -> String:
	if steady(id):
		return _judges_steady(g, id, how, to)
	var at := index(g, id) / to
	if held(g, id) > 0.0 and (at >= float(how.sells) or (gain(g, id) > 0.06 and at >= 0.99)):
		return "sell"
	return "buy" if at <= float(how.buys) else "leave"


## A steady good is bought before it runs short, and brought to Forway once it
## has. Where nothing is going to run short, it only rots.
static func _judges_steady(g: Dictionary, id: String, how: Dictionary, to: float) -> String:
	var comes := _bonus(to)
	if held(g, id) > 0.0 and (index(g, id) >= float(how.sells) and pressure(g, id) >= to * 0.95 or comes <= 0.0 and pressure(g, id) >= to):
		return "sell"
	return "buy" if can_buy(g, id) and comes >= float(rules().steady.worth_it) else "leave"


## The share of the room they'd buy at once, or 0 where their lessons or the
## money don't reach further.
static func steward_buys(g: Dictionary, seat: String, id: String) -> float:
	var how := lesson(g.stewards[seat])
	if how.is_empty() or room(g, id) <= 0.0 or not can_buy(g, id):
		return 0.0
	var part := minf(0.1, float(how.room) - share(g, id))
	return part if part > 0.001 and cost(g, id, part) <= purse(g) else 0.0


## What a steward may spend on goods: a part of what is free once every shop
## has its loan.
static func purse(g: Dictionary) -> float:
	var loans := 0.0
	for id: String in g.towns:
		loans += Lending.loan_size(g, id) * (g.towns[id].shops as Array).size()
	return maxf(0.0, Lending.free_money(g) - loans) * float(rules().training.purse)
