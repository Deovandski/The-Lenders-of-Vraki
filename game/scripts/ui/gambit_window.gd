class_name GambitWindow
extends RefCounted
## The list of gambits a steward reads, from the top. Pressing one opens its
## buttons: what it looks at, what it does, its number, up and down, on and off.
## Every change counts at once, as everywhere in the game.

## The gambit whose buttons are open, or -1.
static var _open := -1


static func open(over: Control, seat: String) -> Modal:
	var scene := over.get_tree().current_scene
	var m := Modal.open(scene, [], true)
	_open = -1
	var again := func() -> void:
		if not Game.playing() or (seat != Gambits.HOUSE and not Stewards.all_of(Game.g).has(seat)):
			m.close()
		else:
			_show(m, scene, seat)
	Game.changed.connect(again)
	m.closed.connect(func() -> void: Game.changed.disconnect(again))
	_show(m, scene, seat)
	return m


static func _show(m: Modal, scene: Node, seat: String) -> void:
	var g := Game.g
	var list := Gambits.of(g, seat)
	var way := Gambits.about_way(Gambits.way(g, seat))
	Ui.empty(m.body)
	m.body.add_child(Ui.title(Words.say("The house's gambits") if seat == Gambits.HOUSE else Words.say("Gambits for {town}", {"town": Vraki.town_name(seat)})))
	var chips: Array = [Chip.of({"icon": way.icon, "name": Words.of(way.name), "about": Words.of(way.about), "tone": "warn"}), Chip.make("gambit-order")]
	if seat != Gambits.HOUSE and Gambits.own_way(g, seat) == "":
		chips.append(Chip.make("gambit-house"))
	if Gambits.changed(g, seat):
		chips.append(Chip.make("gambit-changed"))
	m.body.add_child(Chip.row(chips))
	var work := Gambits.at_work(g, seat)
	for i in list.size():
		m.body.add_child(_row(m, scene, seat, list, i, work[i]))
	if list.is_empty():
		m.body.add_child(Ui.text(Words.say("No gambits. The steward decides everything by character."), 14, Ui.DIM))
	else:
		m.body.add_child(Ui.text(Words.say("Where none fits, the steward decides by character."), 13, Ui.DIM))
	var add := Act.make(Words.say("Add a gambit"), func() -> void: _add(m, scene, seat), [{"icon": "list", "value": Words.say("{n} of {all}", {"n": list.size(), "all": int(Gambits.rules().slots)})}], Color("2f5a41"), "plus")
	add.disabled = list.size() >= int(Gambits.rules().slots)
	m.body.add_child(add)
	var last := Ui.row([])
	if Gambits.changed(g, seat):
		last.add_child(Ui.button(Words.say("Undo my changes"), func() -> void:
			_open = -1
			Game.act(func() -> void: Gambits.reset(Game.g, seat))))
	last.add_child(Ui.main_button(Words.say("Close"), m.close))
	m.body.add_child(last)


static func _row(m: Modal, scene: Node, seat: String, list: Array, i: int, n: int) -> Control:
	var r: Dictionary = list[i]
	var on: bool = not r.get("off", false)
	var chips: Array = [GambitCard.when_chip(r), GambitCard.do_chip(r)]
	if not on:
		chips.append(Chip.make("gambit-off"))
	elif Gambits.never(list, i):
		chips.append(Chip.make("gambit-never"))
	elif not Gambits.taught(Game.g, seat, Gambits.kind(r)):
		chips.append(Chip.make("gambit-untaught"))
	elif n > 0:
		chips.append(Chip.make("gambit-now", _now(Gambits.kind(r), n)))
	for c: Chip in chips:
		c.quiet()
	var place := Ui.label(str(i + 1), 17, Ui.GOLD if on else Ui.DIM, "bold")
	place.custom_minimum_size.x = 16
	var head := Ui.card([Ui.row([place, Chip.row(chips)])], Ui.ROOM, Ui.GOLD if i == _open else Ui.EDGE)
	if not on:
		head.modulate.a = 0.6
	BorrowersList.pressed(head, func() -> void:
		_open = -1 if _open == i else i
		_show.call_deferred(m, scene, seat))
	return head if i != _open else Ui.column([head, _tools(m, scene, seat, list, i)], 4)


## What it decides right now.
static func _now(kind: String, n: int) -> String:
	match kind:
		"terms": return Words.count("{n} town", "{n} towns", n)
		"late": return Words.count("{n} loan", "{n} loans", n)
		"trade": return Words.count("{n} good", "{n} goods", n)
		"grant": return Words.count("{n} grant", "{n} grants", n)
	return ""


static func _tools(m: Modal, scene: Node, seat: String, list: Array, i: int) -> Control:
	var r: Dictionary = list[i]
	var on: bool = not r.get("off", false)
	var change := func(what: Callable) -> void:
		var new: Array = Gambits.of(Game.g, seat).duplicate(true)
		what.call(new)
		Game.act(func() -> void: Gambits.edit(Game.g, seat, new))
	var which := Ui.row([
		Act.make(GambitCard.when(r), func() -> void: _pick_when(scene, Gambits.kind(r), func(id: String) -> void:
			change.call(func(new: Array) -> void: new[i] = Gambits.make(id, r["do"]))), [], Ui.RAISED, Gambits.condition(r).icon),
		Act.make(Words.of(Gambits.action(r).name), func() -> void: _pick_do(scene, seat, func(id: String) -> void:
			change.call(func(new: Array) -> void:
				new[i]["do"] = id
				if not Gambits.fits_kind(new[i]["if"], Gambits.kind(new[i])):
					new[i] = Gambits.make("always", id))), [], Ui.RAISED, Gambits.action(r).icon)])
	var tools: Array = []
	if Gambits.condition(r).has("n"):
		for by: Array in [["minus", -1, Words.say("Less")], ["plus", 1, Words.say("More")]]:
			tools.append(Glyph.button(by[0], by[2], func() -> void: change.call(func(new: Array) -> void: Gambits.step(new[i], by[1]))))
	tools.append(Ui.gap())
	tools.append(Glyph.button("eye" if on else "ban", Words.say("Switch it off") if on else Words.say("Switch it on"), func() -> void: change.call(func(new: Array) -> void:
		if on:
			new[i].off = true
		else:
			new[i].erase("off"))))
	for by: Array in [["up", -1, Words.say("Move it up")], ["down", 1, Words.say("Move it down")]]:
		var b := Glyph.button(by[0], by[2], func() -> void:
			_open = i + int(by[1])
			change.call(func(new: Array) -> void: new.insert(i + int(by[1]), new.pop_at(i))))
		b.disabled = i + int(by[1]) < 0 or i + int(by[1]) >= list.size()
		tools.append(b)
	tools.append(Glyph.button("close", Words.say("Take it out"), func() -> void:
		_open = -1
		change.call(func(new: Array) -> void: new.remove_at(i))))
	return Ui.column([which, Ui.row(tools, 4)], 4)


# ---------------------------------------------------------------- choosing

## First what to do, then when: only what fits together is offered.
static func _add(m: Modal, scene: Node, seat: String) -> void:
	_pick_do(scene, seat, func(do_: String) -> void:
		_pick_when(scene, str(Gambits.rules()["do"][do_].kind), func(if_: String) -> void:
			var r := Gambits.make(if_, do_)
			var new := Gambits.added(Gambits.of(Game.g, seat), r)
			_open = new.find_custom(func(o: Dictionary) -> bool: return is_same(o, r))
			Game.act(func() -> void: Gambits.edit(Game.g, seat, new))))


## The market's kinds are there once it's open, and wait for the lessons.
static func _pick_do(scene: Node, seat: String, then: Callable) -> void:
	var pieces: Array = []
	var last := ""
	for id: String in Gambits.rules()["do"]:
		var a: Dictionary = Gambits.rules()["do"][id]
		if a.kind in ["trade", "grant"] and not Market.is_open(Game.g):
			continue
		var can := Gambits.taught(Game.g, seat, a.kind)
		if a.kind != last:
			last = a.kind
			pieces.append(Ui.text(GambitCard.kind_name(last), 13, Ui.GOLD, "bold"))
			if not can:
				pieces.append(Chip.row([Chip.make("gambit-untaught")]))
		pieces.append([id, a, GambitCard.color({"if": "always", "do": id}), can])
	_pick(scene, Words.say("What should they do?"), pieces, then)


static func _pick_when(scene: Node, kind: String, then: Callable) -> void:
	var pieces: Array = []
	for id: String in Gambits.rules()["if"]:
		if Gambits.fits_kind(id, kind):
			pieces.append([id, Gambits.rules()["if"][id], Ui.PAPER, true])
	_pick(scene, Words.say("When?"), pieces, then)


static func _pick(scene: Node, title: String, pieces: Array, then: Callable) -> void:
	var m := Modal.open(scene, [Ui.title(title)], true)
	for p: Variant in pieces:
		if p is Control:
			m.body.add_child(p)
			continue
		var c := Ui.card([Ui.row([Glyph.of(p[1].icon, 18.0, p[2]), Ui.text(Words.of(p[1].name), 15, Ui.INK_LIGHT, "bold")]), Ui.text(Words.of(p[1].about), 13, Ui.DIM)], Ui.RAISED)
		if p[3]:
			BorrowersList.pressed(c, func() -> void:
				m.close()
				then.call(p[0]))
		else:
			c.modulate.a = 0.5
		m.body.add_child(c)
	m.body.add_child(Ui.button(Words.say("Not now"), m.close))
