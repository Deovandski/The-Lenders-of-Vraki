class_name MarketSheet
extends Sheet
## The commodity market on one card over the map: the goods you can trade, the
## clients who have the comparative advantage, and who trades for you. A good
## opens its own page (GoodSheet).
##
##   MarketSheet.open(self)

const PRICE := 74.0


static func open(over: Node) -> Modal:
	var s := MarketSheet.new()
	# i18n: The title of a page: trading in goods such as iron and beer
	var m := Modal.open(over, [Ui.title(Words.say("Market")), s], true)
	m.body.add_child(Ui.main_button(Words.say("Close"), m.close))
	return m


func shape() -> Variant:
	var g := Game.g
	return [_mine(), Grants.all_of(g).map(func(e: Dictionary) -> Array: return [e.n, e.missed, e.new, e.times, Grants.can_renew(g, e)]), VrakiDate.year(int(g.day)), Stewards.all_of(g).values().map(func(b: Dictionary) -> Array: return [Market.level(b), b.has("learns"), b.has("no_trade")])]


## What you hold, and what you could buy today.
static func _mine() -> Array:
	return Market.goods().map(func(e: Dictionary) -> String: return e.id).filter(func(id: String) -> bool: return Market.held(Game.g, id) > 0.0 or Market.room(Game.g, id) > 0.0)


func build() -> void:
	var g := Game.g
	add_theme_constant_override("separation", 10)
	Market.of(g)
	var sums := Chip.row([money_chip("trade-held", func() -> float: return Market.stock(g)), chip("grants", func() -> String: return Words.say("{n} of {all}", {"n": Grants.all_of(g).size(), "all": Grants.most(g)}))])
	add_child(sums)
	for e: Dictionary in Grants.all_of(g):
		if e.missed or Grants.can_renew(g, e):
			add_child(grant_card(e))
	var mine := _mine()
	if mine.is_empty():
		add_child(Ui.text(Words.say("You can buy a good once you have an office in a region that makes it."), 14, Ui.DIM))
	for piece: Control in _kinds(mine):
		add_child(piece)
	var rest: Array = Market.goods().map(func(e: Dictionary) -> String: return e.id).filter(func(id: String) -> bool: return not id in mine)
	if not rest.is_empty():
		# i18n: Above a list of goods from regions where you have no office
		add_child(Fold.make("market-elsewhere", Words.say("Made elsewhere"), func() -> Array: return _kinds(rest), [Chip.of({"icon": "crate", "value": str(rest.size())})], "pin"))
	var calm: Array = Grants.all_of(g).filter(func(e: Dictionary) -> bool: return not e.missed and not Grants.can_renew(g, e))
	if not calm.is_empty():
		# i18n: Above a list of clients to whom Forway gave the comparative advantage in a good
		add_child(Fold.make("market-grants", Words.say("Your clients' grants"), func() -> Array: return calm.map(grant_card), [Chip.of({"icon": "star", "value": str(calm.size())})], "star"))
	if Grants.all_of(g).size() < Grants.most(g):
		add_child(Fold.make("market-could", Words.say("Who could get an advantage"), _could, [], "eye"))
	add_child(Fold.make("market-traders", Words.say("Stewards who trade"), _traders, [], "hat"))
	add_child(Fold.make("market-how", Words.say("How it works"), func() -> Array: return [
		Ui.text(Words.say("You never need the market. The house does well without it, and nothing here goes wrong while you don't look."), 14),
		Ui.text(Words.say("Prices and shelves move once a month: by the seasons, by how the towns do, by robbers on the roads, by what you do yourself, and by chance. Every good says why."), 14),
		Ui.text(Words.say("Forway keeps the prices of everyday food on a board. They stay for a hundred years, and in a bad year there is less on the shelves instead. Fill your barns while there is plenty. When it runs short, Forway pays you more than the price to bring it back."), 14),
		Ui.text(Words.say("Everything else has a price that moves. There is more to win there, and more to lose."), 14),
		Ui.text(Words.say("Buy what is cheaper than where it's heading, and sell it when it got there. Every deal costs a little."), 14),
		Ui.text(Words.say("With influence, Forway gives one of your clients the comparative advantage in a good for five years. They borrow a lot for it, and pay by the price of the good."), 14),
		Ui.text(Words.say("Teach a steward to trade, and they do all of this without you."), 14)], [], "info"))


# ---------------------------------------------------------------- a good

## Some goods, by the two kinds of prices.
func _kinds(ids: Array) -> Array:
	var out: Array = []
	for steady: bool in [true, false]:
		var some := ids.filter(func(id: String) -> bool: return Market.steady(id) == steady)
		if some.is_empty():
			continue
		# While the Atlas has no steady goods there is nothing to tell apart.
		if Market.next_board(Game.g) > 0:
			# i18n: Two headings over lists of goods: those whose price stays, and those whose price goes up and down
			var title := Words.say("Steady prices") if steady else Words.say("Moving prices")
			out.append(Ui.row([Glyph.of("tower" if steady else "chart", 14.0, Ui.GOLD), Ui.label(title, 14, Ui.GOLD, "bold")], 6))
			out.append(Ui.text(Words.say("Forway holds the price. Sell when the shelves are empty.") if steady else Words.say("The price goes up and down. Sell when it's dear."), 13, Ui.DIM))
		out += some.map(_row)
	return out


## One good on one line: its sign, its name, how its price went, and today's.
func _row(id: String) -> Button:
	var b := Ui.button("", func() -> void: GoodSheet.open(Game.get_tree().current_scene, id))
	var line := Control.new()
	line.custom_minimum_size = Vector2(64, 24)
	line.size_flags_vertical = SIZE_SHRINK_CENTER
	line.draw.connect(func() -> void: _spark(line, id))
	var name_ := Ui.label(Market.name_of(id), 15, Ui.INK_LIGHT, "bold")
	name_.clip_text = true
	name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var have := Ui.row([Glyph.of("crate", 13.0, Ui.GOLD), Ui.label("", 12, Ui.GOLD, "bold")], 3)
	var who := Ui.column([name_, have], 0)
	who.size_flags_horizontal = SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	var dot := Ui.ball(14)
	var price := Ui.label("", 14, Ui.INK_LIGHT, "bold")
	var change := Ui.label("", 12, Ui.DIM, "bold")
	var today := Ui.column([Ui.row([Ui.gap(), dot, price], 4), change], 0)
	change.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	today.custom_minimum_size.x = PRICE
	today.alignment = BoxContainer.ALIGNMENT_CENTER
	var all := Ui.row([Glyph.of(sign_of(id), 20.0, Ui.GOLD), who, line, today], 8)
	all.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	all.offset_left = 10
	all.offset_right = -10
	_quiet(all)
	b.add_child(all)
	b.custom_minimum_size.y = Ui.TAP + 6
	b.accessibility_name = Market.name_of(id)
	live(func() -> void:
		var now := Market.index(Game.g, id)
		dot.pearls = Market.usual(Game.g, id) * (1.0 if Market.steady(id) else now)
		price.text = Ui.short(dot.pearls)
		# i18n: Under a price that stays the same
		change.text = Words.say("Steady") if Market.steady(id) and now <= 1.0 else Effects.change(now - 1.0)
		change.add_theme_color_override("font_color", change_color(now))
		have.visible = Market.held(Game.g, id) > 0.0
		(have.get_child(1) as Label).text = Ui.short(Market.value(Game.g, id))
		line.queue_redraw())
	return b


static func _quiet(c: Control) -> void:
	c.mouse_filter = MOUSE_FILTER_IGNORE
	for child in c.get_children():
		if child is Control:
			_quiet(child)


static func sign_of(id: String) -> String:
	return str(Market.rules().signs.get(id, "crate"))


## Dear is gold and cheap is blue: neither is good or bad by itself.
static func change_color(index: float) -> Color:
	return Ui.GOLD if index > 1.08 else Ui.NEUTRAL if index < 0.92 else Ui.DIM


## The last two years, with a thin line at the usual price, or at shelves with
## enough for everybody.
static func _spark(on: Control, id: String) -> void:
	var past := Market.months(Game.g, id).slice(-24)
	if past.size() < 2:
		return
	var y := func(v: float) -> float: return remap(clampf(v, 40.0, 200.0), 40.0, 200.0, on.size.y - 1.0, 1.0)
	on.draw_line(Vector2(0, y.call(100.0)), Vector2(on.size.x, y.call(100.0)), Color(Ui.INK_LIGHT, 0.18), 1.0)
	var points := PackedVector2Array()
	for i in past.size():
		points.append(Vector2(2.0 + (on.size.x - 5.0) * i / (past.size() - 1), y.call(float(past[i]))))
	on.draw_polyline(points, Color(Ui.INK_LIGHT, 0.6), 1.5, true)
	on.draw_circle(points[-1], 2.4, change_color(Market.index(Game.g, id)), true, -1.0, true)


# ---------------------------------------------------------------- grants

## A client with a grant, and what you can do about it.
static func grant_card(e: Dictionary) -> Control:
	var g := Game.g
	var chips := Chip.row([
		Chip.of({"icon": sign_of(e.good), "name": Market.name_of(e.good), "tone": "warn", "about": Words.say("Forway lets them make it for all of Vraki.")}),
		Chip.of({"kind": "grant-pays", "pearls": Grants.pays_now(g, e), "value": Ui.short(Grants.pays_now(g, e))}),
		Chip.of({"kind": "grant-stake", "pearls": float(e.p), "value": Ui.short(float(e.p))}),
		Chip.of({"kind": "grant-risk", "chance": Grants.risk(g, e)}),
		Chip.of({"kind": "grant-till", "until": int(e.till)})])
	if e.missed:
		chips.add_child(Chip.make("grant-missed"))
	if e.new:
		chips.add_child(Chip.make("grant-new"))
	var pieces: Array = [client_line(e), chips]
	var n := int(e.n)
	var buttons := Ui.row([], 6)
	if e.missed:
		var costs := Grants.help_cost(e)
		var help := Act.make(Words.say("Send help"), func() -> void: Game.act(func() -> bool: return Grants.help(Game.g, Grants.find(Game.g, n))), [{"pearls": costs, "value": Ui.short(costs)}, {"icon": "warning", "value": "0"}])
		help.disabled = Lending.free_money(g) < costs
		buttons.add_child(help)
	if int(e.till) - int(g.day) <= int(Grants.rules().renew_days):
		var again := Act.make(Words.say("Five more years"), func() -> void:
			if Game.act(func() -> bool: return Grants.renew(Game.g, Grants.find(Game.g, n))):
				Sound.play("page")
		, influence_marks(Grants.renew_costs(e)), Color("2f5a41"), "again")
		again.disabled = not Grants.can_renew(g, e)
		buttons.add_child(again)
	if buttons.get_child_count() > 0:
		pieces.append(buttons)
	return Ui.card(pieces, Ui.RAISED, Ui.BAD if e.missed else Ui.EDGE)


## Their face, their name, and where they live.
static func client_line(c: Dictionary) -> Control:
	var all := People.of(c.region)
	if all == null:
		return Ui.text(Words.say("Their names are still on the way. Try again in a moment."), 13, Ui.DIM)
	var year := VrakiDate.year(int(Game.g.day))
	var who := int(c.who)
	return Face.beside(all, who, 56.0, [BorrowerCard.name_line(all, who, year), Ui.text(Words.say("{trade}, from {town}", {"trade": Words.of(all.trade(who, year)), "town": Vraki.town_name(c.town)}), 13, Ui.DIM)])


## What it takes in the courts, as marks on a button.
static func influence_marks(costs: Dictionary) -> Array:
	return costs.keys().map(func(court: String) -> Dictionary: return {"icon": "tower" if court == "forway" else "crown", "value": "−%d" % int(costs[court])})


## The clients who would bring the most, whatever you have in the courts.
func _could() -> Array:
	var g := Game.g
	var list: Array = []
	for e: Dictionary in Market.goods():
		for c: Dictionary in Grants.clients(g, e.id):
			list.append([Grants.month_of(g, e.id, c.town, c.new, "neutral"), e.id, c])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	if list.is_empty():
		return [Ui.text(Words.say("None of your borrowers makes any of these goods today."), 14, Ui.DIM)]
	return list.slice(0, 6).map(func(x: Array) -> Control:
		var c: Dictionary = x[2]
		var id := str(x[1])
		return Act.make(Words.say("{good}, {town}", {"good": Market.name_of(id), "town": Vraki.town_name(c.town)}), func() -> void: GoodSheet.open(Game.get_tree().current_scene, id), [{"pearls": x[0], "value": Ui.short(x[0])}] + influence_marks(Grants.influence(c.region, c.new)), Ui.RAISED, sign_of(id)))


# ---------------------------------------------------------------- who trades for you

func _traders() -> Array:
	var g := Game.g
	var out: Array = []
	for r: Dictionary in Vraki.regions():
		var seat := Market.trader(g, r.id)
		if seat == "":
			continue
		var held := seat
		var open_ := Ui.button(Words.say("Open"), func() -> void: StewardWindow.open(Game.get_tree().current_scene, held))
		open_.size_flags_horizontal = SIZE_SHRINK_END
		out.append(Ui.row([Ui.text(Words.say("{who}, in {town}", {"who": Stewards.badge(g, seat), "town": Vraki.town_name(seat)}), 14), skill_chip(g.stewards[seat]), open_]))
	if out.is_empty():
		out.append(Ui.text(Words.say("Nobody yet. A steward can take lessons, on their own page."), 14, Ui.DIM))
	else:
		out.append(Ui.text(Words.say("In each region, the steward who learned the most trades. What you bought yourself, they may sell too."), 13, Ui.DIM))
	return out


static func skill_chip(b: Dictionary) -> Chip:
	return Chip.make("skill-trade", Words.say("{n} of {all}", {"n": Market.level(b), "all": (Market.rules().training.levels as Array).size()}))


## On a steward's page: what they know of trading, and the next lesson.
static func lessons(seat: String) -> Control:
	var g := Game.g
	var b: Dictionary = g.stewards[seat]
	var chips := Chip.row([skill_chip(b)] if Market.level(b) > 0 else [])
	if b.has("learns"):
		chips.add_child(Chip.of({"kind": "skill-trade-learns", "until": int(b.learns)}))
	var pieces: Array = [chips] if chips.get_child_count() > 0 else []
	if Market.level(b) > 0:
		var off: bool = b.has("no_trade")
		pieces.append(Act.make(Words.say("Let them trade") if off else Words.say("They trade for you"), func() -> void: Game.act(func() -> void: Market.let_trade(Game.g, seat, off)), [], Ui.RAISED if off else Color("2f5a41"), "crate"))
	if Market.can_train(g, seat):
		var costs := Market.train_cost(g, seat)
		var days := int(Market.rules().training.levels[Market.level(b)].days)
		var teach := Act.make(Words.say("Teach them to trade") if Market.level(b) == 0 else Words.say("More lessons in trading"), func() -> void:
			if Game.act(func() -> bool: return Market.train(Game.g, seat)):
				Sound.play("page")
		, [{"pearls": costs, "value": Ui.short(costs)}, {"icon": "clock", "value": VrakiDate.brief(days)}], Ui.RAISED, "book")
		teach.disabled = Lending.free_money(g) < costs
		pieces.append(teach)
		pieces.append(Ui.text(Words.say("Then they buy and sell the goods of their region for you.") if Market.level(b) == 0 else Words.say("They'll wait for less, and fill more of the barns.") if Market.level(b) == 1 else Words.say("They'll use nearly all of the barns, and renew your clients' grants."), 13, Ui.DIM))
	return Ui.column(pieces, 4)
