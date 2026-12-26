class_name RivalsSheet
extends Sheet
## The other loan sharks: who gets on with whom, what each of them thinks of
## the house and why, and what the house can do about it. The factions stand
## under them, because they have moods too.

signal go_to(town: String)

static var who := ""


func choose(id: String) -> void:
	who = id
	rebuild()


func shape() -> Variant:
	var g := Game.g
	var here := Rivals.alive(g)
	var out: Array = [who, VrakiDate.year(int(g.day)), g.towns.size(), (Rivals.of(g).trouble as Dictionary).size()]
	for id: String in here + Rivals.factions_near(g).keys():
		out.append([id, Rivals.stance(g, id), roundi(Rivals.power(g, id) * 2.0)])
	if who != "":
		out.append([Rivals.reasons(g, who).map(func(r: Dictionary) -> String: return r.id), Rivals.at_truce(g, who), Rivals.would_sell(g, who), Rivals.would_truce(g, who)])
		for what in ["gift", "trouble", "tell", "fund"]:
			out.append(Rivals.waits(g, who, what) > 0)
	return out


func build() -> void:
	var g := Game.g
	var here := Rivals.alive(g)
	var near := Rivals.factions_near(g)
	if not (who in here or who in near):
		who = here[0] if not here.is_empty() else ""
	add_child(Ui.title(Words.say("Rivals"), 24))
	if here.is_empty():
		add_child(Ui.card([Ui.text(Words.say("Nobody else lends money today. Enjoy it."), 15)]))
	else:
		var web := RivalWeb.make(who)
		web.picked.connect(func(id: String) -> void:
			Sound.play("page")
			choose(id))
		add_child(web)
	if who != "":
		add_child(_one(who))
	_factions(near)
	_gone()
	add_child(Fold.make("rivals-how", Words.say("How rivals work"), func() -> Array:
		return [
			Ui.text(Words.say("Every one of them has moods of their own. The chips under a name say where today's comes from, and old gifts and grudges fade."), 14),
			Ui.text(Words.say("A green line is a friendship, a broken red one a feud. The friend of a friend thinks better of you, and the friend of an enemy doesn't."), 14),
			Ui.text(Words.say("Friends pay well for your late loans and put in a word at Forway. Enemies take your borrowers and send people to sit in your office. You can do the same to them."), 14),
			Ui.text(Words.say("They rise and fall with the years by themselves. Push one down to nothing, and they're gone for good."), 14)], [], "info"))


# ---------------------------------------------------------------- one of them

func _one(id: String) -> Control:
	var g := Game.g
	var shark := Rivals.is_shark(id)
	var pieces: Array = []
	var words := Ui.column([Ui.title(Rivals.name_of(id), 21)], 3)
	if shark:
		var s := Rivals.shark(id)
		var badge := Ui.text(str(s.badge), 11, Ui.DIM)
		words.add_child(badge)
		words.add_child(Ui.text(Words.of(s.about), 14))
	pieces.append(Ui.row([RivalFace.of(id, 96.0), words], 12))
	pieces.append(Chip.rows(_facts(id)))
	if shark:
		var cross := Rivals.mood(g, id) < 0.0
		# i18n: Something somebody says, in the quotation marks your language uses
		pieces.append(Ui.text(Words.say("“{words}”", {"words": Words.of(Rivals.shark(id)["cross" if cross else "calm"])}), 15, Ui.PAPER, "title"))
	pieces.append(_mood(id))
	pieces.append(_reasons(id))
	if shark:
		var ties := _ties(id)
		if not ties.is_empty():
			pieces.append(Ui.column([Ui.text(Words.say("How they get on with the others"), 13, Ui.DIM), Chip.rows(ties)], 5))
	pieces.append(_actions(id))
	return Ui.card(pieces, Ui.RAISED, RivalFace.stance_color(Rivals.stance(g, id)))


func _facts(id: String) -> Array:
	var g := Game.g
	var out: Array = [{"kind": "stance-" + Rivals.stance(g, id)}]
	if Rivals.at_truce(g, id):
		out.append({"kind": "at-truce", "until": int(Rivals.of(g).truce[id])})
	for t: String in Rivals.mind(id).traits:
		out.append({"icon": "person", "name": Words.of(Rivals.rules().traits[t].name), "about": Words.say("It's in their nature. It bends their mood, and what they do about it.")})
	if Rivals.is_shark(id):
		out.append({"kind": "power", "value": Words.say("{n} of {all}", {"n": Words.number("%.1f" % Rivals.power(g, id)), "all": 3})})
		var faction := str(Rivals.shark(id).get("faction", ""))
		if faction != "":
			out.append({"icon": "flag", "name": Rivals.name_of(faction), "color": Rivals.color(faction).lerp(Ui.INK_LIGHT, 0.3), "about": Words.say("They belong to this faction, and what you do to one, the other hears about.")})
		for t: String in Rivals.towns(g, id):
			out.append({"icon": "pin", "name": Vraki.town_name(t), "small": false, "color": Ui.GOLD if g.towns.has(t) else Ui.DIM, "press": func() -> void: go_to.emit(t)})
	else:
		var there: Array = Rivals.factions_near(g).get(id, [])
		for t: String in there.slice(0, 6):
			out.append({"icon": "pin", "name": Vraki.town_name(t), "color": Ui.GOLD, "press": func() -> void: go_to.emit(t)})
	return out


## From an enemy to a friend, with a line at zero.
func _mood(id: String) -> Control:
	var bar := Control.new()
	bar.custom_minimum_size.y = 14
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.draw.connect(func() -> void:
		var m := Rivals.mood(Game.g, id) if Game.playing() else 0.0
		var color := RivalFace.stance_color(Rivals.stance(Game.g, id))
		if bar.is_layout_rtl():
			bar.draw_set_transform(Vector2(bar.size.x, 0), 0.0, Vector2(-1, 1))
		var half := bar.size.x / 2.0
		bar.draw_style_box(Ui.box(Ui.NIGHT, 5, Ui.EDGE, 1, 0), Rect2(Vector2.ZERO, bar.size))
		var to := half + m / 100.0 * (half - 2.0)
		bar.draw_rect(Rect2(minf(half, to), 3, absf(to - half), bar.size.y - 6), color)
		bar.draw_line(Vector2(half, 0), Vector2(half, bar.size.y), Ui.PAPER, 1.5))
	var value := Ui.label("", 14, Ui.INK_LIGHT, "bold")
	value.custom_minimum_size.x = 38
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	live(func() -> void:
		value.text = Effects.signed(Rivals.mood(Game.g, id))
		bar.queue_redraw())
	return Ui.row([Glyph.of("sword", 15.0, Ui.BAD), bar, Glyph.of("heart", 15.0, Ui.GOOD), value], 6)


func _reasons(id: String) -> Control:
	var chips: Array = []
	for r: Dictionary in Rivals.reasons(Game.g, id):
		var c := Chip.of({"kind": "why-" + str(r.id).replace("_", "-"), "value": Effects.signed(r.points), "tone": "good" if r.points > 0.0 else "bad"})
		var reason: String = r.id
		live(func() -> void:
			for now: Dictionary in Rivals.reasons(Game.g, id):
				if now.id == reason:
					c.value = Effects.signed(now.points))
		chips.append(c)
	return Chip.row(chips)


func _ties(id: String) -> Array:
	var g := Game.g
	var least := float(Rivals.rules().ties.friends_from)
	var out: Array = []
	for o: String in Rivals.alive(g):
		var t := Rivals.tie(g, id, o) if o != id else 0.0
		if absf(t) < least:
			continue
		var line := Rivals.tie_line(id, o)
		out.append({"icon": "heart" if t > 0.0 else "sword", "name": Rivals.name_of(o), "tone": "good" if t > 0.0 else "bad", "value": Effects.signed(t),
			"about": Words.of(line.why) if line.has("why") else (Words.say("They think alike.") if t > 0.0 else Words.say("They can't stand each other's ways."))})
	return out


# ---------------------------------------------------------------- what you can do

func _actions(id: String) -> Control:
	var g := Game.g
	var all: Array = []
	all.append(_deal(id, "gift", Words.say("Send a gift"), "heart", Color("2f5a41"), func() -> void:
		if Rivals.gift(Game.g, id):
			Sound.play("gift")
			Toasts.say(Words.say("They'll remember it for a while."), Ui.GOOD)))
	if Rivals.is_shark(id):
		if not Rivals.at_truce(g, id):
			var b := _deal(id, "truce", Words.say("Shake hands"), "dove", Color("2f5a41"), func() -> void:
				if Rivals.truce(Game.g, id):
					Sound.play("paid")
					Toasts.say(Words.say("A truce for five years. Everybody saw it."), Ui.GOOD))
			if not Rivals.would_truce(g, id):
				b.show_marks([{"icon": "ban", "value": Words.say("Too angry")}])
				b.disabled = true
			all.append(b)
		all.append(_deal(id, "trouble", Words.say("Send trouble"), "dice", Color("5b3b6e"), func() -> void: _pick_trouble(id), false))
	else:
		all.append(_deal(id, "fund", Words.say("Pay for their plans"), "chest", Color("2f5a41"), func() -> void:
			if Rivals.fund(Game.g, id):
				Sound.play("gift")
				Toasts.say(Words.say("They stand stronger where they already are."), Ui.GOOD)))
	all.append(_deal(id, "tell", Words.say("Tell Forway"), "eye", Color("6b2f33"), func() -> void: _ask_tell(id), false))
	if Rivals.would_sell(g, id):
		all.append(_deal(id, "buyout", Words.say("Buy them out"), "key", Color("7a5a1f"), func() -> void:
			if Rivals.buy_out(Game.g, id):
				Sound.play("open")
				Toasts.say(Words.say("Signed, sealed, and the sign is coming down."), Ui.GOLD)))
	var rows := Ui.column([], 6)
	for i in range(0, all.size(), 2):
		rows.add_child(Ui.row(all.slice(i, i + 2), 6))
	return rows


## A button with its price, or how long until it can be done again.
func _deal(id: String, what: String, words: String, icon: String, fill: Color, press: Callable, acts := true) -> Act:
	var b := Act.make(words, func() -> void:
		if acts:
			Game.act(press)
			rebuild()
		else:
			press.call(), [], fill, icon)
	live(func() -> void:
		var day := Rivals.waits(Game.g, id, what)
		if what == "truce" and not Rivals.would_truce(Game.g, id):
			return
		if day > 0:
			b.show_marks([{"icon": "clock", "value": VrakiDate.brief(day - int(Game.g.day))}])
			b.disabled = true
		elif what == "tell":
			b.show_marks([{"icon": "coins", "value": Words.say("Free")}])
			b.disabled = false
		else:
			var price := Rivals.price(Game.g, what, id)
			b.show_marks([{"pearls": price, "value": Ui.short(price)}])
			b.disabled = Lending.free_money(Game.g) < price
		b.queue_redraw())
	return b


func _over() -> Control:
	var over: Control = self
	while over.get_parent() is Control:
		over = over.get_parent()
	return over


## Whom to send: each with a line about them, and how well it would work.
func _pick_trouble(id: String) -> void:
	var g := Game.g
	var m := Modal.open(_over(), [Ui.row([RivalFace.of(id, 48.0), Ui.title(Words.say("Whom do you send?"), 20)], 10)], true)
	var chance := clampf(float(Rivals.rules().player.caught) * Rivals.trait_times(id, "nose"), 0.0, 1.0)
	m.body.add_child(Chip.rows([{"icon": "eye", "name": Words.say("They find out"), "value": Words.percent(chance), "tone": "bad", "about": Words.say("How likely they are to find out who sent it. Then they remember it for eight years.")}]
		+ ([{"kind": "at-truce", "tone": "bad", "about": Words.say("You shook hands on a truce. If they find out, all of them will hear of it.")}] if Rivals.at_truce(g, id) else [])))
	for t: Dictionary in Rivals.rules().troubles:
		var kind: String = t.id
		var works := Rivals.works(g, id, kind)
		var chip := {"icon": "fin", "value": Effects.signed(-works * float(Rivals.rules().player.trouble), 2), "tone": "good" if works >= 1.0 else "warn", "name": _how_well(works),
			"about": Words.say("How much weaker it makes them. The same joke twice in ten years works half as well.")}
		var b := Act.make(Words.of(t.name), func() -> void:
			m.close()
			_send(id, kind), [], Color("5b3b6e"))
		m.body.add_child(Ui.card([b, Ui.text(Words.of(t.about), 13, Ui.INK_LIGHT), Chip.rows([chip])]))
	m.body.add_child(Ui.button(Words.say("Nobody"), func() -> void: m.close()))


static func _how_well(works: float) -> String:
	if works >= 1.35:
		return Words.say("They'd hate this")
	return Words.say("It would do") if works >= 0.8 else Words.say("They'd laugh")


func _send(id: String, kind: String) -> void:
	var how: String = Game.act(func() -> String: return Rivals.send(Game.g, id, kind))
	match how:
		"ruined":
			Sound.play("seize")
			Toasts.say(Words.say("That was the last straw. {who} closed for good.", {"who": Rivals.name_of(id)}), Ui.GOLD)
		"seen":
			Sound.play("no")
			Toasts.say(Words.say("It worked, and {who} knows it was you.", {"who": Rivals.name_of(id)}), Ui.BAD)
		"unseen":
			Sound.play("knock")
			Toasts.say(Words.say("It worked. {who} suspects everybody else.", {"who": Rivals.name_of(id)}), Ui.GOOD)
		_:
			Sound.play("no")
	rebuild()


func _ask_tell(id: String) -> void:
	var m := Modal.open(_over(), [Ui.title(Words.say("Tell Forway about {who}?", {"who": Rivals.name_of(id)}), 20),
		Ui.text(Words.say("Forway raids them, and is a little kinder to you. They'll know who talked, and none of the others like a lender who does."), 15),
		Chip.rows([{"kind": "power", "value": Effects.signed(-float(Rivals.rules().player.tell), 2), "tone": "good"}, {"kind": "why-told", "value": Effects.signed(float(Rivals.rules().memories.told.points))}, {"kind": "why-teller", "value": Effects.signed(float(Rivals.rules().memories.teller.points))}])])
	m.body.add_child(Ui.row([Ui.button(Words.say("Say nothing"), func() -> void: m.close()),
		Ui.button(Words.say("Tell them everything"), func() -> void:
			m.close()
			Sound.play("raid")
			Game.act(func() -> void: Rivals.tell(Game.g, id))
			rebuild(), Color("6b2f33"))]))


# ---------------------------------------------------------------- the factions, and those who are gone

func _factions(near: Dictionary) -> void:
	if near.is_empty():
		return
	var g := Game.g
	var ids := near.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return near[a].size() > near[b].size() if near[a].size() != near[b].size() else a < b)
	var chips: Array = []
	for id: String in ids:
		var stance := Rivals.stance(g, id)
		chips.append({"icon": Effects.icon({"kind": "stance-" + stance}), "name": Rivals.name_of(id), "color": Ui.GOLD if id == who else RivalFace.stance_color(stance).lerp(Ui.INK_LIGHT, 0.25), "press": func() -> void: choose(id)})
	add_child(Ui.card([Ui.text(Words.say("Factions around your offices"), 13, Ui.DIM), Chip.rows(chips)]))


## Everybody whose time is over: when they lent, and how it ended.
func _gone() -> void:
	var g := Game.g
	var gone: Dictionary = Rivals.of(g).gone
	var year := VrakiDate.year(int(g.day))
	var past := Rivals.all().filter(func(s: Dictionary) -> bool: return gone.has(s.id) or int(s.years[-1][0]) <= year)
	if past.is_empty():
		return
	past.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.years[0][0]) > int(b.years[0][0]) if int(a.years[0][0]) != int(b.years[0][0]) else a.id < b.id)
	add_child(Fold.make("rivals-gone", Words.say("Those before"), func() -> Array:
		return past.map(func(s: Dictionary) -> Control:
			var f := RivalFace.of(s.id, 48.0)
			f.past = true
			var how := Words.say("Closed the book, and nobody made them")
			var last := int(s.years[-1][0])
			if gone.has(s.id):
				last = VrakiDate.year(int(gone[s.id].d))
				how = Words.say("Sold everything to you") if gone[s.id].how == "bought" else Words.say("Ruined")
			return Ui.row([f, Ui.column([Ui.row([Ui.text(Rivals.name_of(s.id), 14, Ui.INK_LIGHT, "bold"), Ui.label(Words.say("{from} to {to}", {"from": int(s.years[0][0]), "to": last}), 13, Ui.DIM)]), Ui.text(how, 13, Ui.DIM)], 1)], 10)),
		[Chip.of({"icon": "book", "value": str(past.size())})], "people"))
