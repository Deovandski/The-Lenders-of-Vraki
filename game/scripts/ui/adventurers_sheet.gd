class_name AdventurersSheet
extends Sheet
## Everything about adventurers on one card over the map: who asks for a loan,
## who is on the road with your money, and who disappeared, with the quests to
## find them. Ordinary borrowers who ran away are in the last list too.
##
##   AdventurersSheet.open(self, func(n: int) -> void: …)     n: show them on the map

## Twice the size it is drawn in would be 96: too much on a phone.
const FACE := 64.0

var _show: Callable
var _modal: Modal


static func open(over: Node, show_: Callable) -> Modal:
	var s := AdventurersSheet.new()
	s._show = show_
	# i18n: The title of a page: lending to adventurers
	s._modal = Modal.open(over, [Ui.title(Words.say("Adventurers")), s], true)
	s._modal.body.add_child(Ui.main_button(Words.say("Close"), s._modal.close))
	return s._modal


static func _list(which: String) -> Array:
	return Game.g.get("adv", {}).get(which, [])


## How many wait for an answer: the number on the button over the map.
static func waiting() -> int:
	return _list("asks").size() + _list("gone").filter(func(m: Dictionary) -> bool: return m.s in ["found", "body"]).size()


func shape() -> Variant:
	var parts := func(e: Dictionary) -> Array: return [e.n, e.get("s", ""), e.get("tried", false), e.get("lost", false), e.get("q", {}).get("s", "")]
	return [_list("asks").map(parts), _list("out").map(parts), _list("gone").map(parts), Lending.terms_allowed(Game.g), VrakiDate.year(int(Game.g.day))]


func build() -> void:
	add_theme_constant_override("separation", 10)
	var asks := _list("asks")
	var out := _list("out")
	var gone := _list("gone")
	if not out.is_empty() or not gone.is_empty():
		var sums := Chip.row([money_chip("adv-lent", func() -> float: return Adventurers.lent_out(Game.g)), Chip.make("adv-out", Words.say("{n} of {all}", {"n": out.size(), "all": Adventurers.most_out(Game.g)}))])
		add_child(sums)
	# What waits for an answer comes first.
	for m: Dictionary in gone:
		if m.s in ["found", "body"]:
			add_child(_found(m))
	for e: Dictionary in asks:
		add_child(_ask(e))
	if asks.is_empty() and out.is_empty() and gone.is_empty():
		add_child(Ui.text(Words.say("Nobody is asking now. Adventurers walk into your offices by themselves."), 14, Ui.DIM))
	if not out.is_empty():
		# i18n: Above a list of adventurers who are away on a quest
		add_child(Ui.text(Words.say("On the road"), 14, Ui.DIM, "bold"))
		for e: Dictionary in out:
			add_child(_out(e))
	var missing := gone.filter(func(m: Dictionary) -> bool: return not m.s in ["found", "body"])
	if not missing.is_empty():
		# i18n: Above a list of people who disappeared with a debt
		add_child(Ui.text(Words.say("Disappeared"), 14, Ui.DIM, "bold"))
		for m: Dictionary in missing:
			add_child(_missing(m))
	add_child(Fold.make("adventurers", Words.say("How it works"), func() -> Array: return [
		Ui.text(Words.say("An adventurer borrows for gear, walks to a quest by the roads, a circle a day, and pays when they're back at your office."), 14),
		Ui.text(Words.say("Better terms for you make them likelier to run. So does what they're like: press a word to read it."), 14),
		Ui.text(Words.say("Some die on the way, and some run away with a new face from a nari gel. You don't know which until somebody finds them."), 14),
		Ui.text(Words.say("A quest you post costs its notice at once. Whoever brings them back gets a share of the debt, and only then."), 14)], [], "info"))


# ---------------------------------------------------------------- who it is

func _who(e: Dictionary, more: Array = []) -> Control:
	var all := People.of(e.region) if int(e.who) >= 0 else null
	if all == null:
		return Ui.row([Ui.text(Words.say("Their names are still on the way. Try again in a moment."), 13, Ui.DIM)] + more)
	var year := VrakiDate.year(int(Game.g.day))
	var name_ := Ui.column([BorrowerCard.name_line(all, int(e.who), year), Ui.text(Words.say("Aged {n}, from {town}", {"n": all.age(int(e.who), year), "town": Vraki.town_name(e.town)}), 13, Ui.DIM)], 2)
	name_.size_flags_horizontal = SIZE_EXPAND_FILL
	var face := Face.of(all, int(e.who), FACE)
	return Ui.row(([face] if face != null else []) + [name_] + more + [Glyph.button("people", Words.say("Family"), func() -> void: FamilyWindow.open(Game.get_tree().current_scene, all, int(e.who)))])


## Their rank, in the colour of its ball.
static func rank_chip(id: String) -> Chip:
	var r := Adventurers.rank(id)
	return Chip.of({"icon": "star", "name": Words.of(r.get("name", "")), "color": Balls.COLORS.get(id, Ui.PAPER), "about": Words.of(r.get("does", ""))})


## What a famous one is known for, or that it's still to come. [] for others.
static func fame_chips(e: Dictionary) -> Array:
	var f := Adventurers.famous(e.region, int(e.who))
	if f.is_empty():
		return []
	if VrakiDate.year(int(Game.g.day)) < int(f.year):
		return [Chip.make("adv-rising")]
	return [Chip.of({"kind": "adv-famous", "about": Words.of(f.says)})]


## What they're like, when it matters for a loan. A vice counts too, but isn't
## shown: that waits for chapter 18's questions.
static func nature_chips(e: Dictionary) -> Array:
	var all := People.of(e.region) if int(e.who) >= 0 else null
	if all == null:
		return []
	var out: Array = []
	for t: String in all.traits(int(e.who)):
		var n: Array = Adventurers.rules().nature.get(t, [])
		if n.is_empty():
			continue
		var both := float(n[0]) * float(n[1])
		var more: Array = []
		if float(n[0]) != 1.0:
			more.append(Words.say("Likelier to run away.") if float(n[0]) > 1.0 else Words.say("Less likely to run away."))
		if float(n[1]) != 1.0:
			more.append(Words.say("Likelier to die on the way.") if float(n[1]) > 1.0 else Words.say("Less likely to die on the way."))
		out.append(Chip.of({"icon": "person", "name": Words.of(t), "tone": "bad" if both > 1.0 else "good", "about": Words.join(more)}))
	return out


static func quest_chip(e: Dictionary) -> Chip:
	for q: Dictionary in Adventurers.lore().get("quests", []):
		if q.id == e.quest:
			return Chip.of({"icon": "book", "name": Words.of(q.name), "about": Words.say("The quest they took at the embassy, near {town}.", {"town": Vraki.town_name(e.to)})})
	return Chip.make("trip")


static func danger_chip(e: Dictionary) -> Chip:
	var i := Adventurers.danger(e)
	# i18n: How dangerous a road is: Low, Watch out or High
	var level: String = [Words.say("Low"), Words.say("Watch out"), Words.say("High")][i]
	return Chip.of({"kind": "adv-danger", "value": level, "tone": ["good", "warn", "bad"][i], "chance": Adventurers.dies(Game.g, e)})


# ---------------------------------------------------------------- somebody asks

func _ask(e: Dictionary) -> Control:
	var n := int(e.n)
	var chips := Chip.row([rank_chip(e.rank), quest_chip(e), Chip.make("trip", VrakiDate.brief(Adventurers.trip_days(e))), danger_chip(e)] + fame_chips(e) + nature_chips(e))
	if Adventurers.paid_before(Game.g, e) > 0:
		chips.add_child(Chip.make("adv-paid-before", str(Adventurers.paid_before(Game.g, e))))
	var loan := Chip.of({"kind": "loan", "pearls": Adventurers.size(Game.g, e)})
	live(func() -> void: loan.money(Adventurers.size(Game.g, e)))
	var buttons := Ui.row([], 6)
	for terms: String in Lending.terms_allowed(Game.g):
		var held := terms
		var b := Act.make(BackerCard.lane_name(terms), func() -> void: _lend(n, held), [], Color(Ui.lane_color(terms), 1.0).darkened(0.55), "")
		live(func() -> void:
			b.show_marks([{"icon": "percent", "value": Words.percent(Lending.rate(held, e.town))}, {"icon": "leave", "value": Words.percent(Adventurers.runs(Game.g, e, held))}])
			b.disabled = Lending.free_money(Game.g) < Adventurers.size(Game.g, e)
			b.queue_redraw())
		buttons.add_child(b)
	var no := Glyph.button("ban", Words.say("Turn them away"), func() -> void:
		Sound.play("no")
		Game.act(func() -> void: Adventurers.refuse(Game.g, n)))
	return Ui.card([_who(e, [no]), chips, Chip.row([loan, Chip.of({"kind": "adv-waits", "until": int(e.until)})]), buttons], Ui.RAISED, Ui.GOLD)


func _lend(n: int, terms: String) -> void:
	if Game.act(func() -> bool: return Adventurers.lend(Game.g, n, terms)):
		Sound.play("lend")


# ---------------------------------------------------------------- on the road

func _out(e: Dictionary) -> Control:
	var chips := Chip.row([rank_chip(e.rank)] + fame_chips(e))
	var held := e
	chips.add_child(money_chip("owes", func() -> float: return Adventurers.owed(held, int(Game.g.day))))
	match str(e.s):
		"rest":
			chips.add_child(Chip.of({"kind": "adv-again" if e.get("again", false) else "adv-empty", "until": int(e.due)}))
		"home":
			chips.add_child(Chip.of({"kind": "adv-home", "until": int(e.due)}))
		_:
			# Somebody who will never come back looks like anybody else.
			chips.add_child(quest_chip(e))
			chips.add_child(Chip.of({"kind": "adv-deadline", "until": int(e.d)}))
	var n := int(e.n)
	return Ui.card([_who(e, [Glyph.button("pin", Words.say("Show on the map"), func() -> void: _on_map(n))]), chips])


func _on_map(n: int) -> void:
	_modal.close()
	_show.call(n)


# ---------------------------------------------------------------- gone

func _missing(m: Dictionary) -> Control:
	var n := int(m.n)
	var chips := Chip.row([rank_chip(m.rank)] if m.has("rank") else [Chip.make("adv-borrower")])
	chips.add_child(Chip.of({"kind": "owes", "pearls": float(m.o), "value": Ui.short(float(m.o))}))
	chips.add_child(Chip.make("adv-seen", Vraki.town_name(m.seen)))
	if m.get("lost", false):
		chips.add_child(Chip.make("adv-soul-dead"))
	elif m.get("tried", false):
		chips.add_child(Chip.make("adv-no-body"))
	if m.s == "hunt":
		chips.add_child(Chip.of({"kind": "adv-hunt", "until": int(m.due)} if m.q.s != "wait" else {"kind": "adv-notice", "until": int(m.due)}))
		return Ui.card([_who(m), chips])
	var buttons := Ui.row([], 6)
	for i in Quests.posts().size():
		var post: Dictionary = Quests.posts()[i]
		var held := i
		var note := Quests.notice(post)
		var b := Act.make(Words.of(note.name), func() -> void:
			if Game.act(func() -> bool: return Quests.post(Game.g, n, held)):
				Sound.play("page"))
		live(func() -> void:
			b.show_marks([{"pearls": float(note.costs), "value": Ui.short(float(note.costs))}, {"icon": "cut", "value": Words.percent(float(post.reward))}, {"icon": "eye", "value": Words.percent(Quests.chance(Game.g, m, post))}])
			b.disabled = Lending.free_money(Game.g) < float(note.costs)
			b.queue_redraw())
		buttons.add_child(b)
	return Ui.card([_who(m, [Glyph.button("ban", Words.say("Write it off"), func() -> void:
		Sound.play("no")
		Game.act(func() -> void: Quests.give_up(Game.g, n)))]), chips, buttons])


func _found(m: Dictionary) -> Control:
	var n := int(m.n)
	var chips := Chip.row([rank_chip(m.rank)] if m.has("rank") else [Chip.make("adv-borrower")])
	var alive: bool = m.s == "found"
	chips.add_child(Chip.of({"kind": "adv-found" if alive else "adv-body", "value": Vraki.town_name(m.hid if alive else m.seen)}))
	chips.add_child(Chip.of({"kind": "owes", "pearls": float(m.o), "value": Ui.short(float(m.o))}))
	var decide := func(what: String, sound: String) -> Callable:
		return func() -> void:
			if Game.act(func() -> bool: return Quests.decide(Game.g, n, what)):
				Sound.play(sound)
	var buttons := Ui.row([], 6)
	if alive:
		var pays := Quests.worth(m, "pay")
		var hands := Quests.worth(m, "hand")
		buttons.add_child(Act.make(Words.say("Make them pay"), decide.call("pay", "collect"), [{"pearls": pays, "value": Ui.short(pays)}]))
		buttons.add_child(Act.make(Words.say("Forgive"), decide.call("forgive", "forgive"), [{"icon": "heart"}]))
		buttons.add_child(Act.make(Words.say("Hand to Forway"), decide.call("hand", "seize"), [{"pearls": hands, "value": Ui.short(hands)}, {"icon": "leave", "value": Effects.change(float(Adventurers.rules().runs.handed) - 1.0)}]))
	else:
		var costs := Quests.revival(m)
		var revive := Act.make(Words.say("Pay the revival"), decide.call("revive", "lend"), [{"pearls": costs, "value": Ui.short(costs)}])
		live(func() -> void:
			revive.disabled = Lending.free_money(Game.g) < costs
			revive.queue_redraw())
		buttons.add_child(revive)
		buttons.add_child(Act.make(Words.say("Let Forway pay"), decide.call("forway", "answer"), [{"icon": "tower", "value": Words.percent(0.5)}]))
	return Ui.card([_who(m), chips, buttons], Ui.RAISED, Ui.GOOD if alive else Ui.BAD)
