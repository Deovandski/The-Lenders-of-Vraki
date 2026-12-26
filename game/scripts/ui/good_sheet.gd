class_name GoodSheet
extends Sheet
## One good of the market: its price and why it goes where it goes, buying and
## selling, what it costs in each region, and the clients who could get the
## comparative advantage in it.
##
##   GoodSheet.open(over, "iron")

const PARTS := [0.1, 0.5, 1.0]

var id := ""
var _chart: ChartCard


static func open(over: Node, good: String) -> Modal:
	var s := GoodSheet.new()
	s.id = good
	var m := Modal.open(over, [Ui.row([Glyph.of(MarketSheet.sign_of(good), 24.0, Ui.GOLD), Ui.title(Market.name_of(good))]), s], true)
	m.body.add_child(Ui.main_button(Words.say("Close"), m.close))
	return m


func shape() -> Variant:
	var g := Game.g
	return [Market.holders(g, id), Grants.all_of(g).size(), (Market.of(g).past[id] as Array).size(), _months(), Market.held(g, id) > 0.0, Market.room(g, id) > 0.0, Market.can_word(g, id), Market.can_buy(g, id), Market.bonus(g, id) > 0.0, Lending.terms_allowed(g), Market.of(g).words.has(id)]


static func _months() -> int:
	return int(Game.g.day) / 30


func build() -> void:
	var g := Game.g
	add_theme_constant_override("separation", 10)
	add_child(_price())
	add_child(_deals())
	add_child(_regions())
	add_child(_clients())
	add_child(_court())


# ---------------------------------------------------------------- the price

func _price() -> Control:
	var g := Game.g
	var fixed := Market.steady(id)
	var e := Market.good(id)
	# i18n: The unit a price is for: 12 Pearls for a liter
	var unit: String = {"kg": Words.say("for a kilo"), "L": Words.say("for a liter")}.get(e.unit, Words.say("each"))
	var amount := money(func() -> float: return Market.usual(g, id) * (1.0 if fixed else Market.index(g, id)), 22)
	amount.add_child(Ui.label(unit, 13, Ui.DIM))
	var change := said(func() -> String: return Words.say("Steady") if fixed and Market.bonus(g, id) <= 0.0 else Effects.change(Market.index(g, id) - 1.0), 16, Ui.DIM, "bold")
	live(func() -> void: change.add_theme_color_override("font_color", MarketSheet.change_color(Market.index(g, id))))
	var to := Market.heading(g, id)
	var at := Market.pressure(g, id)
	var tone := "good" if absf(to / at - 1.0) > 0.08 else ""
	var chips := Chip.row(_steady_chips(to, tone) if fixed else [Chip.make("trade-heading", Effects.change(to - 1.0), tone)])
	for why: Dictionary in Market.reasons(g, id):
		chips.add_child(reason_chip(why, fixed))
	_chart = ChartCard.make("crate", Words.say("Shelves"), Words.say("How much there was at the end of every month, of what people need. Forway pays more for it under {low}.", {"low": Words.percent(float(Market.rules().steady.short))}), 120.0) if fixed else ChartCard.make("chart", Words.say("Price"), Words.say("The price at the end of every month, against the usual one. The most the Prosperity Treaty allows is {most}.", {"most": Words.percent(float(Market.rules().price.most))}), 120.0)
	_chart.show_data(_past())
	return Ui.column([Ui.row([amount, Ui.gap(), change]), chips, _chart], 8)


## What a steady price has beside it: how full the shelves are and will be, what
## Forway pays on top, and the next board.
func _steady_chips(to: float, tone: String) -> Array:
	var g := Game.g
	var out: Array = [Chip.make("trade-steady"), chip("trade-shelves", func() -> String: return Words.percent(roundf(Market.shelves(g, id) * 100.0) / 100.0)), Chip.make("trade-shelves-to", Words.percent(roundf(100.0 / to) / 100.0), tone)]
	if Market.bonus(g, id) > 0.0:
		out.append(chip("trade-bonus", func() -> String: return Effects.change(Market.bonus(g, id))))
	var step := Market.next_step(g, id) - 1.0
	# i18n: On a chip about Forway's next price board: this price won't change
	out.append(Chip.of({"kind": "trade-next-board", "value": Words.say("Same price") if step < 0.005 else Effects.change(step), "until": Market.next_board(g)}))
	return out


func _past() -> Dictionary:
	var past := Market.months(Game.g, id)
	var fixed := Market.steady(id)
	var days: Array = []
	for i in past.size():
		days.append((_months() - (past.size() - 1 - i)) * 30)
	return {"form": "line", "days": days, "unit": "percent", "low": 40.0, "most": 200.0, "limits": [{"at": 100.0, "name": Words.say("Enough") if fixed else Words.say("Usual")}],
		"lines": [{"name": Words.say("Shelves") if fixed else Words.say("Price"), "color": Ui.GOLD, "values": past, "wash": true}]}


## Why the price goes where it goes. Neither up nor down is good by itself, so
## the colour only says which. For a steady good it's what goes on the shelves.
static func reason_chip(why: Dictionary, fixed := false) -> Chip:
	var what := {"value": Effects.change(exp(float(why.n) * (-1.0 if fixed else 1.0)) - 1.0), "tone": "warn" if why.n > 0.0 else "neutral"}
	if why.id == "event":
		var v := Market.event(why.event)
		what.merge({"icon": v.icon, "name": Words.of(v.name), "about": Words.of(v.about)})
	else:
		what.kind = "trade-" + str(why.id)
	if why.has("until"):
		what.until = why.until
	return Chip.of(what)


# ---------------------------------------------------------------- buying and selling

func _deals() -> Control:
	var g := Game.g
	var chips := Chip.row([])
	var pieces: Array = [chips]
	if Market.held(g, id) > 0.0:
		chips.add_child(money_chip("trade-held", func() -> float: return Market.value(g, id)))
		chips.add_child(chip("trade-gain", func() -> String: return Effects.change(Market.brings(g, id, INF) / Market.paid(g, id) - 1.0) if Market.paid(g, id) > 0.0 else "", "good" if Market.gain(g, id) > 0.0 else "bad"))
	if Market.room(g, id) <= 0.0:
		pieces.append(Ui.text(Words.say("To buy it, open an office in a region that makes it."), 14, Ui.DIM))
	else:
		chips.add_child(chip("trade-room", func() -> String: return Words.percent(roundf(Market.share(g, id) * 100.0) / 100.0)))
		if not Market.can_buy(g, id):
			pieces.append(Ui.text(Words.say("There isn't enough of it for everybody, so nobody may put it in their barns today."), 14, Ui.DIM))
		pieces.append(_parts(true))
	if Market.held(g, id) > 0.0:
		pieces.append(_parts(false))
	return Ui.card(pieces)


func _parts(buys: bool) -> Control:
	var row := Ui.row([], 6)
	for part: float in PARTS:
		var held := part
		# i18n: Buttons to buy goods: a tenth, half, or all of what fits in the barns
		var words: String = {0.1: Words.say("Buy a tenth"), 0.5: Words.say("Buy half"), 1.0: Words.say("Fill the barns")}[part] if buys else {0.1: Words.say("Sell a tenth"), 0.5: Words.say("Sell half"), 1.0: Words.say("Sell it all")}[part]
		var b := Act.make(words, func() -> void:
			if Game.act(func() -> bool: return Market.buy(Game.g, id, held) if buys else Market.sell(Game.g, id, INF if held == 1.0 else held)):
				Sound.play("lend" if buys else "collect")
		, [], Color("2f5a41") if not buys else Ui.RAISED)
		live(func() -> void:
			var sum := Market.cost(Game.g, id, held) if buys else Market.brings(Game.g, id, INF if held == 1.0 else held)
			b.show_marks([{"pearls": sum, "value": Ui.short(sum)}])
			b.disabled = sum < 1.0 or (buys and (Lending.free_money(Game.g) < sum or not Market.can_buy(Game.g, id)))
			b.queue_redraw())
		row.add_child(b)
	return row


# ---------------------------------------------------------------- where

func _regions() -> Control:
	var g := Game.g
	var who := Market.holders(g, id)
	var best := Chip.row([Chip.make("trade-advantage")])
	for r: String in who:
		best.add_child(Chip.of({"icon": "star", "name": Vraki.region_short(r), "tone": "good", "about": Words.say("The {region} has the comparative advantage in this good.", {"region": Vraki.region_name(r)})}))
	return Fold.make("good-regions", Words.say("What it costs in each region"), func() -> Array:
		return [best] + Vraki.regions().map(func(r: Dictionary) -> Control:
			var price := Market.price_in(Game.g, id, r.id)
			var dot := Ui.ball(15)
			dot.pearls = price
			return Ui.row([Glyph.of("star" if r.id in who else "boot", 14.0, Ui.GOOD if r.id in who else Ui.DIM), Ui.text(Vraki.region_name(r.id), 14), dot, Ui.label(Ui.short(price), 14, Ui.INK_LIGHT, "bold")])),
		[Chip.of({"icon": "star", "value": str(who.size())})], "pin")


# ---------------------------------------------------------------- comparative advantage

func _clients() -> Control:
	var g := Game.g
	var running := Grants.all_of(g).filter(func(e: Dictionary) -> bool: return e.good == id)
	return Fold.make("good-clients", Words.say("Comparative advantage"), func() -> Array:
		var out: Array = running.map(MarketSheet.grant_card)
		var could := Grants.clients(Game.g, id)
		if Grants.all_of(Game.g).size() >= Grants.most(Game.g):
			out.append(Ui.text(Words.say("Forway won't hear of another one. More offices make room for more."), 14, Ui.DIM))
		elif could.is_empty():
			out.append(Ui.text(Words.say("None of your other borrowers lives from it today."), 14, Ui.DIM))
		else:
			out.append(Ui.text(Words.say("Talk Forway into it for one of these. They borrow for five years, and pay every month."), 13, Ui.DIM))
			out += could.map(_client)
		return out, [Chip.of({"icon": "people", "value": str(Grants.clients(g, id).size())})], "star")


func _client(c: Dictionary) -> Control:
	var g := Game.g
	var costs := Grants.influence(c.region, c.new)
	var stake := Grants.stake(g, c.town)
	var needs := Chip.row([Chip.make("grant-new" if c.new else "grant-in"), Chip.of({"kind": "grant-stake", "pearls": stake, "value": Ui.short(stake)})])
	for court: String in costs:
		var enough := Influence.of(g, court) >= float(costs[court])
		needs.add_child(Chip.of({"icon": "tower" if court == "forway" else "crown", "name": Vraki.town_name(court), "value": Words.say("{n} of {all}", {"n": int(Influence.of(g, court)), "all": int(costs[court])}), "tone": "good" if enough else "bad", "about": Words.say("How much influence you have there, and how much this takes. Buy more on Forway's page.")}))
	var buttons := Ui.row([], 6)
	for terms: String in Lending.terms_allowed(g):
		var held := terms
		var brings := Grants.month_of(g, id, c.town, c.new, terms)
		var b := Act.make(BackerCard.lane_name(terms), func() -> void:
			if Game.act(func() -> bool: return Grants.win(Game.g, id, c, held)):
				Sound.play("lend")
		, [{"pearls": brings, "value": Ui.short(brings)}, {"icon": "clock", "value": VrakiDate.brief(30)}], Color(Ui.lane_color(terms), 1.0).darkened(0.55))
		b.disabled = not Grants.can_win(g, c)
		buttons.add_child(b)
	return Ui.card([MarketSheet.client_line(c), needs, buttons])


# ---------------------------------------------------------------- a word at court

func _court() -> Control:
	var g := Game.g
	var court := Market.court(g, id)
	var costs := float(Market.rules().word.cost)
	var fixed := Market.steady(id)
	return Fold.make("good-court", Words.say("A word at court"), func() -> Array:
		var out: Array = [Ui.text(Words.say("Somebody important sends it here for a year, or somewhere else. The price stays, but the shelves fill or empty. People get angry with whoever empties them."), 13, Ui.DIM) if fixed else Ui.text(Words.say("Somebody important says something about it, and for a year people pay more for it, or less."), 13, Ui.DIM)]
		var row := Ui.row([], 6)
		for up: bool in [true, false]:
			var words := (Words.say("Send it elsewhere") if up else Words.say("Send more of it here")) if fixed else (Words.say("Make it dearer") if up else Words.say("Make it cheaper"))
			var by := float(Market.rules().word.by) * (1.0 if up != fixed else -1.0)
			var marks: Array = [{"icon": "crown", "value": "−%d" % int(costs)}, {"icon": "up" if up != fixed else "down", "value": Effects.change(exp(by) - 1.0)}]
			if up and fixed:
				marks.append({"icon": "flame", "value": "+"})
			var b := Act.make(words, func() -> void:
				if Game.act(func() -> bool: return Market.word(Game.g, id, up)):
					Sound.play("page")
			, marks)
			b.disabled = not Market.can_word(Game.g, id)
			row.add_child(b)
		return out + [row], [Chip.of({"icon": "crown", "name": Vraki.town_name(court), "value": str(int(Influence.of(g, court))), "tone": "warn" if Influence.of(g, court) >= costs else "", "about": Words.say("Your influence there, of the {n} this takes.", {"n": int(costs)})})], "crown")
