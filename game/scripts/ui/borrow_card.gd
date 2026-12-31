class_name BorrowCard
extends Sheet
## Everything about borrowing money for the house: what it owes and how to pay it back, and who would lend to it today.
## The rules are Forway's (forway.gd) and Debts' (debts.gd).
##
##   BorrowCard.open(over)                     the whole of it, in a window
##   BorrowCard.make("forway")                 only Forway's part, for its own page
##   BorrowCard.make("tanga")                  only a shark's, for theirs

## "" is everybody.
var who := ""


static func open(over: Node) -> Modal:
	# i18n: The house borrows money itself, from Forway or from another lender
	var m := Modal.open(over, [Ui.title(Words.say("Borrow money")), BorrowCard.make("")])
	m.body.add_child(Ui.button(Words.say("Close"), m.close))
	return m


static func make(whose: String) -> BorrowCard:
	var c := BorrowCard.new()
	c.who = whose
	c.add_theme_constant_override("separation", 8)
	return c


func _ready() -> void:
	super()
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func shape() -> Variant:
	var g := Game.g
	var d := Debts.now(g)
	return [float(g.forway.loan) > 0.0, g.forway.called_in, g.forway.aside and Forway.due(g) >= 1.0, Vault.stored(g) >= 1.0, d.get("who", ""), d.get("x", 0), not d.is_empty() and Debts.can_extend(g),
		Debts.lenders(g).map(func(id: String) -> String: return id + Rivals.stance(g, id)) if who == "" else ([Rivals.stance(g, who), Debts.can_borrow(g, who)] if who != "forway" else [])]


func build() -> void:
	var g := Game.g
	var d := Debts.now(g)
	if who == "":
		_own()
	if who in ["", "forway"]:
		if float(g.forway.loan) > 0.0:
			_owe_forway()
		elif Forway.can_borrow(g):
			_from_forway()
	if who == "forway":
		return
	if not d.is_empty():
		if who in ["", str(d.who)]:
			_owe_rival(d)
	elif who == "":
		for id: String in Debts.lenders(g):
			_from_rival(id)
	elif Debts.can_borrow(g, who):
		_from_rival(who)
	if who == "":
		add_child(Fold.make("borrow-how", Words.say("What if you can't pay it back?"), func() -> Array:
			var n := Debts.rules()
			return [
				Ui.text(Words.say("Forway takes its part of what you earn until it's paid, and never asks for more than {n} times the loan. A council calls it in once it's a year old: then Forway takes nine tenths, and what's left after one more council ends the house.", {"n": int(Forway.rules().loan.most)}), 14),
				Ui.text(Words.say("A rival takes no part of what you earn. {n} days after the day it's due they come by. If there isn't enough, they leave with what there is and with borrowers of yours, for a year, and they remember it.", {"n": int(n.waits)}), 14),
				Ui.text(Words.say("One loan from Forway and one from a rival is all you can have at a time."), 14)], [], "info"))


# ---------------------------------------------------------------- your own money first

## Money the house has, but can't lend just now.
func _own() -> void:
	var g := Game.g
	var row := Ui.row([], 6)
	if g.forway.aside and Forway.due(g) >= 1.0:
		var b := Act.make(Words.say("Use the money for the bill"), func() -> void:
			Game.act(func() -> void: Game.g.forway.aside = false), [], Ui.RAISED, "chest")
		live(func() -> void:
			var held := minf(float(Game.g.money), Forway.due(Game.g))
			b.show_marks([{"pearls": held, "value": Balls.change(held)}]))
		row.add_child(b)
	if Vault.stored(g) >= 1.0:
		var b := Act.make(Words.say("Take it out of Forway"), func() -> void:
			Sound.play("collect")
			Game.act(func() -> void: Vault.take(Game.g, float(Vault.of(Game.g)["in"]))), [], Ui.RAISED, "tower")
		live(func() -> void:
			var stored := float(Vault.of(Game.g)["in"])
			b.disabled = stored < 1.0
			b.show_marks([{"pearls": stored, "value": Balls.change(stored)}, {"icon": "clock", "value": VrakiDate.brief(int(Forway.rules().vault.days))}]))
		row.add_child(b)
	if row.get_child_count() > 0:
		add_child(row)


# ---------------------------------------------------------------- Forway

static func forway_chips() -> Array:
	var r: Dictionary = Forway.rules().loan
	var about := Words.say("{rate} a day, and {takes} of what you earn until it's paid. You know how this works.", {"rate": Words.percent(float(r.rate)), "takes": Words.percent(float(r.takes))})
	return [{"kind": "interest", "value": Words.percent(float(r.rate)), "tone": "bad", "about": about}, {"kind": "takes", "value": Words.percent(float(r.takes)), "about": about}]


func _from_forway() -> void:
	var b := Act.make(Words.say("Borrow from Forway"), func() -> void:
		Sound.play("gift")
		Game.act(func() -> void: Forway.borrow(Game.g)), [], Ui.RAISED, "tower")
	live(func() -> void:
		var offer := Forway.loan_offer(Game.g)
		b.show_marks([{"pearls": offer, "value": Balls.change(offer)}]))
	var chips := Chip.rows(forway_chips())
	chips.add_child(money_chip("most-back", func() -> float: return Forway.loan_offer(Game.g) * float(Forway.rules().loan.most)))
	add_child(Ui.card([b, chips]))


func _owe_forway() -> void:
	var b := Act.make(Words.say("Pay it back"), func() -> void:
		Sound.play("paid")
		Game.act(func() -> void: Forway.pay_loan(Game.g)), [], Ui.RAISED, "coins")
	live(func() -> void:
		var pays := minf(float(Game.g.forway.loan), float(Game.g.money))
		b.show_marks([{"pearls": pays, "value": Ui.short(pays)}])
		b.disabled = float(Game.g.money) < 1.0
		b.queue_redraw())
	add_child(Ui.card([Ui.row([Ui.text(Words.say("You owe Forway"), 14, Ui.DIM), money(func() -> float: return float(Game.g.forway.loan), 18, Ui.BAD)]),
		Chip.rows(forway_chips() + [{"kind": "loan-called", "until": Forway.loan_until(Game.g)}]), b]))


# ---------------------------------------------------------------- a rival

## Who it is: the face, the name and what they think of you.
static func _head(id: String) -> Control:
	return Ui.row([RivalFace.of(id, 40.0), Ui.column([Ui.text(Rivals.name_of(id), 15, Ui.INK_LIGHT, "bold"), Chip.row([Chip.make("stance-" + Rivals.stance(Game.g, id))])], 2)], 8)


func _from_rival(id: String) -> void:
	# i18n: On a small button: the house borrows from the lender whose name is above it
	var b := Act.make(Words.say("Borrow"), func() -> void:
		Sound.play("gift")
		Game.act(func() -> void: Debts.borrow(Game.g, id)), [], Ui.RAISED, "fin")
	live(func() -> void:
		var offer := Debts.offer(Game.g, id)
		b.show_marks([{"pearls": offer, "value": Balls.change(offer)}]))
	var chips := Chip.row([Chip.make("interest", Words.percent(snappedf(Debts.rate(Game.g, id), 0.001)), "bad"), money_chip("back-then", func() -> float: return Debts.back(Game.g, id))])
	var pieces: Array = [b, chips]
	if who == "":
		pieces.push_front(_head(id))
	add_child(Ui.card(pieces))


func _owe_rival(d: Dictionary) -> void:
	var id := str(d.who)
	var row := Ui.row([], 6)
	var b := Act.make(Words.say("Pay it back"), func() -> void:
		Sound.play("paid")
		Game.act(func() -> void: Debts.pay(Game.g)), [], Color("2f5a41"), "coins")
	live(func() -> void:
		var all := Debts.owed(Game.g)
		b.show_marks([{"pearls": all, "value": Ui.short(all)}])
		b.disabled = float(Game.g.money) < all
		b.queue_redraw())
	row.add_child(b)
	if Debts.can_extend(Game.g):
		var more := Act.make(Words.say("Another month"), func() -> void:
			Sound.play("extend")
			Game.act(func() -> void: Debts.extend(Game.g)), [], Ui.RAISED, "again")
		live(func() -> void:
			if Debts.now(Game.g).is_empty():
				return
			var price := Debts.extension_price(Game.g)
			more.show_marks([{"pearls": price, "value": Ui.short(price)}])
			more.disabled = float(Game.g.money) < price
			more.queue_redraw())
		row.add_child(more)
	var chips := Chip.rows([{"kind": "interest", "value": Words.percent(snappedf(float(d.r), 0.001)), "tone": "bad"},
		{"kind": "due", "until": int(d.d)}, {"kind": "they-come", "until": Debts.comes(Game.g)}])
	var pieces: Array = [Ui.row([Ui.text(Words.say("You owe {who}", {"who": Rivals.name_of(id)}), 14, Ui.DIM), money(func() -> float: return Debts.owed(Game.g), 18, Ui.BAD)]), chips, row]
	if who == "":
		pieces.push_front(_head(id))
	add_child(Ui.card(pieces, Ui.RAISED, Ui.RIVAL))
